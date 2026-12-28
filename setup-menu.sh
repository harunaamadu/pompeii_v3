#!/usr/bin/env bash
# Run from the project root. Existing files are saved as *.bak first.
set -euo pipefail
[ -f package.json ] || { echo "Run this in the project root."; exit 1; }

write() { mkdir -p "$(dirname "$1")"; if [ -f "$1" ]; then cp "$1" "$1.$(date +%s).bak"; fi; cat > "$1"; echo "wrote $1"; }

write 'src/components/layout/menu-drawer.tsx' <<'EOF'
"use client";
import { useEffect, useState } from 'react';
import {
  ArrowLeft,
  ChevronDown,
  ChevronRight,
  Globe,
  MapPin,
  Moon,
  Sun,
  User as UserIcon,
  X,
} from 'lucide-react';

type ProductCategory = "Audio" | "Lighting" | "Kitchen" | "Workspace";
export type MenuProduct = { id: string; name: string; category: string; material: string };
type Product = MenuProduct;
type User = { displayName: string; email: string };
type CurrencyCode = string;
type LanguageCode = string;
type ThemeMode = string | undefined;
type InfoModalType = string;

type SubMenuKey =
  | null
  | 'audio'
  | 'lighting'
  | 'kitchen'
  | 'workspace'
  | 'trending'
  | 'programs';

interface DeliveryLocation {
  city: string;
  postalCode: string;
}

interface AmazonMenuDrawerProps {
  open: boolean;
  products: Product[];
  user: User | null;
  isAdmin: boolean;
  theme: ThemeMode;
  currency: CurrencyCode;
  language: LanguageCode;
  wishlistCount: number;
  deliveryLocation: DeliveryLocation;
  onClose: () => void;
  onSelectCategory: (category: 'All' | ProductCategory) => void;
  onSelectDeals: () => void;
  onSelectForYou: () => void;
  onInspectProduct: (product: Product) => void;
  onSearchTag: (query: string) => void;
  onOpenWishlist: () => void;
  onOpenOrders: () => void;
  onOpenInventoryManager: () => void;
  onOpenInfoModal: (type: InfoModalType) => void;
  onSelectGiftCards: () => void;
  onSelectRegistry: () => void;
  onToggleTheme: () => void;
  onChangeCurrency: (currency: CurrencyCode) => void;
  onChangeLanguage: (language: LanguageCode) => void;
  onUpdateDeliveryLocation: (loc: DeliveryLocation) => void;
  onSignIn: () => void;
  onSignOut: () => void;
}

