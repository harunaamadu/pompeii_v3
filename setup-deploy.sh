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
  passwordHash String
  createdAt    DateTime @default(now())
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
EOF

write 'src/server/rate-limit.ts' <<'EOF'
import "server-only";
import { headers } from "next/headers";
import { db } from "@/lib/db";

export const clientIp = async () => (await headers()).get("x-forwarded-for")?.split(",")[0] ?? "local";

// Stored in Postgres so the limit holds across serverless instances.
export async function allow(key: string, limit: number, minutes: number) {
  const resetAt = new Date(Date.now() + minutes * 60_000).toISOString();
  const [row] = await db.$queryRaw<{ count: number }[]>`
    INSERT INTO "RateLimit" AS r ("key", "count", "resetAt")
    VALUES (${key}, 1, ${resetAt}::timestamptz AT TIME ZONE 'UTC')
    ON CONFLICT ("key") DO UPDATE SET
      "count" = CASE WHEN r."resetAt" < now() AT TIME ZONE 'UTC' THEN 1 ELSE r."count" + 1 END,
      "resetAt" = CASE WHEN r."resetAt" < now() AT TIME ZONE 'UTC' THEN EXCLUDED."resetAt" ELSE r."resetAt" END
    RETURNING "count"`;
  return row.count <= limit;
}
EOF

write 'src/auth.ts' <<'EOF'
import NextAuth from "next-auth";
import Credentials from "next-auth/providers/credentials";
import bcrypt from "bcryptjs";
import { allow } from "@/server/rate-limit";
import { db } from "@/lib/db";
import { signInSchema } from "@/lib/validations/auth";

export const { handlers, auth, signIn, signOut } = NextAuth({
  session: { strategy: "jwt" }, // required for the Credentials provider
  pages: { signIn: "/sign-in" },
  providers: [
    Credentials({
      credentials: { email: {}, password: {} },
      async authorize(credentials, request) {
        const parsed = signInSchema.safeParse(credentials);
        if (!parsed.success) return null;
        // Checked here so direct calls to the auth endpoint are limited too.
        const ip = request.headers.get("x-forwarded-for")?.split(",")[0] ?? "local";
        if (!(await allow(`login:${ip}:${parsed.data.email}`, 5, 15)) || !(await allow(`login-ip:${ip}`, 30, 15))) return null;
        const user = await db.user.findUnique({ where: { email: parsed.data.email } });
        if (!user || !(await bcrypt.compare(parsed.data.password, user.passwordHash))) return null;
        return { id: user.id, name: user.name, email: user.email };
      },
    }),
  ],
  callbacks: {
    jwt({ token, user }) {
      if (user) token.sub = user.id;
      return token;
    },
    session({ session, token }) {
      if (token.sub) session.user.id = token.sub;
      return session;
    },
  },
});
EOF

write 'src/server/auth-actions.ts' <<'EOF'
"use server";
import { AuthError } from "next-auth";
import bcrypt from "bcryptjs";
import { signIn, signOut } from "@/auth";
import { allow, clientIp } from "@/server/rate-limit";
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
    if (e instanceof AuthError) return { error: "Sign-in failed. Check your details, or wait 15 minutes.", email };
    throw e; // the success redirect is thrown, so it must pass through
  }
  return {};
}

export async function signUpAction(_: AuthState, form: FormData): Promise<AuthState> {
  const values = { name: String(form.get("name") ?? ""), email: String(form.get("email") ?? "") };
  const parsed = signUpSchema.safeParse(Object.fromEntries(form));
  if (!parsed.success) return { ...values, error: parsed.error.issues[0].message };
  const { name, email, password } = parsed.data;
  if (!(await allow(`signup:${await clientIp()}`, 10, 60))) return { ...values, error: "Too many attempts. Try again in an hour." };
  if (await db.user.findUnique({ where: { email } }))
    return { ...values, error: "An account with this email already exists." };
  await db.user.create({ data: { name, email, passwordHash: await bcrypt.hash(password, 12) } });
  await signIn("credentials", { email, password, redirectTo: "/account" });
  return {};
}

export async function signOutAction() {
  await signOut({ redirectTo: "/" });
}
EOF

