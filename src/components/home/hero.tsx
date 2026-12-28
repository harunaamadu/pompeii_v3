"use client";

import { useLayoutEffect, useRef, useState } from "react";
import Image from "next/image";
import Link from "next/link";
import gsap from "gsap";
import { ArrowRight, ChevronRight, Package, Star } from "lucide-react";
import type { Product } from "@/generated/prisma/client";
import { Button } from "../ui/button";
import { Badge } from "../ui/badge";

export interface HeroRating {
  count: number;
  average: number;
}

interface HeroProps {
  slides: Product[];
  ratings: Record<string, HeroRating>;
  userName: string | null;
  audioImage: string | null;
  audioSaving: number;
  kitchenImage: string | null;
}

const headlineMap: Record<string, string> = {
  Audio: "SHOP AUDIO &\nACCESSORIES",
  Lighting: "SCULPTURAL\nDESK LIGHTING",
  Kitchen: "PRECISION\nESPRESSO GEAR",
  Workspace: "MODERN DESK\nESSENTIALS",
};

/** Whole-dollar prices drop the ".00", as in v2. */
function formatPrice(cents: number) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    minimumFractionDigits: cents % 100 === 0 ? 0 : 2,
  }).format(cents / 100);
}

export function Hero({
  slides,
  ratings,
  userName,
  audioImage,
  audioSaving,
  kitchenImage,
}: HeroProps) {
  const sectionRef = useRef<HTMLElement>(null);
  const [slideIndex, setSlideIndex] = useState(0);

  // Same entrance as v2's section reveal.
  useLayoutEffect(() => {
    const mm = gsap.matchMedia();
    mm.add("(prefers-reduced-motion: no-preference)", () => {
      gsap.fromTo(
        sectionRef.current,
        { autoAlpha: 0, y: 16 },
        {
          autoAlpha: 1,
          y: 0,
          duration: 0.6,
          ease: "power3.out",
          clearProps: "transform,opacity,visibility",
        },
      );
    });
    return () => mm.revert();
  }, []);

  const current = slides[slideIndex] ?? slides[0];
  if (!current) return null;

  const discount =
    current.compareAtCents && current.compareAtCents > current.priceCents
      ? Math.round(
          ((current.compareAtCents - current.priceCents) /
            current.compareAtCents) *
            100,
        )
      : null;
  const rating = ratings[current.id];
  const reviewLabel = rating
    ? `${rating.count.toLocaleString("en-US")} ${rating.count === 1 ? "review" : "reviews"}`
    : "No reviews yet";
  const firstName = userName?.split(" ")[0] || "Guest";

  function viewRecommended() {
    document
      .getElementById("recommended")
      ?.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  return (
    <section ref={sectionRef} className="-mx-4 -mt-3 px-4 sm:px-6">
      <div className="rounded-2xl overflow-hidden border border-border/30">
        {/* Hero banner */}
        <div className="relative bg-muted px-6 sm:px-10 py-10 sm:py-12 min-h-90 flex items-center">
          {/* Left vertical slide indicator dots */}
          <div
            className="hidden sm:flex flex-col items-center gap-3 mr-8 shrink-0"
            role="tablist"
            aria-label="Featured slides"
          >
            {slides.map((slide, idx) => {
              const active = idx === slideIndex;
              return (
                <button
                  key={slide.id}
                  type="button"
                  role="tab"
                  aria-selected={active}
                  aria-label={`Show slide ${idx + 1}: ${slide.name}`}
                  onClick={() => setSlideIndex(idx)}
                  className={`transition-all cursor-pointer rounded-full ${
                    active
                      ? "w-4 h-4 border-2 border-primary flex items-center justify-center"
                      : "w-2 h-2 bg-muted-foreground/40 dark:bg-[#3A404D] hover:bg-primary"
                  }`}
                >
                  {active && (
                    <span className="w-1.5 h-1.5 rounded-full bg-primary" />
                  )}
                </button>
              );
            })}
          </div>

          <div className="group/card grid grid-cols-1 lg:grid-cols-12 lg:grid-rows-1 gap-8 items-center flex-1 min-w-0">
            {/* Headline column */}
            <div className="lg:col-span-4 lg:row-start-1 space-y-4">
              <h1 className="font-display text-3xl sm:text-4xl font-extrabold leading-[1.08] tracking-tight whitespace-pre-line">
                {headlineMap[current.category] ?? current.category}
              </h1>
              <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed max-w-[34ch]">
                {current.summary}
              </p>
              <Button variant="outline" size="lg" asChild>
                <Link
                  href={`/shop?category=${current.category}`}
                  className="inline-block px-6 py-2 text-xs font-semibold hover:bg-primary hover:text-primary-foreground"
                >
                  View more
                </Link>
              </Button>
            </div>

            {/* Floating spotlight card */}
            <div className="relative lg:col-span-4 lg:col-start-5 lg:row-start-1 flex justify-center lg:justify-end z-10">
              <div className="w-full max-w-68 bg-card border border-border rounded-lg p-5 shadow-sm">
                <p className="text-xs">{current.category}</p>
                <Link
                  href={`/products/${current.id}`}
                  aria-label={`Inspect ${current.name}`}
                  className="relative block w-full rounded-[12px] group-hover/card:text-primary transition-colors"
                >
                  <h4 className="mt-1 text-sm font-bold">{current.name}</h4>
                </Link>
                <div className="mt-2 flex items-center gap-1.5 text-[11px]">
                  <span className="inline-flex items-center gap-0.5 text-amber-500">
                    {Array.from({ length: 5 }).map((_, i) => (
                      <Star
                        key={i}
                        className={`size-3.5 ${i < Math.round(rating?.average ?? 0) ? "fill-amber-500" : ""}`}
                        aria-hidden="true"
                      />
                    ))}
                  </span>
                  <span className="text-muted-foreground tabular-nums">
                    {reviewLabel}
                  </span>
                </div>
                <div className="mt-3 flex items-baseline gap-2">
                  <span className="font-mono text-base font-bold tabular-nums">
                    {formatPrice(current.priceCents)}
                  </span>
                  {discount !== null && current.compareAtCents && (
                    <span className="font-mono text-xs line-through tabular-nums text-muted-foreground">
                      {formatPrice(current.compareAtCents)}
                    </span>
                  )}
                </div>
                <Link
                  href={`/products/${current.id}`}
                  className="mt-3 inline-flex items-center gap-2 text-xs font-medium text-[#141517] dark:text-[#F3F4F6] hover:text-amber-700 dark:hover:text-amber-400 cursor-pointer"
                >
                  <span>View more</span>
                  <ArrowRight className="w-3.5 h-3.5" aria-hidden="true" />
                </Link>
              </div>
              {discount !== null && (
                <Badge className="absolute -top-6 right-2 sm:right-6 size-12 rounded-full font-mono text-sm font-bold shadow-md tabular-nums">
                  -{discount}%
                </Badge>
              )}
            </div>

            {/* Hero studio visual with circular amber discount tag */}
            <div className="lg:col-start-7 lg:col-end-13 lg:row-start-1 relative flex justify-center">
              <Link
                href={`/products/${current.id}`}
                aria-label={`Inspect ${current.name}`}
                className="relative block w-full max-w-85 aspect-4/3 rounded-[12px] overflow-hidden bg-muted cursor-pointer group"
              >
                {current.imageUrl && (
                  <Image
                    key={current.id}
                    src={current.imageUrl}
                    alt={current.name}
                    fill
                    loading="eager"
                    fetchPriority="high"
                    sizes="340px"
                    className="object-cover transition-transform duration-300 group-hover:scale-[1.04]"
                  />
                )}
              </Link>
            </div>
          </div>
        </div>

        {/* Attached personalization & quick-access bar */}
        <div className="bg-primary/10 border-t border-border px-4 sm:px-8 py-4 grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 items-center">
          <button
            type="button"
            onClick={viewRecommended}
            className="flex items-center gap-3 text-left group cursor-pointer"
          >
            <div className="size-11 rounded-full bg-foreground dark:bg-primary text-neutral-100 dark:text-primary-foreground font-display font-bold text-sm flex items-center justify-center shrink-0">
              {firstName.slice(0, 1).toUpperCase()}
            </div>
            <div className="min-w-0">
              <p className="text-xs font-semibold group-hover:text-primary leading-snug">
                Hi, {firstName}, recommendations for you
              </p>
            </div>
          </button>

          <Link
            href="/account"
            className="flex items-center gap-3 text-left group cursor-pointer"
          >
            <div className="size-11 rounded-lg bg-primary/20 text-primary flex items-center justify-center shrink-0">
              <Package className="w-5 h-5" aria-hidden="true" />
            </div>
            <div>
              <p className="text-xs font-semibold group-hover:text-primary transition-colors">
                Your Orders
              </p>
              <p className="text-xs text-muted-foreground">
                View your orders
              </p>
            </div>
          </Link>

          <Link
            href="/shop?category=Audio"
            className="flex items-center gap-3 text-left group cursor-pointer"
          >
            <div className="size-11 relative rounded-[8px] overflow-hidden bg-muted shrink-0">
              {audioImage && (
                <Image
                  src={audioImage}
                  alt=""
                  fill
                  sizes="44px"
                  className="object-cover"
                />
              )}
            </div>
            <div>
              <p className="text-xs font-semibold group-hover:text-primary transition-colors">
                Audio Gear
              </p>
              <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF]">
                {audioSaving > 0 ? `Save up to ${audioSaving}%` : "Shop audio"}
              </p>
            </div>
          </Link>

          <div className="flex items-center justify-between gap-2">
            <Link
              href="/shop?category=Kitchen"
              className="flex items-center gap-3 text-left group cursor-pointer"
            >
              <div className="size-11 relative rounded-[8px] overflow-hidden bg-muted shrink-0">
                {kitchenImage && (
                  <Image
                    src={kitchenImage}
                    alt=""
                    fill
                    sizes="44px"
                    className="object-cover"
                  />
                )}
              </div>
              <div>
                <p className="text-xs font-semibold group-hover:text-primary transition-colors">
                  Home &amp; Kitchen
                </p>
                <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF]">
                  Espresso editions
                </p>
              </div>
            </Link>

            <Button
              variant="outline"
              size="icon-lg"
              onClick={() => setSlideIndex((i) => (i + 1) % slides.length)}
              aria-label="Next featured slide"
              className="size-8 rounded-full shrink-0"
            >
              <ChevronRight className="w-4 h-4" aria-hidden="true" />
            </Button>
          </div>
        </div>
      </div>
    </section>
  );
}
