import Link from "next/link";
import { ChevronDown } from "lucide-react";
import { auth } from "@/auth";
import { FooterTheme } from "@/components/layout/footer-theme";
import { db } from "@/lib/db";

type FooterLink = [label: string, href: string];

const linkClass = "hover:text-[#141517] dark:hover:text-white";

export async function Footer() {
  const userId = (await auth())?.user?.id;
  const account = userId
    ? await db.user.findUnique({ where: { id: userId }, select: { role: true } })
    : null;

  const columns: { title: string; links: FooterLink[] }[] = [
    {
      title: "Get to Know Us",
      links: [
        ["All Editions", "/shop"],
        ["Audio Studio", "/shop?category=Audio"],
        ["Architectural Lighting", "/shop?category=Lighting"],
        ["Espresso & Kitchen", "/shop?category=Kitchen"],
        ["Workspace Hardware", "/shop?category=Workspace"],
      ],
    },
    {
      title: "Make More with Pompeii",
      links: [
        account?.role === "ADMIN" ? ["Admin Console", "/admin"] : ["Sell on Pompeii", "/sell"],
        ["Gift Cards", "/gift-cards"],
        ["Registry & Gifting", "/registry"],
      ],
    },
    {
      title: "Let Us Help You",
      links: [
        ["Your Orders", "/account"],
        ["Saved Items", "/wishlist"],
        ["Shipping Rates & Policies", "/customer-service"],
        ["Returns & Warranty", "/customer-service"],
        ["Customer Service", "/customer-service"],
      ],
    },
  ];

  return (
    <footer className="bg-[#F6F1EA] dark:bg-[#111318] border-t border-[#E8DFD4] dark:border-[#22262F]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 pt-12 pb-8">
        <div className="grid grid-cols-2 md:grid-cols-4 gap-8 text-xs">
          {columns.map((column) => (
            <div key={column.title} className="space-y-2.5">
              <h3 className="font-display font-bold text-[#141517] dark:text-[#F3F4F6]">
                {column.title}
              </h3>
              <ul className="space-y-2 text-[#5E626A] dark:text-[#9CA3AF]">
                {column.links.map(([label, href]) => (
                  <li key={label}>
                    <Link href={href} className={linkClass}>
                      {label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}

          <div className="space-y-2.5">
            <h3 className="font-display font-bold text-[#141517] dark:text-[#F3F4F6]">
              Payment &amp; Preferences
            </h3>
            <ul className="space-y-2 text-[#5E626A] dark:text-[#9CA3AF]">
              <li>Card Express Checkout</li>
              <li>Cash on Delivery</li>
              <li>
                <FooterTheme />
              </li>
              <li>Currency: USD</li>
            </ul>
          </div>
        </div>

        <details className="group mt-8">
          <summary className="inline-flex list-none items-center gap-1.5 text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] cursor-pointer [&::-webkit-details-marker]:hidden">
            <span>View more information</span>
            <ChevronDown
              className="w-3.5 h-3.5 transition-transform group-open:rotate-180"
              aria-hidden="true"
            />
          </summary>
          <p className="mt-3 text-xs text-[#5E626A] dark:text-[#9CA3AF] max-w-2xl leading-relaxed">
            Stock levels shown on Pompeii come from the store&apos;s own inventory. Prices are listed
            in US dollars, and shipping is free on orders of $150 or more.
          </p>
        </details>

        <div className="mt-8 pt-6 border-t border-[#E4DACD] dark:border-[#22262F] flex flex-col sm:flex-row sm:items-center justify-between gap-3 text-[11px] text-[#7A7F87] dark:text-[#6B7280]">
          <div className="flex flex-wrap gap-5">
            <span>Conditions of Use</span>
            <span>Privacy Notice</span>
            <span>Live Inventory Terms</span>
          </div>
          <span>© {new Date().getFullYear()} Pompeii. All rights reserved.</span>
        </div>
      </div>
    </footer>
  );
}