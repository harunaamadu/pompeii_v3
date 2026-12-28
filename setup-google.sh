#!/usr/bin/env bash
# Run from the project root. Existing files are saved as *.bak first.
set -euo pipefail
[ -f package.json ] || { echo "Run this in the project root."; exit 1; }

write() { mkdir -p "$(dirname "$1")"; if [ -f "$1" ]; then cp "$1" "$1.$(date +%s).bak"; fi; cat > "$1"; echo "wrote $1"; }

write 'prisma/schema.prisma' <<'EOF'
generator client {
  provider = "prisma-client"
  output   = "../src/generated/prisma"
}

datasource db {
  provider = "postgresql"
}

enum Role {
  CUSTOMER
  ADMIN
}

enum PaymentStatus {
  UNPAID
  PAID
}

enum OrderStatus {
  CONFIRMED
  PREPARING
  SHIPPED
  DELIVERED
  CANCELLED
}

model User {
  role         Role     @default(CUSTOMER)
  id           String   @id @default(cuid())
  name         String
  email        String   @unique
  passwordHash String?
  emailVerifiedAt DateTime?
  createdAt    DateTime @default(now())
  passwordChangedAt DateTime?
  resetTokens  PasswordResetToken[]
  orders       Order[]
  reviews      Review[]
  wishlist     WishlistItem[]
}

model Product {
  id             String      @id
  sku            String      @unique
  name           String
  category       String
  priceCents     Int
  compareAtCents Int?
  summary        String
  material       String
  dimensions     String
  imageUrl       String?
  variants       String[]
  tags           String[]    @default([])
  stock          Int
  active         Boolean     @default(true)
  items          OrderItem[]
  reviews        Review[]
  wishlistedBy   WishlistItem[]

  @@index([category])
}

model Order {
  id            String      @id @default(cuid())
  status        OrderStatus @default(CONFIRMED)
  email         String?
  paymentMethod String        @default("delivery")
  paymentStatus PaymentStatus @default(UNPAID)
  chargePesewas Int?
  userId        String?
  user          User?       @relation(fields: [userId], references: [id])
  customerName  String
  address       String
  city          String
  postalCode    String
  phone         String
  subtotalCents Int
  shippingCents Int
  taxCents      Int
  totalCents    Int
  createdAt     DateTime    @default(now())
  items         OrderItem[]
}

model OrderItem {
  id             String  @id @default(cuid())
  orderId        String
  productId      String
  variant        String
  quantity       Int
  unitPriceCents Int
  order          Order   @relation(fields: [orderId], references: [id], onDelete: Cascade)
  product        Product @relation(fields: [productId], references: [id])
}

model Review {
  id        String   @id @default(cuid())
  userId    String
  productId String
  rating    Int
  title     String
  body      String
  updatedAt DateTime @updatedAt
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)
  product   Product  @relation(fields: [productId], references: [id], onDelete: Cascade)

  @@unique([userId, productId])
  @@index([productId])
}

model WishlistItem {
  userId    String
  productId String
  user      User    @relation(fields: [userId], references: [id], onDelete: Cascade)
  product   Product @relation(fields: [productId], references: [id], onDelete: Cascade)

  @@id([userId, productId])
}

model RateLimit {
  key     String   @id
  count   Int
  resetAt DateTime
}

model PasswordResetToken {
  tokenHash String   @id
  userId    String
  expiresAt DateTime
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)
}
EOF

write 'src/auth.ts' <<'EOF'
import NextAuth from "next-auth";
import Google from "next-auth/providers/google";
import Credentials from "next-auth/providers/credentials";
import bcrypt from "bcryptjs";
import { allow } from "@/server/rate-limit";
import { db } from "@/lib/db";
import { signInSchema } from "@/lib/validations/auth";

async function findOrCreateGoogleUser(rawEmail: string, name: string) {
  const email = rawEmail.toLowerCase();
  const existing = await db.user.findUnique({ where: { email } });
  if (!existing) return (await db.user.create({ data: { email, name, emailVerifiedAt: new Date() } })).id;
  if (!existing.emailVerifiedAt) {
    // Someone may have registered this address without owning it, so remove
    // that password and end its sessions before handing over the account.
    await db.user.update({
      where: { id: existing.id },
      data: { passwordHash: null, passwordChangedAt: new Date(), emailVerifiedAt: new Date() },
    });
  }
  return existing.id;
}

