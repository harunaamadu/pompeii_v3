import Link from "next/link";

const links = [["Shop", "/shop"], ["Wishlist", "/wishlist"], ["Your account", "/account"]];

export function Footer() {
  return (
    <footer className="mt-16 border-t">
      <div className="mx-auto flex max-w-6xl flex-wrap justify-between gap-4 px-4 py-8 text-sm">
        <p>© {new Date().getFullYear()} Pompeii</p>
        <nav className="flex gap-4">
          {links.map(([label, href]) => <Link key={href} href={href}>{label}</Link>)}
        </nav>
      </div>
    </footer>
  );
}
