import Image from "next/image";
import Link from "next/link";
import { SectionReveal } from "@/components/motions/section-reveal";

interface DeliveryTrustBannerProps {
  totalUnitsInStock: number;
  lowStockCount: number;
}

export function DeliveryTrustBanner({
  totalUnitsInStock,
  lowStockCount,
}: DeliveryTrustBannerProps) {
  return (
    <SectionReveal className="-mx-4 px-4 pt-8 sm:px-6">
      <div className="grid grid-cols-1 lg:grid-cols-12 items-center gap-6 bg-[#F4F5F6] dark:bg-[#15181E] border border-[#EAEAE4] dark:border-[#232730] rounded-[12px] overflow-hidden">
        <div className="lg:col-span-5 p-8 sm:p-10 space-y-3">
          <p className="text-[11px] font-medium text-[#5E626A] dark:text-[#9CA3AF]">
            Discover Pompeii
          </p>
          <h2 className="font-display text-2xl sm:text-3xl font-extrabold leading-tight tracking-tight text-[#141517] dark:text-[#F3F4F6]">
            POMPEII DELIVERS TO YOU
          </h2>
          <p className="text-xs sm:text-sm text-[#5E626A] dark:text-[#9CA3AF] leading-relaxed max-w-[38ch] tabular-nums">
            Worldwide express shipping. {totalUnitsInStock} units tracked live
            across hubs ({lowStockCount} low-stock{" "}
            {lowStockCount === 1 ? "SKU" : "SKUs"}).
          </p>
          <Link
            href="/shop"
            className="inline-block mt-1 px-6 py-2 text-xs font-semibold rounded-lg border border-[#141517] dark:border-[#E5E7EB] text-[#141517] dark:text-[#F3F4F6] hover:bg-[#141517] hover:text-white dark:hover:bg-[#F3F4F6] dark:hover:text-[#111317] transition-colors"
          >
            View more
          </Link>
        </div>

        <div className="lg:col-span-7 h-56 sm:h-64 lg:h-72 relative bg-[#E9E6DE] dark:bg-[#1C1F26]">
          <Image
            src="/images/hero_pompeii_collection_1798206489567.jpg"
            alt="Pompeii curated products prepared for global express delivery"
            fill
            quality={90}
            sizes="(min-width: 1024px) 720px, 100vw"
            className="object-cover"
          />
        </div>
      </div>
    </SectionReveal>
  );
}
