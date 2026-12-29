import { create } from "zustand";
import { persist } from "zustand/middleware";

export type CartLine = { productId: string; name: string; variant: string; priceCents: number; quantity: number };
type CartState = {
  lines: CartLine[];
  open: boolean;
  setOpen: (open: boolean) => void;
  add: (line: Omit<CartLine, "quantity">, quantity?: number) => void;
  setQuantity: (productId: string, variant: string, quantity: number) => void;
  clear: () => void;
};
const same = (a: CartLine, id: string, v: string) => a.productId === id && a.variant === v;

export const useCart = create<CartState>()(
  persist(
    (set) => ({
      lines: [],
      open: false,
      setOpen: (open) => set({ open }),
      add: (line, quantity = 1) =>
        set((s) => {
          const found = s.lines.some((l) => same(l, line.productId, line.variant));
          return {
            open: true,
            lines: found
              ? s.lines.map((l) => (same(l, line.productId, line.variant) ? { ...l, quantity: Math.min(l.quantity + quantity, 10) } : l))
              : [...s.lines, { ...line, quantity: Math.min(quantity, 10) }],
          };
        }),
      setQuantity: (id, v, quantity) =>
        set((s) => ({
          lines: s.lines.flatMap((l) =>
            !same(l, id, v) ? [l] : quantity > 0 ? [{ ...l, quantity: Math.min(quantity, 10) }] : [],
          ),
        })),
      clear: () => set({ lines: [] }),
    }),
    { name: "pompeii-cart", partialize: (s) => ({ lines: s.lines }), skipHydration: true },
  ),
);
