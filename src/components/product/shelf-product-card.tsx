import Image from "next/image";
import Link from "next/link";
import { Heart, Star } from "lucide-react";
import { ProductPlate } from "@/components/product/product-plate";
import { ShelfAdd } from "@/components/product/shelf-add";
import type { Product } from "@/generated/prisma/client";
import { formatPrice, LOW_STOCK_THRESHOLD } from "@/lib/shelf";
import { toggleWishlist } from "@/server/shop-actions";

export interface ShelfProductCardProps {
  product: Product;
  rating?: { count: number; average: number };
  shippingCity: string | null;
  isWishlisted: boolean;
  bestSeller: boolean;
}

export function ShelfProductCard({
  product,
  rating,
  shippingCity,
  isWishlisted,
  bestSeller,
}: ShelfProductCardProps) {
  const href = `/products/${product.id}`;
  const outOfStock = product.stock <= 0;
  const stock = outOfStock
    ? { label: "Sold out", tone: "text-rose-700 dark:text-rose-400" }
    : product.stock <= LOW_STOCK_THRESHOLD
      ? { label: `Low stock · ${product.stock}`, tone: "text-amber-700 dark:text-amber-400" }
      : { label: `In stock · ${product.stock}`, tone: "text-emerald-700 dark:text-emerald-400" };
  const savingsCents =
    product.compareAtCents && product.compareAtCents > product.priceCents
      ? product.compareAtCents - product.priceCents
      : 0;

  return (
    <article className="group flex flex-col h-full bg-white dark:bg-[#16181D] border border-[#EBEBE5] dark:border-[#242831] rounded-[8px] overflow-hidden hover:border-[#CFCFC7] dark:hover:border-[#373D4A] transition-colors">
      <div className="relative aspect-4/3 bg-[#F5F5F2] dark:bg-[#1C1F26] overflow-hidden">
        <Link href={href} aria-label={`Inspect ${product.name}`} className="block w-full h-full">
          {product.imageUrl ? (
            <Image
              src={product.imageUrl}
              alt={product.name}
              fill
              sizes="(min-width: 1024px) 240px, (min-width: 640px) 33vw, 50vw"
              className="object-cover transition-transform duration-300 group-hover:scale-[1.03]"
            />
          ) : (
            <ProductPlate productId={product.id} name={product.name} />
          )}
        </Link>

        {bestSeller && (
          <span className="absolute top-2.5 left-2.5 px-1.5 py-0.5 rounded-lg bg-amber-400 text-[#141517] text-[10px] font-bold tracking-wide">
            Best Seller
          </span>
        )}

        <form action={toggleWishlist} className="absolute top-2 right-2">
          <input type="hidden" name="productId" value={product.id} />
          <button
            aria-label={
              isWishlisted ? `Remove ${product.name} from wishlist` : `Save ${product.name}`
            }
            className="w-7 h-7 rounded-[6px] flex items-center justify-center bg-white/90 dark:bg-[#16181D]/90 text-[#5E626A] dark:text-[#9CA3AF] hover:text-amber-600 dark:hover:text-amber-400 cursor-pointer"
          >
            <Heart
              className="w-3.5 h-3.5"
              fill={isWishlisted ? "currentColor" : "none"}
              aria-hidden="true"
            />
          </button>
        </form>
      </div>

      <div className="flex flex-col flex-1 p-3.5">
        <p className="text-[10px] text-[#7A7F87] dark:text-[#8E95A2]">
          Ships to {shippingCity ?? "you"}
        </p>

        <Link href={href} className="mt-1">
          <h3 className="text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] group-hover:text-amber-700 dark:group-hover:text-amber-400 line-clamp-2 leading-snug">
            {product.name}
          </h3>
        </Link>

        <div className="mt-1.5 flex items-center gap-1 text-[10px]">
          <span className="inline-flex items-center text-amber-500">
            {Array.from({ length: 5 }).map((_, i) => (
              <Star
                key={i}
                className={`w-2.5 h-2.5 ${i < Math.round(rating?.average ?? 0) ? "fill-amber-500" : ""}`}
                aria-hidden="true"
              />
            ))}
          </span>
          <span className="text-[#7A7F87] dark:text-[#8E95A2] tabular-nums">
            {(rating?.count ?? 0).toLocaleString("en-US")}
            <span className="sr-only"> reviews</span>
          </span>
        </div>

        <div className="mt-auto pt-3 space-y-1.5">
          <div className="flex items-baseline gap-1.5 flex-wrap">
            <span className="font-mono text-sm font-bold tabular-nums text-[#141517] dark:text-[#F3F4F6]">
              {formatPrice(product.priceCents)}
            </span>
            {savingsCents > 0 && (
              <span className="text-[10px] text-[#7A7F87] dark:text-[#8E95A2] tabular-nums">
                Save {formatPrice(savingsCents)}
              </span>
            )}
          </div>

          <div className="flex items-center justify-between gap-2 pt-1.5 border-t border-[#F0F0EB] dark:border-[#232730]">
            <span className={`text-[10px] font-semibold tabular-nums ${stock.tone}`}>
              {stock.label}
            </span>
            <ShelfAdd
              productId={product.id}
              name={product.name}
              variant={product.variants[0] ?? ""}
              priceCents={product.priceCents}
              soldOut={outOfStock}
            />
          </div>
        </div>
      </div>
    </article>
  );
}