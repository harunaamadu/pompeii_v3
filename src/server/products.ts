import "server-only";
import { db } from "@/lib/db";

export const getProducts = (category?: string, q?: string, deals?: boolean) =>
  db.product.findMany({
    where: {
      active: true,
      category,
      compareAtCents: deals ? { not: null } : undefined,
      OR: q ? [{ name: { contains: q, mode: "insensitive" } }, { summary: { contains: q, mode: "insensitive" } }, { tags: { has: q.toLowerCase() } }] : undefined,
    }, orderBy: { name: "asc" },
  });
export const getProduct = (id: string) => db.product.findFirst({ where: { id, active: true } });
