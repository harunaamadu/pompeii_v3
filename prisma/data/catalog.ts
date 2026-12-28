import type { CurrencyCode, Product, ProductCategory, RecommendationEntry } from '../types/store';

export const HERO_IMAGE_URL = '/images/hero_pompeii_collection_1798206489567.jpg';

export const FREE_SHIPPING_THRESHOLD_CENTS = 15000;
export const EXPRESS_SHIPPING_CENTS = 1200;
export const TAX_RATE = 0.08;

export const CURRENCY_RATES: Record<CurrencyCode, number> = {
  USD: 1,
  EUR: 0.92,
  GBP: 0.79,
};

export const CATEGORIES: Array<'All' | ProductCategory> = [
  'All',
  'Audio',
  'Lighting',
  'Kitchen',
  'Workspace',
];

export const CATALOG_PRODUCTS: Product[] = [
  {
    id: 'obsidian-nc1',
    sku: 'PMP-AUD-101',
    name: 'Obsidian NC-1 Headphones',
    category: 'Audio',
    priceCents: 34900,
    compareAtCents: 39900,
    summary:
      'CNC-milled anodized aluminum over-ear monitors with adaptive noise cancellation and 42-hour battery.',
    material: 'Anodized aluminum, lambskin leather',
    dimensions: '198 x 162 x 78 mm · 285 g',
    imageUrl: '/images/product_obsidian_headphones_1798206487730.jpg',
    rating: 4.9,
    reviewCount: 1245,
    featured: true,
    bestSeller: true,
    active: true,
    variants: ['Obsidian', 'Graphite', 'Warm Silver'],
    tags: ['wireless', 'anc', 'aluminum', 'studio', 'travel'],
    defaultStock: 14,
    warehouseCode: 'EU-MIL-01',
    lowStockThreshold: 4,
  },
  {
    id: 'alabaster-dome-lamp',
    sku: 'PMP-LGT-204',
    name: 'Alabaster Dome Desk Lamp',
    category: 'Lighting',
    priceCents: 22900,
    compareAtCents: 26900,
    summary:
      'Hand-finished translucent alabaster shade poised on a bent brushed brass stem with stepless warm dimming.',
    material: 'Brushed brass, honed alabaster glass',
    dimensions: '380 mm H x 210 mm shade',
    imageUrl: '/images/product_alabaster_lamp_1798206490391.jpg',
    rating: 4.8,
    reviewCount: 684,
    featured: true,
    bestSeller: true,
    active: true,
    variants: ['Brushed Brass', 'Aged Bronze'],
    tags: ['lighting', 'brass', 'desk', 'warm-dim', 'ambient'],
    defaultStock: 6,
    warehouseCode: 'EU-MIL-01',
    lowStockThreshold: 4,
  },
  {
    id: 'vesuvio-espresso-mk2',
    sku: 'PMP-KTC-309',
    name: 'Vesuvio Espresso Mk II',
    category: 'Kitchen',
    priceCents: 68900,
    compareAtCents: 74900,
    summary:
      'Compact PID-stabilized espresso brewer pairing matte graphite steel housing with walnut portafilter trim.',
    material: 'Powder-coated steel, American walnut, brass',
    dimensions: '240 x 315 x 330 mm · 11.4 kg',
    imageUrl: '/images/product_espresso_brewer_1798206488827.jpg',
    rating: 4.9,
    reviewCount: 488,
    featured: true,
    bestSeller: true,
    active: true,
    variants: ['Graphite & Walnut', 'Matte Sand & Oak'],
    tags: ['coffee', 'countertop', 'brass', 'pid', 'kitchen'],
    defaultStock: 3,
    warehouseCode: 'US-EWR-02',
    lowStockThreshold: 4,
  },
  {
    id: 'strata-75-keyboard',
    sku: 'PMP-WRK-412',
    name: 'Strata 75 Wireless Keyboard',
    category: 'Workspace',
    priceCents: 18900,
    compareAtCents: 21900,
    summary:
      'Gasket-mounted 75% mechanical keyboard milled from solid bead-blasted aluminum with tactile stone PBT caps.',
    material: 'Bead-blasted aluminum, dye-sub PBT',
    dimensions: '318 x 134 x 28 mm · 1.42 kg',
    imageUrl: '/images/product_mechanical_keyboard_1798206491276.jpg',
    rating: 4.8,
    reviewCount: 1898,
    featured: true,
    bestSeller: true,
    active: true,
    variants: ['Raw Silver', 'Slate Charcoal'],
    tags: ['keyboard', 'desk', 'aluminum', 'wireless', 'tactile'],
    defaultStock: 19,
    warehouseCode: 'US-EWR-02',
    lowStockThreshold: 5,
  },
  {
    id: 'solis-wool-speaker',
    sku: 'PMP-AUD-118',
    name: 'Solis Acoustic Speaker',
    category: 'Audio',
    priceCents: 27900,
    compareAtCents: 31900,
    summary:
      'Omnidirectional room speaker wrapped in acoustic slate wool with a machined chamfered rotary volume ring.',
    material: 'Woven wool acoustic textile, anodized aluminum',
    dimensions: '148 mm diameter x 172 mm H',
    imageUrl: '/images/product_ceramic_speaker_1798206488994.jpg',
    rating: 4.8,
    reviewCount: 912,
    featured: true,
    bestSeller: true,
    active: true,
    variants: ['Slate Wool', 'Basalt Black'],
    tags: ['speaker', 'wireless', 'studio', 'ambient', 'airplay'],
    defaultStock: 9,
    warehouseCode: 'EU-MIL-01',
    lowStockThreshold: 3,
  },
  {
    id: 'datum-usb-dock',
    sku: 'PMP-WRK-455',
    name: 'Datum 11-Port Desk Dock',
    category: 'Workspace',
    priceCents: 14500,
    summary:
      'Single-cable Thunderbolt hub delivering 96W host charging, dual 4K display output, and SD 4.0 card access.',
    material: 'Extruded aluminum alloy, braided cord',
    dimensions: '192 x 68 x 24 mm · 410 g',
    svgKey: 'cable-dock',
    rating: 4.6,
    reviewCount: 342,
    featured: false,
    active: true,
    variants: ['Anodized Silver', 'Obsidian'],
    tags: ['desk', 'usb-c', 'aluminum', 'minimal'],
    defaultStock: 24,
    warehouseCode: 'US-EWR-02',
    lowStockThreshold: 6,
  },
  {
    id: 'monolith-headphone-stand',
    sku: 'PMP-AUD-140',
    name: 'Monolith Acoustic Stand',
    category: 'Audio',
    priceCents: 7800,
    compareAtCents: 9500,
    summary:
      'Weighted machined base with soft silicone cradle that keeps over-ear headphones balanced and cable-free.',
    material: 'Solid steel base, matte silicone',
    dimensions: '110 x 110 x 268 mm · 690 g',
    svgKey: 'acoustic-stand',
    rating: 4.8,
    reviewCount: 418,
    featured: false,
    bestSeller: true,
    active: true,
    variants: ['Matte Charcoal', 'Warm Brass'],
    tags: ['stand', 'desk', 'aluminum', 'audio-accessory'],
    defaultStock: 11,
    warehouseCode: 'EU-MIL-01',
    lowStockThreshold: 3,
  },
  {
    id: 'travertine-desk-tray',
    sku: 'PMP-LGT-260',
    name: 'Honed Stone Valet Tray',
    category: 'Lighting',
    priceCents: 6400,
    summary:
      'Architectural catch-all tray carved from natural unfilled travertine for watches, keys, and dimmable puck lights.',
    material: 'Natural travertine, cork underside',
    dimensions: '240 x 120 x 22 mm · 940 g',
    svgKey: 'studio-tray',
    rating: 4.7,
    reviewCount: 192,
    featured: false,
    active: true,
    variants: ['Roman Travertine', 'Smoked Slate'],
    tags: ['minimal', 'ambient', 'stone', 'desk'],
    defaultStock: 0,
    warehouseCode: 'EU-MIL-01',
    lowStockThreshold: 4,
  },
];

