import "server-only";
import { db } from "@/lib/db";

async function paystack(path: string, body?: object) {
  const res = await fetch(`https://api.paystack.co${path}`, {
    method: body ? "POST" : "GET",
    headers: { Authorization: `Bearer ${process.env.PAYSTACK_SECRET_KEY}`, "Content-Type": "application/json" },
    body: body && JSON.stringify(body),
    cache: "no-store",
  });
  const json = await res.json();
  if (!res.ok || !json.status) throw new Error(`Paystack: ${json.message}`);
  return json.data;
}

export async function startPayment(order: { id: string; email: string | null; totalCents: number }) {
  const rate = Number(process.env.GHS_PER_USD);
  if (!(rate > 0)) throw new Error("GHS_PER_USD is not set");
  const amount = Math.round(order.totalCents * rate);
  await db.order.update({ where: { id: order.id }, data: { chargePesewas: amount } });
  const data = await paystack("/transaction/initialize", {
    email: order.email, amount, currency: "GHS", reference: order.id,
    callback_url: `${process.env.APP_URL}/checkout/success`,
  });
  return data.authorization_url as string;
}

// Safe to call repeatedly: used by both the return page and the webhook.
export async function confirmPayment(reference: string) {
  const order = await db.order.findUnique({ where: { id: reference } });
  if (!order?.chargePesewas) return false;
  if (order.paymentStatus === "PAID") return true;
  const tx = await paystack(`/transaction/verify/${encodeURIComponent(reference)}`);
  if (tx.status !== "success" || tx.currency !== "GHS" || tx.amount !== order.chargePesewas) return false;
  await db.order.update({ where: { id: order.id }, data: { paymentStatus: "PAID" } });
  return true;
}

export async function cancelUnpaidOrder(id: string) {
  await db.$transaction(async (tx) => {
    const { count } = await tx.order.updateMany({
      where: { id, paymentStatus: "UNPAID", status: { not: "CANCELLED" } },
      data: { status: "CANCELLED" },
    });
    if (!count) return;
    for (const item of await tx.orderItem.findMany({ where: { orderId: id } })) {
      await tx.product.update({ where: { id: item.productId }, data: { stock: { increment: item.quantity } } });
    }
  });
}
