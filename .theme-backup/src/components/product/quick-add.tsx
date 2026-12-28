"use client";
import { useCart } from "@/stores/cart";

type Props = { productId: string; name: string; variant: string; priceCents: number; soldOut: boolean };

export function QuickAdd({ soldOut, ...line }: Props) {
  const add = useCart((s) => s.add);
  return (
    <button type="button" disabled={soldOut} onClick={() => add(line)}
      className={`px-3.5 py-2 text-xs font-semibold rounded-lg whitespace-nowrap shrink-0 transition-colors ${
        soldOut
          ? "bg-[#ECECE7] text-[#7A7F87] dark:bg-[#232730] dark:text-[#6B7280] cursor-not-allowed"
          : "bg-[#141517] text-white hover:bg-amber-600 dark:bg-[#F3F4F6] dark:text-[#111317] dark:hover:bg-amber-400 cursor-pointer"
      }`}>
      {soldOut ? "Sold out" : "Add to bag"}
    </button>
  );
}
