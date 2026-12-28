"use client";

import { useEffect } from "react";
import { RECENT_COOKIE } from "@/lib/shelf";

/** Remembers the last 10 products opened in this browser, newest first. */
export function RecordView({ productId }: { productId: string }) {
  useEffect(() => {
    const saved = document.cookie
      .split("; ")
      .find((c) => c.startsWith(`${RECENT_COOKIE}=`))
      ?.split("=")[1];
    const ids = saved ? decodeURIComponent(saved).split(",") : [];
    const next = [productId, ...ids.filter((id) => id !== productId)].slice(0, 10);
    document.cookie = `${RECENT_COOKIE}=${encodeURIComponent(next.join(","))}; path=/; max-age=31536000; samesite=lax`;
  }, [productId]);

  return null;
}