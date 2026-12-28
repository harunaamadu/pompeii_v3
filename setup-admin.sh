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

  @@index([category])
}

model Order {
  id            String      @id @default(cuid())
  status        OrderStatus @default(CONFIRMED)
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
EOF

write 'prisma/make-admin.ts' <<'EOF'
import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";

const email = process.argv[2]?.toLowerCase();
if (!email) throw new Error("Usage: npx tsx prisma/make-admin.ts you@example.com");
const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }) });
await db.user.update({ where: { email }, data: { role: "ADMIN" } });
await db.$disconnect();
console.log(`${email} is now an admin.`);
EOF

write 'src/proxy.ts' <<'EOF'
import { NextResponse } from "next/server";
import { auth } from "@/auth";

export const proxy = auth((req) => {
  if (!req.auth) return NextResponse.redirect(new URL("/sign-in", req.url));
});

export const config = { matcher: ["/account/:path*", "/admin/:path*"] };
EOF

write 'src/server/admin-guard.ts' <<'EOF'
import "server-only";
import { notFound, redirect } from "next/navigation";
import { auth } from "@/auth";
import { db } from "@/lib/db";

// Reads the role from the database, so removing admin rights takes effect at once.
export async function requireAdmin() {
  const id = (await auth())?.user?.id;
  if (!id) redirect("/sign-in");
  const user = await db.user.findUnique({ where: { id }, select: { role: true } });
  if (user?.role !== "ADMIN") notFound();
}
EOF

write 'src/server/admin-actions.ts' <<'EOF'
"use server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { OrderStatus } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { requireAdmin } from "@/server/admin-guard";

const productSchema = z.object({
  id: z.string(),
  price: z.coerce.number().positive().max(100000),
  stock: z.coerce.number().int().min(0),
  previousStock: z.coerce.number().int(),
});

export async function updateProduct(form: FormData) {
  await requireAdmin();
  const { id, price, stock, previousStock } = productSchema.parse(Object.fromEntries(form));
  // Only save if no order changed the stock while the page was open.
  const { count } = await db.product.updateMany({
    where: { id, stock: previousStock },
    data: { priceCents: Math.round(price * 100), stock, active: form.get("active") === "on" },
  });
  revalidatePath("/", "layout");
  redirect(count ? "/admin" : "/admin?stale=1");
}

export async function updateOrderStatus(form: FormData) {
  await requireAdmin();
  const id = z.string().parse(form.get("id"));
  const status = z.enum(OrderStatus).parse(form.get("status"));
  await db.$transaction(async (tx) => {
    // A cancelled order is final, so stock is never returned twice.
    const { count } = await tx.order.updateMany({ where: { id, status: { not: "CANCELLED" } }, data: { status } });
    if (!count || status !== "CANCELLED") return;
    for (const item of await tx.orderItem.findMany({ where: { orderId: id } })) {
      await tx.product.update({ where: { id: item.productId }, data: { stock: { increment: item.quantity } } });
    }
  });
  revalidatePath("/", "layout");
}
EOF

write 'src/app/admin/layout.tsx' <<'EOF'
import Link from "next/link";

// Access is checked in every page and action, not here: layouts do not re-run on each navigation.
export default function AdminLayout({ children }: { children: React.ReactNode }) {
  return (
    <div className="space-y-6">
      <nav className="flex gap-4 text-sm underline">
        <Link href="/admin">Products</Link>
        <Link href="/admin/orders">Orders</Link>
      </nav>
      {children}
    </div>
  );
}
EOF

write 'src/app/admin/page.tsx' <<'EOF'
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { db } from "@/lib/db";
import { updateProduct } from "@/server/admin-actions";
import { requireAdmin } from "@/server/admin-guard";

export default async function AdminProductsPage({ searchParams }: { searchParams: Promise<{ stale?: string }> }) {
  await requireAdmin();
  const products = await db.product.findMany({ orderBy: { name: "asc" } });
  return (
    <>
      <h1 className="text-3xl font-semibold">Products</h1>
      {(await searchParams).stale && <p role="alert">Stock changed while you were editing. Check the values and save again.</p>}
      {products.map((p) => (
        <form key={`${p.id}-${p.priceCents}-${p.stock}-${p.active}`} action={updateProduct} className="flex flex-wrap items-end gap-3 border-b pb-3">
          <input type="hidden" name="id" value={p.id} />
          <input type="hidden" name="previousStock" value={p.stock} />
          <p className="min-w-56 flex-1">{p.name}</p>
          <label className="text-sm">Price (USD)<Input name="price" type="number" step="0.01" min="0.01" defaultValue={p.priceCents / 100} required /></label>
          <label className="text-sm">Stock<Input name="stock" type="number" min="0" defaultValue={p.stock} required /></label>
          <label className="flex items-center gap-2 text-sm"><input type="checkbox" name="active" defaultChecked={p.active} /> Visible</label>
          <Button>Save</Button>
        </form>
      ))}
    </>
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
          <TableRow><TableHead>Date</TableHead><TableHead>Customer</TableHead><TableHead>Total</TableHead><TableHead>Status</TableHead></TableRow>
        </TableHeader>
        <TableBody>
          {orders.map((o) => (
            <TableRow key={o.id}>
              <TableCell>{o.createdAt.toLocaleDateString("en-GB")}</TableCell>
              <TableCell>{o.customerName}, {o.city}</TableCell>
              <TableCell>{formatMoney(o.totalCents)}</TableCell>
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

npx shadcn@latest add table
echo 'Now run: npx prisma migrate dev --name add_admin && npx prisma generate'
