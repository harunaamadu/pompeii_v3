#!/usr/bin/env bash
# Run from the project root. Existing files are saved as *.bak first.
set -euo pipefail
[ -f package.json ] || { echo "Run this in the project root."; exit 1; }

write() { mkdir -p "$(dirname "$1")"; if [ -f "$1" ]; then cp "$1" "$1.$(date +%s).bak"; fi; cat > "$1"; echo "wrote $1"; }

write 'src/components/product/quick-add.tsx' <<'EOF'
"use client";
import { useCart } from "@/stores/cart";

type Props = { productId: string; name: string; variant: string; priceCents: number; soldOut: boolean };

export function QuickAdd({ soldOut, ...line }: Props) {
  const add = useCart((s) => s.add);
  return (
    <button type="button" disabled={soldOut} onClick={() => add(line)}
      className={`px-3.5 py-2 text-xs font-semibold rounded-lg whitespace-nowrap shrink-0 transition-colors ${
        soldOut
          ? "bg-[#ECECE7] text-[#7A7F87] dark:bg-[#232730] dark:text-[#6B7280] cursor-not-allowed"
          : "bg-[#141517] text-white hover:bg-amber-600 dark:bg-[#F3F4F6] dark:text-[#111317] dark:hover:bg-amber-400 cursor-pointer"
      }`}>
      {soldOut ? "Sold out" : "Add to bag"}
    </button>
  );
}
EOF

write 'src/components/product/product-card.tsx' <<'EOF'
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
  const items = await db.wishlistItem.findMany({ where: { userId }, select: { productId: true } });
  return new Set(items.map((i) => i.productId));
});
const getRatings = cache(async () => {
  const rows = await db.review.groupBy({ by: ["productId"], _avg: { rating: true } });
  return new Map(rows.map((r) => [r.productId, r._avg.rating]));
});

export async function ProductCard({ product: p }: { product: Product }) {
  const [saved, ratings] = await Promise.all([getSaved(), getRatings()]);
  const isSaved = saved.has(p.id);
  const rating = ratings.get(p.id);
  const href = `/products/${p.id}`;
  const stock =
    p.stock <= 0 ? ["Sold out", "text-red-600"] : p.stock <= 5 ? [`Only ${p.stock} left`, "text-amber-600"] : ["In stock", "text-emerald-600"];

  return (
    <article className="group flex flex-col h-full bg-white dark:bg-[#16181D] border border-[#E5E5E0] dark:border-[#262A33] rounded-xl overflow-hidden transition-transform duration-200 ease-out hover:-translate-y-0.5 hover:border-[#CFCFC8] dark:hover:border-[#373D4A]">
      <div className="relative aspect-[4/3] bg-[#ECECE7] dark:bg-[#1C1F26] overflow-hidden">
        <Link href={href} aria-label={`Inspect ${p.name}`} className="block w-full h-full">
          {p.imageUrl && <Image src={p.imageUrl} alt={p.name} fill sizes="(min-width: 1024px) 33vw, (min-width: 640px) 50vw, 100vw" className="object-cover transition-transform duration-300 ease-out group-hover:scale-[1.03]" />}
        </Link>
        <form action={toggleWishlist} className="absolute top-3 right-3">
          <input type="hidden" name="productId" value={p.id} />
          <button aria-label={isSaved ? `Remove ${p.name} from wishlist` : `Save ${p.name} to wishlist`} className="w-9 h-9 rounded-lg flex items-center justify-center bg-white/90 dark:bg-[#16181D]/90 border border-[#E5E5E0] dark:border-[#2D323E] text-[#5E626A] dark:text-[#9CA3AF] hover:text-amber-600 dark:hover:text-amber-400 transition-colors cursor-pointer">
            <Heart className="w-4 h-4" fill={isSaved ? "currentColor" : "none"} aria-hidden="true" />
          </button>
        </form>
      </div>

      <div className="flex flex-col flex-1 p-5">
        <div className="flex items-center justify-between gap-2 text-xs text-[#5E626A] dark:text-[#9CA3AF]">
          <span className="truncate">{p.category} · <span className="font-mono">{p.sku}</span></span>
          {rating != null && (
            <span className="inline-flex items-center gap-1 shrink-0 tabular-nums text-[#141517] dark:text-[#E5E7EB]">
              <Star className="w-3.5 h-3.5 text-amber-500 fill-amber-500" aria-hidden="true" />
              {rating.toFixed(1)}
            </span>
          )}
        </div>
        <Link href={href} className="mt-2">
          <h3 className="font-display text-base font-semibold text-[#141517] dark:text-[#F3F4F6] group-hover:text-amber-700 dark:group-hover:text-amber-400 transition-colors leading-snug">{p.name}</h3>
        </Link>
        <p className="mt-1.5 text-sm text-[#5E626A] dark:text-[#9CA3AF] line-clamp-2 leading-relaxed">{p.material}</p>
        <div className="mt-auto pt-4 flex items-center justify-between gap-3 border-t border-[#EFEFEA] dark:border-[#232730]">
          <div>
            <div className="flex items-baseline gap-2">
              <span className="font-mono text-base font-semibold tabular-nums text-[#141517] dark:text-[#F3F4F6]">{formatMoney(p.priceCents)}</span>
              {p.compareAtCents && <span className="font-mono text-xs line-through tabular-nums text-[#7A7F87] dark:text-[#6B7280]">{formatMoney(p.compareAtCents)}</span>}
            </div>
            <p className={`mt-0.5 text-xs font-medium tabular-nums ${stock[1]}`}>{stock[0]}</p>
          </div>
          <QuickAdd productId={p.id} name={p.name} variant={p.variants[0] ?? ""} priceCents={p.priceCents} soldOut={p.stock <= 0} />
        </div>
      </div>
    </article>
  );
}
EOF

echo 'Done. Run: npm run dev'
