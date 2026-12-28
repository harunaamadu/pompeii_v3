import type { Metadata } from "next";
import { JetBrains_Mono, Lato, Montserrat } from "next/font/google";
import { Header } from "@/components/layout/header";
import { CartSheet } from "@/components/cart/cart-sheet";
import { Suspense } from "react";
import { db } from "@/lib/db";
import { auth } from "@/auth";
import { Footer } from "@/components/layout/footer";
import { ThemeProvider } from "@/components/layout/theme-provider";
import "./globals.css";

const sans = Montserrat({ subsets: ["latin"], variable: "--font-sans" });
const display = Lato({
  subsets: ["latin"],
  weight: ["700", "900"],
  variable: "--font-display",
});
const mono = JetBrains_Mono({ subsets: ["latin"], variable: "--font-jetbrains-mono" });
export const metadata: Metadata = {
  title: "Pompeii",
  description: "Objects for desk, kitchen and listening room.",
};

export default async function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const session = await auth();
  const account = session?.user?.id
    ? await db.user.findUnique({
        where: { id: session.user.id },
        select: {
          name: true,
          email: true,
          role: true,
          _count: { select: { wishlist: true } },
        },
      })
    : null;
  const products = await db.product.findMany({
    where: { active: true },
    select: { id: true, name: true, category: true, material: true },
    orderBy: { name: "asc" },
  });
  return (
    <html
      lang="en"
      className={`${sans.variable} ${display.variable} ${mono.variable}`}
      suppressHydrationWarning
    >
      <body className="font-sans antialiased">
        <ThemeProvider>
          <Suspense>
            <Header
              products={products}
              user={
                account
                  ? { displayName: account.name, email: account.email }
                  : null
              }
              isAdmin={account?.role === "ADMIN"}
              wishlistCount={account?._count.wishlist ?? 0}
            />
          </Suspense>
          <main className="mx-auto max-w-7xl px-4 py-8">{children}</main>
          <Footer />
          <CartSheet />
        </ThemeProvider>
      </body>
    </html>
  );
}