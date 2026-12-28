#!/usr/bin/env bash
# Run from the project root. Existing files are saved as *.bak first.
set -euo pipefail
[ -f package.json ] || { echo "Run this in the project root."; exit 1; }

write() { mkdir -p "$(dirname "$1")"; if [ -f "$1" ]; then cp "$1" "$1.$(date +%s).bak"; fi; cat > "$1"; echo "wrote $1"; }

write 'prisma/schema.prisma' <<'EOF'
generator client {
  provider = "prisma-client"
  output   = "../src/generated/prisma"
}

datasource db {
  provider = "postgresql"
}

enum Role {
  CUSTOMER
  ADMIN
}

enum OrderStatus {
  CONFIRMED
  PREPARING
  SHIPPED
  DELIVERED
  CANCELLED
}

model User {
  role         Role     @default(CUSTOMER)
  id           String   @id @default(cuid())
  name         String
  email        String   @unique
  passwordHash String
  createdAt    DateTime @default(now())
  orders       Order[]
  reviews      Review[]
  wishlist     WishlistItem[]
}

model Product {
  id             String      @id
  sku            String      @unique
  name           String
  category       String
  priceCents     Int
  compareAtCents Int?
  summary        String
  material       String
  dimensions     String
  imageUrl       String?
  variants       String[]
  stock          Int
  active         Boolean     @default(true)
  items          OrderItem[]
  reviews        Review[]
  wishlistedBy   WishlistItem[]

  @@index([category])
}

model Order {
  id            String      @id @default(cuid())
  status        OrderStatus @default(CONFIRMED)
  userId        String?
  user          User?       @relation(fields: [userId], references: [id])
  customerName  String
  address       String
  city          String
  postalCode    String
  phone         String
  subtotalCents Int
  shippingCents Int
  taxCents      Int
  totalCents    Int
  createdAt     DateTime    @default(now())
  items         OrderItem[]
}

model OrderItem {
  id             String  @id @default(cuid())
  orderId        String
  productId      String
  variant        String
  quantity       Int
  unitPriceCents Int
  order          Order   @relation(fields: [orderId], references: [id], onDelete: Cascade)
  product        Product @relation(fields: [productId], references: [id])
}

model Review {
  id        String   @id @default(cuid())
  userId    String
  productId String
  rating    Int
  title     String
  body      String
  updatedAt DateTime @updatedAt
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)
  product   Product  @relation(fields: [productId], references: [id], onDelete: Cascade)

  @@unique([userId, productId])
  @@index([productId])
}

model WishlistItem {
  userId    String
  productId String
  user      User    @relation(fields: [userId], references: [id], onDelete: Cascade)
  product   Product @relation(fields: [productId], references: [id], onDelete: Cascade)

  @@id([userId, productId])
}
EOF

write 'src/proxy.ts' <<'EOF'
import { NextResponse } from "next/server";
import { auth } from "@/auth";

export const proxy = auth((req) => {
  if (!req.auth) return NextResponse.redirect(new URL("/sign-in", req.url));
});

export const config = { matcher: ["/account/:path*", "/admin/:path*", "/wishlist"] };
EOF

write 'src/components/layout/header.tsx' <<'EOF'
"use client";
import Link from "next/link";
import { useEffect } from "react";
import { ShoppingBag } from "lucide-react";
import { Button } from "@/components/ui/button";
import { useCart } from "@/stores/cart";

export function Header({ signedIn }: { signedIn: boolean }) {
  const count = useCart((s) => s.lines.reduce((n, l) => n + l.quantity, 0));
  const setOpen = useCart((s) => s.setOpen);
  useEffect(() => void useCart.persist.rehydrate(), []);
  return (
    <header className="border-b">
      <div className="mx-auto flex max-w-6xl items-center justify-between px-4 py-3">
        <Link href="/" className="text-xl font-semibold">Pompeii</Link>
        <div className="flex items-center gap-4">
          <Link href="/wishlist" className="text-sm">Wishlist</Link>
          <Link href={signedIn ? "/account" : "/sign-in"} className="text-sm">{signedIn ? "Account" : "Sign in"}</Link>
          <Button variant="outline" onClick={() => setOpen(true)}><ShoppingBag /> Cart ({count})</Button>
        </div>
      </div>
    </header>
  );
}
EOF

