#!/usr/bin/env bash
# Run from the project root. Existing files are saved as *.bak first.
set -euo pipefail
[ -f package.json ] || { echo "Run this in the project root."; exit 1; }

write() { mkdir -p "$(dirname "$1")"; if [ -f "$1" ]; then cp "$1" "$1.$(date +%s).bak"; fi; cat > "$1"; echo "wrote $1"; }

write 'src/components/layout/header.tsx' <<'EOF'
"use client";
import { useEffect, useRef, useState, type FormEvent } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useTheme } from "next-themes";
import { ChevronDown, Globe, Heart, LayoutGrid, MapPin, Menu, Moon, Search, ShoppingCart, Sun, User as UserIcon, X } from "lucide-react";
import { MenuSheet } from "@/components/layout/menu-sheet";
import { signOutAction } from "@/server/auth-actions";
import { useCart } from "@/stores/cart";

type Props = { user: { displayName: string; email: string } | null; isAdmin: boolean; wishlistCount: number };
type LanguageCode = string;
type CurrencyCode = string;

export function Header({ user, isAdmin, wishlistCount }: Props) {
  const router = useRouter();
  const pathname = usePathname();
  const params = useSearchParams();
  const { resolvedTheme, setTheme } = useTheme();
  const cartCount = useCart((s) => s.lines.reduce((n, l) => n + l.quantity, 0));
  const setCartOpen = useCart((s) => s.setOpen);
  const [mounted, setMounted] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const [searchQuery, setSearchQuery] = useState("");
  const [prefs, setPrefs] = useState({ city: "Milan", postalCode: "20121", language: "ENG", currency: "USD" });

  useEffect(() => {
    setMounted(true);
    void useCart.persist.rehydrate();
    try {
      const saved = JSON.parse(localStorage.getItem("pompeii-prefs") ?? "null");
      if (saved) {
        setPrefs((p) => ({ ...p, ...saved }));
        setCityDraft(saved.city ?? "Milan");
        setPostalDraft(saved.postalCode ?? "20121");
      }
    } catch {}
  }, []);

  const save = (change: Partial<typeof prefs>) => {
    const next = { ...prefs, ...change };
    setPrefs(next);
    try { localStorage.setItem("pompeii-prefs", JSON.stringify(next)); } catch {}
  };

  const deliveryLocation = prefs;
  const { language, currency } = prefs;
  const liveSyncState: string = "catalog";
  const theme = mounted ? resolvedTheme : "light";
  const currentPage = pathname.slice(1);
  const dealsActive = params.get("deals") === "1";

  const onSelectHome = () => router.push("/");
  const onSelectShop = () => router.push("/shop");
  const onSelectDeals = () => router.push("/shop?deals=1");
  const onSelectGiftCards = () => router.push("/gift-cards");
  const onSelectRegistry = () => router.push("/registry");
  const onOpenInfoModal = (page: string) => router.push(`/${page}`);
  const onSearchChange = setSearchQuery;
  const onSearchSubmit = () => router.push(`/shop?q=${encodeURIComponent(searchQuery.trim())}`);
  const onToggleTheme = () => setTheme(theme === "dark" ? "light" : "dark");
  const onChangeLanguage = (language: LanguageCode) => save({ language });
  const onChangeCurrency = (currency: CurrencyCode) => save({ currency });
  const onUpdateDeliveryLocation = (location: { city: string; postalCode: string }) => save(location);
  const onOpenWishlist = () => router.push("/wishlist");
  const onOpenOrders = () => router.push("/account");
  const onOpenCart = () => setCartOpen(true);
  const onOpenInventoryManager = () => router.push("/admin");
  const onOpenMenu = () => setMenuOpen(true);
  const onSignIn = () => router.push("/sign-in");
  const onSignOut = () => void signOutAction();

  const [searchOpen, setSearchOpen] = useState(false);
  const [locationOpen, setLocationOpen] = useState(false);
  const [accountOpen, setAccountOpen] = useState(false);
  const [cityDraft, setCityDraft] = useState("Milan");
  const [postalDraft, setPostalDraft] = useState("20121");

  const locationRef = useRef<HTMLDivElement | null>(null);
  const accountRef = useRef<HTMLDivElement | null>(null);
  const searchInputRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    if (searchOpen) {
      searchInputRef.current?.focus();
    }
  }, [searchOpen]);

  useEffect(() => {
    const onMouseDown = (e: MouseEvent) => {
      const target = e.target as Node;
      if (locationRef.current && !locationRef.current.contains(target)) setLocationOpen(false);
      if (accountRef.current && !accountRef.current.contains(target)) setAccountOpen(false);
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setLocationOpen(false);
        setAccountOpen(false);
        setSearchOpen(false);
      }
    };
    document.addEventListener('mousedown', onMouseDown);
    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('mousedown', onMouseDown);
      document.removeEventListener('keydown', onKeyDown);
    };
  }, []);

  const handleSaveLocation = (e: FormEvent) => {
    e.preventDefault();
    onUpdateDeliveryLocation({
      city: cityDraft.trim() || 'Milan',
      postalCode: postalDraft.trim() || '20121',
    });
    setLocationOpen(false);
  };

  const handleSearchFormSubmit = (e: FormEvent) => {
    e.preventDefault();
    onSearchSubmit();
  };

  const firstName = user?.displayName?.split(' ')[0] || 'Account';

  return (
    <header className="sticky top-0 z-40 bg-white/95 dark:bg-[#111318]/95 backdrop-blur-md border-b border-[#ECECE6] dark:border-[#232730]">
      {/* Tier 1: Slim utility strip (desktop) */}
      <div className="hidden md:block bg-[#F7F3EE] dark:bg-[#0B0D11] border-b border-[#ECE6DE] dark:border-[#1E222B]">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 h-8 flex items-center justify-between gap-4 text-[11px] text-[#5C5852] dark:text-[#9CA3AF]">
          <span className="truncate whitespace-nowrap">
            {liveSyncState === 'live'
              ? 'Pompeii live warehouse inventory active · Free shipping over $150'
              : 'Pompeii global storefront · Free express shipping over $150'}
          </span>

          <div className="flex items-center gap-4 shrink-0">
            {/* Location picker */}
            <div className="relative" ref={locationRef}>
              <button
                type="button"
                onClick={() => setLocationOpen((p) => !p)}
                className="inline-flex items-center gap-1 hover:text-[#141517] dark:hover:text-[#F3F4F6] whitespace-nowrap cursor-pointer"
              >
                <MapPin className="w-3 h-3" aria-hidden="true" />
                <span>{deliveryLocation.city}</span>
                <ChevronDown className="w-3 h-3" aria-hidden="true" />
              </button>

              {locationOpen && (
                <form
                  onSubmit={handleSaveLocation}
                  className="absolute right-0 top-7 w-64 p-4 rounded-xl bg-white dark:bg-[#16181D] border border-[#E5E5E0] dark:border-[#262A33] shadow-xl space-y-2.5 z-50"
                >
                  <p className="font-display text-xs font-semibold text-[#141517] dark:text-[#F3F4F6]">
                    Choose delivery location
                  </p>
                  <input
                    type="text"
                    value={cityDraft}
                    onChange={(e) => setCityDraft(e.target.value)}
                    placeholder="City"
                    aria-label="City"
                    className="w-full h-8 px-2.5 rounded-md border border-[#DCDCD6] dark:border-[#2B303B] bg-[#F6F6F3] dark:bg-[#191C23] text-xs text-[#141517] dark:text-[#F3F4F6] focus:outline-none focus:ring-2 focus:ring-amber-500/40"
                  />
                  <input
                    type="text"
                    value={postalDraft}
                    onChange={(e) => setPostalDraft(e.target.value)}
                    placeholder="Postal code"
                    aria-label="Postal code"
                    className="w-full h-8 px-2.5 rounded-md border border-[#DCDCD6] dark:border-[#2B303B] bg-[#F6F6F3] dark:bg-[#191C23] text-xs text-[#141517] dark:text-[#F3F4F6] tabular-nums focus:outline-none focus:ring-2 focus:ring-amber-500/40"
                  />
                  <button
                    type="submit"
                    className="w-full h-8 rounded-md bg-[#141517] text-white dark:bg-amber-500 dark:text-[#111317] text-xs font-semibold cursor-pointer"
                  >
                    Apply
                  </button>
                </form>
              )}
            </div>

            {/* Language selector */}
            <label className="inline-flex items-center gap-1 cursor-pointer hover:text-[#141517] dark:hover:text-[#F3F4F6]">
              <Globe className="w-3 h-3" aria-hidden="true" />
              <select
                aria-label="Language"
                value={language}
                onChange={(e) => onChangeLanguage(e.target.value as LanguageCode)}
                className="bg-transparent text-[11px] font-medium focus:outline-none cursor-pointer"
              >
                <option value="ENG" className="text-zinc-900">ENG</option>
                <option value="ITA" className="text-zinc-900">ITA</option>
                <option value="FRA" className="text-zinc-900">FRA</option>
              </select>
            </label>

            {/* Currency selector */}
            <select
              aria-label="Currency"
              value={currency}
              onChange={(e) => onChangeCurrency(e.target.value as CurrencyCode)}
              className="bg-transparent text-[11px] font-medium hover:text-[#141517] dark:hover:text-[#F3F4F6] focus:outline-none cursor-pointer"
            >
              <option value="USD" className="text-zinc-900">USD</option>
              <option value="EUR" className="text-zinc-900">EUR</option>
              <option value="GBP" className="text-zinc-900">GBP</option>
            </select>

            <button
              type="button"
              onClick={() => onOpenInfoModal('customer-service')}
              className="hover:text-[#141517] dark:hover:text-[#F3F4F6] whitespace-nowrap cursor-pointer"
            >
              Customer Service
            </button>

            <button
              type="button"
              onClick={() => (isAdmin ? onOpenInventoryManager() : onOpenInfoModal('sell'))}
              className="hover:text-[#141517] dark:hover:text-[#F3F4F6] whitespace-nowrap cursor-pointer"
            >
              {isAdmin ? 'Admin Console' : 'Sell on Pompeii'}
            </button>
          </div>
        </div>
      </div>

      {/* Tier 2: Main navigation bar matching reference screenshot */}
      <div className="max-w-7xl mx-auto px-4 sm:px-6 h-14 flex items-center justify-between gap-4">
        <div className="flex items-center gap-5 lg:gap-7 min-w-0">
          <div className="flex items-center gap-2 shrink-0">
            <button
              type="button"
              onClick={onOpenMenu}
              aria-label="Open navigation menu"
              className="md:hidden w-9 h-9 -ml-1.5 rounded-lg flex items-center justify-center text-[#141517] dark:text-[#F3F4F6] cursor-pointer"
            >
              <Menu className="w-5 h-5" />
            </button>

            <button
              type="button"
              onClick={onSelectHome}
              className="font-display text-xl font-extrabold tracking-tight text-[#141517] dark:text-[#F3F4F6] whitespace-nowrap shrink-0 cursor-pointer flex items-center"
            >
              <span>pompeii</span>
              <span className="inline-block w-1.5 h-1.5 rounded-full bg-amber-500 ml-0.5 mt-2" aria-hidden="true" />
            </button>
          </div>

          <nav className="hidden md:flex items-center gap-5 lg:gap-6" aria-label="Primary navigation">
            {/* ALL button opens sliding Amazon-style menu */}
            <button
              type="button"
              onClick={onOpenMenu}
              className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] hover:text-amber-700 dark:hover:text-amber-400 whitespace-nowrap shrink-0 cursor-pointer"
            >
              <LayoutGrid className="w-3.5 h-3.5" aria-hidden="true" />
              ALL
            </button>

            <button
              type="button"
              onClick={onSelectShop}
              className={`text-xs whitespace-nowrap shrink-0 cursor-pointer transition-colors ${
                currentPage === 'shop' && !dealsActive
                  ? 'font-bold text-amber-700 dark:text-amber-400'
                  : 'font-medium text-[#2A2D33] dark:text-[#D1D5DB] hover:text-amber-700 dark:hover:text-amber-400'
              }`}
            >
              Shop
            </button>

            <button
              type="button"
              onClick={onSelectDeals}
              className={`text-xs whitespace-nowrap shrink-0 cursor-pointer transition-colors ${
                currentPage === 'shop' && dealsActive
                  ? 'font-bold text-amber-700 dark:text-amber-400'
                  : 'font-medium text-[#2A2D33] dark:text-[#D1D5DB] hover:text-amber-700 dark:hover:text-amber-400'
              }`}
            >
              Today&apos;s Deals
            </button>

            <button
              type="button"
              onClick={onSelectGiftCards}
              className={`text-xs whitespace-nowrap shrink-0 cursor-pointer transition-colors ${
                currentPage === 'gift-cards'
                  ? 'font-bold text-amber-700 dark:text-amber-400'
                  : 'font-medium text-[#2A2D33] dark:text-[#D1D5DB] hover:text-amber-700 dark:hover:text-amber-400'
              }`}
            >
              Gift Cards
            </button>

            <button
              type="button"
              onClick={onSelectRegistry}
              className={`text-xs whitespace-nowrap shrink-0 cursor-pointer transition-colors ${
                currentPage === 'registry'
                  ? 'font-bold text-amber-700 dark:text-amber-400'
                  : 'font-medium text-[#2A2D33] dark:text-[#D1D5DB] hover:text-amber-700 dark:hover:text-amber-400'
              }`}
            >
              Registry &amp; Gifting
            </button>
          </nav>
        </div>

        {/* Right icon controls matching reference screenshot */}
        <div className="flex items-center gap-1.5 sm:gap-2.5 shrink-0">
          {/* Expandable inline search */}
          {searchOpen ? (
            <form
              onSubmit={handleSearchFormSubmit}
              className="hidden md:flex items-center h-9 w-64 lg:w-72 rounded-lg border border-[#DCDCD6] dark:border-[#2B303B] bg-[#F6F6F3] dark:bg-[#191C23] overflow-hidden"
            >
              <Search className="w-3.5 h-3.5 text-[#5E626A] ml-2.5 shrink-0" aria-hidden="true" />
              <input
                ref={searchInputRef}
                type="search"
                value={searchQuery}
                onChange={(e) => onSearchChange(e.target.value)}
                placeholder="Search products or SKUs..."
                aria-label="Search Pompeii catalog"
                className="flex-1 min-w-0 px-2 bg-transparent text-xs text-[#141517] dark:text-[#F3F4F6] focus:outline-none"
              />
              <button
                type="button"
                onClick={() => {
                  onSearchChange('');
                  setSearchOpen(false);
                }}
                aria-label="Close search"
                className="p-2 text-[#5E626A] hover:text-[#141517] dark:hover:text-white cursor-pointer"
              >
                <X className="w-3.5 h-3.5" />
              </button>
            </form>
          ) : (
            <button
              type="button"
              onClick={() => setSearchOpen(true)}
              className="hidden md:inline-flex items-center gap-1.5 h-9 px-2.5 rounded-lg text-xs font-medium text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F3F2EE] dark:hover:bg-[#1B1F27] whitespace-nowrap cursor-pointer"
            >
              <Search className="w-4 h-4" aria-hidden="true" />
              <span>Search</span>
            </button>
          )}

          {/* Theme toggle */}
          <button
            type="button"
            onClick={onToggleTheme}
            aria-label={theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'}
            title={theme === 'dark' ? 'Light mode' : 'Dark mode'}
            className="w-9 h-9 rounded-lg inline-flex items-center justify-center text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F3F2EE] dark:hover:bg-[#1B1F27] cursor-pointer"
          >
            {theme === 'dark' ? (
              <Sun className="w-4 h-4 text-amber-400" aria-hidden="true" />
            ) : (
              <Moon className="w-4 h-4 text-[#5E626A]" aria-hidden="true" />
            )}
          </button>

          {/* Account dropdown */}
          <div className="relative" ref={accountRef}>
            <button
              type="button"
              onClick={() => (user ? setAccountOpen((p) => !p) : onSignIn())}
              aria-label={user ? 'Account menu' : 'Sign in'}
              className="w-9 h-9 rounded-lg inline-flex items-center justify-center text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F3F2EE] dark:hover:bg-[#1B1F27] cursor-pointer"
            >
              <UserIcon className="w-4 h-4" aria-hidden="true" />
            </button>
            {user && accountOpen && (
              <div className="absolute right-0 top-11 w-56 rounded-xl bg-white dark:bg-[#16181D] border border-[#E5E5E0] dark:border-[#262A33] shadow-xl py-2 z-50">
                <div className="px-4 py-2 border-b border-[#EFEFEA] dark:border-[#232730]">
                  <p className="text-xs font-semibold text-[#141517] dark:text-[#F3F4F6] truncate">
                    {user.displayName || firstName}
                  </p>
                  <p className="text-[11px] text-[#5E626A] dark:text-[#9CA3AF] truncate">
                    {user.email}
                  </p>
                </div>
                <button
                  type="button"
                  onClick={() => {
                    setAccountOpen(false);
                    onOpenOrders();
                  }}
                  className="w-full px-4 py-2 text-left text-xs font-medium text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F6F6F3] dark:hover:bg-[#1E222B] cursor-pointer"
                >
                  Your Orders
                </button>
                <button
                  type="button"
                  onClick={() => {
                    setAccountOpen(false);
                    onOpenWishlist();
                  }}
                  className="w-full px-4 py-2 text-left text-xs font-medium text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F6F6F3] dark:hover:bg-[#1E222B] cursor-pointer"
                >
                  Saved Items ({wishlistCount})
                </button>
                {isAdmin && (
                  <button
                    type="button"
                    onClick={() => {
                      setAccountOpen(false);
                      onOpenInventoryManager();
                    }}
                    className="w-full px-4 py-2 text-left text-xs font-semibold text-amber-700 dark:text-amber-400 hover:bg-[#F6F6F3] dark:hover:bg-[#1E222B] cursor-pointer"
                  >
                    Admin Console
                  </button>
                )}
                <button
                  type="button"
                  onClick={() => {
                    setAccountOpen(false);
                    onSignOut();
                  }}
                  className="w-full mt-1 pt-2 px-4 py-2 text-left text-xs font-medium text-[#5E626A] dark:text-[#9CA3AF] border-t border-[#EFEFEA] dark:border-[#232730] hover:text-rose-600 dark:hover:text-rose-400 cursor-pointer"
                >
                  Sign out
                </button>
              </div>
            )}
          </div>

          {/* Wishlist */}
          <button
            type="button"
            onClick={onOpenWishlist}
            aria-label={`Saved items (${wishlistCount})`}
            className="relative w-9 h-9 rounded-lg inline-flex items-center justify-center text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F3F2EE] dark:hover:bg-[#1B1F27] cursor-pointer"
          >
            <Heart
              className={`w-4 h-4 ${wishlistCount > 0 ? 'text-amber-600 dark:text-amber-400 fill-amber-600 dark:fill-amber-400' : ''}`}
              aria-hidden="true"
            />
            {wishlistCount > 0 && (
              <span className="absolute top-1 right-1 min-w-[14px] h-[14px] px-0.5 rounded-full bg-amber-600 dark:bg-amber-400 text-[9px] font-bold text-white dark:text-[#111317] flex items-center justify-center tabular-nums">
                {wishlistCount}
              </span>
            )}
          </button>

          {/* Cart */}
          <button
            type="button"
            onClick={onOpenCart}
            aria-label={`Shopping bag (${cartCount})`}
            className="relative w-9 h-9 rounded-lg inline-flex items-center justify-center text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F3F2EE] dark:hover:bg-[#1B1F27] cursor-pointer"
          >
            <ShoppingCart className="w-4 h-4" aria-hidden="true" />
            {cartCount > 0 && (
              <span className="absolute top-1 right-1 min-w-[14px] h-[14px] px-0.5 rounded-full bg-[#141517] dark:bg-amber-400 text-[9px] font-bold text-white dark:text-[#111317] flex items-center justify-center tabular-nums">
                {cartCount}
              </span>
            )}
          </button>
        </div>
      </div>
      <MenuSheet open={menuOpen} onOpenChange={setMenuOpen} />
    </header>
  );
}
EOF

