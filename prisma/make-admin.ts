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
