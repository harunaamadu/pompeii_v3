import { auth } from "@/auth";
import { Button } from "@/components/ui/button";
import { db } from "@/lib/db";
import { toggleWishlist } from "@/server/shop-actions";

export async function WishlistButton({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  const saved = userId ? await db.wishlistItem.findUnique({ where: { userId_productId: { userId, productId } } }) : null;
  return (
    <form action={toggleWishlist}>
      <input type="hidden" name="productId" value={productId} />
      <Button variant="outline">{saved ? "Remove from wishlist" : "Save to wishlist"}</Button>
    </form>
  );
}
