import { Button } from "@/components/ui/button";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { OrderStatus } from "@/generated/prisma/client";
import { db } from "@/lib/db";
import { formatMoney } from "@/lib/pricing";
import { updateOrderStatus } from "@/server/admin-actions";
import { requireAdmin } from "@/server/admin-guard";

export default async function AdminOrdersPage() {
  await requireAdmin();
  const orders = await db.order.findMany({ orderBy: { createdAt: "desc" }, take: 50 });
  return (
    <>
      <h1 className="text-3xl font-semibold">Latest orders</h1>
      <Table>
        <TableHeader>
          <TableRow><TableHead>Date</TableHead><TableHead>Customer</TableHead><TableHead>Total</TableHead><TableHead>Payment</TableHead><TableHead>Status</TableHead></TableRow>
        </TableHeader>
        <TableBody>
          {orders.map((o) => (
            <TableRow key={o.id}>
              <TableCell>{o.createdAt.toLocaleDateString("en-GB")}</TableCell>
              <TableCell>{o.customerName}, {o.city}</TableCell>
              <TableCell>{formatMoney(o.totalCents)}</TableCell>
              <TableCell>{o.paymentStatus.toLowerCase()} ({o.paymentMethod})</TableCell>
              <TableCell>
                {o.status === "CANCELLED" ? "cancelled" : (
                  <form key={o.status} action={updateOrderStatus} className="flex gap-2">
                    <input type="hidden" name="id" value={o.id} />
                    <select name="status" defaultValue={o.status} aria-label="Order status" className="bg-background rounded-md border px-2">
                      {Object.values(OrderStatus).map((s) => <option key={s} value={s}>{s.toLowerCase()}</option>)}
                    </select>
                    <Button size="sm">Update</Button>
                  </form>
                )}
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </>
  );
}
