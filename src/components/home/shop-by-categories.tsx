import Image from "next/image";
import Link from "next/link";
import type { Product } from "@/generated/prisma/client";
import { SectionTitle } from "../layout/section-title";
import { SectionReveal } from "../motions/section-reveal";

// Optional display details. Categories not listed here still appear.
const meta: Record<string, { label: string; productId: string }> = {
  Audio: { label: "Audio & Acoustics", productId: "obsidian-nc1" },
  Workspace: {
    label: "Workspace & Keyboards",
    productId: "strata-75-keyboard",
  },
  Lighting: { label: "Lighting & Stone", productId: "alabaster-dome-lamp" },
  Kitchen: { label: "Espresso & Kitchen", productId: "vesuvio-espresso-mk2" },
};
const order = Object.keys(meta);
const rank = (category: string) => {
  const index = order.indexOf(category);
  return index === -1 ? order.length : index;
};

export function ShopByCategories({ products }: { products: Product[] }) {
  const categories = [...new Set(products.map((p) => p.category))].sort(
    (a, b) => rank(a) - rank(b) || a.localeCompare(b),
  );

  if (categories.length === 0) return null;

  return (
    <SectionReveal className="-mx-4 px-4 pt-8 lg:pt-16 sm:px-6">
      <SectionTitle
        title="Shop by Category"
        link={{ href: "/shop", label: "All Departments" }}
      />

      <div className="grid grid-cols-2 gap-4 sm:gap-5 lg:grid-cols-4">
        {categories.map((category) => {
          const inCategory = products.filter((p) => p.category === category);
          const item =
            inCategory.find(
              (p) => p.id === meta[category]?.productId && p.imageUrl,
            ) ?? inCategory.find((p) => p.imageUrl);

          return (
            <Link
              key={category}
              href={{ pathname: "/shop", query: { category } }}
              className="group overflow-hidden rounded-lg border border-[#EAEAE4] bg-[#F4F5F6] transition-colors hover:border-primary/60 dark:border-[#242831] dark:bg-[#16181D]"
            >
              <div className="relative aspect-square overflow-hidden bg-[#ECECE7] dark:bg-[#1C1F26]">
                {item?.imageUrl && (
                  <Image
                    src={item.imageUrl}
                    alt=""
                    fill
                    sizes="(min-width: 1024px) 300px, 50vw"
                    className="object-cover transition-transform duration-300 group-hover:scale-[1.04]"
                  />
                )}
              </div>
              <div className="px-4 py-3.5">
                <p className="font-display text-sm font-semibold text-[#141517] group-hover:text-primary dark:text-[#F3F4F6]">
                  {meta[category]?.label ?? category}
                </p>
              </div>
            </Link>
          );
        })}
      </div>
    </SectionReveal>
  );
}
