#!/usr/bin/env bash
# Run from the project root with your work committed.
set -euo pipefail
[ -f prisma/schema.prisma ] || { echo "Run this in the project root."; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Commit your changes first."; exit 1; }
write() { mkdir -p "$(dirname "$1")"; cat > "$1"; echo "wrote $1"; }

# Schema and account page are edited in place, keeping your other changes.
node <<'JS'
const fs = require("fs");
const read = (f) => fs.readFileSync(f, "utf8").replace(/\r\n/g, "\n");
const schema = "prisma/schema.prisma";
let s = read(schema);
if (!s.includes("model Address ")) {
  s = s.replace(/model User \{\n/, "$&  addresses    Address[]\n") + `
model Address {
  id           String   @id @default(cuid())
  userId       String
  customerName String
  address      String
  city         String
  postalCode   String
  phone        String
  isDefault    Boolean  @default(false)
  createdAt    DateTime @default(now())
  user         User     @relation(fields: [userId], references: [id], onDelete: Cascade)

  @@index([userId])
}
`;
  fs.writeFileSync(schema, s);
}
const page = "src/app/(storefront)/account/page.tsx";
let p = read(page);
if (!p.includes("<AddressBook")) {
  const next = p.replace(/^( *)<form action=\{signOutAction\}>/m, "$1<AddressBook />\n$&");
  if (next === p) console.log(`Add <AddressBook /> to ${page} by hand.`);
  else fs.writeFileSync(page, 'import { AddressBook } from "@/components/account/address-book";\n' + next);
}
JS

write 'src/server/address-actions.ts' <<'EOF'
"use server";
import { revalidatePath } from "next/cache";
import { z } from "zod";
import { auth } from "@/auth";
import { db } from "@/lib/db";

const text = z.string().trim().min(2).max(120);
const schema = z.object({ customerName: text, address: text, city: text, postalCode: text, phone: text });
const userId = async () => (await auth())?.user?.id;

// Every query is scoped to the signed-in user, so one customer cannot touch another's addresses.
export async function getCheckoutProfile() {
  const session = await auth();
  if (!session?.user?.id) return { email: "", addresses: [] };
  const addresses = await db.address.findMany({
    where: { userId: session.user.id },
    orderBy: [{ isDefault: "desc" }, { createdAt: "desc" }],
  });
  return { email: session.user.email ?? "", addresses };
}

export async function saveAddress(input: unknown) {
  const id = await userId();
  const parsed = schema.safeParse(input);
  if (!id || !parsed.success) return;
  const existing = await db.address.findMany({ where: { userId: id } });
  const duplicate = existing.some((a) => a.address === parsed.data.address && a.postalCode === parsed.data.postalCode);
  if (duplicate || existing.length >= 10) return;
  await db.address.create({ data: { ...parsed.data, userId: id, isDefault: existing.length === 0 } });
  revalidatePath("/account");
}

export async function addAddress(form: FormData) {
  await saveAddress(Object.fromEntries(form));
}

export async function setDefaultAddress(form: FormData) {
  const id = await userId();
  if (!id) return;
  const addressId = String(form.get("id"));
  if (!(await db.address.findFirst({ where: { id: addressId, userId: id } }))) return;
  await db.$transaction([
    db.address.updateMany({ where: { userId: id }, data: { isDefault: false } }),
    db.address.update({ where: { id: addressId }, data: { isDefault: true } }),
  ]);
  revalidatePath("/account");
}

export async function deleteAddress(form: FormData) {
  const id = await userId();
  if (!id) return;
  await db.address.deleteMany({ where: { id: String(form.get("id")), userId: id } });
  revalidatePath("/account");
}
EOF

write 'src/server/cart-actions.ts' <<'EOF'
"use server";
import { z } from "zod";
import { db } from "@/lib/db";

// Fresh details for the items in the cart, including carts saved before this change.
export async function getCartProducts(ids: unknown) {
  return db.product.findMany({
    where: { id: { in: z.array(z.string()).max(50).parse(ids) } },
    select: { id: true, imageUrl: true, dimensions: true, stock: true },
  });
}
EOF

write 'src/components/account/address-book.tsx' <<'EOF'
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { addAddress, deleteAddress, getCheckoutProfile, setDefaultAddress } from "@/server/address-actions";

const fields = [
  ["customerName", "Full name", "name"], ["address", "Address", "street-address"], ["city", "City", "address-level2"],
  ["postalCode", "Postal code or GhanaPost GPS", "postal-code"], ["phone", "Phone", "tel"],
];

export async function AddressBook() {
  const { addresses } = await getCheckoutProfile();
  return (
    <section className="max-w-xl space-y-4">
      <h2 className="text-xl font-semibold">Saved addresses</h2>
      {addresses.length === 0 && <p className="text-muted-foreground">No saved addresses yet.</p>}
      {addresses.map((a) => (
        <div key={a.id} className="flex flex-wrap items-start justify-between gap-3 rounded-lg border p-4 text-sm">
          <p><b>{a.customerName}</b>{a.isDefault && " (default)"}<br />{a.address}, {a.city} {a.postalCode}<br />{a.phone}</p>
          <div className="flex gap-2">
            {!a.isDefault && (
              <form action={setDefaultAddress}><input type="hidden" name="id" value={a.id} /><Button size="sm" variant="outline">Make default</Button></form>
            )}
            <form action={deleteAddress}><input type="hidden" name="id" value={a.id} /><Button size="sm" variant="ghost">Delete</Button></form>
          </div>
        </div>
      ))}
      <form action={addAddress} className="grid gap-2 sm:grid-cols-2">
        {fields.map(([name, label, autoComplete]) => (
          <Input key={name} name={name} placeholder={label} aria-label={label} autoComplete={autoComplete} required minLength={2} maxLength={120} />
        ))}
        <Button>Add address</Button>
      </form>
    </section>
  );
}
EOF

write 'src/components/cart/cart-sheet.tsx' <<'EOF'
"use client";
import { useEffect, useState, useTransition } from "react";
import Image from "next/image";
import Link from "next/link";
import { Minus, Plus, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Sheet, SheetContent, SheetHeader, SheetTitle } from "@/components/ui/sheet";
import { formatMoney, totals } from "@/lib/pricing";
import { getCheckoutProfile, saveAddress } from "@/server/address-actions";
import { getCartProducts } from "@/server/cart-actions";
import { placeOrder } from "@/server/orders";
import { useCart } from "@/stores/cart";

const fields = [
  ["customerName", "Full name", "name"], ["address", "Address", "street-address"], ["city", "City", "address-level2"],
  ["postalCode", "Postal code or GhanaPost GPS", "postal-code"], ["phone", "Phone", "tel"],
] as const;

type Profile = Awaited<ReturnType<typeof getCheckoutProfile>>;
type Info = Awaited<ReturnType<typeof getCartProducts>>[number];

export function CartSheet() {
  const { lines, open, setOpen, setQuantity, clear } = useCart();
  const [message, setMessage] = useState("");
  const [profile, setProfile] = useState<Profile>({ email: "", addresses: [] });
  const [selected, setSelected] = useState<string>();
  const [info, setInfo] = useState<Info[]>([]);
  const [confirmClear, setConfirmClear] = useState(false);
  const [pending, start] = useTransition();
  const sum = totals(lines.reduce((n, l) => n + l.priceCents * l.quantity, 0));
  const ids = [...new Set(lines.map((l) => l.productId))].join(",");
  // The default address is listed first; "new" leaves the fields empty.
  const address = selected === "new" ? undefined : (profile.addresses.find((a) => a.id === selected) ?? profile.addresses[0]);

  useEffect(() => {
    if (open) getCheckoutProfile().then(setProfile).catch(() => {});
  }, [open]);
  useEffect(() => {
    if (open && ids) getCartProducts(ids.split(",")).then(setInfo).catch(() => {});
  }, [open, ids]);

  function checkout(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const submitter = (e.nativeEvent as SubmitEvent).submitter;
    const form = Object.fromEntries(new FormData(e.currentTarget, submitter));
    start(async () => {
      const result = await placeOrder({ ...form, lines });
      if (!result.error && form.save) await saveAddress(form).catch(() => {});
      // Paystack orders keep the cart until payment is confirmed.
      if (result.url) return window.location.assign(result.url);
      if (result.orderId) clear();
      setMessage(result.error ?? `Order placed. Reference: ${result.orderId}`);
    });
  }

  return (
    <Sheet open={open} onOpenChange={(next) => { setOpen(next); setConfirmClear(false); }}>
      <SheetContent className="overflow-y-auto">
        <SheetHeader><SheetTitle>Your cart</SheetTitle></SheetHeader>
        <div className="space-y-4 px-4 pb-6">
          {lines.map((l) => {
            const p = info.find((i) => i.id === l.productId);
            const max = Math.min(10, p?.stock ?? 10);
            return (
              <div key={l.productId + l.variant} className="flex gap-3 border-b pb-4 text-sm">
                <Link href={`/products/${l.productId}`} onClick={() => setOpen(false)} aria-label={l.name} className="relative size-20 shrink-0 overflow-hidden rounded-md bg-muted">
                  {p?.imageUrl && <Image src={p.imageUrl} alt="" fill sizes="80px" className="object-cover" />}
                </Link>
                <div className="min-w-0 flex-1 space-y-1">
                  <p className="font-semibold">{l.name}</p>
                  <p className="text-xs text-muted-foreground">Finish: {l.variant}</p>
                  {p && <p className="text-xs text-muted-foreground">Size: {p.dimensions}</p>}
                  <p>{formatMoney(l.priceCents * l.quantity)}</p>
                  <div className="flex items-center gap-2">
                    <Button size="icon-sm" variant="outline" aria-label="Decrease quantity" onClick={() => setQuantity(l.productId, l.variant, l.quantity - 1)}><Minus /></Button>
                    <span className="tabular-nums">{l.quantity}</span>
                    <Button size="icon-sm" variant="outline" aria-label="Increase quantity" disabled={l.quantity >= max} onClick={() => setQuantity(l.productId, l.variant, l.quantity + 1)}><Plus /></Button>
                    <Button size="icon-sm" variant="ghost" className="ml-auto" aria-label={`Remove ${l.name}`} onClick={() => setQuantity(l.productId, l.variant, 0)}><Trash2 /></Button>
                  </div>
                </div>
              </div>
            );
          })}

          {lines.length > 0 ? (
            <>
              <div className="flex justify-end gap-2">
                {confirmClear ? (
                  <>
                    <Button size="sm" variant="destructive" onClick={() => { clear(); setConfirmClear(false); }}>Yes, clear cart</Button>
                    <Button size="sm" variant="ghost" onClick={() => setConfirmClear(false)}>Keep items</Button>
                  </>
                ) : (
                  <Button size="sm" variant="ghost" onClick={() => setConfirmClear(true)}>Clear cart</Button>
                )}
              </div>
              {profile.addresses.length > 0 && (
                <label className="block text-sm font-medium">
                  Deliver to
                  <select value={address?.id ?? "new"} onChange={(e) => setSelected(e.target.value)} className="mt-1 h-9 w-full rounded-md border bg-background px-2">
                    {profile.addresses.map((a) => <option key={a.id} value={a.id}>{a.customerName}, {a.address}, {a.city}</option>)}
                    <option value="new">A new address</option>
                  </select>
                </label>
              )}
              {/* The key refills the fields when another address is chosen. */}
              <form key={address?.id ?? "new"} onSubmit={checkout} className="space-y-2">
                {fields.map(([name, label, autoComplete]) => (
                  <Input key={name} name={name} placeholder={label} aria-label={label} autoComplete={autoComplete} defaultValue={address?.[name]} required minLength={2} />
                ))}
                <Input key={profile.email} name="email" type="email" autoComplete="email" placeholder="Email" aria-label="Email" defaultValue={profile.email} required />
                {profile.email && !address && (
                  <label className="flex items-center gap-2 text-sm"><input type="checkbox" name="save" defaultChecked /> Save this address</label>
                )}
                <p className="font-semibold">
                  Total {formatMoney(sum.totalCents)}
                  <span className="block text-xs font-normal text-muted-foreground">Includes shipping {formatMoney(sum.shippingCents)} and tax {formatMoney(sum.taxCents)}</span>
                </p>
                <Button name="paymentMethod" value="paystack" className="w-full" disabled={pending}>Pay with Paystack</Button>
                <Button name="paymentMethod" value="delivery" variant="outline" className="w-full" disabled={pending}>Pay on delivery</Button>
                <p className="text-sm text-muted-foreground">Paystack charges in Ghana cedis.</p>
              </form>
            </>
          ) : (
            <p>Your cart is empty.</p>
          )}
          <p role="status">{message}</p>
        </div>
      </SheetContent>
    </Sheet>
  );
}
EOF

echo 'Now run: npx prisma migrate dev --name add_addresses && npx prisma generate'
