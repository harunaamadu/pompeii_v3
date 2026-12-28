import Image from "next/image";
import Link from "next/link";
import { ArrowRight, ChevronRight } from "lucide-react";
import { SectionReveal } from "@/components/motions/section-reveal";
import { ProductPlate } from "@/components/product/product-plate";
import type { Product } from "@/generated/prisma/client";

export function EditorialSplit({ products }: { products: Product[] }) {
  const find = (id: string) => products.find((p) => p.id === id);
  const stand = find("monolith-headphone-stand");
  const standSaving =
    stand?.compareAtCents && stand.compareAtCents > stand.priceCents
      ? Math.round((1 - stand.priceCents / stand.compareAtCents) * 100)
      : 0;

  return (
    <SectionReveal className="-mx-4 px-4 pt-12 sm:px-6">
      <div
        data-reveal-stagger
        className="grid grid-cols-1 md:grid-cols-2 gap-5"
      >
        <Panel
          title="Curated for Workspace"
          text="CNC aluminum keyboards, Thunderbolt hubs, and calm studio acoustics."
          category="Workspace"
          feature={find("strata-75-keyboard")}
          pick={find("datum-usb-dock")}
          pickNote="Workspace pick"
          className="bg-[#FAF4EE] dark:bg-[#191614] border-[#ECE4DC] dark:border-[#2A2622]"
          pickClassName="dark:bg-[#23201D] border-[#E6DDD3] dark:border-[#342F2A]"
        />
        <Panel
          title="Curated for Home"
          text="Graphite espresso craft, warm alabaster illumination, and weighted stands."
          category="Kitchen"
          feature={find("vesuvio-espresso-mk2")}
          pick={stand}
          pickNote={standSaving ? `Save ${standSaving}%` : "Home pick"}
          className="bg-[#F4F5F6] dark:bg-[#15181E] border-[#E5E7EB] dark:border-[#252A34]"
          pickClassName="dark:bg-[#1D2129] border-[#E5E7EB] dark:border-[#2F3542]"
        />
      </div>
    </SectionReveal>
  );
}

function Panel({
  title,
  text,
  category,
  feature,
  pick,
  pickNote,
  className,
  pickClassName,
}: {
  title: string;
  text: string;
  category: string;
  feature?: Product;
  pick?: Product;
  pickNote: string;
  className: string;
  pickClassName: string;
}) {
  return (
    <div
      className={`border rounded-[12px] p-6 sm:p-7 flex items-center justify-between gap-5 ${className}`}
    >
      <div className="space-y-3 flex-1 min-w-0">
        <h3 className="font-display text-lg font-bold text-[#141517] dark:text-[#F3F4F6]">
          {title}
        </h3>
        <p className="text-xs text-[#5E626A] dark:text-[#9CA3AF] leading-relaxed">
          {text}
        </p>
        <Link
          href={`/shop?category=${category}`}
          aria-label={`See more: ${title}`}
          className="inline-flex items-center gap-2 text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] hover:text-amber-700 dark:hover:text-amber-400"
        >
          <span>See more</span>
          <ArrowRight className="w-3.5 h-3.5" aria-hidden="true" />
        </Link>
        {pick && (
          <Link
            href={`/products/${pick.id}`}
            className={`mt-3 w-full max-w-57.5 flex items-center justify-between gap-2.5 p-2 rounded-[8px] bg-white/80 border hover:border-amber-500 transition-colors ${pickClassName}`}
          >
            {/* the drawing loses its padding and caption to fit a thumbnail */}
            <div className="relative w-10 h-8 rounded-lg overflow-hidden shrink-0 [&>div]:p-0.5 [&_text]:hidden">
              <Thumb product={pick} />
            </div>
            <div className="text-left min-w-0 flex-1">
              <p className="text-[11px] font-semibold text-[#141517] dark:text-[#F3F4F6] truncate">
                {pick.name}
              </p>
              <p className="text-[10px] text-[#5E626A] dark:text-[#9CA3AF]">
                {pickNote}
              </p>
            </div>
            <ChevronRight
              className="w-3.5 h-3.5 text-[#5E626A] shrink-0"
              aria-hidden="true"
            />
          </Link>
        )}
      </div>
      <div className="relative hidden sm:block w-36 aspect-3/4 rounded-[8px] overflow-hidden bg-[#ECECE7] dark:bg-[#232730] shrink-0">
        {feature?.imageUrl && (
          <Image
            src={feature.imageUrl}
            alt={feature.name}
            fill
            sizes="340px"
            className="object-cover"
          />
        )}
      </div>
    </div>
  );
}

function Thumb({ product }: { product: Product }) {
  return product.imageUrl ? (
    <Image
      src={product.imageUrl}
      alt=""
      fill
      sizes="80px"
      className="object-cover"
    />
  ) : (
    <ProductPlate productId={product.id} name={product.name} />
  );
}
