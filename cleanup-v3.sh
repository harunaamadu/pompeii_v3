#!/usr/bin/env bash
# Run from the project root on a clean branch: git checkout -b cleanup && bash cleanup-v3.sh
set -euo pipefail
[ -f prisma/schema.prisma ] || { echo "Run this in the project root."; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Commit your changes first."; exit 1; }

# 1. One-off setup scripts, patches and backups
rm -rf .theme-backup
rm -f setup-*.sh fix-theme.sh apply-hero-changes.sh apply-theme.mjs hero-v2.patch
find src -name "*.bak" -delete

# 2. Unused code, and a backfill script the seed now covers
rm -f src/components/layout/product-artwork.tsx src/components/layout/theme-toggle.tsx prisma/backfill-tags.ts

# 3. App data belongs in src/, not prisma/
mkdir -p src/data src/types
mv prisma/data/catalog.ts src/data/catalog.ts
mv prisma/types/store.ts src/types/store.ts
rmdir prisma/data prisma/types

node <<'JS'
const fs = require("fs");
const edit = (file, fn) => fs.writeFileSync(file, fn(fs.readFileSync(file, "utf8")));
for (const f of ["src/server/top-sellers.ts", "src/server/recommendations.ts",
  "src/app/(storefront)/page.tsx", "src/components/home/product-shelf.tsx"])
  edit(f, (s) => s.replace(/(\.\.\/)+prisma\/(data|types)\//g, "@/$2/"));
edit("prisma/seed.ts", (s) => s.replace("./data/catalog", "../src/data/catalog"));

// Header: declare the draft state before the effect that uses it.
edit("src/components/layout/header.tsx", (s) => {
  const drafts = s.match(/^ *const \[(cityDraft|postalDraft),.*\r?\n/gm) ?? [];
  for (const line of drafts) s = s.replace(line, "");
  return s.replace(/^( *)useEffect\(\(\) => \{\r?\n *setMounted/m, (m) => drafts.join("") + m);
});

edit("package.json", (s) => {
  const pkg = JSON.parse(s);
  Object.assign(pkg.scripts, {
    build: "prisma generate && next build",
    "vercel-build": "prisma generate && prisma migrate deploy && next build",
    "db:admin": "tsx prisma/make-admin.ts",
  });
  return JSON.stringify(pkg, null, 2) + "\n";
});
JS

cat > prisma/make-admin.ts <<'TS'
import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";

async function main() {
  const email = process.argv[2]?.toLowerCase();
  if (!email) throw new Error("Usage: npm run db:admin -- you@example.com");
  const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }) });
  await db.user.update({ where: { email }, data: { role: "ADMIN" } });
  await db.$disconnect();
  console.log(`${email} is now an admin.`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
TS

cat > .env.example <<'ENV'
DATABASE_URL="postgresql://user:password@localhost:5432/pompeii"
AUTH_SECRET=""
AUTH_GOOGLE_ID=""
AUTH_GOOGLE_SECRET=""
APP_URL="http://localhost:3000"
RESEND_API_KEY=""
EMAIL_FROM="Pompeii <onboarding@resend.dev>"
PAYSTACK_SECRET_KEY=""
PAYSTACK_WEBHOOK_SECRET=""
GHS_PER_USD=""
CRON_SECRET=""
ENV
printf '\n# keep the template, ignore backups\n!.env.example\n*.bak\n.theme-backup/\n' >> .gitignore

cat > README.md <<'MD'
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
MD
echo "Done. Run: npm run typecheck && npm run build"
