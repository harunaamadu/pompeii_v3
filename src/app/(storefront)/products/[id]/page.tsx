import Link from "next/link";
import { notFound } from "next/navigation";
import { MessageCircle, Star } from "lucide-react";
import { AddToCart } from "@/components/product/add-to-cart";
import { ProductGallery } from "@/components/product/product-gallery";
import { ProductTabs } from "@/components/product/product-tabs";
import { RecordView } from "@/components/product/record-view";
import { RelatedProducts } from "@/components/product/related-products";
import { Reviews } from "@/components/product/reviews";
import { ShareButton } from "@/components/product/share-button";
import { WishlistButton } from "@/components/product/wishlist-button";
import { Questions } from "@/components/product/questions";
import { SizeGuide } from "@/components/product/size-guide";
import { ViewerCount } from "@/components/product/viewer-count";
import { db } from "@/lib/db";
import { formatMoney } from "@/lib/pricing";
import { getProduct, getProducts } from "@/server/products";

export default async function ProductPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const p = await getProduct((await params).id);
  if (!p) notFound();
  const [rating, sameCategory] = await Promise.all([
    db.review.aggregate({
      where: { productId: p.id },
      _avg: { rating: true },
      _count: true,
    }),
    getProducts(p.category),
  ]);
  const average = rating._avg.rating ?? 0;
  const was =
    p.compareAtCents && p.compareAtCents > p.priceCents
      ? p.compareAtCents
      : null;
  const images = [
    ...new Set(
      [p.imageUrl, ...p.images].filter((src): src is string => Boolean(src)),
    ),
  ];
  const details = [
    ["SKU", p.sku],
    ["Category", p.category],
    ["Material", p.material],
    ["Dimensions", p.dimensions],
  ];

  return (
    <div className="space-y-12 md:space-y-16">
      <RecordView productId={p.id} />
      <div className="grid gap-8 md:grid-cols-2 lg:gap-12">
        <ProductGallery
          key={p.id}
          images={images}
          name={p.name}
          discount={was ? Math.round((1 - p.priceCents / was) * 100) : 0}
        />

        <div className="space-y-5">
          <nav
            aria-label="Breadcrumb"
            className="flex flex-wrap gap-2 text-xs text-muted-foreground"
          >
            <Link href="/">Home</Link>
            <span>›</span>
            <Link href={{ pathname: "/shop", query: { category: p.category } }}>
              {p.category}
            </Link>
            <span>›</span>
            <span aria-current="page">{p.name}</span>
          </nav>
          <h1 className="text-3xl font-bold md:text-4xl">{p.name}</h1>
          <p className="text-muted-foreground">{p.summary}</p>
          {rating._count > 0 && (
            <p className="flex items-center gap-2 text-sm">
              <span
                className="flex"
                aria-label={`${average.toFixed(1)} out of 5`}
              >
                {[1, 2, 3, 4, 5].map((n) => (
                  <Star
                    key={n}
                    className={`size-4 ${n <= Math.round(average) ? "fill-primary text-primary" : "text-muted-foreground"}`}
                  />
                ))}
              </span>
              {rating._count} {rating._count === 1 ? "review" : "reviews"}
            </p>
          )}
          <p className="flex items-baseline gap-3">
            <span className="text-2xl font-bold">
              {formatMoney(p.priceCents)}
            </span>
            {was && <s className="text-muted-foreground">{formatMoney(was)}</s>}
          </p>
          <ViewerCount productId={p.id} />
          <AddToCart key={p.id} product={p} />
          <SizeGuide name={p.name} dimensions={p.dimensions} />
          <div className="flex flex-wrap gap-6">
            <WishlistButton productId={p.id} />
            <a
              href="#questions"
              className="flex items-center gap-2 text-sm font-medium hover:text-primary"
            >
              <MessageCircle className="size-4" />
              Ask question
            </a>
            <ShareButton title={p.name} />
          </div>
          <dl className="grid grid-cols-[110px_1fr] gap-y-2 border-t pt-5 text-sm">
            <dt className="text-muted-foreground">SKU</dt>
            <dd>{p.sku}</dd>
            <dt className="text-muted-foreground">Category</dt>
            <dd>{p.category}</dd>
            {p.tags.length > 0 && (
              <>
                <dt className="text-muted-foreground">Tags</dt>
                <dd>{p.tags.join(", ")}</dd>
              </>
            )}
          </dl>
        </div>
      </div>

      <ProductTabs
        tabs={[
          {
            id: "description",
            label: "Description",
            content: (
              <div className="space-y-4">
                <p>{p.summary}</p>
                <h2 className="font-semibold">Information</h2>
                <ul className="list-disc space-y-2 pl-5 text-muted-foreground">
                  {p.features.map((f) => (
                    <li key={f}>{f}</li>
                  ))}
                  <li>{p.material}</li>
                  <li>{p.dimensions}</li>
                </ul>
              </div>
            ),
          },
          {
            id: "info",
            label: "Additional Info",
            content: (
              <dl className="divide-y">
                {details.map(([label, value]) => (
                  <div
                    key={label}
                    className="grid grid-cols-[120px_1fr] py-3 text-sm"
                  >
                    <dt className="font-medium">{label}</dt>
                    <dd>{value}</dd>
                  </div>
                ))}
              </dl>
            ),
          },
          {
            id: "reviews",
            label: `Reviews (${rating._count})`,
            content: (
              <div className="[&>section]:mt-0">
                <Reviews productId={p.id} />
              </div>
            ),
          },
          {
            id: "questions",
            label: "Questions",
            content: <Questions productId={p.id} />,
          },
        ]}
      />

      <RelatedProducts
        products={sameCategory
          .filter((r) => r.id !== p.id)
          .concat(
            (await getProducts()).filter((r) => r.category !== p.category),
          )
          .slice(0, 8)}
      />
    </div>
  );
}
