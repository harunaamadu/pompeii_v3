import Image from "next/image";
import Link from "next/link";
import { ArrowRight } from "lucide-react";
import { SectionReveal } from "@/components/motions/section-reveal";
import type { Product } from "@/generated/prisma/client";

export function DualPromoBanners({ products }: { products: Product[] }) {
  const speaker = products.find((p) => p.id === "solis-wool-speaker");
  const lamp = products.find((p) => p.id === "alabaster-dome-lamp");

  return (
    <SectionReveal className="-mx-4 px-4 pt-8 lg:pt-16 sm:px-6">
      <div
        data-reveal-stagger
        className="grid grid-cols-1 md:grid-cols-2 gap-5"
      >
        <PromoBanner
          title="Pompeii Essentials"
          text="Shop everyday audio monitors, aluminum hubs, and limited studio releases."
          href="/shop?category=Audio"
          image={speaker}
          className="bg-[#FAF4EE] dark:bg-[#191614] border-[#ECE4DC] dark:border-[#2A2622]"
        />
        <PromoBanner
          title="Deals & Promotions"
          text="Explore live savings across lighting, keyboards, and countertop espresso."
          href="/shop?deals=1"
          image={lamp}
          className="bg-[#F4F5F6] dark:bg-[#15181E] border-[#E5E7EB] dark:border-[#252A34]"
        />
      </div>
    </SectionReveal>
  );
}

function PromoBanner({
  title,
  text,
  href,
  image,
  className,
}: {
  title: string;
  text: string;
  href: string;
  image?: Product;
  className: string;
}) {
  return (
    <div
      className={`flex items-center justify-between gap-4 border rounded-[12px] p-6 overflow-hidden ${className}`}
    >
      <div className="space-y-2 max-w-60">
        <h3 className="font-display text-base font-bold text-[#141517] dark:text-[#F3F4F6]">
          {title}
        </h3>
        <p className="text-xs text-[#5E626A] dark:text-[#9CA3AF] leading-relaxed">
          {text}
        </p>
        <Link
          href={href}
          aria-label={`See more: ${title}`}
          className="pt-1 inline-flex items-center gap-2 text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] hover:text-amber-700 dark:hover:text-amber-400"
        >
          <span>See more</span>
          <ArrowRight className="w-3.5 h-3.5" aria-hidden="true" />
        </Link>
      </div>
      <div className="relative w-32 sm:w-40 aspect-4/3 rounded-[8px] overflow-hidden bg-[#ECECE7] dark:bg-[#232730] shrink-0">
        {image?.imageUrl && (
          <Image
            src={image.imageUrl}
            alt={image.name}
            fill
            sizes="160px"
            className="object-cover"
          />
        )}
      </div>
    </div>
  );
}