export function AmazonMenuDrawer({
  open,
  products,
  user,
  isAdmin,
  theme,
  currency,
  language,
  wishlistCount,
  deliveryLocation,
  onClose,
  onSelectCategory,
  onSelectDeals,
  onSelectForYou,
  onInspectProduct,
  onSearchTag,
  onOpenWishlist,
  onOpenOrders,
  onOpenInventoryManager,
  onOpenInfoModal,
  onSelectGiftCards,
  onSelectRegistry,
  onToggleTheme,
  onChangeCurrency,
  onChangeLanguage,
  onUpdateDeliveryLocation,
  onSignIn,
  onSignOut,
}: AmazonMenuDrawerProps) {
  const [activeSubMenu, setActiveSubMenu] = useState<SubMenuKey>(null);
  const [departmentsExpanded, setDepartmentsExpanded] = useState(false);
  const [programsExpanded, setProgramsExpanded] = useState(false);
  const [settingsExpanded, setSettingsExpanded] = useState<null | 'location' | 'currency' | 'language'>(null);
  const [cityDraft, setCityDraft] = useState(deliveryLocation.city);
  const [postalDraft, setPostalDraft] = useState(deliveryLocation.postalCode);

  useEffect(() => {
    setCityDraft(deliveryLocation.city);
    setPostalDraft(deliveryLocation.postalCode);
  }, [deliveryLocation.city, deliveryLocation.postalCode]);

  useEffect(() => {
    if (!open) {
      const timer = window.setTimeout(() => {
        setActiveSubMenu(null);
        setSettingsExpanded(null);
      }, 250);
      return () => window.clearTimeout(timer);
    }

    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';

    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        if (activeSubMenu) {
          setActiveSubMenu(null);
        } else {
          onClose();
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => {
      document.body.style.overflow = prevOverflow;
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [open, activeSubMenu, onClose]);

  const firstName = user?.displayName?.split(' ')[0] || 'Sign in';

  const closeAndRun = (fn: () => void) => {
    onClose();
    fn();
  };

  const categoryProducts = (cat: ProductCategory) =>
    products.filter((p) => p.category === cat);

  const subMenuConfig: Record<
    Exclude<SubMenuKey, null>,
    { title: string; items: Array<{ label: string; sub?: string; onClick: () => void }> }
  > = {
    audio: {
      title: 'Audio & Acoustics',
      items: [
        { label: 'Shop All Audio', onClick: () => closeAndRun(() => onSelectCategory('Audio')) },
        ...categoryProducts('Audio').map((p) => ({
          label: p.name,
          sub: p.material,
          onClick: () => closeAndRun(() => onInspectProduct(p)),
        })),
      ],
    },
    lighting: {
      title: 'Architectural Lighting',
      items: [
        { label: 'Shop All Lighting', onClick: () => closeAndRun(() => onSelectCategory('Lighting')) },
        ...categoryProducts('Lighting').map((p) => ({
          label: p.name,
          sub: p.material,
          onClick: () => closeAndRun(() => onInspectProduct(p)),
        })),
      ],
    },
    kitchen: {
      title: 'Espresso & Kitchen',
      items: [
        { label: 'Shop All Kitchen', onClick: () => closeAndRun(() => onSelectCategory('Kitchen')) },
        ...categoryProducts('Kitchen').map((p) => ({
          label: p.name,
          sub: p.material,
          onClick: () => closeAndRun(() => onInspectProduct(p)),
        })),
      ],
    },
    workspace: {
      title: 'Workspace & Hardware',
      items: [
        { label: 'Shop All Workspace', onClick: () => closeAndRun(() => onSelectCategory('Workspace')) },
        ...categoryProducts('Workspace').map((p) => ({
          label: p.name,
          sub: p.material,
          onClick: () => closeAndRun(() => onInspectProduct(p)),
        })),
      ],
    },
    trending: {
      title: 'Trending Now',
      items: [
        { label: 'Top Rated Best Sellers', onClick: () => closeAndRun(() => onSelectCategory('All')) },
        { label: "Today's Deals", onClick: () => closeAndRun(onSelectDeals) },
        { label: 'Wireless & Noise Cancelling', onClick: () => closeAndRun(() => onSearchTag('wireless')) },
        { label: 'Aluminum Studio Editions', onClick: () => closeAndRun(() => onSearchTag('aluminum')) },
        { label: 'Minimal Desk Setups', onClick: () => closeAndRun(() => onSearchTag('desk')) },
      ],
    },
    programs: {
      title: 'Programs & Features',
      items: [
        { label: 'Gift Cards & eGift', onClick: () => closeAndRun(onSelectGiftCards) },
        { label: 'Registry & Gifting', onClick: () => closeAndRun(onSelectRegistry) },
        { label: 'Personalized For You', onClick: () => closeAndRun(onSelectForYou) },
        {
          label: isAdmin ? 'Admin Console' : 'Sell on Pompeii',
          onClick: () =>
            closeAndRun(() =>
              isAdmin ? onOpenInventoryManager() : onOpenInfoModal('sell'),
            ),
        },
      ],
    },
  };

  const currentSub = activeSubMenu ? subMenuConfig[activeSubMenu] : null;

  return (
    <div
      className={`fixed inset-0 z-[70] transition-opacity duration-250 ${
        open ? 'opacity-100 pointer-events-auto' : 'opacity-0 pointer-events-none'
      }`}
      aria-hidden={!open}
      role="dialog"
      aria-modal="true"
      aria-label="Pompeii full navigation menu"
    >
      {/* Backdrop */}
      <div
        onClick={onClose}
        className="absolute inset-0 bg-black/60 backdrop-blur-[1px]"
      />

      {/* Sliding left sidebar: full-screen on mobile, 380px on tablet/desktop */}
      <aside
        className={`relative z-10 h-full w-full sm:w-[380px] bg-white dark:bg-[#14171D] shadow-2xl flex flex-col transition-transform duration-300 ease-out will-change-transform ${
          open ? 'translate-x-0' : '-translate-x-full'
        }`}
      >
        {/* Amazon-style dark greeting header */}
        <div className="h-14 px-5 bg-[#1B222C] dark:bg-[#0B0D11] text-white flex items-center justify-between gap-3 shrink-0 border-b border-white/10">
          <button
            type="button"
            onClick={() => {
              if (!user) {
                closeAndRun(onSignIn);
              } else {
                closeAndRun(onOpenOrders);
              }
            }}
            className="flex items-center gap-3 min-w-0 cursor-pointer"
          >
            <span className="w-8 h-8 rounded-full bg-white/15 flex items-center justify-center shrink-0">
              <UserIcon className="w-4 h-4 text-white" aria-hidden="true" />
            </span>
            <span className="font-display text-base font-bold truncate">
              Hello, {firstName}
            </span>
          </button>

          <button
            type="button"
            onClick={onClose}
            aria-label="Close navigation menu"
            className="w-9 h-9 rounded-lg flex items-center justify-center text-white/85 hover:text-white hover:bg-white/10 transition-colors cursor-pointer shrink-0"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Horizontal sliding viewport */}
        <div className="relative flex-1 overflow-hidden">
          {/* Primary Menu Panel */}
          <div
            className={`absolute inset-0 overflow-y-auto overscroll-contain transition-transform duration-300 ease-out will-change-transform ${
              activeSubMenu ? '-translate-x-full' : 'translate-x-0'
            }`}
          >
            <div className="divide-y divide-[#E8E8E2] dark:divide-[#232730]">
              {/* Trending */}
              <section className="py-3">
                <h3 className="px-6 py-2 font-display text-[15px] font-bold text-[#141517] dark:text-[#F3F4F6]">
                  Trending
                </h3>
                <button
                  type="button"
                  onClick={() => closeAndRun(() => onSelectCategory('All'))}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span>Best Sellers</span>
                </button>
                <button
                  type="button"
                  onClick={() => closeAndRun(onSelectDeals)}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span>Today&apos;s Deals</span>
                </button>
                <button
                  type="button"
                  onClick={() => setActiveSubMenu('trending')}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span>Explore curated collections</span>
                  <ChevronRight className="w-4 h-4 text-[#7A7F87]" aria-hidden="true" />
                </button>
              </section>

              {/* Shop by Department (with sliding sub-menus + expandable See all) */}
              <section className="py-3">
                <h3 className="px-6 py-2 font-display text-[15px] font-bold text-[#141517] dark:text-[#F3F4F6]">
                  Shop by Department
                </h3>
                {(
                  [
                    { key: 'audio', label: 'Audio & Acoustics' },
                    { key: 'lighting', label: 'Architectural Lighting' },
                    { key: 'kitchen', label: 'Espresso & Kitchen' },
                    { key: 'workspace', label: 'Workspace & Hardware' },
                  ] as const
                ).map((dept) => (
                  <button
                    key={dept.key}
                    type="button"
                    onClick={() => setActiveSubMenu(dept.key)}
                    className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                  >
                    <span>{dept.label}</span>
                    <ChevronRight className="w-4 h-4 text-[#7A7F87]" aria-hidden="true" />
                  </button>
                ))}

                {departmentsExpanded && (
                  <div className="bg-[#FAFAF8] dark:bg-[#111318]">
                    <button
                      type="button"
                      onClick={() => closeAndRun(() => onSearchTag('wireless'))}
                      className="w-full px-6 py-2.5 text-left text-sm text-[#52565E] dark:text-[#A1A7B3] hover:bg-[#F2F2EE] dark:hover:bg-[#1C2029] cursor-pointer"
                    >
                      Wireless &amp; ANC
                    </button>
                    <button
                      type="button"
                      onClick={() => closeAndRun(() => onSearchTag('brass'))}
                      className="w-full px-6 py-2.5 text-left text-sm text-[#52565E] dark:text-[#A1A7B3] hover:bg-[#F2F2EE] dark:hover:bg-[#1C2029] cursor-pointer"
                    >
                      Brass &amp; Alabaster
                    </button>
                    <button
                      type="button"
                      onClick={() => closeAndRun(() => onSearchTag('desk'))}
                      className="w-full px-6 py-2.5 text-left text-sm text-[#52565E] dark:text-[#A1A7B3] hover:bg-[#F2F2EE] dark:hover:bg-[#1C2029] cursor-pointer"
                    >
                      Keyboards &amp; Docks
                    </button>
                    <button
                      type="button"
                      onClick={() => closeAndRun(() => onSelectCategory('All'))}
                      className="w-full px-6 py-2.5 text-left text-sm font-medium text-amber-700 dark:text-amber-400 hover:bg-[#F2F2EE] dark:hover:bg-[#1C2029] cursor-pointer"
                    >
                      View all editions
                    </button>
                  </div>
                )}

                <button
                  type="button"
                  aria-expanded={departmentsExpanded}
                  onClick={() => setDepartmentsExpanded((v) => !v)}
                  className="w-full px-6 py-3 text-left text-sm font-medium text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center gap-2 cursor-pointer"
                >
                  <span>{departmentsExpanded ? 'See less' : 'See all'}</span>
                  <ChevronDown
                    className={`w-4 h-4 text-[#7A7F87] transition-transform duration-200 ${
                      departmentsExpanded ? 'rotate-180' : ''
                    }`}
                    aria-hidden="true"
                  />
                </button>
              </section>

              {/* Programs & Features */}
              <section className="py-3">
                <h3 className="px-6 py-2 font-display text-[15px] font-bold text-[#141517] dark:text-[#F3F4F6]">
                  Programs &amp; Features
                </h3>
                <button
                  type="button"
                  onClick={() => closeAndRun(onSelectGiftCards)}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer"
                >
                  Gift Cards
                </button>
                <button
                  type="button"
                  onClick={() => closeAndRun(onSelectRegistry)}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer"
                >
                  Registry &amp; Gifting
                </button>
                <button
                  type="button"
                  onClick={() => setActiveSubMenu('programs')}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span>More Pompeii programs</span>
                  <ChevronRight className="w-4 h-4 text-[#7A7F87]" aria-hidden="true" />
                </button>

                {programsExpanded && (
                  <div className="bg-[#FAFAF8] dark:bg-[#111318]">
                    <button
                      type="button"
                      onClick={() => closeAndRun(onSelectForYou)}
                      className="w-full px-6 py-2.5 text-left text-sm text-[#52565E] dark:text-[#A1A7B3] hover:bg-[#F2F2EE] dark:hover:bg-[#1C2029] cursor-pointer"
                    >
                      Recommended for you
                    </button>
                    <button
                      type="button"
                      onClick={() =>
                        closeAndRun(() =>
                          isAdmin ? onOpenInventoryManager() : onOpenInfoModal('sell'),
                        )
                      }
                      className="w-full px-6 py-2.5 text-left text-sm text-[#52565E] dark:text-[#A1A7B3] hover:bg-[#F2F2EE] dark:hover:bg-[#1C2029] cursor-pointer"
                    >
                      {isAdmin ? 'Admin Console' : 'Sell on Pompeii'}
                    </button>
                  </div>
                )}

                <button
                  type="button"
                  aria-expanded={programsExpanded}
                  onClick={() => setProgramsExpanded((v) => !v)}
                  className="w-full px-6 py-3 text-left text-sm font-medium text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center gap-2 cursor-pointer"
                >
                  <span>{programsExpanded ? 'See less' : 'See all'}</span>
                  <ChevronDown
                    className={`w-4 h-4 text-[#7A7F87] transition-transform duration-200 ${
                      programsExpanded ? 'rotate-180' : ''
                    }`}
                    aria-hidden="true"
                  />
                </button>
              </section>

              {/* Help & Settings */}
              <section className="py-3 pb-10">
                <h3 className="px-6 py-2 font-display text-[15px] font-bold text-[#141517] dark:text-[#F3F4F6]">
                  Help &amp; Settings
                </h3>

                <button
                  type="button"
                  onClick={() => closeAndRun(onOpenOrders)}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer"
                >
                  Your Orders
                </button>

                <button
                  type="button"
                  onClick={() => closeAndRun(onOpenWishlist)}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span>Saved Items</span>
                  <span className="font-mono text-xs tabular-nums text-[#7A7F87]">
                    {wishlistCount}
                  </span>
                </button>

                {/* Expandable Deliver to */}
                <button
                  type="button"
                  aria-expanded={settingsExpanded === 'location'}
                  onClick={() =>
                    setSettingsExpanded((p) => (p === 'location' ? null : 'location'))
                  }
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span className="inline-flex items-center gap-2.5">
                    <MapPin className="w-4 h-4 text-[#7A7F87]" aria-hidden="true" />
                    Deliver to {deliveryLocation.city}
                  </span>
                  <ChevronDown
                    className={`w-4 h-4 text-[#7A7F87] transition-transform ${
                      settingsExpanded === 'location' ? 'rotate-180' : ''
                    }`}
                  />
                </button>
                {settingsExpanded === 'location' && (
                  <form
                    onSubmit={(e) => {
                      e.preventDefault();
                      onUpdateDeliveryLocation({
                        city: cityDraft.trim() || 'Milan',
                        postalCode: postalDraft.trim() || '20121',
                      });
                      setSettingsExpanded(null);
                    }}
                    className="px-6 py-3 bg-[#FAFAF8] dark:bg-[#111318] space-y-2"
                  >
                    <input
                      type="text"
                      value={cityDraft}
                      onChange={(e) => setCityDraft(e.target.value)}
                      placeholder="City"
                      aria-label="Delivery city"
                      className="w-full h-9 px-3 rounded-md border border-[#DCDCD6] dark:border-[#2B303B] bg-white dark:bg-[#191C23] text-xs text-[#141517] dark:text-[#F3F4F6]"
                    />
                    <input
                      type="text"
                      value={postalDraft}
                      onChange={(e) => setPostalDraft(e.target.value)}
                      placeholder="Postal code"
                      aria-label="Delivery postal code"
                      className="w-full h-9 px-3 rounded-md border border-[#DCDCD6] dark:border-[#2B303B] bg-white dark:bg-[#191C23] text-xs text-[#141517] dark:text-[#F3F4F6] tabular-nums"
                    />
                    <button
                      type="submit"
                      className="w-full h-9 rounded-md bg-amber-500 text-[#111317] text-xs font-semibold cursor-pointer"
                    >
                      Save location
                    </button>
                  </form>
                )}

                {/* Expandable Language */}
                <button
                  type="button"
                  aria-expanded={settingsExpanded === 'language'}
                  onClick={() =>
                    setSettingsExpanded((p) => (p === 'language' ? null : 'language'))
                  }
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span className="inline-flex items-center gap-2.5">
                    <Globe className="w-4 h-4 text-[#7A7F87]" aria-hidden="true" />
                    Language · {language}
                  </span>
                  <ChevronDown
                    className={`w-4 h-4 text-[#7A7F87] transition-transform ${
                      settingsExpanded === 'language' ? 'rotate-180' : ''
                    }`}
                  />
                </button>
                {settingsExpanded === 'language' && (
                  <div className="px-6 py-2.5 bg-[#FAFAF8] dark:bg-[#111318] flex gap-2">
                    {(['ENG', 'ITA', 'FRA'] as LanguageCode[]).map((lang) => (
                      <button
                        key={lang}
                        type="button"
                        onClick={() => {
                          onChangeLanguage(lang);
                          setSettingsExpanded(null);
                        }}
                        className={`flex-1 h-8 rounded-md text-xs font-semibold border cursor-pointer ${
                          language === lang
                            ? 'bg-[#141517] text-white border-[#141517] dark:bg-amber-500 dark:text-[#111317] dark:border-amber-500'
                            : 'border-[#DCDCD6] dark:border-[#2B303B] text-[#52565E] dark:text-[#D1D5DB]'
                        }`}
                      >
                        {lang}
                      </button>
                    ))}
                  </div>
                )}

                {/* Expandable Currency */}
                <button
                  type="button"
                  aria-expanded={settingsExpanded === 'currency'}
                  onClick={() =>
                    setSettingsExpanded((p) => (p === 'currency' ? null : 'currency'))
                  }
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span>Currency · {currency}</span>
                  <ChevronDown
                    className={`w-4 h-4 text-[#7A7F87] transition-transform ${
                      settingsExpanded === 'currency' ? 'rotate-180' : ''
                    }`}
                  />
                </button>
                {settingsExpanded === 'currency' && (
                  <div className="px-6 py-2.5 bg-[#FAFAF8] dark:bg-[#111318] flex gap-2">
                    {(['USD', 'EUR', 'GBP'] as CurrencyCode[]).map((curr) => (
                      <button
                        key={curr}
                        type="button"
                        onClick={() => {
                          onChangeCurrency(curr);
                          setSettingsExpanded(null);
                        }}
                        className={`flex-1 h-8 rounded-md text-xs font-semibold border cursor-pointer ${
                          currency === curr
                            ? 'bg-[#141517] text-white border-[#141517] dark:bg-amber-500 dark:text-[#111317] dark:border-amber-500'
                            : 'border-[#DCDCD6] dark:border-[#2B303B] text-[#52565E] dark:text-[#D1D5DB]'
                        }`}
                      >
                        {curr}
                      </button>
                    ))}
                  </div>
                )}

                {/* Dark/Light appearance toggle */}
                <button
                  type="button"
                  onClick={onToggleTheme}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] flex items-center justify-between cursor-pointer"
                >
                  <span>Appearance</span>
                  <span className="inline-flex items-center gap-1.5 text-xs font-semibold text-amber-700 dark:text-amber-400">
                    {theme === 'dark' ? (
                      <>
                        <Sun className="w-3.5 h-3.5" /> Light
                      </>
                    ) : (
                      <>
                        <Moon className="w-3.5 h-3.5" /> Dark
                      </>
                    )}
                  </span>
                </button>

                <button
                  type="button"
                  onClick={() => closeAndRun(() => onOpenInfoModal('customer-service'))}
                  className="w-full px-6 py-3 text-left text-sm text-[#2A2D33] dark:text-[#D1D5DB] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer"
                >
                  Customer Service
                </button>

                {isAdmin && (
                  <button
                    type="button"
                    onClick={() => closeAndRun(onOpenInventoryManager)}
                    className="w-full px-6 py-3 text-left text-sm font-semibold text-amber-700 dark:text-amber-400 hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer"
                  >
                    Admin Console
                  </button>
                )}

                <button
                  type="button"
                  onClick={() => closeAndRun(user ? onSignOut : onSignIn)}
                  className="w-full px-6 py-3 text-left text-sm font-semibold text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer"
                >
                  {user ? 'Sign out' : 'Sign in with Google'}
                </button>
              </section>
            </div>
          </div>

          {/* Sliding Sub-Menu Panel */}
          <div
            className={`absolute inset-0 overflow-y-auto overscroll-contain bg-white dark:bg-[#14171D] transition-transform duration-300 ease-out will-change-transform ${
              activeSubMenu ? 'translate-x-0' : 'translate-x-full'
            }`}
          >
            <button
              type="button"
              onClick={() => setActiveSubMenu(null)}
              className="w-full px-6 py-3.5 border-b border-[#E8E8E2] dark:border-[#232730] flex items-center gap-3 text-xs font-bold tracking-wide text-[#141517] dark:text-[#F3F4F6] hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer"
            >
              <ArrowLeft className="w-4 h-4" aria-hidden="true" />
              <span>MAIN MENU</span>
            </button>

            {currentSub && (
              <div className="py-3">
                <h3 className="px-6 py-2 font-display text-[15px] font-bold text-[#141517] dark:text-[#F3F4F6]">
                  {currentSub.title}
                </h3>
                {currentSub.items.map((item) => (
                  <button
                    key={item.label}
                    type="button"
                    onClick={item.onClick}
                    className="w-full px-6 py-3.5 text-left hover:bg-[#F5F5F2] dark:hover:bg-[#1C2029] cursor-pointer border-b border-[#F3F3EF] dark:border-[#1E222B] last:border-b-0"
                  >
                    <span className="block text-sm font-medium text-[#141517] dark:text-[#F3F4F6]">
                      {item.label}
                    </span>
                    {item.sub && (
                      <span className="block mt-0.5 text-xs text-[#5E626A] dark:text-[#9CA3AF]">
                        {item.sub}
                      </span>
                    )}
                  </button>
                ))}
              </div>
            )}
          </div>
        </div>
      </aside>
    </div>
  );
}
EOF

write 'src/components/layout/header.tsx' <<'EOF'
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
        <div className="max-w-[1280px] mx-auto px-4 sm:px-6 h-8 flex items-center justify-between gap-4 text-[11px] text-[#5C5852] dark:text-[#9CA3AF]">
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
      <div className="max-w-[1280px] mx-auto px-4 sm:px-6 h-14 flex items-center justify-between gap-4">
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
  const products = await db.product.findMany({
    where: { active: true },
    select: { id: true, name: true, category: true, material: true },
    orderBy: { name: "asc" },
  });
  return (
    <html lang="en" className={`${sans.variable} ${display.variable}`} suppressHydrationWarning>
      <body className="font-sans antialiased">
        <ThemeProvider>
        <Suspense>
          <Header
            products={products}
            user={account ? { displayName: account.name, email: account.email } : null}
            isAdmin={account?.role === "ADMIN"}
            wishlistCount={account?._count.wishlist ?? 0}
          />
        </Suspense>
        <main className="mx-auto max-w-[1280px] px-4 py-8">{children}</main>
        <Footer />
        <CartSheet />
        </ThemeProvider>
      </body>
    </html>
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
      OR: q ? [{ name: { contains: q, mode: "insensitive" } }, { summary: { contains: q, mode: "insensitive" } }, { tags: { has: q.toLowerCase() } }] : undefined,
    }, orderBy: { name: "asc" },
  });
