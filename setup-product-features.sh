#!/usr/bin/env bash
# Run AFTER setup-product-page.sh, from the project root, with your work committed.
set -euo pipefail
[ -f src/components/product/product-tabs.tsx ] || { echo "Run setup-product-page.sh first."; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Commit your changes first."; exit 1; }
write() { mkdir -p "$(dirname "$1")"; cat > "$1"; echo "wrote $1"; }

# Schema and admin menu are edited in place, keeping your other changes.
node <<'JS'
const fs = require("fs");
function edit(file, anchor, extra, marker) {
  let s = fs.readFileSync(file, "utf8").replace(/\r\n/g, "\n");
  if (s.includes(marker)) return;
  const next = s.replace(anchor, (m) => m + extra);
  if (next === s) throw new Error(`Could not edit ${file} near ${anchor}`);
  fs.writeFileSync(file, next);
}
const schema = "prisma/schema.prisma";
edit(schema, /model Product \{\n/, "  features       String[]    @default([])\n  questions      Question[]\n  views          ProductView[]\n", "views          ProductView[]");
edit(schema, /model User \{\n/, "  questions    Question[]\n", "  questions    Question[]\n");
edit("src/app/(storefront)/admin/layout.tsx", /<Link href="\/admin\/orders">Orders<\/Link>/, '\n        <Link href="/admin/questions">Questions</Link>', "/admin/questions");
if (!fs.readFileSync(schema, "utf8").includes("model Question ")) fs.appendFileSync(schema, `
model Question {
  id        String   @id @default(cuid())
  productId String
  userId    String
  body      String
  answer    String?
  createdAt DateTime @default(now())
  product   Product  @relation(fields: [productId], references: [id], onDelete: Cascade)
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)

  @@index([productId])
}

model ProductView {
  productId String
  visitor   String
  seenAt    DateTime
  product   Product  @relation(fields: [productId], references: [id], onDelete: Cascade)

  @@id([productId, visitor])
}
`);
JS

write 'src/app/(storefront)/products/[id]/page.tsx' <<'EOF'
import Link from "next/link";
import { notFound } from "next/navigation";
import { MessageCircle, Star } from "lucide-react";
import { AddToCart } from "@/components/product/add-to-cart";
import { ProductGallery } from "@/components/product/product-gallery";
import { ProductTabs } from "@/components/product/product-tabs";
import { RecordView } from "@/components/product/record-view";
import { RelatedProducts } from "@/components/product/related-products";
import { Reviews } from "@/components/product/reviews";
import { ShareButton } from "@/components/product/share-button";
import { WishlistButton } from "@/components/product/wishlist-button";
import { Questions } from "@/components/product/questions";
import { SizeGuide } from "@/components/product/size-guide";
import { ViewerCount } from "@/components/product/viewer-count";
import { db } from "@/lib/db";
import { formatMoney } from "@/lib/pricing";
import { getProduct, getProducts } from "@/server/products";

export default async function ProductPage({ params }: { params: Promise<{ id: string }> }) {
  const p = await getProduct((await params).id);
  if (!p) notFound();
  const [rating, sameCategory] = await Promise.all([
    db.review.aggregate({ where: { productId: p.id }, _avg: { rating: true }, _count: true }),
    getProducts(p.category),
  ]);
  const average = rating._avg.rating ?? 0;
  const was = p.compareAtCents && p.compareAtCents > p.priceCents ? p.compareAtCents : null;
  const images = [...new Set([p.imageUrl, ...p.images].filter((src): src is string => Boolean(src)))];
  const details = [["SKU", p.sku], ["Category", p.category], ["Material", p.material], ["Dimensions", p.dimensions]];

  return (
    <div className="space-y-12 md:space-y-16">
      <RecordView productId={p.id} />
      <div className="grid gap-8 md:grid-cols-2 lg:gap-12">
        <ProductGallery key={p.id} images={images} name={p.name} discount={was ? Math.round((1 - p.priceCents / was) * 100) : 0} />

        <div className="space-y-5">
          <nav aria-label="Breadcrumb" className="flex flex-wrap gap-2 text-xs text-muted-foreground">
            <Link href="/">Home</Link><span>›</span>
            <Link href={{ pathname: "/shop", query: { category: p.category } }}>{p.category}</Link><span>›</span>
            <span aria-current="page">{p.name}</span>
          </nav>
          <h1 className="text-3xl font-bold md:text-4xl">{p.name}</h1>
          <p className="text-muted-foreground">{p.summary}</p>
          {rating._count > 0 && (
            <p className="flex items-center gap-2 text-sm">
              <span className="flex" aria-label={`${average.toFixed(1)} out of 5`}>
                {[1, 2, 3, 4, 5].map((n) => <Star key={n} className={`size-4 ${n <= Math.round(average) ? "fill-primary text-primary" : "text-muted-foreground"}`} />)}
              </span>
              {rating._count} {rating._count === 1 ? "review" : "reviews"}
            </p>
          )}
          <p className="flex items-baseline gap-3">
            <span className="text-2xl font-bold">{formatMoney(p.priceCents)}</span>
            {was && <s className="text-muted-foreground">{formatMoney(was)}</s>}
          </p>
          <ViewerCount productId={p.id} />
          <AddToCart key={p.id} product={p} />
          <SizeGuide name={p.name} dimensions={p.dimensions} />
          <div className="flex flex-wrap gap-6">
            <WishlistButton productId={p.id} />
            <a href="#questions" className="flex items-center gap-2 text-sm font-medium hover:text-primary"><MessageCircle className="size-4" />Ask question</a>
            <ShareButton title={p.name} />
          </div>
          <dl className="grid grid-cols-[110px_1fr] gap-y-2 border-t pt-5 text-sm">
            <dt className="text-muted-foreground">SKU</dt><dd>{p.sku}</dd>
            <dt className="text-muted-foreground">Category</dt><dd>{p.category}</dd>
            {p.tags.length > 0 && <><dt className="text-muted-foreground">Tags</dt><dd>{p.tags.join(", ")}</dd></>}
          </dl>
        </div>
      </div>

      <ProductTabs
        tabs={[
          { id: "description", label: "Description", content: (
            <div className="space-y-4">
              <p>{p.summary}</p>
              <h2 className="font-semibold">Information</h2>
              <ul className="list-disc space-y-2 pl-5 text-muted-foreground">{p.features.map((f) => <li key={f}>{f}</li>)}<li>{p.material}</li><li>{p.dimensions}</li></ul>
            </div>
          ) },
          { id: "info", label: "Additional Info", content: (
            <dl className="divide-y">
              {details.map(([label, value]) => (
                <div key={label} className="grid grid-cols-[120px_1fr] py-3 text-sm"><dt className="font-medium">{label}</dt><dd>{value}</dd></div>
              ))}
            </dl>
          ) },
          { id: "reviews", label: `Reviews (${rating._count})`, content: <div className="[&>section]:mt-0"><Reviews productId={p.id} /></div> },
          { id: "questions", label: "Questions", content: <Questions productId={p.id} /> },
        ]}
      />

      <RelatedProducts products={sameCategory.filter((r) => r.id !== p.id).concat((await getProducts()).filter((r) => r.category !== p.category)).slice(0, 8)} />
    </div>
  );
}
EOF

write 'src/app/(storefront)/admin/questions/page.tsx' <<'EOF'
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
EOF

write 'src/server/product-actions.ts' <<'EOF'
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
EOF

write 'src/lib/swatches.ts' <<'EOF'
const colors: Record<string, string> = {
  Obsidian: "#17181a", Graphite: "#4a4d52", "Warm Silver": "#cbc6bd", "Brushed Brass": "#b5944f", "Aged Bronze": "#6e5434",
  "Graphite & Walnut": "linear-gradient(135deg,#4a4d52 50%,#6b4428 50%)", "Matte Sand & Oak": "linear-gradient(135deg,#d6c7ab 50%,#b08a5a 50%)",
  "Raw Silver": "#c5c8cc", "Slate Charcoal": "#3d4147", "Slate Wool": "#70757c", "Basalt Black": "#222325",
  "Anodized Silver": "#bfc3c8", "Matte Charcoal": "#33363a", "Warm Brass": "#bf9a55", "Roman Travertine": "#d8cbb5", "Smoked Slate": "#575a5e",
};
export const swatch = (name: string) => colors[name] ?? "#a3a3a3";
EOF

write 'prisma/update-products.ts' <<'EOF'
import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";

// Feature bullets taken from each product's own description.
const features: Record<string, string[]> = {
  "obsidian-nc1": ["CNC-milled anodized aluminum", "Adaptive noise cancellation", "42-hour battery"],
  "alabaster-dome-lamp": ["Hand-finished translucent alabaster shade", "Bent brushed brass stem", "Stepless warm dimming"],
  "vesuvio-espresso-mk2": ["PID temperature control", "Matte graphite steel housing", "Walnut portafilter trim"],
  "strata-75-keyboard": ["Gasket-mounted 75% layout", "Bead-blasted aluminum body", "Tactile stone PBT caps"],
  "solis-wool-speaker": ["Omnidirectional sound", "Acoustic slate wool wrap", "Machined rotary volume ring"],
  "datum-usb-dock": ["Single-cable Thunderbolt connection", "96W host charging", "Dual 4K display output", "SD 4.0 card access"],
  "monolith-headphone-stand": ["Weighted machined base", "Soft silicone cradle"],
  "travertine-desk-tray": ["Natural unfilled travertine", "For watches, keys and small items"],
};

async function main() {
  const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }) });
  // Only features are written, so your prices and stock stay as they are.
  for (const [id, list] of Object.entries(features)) {
    const { count } = await db.product.updateMany({ where: { id }, data: { features: list } });
    console.log(`${id}: ${count ? "updated" : "not found"}`);
  }
  await db.$disconnect();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
