export type ProductCategory = 'Audio' | 'Lighting' | 'Kitchen' | 'Workspace';

export type ThemeMode = 'light' | 'dark';

export type CurrencyCode = 'USD' | 'EUR' | 'GBP';

export type LanguageCode = 'ENG' | 'ITA' | 'FRA';

export type OrderStatus = 'confirmed' | 'preparing' | 'shipped' | 'delivered' | 'cancelled';

export type PaymentMethod = 'card' | 'cod';

export interface Product {
  id: string;
  sku: string;
  name: string;
  category: ProductCategory;
  priceCents: number;
  compareAtCents?: number;
  summary: string;
  material: string;
  dimensions: string;
  imageUrl?: string;
  svgKey?: 'cable-dock' | 'acoustic-stand' | 'studio-tray';
  rating: number;
  reviewCount: number;
  featured: boolean;
  bestSeller?: boolean;
  active: boolean;
  variants: string[];
  tags: string[];
  defaultStock: number;
  warehouseCode: string;
  lowStockThreshold: number;
}

export interface InventoryRecord {
  productId: string;
  sku: string;
  stock: number;
  lowStockThreshold: number;
  warehouseCode: string;
  lastOrderId?: string;
  updatedAt?: Date | null;
}

export interface CartItem {
  productId: string;
  variant: string;
  quantity: number;
}

export interface OrderLineItem {
  productId: string;
  sku: string;
  name: string;
  variant: string;
  qty: number;
  unitPriceCents: number;
}

export interface OrderRecord {
  id: string;
  orderNumber: string;
  userId: string;
  customerName: string;
  shippingAddress: string;
  city: string;
  postalCode: string;
  phoneNumber?: string;
  paymentMethod: PaymentMethod;
  status: OrderStatus;
  itemsSummary: OrderLineItem[];
  itemCount: number;
  subtotalCents: number;
  shippingCents: number;
  taxCents: number;
  totalCents: number;
  createdAt: Date | null;
  updatedAt: Date | null;
}

export interface UserProfileRecord {
  userId: string;
  displayName: string;
  email: string;
  defaultAddress?: string;
  defaultCity?: string;
  defaultPostalCode?: string;
  defaultPhone?: string;
  preferredCategories: ProductCategory[];
  recentProductIds: string[];
  wishlistProductIds: string[];
  themePreference: 'light' | 'dark' | 'system';
}

export interface RecommendationEntry {
  product: Product;
  reason: string;
}

export interface CheckoutFormInput {
  customerName: string;
  shippingAddress: string;
  city: string;
  postalCode: string;
  phoneNumber: string;
  paymentMethod: PaymentMethod;
}

export type StorefrontMode = 'live' | 'testing' | 'maintenance';

export interface StorefrontSettings {
  mode: StorefrontMode;
  message: string;
  updatedBy: string;
  updatedAt: Date | null;
}

export type ReviewStatus = 'published' | 'hidden';

export interface ProductReview {
  id: string;
  productId: string;
  productName: string;
  userId: string;
  authorName: string;
  rating: number;
  title: string;
  body: string;
  variant?: string;
  verifiedPurchase: boolean;
  orderId?: string;
  helpfulCount: number;
  status: ReviewStatus;
  createdAt: Date | null;
  updatedAt: Date | null;
}

export interface ReviewSubmissionInput {
  productId: string;
  productName: string;
  authorName: string;
  rating: number;
  title: string;
  body: string;
  variant?: string;
}

