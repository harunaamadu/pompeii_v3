# Pompeii (Next.js)

## Setup (Node 22+, PostgreSQL)
    cp .env.example .env          # set DATABASE_URL
    npm install
    npm install server-only
    npx shadcn@latest init        # adds theme tokens and lib/utils
    npx shadcn@latest add button card badge input sheet
    npx prisma migrate dev --name init
    npx prisma generate
    npm run db:seed
    npm run dev

## Steps, front end to back end
1. Layout and theme: app/layout.tsx, globals.css, shadcn init.
2. UI: components/ (layout, product, cart).
3. Pages: app/page.tsx, app/products/[id]/page.tsx.
4. Client state: stores/cart.ts (Zustand, persisted).
5. Server: server/products.ts (reads), server/orders.ts (server action).
6. Database: prisma/schema.prisma, seed.ts, lib/db.ts.

## Still to port from Vite/Firebase
Sign-in and accounts, admin dashboard, reviews, wishlist, order history,
registry, gift cards, hero and promo sections, search, currency and language,
dark mode, GSAP animation, card payments.