EOF

write 'src/components/product/product-tabs.tsx' <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { Tabs } from "radix-ui";

export function ProductTabs({ tabs }: { tabs: { id: string; label: string; content: React.ReactNode }[] }) {
  const [value, setValue] = useState(tabs[0]?.id);
  useEffect(() => {
    const open = () => {
      if (location.hash === "#questions") setValue("questions");
    };
    open();
    window.addEventListener("hashchange", open);
    return () => window.removeEventListener("hashchange", open);
  }, []);
  return (
    <Tabs.Root id="questions" value={value} onValueChange={setValue} className="grid gap-6 md:grid-cols-[200px_1fr] md:gap-10">
      <Tabs.List className="flex gap-6 overflow-x-auto border-b md:flex-col md:gap-4 md:border-0">
        {tabs.map((t) => (
          <Tabs.Trigger key={t.id} value={t.id}
            className="shrink-0 border-b-2 border-transparent pb-2 text-left font-semibold text-muted-foreground data-[state=active]:border-foreground data-[state=active]:text-foreground md:self-start">
            {t.label}
          </Tabs.Trigger>
        ))}
      </Tabs.List>
      {tabs.map((t) => <Tabs.Content key={t.id} value={t.id} className="min-w-0">{t.content}</Tabs.Content>)}
    </Tabs.Root>
  );
}
EOF

