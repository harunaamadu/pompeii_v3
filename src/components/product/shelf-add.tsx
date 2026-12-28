"use client";

import { useCart } from "@/stores/cart";

type Props = {
  productId: string;
  name: string;
  variant: string;
  priceCents: number;
  soldOut: boolean;
};

export function ShelfAdd({ soldOut, ...line }: Props) {
  const add = useCart((s) => s.add);
  return (
    <button
      type="button"
      disabled={soldOut}
      onClick={() => add(line)}
      aria-label={soldOut ? `${line.name} is sold out` : `Add ${line.name} to bag`}
      className="text-[10px] font-semibold text-[#141517] dark:text-amber-400 hover:underline disabled:opacity-40 disabled:no-underline cursor-pointer disabled:cursor-not-allowed"
    >
      {soldOut ? "Sold out" : "+ Add"}
    </button>
  );
}