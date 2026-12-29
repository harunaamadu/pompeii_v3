#!/usr/bin/env bash
# Run from the project root with your work committed.
set -euo pipefail
[ -f prisma/schema.prisma ] || { echo "Run this in the project root."; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Commit your changes first."; exit 1; }
write() { mkdir -p "$(dirname "$1")"; cat > "$1"; echo "wrote $1"; }

grep -qE "^ +images +String\[\]" prisma/schema.prisma || \
  sed -i -E 's/^( +imageUrl +String\?)(\r?)$/\1\2\n  images         String[]    @default([])\2/' prisma/schema.prisma
grep -qE "^ +images +String\[\]" prisma/schema.prisma || { echo "Add 'images String[] @default([])' to model Product by hand."; exit 1; }

write 'src/stores/cart.ts' <<'EOF'
import { create } from "zustand";
import { persist } from "zustand/middleware";

export type CartLine = { productId: string; name: string; variant: string; priceCents: number; quantity: number };
type CartState = {
  lines: CartLine[];
  open: boolean;
  setOpen: (open: boolean) => void;
  add: (line: Omit<CartLine, "quantity">, quantity?: number) => void;
  setQuantity: (productId: string, variant: string, quantity: number) => void;
  clear: () => void;
};
const same = (a: CartLine, id: string, v: string) => a.productId === id && a.variant === v;

export const useCart = create<CartState>()(
  persist(
    (set) => ({
      lines: [],
      open: false,
      setOpen: (open) => set({ open }),
      add: (line, quantity = 1) =>
        set((s) => {
          const found = s.lines.some((l) => same(l, line.productId, line.variant));
          return {
            open: true,
            lines: found
              ? s.lines.map((l) => (same(l, line.productId, line.variant) ? { ...l, quantity: Math.min(l.quantity + quantity, 10) } : l))
              : [...s.lines, { ...line, quantity: Math.min(quantity, 10) }],
          };
        }),
      setQuantity: (id, v, quantity) =>
        set((s) => ({
          lines: s.lines.flatMap((l) =>
            !same(l, id, v) ? [l] : quantity > 0 ? [{ ...l, quantity: Math.min(quantity, 10) }] : [],
          ),
        })),
      clear: () => set({ lines: [] }),
    }),
    { name: "pompeii-cart", partialize: (s) => ({ lines: s.lines }), skipHydration: true },
  ),
);
EOF

write 'src/app/(storefront)/products/[id]/page.tsx' <<'EOF'
import Link from "next/link";
import { notFound } from "next/navigation";
import { Star } from "lucide-react";
import { AddToCart } from "@/components/product/add-to-cart";
import { ProductGallery } from "@/components/product/product-gallery";
import { ProductTabs } from "@/components/product/product-tabs";
import { RecordView } from "@/components/product/record-view";
import { RelatedProducts } from "@/components/product/related-products";
import { Reviews } from "@/components/product/reviews";
import { ShareButton } from "@/components/product/share-button";
import { WishlistButton } from "@/components/product/wishlist-button";
import { db } from "@/lib/db";
import { formatMoney } from "@/lib/pricing";
import { getProduct, getProducts } from "@/server/products";

export default async function ProductPage({ params }: { params: Promise<{ id: string }> }) {
  const p = await getProduct((await params).id);
  if (!p) notFound();
  const [rating, sameCategory] = await Promise.all([
    db.review.aggregate({ where: { productId: p.id }, _avg: { rating: true }, _count: true }),
    getProducts(p.category),
  ]);
  const average = rating._avg.rating ?? 0;
  const was = p.compareAtCents && p.compareAtCents > p.priceCents ? p.compareAtCents : null;
  const images = [...new Set([p.imageUrl, ...p.images].filter((src): src is string => Boolean(src)))];
  const details = [["SKU", p.sku], ["Category", p.category], ["Material", p.material], ["Dimensions", p.dimensions]];

  return (
    <div className="space-y-12 md:space-y-16">
      <RecordView productId={p.id} />
      <div className="grid gap-8 md:grid-cols-2 lg:gap-12">
        <ProductGallery key={p.id} images={images} name={p.name} discount={was ? Math.round((1 - p.priceCents / was) * 100) : 0} />

        <div className="space-y-5">
          <nav aria-label="Breadcrumb" className="flex flex-wrap gap-2 text-xs text-muted-foreground">
            <Link href="/">Home</Link><span>›</span>
            <Link href={{ pathname: "/shop", query: { category: p.category } }}>{p.category}</Link><span>›</span>
            <span aria-current="page">{p.name}</span>
          </nav>
          <h1 className="text-3xl font-bold md:text-4xl">{p.name}</h1>
          <p className="text-muted-foreground">{p.summary}</p>
          {rating._count > 0 && (
            <p className="flex items-center gap-2 text-sm">
              <span className="flex" aria-label={`${average.toFixed(1)} out of 5`}>
                {[1, 2, 3, 4, 5].map((n) => <Star key={n} className={`size-4 ${n <= Math.round(average) ? "fill-primary text-primary" : "text-muted-foreground"}`} />)}
              </span>
              {rating._count} {rating._count === 1 ? "review" : "reviews"}
            </p>
          )}
          <p className="flex items-baseline gap-3">
            <span className="text-2xl font-bold">{formatMoney(p.priceCents)}</span>
            {was && <s className="text-muted-foreground">{formatMoney(was)}</s>}
          </p>
          <AddToCart key={p.id} product={p} />
          <div className="flex flex-wrap gap-6">
            <WishlistButton productId={p.id} />
            <ShareButton title={p.name} />
          </div>
          <dl className="grid grid-cols-[110px_1fr] gap-y-2 border-t pt-5 text-sm">
            <dt className="text-muted-foreground">SKU</dt><dd>{p.sku}</dd>
            <dt className="text-muted-foreground">Category</dt><dd>{p.category}</dd>
            {p.tags.length > 0 && <><dt className="text-muted-foreground">Tags</dt><dd>{p.tags.join(", ")}</dd></>}
          </dl>
        </div>
      </div>

      <ProductTabs
        tabs={[
          { id: "description", label: "Description", content: (
            <div className="space-y-4">
              <p>{p.summary}</p>
              <h2 className="font-semibold">Information</h2>
              <ul className="list-disc space-y-2 pl-5 text-muted-foreground"><li>{p.material}</li><li>{p.dimensions}</li></ul>
            </div>
          ) },
          { id: "info", label: "Additional Info", content: (
            <dl className="divide-y">
              {details.map(([label, value]) => (
                <div key={label} className="grid grid-cols-[120px_1fr] py-3 text-sm"><dt className="font-medium">{label}</dt><dd>{value}</dd></div>
              ))}
            </dl>
          ) },
          { id: "reviews", label: `Reviews (${rating._count})`, content: <div className="[&>section]:mt-0"><Reviews productId={p.id} /></div> },
        ]}
      />

      <RelatedProducts products={sameCategory.filter((r) => r.id !== p.id).concat((await getProducts()).filter((r) => r.category !== p.category)).slice(0, 8)} />
    </div>
  );
}
EOF

write 'src/components/product/product-gallery.tsx' <<'EOF'
"use client";
import { useState } from "react";
import Image from "next/image";

export function ProductGallery({ images, name, discount }: { images: string[]; name: string; discount: number }) {
  const [active, setActive] = useState(0);
  return (
    <div className="space-y-3">
      <div className="relative aspect-[4/5] overflow-hidden rounded-lg bg-muted">
        {images[active] && (
          <Image src={images[active]} alt={name} fill loading="eager" fetchPriority="high"
            sizes="(min-width: 768px) 50vw, 100vw" className="object-cover" />
        )}
        {discount > 0 && <span className="absolute left-4 top-4 rounded bg-emerald-600 px-3 py-1 text-xs font-bold text-white">-{discount}%</span>}
      </div>
      {images.length > 1 && (
        <div className="grid grid-cols-4 gap-3">
          {images.map((src, i) => (
            <button key={src} type="button" onClick={() => setActive(i)} aria-label={`Show image ${i + 1}`} aria-pressed={i === active}
              className={`relative aspect-[3/4] overflow-hidden rounded-md border-2 bg-muted ${i === active ? "border-foreground" : "border-transparent"}`}>
              <Image src={src} alt="" fill sizes="160px" className="object-cover" />
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
EOF

write 'src/components/product/add-to-cart.tsx' <<'EOF'
"use client";
import { useState } from "react";
import { Check, Minus, Plus } from "lucide-react";
import type { Product } from "@/generated/prisma/client";
import { useCart } from "@/stores/cart";

export function AddToCart({ product }: { product: Product }) {
  const [variant, setVariant] = useState(product.variants[0] ?? "");
  const [quantity, setQuantity] = useState(1);
  const add = useCart((s) => s.add);
  const max = Math.min(product.stock, 10);
  const soldOut = max <= 0;
  const step = "flex h-full w-12 items-center justify-center disabled:opacity-30";

  return (
    <div className="space-y-5">
      {product.variants.length > 0 && (
        <fieldset>
          <legend className="mb-2 text-sm font-medium">Option: <span className="text-muted-foreground">{variant}</span></legend>
          <div className="flex flex-wrap gap-2">
            {product.variants.map((v) => (
              <button key={v} type="button" onClick={() => setVariant(v)} aria-pressed={v === variant}
                className={`min-w-11 rounded border px-4 py-2 text-sm ${v === variant ? "border-foreground font-semibold" : "text-muted-foreground"}`}>
                {v}
              </button>
            ))}
          </div>
        </fieldset>
      )}
      <p className="flex items-center gap-2 text-sm font-medium">
        {soldOut ? "Sold out" : <><Check className="size-4 text-emerald-600" />{product.stock} in stock</>}
      </p>
      <div className="flex h-12 items-center justify-between rounded border">
        <button type="button" className={step} aria-label="Decrease quantity" disabled={quantity <= 1} onClick={() => setQuantity(quantity - 1)}><Minus className="size-4" /></button>
        <span aria-live="polite" className="tabular-nums">{quantity}</span>
        <button type="button" className={step} aria-label="Increase quantity" disabled={quantity >= max} onClick={() => setQuantity(quantity + 1)}><Plus className="size-4" /></button>
      </div>
      <button type="button" disabled={soldOut}
        onClick={() => add({ productId: product.id, name: product.name, priceCents: product.priceCents, variant }, quantity)}
        className="h-12 w-full rounded bg-foreground text-sm font-semibold text-background hover:opacity-90 disabled:opacity-40">
        {soldOut ? "Sold out" : "Add to Cart"}
      </button>
    </div>
  );
}
EOF

write 'src/components/product/share-button.tsx' <<'EOF'
"use client";
import { useState } from "react";
import { Share2 } from "lucide-react";

export function ShareButton({ title }: { title: string }) {
  const [copied, setCopied] = useState(false);
  async function share() {
    try {
      if (navigator.share) return await navigator.share({ title, url: location.href });
      await navigator.clipboard.writeText(location.href);
      setCopied(true);
    } catch {} // the visitor closed the share sheet, or copying is blocked
  }
  return (
    <button type="button" onClick={share} className="flex items-center gap-2 text-sm font-medium hover:text-primary">
      <Share2 className="size-4" />{copied ? "Link copied" : "Share"}
    </button>
  );
}
EOF

write 'src/components/product/wishlist-button.tsx' <<'EOF'
import { Heart } from "lucide-react";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { toggleWishlist } from "@/server/shop-actions";

export async function WishlistButton({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  const saved = userId ? await db.wishlistItem.findUnique({ where: { userId_productId: { userId, productId } } }) : null;
  return (
    <form action={toggleWishlist}>
      <input type="hidden" name="productId" value={productId} />
      <button aria-pressed={Boolean(saved)} className="flex items-center gap-2 text-sm font-medium hover:text-primary">
        <Heart className="size-4" fill={saved ? "currentColor" : "none"} />{saved ? "Saved" : "Wishlist"}
      </button>
    </form>
  );
}
EOF

write 'src/components/product/product-tabs.tsx' <<'EOF'
"use client";
import { Tabs } from "radix-ui";

export function ProductTabs({ tabs }: { tabs: { id: string; label: string; content: React.ReactNode }[] }) {
  return (
    <Tabs.Root defaultValue={tabs[0]?.id} className="grid gap-6 md:grid-cols-[200px_1fr] md:gap-10">
      <Tabs.List className="flex gap-6 overflow-x-auto border-b md:flex-col md:gap-4 md:border-0">
        {tabs.map((t) => (
          <Tabs.Trigger key={t.id} value={t.id}
            className="shrink-0 border-b-2 border-transparent pb-2 text-left font-semibold text-muted-foreground data-[state=active]:border-foreground data-[state=active]:text-foreground md:self-start">
            {t.label}
          </Tabs.Trigger>
        ))}
      </Tabs.List>
      {tabs.map((t) => <Tabs.Content key={t.id} value={t.id} className="min-w-0">{t.content}</Tabs.Content>)}
    </Tabs.Root>
  );
}
EOF

write 'src/components/product/related-products.tsx' <<'EOF'
"use client";
import Image from "next/image";
import Link from "next/link";
import { Carousel, CarouselContent, CarouselItem, CarouselNext, CarouselPrevious } from "@/components/ui/carousel";
import type { Product } from "@/generated/prisma/client";
import { formatMoney } from "@/lib/pricing";

export function RelatedProducts({ products }: { products: Product[] }) {
  if (products.length === 0) return null;
  return (
    <Carousel opts={{ align: "start" }} aria-label="You might also like">
      <div className="mb-5 flex items-center justify-between gap-4">
        <h2 className="text-xl font-bold">You might also like</h2>
        <div className="flex gap-2">
          <CarouselPrevious className="static translate-y-0" />
          <CarouselNext className="static translate-y-0" />
        </div>
      </div>
      <CarouselContent>
        {products.map((p) => (
          <CarouselItem key={p.id} className="basis-1/2 lg:basis-1/4">
            <Link href={`/products/${p.id}`} className="group block space-y-2">
              <div className="relative aspect-[3/4] overflow-hidden rounded-md bg-muted">
                {p.imageUrl && <Image src={p.imageUrl} alt="" fill sizes="(min-width: 1024px) 25vw, 50vw" className="object-cover transition-transform group-hover:scale-105" />}
              </div>
              <p className="text-sm font-semibold">{p.name}</p>
              <p className="flex gap-2 text-sm">
                {formatMoney(p.priceCents)}
                {p.compareAtCents && <s className="text-muted-foreground">{formatMoney(p.compareAtCents)}</s>}
              </p>
            </Link>
          </CarouselItem>
        ))}
      </CarouselContent>
    </Carousel>
  );
}
EOF

echo 'Now run: npx prisma migrate dev --name add_product_images && npx prisma generate'
