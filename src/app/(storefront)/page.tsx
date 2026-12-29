import { Hero } from "@/components/home/hero";
import { getProducts } from "@/server/products";
import { getTopSellers } from "@/server/top-sellers";
import { cookies } from "next/headers";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { ShopByCategories } from "@/components/home/shop-by-categories";
import { DualPromoBanners } from "@/components/home/dual-promo-banner";
import { DeliveryTrustBanner } from "@/components/home/delivery-trust-banner";
import { ProductShelf } from "@/components/home/product-shelf";
import { EditorialSplit } from "@/components/home/editorial-split";
import { QuickDealsStrip } from "@/components/home/quick-deals-strip";
import { getRecommendations } from "@/server/recommendations";
import { LOW_STOCK_THRESHOLD, RECENT_COOKIE } from "@/lib/shelf";
import { CATALOG_PRODUCTS } from "@/data/catalog";
import { NewsletterBanner } from "@/components/home/newsletter-banner";

export const dynamic = "force-dynamic";

const QUICK_DEALS = [
  { id: "obsidian-nc1", title: "ANC Headphones" },
  { id: "alabaster-dome-lamp", title: "Alabaster Lamps" },
  { id: "solis-wool-speaker", title: "Portable Speakers" },
  {
    id: "vesuvio-espresso-mk2",
    title: "Espresso Machines",
    subtitle: "Limited Run",
  },
  { id: "strata-75-keyboard", title: "75% Keyboards" },
  { id: "monolith-headphone-stand", title: "Audio Stands" },
];

const HERO_SLIDE_IDS = [
  "obsidian-nc1",
  "alabaster-dome-lamp",
  "vesuvio-espresso-mk2",
];

export default async function HomePage() {
  const [products, session] = await Promise.all([getProducts(), auth()]);
  // One representative product per category.
  const categories = [
    ...new Map(products.map((p) => [p.category, p])).values(),
  ];

  const featured = HERO_SLIDE_IDS.flatMap(
    (id) => products.find((p) => p.id === id) ?? [],
  );
  const slides = featured.length > 0 ? featured : categories.slice(0, 3);

  const [user, reviewStats] = await Promise.all([
    session?.user?.id
      ? db.user.findUnique({
          where: { id: session.user.id },
          select: { name: true },
        })
      : null,
    db.review.groupBy({
      by: ["productId"],
      where: { productId: { in: slides.map((p) => p.id) } },
      _count: { _all: true },
      _avg: { rating: true },
    }),
  ]);
  const ratings = Object.fromEntries(
    reviewStats.map((r) => [
      r.productId,
      { count: r._count._all, average: r._avg.rating ?? 0 },
    ]),
  );

  const audioSaving = Math.max(
    0,
    ...products
      .filter((p) => p.category === "Audio" && p.compareAtCents)
      .map((p) => Math.round((1 - p.priceCents / p.compareAtCents!) * 100)),
  );
  const imageOf = (id: string) =>
    products.find((p) => p.id === id)?.imageUrl ?? null;

  const totalUnitsInStock = products.reduce((sum, p) => sum + p.stock, 0);
  const lowStockCount = products.filter(
    (p) => p.stock > 0 && p.stock <= LOW_STOCK_THRESHOLD,
  ).length;

  // Recently viewed first, then filled up to five in catalog order, as in v2.
  const recentIds =
    (await cookies()).get(RECENT_COOKIE)?.value.split(",") ?? [];
  const order = [
    ...new Set([...recentIds, ...CATALOG_PRODUCTS.map((p) => p.id)]),
  ];
  const lastViewed = order
    .flatMap((id) => products.find((p) => p.id === id) ?? [])
    .slice(0, 5);
  const [topSellers, picks] = await Promise.all([
    getTopSellers(products),
    getRecommendations(products, session?.user?.id, recentIds),
  ]);
  const firstName = user?.name.split(" ")[0] || "Guest";
  const deals = QUICK_DEALS.flatMap(({ id, title, subtitle }) => {
    const p = products.find((product) => product.id === id);
    if (!p) return [];
    const saving =
      p.compareAtCents && p.compareAtCents > p.priceCents
        ? Math.round((1 - p.priceCents / p.compareAtCents) * 100)
        : 0;
    return {
      id,
      title,
      subtitle: subtitle ?? (saving ? `Save ${saving}%` : "Shop now"),
      imageUrl: p.imageUrl,
    };
  });

  return (
    <div className="flex flex-col">
      <Hero
        slides={slides}
        ratings={ratings}
        userName={user?.name ?? null}
        audioImage={imageOf("solis-wool-speaker")}
        audioSaving={audioSaving}
        kitchenImage={imageOf("vesuvio-espresso-mk2")}
      />

      <ShopByCategories products={products} />

      {/* 3. Dual promo banners (Essentials / Deals & Promotions) */}
      <DualPromoBanners products={products} />

      {/* 4. Full-width Delivery & Trust Banner */}
      <DeliveryTrustBanner
        totalUnitsInStock={totalUnitsInStock}
        lowStockCount={lowStockCount}
      />

      {/* 5. Last viewed 5-column product shelf */}
      <ProductShelf title="Last viewed" products={lastViewed} />

      {/* 6. Pompeii Top Sellers 5-column product shelf */}
      <ProductShelf title="Pompeii Top Sellers" products={topSellers} />

      {/* 7. Curated for Workspace / Home */}
      <EditorialSplit products={products} />

      {/* 8. Personalized 5-column shelf */}
      <ProductShelf
        id="recommended"
        title={`${firstName}, must-have picks for you`}
        linkLabel="Explore shop"
        products={picks}
      />

      {/* 9. Quick deals strip */}
      <QuickDealsStrip deals={deals} />

      {/* 10. Newsletter form */}
      <NewsletterBanner />
    </div>
  );
}
