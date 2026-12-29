"use client";
import { useState, useTransition } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  Sheet,
  SheetContent,
  SheetHeader,
  SheetTitle,
} from "@/components/ui/sheet";
import { formatMoney, totals } from "@/lib/pricing";
import { placeOrder } from "@/server/orders";
import { useCart } from "@/stores/cart";

const fields = {
  customerName: "Full name",
  address: "Address",
  city: "City",
  postalCode: "Postal code",
  phone: "Phone",
};

export function CartSheet() {
  const { lines, open, setOpen, setQuantity, clear } = useCart();
  const [message, setMessage] = useState("");
  const [pending, start] = useTransition();
  const sum = totals(lines.reduce((n, l) => n + l.priceCents * l.quantity, 0));

  function checkout(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const submitter = (e.nativeEvent as SubmitEvent).submitter;
    const form = Object.fromEntries(new FormData(e.currentTarget, submitter));
    start(async () => {
      const result = await placeOrder({ ...form, lines });
      // Paystack orders keep the cart until payment is confirmed.
      if (result.url) return window.location.assign(result.url);
      if (result.orderId) clear();
      setMessage(result.error ?? `Order placed. Reference: ${result.orderId}`);
    });
  }

  return (
    <Sheet open={open} onOpenChange={setOpen}>
      <SheetContent className="overflow-y-auto">
        <SheetHeader>
          <SheetTitle>Your cart</SheetTitle>
        </SheetHeader>
        <div className="space-y-4 px-4 pb-6">
          {lines.map((l) => (
            <div
              key={l.productId + l.variant}
              className="flex justify-between gap-2 text-sm"
            >
              <div>
                {l.name}
                <br />
                {l.variant}, {formatMoney(l.priceCents)}
              </div>
              <div className="flex items-center gap-2">
                <Button
                  size="sm"
                  variant="outline"
                  aria-label="Decrease quantity"
                  onClick={() =>
                    setQuantity(l.productId, l.variant, l.quantity - 1)
                  }
                >
                  −
                </Button>
                {l.quantity}
                <Button
                  size="sm"
                  variant="outline"
                  aria-label="Increase quantity"
                  onClick={() =>
                    setQuantity(l.productId, l.variant, l.quantity + 1)
                  }
                >
                  +
                </Button>
              </div>
            </div>
          ))}
          {lines.length > 0 ? (
            <form onSubmit={checkout} className="space-y-2">
              <p className="font-semibold">
                Total {formatMoney(sum.totalCents)}
              </p>
              {Object.entries(fields).map(([name, label]) => (
                <Input
                  key={name}
                  name={name}
                  placeholder={label}
                  aria-label={label}
                  required
                  minLength={2}
                  autoComplete="true"
                />
              ))}
              <Input
                name="email"
                type="email"
                placeholder="Email"
                aria-label="Email"
                required
              />
              <Button
                name="paymentMethod"
                value="paystack"
                className="w-full"
                disabled={pending}
              >
                Pay with Paystack
              </Button>
              <Button
                name="paymentMethod"
                value="delivery"
                variant="outline"
                className="w-full"
                disabled={pending}
              >
                Pay on delivery
              </Button>
              <p className="text-muted-foreground text-sm">
                Paystack charges in Ghana cedis.
              </p>
            </form>
          ) : (
            <p>Your cart is empty.</p>
          )}
          <p role="status">{message}</p>
        </div>
      </SheetContent>
    </Sheet>
  );
}