write 'src/components/product/add-to-cart.tsx' <<'EOF'
"use client";
import { useState } from "react";
import { Check, Minus, Plus } from "lucide-react";
import type { Product } from "@/generated/prisma/client";
import { swatch } from "@/lib/swatches";
import { useCart } from "@/stores/cart";

export function AddToCart({ product }: { product: Product }) {
  const [variant, setVariant] = useState(product.variants[0] ?? "");
  const [quantity, setQuantity] = useState(1);
  const add = useCart((s) => s.add);
  const max = Math.min(product.stock, 10);
  const soldOut = max <= 0;
  const step = "flex h-full w-12 items-center justify-center disabled:opacity-30";

  return (
    <div className="space-y-5">
      {product.variants.length > 0 && (
        <fieldset>
          <legend className="mb-2 text-sm font-medium">Finish: <span className="text-muted-foreground">{variant}</span></legend>
          <div className="flex flex-wrap gap-2">
            {product.variants.map((v) => (
              <button key={v} type="button" onClick={() => setVariant(v)} aria-pressed={v === variant} aria-label={v} title={v}
                className={`rounded-full border-2 p-0.5 ${v === variant ? "border-foreground" : "border-transparent"}`}>
                <span className="block size-8 rounded-full border" style={{ background: swatch(v) }} />
              </button>
            ))}
          </div>
        </fieldset>
      )}
      <p className="flex items-center gap-2 text-sm font-medium">
        {soldOut ? "Sold out" : <><Check className="size-4 text-emerald-600" />{product.stock} in stock</>}
      </p>
      <div className="flex h-12 items-center justify-between rounded border">
        <button type="button" className={step} aria-label="Decrease quantity" disabled={quantity <= 1} onClick={() => setQuantity(quantity - 1)}><Minus className="size-4" /></button>
        <span aria-live="polite" className="tabular-nums">{quantity}</span>
        <button type="button" className={step} aria-label="Increase quantity" disabled={quantity >= max} onClick={() => setQuantity(quantity + 1)}><Plus className="size-4" /></button>
      </div>
      <button type="button" disabled={soldOut}
        onClick={() => add({ productId: product.id, name: product.name, priceCents: product.priceCents, variant }, quantity)}
        className="h-12 w-full rounded bg-foreground text-sm font-semibold text-background hover:opacity-90 disabled:opacity-40">
        {soldOut ? "Sold out" : "Add to Cart"}
      </button>
    </div>
  );
}
EOF

