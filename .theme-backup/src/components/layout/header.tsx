"use client";
import { useEffect, useRef, useState, type FormEvent } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useTheme } from "next-themes";
import { ChevronDown, Globe, Heart, LayoutGrid, MapPin, Menu, Moon, Search, ShoppingCart, Sun, User as UserIcon, X } from "lucide-react";
import { AmazonMenuDrawer, type MenuProduct } from "@/components/layout/menu-drawer";
import { signOutAction } from "@/server/auth-actions";
import { useCart } from "@/stores/cart";

type Props = { user: { displayName: string; email: string } | null; isAdmin: boolean; wishlistCount: number; products: MenuProduct[] };
type LanguageCode = string;
type CurrencyCode = string;

export function Header({ user, isAdmin, wishlistCount, products }: Props) {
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
  const onUpdateDeliveryLocation = (location: { city: string; postalCode: string }) => {
    save(location);
    setCityDraft(location.city);
    setPostalDraft(location.postalCode);
  };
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
    <>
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
              <span className="absolute top-1 right-1 min-w-3.5 h-3.5 px-0.5 rounded-full bg-amber-600 dark:bg-amber-400 text-[9px] font-bold text-white dark:text-[#111317] flex items-center justify-center tabular-nums">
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
              <span className="absolute top-1 right-1 min-w-3.5 h-3.5 px-0.5 rounded-full bg-[#141517] dark:bg-amber-400 text-[9px] font-bold text-white dark:text-[#111317] flex items-center justify-center tabular-nums">
                {cartCount}
              </span>
            )}
          </button>
        </div>
      </div>
    </header>
    <AmazonMenuDrawer
      open={menuOpen}
      onClose={() => setMenuOpen(false)}
      {...{ products, user, isAdmin, theme, currency, language, wishlistCount, deliveryLocation }}
      {...{ onSelectDeals, onSelectGiftCards, onSelectRegistry, onOpenWishlist, onOpenOrders, onOpenInventoryManager }}
      {...{ onOpenInfoModal, onToggleTheme, onChangeCurrency, onChangeLanguage, onUpdateDeliveryLocation, onSignIn, onSignOut }}
      onSelectCategory={(category) => router.push(category === "All" ? "/shop" : `/shop?category=${category}`)}
      onSelectForYou={onSelectShop}
      onInspectProduct={(product) => router.push(`/products/${product.id}`)}
      onSearchTag={(tag) => router.push(`/shop?q=${encodeURIComponent(tag)}`)}
    />
    </>
  );
}
