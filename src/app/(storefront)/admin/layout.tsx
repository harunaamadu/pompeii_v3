import Link from "next/link";

// Access is checked in every page and action, not here: layouts do not re-run on each navigation.
export default function AdminLayout({ children }: { children: React.ReactNode }) {
  return (
    <div className="space-y-6">
      <nav className="flex gap-4 text-sm underline">
        <Link href="/admin">Products</Link>
        <Link href="/admin/orders">Orders</Link>
        <Link href="/admin/questions">Questions</Link>
      </nav>
      {children}
    </div>
  );
}