write 'src/components/layout/menu-sheet.tsx' <<'EOF'
"use client";
import Link from "next/link";
import { Sheet, SheetContent, SheetHeader, SheetTitle } from "@/components/ui/sheet";

const links = [
  ["Shop all", "/shop"], ["Audio", "/shop?category=Audio"], ["Lighting", "/shop?category=Lighting"],
  ["Kitchen", "/shop?category=Kitchen"], ["Workspace", "/shop?category=Workspace"], ["Today’s Deals", "/shop?deals=1"],
  ["Gift Cards", "/gift-cards"], ["Registry & Gifting", "/registry"], ["Customer Service", "/customer-service"],
];

export function MenuSheet({ open, onOpenChange }: { open: boolean; onOpenChange: (open: boolean) => void }) {
  return (
    <Sheet open={open} onOpenChange={onOpenChange}>
      <SheetContent side="left" className="overflow-y-auto">
        <SheetHeader><SheetTitle>Browse Pompeii</SheetTitle></SheetHeader>
        <div className="px-4 pb-6">
          <form action="/shop" role="search" className="mb-4">
            <input name="q" type="search" placeholder="Search products" aria-label="Search products" className="bg-background h-9 w-full rounded-md border px-3 text-sm" />
          </form>
          <nav className="flex flex-col">
            {links.map(([label, href]) => (
              <Link key={href} href={href} onClick={() => onOpenChange(false)} className="border-b py-3 text-sm">{label}</Link>
            ))}
          </nav>
        </div>
      </SheetContent>
    </Sheet>
  );
}
EOF

