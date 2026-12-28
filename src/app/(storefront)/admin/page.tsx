import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { db } from "@/lib/db";
import { updateProduct } from "@/server/admin-actions";
import { requireAdmin } from "@/server/admin-guard";

export default async function AdminProductsPage({ searchParams }: { searchParams: Promise<{ stale?: string }> }) {
  await requireAdmin();
  const products = await db.product.findMany({ orderBy: { name: "asc" } });
  return (
    <>
      <h1 className="text-3xl font-semibold">Products</h1>
      {(await searchParams).stale && <p role="alert">Stock changed while you were editing. Check the values and save again.</p>}
      {products.map((p) => (
        <form key={`${p.id}-${p.priceCents}-${p.stock}-${p.active}`} action={updateProduct} className="flex flex-wrap items-end gap-3 border-b pb-3">
          <input type="hidden" name="id" value={p.id} />
          <input type="hidden" name="previousStock" value={p.stock} />
          <p className="min-w-56 flex-1">{p.name}</p>
          <label className="text-sm">Price (USD)<Input name="price" type="number" step="0.01" min="0.01" defaultValue={p.priceCents / 100} required /></label>
          <label className="text-sm">Stock<Input name="stock" type="number" min="0" defaultValue={p.stock} required /></label>
          <label className="flex items-center gap-2 text-sm"><input type="checkbox" name="active" defaultChecked={p.active} /> Visible</label>
          <Button>Save</Button>
        </form>
      ))}
    </>
  );
}
