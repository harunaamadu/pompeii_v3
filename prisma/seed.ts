import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";
import { CATALOG_PRODUCTS } from "../src/data/catalog";

const db = new PrismaClient({
  adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }),
});

async function main() {
  for (const p of CATALOG_PRODUCTS) {
    const data = {
      id: p.id,
      sku: p.sku,
      name: p.name,
      category: p.category,
      priceCents: p.priceCents,
      compareAtCents: p.compareAtCents,
      summary: p.summary,
      material: p.material,
      dimensions: p.dimensions,
      imageUrl: p.imageUrl,
      variants: p.variants,
      tags: p.tags,
      stock: p.defaultStock,
      active: p.active,
    };
    await db.product.upsert({
      where: { id: p.id },
      update: data,
      create: data,
    });
  }
  await db.$disconnect();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
