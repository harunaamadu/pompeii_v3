import Link from "next/link";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { askQuestion } from "@/server/product-actions";

export async function Questions({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  // Answered questions are public; unanswered ones show only to their author.
  const questions = await db.question.findMany({
    where: { productId, OR: [{ answer: { not: null } }, ...(userId ? [{ userId }] : [])] },
    orderBy: { createdAt: "desc" },
    take: 20,
  });
  return (
    <div className="max-w-2xl space-y-4">
      {questions.length === 0 && <p className="text-muted-foreground">No answered questions yet.</p>}
      {questions.map((q) => (
        <article key={q.id} className="border-b pb-3">
          <p className="font-semibold">{q.body}</p>
          <p className="text-muted-foreground">{q.answer ?? "Waiting for an answer."}</p>
        </article>
      ))}
      {userId ? (
        <form action={askQuestion} className="space-y-3">
          <input type="hidden" name="productId" value={productId} />
          <textarea name="body" required minLength={5} maxLength={500} aria-label="Your question" placeholder="Ask about this product" className="min-h-24 w-full rounded border bg-background p-3 text-sm" />
          <button className="h-10 rounded bg-foreground px-5 text-sm font-semibold text-background">Send question</button>
        </form>
      ) : <Link href="/sign-in" className="underline">Sign in to ask a question</Link>}
    </div>
  );
}
