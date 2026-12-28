import { db } from "@/lib/db";
import { cancelUnpaidOrder, confirmPayment } from "@/server/paystack";

export async function GET(request: Request) {
  const secret = process.env.CRON_SECRET;
  if (!secret || request.headers.get("authorization") !== `Bearer ${secret}`)
    return new Response(null, { status: 401 });

  const stale = await db.order.findMany({
    where: {
      paymentMethod: "paystack",
      paymentStatus: "UNPAID",
      status: "CONFIRMED",
      createdAt: { lt: new Date(Date.now() - 2 * 3_600_000) },
    },
    select: { id: true },
    take: 50,
  });

  let cancelled = 0;
  for (const { id } of stale) {
    try {
      // Ask Paystack first, in case the webhook was missed.
      if (await confirmPayment(id)) continue;
      await cancelUnpaidOrder(id);
      cancelled++;
    } catch (e) {
      console.error(id, e); // left for the next run
    }
  }

  await db.rateLimit.deleteMany({ where: { resetAt: { lt: new Date() } } });
  return Response.json({ cancelled });
}
