import { cache } from "react";
import Image from "next/image";
import Link from "next/link";
import { Heart, Star } from "lucide-react";
import { auth } from "@/auth";
import { QuickAdd } from "@/components/product/quick-add";
import type { Product } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { formatMoney } from "@/lib/pricing";
import { toggleWishlist } from "@/server/shop-actions";

// cache() runs each query once per request, however many cards are shown.
const getSaved = cache(async () => {
  const userId = (await auth())?.user?.id;
  if (!userId) return new Set<string>();
  const items = await db.wishlistItem.findMany({
    where: { userId },
    select: { productId: true },
  });
  return new Set(items.map((i) => i.productId));
});
const getRatings = cache(async () => {
  const rows = await db.review.groupBy({
    by: ["productId"],
    _avg: { rating: true },
  });
  return new Map(rows.map((r) => [r.productId, r._avg.rating]));
});

export async function ProductCard({ product: p }: { product: Product }) {
  const [saved, ratings] = await Promise.all([getSaved(), getRatings()]);
  const isSaved = saved.has(p.id);
  const rating = ratings.get(p.id);
  const href = `/products/${p.id}`;
  const stock =
    p.stock <= 0
      ? ["Sold out", "text-red-600"]
      : p.stock <= 5
        ? [`Only ${p.stock} left`, "text-primary"]
        : ["In stock", "text-emerald-600"];

  return (
    <article className="group flex flex-col h-full bg-card border border-border rounded-lg overflow-hidden transition-transform duration-200 ease-out hover:-translate-y-0.5 hover:border-border ">
      <div className="relative aspect-4/3 bg-muted overflow-hidden">
        <Link
          href={href}
          aria-label={`Inspect ${p.name}`}
          className="block w-full h-full"
        >
          {p.imageUrl && (
            <Image
              src={p.imageUrl}
              alt={p.name}
              fill
              sizes="(min-width: 1024px) 33vw, (min-width: 640px) 50vw, 100vw"
              className="object-cover transition-transform duration-300 ease-out group-hover:scale-[1.03]"
            />
          )}
        </Link>
        <form action={toggleWishlist} className="absolute top-3 right-3">
          <input type="hidden" name="productId" value={p.id} />
          <button
            aria-label={
              isSaved
                ? `Remove ${p.name} from wishlist`
                : `Save ${p.name} to wishlist`
            }
            className="w-9 h-9 rounded-lg flex items-center justify-center bg-card/90 border border-border text-muted-foreground hover:text-primary transition-colors cursor-pointer"
          >
            <Heart
              className="w-4 h-4"
              fill={isSaved ? "currentColor" : "none"}
              aria-hidden="true"
            />
          </button>
        </form>
      </div>

      <div className="flex flex-col flex-1 p-2.5">
        <div className="flex items-center justify-between gap-2 text-xs text-muted-foreground ">
          <span className="truncate">
            {p.category} · <span className="font-mono">{p.sku}</span>
          </span>
          {rating != null && (
            <span className="inline-flex items-center gap-1 shrink-0 tabular-nums text-foreground ">
              <Star
                className="w-3.5 h-3.5 text-primary fill-primary"
                aria-hidden="true"
              />
              {rating.toFixed(1)}
            </span>
          )}
        </div>
        <Link href={href} className="mt-2">
          <h3 className="font-display text-base font-semibold text-foreground group-hover:text-primary transition-colors leading-snug">
            {p.name}
          </h3>
        </Link>
        <p className="my-1.5 text-xs text-muted-foreground line-clamp-2 leading-tight">
          {p.material}
        </p>
        <div className="mt-auto pt-4 flex items-center justify-between gap-3 border-t border-border ">
          <div>
            <div className="flex items-baseline gap-0.5">
              <span className="font-mono text-sm font-semibold tabular-nums">
                {formatMoney(p.priceCents)}
              </span>
              {p.compareAtCents && (
                <sup>
                  <s className="font-mono text-[10px] line-through tabular-nums text-muted-foreground ">
                    {formatMoney(p.compareAtCents)}
                  </s>
                </sup>
              )}
            </div>
            <p
              className={`mt-0.5 text-xs font-medium tabular-nums ${stock[1]}`}
            >
              {stock[0]}
            </p>
          </div>
          <QuickAdd
            productId={p.id}
            name={p.name}
            variant={p.variants[0] ?? ""}
            priceCents={p.priceCents}
            soldOut={p.stock <= 0}
          />
        </div>
      </div>
    </article>
  );
}
