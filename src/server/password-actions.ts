"use server";
import { createHash, randomBytes } from "node:crypto";
import bcrypt from "bcryptjs";
import { redirect } from "next/navigation";
import { after } from "next/server";
import { z } from "zod";
import { db } from "@/lib/db";
import { signUpSchema } from "@/lib/validations/auth";
import { sendEmail } from "@/server/email";
import { allow, clientIp } from "@/server/rate-limit";

export type FormState = { message?: string };
const hash = (token: string) => createHash("sha256").update(token).digest("hex");

export async function requestReset(_: FormState, form: FormData): Promise<FormState> {
  const email = signUpSchema.shape.email.safeParse(form.get("email"));
  if (!email.success) return { message: "Enter a valid email." };
  if (!(await allow(`reset:${await clientIp()}`, 10, 60)) || !(await allow(`reset:${email.data}`, 3, 60)))
    return { message: "Too many attempts. Try again in an hour." };

  // Runs after the response, so timing does not reveal whether the account exists.
  after(async () => {
    const user = await db.user.findUnique({ where: { email: email.data } });
    if (!user) return;
    const token = randomBytes(32).toString("base64url");
    await db.passwordResetToken.deleteMany({ where: { userId: user.id } });
    await db.passwordResetToken.create({
      data: { userId: user.id, tokenHash: hash(token), expiresAt: new Date(Date.now() + 30 * 60_000) },
    });
    await sendEmail(user.email, "Reset your Pompeii password",
      `Choose a new password within 30 minutes:\n${process.env.APP_URL}/reset-password?token=${token}\n\nIf you did not ask for this, ignore this email.`);
  });
  return { message: "If that email has an account, a reset link is on its way." };
}

export async function resetPassword(_: FormState, form: FormData): Promise<FormState> {
  const password = signUpSchema.shape.password.safeParse(form.get("password"));
  if (!password.success) return { message: password.error.issues[0].message };
  const tokenHash = hash(z.string().catch("").parse(form.get("token")));
  const passwordHash = await bcrypt.hash(password.data, 12);

  const done = await db.$transaction(async (tx) => {
    const record = await tx.passwordResetToken.findUnique({ where: { tokenHash } });
    if (!record || record.expiresAt < new Date()) return false;
    // Deleting first means a link can only be used once.
    const { count } = await tx.passwordResetToken.deleteMany({ where: { tokenHash } });
    if (!count) return false;
    await tx.user.update({ where: { id: record.userId }, data: { passwordHash, passwordChangedAt: new Date(), emailVerifiedAt: new Date() } });
    return true;
  });
  if (!done) return { message: "This link is invalid or has expired. Request a new one." };
  redirect("/sign-in");
}
