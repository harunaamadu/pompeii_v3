import { redirect } from "next/navigation";
import { auth } from "@/auth";
import { ProductCard } from "@/components/product/product-card";
import { db } from "@/lib/db";

export default async function WishlistPage() {
  const userId = (await auth())?.user?.id;
  if (!userId) redirect("/sign-in");
  const items = await db.wishlistItem.findMany({ where: { userId, product: { active: true } }, include: { product: true } });
  return (
    <>
      <h1 className="mb-6 text-3xl font-semibold">Your wishlist</h1>
      {items.length === 0 && <p>Nothing saved yet. Use “Save to wishlist” on a product.</p>}
      <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-4 xl:grid-cols-5">
        {items.map((i) => <ProductCard key={i.productId} product={i.product} />)}
      </div>
    </>
  );
}
