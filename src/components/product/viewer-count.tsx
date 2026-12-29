"use client";
import { useEffect, useState } from "react";
import { Eye } from "lucide-react";
import { countViewers } from "@/server/product-actions";

export function ViewerCount({ productId }: { productId: string }) {
  const [count, setCount] = useState(0);
  useEffect(() => {
    const ping = () => {
      if (!document.hidden) countViewers(productId).then(setCount).catch(() => {});
    };
    ping();
    const timer = setInterval(ping, 60_000);
    return () => clearInterval(timer);
  }, [productId]);
  if (count < 2) return null; // "1 person" would only be the visitor
  return <p className="flex items-center gap-2 text-sm"><Eye className="size-4" /><b>{count}</b> people are looking at this product</p>;
}
