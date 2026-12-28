import Link from "next/link";
import { ClearCart } from "@/components/cart/clear-cart";
import { confirmPayment } from "@/server/paystack";

export default async function CheckoutResultPage({ searchParams }: { searchParams: Promise<{ reference?: string }> }) {
  const { reference } = await searchParams;
  const paid = typeof reference === "string" && (await confirmPayment(reference).catch(() => false));
  return (
    <div className="space-y-4">
      <h1 className="text-3xl font-semibold">{paid ? "Payment received" : "Payment not confirmed"}</h1>
      <p>{paid ? `Your order reference is ${reference}.` : "If money left your account, do not pay again. Contact us with your reference."}</p>
      {!paid && reference && <p>Reference: {reference}</p>}
      {paid && <ClearCart />}
      <Link href="/" className="underline">Back to the shop</Link>
    </div>
  );
}
