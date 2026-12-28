#!/usr/bin/env bash
set -euo pipefail

# Apply the embedded Git patch to the current repository.
if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "Error: Run this script from inside your Git repository." >&2
  exit 1
fi

PATCH_FILE="$(mktemp "${TMPDIR:-/tmp}/project-changes.XXXXXX.patch")"
trap 'rm -f "$PATCH_FILE"' EXIT

cat > "$PATCH_FILE" <<'PATCH_EOF_7F3A91'
diff --git a/src/app/(storefront)/page.tsx b/src/app/(storefront)/page.tsx
index ea6b602..8224460 100644
--- a/src/app/(storefront)/page.tsx
+++ b/src/app/(storefront)/page.tsx
@@ -3,23 +3,59 @@ import Link from "next/link";
 import { Hero } from "@/components/home/hero";
 import { ProductCard } from "@/components/product/product-card";
 import { getProducts } from "@/server/products";
+import { auth } from "@/auth";
+import { db } from "@/lib/db";
 
 export const dynamic = "force-dynamic";
 
+const HERO_SLIDE_IDS = ["obsidian-nc1", "alabaster-dome-lamp", "vesuvio-espresso-mk2"];
+
 export default async function HomePage() {
-  const products = await getProducts();
+  const [products, session] = await Promise.all([getProducts(), auth()]);
   // One representative product per category.
-  const slides = [...new Map(products.map((p) => [p.category, p])).values()];
+  const categories = [...new Map(products.map((p) => [p.category, p])).values()];
+
+  const featured = HERO_SLIDE_IDS.flatMap((id) => products.find((p) => p.id === id) ?? []);
+  const slides = featured.length > 0 ? featured : categories.slice(0, 3);
+
+  const [user, reviewStats] = await Promise.all([
+    session?.user?.id
+      ? db.user.findUnique({ where: { id: session.user.id }, select: { name: true } })
+      : null,
+    db.review.groupBy({
+      by: ["productId"],
+      where: { productId: { in: slides.map((p) => p.id) } },
+      _count: { _all: true },
+      _avg: { rating: true },
+    }),
+  ]);
+  const ratings = Object.fromEntries(
+    reviewStats.map((r) => [r.productId, { count: r._count._all, average: r._avg.rating ?? 0 }]),
+  );
+
+  const audioSaving = Math.max(
+    0,
+    ...products
+      .filter((p) => p.category === "Audio" && p.compareAtCents)
+      .map((p) => Math.round((1 - p.priceCents / p.compareAtCents!) * 100)),
+  );
+  const imageOf = (id: string) => products.find((p) => p.id === id)?.imageUrl ?? null;
 
   return (
     <div className="flex flex-col space-y-16">
-      <h1 className="sr-only">Pompeii</h1>
-      <Hero slides={slides} />
+      <Hero
+        slides={slides}
+        ratings={ratings}
+        userName={user?.name ?? null}
+        audioImage={imageOf("solis-wool-speaker")}
+        audioSaving={audioSaving}
+        kitchenImage={imageOf("vesuvio-espresso-mk2")}
+      />
 
       <section>
         <h2 className="mb-4 text-2xl font-bold">Shop by category</h2>
         <div className="grid grid-cols-2 gap-4 md:grid-cols-4">
-          {slides.map((p) => (
+          {categories.map((p) => (
             <Link key={p.category} href={`/shop?category=${p.category}`} className="space-y-2">
               {p.imageUrl && <Image src={p.imageUrl} alt="" width={400} height={400} className="aspect-square w-full rounded-md object-cover" />}
               <p className="font-semibold">{p.category}</p>
@@ -33,7 +69,7 @@ export default async function HomePage() {
         <p className="text-muted-foreground mt-2">Free shipping on orders of $150 or more.</p>
       </section>
 
-      <section>
+      <section id="recommended" className="scroll-mt-24">
         <h2 className="mb-4 text-2xl font-bold">From the collection</h2>
         <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-4 xl:grid-cols-5">
           {products.slice(0, 3).map((p) => <ProductCard key={p.id} product={p} />)}
diff --git a/src/app/globals.css b/src/app/globals.css
index ae5e8a1..de0b1a1 100644
--- a/src/app/globals.css
+++ b/src/app/globals.css
@@ -7,7 +7,7 @@
   --color-background: var(--background);
   --color-foreground: var(--foreground);
   --font-sans: var(--font-sans);
-  --font-mono: var(--font-geist-mono);
+  --font-mono: var(--font-jetbrains-mono), ui-monospace, monospace;
   --font-heading: var(--font-sans);
   --color-sidebar-ring: var(--sidebar-ring);
   --color-sidebar-border: var(--sidebar-border);
diff --git a/src/app/layout.tsx b/src/app/layout.tsx
index a0105cd..c926702 100644
--- a/src/app/layout.tsx
+++ b/src/app/layout.tsx
@@ -1,5 +1,5 @@
 import type { Metadata } from "next";
-import { Lato, Montserrat } from "next/font/google";
+import { JetBrains_Mono, Lato, Montserrat } from "next/font/google";
 import { Header } from "@/components/layout/header";
 import { CartSheet } from "@/components/cart/cart-sheet";
 import { Suspense } from "react";
@@ -15,6 +15,7 @@ const display = Lato({
   weight: ["700", "900"],
   variable: "--font-display",
 });
+const mono = JetBrains_Mono({ subsets: ["latin"], variable: "--font-jetbrains-mono" });
 export const metadata: Metadata = {
   title: "Pompeii",
   description: "Objects for desk, kitchen and listening room.",
@@ -45,7 +46,7 @@ export default async function RootLayout({
   return (
     <html
       lang="en"
-      className={`${sans.variable} ${display.variable}`}
+      className={`${sans.variable} ${display.variable} ${mono.variable}`}
       suppressHydrationWarning
     >
       <body className="font-sans antialiased">
diff --git a/src/components/home/hero.tsx b/src/components/home/hero.tsx
index c70479f..455816d 100644
--- a/src/components/home/hero.tsx
+++ b/src/components/home/hero.tsx
@@ -1,122 +1,295 @@
 "use client";
 
-import { useEffect, useState } from "react";
+import { useLayoutEffect, useRef, useState } from "react";
 import Image from "next/image";
 import Link from "next/link";
-import { ArrowRight, ImageOff } from "lucide-react";
-import { buttonVariants } from "@/components/ui/button";
-import {
-  Carousel,
-  CarouselContent,
-  CarouselItem,
-  CarouselNext,
-  CarouselPrevious,
-  type CarouselApi,
-} from "@/components/ui/carousel";
+import gsap from "gsap";
+import { ArrowRight, ChevronRight, Package, Star } from "lucide-react";
 import type { Product } from "@/generated/prisma/client";
-import { formatMoney } from "@/lib/pricing";
 
-const headlines: Record<string, string> = {
-  Audio: "Shop audio and accessories",
-  Lighting: "Sculptural desk lighting",
-  Kitchen: "Precision espresso gear",
-  Workspace: "Modern desk essentials",
+export interface HeroRating {
+  count: number;
+  average: number;
+}
+
+interface HeroProps {
+  slides: Product[];
+  ratings: Record<string, HeroRating>;
+  userName: string | null;
+  audioImage: string | null;
+  audioSaving: number;
+  kitchenImage: string | null;
+}
+
+const headlineMap: Record<string, string> = {
+  Audio: "SHOP AUDIO &\nACCESSORIES",
+  Lighting: "SCULPTURAL\nDESK LIGHTING",
+  Kitchen: "PRECISION\nESPRESSO GEAR",
+  Workspace: "MODERN DESK\nESSENTIALS",
 };
 
-export function Hero({ slides }: { slides: Product[] }) {
-  const [api, setApi] = useState<CarouselApi>();
-  const [current, setCurrent] = useState(0);
+/** Whole-dollar prices drop the ".00", as in v2. */
+function formatPrice(cents: number) {
+  return new Intl.NumberFormat("en-US", {
+    style: "currency",
+    currency: "USD",
+    minimumFractionDigits: cents % 100 === 0 ? 0 : 2,
+  }).format(cents / 100);
+}
+
+export function Hero({
+  slides,
+  ratings,
+  userName,
+  audioImage,
+  audioSaving,
+  kitchenImage,
+}: HeroProps) {
+  const sectionRef = useRef<HTMLElement>(null);
+  const [slideIndex, setSlideIndex] = useState(0);
+
+  // Same entrance as v2's section reveal.
+  useLayoutEffect(() => {
+    const mm = gsap.matchMedia();
+    mm.add("(prefers-reduced-motion: no-preference)", () => {
+      gsap.fromTo(
+        sectionRef.current,
+        { autoAlpha: 0, y: 16 },
+        {
+          autoAlpha: 1,
+          y: 0,
+          duration: 0.6,
+          ease: "power3.out",
+          clearProps: "transform,opacity,visibility",
+        },
+      );
+    });
+    return () => mm.revert();
+  }, []);
 
-  useEffect(() => {
-    if (!api) return;
-    const update = () => setCurrent(api.selectedScrollSnap());
-    update();
-    api.on("select", update).on("reInit", update);
-    return () => {
-      api.off("select", update).off("reInit", update);
-    };
-  }, [api]);
+  const current = slides[slideIndex] ?? slides[0];
+  if (!current) return null;
 
-  if (slides.length === 0) return null;
+  const discount =
+    current.compareAtCents && current.compareAtCents > current.priceCents
+      ? Math.round(((current.compareAtCents - current.priceCents) / current.compareAtCents) * 100)
+      : null;
+  const rating = ratings[current.id];
+  const reviewLabel = rating
+    ? `${rating.count.toLocaleString("en-US")} ${rating.count === 1 ? "review" : "reviews"}`
+    : "No reviews yet";
+  const firstName = userName?.split(" ")[0] || "Guest";
+
+  function viewRecommended() {
+    document.getElementById("recommended")?.scrollIntoView({ behavior: "smooth", block: "start" });
+  }
 
   return (
-    <Carousel setApi={setApi} opts={{ loop: true }} aria-label="Featured categories">
-      <CarouselContent>
-        {slides.map((p, i) => (
-          <CarouselItem key={p.id} inert={i !== current}>
-            <div className="grid h-full overflow-hidden rounded-2xl border bg-muted md:grid-cols-2">
-              <div className="order-2 flex flex-col justify-center gap-5 p-6 md:order-1 md:p-12">
-                <p className="text-sm font-semibold text-primary">{p.category}</p>
-                <h2 className="text-balance text-3xl font-black uppercase leading-tight sm:text-4xl lg:text-5xl">
-                  {headlines[p.category] ?? p.category}
-                </h2>
-                <p className="max-w-[45ch] text-muted-foreground">{p.summary}</p>
-                <p className="flex flex-wrap items-baseline gap-2">
-                  <span className="font-medium">{p.name}</span>
-                  <span className="text-xl font-bold tabular-nums">{formatMoney(p.priceCents)}</span>
-                  {p.compareAtCents && p.compareAtCents > p.priceCents && (
-                    <s className="text-sm text-muted-foreground">{formatMoney(p.compareAtCents)}</s>
-                  )}
+    <section ref={sectionRef} className="-mx-4 -mt-3 px-4 sm:px-6">
+      <div className="rounded-[12px] overflow-hidden border border-[#EAEAE4] dark:border-[#232730]">
+        {/* Hero banner */}
+        <div className="relative bg-[#F4F5F6] dark:bg-[#15181E] px-6 sm:px-10 py-10 sm:py-12 min-h-[340px] flex items-center">
+          {/* Left vertical slide indicator dots */}
+          <div
+            className="hidden sm:flex flex-col items-center gap-3 mr-8 shrink-0"
+            role="tablist"
+            aria-label="Featured slides"
+          >
+            {slides.map((slide, idx) => {
+              const active = idx === slideIndex;
+              return (
+                <button
+                  key={slide.id}
+                  type="button"
+                  role="tab"
+                  aria-selected={active}
+                  aria-label={`Show slide ${idx + 1}: ${slide.name}`}
+                  onClick={() => setSlideIndex(idx)}
+                  className={`transition-all cursor-pointer rounded-full ${
+                    active
+                      ? "w-4 h-4 border-2 border-amber-500 flex items-center justify-center"
+                      : "w-2 h-2 bg-[#C8CBD0] dark:bg-[#3A404D] hover:bg-amber-400"
+                  }`}
+                >
+                  {active && <span className="w-1.5 h-1.5 rounded-full bg-amber-500" />}
+                </button>
+              );
+            })}
+          </div>
+
+          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-center flex-1 min-w-0">
+            {/* Headline column */}
+            <div className="lg:col-span-4 space-y-4">
+              <h1 className="font-display text-3xl sm:text-4xl font-extrabold leading-[1.08] tracking-tight text-[#141517] dark:text-[#F3F4F6] whitespace-pre-line">
+                {headlineMap[current.category] ?? current.category}
+              </h1>
+              <p className="text-xs sm:text-sm text-[#5E626A] dark:text-[#9CA3AF] leading-relaxed max-w-[34ch]">
+                {current.summary}
+              </p>
+              <Link
+                href={`/shop?category=${current.category}`}
+                className="inline-block px-6 py-2 text-xs font-semibold rounded-[4px] border border-[#141517] dark:border-[#E5E7EB] text-[#141517] dark:text-[#F3F4F6] hover:bg-[#141517] hover:text-white dark:hover:bg-[#F3F4F6] dark:hover:text-[#111317] transition-colors cursor-pointer"
+              >
+                View more
+              </Link>
+            </div>
+
+            {/* Floating spotlight card */}
+            <div className="lg:col-span-4 flex justify-center lg:justify-end">
+              <div className="w-full max-w-[270px] bg-white dark:bg-[#1B1F27] border border-[#EAEAE4] dark:border-[#2A2F3A] rounded-[8px] p-5 shadow-sm">
+                <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF]">
+                  {current.category}
+                </p>
+                <p className="mt-1 font-display text-sm font-bold text-[#141517] dark:text-[#F3F4F6]">
+                  {current.name}
                 </p>
-                <div className="flex flex-wrap gap-3">
-                  <Link href={`/products/${p.id}`} className={buttonVariants({ size: "lg" })}>
-                    View product <ArrowRight />
-                  </Link>
-                  <Link
-                    href={`/shop?category=${p.category}`}
-                    className={buttonVariants({ variant: "outline", size: "lg" })}
-                  >
-                    Shop {p.category.toLowerCase()}
-                  </Link>
+                <div className="mt-2 flex items-center gap-1.5 text-[11px]">
+                  <span className="inline-flex items-center gap-0.5 text-amber-500">
+                    {Array.from({ length: 5 }).map((_, i) => (
+                      <Star
+                        key={i}
+                        className={`w-3 h-3 ${i < Math.round(rating?.average ?? 0) ? "fill-amber-500" : ""}`}
+                        aria-hidden="true"
+                      />
+                    ))}
+                  </span>
+                  <span className="text-[#5E626A] dark:text-[#9CA3AF] tabular-nums">
+                    {reviewLabel}
+                  </span>
+                </div>
+                <div className="mt-3 flex items-baseline gap-2">
+                  <span className="font-mono text-base font-bold tabular-nums text-[#141517] dark:text-[#F3F4F6]">
+                    {formatPrice(current.priceCents)}
+                  </span>
+                  {discount !== null && current.compareAtCents && (
+                    <span className="font-mono text-xs line-through tabular-nums text-[#7A7F87] dark:text-[#6B7280]">
+                      {formatPrice(current.compareAtCents)}
+                    </span>
+                  )}
                 </div>
+                <Link
+                  href={`/products/${current.id}`}
+                  className="mt-3 inline-flex items-center gap-2 text-xs font-medium text-[#141517] dark:text-[#F3F4F6] hover:text-amber-700 dark:hover:text-amber-400 cursor-pointer"
+                >
+                  <span>View more</span>
+                  <ArrowRight className="w-3.5 h-3.5" aria-hidden="true" />
+                </Link>
               </div>
+            </div>
 
-              <div className="relative order-1 aspect-4/3 md:order-2 md:aspect-square">
-                {p.imageUrl ? (
+            {/* Hero studio visual with circular amber discount tag */}
+            <div className="lg:col-span-4 relative flex justify-center">
+              <Link
+                href={`/products/${current.id}`}
+                aria-label={`Inspect ${current.name}`}
+                className="relative block w-full max-w-[340px] aspect-[4/3] rounded-[12px] overflow-hidden bg-[#EAEAE4] dark:bg-[#21252F] cursor-pointer group"
+              >
+                {current.imageUrl && (
                   <Image
-                    src={p.imageUrl}
-                    alt={p.name}
+                    key={current.id}
+                    src={current.imageUrl}
+                    alt={current.name}
                     fill
-                    loading={i === 0 ? "eager" : "lazy"}
-                    fetchPriority={i === 0 ? "high" : "auto"}
-                    sizes="(min-width: 1280px) 620px, (min-width: 768px) 50vw, 100vw"
-                    className="object-cover"
+                    loading="eager"
+                    fetchPriority="high"
+                    sizes="340px"
+                    className="object-cover transition-transform duration-300 group-hover:scale-[1.04]"
                   />
-                ) : (
-                  <div className="flex h-full items-center justify-center text-muted-foreground">
-                    <ImageOff aria-label="No image available" />
-                  </div>
                 )}
-              </div>
+              </Link>
+              {discount !== null && (
+                <span className="absolute -top-2 right-2 sm:right-6 w-12 h-12 rounded-full bg-amber-400 text-[#141517] font-mono text-xs font-bold flex items-center justify-center shadow-md tabular-nums">
+                  -{discount}%
+                </span>
+              )}
+            </div>
+          </div>
+        </div>
+
+        {/* Attached personalization & quick-access bar */}
+        <div className="bg-[#FAF4EE] dark:bg-[#191614] border-t border-[#ECE4DC] dark:border-[#2A2622] px-4 sm:px-8 py-4 grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 items-center">
+          <button
+            type="button"
+            onClick={viewRecommended}
+            className="flex items-center gap-3 text-left group cursor-pointer"
+          >
+            <div className="w-11 h-11 rounded-full bg-[#141517] dark:bg-amber-500 text-white dark:text-[#111317] font-display font-bold text-sm flex items-center justify-center shrink-0">
+              {firstName.slice(0, 1).toUpperCase()}
+            </div>
+            <div className="min-w-0">
+              <p className="text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] group-hover:text-amber-700 dark:group-hover:text-amber-400 leading-snug">
+                Hi, {firstName}, recommendations for you
+              </p>
+            </div>
+          </button>
+
+          <Link
+            href="/account"
+            className="flex items-center gap-3 text-left group cursor-pointer"
+          >
+            <div className="w-11 h-11 rounded-[8px] bg-[#E7D8C5] dark:bg-[#2A241E] text-[#5C442B] dark:text-amber-300 flex items-center justify-center shrink-0">
+              <Package className="w-5 h-5" aria-hidden="true" />
+            </div>
+            <div>
+              <p className="text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] group-hover:text-amber-700 dark:group-hover:text-amber-400">
+                Your Orders
+              </p>
+              <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF]">
+                View your orders
+              </p>
+            </div>
+          </Link>
+
+          <Link
+            href="/shop?category=Audio"
+            className="flex items-center gap-3 text-left group cursor-pointer"
+          >
+            <div className="w-11 h-11 relative rounded-[8px] overflow-hidden bg-[#ECECE7] dark:bg-[#232730] shrink-0">
+              {audioImage && (
+                <Image src={audioImage} alt="" fill sizes="44px" className="object-cover" />
+              )}
+            </div>
+            <div>
+              <p className="text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] group-hover:text-amber-700 dark:group-hover:text-amber-400">
+                Audio Gear
+              </p>
+              <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF]">
+                {audioSaving > 0 ? `Save up to ${audioSaving}%` : "Shop audio"}
+              </p>
             </div>
-          </CarouselItem>
-        ))}
-      </CarouselContent>
+          </Link>
+
+          <div className="flex items-center justify-between gap-2">
+            <Link
+              href="/shop?category=Kitchen"
+              className="flex items-center gap-3 text-left group cursor-pointer"
+            >
+              <div className="w-11 h-11 relative rounded-[8px] overflow-hidden bg-[#ECECE7] dark:bg-[#232730] shrink-0">
+                {kitchenImage && (
+                  <Image src={kitchenImage} alt="" fill sizes="44px" className="object-cover" />
+                )}
+              </div>
+              <div>
+                <p className="text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] group-hover:text-amber-700 dark:group-hover:text-amber-400">
+                  Home &amp; Kitchen
+                </p>
+                <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF]">
+                  Espresso editions
+                </p>
+              </div>
+            </Link>
 
-      <div className="mt-4 flex items-center justify-between">
-        <div className="flex">
-          {slides.map((p, i) => (
             <button
-              key={p.id}
               type="button"
-              onClick={() => api?.scrollTo(i)}
-              aria-label={`Show ${p.category}`}
-              aria-current={i === current}
-              className="p-1.5"
+              onClick={() => setSlideIndex((i) => (i + 1) % slides.length)}
+              aria-label="Next featured slide"
+              className="w-8 h-8 rounded-full border border-[#D4CFC7] dark:border-[#3A3530] flex items-center justify-center text-[#141517] dark:text-[#F3F4F6] hover:border-amber-500 shrink-0 cursor-pointer"
             >
-              <span
-                className={`block h-2 rounded-full transition-all ${
-                  i === current ? "w-8 bg-primary" : "w-2 bg-border"
-                }`}
-              />
+              <ChevronRight className="w-4 h-4" aria-hidden="true" />
             </button>
-          ))}
-        </div>
-        <div className="flex gap-2">
-          <CarouselPrevious className="static translate-y-0" />
-          <CarouselNext className="static translate-y-0" />
+          </div>
         </div>
       </div>
-    </Carousel>
+    </section>
   );
-}
\ No newline at end of file
+}
PATCH_EOF_7F3A91

echo "Checking whether the patch can be applied..."
if ! git apply --check "$PATCH_FILE"; then
  echo "Error: The patch could not be applied cleanly. No changes were applied." >&2
  exit 1
fi

echo "Applying patch..."
git apply "$PATCH_FILE"

echo "Patch applied successfully."
git status --short