export const getProduct = (id: string) => db.product.findFirst({ where: { id, active: true } });
EOF

write 'prisma/schema.prisma' <<'EOF'
generator client {
  provider = "prisma-client"
  output   = "../src/generated/prisma"
}

datasource db {
  provider = "postgresql"
}

enum Role {
  CUSTOMER
  ADMIN
}

enum PaymentStatus {
  UNPAID
  PAID
}

enum OrderStatus {
  CONFIRMED
  PREPARING
  SHIPPED
  DELIVERED
  CANCELLED
}

model User {
  role         Role     @default(CUSTOMER)
  id           String   @id @default(cuid())
  name         String
  email        String   @unique
  passwordHash String
  createdAt    DateTime @default(now())
  passwordChangedAt DateTime?
  resetTokens  PasswordResetToken[]
  orders       Order[]
  reviews      Review[]
  wishlist     WishlistItem[]
}

model Product {
  id             String      @id
  sku            String      @unique
  name           String
  category       String
  priceCents     Int
  compareAtCents Int?
  summary        String
  material       String
  dimensions     String
  imageUrl       String?
  variants       String[]
  tags           String[]    @default([])
  stock          Int
  active         Boolean     @default(true)
  items          OrderItem[]
  reviews        Review[]
  wishlistedBy   WishlistItem[]

  @@index([category])
}

