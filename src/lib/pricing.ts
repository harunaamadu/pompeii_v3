export const formatMoney = (cents: number) =>
  new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" }).format(cents / 100);

export function totals(subtotalCents: number) {
  const shippingCents = subtotalCents >= 15000 || subtotalCents === 0 ? 0 : 1200;
  const taxCents = Math.round(subtotalCents * 0.08);
  return { subtotalCents, shippingCents, taxCents, totalCents: subtotalCents + shippingCents + taxCents };
}
