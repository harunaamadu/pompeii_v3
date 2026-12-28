"use server";
import { z } from "zod";
import { auth } from "@/auth";
import { cancelUnpaidOrder, startPayment } from "@/server/paystack";
import { db } from "@/lib/db";
import { totals } from "@/lib/pricing";

const text = z.string().trim().min(2).max(120);
const schema = z.object({
  customerName: text, address: text, city: text, postalCode: text, phone: text,
  email: z.email(), paymentMethod: z.enum(["paystack", "delivery"]),
  lines: z.array(z.object({ productId: z.string(), variant: z.string(), quantity: z.number().int().min(1).max(10) })).min(1).max(50),
});

class OrderError extends Error {}

export async function placeOrder(input: unknown) {
  const parsed = schema.safeParse(input);
  if (!parsed.success) return { error: "Check your delivery details and cart." };
  const { lines, ...customer } = parsed.data;
  const userId = (await auth())?.user?.id;
  try {
    const order = await db.$transaction(async (tx) => {
      const items = [];
      for (const line of lines) {
        // Prices and stock come from the database, never from the browser.
        const p = await tx.product.findUnique({ where: { id: line.productId } });
        if (!p?.active || !p.variants.includes(line.variant)) throw new OrderError("An item is no longer available.");
        const updated = await tx.product.updateMany({
          where: { id: p.id, stock: { gte: line.quantity } },
          data: { stock: { decrement: line.quantity } },
        });
        if (!updated.count) throw new OrderError(`Not enough stock for ${p.name}.`);
        items.push({ ...line, unitPriceCents: p.priceCents });
      }
      const sum = items.reduce((n, i) => n + i.unitPriceCents * i.quantity, 0);
      return tx.order.create({ data: { userId, ...customer, ...totals(sum), items: { create: items } } });
    });
    if (customer.paymentMethod === "delivery") return { orderId: order.id };
    try {
      return { url: await startPayment(order) };
    } catch (e) {
      console.error(e);
      await cancelUnpaidOrder(order.id); // releases the reserved stock
      return { error: "Payment could not be started. Try again." };
    }
  } catch (e) {
    if (e instanceof OrderError) return { error: e.message };
    console.error(e);
    return { error: "The order could not be placed. Try again." };
  }
}
