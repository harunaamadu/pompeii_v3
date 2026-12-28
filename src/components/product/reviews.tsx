import Link from "next/link";
import { auth } from "@/auth";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { db } from "@/lib/db";
import { saveReview } from "@/server/shop-actions";

export async function Reviews({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  const [reviews, summary, mine, buyers] = await Promise.all([
    db.review.findMany({ where: { productId }, include: { user: { select: { name: true } } }, orderBy: { updatedAt: "desc" }, take: 20 }),
    db.review.aggregate({ where: { productId }, _avg: { rating: true }, _count: true }),
    userId ? db.review.findUnique({ where: { userId_productId: { userId, productId } } }) : null,
    db.order.findMany({ where: { status: { not: "CANCELLED" }, userId: { not: null }, items: { some: { productId } } }, select: { userId: true } }),
  ]);
  const verified = new Set(buyers.map((o) => o.userId));

  return (
    <section className="mt-12 max-w-2xl space-y-4">
      <h2 className="text-xl font-semibold">Reviews</h2>
      <p>{summary._count ? `${summary._avg.rating?.toFixed(1)} out of 5 from ${summary._count}` : "No reviews yet."}</p>
      {reviews.map((r) => (
        <article key={r.id} className="border-b pb-3">
          <h3 className="font-semibold">{r.title} ({r.rating}/5)</h3>
          <p>{r.body}</p>
          <p className="text-muted-foreground text-sm">{r.user.name} {verified.has(r.userId) && <Badge variant="secondary">Verified purchase</Badge>}</p>
        </article>
      ))}
      {userId ? (
        <form key={mine?.updatedAt.getTime()} action={saveReview} className="space-y-3">
          <input type="hidden" name="productId" value={productId} />
          <label className="block text-sm">Rating (1 to 5)<Input name="rating" type="number" min="1" max="5" defaultValue={mine?.rating} required /></label>
          <label className="block text-sm">Title<Input name="title" minLength={2} maxLength={80} defaultValue={mine?.title} required /></label>
          <label className="block text-sm">Review<textarea name="body" minLength={10} maxLength={1000} defaultValue={mine?.body} required className="bg-background block min-h-24 w-full rounded-md border p-2" /></label>
          <Button>{mine ? "Update review" : "Post review"}</Button>
        </form>
      ) : <Link href="/sign-in" className="underline">Sign in to write a review</Link>}
    </section>
  );
}
