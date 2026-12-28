"use client";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { useCart } from "@/stores/cart";
import type { Product } from "@/generated/prisma/client";

export function AddToCart({ product }: { product: Product }) {
  const [variant, setVariant] = useState(product.variants[0] ?? "");
  const add = useCart((s) => s.add);
  return (
    <div className="space-y-4">
      <div className="flex flex-wrap gap-2">
        {product.variants.map((v) => (
          <Button key={v} variant={v === variant ? "default" : "outline"} aria-pressed={v === variant} onClick={() => setVariant(v)}>{v}</Button>
        ))}
      </div>
      <Button size="lg" disabled={product.stock === 0}
        onClick={() => add({ productId: product.id, name: product.name, priceCents: product.priceCents, variant })}>
        {product.stock === 0 ? "Sold out" : "Add to cart"}
      </Button>
    </div>
  );
}
