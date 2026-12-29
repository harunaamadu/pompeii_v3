"use server";
import { createHash } from "node:crypto";
import { revalidatePath } from "next/cache";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import { z } from "zod";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { requireAdmin } from "@/server/admin-guard";
import { allow } from "@/server/rate-limit";

const id = z.string().min(1);
const text = z.string().trim().min(5).max(500);

// Counts real visitors seen in the last five minutes.
export async function countViewers(input: string) {
  const productId = id.parse(input);
  const h = await headers();
  // Derived on the server so a script cannot inflate the count with made-up ids.
  const visitor = createHash("sha256").update(`${h.get("x-forwarded-for")}|${h.get("user-agent")}`).digest("hex");
  const now = new Date();
  const since = new Date(now.getTime() - 5 * 60_000);
  await db.productView.upsert({
    where: { productId_visitor: { productId, visitor } },
    create: { productId, visitor, seenAt: now },
    update: { seenAt: now },
  });
  await db.productView.deleteMany({ where: { productId, seenAt: { lt: since } } });
  return db.productView.count({ where: { productId, seenAt: { gte: since } } });
}

export async function askQuestion(form: FormData) {
  const userId = (await auth())?.user?.id ?? redirect("/sign-in");
  const productId = id.parse(form.get("productId"));
  const body = text.safeParse(form.get("body"));
  if (!body.success || !(await allow(`question:${userId}`, 5, 60))) return;
  await db.question.create({ data: { userId, productId, body: body.data } });
  revalidatePath(`/products/${productId}`);
}

export async function answerQuestion(form: FormData) {
  await requireAdmin();
  const answer = text.safeParse(form.get("answer"));
  if (!answer.success) return;
  const q = await db.question.update({ where: { id: id.parse(form.get("id")) }, data: { answer: answer.data } });
  revalidatePath("/admin/questions");
  revalidatePath(`/products/${q.productId}`);
}
