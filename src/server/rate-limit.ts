import "server-only";
import { headers } from "next/headers";
import { db } from "@/lib/db";

export const clientIp = async () =>
  (await headers()).get("x-forwarded-for")?.split(",")[0] ?? "local";

// Stored in Postgres so the limit holds across serverless instances.
export async function allow(key: string, limit: number, minutes: number) {
  const resetAt = new Date(Date.now() + minutes * 60_000).toISOString();
  const [row] = await db.$queryRaw<{ count: number }[]>`
    INSERT INTO "RateLimit" AS r ("key", "count", "resetAt")
    VALUES (${key}, 1, ${resetAt}::timestamptz AT TIME ZONE 'UTC')
    ON CONFLICT ("key") DO UPDATE SET
      "count" = CASE WHEN r."resetAt" < now() AT TIME ZONE 'UTC' THEN 1 ELSE r."count" + 1 END,
      "resetAt" = CASE WHEN r."resetAt" < now() AT TIME ZONE 'UTC' THEN EXCLUDED."resetAt" ELSE r."resetAt" END
    RETURNING "count"`;
  return row.count <= limit;
}
