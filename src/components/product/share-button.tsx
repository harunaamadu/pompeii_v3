"use client";
import { useState } from "react";
import { Share2 } from "lucide-react";

export function ShareButton({ title }: { title: string }) {
  const [copied, setCopied] = useState(false);
  async function share() {
    try {
      if (navigator.share) return await navigator.share({ title, url: location.href });
      await navigator.clipboard.writeText(location.href);
      setCopied(true);
    } catch {} // the visitor closed the share sheet, or copying is blocked
  }
  return (
    <button type="button" onClick={share} className="flex items-center gap-2 text-sm font-medium hover:text-primary">
      <Share2 className="size-4" />{copied ? "Link copied" : "Share"}
    </button>
  );
}
