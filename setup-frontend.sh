#!/usr/bin/env bash
# Run from the project root. Existing files are saved as *.bak first.
set -euo pipefail
[ -f package.json ] || { echo "Run this in the project root."; exit 1; }

write() { mkdir -p "$(dirname "$1")"; if [ -f "$1" ]; then cp "$1" "$1.$(date +%s).bak"; fi; cat > "$1"; echo "wrote $1"; }

write 'src/app/layout.tsx' <<'EOF'
import type { Metadata } from "next";
import { Lato, Montserrat } from "next/font/google";
import { Header } from "@/components/layout/header";
import { CartSheet } from "@/components/cart/cart-sheet";
import { auth } from "@/auth";
import { Footer } from "@/components/layout/footer";
import { ThemeProvider } from "@/components/layout/theme-provider";
import "./globals.css";

const sans = Montserrat({ subsets: ["latin"], variable: "--font-sans" });
const display = Lato({ subsets: ["latin"], weight: ["700", "900"], variable: "--font-display" });
export const metadata: Metadata = { title: "Pompeii", description: "Objects for desk, kitchen and listening room." };

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const session = await auth();
  return (
    <html lang="en" className={`${sans.variable} ${display.variable}`} suppressHydrationWarning>
      <body className="font-sans antialiased">
        <ThemeProvider>
        <Header signedIn={Boolean(session?.user)} />
        <main className="mx-auto max-w-6xl px-4 py-8">{children}</main>
        <Footer />
        <CartSheet />
        </ThemeProvider>
      </body>
    </html>
  );
}
EOF

write 'src/app/page.tsx' <<'EOF'
import Image from "next/image";
import Link from "next/link";
import { Hero } from "@/components/home/hero";
import { ProductCard } from "@/components/product/product-card";
import { getProducts } from "@/server/products";

export const dynamic = "force-dynamic";

export default async function HomePage() {
  const products = await getProducts();
  // One representative product per category.
  const slides = [...new Map(products.map((p) => [p.category, p])).values()];

  return (
    <div className="space-y-16">
      <h1 className="sr-only">Pompeii</h1>
      <Hero slides={slides} />

      <section>
        <h2 className="mb-4 text-2xl font-bold">Shop by category</h2>
        <div className="grid grid-cols-2 gap-4 md:grid-cols-4">
          {slides.map((p) => (
            <Link key={p.category} href={`/shop?category=${p.category}`} className="space-y-2">
              {p.imageUrl && <Image src={p.imageUrl} alt="" width={400} height={400} className="aspect-square w-full rounded-md object-cover" />}
              <p className="font-semibold">{p.category}</p>
            </Link>
          ))}
        </div>
      </section>

      <section className="border-y py-10 text-center">
        <h2 className="text-3xl font-black uppercase">Pompeii delivers to you</h2>
        <p className="text-muted-foreground mt-2">Free shipping on orders of $150 or more.</p>
      </section>

      <section>
        <h2 className="mb-4 text-2xl font-bold">From the collection</h2>
        <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
          {products.slice(0, 3).map((p) => <ProductCard key={p.id} product={p} />)}
        </div>
      </section>
    </div>
  );
}
EOF

