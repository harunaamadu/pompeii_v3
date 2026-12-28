"use client";

import { useEffect, useState } from "react";
import Image from "next/image";
import Link from "next/link";
import { ArrowRight, ImageOff } from "lucide-react";
import { buttonVariants } from "@/components/ui/button";
import {
  Carousel,
  CarouselContent,
  CarouselItem,
  CarouselNext,
  CarouselPrevious,
  type CarouselApi,
} from "@/components/ui/carousel";
import type { Product } from "@/generated/prisma/client";
import { formatMoney } from "@/lib/pricing";

const headlines: Record<string, string> = {
  Audio: "Shop audio and accessories",
  Lighting: "Sculptural desk lighting",
  Kitchen: "Precision espresso gear",
  Workspace: "Modern desk essentials",
};

export function Hero({ slides }: { slides: Product[] }) {
  const [api, setApi] = useState<CarouselApi>();
  const [current, setCurrent] = useState(0);

  useEffect(() => {
    if (!api) return;
    const update = () => setCurrent(api.selectedScrollSnap());
    update();
    api.on("select", update).on("reInit", update);
    return () => {
      api.off("select", update).off("reInit", update);
    };
  }, [api]);

  if (slides.length === 0) return null;

  return (
    <Carousel setApi={setApi} opts={{ loop: true }} aria-label="Featured categories">
      <CarouselContent>
        {slides.map((p, i) => (
          <CarouselItem key={p.id} inert={i !== current}>
            <div className="grid h-full overflow-hidden rounded-2xl border bg-muted md:grid-cols-2">
              <div className="order-2 flex flex-col justify-center gap-5 p-6 md:order-1 md:p-12">
                <p className="text-sm font-semibold text-primary">{p.category}</p>
                <h2 className="text-balance text-3xl font-black uppercase leading-tight sm:text-4xl lg:text-5xl">
                  {headlines[p.category] ?? p.category}
                </h2>
                <p className="max-w-[45ch] text-muted-foreground">{p.summary}</p>
                <p className="flex flex-wrap items-baseline gap-2">
                  <span className="font-medium">{p.name}</span>
                  <span className="text-xl font-bold tabular-nums">{formatMoney(p.priceCents)}</span>
                  {p.compareAtCents && p.compareAtCents > p.priceCents && (
                    <s className="text-sm text-muted-foreground">{formatMoney(p.compareAtCents)}</s>
                  )}
                </p>
                <div className="flex flex-wrap gap-3">
                  <Link href={`/products/${p.id}`} className={buttonVariants({ size: "lg" })}>
                    View product <ArrowRight />
                  </Link>
                  <Link
                    href={`/shop?category=${p.category}`}
                    className={buttonVariants({ variant: "outline", size: "lg" })}
                  >
                    Shop {p.category.toLowerCase()}
                  </Link>
                </div>
              </div>

              <div className="relative order-1 aspect-4/3 md:order-2 md:aspect-square">
                {p.imageUrl ? (
                  <Image
                    src={p.imageUrl}
                    alt={p.name}
                    fill
                    loading={i === 0 ? "eager" : "lazy"}
                    fetchPriority={i === 0 ? "high" : "auto"}
                    sizes="(min-width: 1280px) 620px, (min-width: 768px) 50vw, 100vw"
                    className="object-cover"
                  />
                ) : (
                  <div className="flex h-full items-center justify-center text-muted-foreground">
                    <ImageOff aria-label="No image available" />
                  </div>
                )}
              </div>
            </div>
          </CarouselItem>
        ))}
      </CarouselContent>

      <div className="mt-4 flex items-center justify-between">
        <div className="flex">
          {slides.map((p, i) => (
            <button
              key={p.id}
              type="button"
              onClick={() => api?.scrollTo(i)}
              aria-label={`Show ${p.category}`}
              aria-current={i === current}
              className="p-1.5"
            >
              <span
                className={`block h-2 rounded-full transition-all ${
                  i === current ? "w-8 bg-primary" : "w-2 bg-border"
                }`}
              />
            </button>
          ))}
        </div>
        <div className="flex gap-2">
          <CarouselPrevious className="static translate-y-0" />
          <CarouselNext className="static translate-y-0" />
        </div>
      </div>
    </Carousel>
  );
}