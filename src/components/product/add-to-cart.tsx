"use client";
import { useState } from "react";
import { Check, Minus, Plus } from "lucide-react";
import type { Product } from "@/generated/prisma/client";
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
          <legend className="mb-2 text-sm font-medium">Option: <span className="text-muted-foreground">{variant}</span></legend>
          <div className="flex flex-wrap gap-2">
            {product.variants.map((v) => (
              <button key={v} type="button" onClick={() => setVariant(v)} aria-pressed={v === variant}
                className={`min-w-11 rounded border px-4 py-2 text-sm ${v === variant ? "border-foreground font-semibold" : "text-muted-foreground"}`}>
                {v}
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
