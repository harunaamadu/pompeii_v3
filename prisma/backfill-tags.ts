import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";
import { CATALOG_PRODUCTS } from "./data/catalog";

// Adds tags only, so current prices and stock are left alone.
const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }) });
for (const p of CATALOG_PRODUCTS) await db.product.updateMany({ where: { id: p.id }, data: { tags: p.tags } });
await db.$disconnect();
