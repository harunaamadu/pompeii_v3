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
