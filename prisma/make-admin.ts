import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";

const email = process.argv[2]?.toLowerCase();
if (!email) throw new Error("Usage: npx tsx prisma/make-admin.ts harunaamadu@gmail.com");
const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }) });
await db.user.update({ where: { email }, data: { role: "ADMIN" } });
await db.$disconnect();
console.log(`${email} is now an admin.`);