write 'src/server/products.ts' <<'EOF'
import "server-only";
import { db } from "@/lib/db";

export const getProducts = (category?: string, q?: string) =>
  db.product.findMany({
    where: {
      active: true,
      category,
      OR: q ? [{ name: { contains: q, mode: "insensitive" } }, { summary: { contains: q, mode: "insensitive" } }] : undefined,
    }, orderBy: { name: "asc" },
  });
export const getProduct = (id: string) => db.product.findFirst({ where: { id, active: true } });
EOF

write 'src/server/shop-actions.ts' <<'EOF'
"use server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { auth } from "@/auth";
import { db } from "@/lib/db";

async function requireUserId() {
  return (await auth())?.user?.id ?? redirect("/sign-in");
}

export async function toggleWishlist(form: FormData) {
  const userId = await requireUserId();
  const productId = z.string().parse(form.get("productId"));
  const { count } = await db.wishlistItem.deleteMany({ where: { userId, productId } });
  if (!count) await db.wishlistItem.create({ data: { userId, productId } });
  revalidatePath("/wishlist");
  revalidatePath(`/products/${productId}`);
}

const reviewSchema = z.object({
  productId: z.string(),
  rating: z.coerce.number().int().min(1).max(5),
  title: z.string().trim().min(2).max(80),
  body: z.string().trim().min(10).max(1000),
});

export async function saveReview(form: FormData) {
  const userId = await requireUserId();
  const parsed = reviewSchema.safeParse(Object.fromEntries(form));
  if (!parsed.success) return;
  const { productId, ...data } = parsed.data;
  await db.review.upsert({
    where: { userId_productId: { userId, productId } },
    create: { userId, productId, ...data },
    update: data,
  });
  revalidatePath(`/products/${productId}`);
}
EOF

write 'src/components/product/wishlist-button.tsx' <<'EOF'
import { auth } from "@/auth";
import { Button } from "@/components/ui/button";
import { db } from "@/lib/db";
import { toggleWishlist } from "@/server/shop-actions";

