"use server";
import { randomUUID } from "node:crypto";
import { z } from "zod";
import { db } from "@/lib/db";
import { allow, clientIp } from "@/server/rate-limit";

const schema = z.object({
  email: z.string().trim().toLowerCase().pipe(z.email()),
  topics: z.array(z.enum(["drops", "restocks", "journal"])).min(1),
  token: z.string().optional(),
});

export async function saveSubscription(input: unknown) {
  const parsed = schema.safeParse(input);
  if (!parsed.success)
    return { error: "Enter a valid email and choose a topic." };
  if (!(await allow(`news:${await clientIp()}`, 10, 60)))
    return { error: "Too many attempts. Try again later." };

  const { email, topics, token } = parsed.data;
  const existing = await db.subscriber.findUnique({ where: { email } });
  if (!existing) {
    const created = await db.subscriber.create({
      data: { email, topics, token: randomUUID() },
    });
    return { token: created.token };
  }
  // Only the browser holding the token may change an existing subscription.
  if (token !== existing.token) return {};
  await db.subscriber.update({ where: { email }, data: { topics } });
  return { token };
}

export async function unsubscribe(token: string) {
  await db.subscriber.deleteMany({
    where: { token: z.string().min(1).parse(token) },
  });
}
