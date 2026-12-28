"use server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { auth } from "@/auth";
import { db } from "@/lib/db";

async function requireUserId() {
  return (await auth())?.user?.id ?? redirect("/sign-in");
}

export async function toggleWishlist(form: FormData) {
  const userId = await requireUserId();
  const productId = z.string().parse(form.get("productId"));
  const { count } = await db.wishlistItem.deleteMany({ where: { userId, productId } });
  if (!count) await db.wishlistItem.create({ data: { userId, productId } });
  revalidatePath("/", "layout"); // also refreshes the header count
}

const reviewSchema = z.object({
  productId: z.string(),
  rating: z.coerce.number().int().min(1).max(5),
  title: z.string().trim().min(2).max(80),
  body: z.string().trim().min(10).max(1000),
});

export async function saveReview(form: FormData) {
  const userId = await requireUserId();
  const parsed = reviewSchema.safeParse(Object.fromEntries(form));
  if (!parsed.success) return;
  const { productId, ...data } = parsed.data;
  await db.review.upsert({
    where: { userId_productId: { userId, productId } },
    create: { userId, productId, ...data },
    update: data,
  });
  revalidatePath(`/products/${productId}`);
}
