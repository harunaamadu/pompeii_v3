import { redirect } from "next/navigation";
import { auth } from "@/auth";
import { Button } from "@/components/ui/button";
import { db } from "@/lib/db";
import { formatMoney } from "@/lib/pricing";
import { signOutAction } from "@/server/auth-actions";

export default async function AccountPage() {
  const session = await auth();
  if (!session?.user?.id) redirect("/sign-in");
  const orders = await db.order.findMany({ where: { userId: session.user.id }, orderBy: { createdAt: "desc" } });

  return (
    <div className="space-y-4">
      <h1 className="text-3xl font-semibold">{session.user.name}</h1>
      <p>{session.user.email}</p>
      <h2 className="text-xl font-semibold">Your orders</h2>
      {orders.length === 0 && <p>No orders yet.</p>}
      <ul>
        {orders.map((o) => (
          <li key={o.id}>{o.createdAt.toLocaleDateString("en-GB")}: {formatMoney(o.totalCents)}</li>
        ))}
      </ul>
      <form action={signOutAction}><Button variant="outline">Sign out</Button></form>
    </div>
  );
}