export async function WishlistButton({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  const saved = userId ? await db.wishlistItem.findUnique({ where: { userId_productId: { userId, productId } } }) : null;
  return (
    <form action={toggleWishlist}>
      <input type="hidden" name="productId" value={productId} />
      <Button variant="outline">{saved ? "Remove from wishlist" : "Save to wishlist"}</Button>
    </form>
  );
}
EOF

write 'src/components/product/reviews.tsx' <<'EOF'
import Link from "next/link";
import { auth } from "@/auth";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { db } from "@/lib/db";
import { saveReview } from "@/server/shop-actions";

export async function Reviews({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  const [reviews, summary, mine, buyers] = await Promise.all([
    db.review.findMany({ where: { productId }, include: { user: { select: { name: true } } }, orderBy: { updatedAt: "desc" }, take: 20 }),
    db.review.aggregate({ where: { productId }, _avg: { rating: true }, _count: true }),
    userId ? db.review.findUnique({ where: { userId_productId: { userId, productId } } }) : null,
    db.order.findMany({ where: { status: { not: "CANCELLED" }, userId: { not: null }, items: { some: { productId } } }, select: { userId: true } }),
  ]);
  const verified = new Set(buyers.map((o) => o.userId));

  return (
    <section className="mt-12 max-w-2xl space-y-4">
      <h2 className="text-xl font-semibold">Reviews</h2>
      <p>{summary._count ? `${summary._avg.rating?.toFixed(1)} out of 5 from ${summary._count}` : "No reviews yet."}</p>
      {reviews.map((r) => (
        <article key={r.id} className="border-b pb-3">
          <h3 className="font-semibold">{r.title} ({r.rating}/5)</h3>
          <p>{r.body}</p>
          <p className="text-muted-foreground text-sm">{r.user.name} {verified.has(r.userId) && <Badge variant="secondary">Verified purchase</Badge>}</p>
        </article>
      ))}
      {userId ? (
        <form key={mine?.updatedAt.getTime()} action={saveReview} className="space-y-3">
          <input type="hidden" name="productId" value={productId} />
          <label className="block text-sm">Rating (1 to 5)<Input name="rating" type="number" min="1" max="5" defaultValue={mine?.rating} required /></label>
          <label className="block text-sm">Title<Input name="title" minLength={2} maxLength={80} defaultValue={mine?.title} required /></label>
          <label className="block text-sm">Review<textarea name="body" minLength={10} maxLength={1000} defaultValue={mine?.body} required className="bg-background block min-h-24 w-full rounded-md border p-2" /></label>
          <Button>{mine ? "Update review" : "Post review"}</Button>
        </form>
      ) : <Link href="/sign-in" className="underline">Sign in to write a review</Link>}
    </section>
  );
}
EOF

write 'src/app/page.tsx' <<'EOF'
import Link from "next/link";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { ProductCard } from "@/components/product/product-card";
import { getProducts } from "@/server/products";

export const dynamic = "force-dynamic";
const categories = ["All", "Audio", "Lighting", "Kitchen", "Workspace"];

export default async function ShopPage({ searchParams }: { searchParams: Promise<{ category?: string; q?: string }> }) {
  const { category, q } = await searchParams;
  const query = typeof q === "string" ? q.trim().slice(0, 80) : "";
  const products = await getProducts(categories.slice(1).find((c) => c === category), query);
  return (
    <>
      <h1 className="text-3xl font-semibold">Shop the collection</h1>
      <form action="/" role="search" className="mt-4 flex max-w-md gap-2">
        {category && <input type="hidden" name="category" value={category} />}
        <Input key={query} name="q" type="search" defaultValue={query} placeholder="Search products" aria-label="Search products" />
        <Button>Search</Button>
      </form>
      <nav className="my-6 flex flex-wrap gap-4 text-sm">
        {categories.map((c) => (
          <Link key={c} href={{ pathname: "/", query: { ...(c !== "All" && { category: c }), ...(query && { q: query }) } }} className={c === (category ?? "All") ? "font-semibold underline" : ""}>{c}</Link>
        ))}
      </nav>
      {products.length === 0 && <p>No products match. Try another search or category.</p>}
      <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
        {products.map((p) => <ProductCard key={p.id} product={p} />)}
      </div>
    </>
  );
}
EOF

write 'src/app/products/[id]/page.tsx' <<'EOF'
import Image from "next/image";
import { notFound } from "next/navigation";
import { AddToCart } from "@/components/product/add-to-cart";
import { Reviews } from "@/components/product/reviews";
import { WishlistButton } from "@/components/product/wishlist-button";
import { formatMoney } from "@/lib/pricing";
import { getProduct } from "@/server/products";

export default async function ProductPage({ params }: { params: Promise<{ id: string }> }) {
  const p = await getProduct((await params).id);
  if (!p) notFound();
  return (
    <>
    <div className="grid gap-8 md:grid-cols-2">
      {p.imageUrl && <Image src={p.imageUrl} alt={p.name} width={800} height={800} className="rounded-lg" priority />}
      <div className="space-y-4">
        <h1 className="text-3xl font-semibold">{p.name}</h1>
        <p className="text-xl">{formatMoney(p.priceCents)}</p>
        <p>{p.summary}</p>
        <p className="text-muted-foreground text-sm">{p.material}. {p.dimensions}</p>
        <AddToCart product={p} />
        <WishlistButton productId={p.id} />
      </div>
    </div>
    <Reviews productId={p.id} />
    </>
  );
}
EOF

write 'src/app/wishlist/page.tsx' <<'EOF'
import { redirect } from "next/navigation";
import { auth } from "@/auth";
import { ProductCard } from "@/components/product/product-card";
import { db } from "@/lib/db";

export default async function WishlistPage() {
  const userId = (await auth())?.user?.id;
  if (!userId) redirect("/sign-in");
  const items = await db.wishlistItem.findMany({ where: { userId, product: { active: true } }, include: { product: true } });
  return (
    <>
      <h1 className="mb-6 text-3xl font-semibold">Your wishlist</h1>
      {items.length === 0 && <p>Nothing saved yet. Use “Save to wishlist” on a product.</p>}
      <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
        {items.map((i) => <ProductCard key={i.productId} product={i.product} />)}
      </div>
    </>
  );
}
EOF

echo 'Now run: npx prisma migrate dev --name add_reviews_wishlist && npx prisma generate'
