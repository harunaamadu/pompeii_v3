export const RECENT_COOKIE = "pompeii-recent";

/** Matches the "Only N left" cut-off in product-card.tsx. */
export const LOW_STOCK_THRESHOLD = 5;

/** Whole-dollar prices drop the ".00", as in v2. */
export const formatPrice = (cents: number) =>
  new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    minimumFractionDigits: cents % 100 === 0 ? 0 : 2,
  }).format(cents / 100);
