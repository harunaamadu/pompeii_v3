"use client";
import { useState } from "react";
import { Check, Minus, Plus } from "lucide-react";
import type { Product } from "@/generated/prisma/client";
import { swatch } from "@/lib/swatches";
import { useCart } from "@/stores/cart";
import { Button } from "../ui/button";

export function AddToCart({ product }: { product: Product }) {
  const [variant, setVariant] = useState(product.variants[0] ?? "");
  const [quantity, setQuantity] = useState(1);
  const add = useCart((s) => s.add);
  const max = Math.min(product.stock, 10);
  const soldOut = max <= 0;
  const step =
    "flex h-full w-12 items-center justify-center hover:cursor-pointer disabled:opacity-30";

  return (
    <div className="space-y-5">
      {product.variants.length > 0 && (
        <fieldset>
          <legend className="mb-2 text-sm font-medium">
            Finish: <span className="text-muted-foreground">{variant}</span>
          </legend>
          <div className="flex flex-wrap gap-2">
            {product.variants.map((v) => (
              <button
                key={v}
                type="button"
                onClick={() => setVariant(v)}
                aria-pressed={v === variant}
                aria-label={v}
                title={v}
                className={`rounded-full border-2 p-0.5 ${v === variant ? "border-foreground" : "border-transparent"}`}
              >
                <span
                  className="block size-8 rounded-full border"
                  style={{ background: swatch(v) }}
                />
              </button>
            ))}
          </div>
        </fieldset>
      )}
      <p className="flex items-center gap-2 text-sm font-medium">
        {soldOut ? (
          "Sold out"
        ) : (
          <>
            <Check className="size-4 text-emerald-600" />
            {product.stock} in stock
          </>
        )}
      </p>
      <div className="flex items-center gap-2.5">
        <div className="flex h-12 items-center justify-between rounded-lg border">
          <button
            type="button"
            className={step}
            aria-label="Decrease quantity"
            disabled={quantity <= 1}
            onClick={() => setQuantity(quantity - 1)}
          >
            <Minus className="size-4" />
          </button>
          <span aria-live="polite" className="tabular-nums">
            {quantity}
          </span>
          <button
            type="button"
            className={step}
            aria-label="Increase quantity"
            disabled={quantity >= max}
            onClick={() => setQuantity(quantity + 1)}
          >
            <Plus className="size-4" />
          </button>
        </div>
        <Button
          disabled={soldOut}
          onClick={() =>
            add(
              {
                productId: product.id,
                name: product.name,
                priceCents: product.priceCents,
                variant,
              },
              quantity,
            )
          }
          className="flex-1 h-12 w-full text-sm font-semibold"
        >
          {soldOut ? "Sold out" : "Add to Cart"}
        </Button>
      </div>
    </div>
  );
}
