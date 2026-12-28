"use client";
import { useCart } from "@/stores/cart";
import { Button } from "../ui/button";

type Props = {
  productId: string;
  name: string;
  variant: string;
  priceCents: number;
  soldOut: boolean;
};

export function QuickAdd({ soldOut, ...line }: Props) {
  const add = useCart((s) => s.add);
  return (
    <Button
      disabled={soldOut}
      onClick={() => add(line)}
      className={`text-xs ${
        soldOut
          ? "bg-muted text-muted-foreground cursor-not-allowed"
          : "bg-primary text-primary-foreground"
      }`}
    >
      {soldOut ? "Sold out" : "Add to bag"}
    </Button>
  );
}
