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
EOF

write 'src/server/paystack.ts' <<'EOF'
import "server-only";
import { db } from "@/lib/db";

async function paystack(path: string, body?: object) {
  const res = await fetch(`https://api.paystack.co${path}`, {
    method: body ? "POST" : "GET",
    headers: { Authorization: `Bearer ${process.env.PAYSTACK_SECRET_KEY}`, "Content-Type": "application/json" },
    body: body && JSON.stringify(body),
    cache: "no-store",
  });
  const json = await res.json();
  if (!res.ok || !json.status) throw new Error(`Paystack: ${json.message}`);
  return json.data;
}

export async function startPayment(order: { id: string; email: string | null; totalCents: number }) {
  const rate = Number(process.env.GHS_PER_USD);
  if (!(rate > 0)) throw new Error("GHS_PER_USD is not set");
  const amount = Math.round(order.totalCents * rate);
  await db.order.update({ where: { id: order.id }, data: { chargePesewas: amount } });
  const data = await paystack("/transaction/initialize", {
    email: order.email, amount, currency: "GHS", reference: order.id,
    callback_url: `${process.env.APP_URL}/checkout/success`,
  });
  return data.authorization_url as string;
}

// Safe to call repeatedly: used by both the return page and the webhook.
export async function confirmPayment(reference: string) {
  const order = await db.order.findUnique({ where: { id: reference } });
  if (!order?.chargePesewas) return false;
  if (order.paymentStatus === "PAID") return true;
  const tx = await paystack(`/transaction/verify/${encodeURIComponent(reference)}`);
  if (tx.status !== "success" || tx.currency !== "GHS" || tx.amount !== order.chargePesewas) return false;
  await db.order.update({ where: { id: order.id }, data: { paymentStatus: "PAID" } });
  return true;
}

export async function cancelUnpaidOrder(id: string) {
  await db.$transaction(async (tx) => {
    const { count } = await tx.order.updateMany({
      where: { id, paymentStatus: "UNPAID", status: { not: "CANCELLED" } },
      data: { status: "CANCELLED" },
    });
    if (!count) return;
    for (const item of await tx.orderItem.findMany({ where: { orderId: id } })) {
      await tx.product.update({ where: { id: item.productId }, data: { stock: { increment: item.quantity } } });
    }
  });
}
EOF

write 'src/server/orders.ts' <<'EOF'
"use server";
import { z } from "zod";
import { auth } from "@/auth";
import { cancelUnpaidOrder, startPayment } from "@/server/paystack";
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

write 'src/app/api/paystack/webhook/route.ts' <<'EOF'
import { createHmac, timingSafeEqual } from "node:crypto";
import { confirmPayment } from "@/server/paystack";

const matches = (secret: string, message: string, hex: string) =>
  /^[0-9a-f]{128}$/.test(hex) && timingSafeEqual(createHmac("sha512", secret).update(message).digest(), Buffer.from(hex, "hex"));

function isGenuine(raw: string, headers: Headers) {
  const signed = headers.get("paystack-signature");
  const webhookSecret = process.env.PAYSTACK_WEBHOOK_SECRET;
  if (signed && webhookSecret) {
    const parts = signed.split(",").map((p) => p.trim());
    const t = parts.find((p) => p.startsWith("t="))?.slice(2) ?? "";
    if (!/^\d+$/.test(t) || Math.abs(Date.now() / 1000 - Number(t)) > 300) return false;
    return parts.some((p) => p.startsWith("v1=") && matches(webhookSecret, `${t}.${raw}`, p.slice(p.indexOf(":") + 1)));
  }
  // Older header, used until a webhook signing secret is configured.
  const key = process.env.PAYSTACK_SECRET_KEY;
  return !webhookSecret && Boolean(key) && matches(key!, raw, headers.get("x-paystack-signature") ?? "");
}

export async function POST(request: Request) {
  const raw = await request.text();
  if (!isGenuine(raw, request.headers)) return new Response(null, { status: 401 });
  const { event, data } = JSON.parse(raw);
  // A thrown error returns 500, so Paystack retries.
  if (event === "charge.success") await confirmPayment(data.reference);
  return new Response(null, { status: 200 });
}
EOF

write 'src/app/checkout/success/page.tsx' <<'EOF'
import Link from "next/link";
import { ClearCart } from "@/components/cart/clear-cart";
import { confirmPayment } from "@/server/paystack";

export default async function CheckoutResultPage({ searchParams }: { searchParams: Promise<{ reference?: string }> }) {
  const { reference } = await searchParams;
  const paid = typeof reference === "string" && (await confirmPayment(reference).catch(() => false));
  return (
    <div className="space-y-4">
      <h1 className="text-3xl font-semibold">{paid ? "Payment received" : "Payment not confirmed"}</h1>
      <p>{paid ? `Your order reference is ${reference}.` : "If money left your account, do not pay again. Contact us with your reference."}</p>
      {!paid && reference && <p>Reference: {reference}</p>}
      {paid && <ClearCart />}
      <Link href="/" className="underline">Back to the shop</Link>
    </div>
  );
}
EOF

write 'src/components/cart/clear-cart.tsx' <<'EOF'
"use client";
import { useEffect } from "react";
import { useCart } from "@/stores/cart";

export function ClearCart() {
  useEffect(() => {
    Promise.resolve(useCart.persist.rehydrate()).then(() => useCart.getState().clear());
  }, []);
  return null;
}
EOF

