import "server-only";
import { notFound, redirect } from "next/navigation";
import { auth } from "@/auth";
import { db } from "@/lib/db";

// Reads the role from the database, so removing admin rights takes effect at once.
export async function requireAdmin() {
  const id = (await auth())?.user?.id;
  if (!id) redirect("/sign-in");
  const user = await db.user.findUnique({ where: { id }, select: { role: true } });
  if (user?.role !== "ADMIN") notFound();
}
