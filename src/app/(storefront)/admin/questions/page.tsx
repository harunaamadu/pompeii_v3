import { db } from "@/lib/db";
import { requireAdmin } from "@/server/admin-guard";
import { answerQuestion } from "@/server/product-actions";

export default async function AdminQuestionsPage() {
  await requireAdmin();
  const questions = await db.question.findMany({ where: { answer: null }, include: { product: true }, orderBy: { createdAt: "asc" }, take: 50 });
  return (
    <div className="max-w-2xl space-y-4">
      <h1 className="text-3xl font-semibold">Unanswered questions</h1>
      {questions.length === 0 && <p>Nothing to answer.</p>}
      {questions.map((q) => (
        <form key={q.id} action={answerQuestion} className="space-y-2 border-b pb-4">
          <input type="hidden" name="id" value={q.id} />
          <p className="text-sm text-muted-foreground">{q.product.name}</p>
          <p className="font-semibold">{q.body}</p>
          <textarea name="answer" required minLength={5} maxLength={500} aria-label="Answer" className="min-h-20 w-full rounded border bg-background p-2 text-sm" />
          <button className="rounded bg-foreground px-4 py-2 text-sm text-background">Publish answer</button>
        </form>
      ))}
    </div>
  );
}
