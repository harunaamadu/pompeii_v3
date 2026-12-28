import { createHmac, timingSafeEqual } from "node:crypto";
import { confirmPayment } from "@/server/paystack";

const matches = (secret: string, message: string, hex: string) =>
  /^[0-9a-f]{128}$/.test(hex) && timingSafeEqual(createHmac("sha512", secret).update(message).digest(), Buffer.from(hex, "hex"));

function isGenuine(raw: string, headers: Headers) {
  const signed = headers.get("paystack-signature");
  const webhookSecret = process.env.PAYSTACK_WEBHOOK_SECRET;
  if (signed && webhookSecret) {
    const parts = signed.split(",").map((p) => p.trim());
    const t = parts.find((p) => p.startsWith("t="))?.slice(2) ?? "";
    if (!/^\d+$/.test(t) || Math.abs(Date.now() / 1000 - Number(t)) > 300) return false;
    return parts.some((p) => p.startsWith("v1=") && matches(webhookSecret, `${t}.${raw}`, p.slice(p.indexOf(":") + 1)));
  }
  // Older header, used until a webhook signing secret is configured.
  const key = process.env.PAYSTACK_SECRET_KEY;
  return !webhookSecret && Boolean(key) && matches(key!, raw, headers.get("x-paystack-signature") ?? "");
}

export async function POST(request: Request) {
  const raw = await request.text();
  if (!isGenuine(raw, request.headers)) return new Response(null, { status: 401 });
  const { event, data } = JSON.parse(raw);
  // A thrown error returns 500, so Paystack retries.
  if (event === "charge.success") await confirmPayment(data.reference);
  return new Response(null, { status: 200 });
}