write 'src/components/cart/cart-sheet.tsx' <<'EOF'
"use client";
import { useState, useTransition } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Sheet, SheetContent, SheetHeader, SheetTitle } from "@/components/ui/sheet";
import { formatMoney, totals } from "@/lib/pricing";
import { placeOrder } from "@/server/orders";
import { useCart } from "@/stores/cart";

const fields = { customerName: "Full name", address: "Address", city: "City", postalCode: "Postal code", phone: "Phone" };

export function CartSheet() {
  const { lines, open, setOpen, setQuantity, clear } = useCart();
  const [message, setMessage] = useState("");
  const [pending, start] = useTransition();
  const sum = totals(lines.reduce((n, l) => n + l.priceCents * l.quantity, 0));

  function checkout(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const submitter = (e.nativeEvent as SubmitEvent).submitter;
    const form = Object.fromEntries(new FormData(e.currentTarget, submitter));
    start(async () => {
      const result = await placeOrder({ ...form, lines });
      // Paystack orders keep the cart until payment is confirmed.
      if (result.url) return window.location.assign(result.url);
      if (result.orderId) clear();
      setMessage(result.error ?? `Order placed. Reference: ${result.orderId}`);
    });
  }

  return (
    <Sheet open={open} onOpenChange={setOpen}>
      <SheetContent className="overflow-y-auto">
        <SheetHeader><SheetTitle>Your cart</SheetTitle></SheetHeader>
        <div className="space-y-4 px-4 pb-6">
          {lines.map((l) => (
            <div key={l.productId + l.variant} className="flex justify-between gap-2 text-sm">
              <div>{l.name}<br />{l.variant}, {formatMoney(l.priceCents)}</div>
              <div className="flex items-center gap-2">
                <Button size="sm" variant="outline" aria-label="Decrease quantity" onClick={() => setQuantity(l.productId, l.variant, l.quantity - 1)}>−</Button>
                {l.quantity}
                <Button size="sm" variant="outline" aria-label="Increase quantity" onClick={() => setQuantity(l.productId, l.variant, l.quantity + 1)}>+</Button>
              </div>
            </div>
          ))}
          {lines.length > 0 ? (
            <form onSubmit={checkout} className="space-y-2">
              <p className="font-semibold">Total {formatMoney(sum.totalCents)}</p>
              {Object.entries(fields).map(([name, label]) => (
                <Input key={name} name={name} placeholder={label} aria-label={label} required minLength={2} />
              ))}
              <Input name="email" type="email" placeholder="Email" aria-label="Email" required />
              <Button name="paymentMethod" value="paystack" className="w-full" disabled={pending}>Pay with Paystack</Button>
              <Button name="paymentMethod" value="delivery" variant="outline" className="w-full" disabled={pending}>Pay on delivery</Button>
              <p className="text-muted-foreground text-sm">Paystack charges in Ghana cedis.</p>
            </form>
          ) : <p>Your cart is empty.</p>}
          <p role="status">{message}</p>
        </div>
      </SheetContent>
    </Sheet>
  );
}
EOF

write 'src/app/admin/orders/page.tsx' <<'EOF'
import { Button } from "@/components/ui/button";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { OrderStatus } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { formatMoney } from "@/lib/pricing";
import { updateOrderStatus } from "@/server/admin-actions";
import { requireAdmin } from "@/server/admin-guard";

export default async function AdminOrdersPage() {
  await requireAdmin();
  const orders = await db.order.findMany({ orderBy: { createdAt: "desc" }, take: 50 });
  return (
    <>
      <h1 className="text-3xl font-semibold">Latest orders</h1>
      <Table>
        <TableHeader>
          <TableRow><TableHead>Date</TableHead><TableHead>Customer</TableHead><TableHead>Total</TableHead><TableHead>Payment</TableHead><TableHead>Status</TableHead></TableRow>
        </TableHeader>
        <TableBody>
          {orders.map((o) => (
            <TableRow key={o.id}>
              <TableCell>{o.createdAt.toLocaleDateString("en-GB")}</TableCell>
              <TableCell>{o.customerName}, {o.city}</TableCell>
              <TableCell>{formatMoney(o.totalCents)}</TableCell>
              <TableCell>{o.paymentStatus.toLowerCase()} ({o.paymentMethod})</TableCell>
              <TableCell>
                {o.status === "CANCELLED" ? "cancelled" : (
                  <form key={o.status} action={updateOrderStatus} className="flex gap-2">
                    <input type="hidden" name="id" value={o.id} />
                    <select name="status" defaultValue={o.status} aria-label="Order status" className="bg-background rounded-md border px-2">
                      {Object.values(OrderStatus).map((s) => <option key={s} value={s}>{s.toLowerCase()}</option>)}
                    </select>
                    <Button size="sm">Update</Button>
                  </form>
                )}
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </>
  );
}
EOF

[ -f .env ] || cp .env.example .env
for line in 'PAYSTACK_SECRET_KEY=""' 'PAYSTACK_WEBHOOK_SECRET=""' 'APP_URL="http://localhost:3000"' 'GHS_PER_USD=""'; do
  grep -q "^${line%%=*}=" .env || printf '\n%s\n' "$line" >> .env
done
echo 'Fill in .env, then run: npx prisma migrate dev --name add_payments && npx prisma generate'
