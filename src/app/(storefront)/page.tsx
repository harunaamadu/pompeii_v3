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
    <div className="flex flex-col space-y-16">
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
        <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-4 xl:grid-cols-5">
          {products.slice(0, 3).map((p) => <ProductCard key={p.id} product={p} />)}
        </div>
      </section>
    </div>
  );
}
