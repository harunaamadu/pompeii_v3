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