model Order {
  id            String      @id @default(cuid())
  status        OrderStatus @default(CONFIRMED)
  email         String?
  paymentMethod String        @default("delivery")
  paymentStatus PaymentStatus @default(UNPAID)
  chargePesewas Int?
  userId        String?
  user          User?       @relation(fields: [userId], references: [id])
  customerName  String
  address       String
  city          String
  postalCode    String
  phone         String
  subtotalCents Int
  shippingCents Int
  taxCents      Int
  totalCents    Int
  createdAt     DateTime    @default(now())
  items         OrderItem[]
}

model OrderItem {
  id             String  @id @default(cuid())
  orderId        String
  productId      String
  variant        String
  quantity       Int
  unitPriceCents Int
  order          Order   @relation(fields: [orderId], references: [id], onDelete: Cascade)
  product        Product @relation(fields: [productId], references: [id])
}

model Review {
  id        String   @id @default(cuid())
  userId    String
  productId String
  rating    Int
  title     String
  body      String
  updatedAt DateTime @updatedAt
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)
  product   Product  @relation(fields: [productId], references: [id], onDelete: Cascade)

  @@unique([userId, productId])
  @@index([productId])
}

model WishlistItem {
  userId    String
  productId String
  user      User    @relation(fields: [userId], references: [id], onDelete: Cascade)
  product   Product @relation(fields: [productId], references: [id], onDelete: Cascade)

  @@id([userId, productId])
}

