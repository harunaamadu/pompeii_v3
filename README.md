# Pompeii

Next.js 16, Tailwind v4, Prisma 7 (PostgreSQL), Auth.js, Zustand, shadcn/ui.

## Setup
    npm install
    cp .env.example .env    # fill in the values
    npx prisma migrate dev
    npx prisma generate
    npm run db:seed         # resets catalog prices and stock if rerun
    npm run dev

Make an account admin: `npm run db:admin -- you@example.com`

## Layout
- `src/app`: routes (`(auth)`, `(storefront)`, `api`)
- `src/components`: UI by feature
- `src/server`: queries and server actions
- `src/lib`, `src/stores`, `src/types`, `src/data`
- `prisma`: schema, migrations, seed
