import Image from "next/image";
import { notFound } from "next/navigation";
import { AddToCart } from "@/components/product/add-to-cart";
import { Reviews } from "@/components/product/reviews";
import { WishlistButton } from "@/components/product/wishlist-button";
import { formatMoney } from "@/lib/pricing";
import { getProduct } from "@/server/products";

import { RecordView } from "@/components/product/record-view";

export default async function ProductPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const p = await getProduct((await params).id);
  if (!p) notFound();
  return (
    <>
      <RecordView productId={p.id} />
      <div className="grid gap-8 md:grid-cols-2">
        {p.imageUrl && (
          <Image
            src={p.imageUrl}
            alt={p.name}
            width={800}
            height={800}
            className="rounded-lg"
            priority
          />
        )}
        <div className="space-y-4">
          <h1 className="text-3xl font-semibold">{p.name}</h1>
          <p className="text-xl">{formatMoney(p.priceCents)}</p>
          <p>{p.summary}</p>
          <p className="text-muted-foreground text-sm">
            {p.material}. {p.dimensions}
          </p>
          <AddToCart product={p} />
          <WishlistButton productId={p.id} />
        </div>
      </div>
      <Reviews productId={p.id} />
    </>
  );
}