export function formatMoney(cents: number, currency: CurrencyCode = 'USD'): string {
  const rate = CURRENCY_RATES[currency] ?? 1;
  const converted = (cents * rate) / 100;
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency,
    minimumFractionDigits: converted % 1 === 0 ? 0 : 2,
    maximumFractionDigits: 2,
  }).format(converted);
}

export function getDiscountPercent(priceCents: number, compareAtCents?: number): number | null {
  if (!compareAtCents || compareAtCents <= priceCents) return null;
  return Math.round(((compareAtCents - priceCents) / compareAtCents) * 100);
}

export function calculateCartTotals(subtotalCents: number) {
  const shippingCents =
    subtotalCents === 0 || subtotalCents >= FREE_SHIPPING_THRESHOLD_CENTS
      ? 0
      : EXPRESS_SHIPPING_CENTS;
  const taxCents = Math.round(subtotalCents * TAX_RATE);
  const totalCents = subtotalCents + shippingCents + taxCents;
  return { subtotalCents, shippingCents, taxCents, totalCents };
}

export function getStockMeta(stock: number, lowStockThreshold: number) {
  if (stock <= 0) {
    return {
      label: 'Out of stock',
      shortLabel: 'Sold out',
      tone: 'text-rose-700 dark:text-rose-400',
    };
  }
  if (stock <= lowStockThreshold) {
    return {
      label: `Only ${stock} left`,
      shortLabel: `Low stock · ${stock}`,
      tone: 'text-amber-700 dark:text-amber-400',
    };
  }
  return {
    label: `${stock} in stock`,
    shortLabel: `In stock · ${stock}`,
    tone: 'text-emerald-700 dark:text-emerald-400',
  };
}

