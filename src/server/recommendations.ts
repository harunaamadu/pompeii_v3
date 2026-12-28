import "server-only";
import type { Product } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { CATALOG_PRODUCTS, getPersonalizedRecommendations } from "../../prisma/data/catalog";
import type { Product as CatalogProduct, ProductCategory } from "../../prisma/types/store";

/** v2's "picks for you" scoring, fed with this customer's views, wishlist and orders. */
export async function getRecommendations(
  products: Product[],
  userId: string | undefined,
  recentIds: string[],
) {
  const [saved, ordered] = userId
    ? await Promise.all([
        db.wishlistItem.findMany({ where: { userId }, select: { productId: true } }),
        db.orderItem.findMany({
          where: { order: { userId, status: { not: "CANCELLED" } } },
          select: { productId: true },
        }),
      ])
    : [[], []];

  // The scoring also reads fields that only the catalog file has (rating, featured).
  const extras = new Map(CATALOG_PRODUCTS.map((p) => [p.id, p]));
  const candidates = products.map(
    (p): CatalogProduct => ({
      ...(extras.get(p.id) as CatalogProduct),
      id: p.id,
      name: p.name,
      category: p.category as ProductCategory,
      tags: p.tags,
      compareAtCents: p.compareAtCents ?? undefined,
      defaultStock: p.stock,
      rating: extras.get(p.id)?.rating ?? 0,
    }),
  );

  const picks = getPersonalizedRecommendations(candidates, {
    recentIds,
    wishlistIds: saved.map((w) => w.productId),
    cartIds: [], // the bag lives in the browser, so the server can't see it
    preferredCategories: [],
    orderedIds: ordered.map((o) => o.productId),
    inventoryMap: {},
    limit: 5,
  });

  return picks.flatMap(({ product }) => products.find((p) => p.id === product.id) ?? []);
}