write 'src/app/layout.tsx' <<'EOF'
import type { Metadata } from "next";
import { Lato, Montserrat } from "next/font/google";
import { Header } from "@/components/layout/header";
import { CartSheet } from "@/components/cart/cart-sheet";
import { Suspense } from "react";
import { db } from "@/lib/db";
import { auth } from "@/auth";
import { Footer } from "@/components/layout/footer";
import { ThemeProvider } from "@/components/layout/theme-provider";
import "./globals.css";

const sans = Montserrat({ subsets: ["latin"], variable: "--font-sans" });
const display = Lato({ subsets: ["latin"], weight: ["700", "900"], variable: "--font-display" });
export const metadata: Metadata = { title: "Pompeii", description: "Objects for desk, kitchen and listening room." };

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const session = await auth();
  const account = session?.user?.id
    ? await db.user.findUnique({
        where: { id: session.user.id },
        select: { name: true, email: true, role: true, _count: { select: { wishlist: true } } },
      })
    : null;
  return (
    <html lang="en" className={`${sans.variable} ${display.variable}`} suppressHydrationWarning>
      <body className="font-sans antialiased">
        <ThemeProvider>
        <Suspense>
          <Header
            user={account ? { displayName: account.name, email: account.email } : null}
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
EOF

write 'src/app/shop/page.tsx' <<'EOF'
import Link from "next/link";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { ProductCard } from "@/components/product/product-card";
import { getProducts } from "@/server/products";

export const dynamic = "force-dynamic";
const categories = ["All", "Audio", "Lighting", "Kitchen", "Workspace"];

export default async function ShopPage({ searchParams }: { searchParams: Promise<{ category?: string; q?: string; deals?: string }> }) {
  const { category, q, deals } = await searchParams;
  const query = typeof q === "string" ? q.trim().slice(0, 80) : "";
  const products = await getProducts(categories.slice(1).find((c) => c === category), query, deals === "1");
  return (
    <>
      <h1 className="text-3xl font-semibold">Shop the collection</h1>
      <form action="/shop" role="search" className="mt-4 flex max-w-md gap-2">
        {category && <input type="hidden" name="category" value={category} />}
        <Input key={query} name="q" type="search" defaultValue={query} placeholder="Search products" aria-label="Search products" />
        <Button>Search</Button>
      </form>
      <nav className="my-6 flex flex-wrap gap-4 text-sm">
        {categories.map((c) => (
          <Link key={c} href={{ pathname: "/shop", query: { ...(c !== "All" && { category: c }), ...(query && { q: query }) } }} className={c === (category ?? "All") ? "font-semibold underline" : ""}>{c}</Link>
        ))}
      </nav>
      {products.length === 0 && <p>No products match. Try another search or category.</p>}
      <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
        {products.map((p) => <ProductCard key={p.id} product={p} />)}
      </div>
    </>
  );
}
EOF

write 'src/server/products.ts' <<'EOF'
import "server-only";
import { db } from "@/lib/db";

export const getProducts = (category?: string, q?: string, deals?: boolean) =>
  db.product.findMany({
    where: {
      active: true,
      category,
      compareAtCents: deals ? { not: null } : undefined,
      OR: q ? [{ name: { contains: q, mode: "insensitive" } }, { summary: { contains: q, mode: "insensitive" } }] : undefined,
    }, orderBy: { name: "asc" },
  });
export const getProduct = (id: string) => db.product.findFirst({ where: { id, active: true } });
EOF

write 'src/server/shop-actions.ts' <<'EOF'
"use server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { auth } from "@/auth";
import { db } from "@/lib/db";

async function requireUserId() {
  return (await auth())?.user?.id ?? redirect("/sign-in");
}

export async function toggleWishlist(form: FormData) {
  const userId = await requireUserId();
  const productId = z.string().parse(form.get("productId"));
  const { count } = await db.wishlistItem.deleteMany({ where: { userId, productId } });
  if (!count) await db.wishlistItem.create({ data: { userId, productId } });
  revalidatePath("/", "layout"); // also refreshes the header count
}

const reviewSchema = z.object({
  productId: z.string(),
  rating: z.coerce.number().int().min(1).max(5),
  title: z.string().trim().min(2).max(80),
  body: z.string().trim().min(10).max(1000),
});

export async function saveReview(form: FormData) {
  const userId = await requireUserId();
  const parsed = reviewSchema.safeParse(Object.fromEntries(form));
  if (!parsed.success) return;
  const { productId, ...data } = parsed.data;
  await db.review.upsert({
    where: { userId_productId: { userId, productId } },
    create: { userId, productId, ...data },
    update: data,
  });
  revalidatePath(`/products/${productId}`);
}
EOF

write 'src/app/gift-cards/page.tsx' <<'EOF'
export default function Page() {
  return (
    <div className="py-16 text-center">
      <h1 className="text-3xl font-bold">{"Gift Cards"}</h1>
      <p className="mt-2">This page is coming soon.</p>
    </div>
  );
}
EOF

write 'src/app/registry/page.tsx' <<'EOF'
export default function Page() {
  return (
    <div className="py-16 text-center">
      <h1 className="text-3xl font-bold">{"Registry & Gifting"}</h1>
      <p className="mt-2">This page is coming soon.</p>
    </div>
  );
}
EOF

write 'src/app/customer-service/page.tsx' <<'EOF'
export default function Page() {
  return (
    <div className="py-16 text-center">
      <h1 className="text-3xl font-bold">{"Customer Service"}</h1>
      <p className="mt-2">This page is coming soon.</p>
    </div>
  );
}
EOF

write 'src/app/sell/page.tsx' <<'EOF'
export default function Page() {
  return (
    <div className="py-16 text-center">
      <h1 className="text-3xl font-bold">{"Sell on Pompeii"}</h1>
      <p className="mt-2">This page is coming soon.</p>
    </div>
  );
}
EOF

grep -q "^\.font-display" src/app/globals.css || printf '\n.font-display { font-family: var(--font-display), sans-serif; }\n' >> src/app/globals.css
echo 'Done. Run: npm run dev'