export const { handlers, auth, signIn, signOut } = NextAuth({
  session: { strategy: "jwt" }, // required for the Credentials provider
  pages: { signIn: "/sign-in" },
  providers: [
    Google, // reads AUTH_GOOGLE_ID and AUTH_GOOGLE_SECRET
    Credentials({
      credentials: { email: {}, password: {} },
      async authorize(credentials, request) {
        const parsed = signInSchema.safeParse(credentials);
        if (!parsed.success) return null;
        // Checked here so direct calls to the auth endpoint are limited too.
        const ip = request.headers.get("x-forwarded-for")?.split(",")[0] ?? "local";
        if (!(await allow(`login:${ip}:${parsed.data.email}`, 5, 15)) || !(await allow(`login-ip:${ip}`, 30, 15))) return null;
        const user = await db.user.findUnique({ where: { email: parsed.data.email } });
        if (!user?.passwordHash || !(await bcrypt.compare(parsed.data.password, user.passwordHash))) return null;
        return { id: user.id, name: user.name, email: user.email };
      },
    }),
  ],
  callbacks: {
    signIn({ account, profile }) {
      return account?.provider !== "google" || profile?.email_verified === true;
    },
    async jwt({ token, user, account }) {
      if (user && account?.provider === "google") {
        const id = await findOrCreateGoogleUser(user.email!, user.name ?? "Customer");
        return { ...token, sub: id, signedInAt: Date.now() };
      }
      if (user) return { ...token, sub: user.id, signedInAt: Date.now() };
      // A password reset signs out every session created before it.
      const record = await db.user.findUnique({ where: { id: token.sub }, select: { passwordChangedAt: true } });
      if (!record || (record.passwordChangedAt?.getTime() ?? 0) > Number(token.signedInAt ?? 0)) return null;
      return token;
    },
    session({ session, token }) {
      if (token.sub) session.user.id = token.sub;
      return session;
    },
  },
});
EOF

write 'src/server/google-actions.ts' <<'EOF'
"use server";
import { signIn } from "@/auth";

export async function signInWithGoogle() {
  await signIn("google", { redirectTo: "/account" });
}
EOF

write 'src/server/password-actions.ts' <<'EOF'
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
EOF

write 'src/components/auth/auth-form.tsx' <<'EOF'
"use client";
import Link from "next/link";
import { useActionState } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { signInWithGoogle } from "@/server/google-actions";
import { signInAction, signUpAction } from "@/server/auth-actions";

export function AuthForm({ mode }: { mode: "sign-in" | "sign-up" }) {
  const isSignUp = mode === "sign-up";
  const [state, action, pending] = useActionState(isSignUp ? signUpAction : signInAction, {});
  const title = isSignUp ? "Create account" : "Sign in";

  return (
    <Card className="mx-auto max-w-sm">
      <CardHeader><CardTitle>{title}</CardTitle></CardHeader>
      <CardContent>
        <form action={action} className="space-y-4">
          {isSignUp && (
            <div className="space-y-2">
              <Label htmlFor="name">Name</Label>
              <Input id="name" name="name" autoComplete="name" defaultValue={state.name} required />
            </div>
          )}
          <div className="space-y-2">
            <Label htmlFor="email">Email</Label>
            <Input id="email" name="email" type="email" autoComplete="email" defaultValue={state.email} required />
          </div>
          <div className="space-y-2">
            <Label htmlFor="password">Password</Label>
            <Input id="password" name="password" type="password" autoComplete={isSignUp ? "new-password" : "current-password"} minLength={isSignUp ? 8 : 1} maxLength={72} required />
          </div>
          {state.error && <p role="alert" className="text-destructive text-sm">{state.error}</p>}
          <Button className="w-full" disabled={pending}>{pending ? "Please wait" : title}</Button>
        </form>
        <p className="text-muted-foreground my-3 text-center text-sm">or</p>
        <form action={signInWithGoogle}>
          <Button variant="outline" className="w-full">Continue with Google</Button>
        </form>
        {!isSignUp && <Link href="/forgot-password" className="mt-4 block text-sm underline">Forgot your password?</Link>}
        <Link href={isSignUp ? "/sign-in" : "/sign-up"} className="mt-4 block text-sm underline">
          {isSignUp ? "Already have an account? Sign in" : "New here? Create an account"}
        </Link>
      </CardContent>
    </Card>
  );
}
EOF

[ -f .env ] || cp .env.example .env
for line in 'AUTH_GOOGLE_ID=""' 'AUTH_GOOGLE_SECRET=""'; do
  grep -q "^${line%%=*}=" .env || printf '\n%s\n' "$line" >> .env
done
echo 'Fill in .env, then run: npx prisma migrate dev --name add_google_sign_in && npx prisma generate'