write 'src/app/shop/page.tsx' <<'EOF'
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
      <form action="/shop" role="search" className="mt-4 flex max-w-md gap-2">
        {category && <input type="hidden" name="category" value={category} />}
        <Input key={query} name="q" type="search" defaultValue={query} placeholder="Search products" aria-label="Search products" />
        <Button>Search</Button>
      </form>
      <nav className="my-6 flex flex-wrap gap-4 text-sm">
        {categories.map((c) => (
          <Link key={c} href={{ pathname: "/shop", query: { ...(c !== "All" && { category: c }), ...(query && { q: query }) } }} className={c === (category ?? "All") ? "font-semibold underline" : ""}>{c}</Link>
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

write 'src/app/loading.tsx' <<'EOF'
import { Skeleton } from "@/components/ui/skeleton";

export default function Loading() {
  return (
    <div role="status" aria-label="Loading" className="space-y-6">
      <Skeleton className="h-80 w-full" />
      <Skeleton className="h-40 w-full" />
    </div>
  );
}
EOF

write 'src/app/not-found.tsx' <<'EOF'
import Link from "next/link";

export default function NotFound() {
  return (
    <div className="space-y-4 py-16 text-center">
      <h1 className="text-3xl font-bold">Page not found</h1>
      <Link href="/shop" className="underline">Browse the shop</Link>
    </div>
  );
}
EOF

write 'src/components/layout/header.tsx' <<'EOF'
"use client";
import Link from "next/link";
import { useEffect } from "react";
import { ShoppingBag } from "lucide-react";
import { ThemeToggle } from "@/components/layout/theme-toggle";
import { Button } from "@/components/ui/button";
import { useCart } from "@/stores/cart";

export function Header({ signedIn }: { signedIn: boolean }) {
  const count = useCart((s) => s.lines.reduce((n, l) => n + l.quantity, 0));
  const setOpen = useCart((s) => s.setOpen);
  useEffect(() => void useCart.persist.rehydrate(), []);
  return (
    <header className="border-b">
      <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-4 py-3">
        <Link href="/" className="text-xl font-semibold">Pompeii</Link>
        <div className="flex items-center gap-4">
          <Link href="/shop" className="text-sm">Shop</Link>
          <ThemeToggle />
          <Link href="/wishlist" className="text-sm">Wishlist</Link>
          <Link href={signedIn ? "/account" : "/sign-in"} className="text-sm">{signedIn ? "Account" : "Sign in"}</Link>
          <Button variant="outline" onClick={() => setOpen(true)}><ShoppingBag /> Cart ({count})</Button>
        </div>
      </div>
    </header>
  );
}
EOF

write 'src/components/layout/footer.tsx' <<'EOF'
import Link from "next/link";

const links = [["Shop", "/shop"], ["Wishlist", "/wishlist"], ["Your account", "/account"]];

export function Footer() {
  return (
    <footer className="mt-16 border-t">
      <div className="mx-auto flex max-w-6xl flex-wrap justify-between gap-4 px-4 py-8 text-sm">
        <p>© {new Date().getFullYear()} Pompeii</p>
        <nav className="flex gap-4">
          {links.map(([label, href]) => <Link key={href} href={href}>{label}</Link>)}
        </nav>
      </div>
    </footer>
  );
}
EOF

write 'src/components/layout/theme-provider.tsx' <<'EOF'
"use client";
import { ThemeProvider as NextThemes } from "next-themes";

export function ThemeProvider({ children }: { children: React.ReactNode }) {
  return <NextThemes attribute="class" defaultTheme="system" enableSystem disableTransitionOnChange>{children}</NextThemes>;
}
EOF

write 'src/components/layout/theme-toggle.tsx' <<'EOF'
"use client";
import { Moon, Sun } from "lucide-react";
import { useTheme } from "next-themes";
import { Button } from "@/components/ui/button";

export function ThemeToggle() {
  const { resolvedTheme, setTheme } = useTheme();
  return (
    <Button variant="ghost" size="icon" aria-label="Toggle dark mode" onClick={() => setTheme(resolvedTheme === "dark" ? "light" : "dark")}>
      <Sun className="hidden dark:block" />
      <Moon className="dark:hidden" />
    </Button>
  );
}
EOF

write 'src/components/home/hero.tsx' <<'EOF'
import Image from "next/image";
import Link from "next/link";
import { Button } from "@/components/ui/button";
import { Carousel, CarouselContent, CarouselItem, CarouselNext, CarouselPrevious } from "@/components/ui/carousel";
import type { Product } from "@/generated/prisma/client";

const headlines: Record<string, string> = {
  Audio: "Shop audio and accessories",
  Lighting: "Sculptural desk lighting",
  Kitchen: "Precision espresso gear",
  Workspace: "Modern desk essentials",
};

export function Hero({ slides }: { slides: Product[] }) {
  return (
    <Carousel opts={{ loop: true }} aria-label="Featured categories">
      <CarouselContent>
        {slides.map((p, i) => (
          <CarouselItem key={p.id}>
            <div className="bg-muted grid items-center gap-6 rounded-lg p-6 md:grid-cols-2 md:p-12">
              <div className="space-y-4">
                <h2 className="text-4xl font-black uppercase leading-tight md:text-5xl">{headlines[p.category] ?? p.category}</h2>
                <p className="text-muted-foreground max-w-[40ch]">{p.summary}</p>
                <Link href={`/shop?category=${p.category}`} className="inline-block">
                  <Button variant="outline" tabIndex={-1}>View more</Button>
                </Link>
              </div>
              {p.imageUrl && <Image src={p.imageUrl} alt={p.name} width={700} height={700} priority={i === 0} className="aspect-square w-full rounded-md object-cover" />}
            </div>
          </CarouselItem>
        ))}
      </CarouselContent>
      <div className="mt-4 flex justify-end gap-2">
        <CarouselPrevious className="static translate-y-0" />
        <CarouselNext className="static translate-y-0" />
      </div>
    </Carousel>
  );
}
EOF

npm install next-themes
npx shadcn@latest add carousel skeleton
grep -q "var(--font-display)" src/app/globals.css || printf '\nh1, h2, h3 { font-family: var(--font-display), sans-serif; }\n' >> src/app/globals.css
echo 'Done. Run: npm run dev'