export function getPersonalizedRecommendations(
  products: Product[],
  options: {
    recentIds: string[];
    wishlistIds: string[];
    cartIds: string[];
    preferredCategories: ProductCategory[];
    orderedIds: string[];
    inventoryMap: Record<string, number>;
    limit?: number;
  },
): RecommendationEntry[] {
  const limitCount = options.limit ?? 5;
  const exclude = new Set([...options.cartIds, ...options.orderedIds]);
  const seedIds = [...new Set([...options.recentIds, ...options.wishlistIds, ...options.cartIds])];
  const seedProducts = seedIds
    .map((id) => products.find((p) => p.id === id))
    .filter((p): p is Product => Boolean(p));

  const tagWeights = new Map<string, number>();
  const categoryWeights = new Map<ProductCategory, number>();
  const categoryAnchorName = new Map<ProductCategory, string>();

  for (const cat of options.preferredCategories) {
    categoryWeights.set(cat, (categoryWeights.get(cat) ?? 0) + 2);
  }

  for (const seed of seedProducts) {
    categoryWeights.set(seed.category, (categoryWeights.get(seed.category) ?? 0) + 3);
    if (!categoryAnchorName.has(seed.category)) {
      categoryAnchorName.set(seed.category, seed.name);
    }
    for (const tag of seed.tags) {
      tagWeights.set(tag, (tagWeights.get(tag) ?? 0) + 2);
    }
  }

  const scored = products
    .filter((product) => !exclude.has(product.id))
    .map((product) => {
      let score = product.rating * 1.4 + (product.featured ? 1.5 : 0);
      const stock = options.inventoryMap[product.id] ?? product.defaultStock;
      if (stock > 0) score += 2.5;

      const catScore = categoryWeights.get(product.category) ?? 0;
      score += catScore;

      let sharedTag = '';
      let maxTag = 0;
      for (const tag of product.tags) {
        const weight = tagWeights.get(tag) ?? 0;
        score += weight;
        if (weight > maxTag) {
          maxTag = weight;
          sharedTag = tag;
        }
      }

      let reason = 'Top-rated pick for everyday setups';
      const anchor = categoryAnchorName.get(product.category);
      if (options.wishlistIds.includes(product.id)) {
        reason = 'Saved in your wishlist';
        score += 5;
      } else if (anchor && anchor !== product.name) {
        reason = `Pairs with ${anchor}`;
      } else if (catScore > 0) {
        reason = `Matched to your ${product.category} interest`;
      } else if (sharedTag) {
        reason = `Curated for ${sharedTag} setups`;
      } else if (product.compareAtCents) {
        reason = 'Featured value edition';
      }

      return { product, score, reason };
    })
    .sort((a, b) => b.score - a.score);

  return scored.slice(0, limitCount).map(({ product, reason }) => ({ product, reason }));
}

export function getSimilarProducts(
  target: Product,
  products: Product[],
  inventoryMap: Record<string, number>,
  limit = 4,
): RecommendationEntry[] {
  const targetMaterialWords = new Set(
    target.material
      .toLowerCase()
      .split(/[^a-z0-9]+/)
      .filter((w) => w.length >= 4),
  );
  const targetTags = new Set(target.tags.map((t) => t.toLowerCase()));

  const scored = products
    .filter((candidate) => candidate.id !== target.id && candidate.active)
    .map((candidate) => {
      let score = 0;
      const sameCategory = candidate.category === target.category;
      if (sameCategory) score += 6;

      const sharedTags: string[] = [];
      for (const tag of candidate.tags) {
        if (targetTags.has(tag.toLowerCase())) {
          score += 2.5;
          sharedTags.push(tag);
        }
      }

      const candidateMatWords = candidate.material
        .toLowerCase()
        .split(/[^a-z0-9]+/)
        .filter((w) => w.length >= 4);
      const sharedMat = candidateMatWords.find((w) => targetMaterialWords.has(w));
      if (sharedMat) score += 1.5;

      const ratio =
        Math.min(candidate.priceCents, target.priceCents) /
        Math.max(1, Math.max(candidate.priceCents, target.priceCents));
      if (ratio >= 0.6) score += 2;
      else if (ratio >= 0.35) score += 1;

      const stock = inventoryMap[candidate.id] ?? candidate.defaultStock;
      if (stock > 0) score += 1.5;

      score += candidate.rating * 0.4;

      let reason = `Popular ${candidate.category.toLowerCase()} pick`;
      if (sameCategory && sharedTags.length > 0) {
        reason = `Similar ${target.category} · ${sharedTags[0]}`;
      } else if (sameCategory) {
        reason = `More in ${target.category}`;
      } else if (sharedTags.length > 0) {
        reason = `Matches ${sharedTags.slice(0, 2).join(' & ')}`;
      } else if (sharedMat) {
        reason = `Shared ${sharedMat} finish`;
      } else if (ratio >= 0.6) {
        reason = 'Similar price range';
      }

      return { product: candidate, score, reason };
    })
    .sort((a, b) => b.score - a.score);

  return scored.slice(0, limit).map(({ product, reason }) => ({ product, reason }));
}

