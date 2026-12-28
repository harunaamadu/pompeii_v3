"use client";

import { useState } from "react";
import Image from "next/image";
import Link from "next/link";
import { ChevronLeft, ChevronRight } from "lucide-react";
import { SectionReveal } from "@/components/motions/section-reveal";
import { ProductPlate } from "@/components/product/product-plate";

export interface QuickDeal {
  id: string;
  title: string;
  subtitle: string;
  imageUrl: string | null;
}

const arrowClass =
  "w-8 h-8 rounded-full border border-[#D4CFC7] dark:border-[#3A3530] flex items-center justify-center text-[#141517] dark:text-[#F3F4F6] hover:border-amber-500 shrink-0 cursor-pointer";

export function QuickDealsStrip({ deals }: { deals: QuickDeal[] }) {
  const [offset, setOffset] = useState(0);
  if (deals.length === 0) return null;

  const visible = Array.from(
    { length: Math.min(4, deals.length) },
    (_, i) => deals[(offset + i) % deals.length],
  );
  const move = (step: number) => setOffset((o) => (o + step + deals.length) % deals.length);

  return (
    <SectionReveal className="-mx-4 px-4 pt-10 sm:px-6">
      <div className="bg-[#FAF4EE] dark:bg-[#191614] border border-[#ECE4DC] dark:border-[#2A2622] rounded-[12px] px-3 sm:px-5 py-4 flex items-center gap-3">
        <button
          type="button"
          onClick={() => move(-1)}
          aria-label="Previous quick deals"
          className={arrowClass}
        >
          <ChevronLeft className="w-4 h-4" aria-hidden="true" />
        </button>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 flex-1 min-w-0">
          {visible.map((deal) => (
            <Link
              key={deal.id}
              href={`/products/${deal.id}`}
              className="flex items-center gap-3 p-2 rounded-[8px] hover:bg-white/70 dark:hover:bg-[#23201D] transition-colors"
            >
              <div className="relative w-12 h-10 rounded-[6px] overflow-hidden bg-[#ECECE7] dark:bg-[#232730] shrink-0 [&>div]:p-0.5 [&_text]:hidden">
                {deal.imageUrl ? (
                  <Image src={deal.imageUrl} alt="" fill sizes="96px" className="object-cover" />
                ) : (
                  <ProductPlate productId={deal.id} name={deal.title} />
                )}
              </div>
              <div className="min-w-0">
                <p className="text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] truncate">
                  {deal.title}
                </p>
                <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF]">{deal.subtitle}</p>
              </div>
            </Link>
          ))}
        </div>

        <button type="button" onClick={() => move(1)} aria-label="Next quick deals" className={arrowClass}>
          <ChevronRight className="w-4 h-4" aria-hidden="true" />
        </button>
      </div>
    </SectionReveal>
  );
}