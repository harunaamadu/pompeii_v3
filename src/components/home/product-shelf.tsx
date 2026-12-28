import Link from "next/link";
import { ArrowRight } from "lucide-react";
import { SectionReveal } from "@/components/motions/section-reveal";
import { ShelfProductCard } from "@/components/product/shelf-product-card";
import { auth } from "@/auth";
import type { Product } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { CATALOG_PRODUCTS } from "../../../prisma/data/catalog";

// A hand-picked label, as in v2. It is not calculated from sales.
const bestSellers = new Set(CATALOG_PRODUCTS.filter((p) => p.bestSeller).map((p) => p.id));

interface ProductShelfProps {
  title: string;
  products: Product[];
  id?: string;
  linkLabel?: string;
}

export async function ProductShelf({
  title,
  products,
  id,
  linkLabel = "See more",
}: ProductShelfProps) {
  if (products.length === 0) return null;

  const userId = (await auth())?.user?.id;
  const ids = products.map((p) => p.id);
  const [reviewStats, saved, lastOrder] = await Promise.all([
    db.review.groupBy({
      by: ["productId"],
      where: { productId: { in: ids } },
      _count: { _all: true },
      _avg: { rating: true },
    }),
    userId
      ? db.wishlistItem.findMany({
          where: { userId, productId: { in: ids } },
          select: { productId: true },
        })
      : [],
    userId
      ? db.order.findFirst({
          where: { userId },
          orderBy: { createdAt: "desc" },
          select: { city: true },
        })
      : null,
  ]);
  const ratings = new Map(
    reviewStats.map((r) => [r.productId, { count: r._count._all, average: r._avg.rating ?? 0 }]),
  );
  const wishlist = new Set(saved.map((w) => w.productId));

  return (
    <SectionReveal id={id} className="-mx-4 scroll-mt-28 px-4 pt-12 sm:px-6">
      <div className="flex items-center justify-between gap-4 mb-5">
        <h2 className="font-display text-lg font-bold text-[#141517] dark:text-[#F3F4F6]">
          {title}
        </h2>
        <Link
          href="/shop"
          aria-label={`${linkLabel}: ${title}`}
          className="inline-flex items-center gap-2 text-xs font-medium text-[#141517] dark:text-[#E5E7EB] hover:text-amber-700 dark:hover:text-amber-400"
        >
          <span>{linkLabel}</span>
          <ArrowRight className="w-3.5 h-3.5" aria-hidden="true" />
        </Link>
      </div>
      <div data-reveal-stagger className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-4">
        {products.map((p) => (
          <ShelfProductCard
            key={p.id}
            product={p}
            rating={ratings.get(p.id)}
            shippingCity={lastOrder?.city ?? null}
            isWishlisted={wishlist.has(p.id)}
            bestSeller={bestSellers.has(p.id)}
          />
        ))}
      </div>
    </SectionReveal>
  );
}