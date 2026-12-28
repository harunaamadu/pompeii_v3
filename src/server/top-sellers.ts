import "server-only";
import type { Product } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { CATALOG_PRODUCTS } from "../../prisma/data/catalog";

/**
 * Products ranked by units ordered. Cancelled orders and unfinished online
 * payments don't count. Ties and unsold products keep catalog order.
 */
export async function getTopSellers(products: Product[], limit = 5) {
  const sales = await db.orderItem.groupBy({
    by: ["productId"],
    where: {
      order: {
        status: { not: "CANCELLED" },
        OR: [{ paymentStatus: "PAID" }, { paymentMethod: "delivery" }],
      },
    },
    _sum: { quantity: true },
  });
  const sold = new Map(sales.map((s) => [s.productId, s._sum.quantity ?? 0]));

  const position = new Map(CATALOG_PRODUCTS.map((p, i) => [p.id, i]));
  const rank = (id: string) => position.get(id) ?? CATALOG_PRODUCTS.length;

  return [...products]
    .sort(
      (a, b) =>
        (sold.get(b.id) ?? 0) - (sold.get(a.id) ?? 0) ||
        rank(a.id) - rank(b.id),
    )
    .slice(0, limit);
}