write 'src/server/orders.ts' <<'EOF'
"use server";
import { z } from "zod";
import { auth } from "@/auth";
import { cancelUnpaidOrder, startPayment } from "@/server/paystack";
import { allow, clientIp } from "@/server/rate-limit";
import { db } from "@/lib/db";
import { totals } from "@/lib/pricing";

const text = z.string().trim().min(2).max(120);
const schema = z.object({
  customerName: text, address: text, city: text, postalCode: text, phone: text,
  email: z.email(), paymentMethod: z.enum(["paystack", "delivery"]),
  lines: z.array(z.object({ productId: z.string(), variant: z.string(), quantity: z.number().int().min(1).max(10) })).min(1).max(50),
});

class OrderError extends Error {}

export async function placeOrder(input: unknown) {
  const parsed = schema.safeParse(input);
  if (!parsed.success) return { error: "Check your delivery details and cart." };
  const { lines, ...customer } = parsed.data;
  if (!(await allow(`order:${await clientIp()}`, 20, 60))) return { error: "Too many orders. Try again later." };
  const userId = (await auth())?.user?.id;
  try {
    const order = await db.$transaction(async (tx) => {
      const items = [];
      for (const line of lines) {
        // Prices and stock come from the database, never from the browser.
        const p = await tx.product.findUnique({ where: { id: line.productId } });
        if (!p?.active || !p.variants.includes(line.variant)) throw new OrderError("An item is no longer available.");
        const updated = await tx.product.updateMany({
          where: { id: p.id, stock: { gte: line.quantity } },
          data: { stock: { decrement: line.quantity } },
        });
        if (!updated.count) throw new OrderError(`Not enough stock for ${p.name}.`);
        items.push({ ...line, unitPriceCents: p.priceCents });
      }
      const sum = items.reduce((n, i) => n + i.unitPriceCents * i.quantity, 0);
      return tx.order.create({ data: { userId, ...customer, ...totals(sum), items: { create: items } } });
    });
    if (customer.paymentMethod === "delivery") return { orderId: order.id };
    try {
      return { url: await startPayment(order) };
    } catch (e) {
      console.error(e);
      await cancelUnpaidOrder(order.id); // releases the reserved stock
      return { error: "Payment could not be started. Try again." };
    }
  } catch (e) {
    if (e instanceof OrderError) return { error: e.message };
    console.error(e);
    return { error: "The order could not be placed. Try again." };
  }
}
EOF

write 'src/app/api/cron/expire-orders/route.ts' <<'EOF'
import { db } from "@/lib/db";
import { cancelUnpaidOrder, confirmPayment } from "@/server/paystack";

export async function GET(request: Request) {
  const secret = process.env.CRON_SECRET;
  if (!secret || request.headers.get("authorization") !== `Bearer ${secret}`) return new Response(null, { status: 401 });

  const stale = await db.order.findMany({
    where: { paymentMethod: "paystack", paymentStatus: "UNPAID", status: "CONFIRMED", createdAt: { lt: new Date(Date.now() - 2 * 3_600_000) } },
    select: { id: true },
    take: 50,
  });
  let cancelled = 0;
  for (const { id } of stale) {
    try {
      // Ask Paystack first, in case the webhook was missed.
      if (await confirmPayment(id)) continue;
      await cancelUnpaidOrder(id);
      cancelled++;
    } catch (e) {
      console.error(id, e); // left for the next run
    }
  }
  await db.rateLimit.deleteMany({ where: { resetAt: { lt: new Date() } } });
  return Response.json({ cancelled });
}
EOF

write 'vercel.json' <<'EOF'
{ "crons": [{ "path": "/api/cron/expire-orders", "schedule": "0 3 * * *" }] }
EOF

write 'next.config.ts' <<'EOF'
import type { NextConfig } from "next";

const config: NextConfig = {
  poweredByHeader: false,
  async headers() {
    return [{
      source: "/:path*",
      headers: [
        { key: "X-Content-Type-Options", value: "nosniff" },
        { key: "X-Frame-Options", value: "DENY" },
        { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
      ],
    }];
  },
};
export default config;
EOF

npm pkg set scripts.vercel-build="prisma generate && prisma migrate deploy && next build"
echo 'Now run: npx prisma migrate dev --name add_rate_limit && npx prisma generate && npm run build'
