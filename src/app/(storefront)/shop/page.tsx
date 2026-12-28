import Link from "next/link";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { ProductCard } from "@/components/product/product-card";
import { getProducts } from "@/server/products";

export const dynamic = "force-dynamic";
const categories = ["All", "Audio", "Lighting", "Kitchen", "Workspace"];

export default async function ShopPage({ searchParams }: { searchParams: Promise<{ category?: string; q?: string; deals?: string }> }) {
  const { category, q, deals } = await searchParams;
  const query = typeof q === "string" ? q.trim().slice(0, 80) : "";
  const products = await getProducts(categories.slice(1).find((c) => c === category), query, deals === "1");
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
      <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-4 xl:grid-cols-5">
        {products.map((p) => <ProductCard key={p.id} product={p} />)}
      </div>
    </>
  );
}
