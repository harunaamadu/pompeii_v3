import { Heart } from "lucide-react";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { toggleWishlist } from "@/server/shop-actions";

export async function WishlistButton({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  const saved = userId ? await db.wishlistItem.findUnique({ where: { userId_productId: { userId, productId } } }) : null;
  return (
    <form action={toggleWishlist}>
      <input type="hidden" name="productId" value={productId} />
      <button aria-pressed={Boolean(saved)} className="flex items-center gap-2 text-sm font-medium hover:text-primary">
        <Heart className="size-4" fill={saved ? "currentColor" : "none"} />{saved ? "Saved" : "Wishlist"}
      </button>
    </form>
  );
}