model RateLimit {
  key     String   @id
  count   Int
  resetAt DateTime
}

model PasswordResetToken {
  tokenHash String   @id
  userId    String
  expiresAt DateTime
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)
}
EOF

write 'prisma/seed.ts' <<'EOF'
import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";
import { CATALOG_PRODUCTS } from "./data/catalog";

const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }) });

for (const p of CATALOG_PRODUCTS) {
  const data = {
    id: p.id, sku: p.sku, name: p.name, category: p.category, priceCents: p.priceCents,
    compareAtCents: p.compareAtCents, summary: p.summary, material: p.material,
    dimensions: p.dimensions, imageUrl: p.imageUrl, variants: p.variants, tags: p.tags,
    stock: p.defaultStock, active: p.active,
  };
  await db.product.upsert({ where: { id: p.id }, update: data, create: data });
}
await db.$disconnect();
EOF

write 'prisma/backfill-tags.ts' <<'EOF'
import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";
import { CATALOG_PRODUCTS } from "./data/catalog";

// Adds tags only, so current prices and stock are left alone.
const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }) });
for (const p of CATALOG_PRODUCTS) await db.product.updateMany({ where: { id: p.id }, data: { tags: p.tags } });
await db.$disconnect();
EOF

rm -f src/components/layout/menu-sheet.tsx
echo 'Now run: npx prisma migrate dev --name add_tags && npx prisma generate && npx tsx prisma/backfill-tags.ts'
