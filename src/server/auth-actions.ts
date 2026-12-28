"use server";
import { AuthError } from "next-auth";
import bcrypt from "bcryptjs";
import { signIn, signOut } from "@/auth";
import { db } from "@/lib/db";
import { signInSchema, signUpSchema } from "@/lib/validations/auth";

export type AuthState = { error?: string; name?: string; email?: string };

export async function signInAction(_: AuthState, form: FormData): Promise<AuthState> {
  const email = String(form.get("email") ?? "");
  const parsed = signInSchema.safeParse(Object.fromEntries(form));
  if (!parsed.success) return { error: "Enter your email and password.", email };
  try {
    await signIn("credentials", { ...parsed.data, redirectTo: "/account" });
  } catch (e) {
    if (e instanceof AuthError) return { error: "Email or password is incorrect.", email };
    throw e; // the success redirect is thrown, so it must pass through
  }
  return {};
}

export async function signUpAction(_: AuthState, form: FormData): Promise<AuthState> {
  const values = { name: String(form.get("name") ?? ""), email: String(form.get("email") ?? "") };
  const parsed = signUpSchema.safeParse(Object.fromEntries(form));
  if (!parsed.success) return { ...values, error: parsed.error.issues[0].message };
  const { name, email, password } = parsed.data;
  if (await db.user.findUnique({ where: { email } }))
    return { ...values, error: "An account with this email already exists." };
  await db.user.create({ data: { name, email, passwordHash: await bcrypt.hash(password, 12) } });
  await signIn("credentials", { email, password, redirectTo: "/account" });
  return {};
}

export async function signOutAction() {
  await signOut({ redirectTo: "/" });
}
