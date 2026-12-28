"use server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { OrderStatus } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { requireAdmin } from "@/server/admin-guard";

const productSchema = z.object({
  id: z.string(),
  price: z.coerce.number().positive().max(100000),
  stock: z.coerce.number().int().min(0),
  previousStock: z.coerce.number().int(),
});

export async function updateProduct(form: FormData) {
  await requireAdmin();
  const { id, price, stock, previousStock } = productSchema.parse(Object.fromEntries(form));
  // Only save if no order changed the stock while the page was open.
  const { count } = await db.product.updateMany({
    where: { id, stock: previousStock },
    data: { priceCents: Math.round(price * 100), stock, active: form.get("active") === "on" },
  });
  revalidatePath("/", "layout");
  redirect(count ? "/admin" : "/admin?stale=1");
}

export async function updateOrderStatus(form: FormData) {
  await requireAdmin();
  const id = z.string().parse(form.get("id"));
  const status = z.enum(OrderStatus).parse(form.get("status"));
  await db.$transaction(async (tx) => {
    // A cancelled order is final, so stock is never returned twice.
    const { count } = await tx.order.updateMany({ where: { id, status: { not: "CANCELLED" } }, data: { status } });
    if (!count || status !== "CANCELLED") return;
    for (const item of await tx.orderItem.findMany({ where: { orderId: id } })) {
      await tx.product.update({ where: { id: item.productId }, data: { stock: { increment: item.quantity } } });
    }
  });
  revalidatePath("/", "layout");
}