write 'src/components/product/viewer-count.tsx' <<'EOF'
"use client";
import { useEffect, useState } from "react";
import { Eye } from "lucide-react";
import { countViewers } from "@/server/product-actions";

export function ViewerCount({ productId }: { productId: string }) {
  const [count, setCount] = useState(0);
  useEffect(() => {
    const ping = () => {
      if (!document.hidden) countViewers(productId).then(setCount).catch(() => {});
    };
    ping();
    const timer = setInterval(ping, 60_000);
    return () => clearInterval(timer);
  }, [productId]);
  if (count < 2) return null; // "1 person" would only be the visitor
  return <p className="flex items-center gap-2 text-sm"><Eye className="size-4" /><b>{count}</b> people are looking at this product</p>;
}
EOF

write 'src/components/product/size-guide.tsx' <<'EOF'
"use client";
import { Ruler, X } from "lucide-react";
import { Dialog } from "radix-ui";

export function SizeGuide({ name, dimensions }: { name: string; dimensions: string }) {
  return (
    <Dialog.Root>
      <Dialog.Trigger className="flex items-center gap-2 text-sm font-medium hover:text-primary"><Ruler className="size-4" />Size guide</Dialog.Trigger>
      <Dialog.Portal>
        <Dialog.Overlay className="fixed inset-0 z-50 bg-black/50" />
        <Dialog.Content className="fixed left-1/2 top-1/2 z-50 w-[min(90vw,26rem)] -translate-x-1/2 -translate-y-1/2 space-y-3 rounded-lg border bg-background p-6">
          <Dialog.Title className="pr-8 text-lg font-bold">{name}</Dialog.Title>
          <Dialog.Description className="text-sm text-muted-foreground">Dimensions and weight. This item comes in one size.</Dialog.Description>
          <p className="font-medium">{dimensions}</p>
          <Dialog.Close aria-label="Close" className="absolute right-4 top-4"><X className="size-4" /></Dialog.Close>
        </Dialog.Content>
      </Dialog.Portal>
    </Dialog.Root>
  );
}
EOF

write 'src/components/product/questions.tsx' <<'EOF'
import Link from "next/link";
import { auth } from "@/auth";
import { db } from "@/lib/db";
import { askQuestion } from "@/server/product-actions";

export async function Questions({ productId }: { productId: string }) {
  const userId = (await auth())?.user?.id;
  // Answered questions are public; unanswered ones show only to their author.
  const questions = await db.question.findMany({
    where: { productId, OR: [{ answer: { not: null } }, ...(userId ? [{ userId }] : [])] },
    orderBy: { createdAt: "desc" },
    take: 20,
  });
  return (
    <div className="max-w-2xl space-y-4">
      {questions.length === 0 && <p className="text-muted-foreground">No answered questions yet.</p>}
      {questions.map((q) => (
        <article key={q.id} className="border-b pb-3">
          <p className="font-semibold">{q.body}</p>
          <p className="text-muted-foreground">{q.answer ?? "Waiting for an answer."}</p>
        </article>
      ))}
      {userId ? (
        <form action={askQuestion} className="space-y-3">
          <input type="hidden" name="productId" value={productId} />
          <textarea name="body" required minLength={5} maxLength={500} aria-label="Your question" placeholder="Ask about this product" className="min-h-24 w-full rounded border bg-background p-3 text-sm" />
          <button className="h-10 rounded bg-foreground px-5 text-sm font-semibold text-background">Send question</button>
        </form>
      ) : <Link href="/sign-in" className="underline">Sign in to ask a question</Link>}
    </div>
  );
}
EOF

echo 'Now run: npx prisma migrate dev --name add_product_features && npx prisma generate && npx tsx prisma/update-products.ts'
