import { useState } from "react";
import type { Product } from "@/types/store";

interface ProductArtworkProps {
  product: Product;
  className?: string;
}

function ArchitecturalPlate({
  svgKey,
  name,
}: {
  svgKey: NonNullable<Product["svgKey"]>;
  name: string;
}) {
  return (
    <div
      className="w-full h-full flex flex-col items-center justify-center p-6 bg-[#ECECE7] dark:bg-[#1B1E25] text-[#2A2D33] dark:text-[#D1D5DB] transition-colors"
      aria-label={name}
    >
      {svgKey === "cable-dock" && (
        <svg
          viewBox="0 0 280 160"
          className="w-4/5 max-w-60 h-auto"
          fill="none"
        >
          <rect
            x="28"
            y="64"
            width="224"
            height="44"
            rx="10"
            className="fill-[#DFDFD8] dark:fill-[#262A33] stroke-current"
            strokeWidth="1.5"
          />
          <line
            x1="28"
            y1="86"
            x2="252"
            y2="86"
            className="stroke-current opacity-20"
            strokeWidth="1"
          />
          <rect
            x="46"
            y="79"
            width="18"
            height="10"
            rx="2"
            className="fill-current opacity-70"
          />
          <rect
            x="74"
            y="79"
            width="18"
            height="10"
            rx="2"
            className="fill-current opacity-70"
          />
          <rect
            x="104"
            y="81"
            width="14"
            height="6"
            rx="3"
            className="fill-current opacity-70"
          />
          <rect
            x="128"
            y="81"
            width="14"
            height="6"
            rx="3"
            className="fill-current opacity-70"
          />
          <rect
            x="156"
            y="78"
            width="26"
            height="12"
            rx="2"
            className="stroke-current opacity-60"
            strokeWidth="1.4"
          />
          <circle
            cx="204"
            cy="84"
            r="5"
            className="stroke-current opacity-60"
            strokeWidth="1.4"
          />
          <circle
            cx="228"
            cy="84"
            r="3"
            className="fill-amber-600 dark:fill-amber-400"
          />
          <path
            d="M52 64 V44 C52 34 60 28 70 28 H148"
            className="stroke-current opacity-40"
            strokeWidth="2.5"
            strokeLinecap="round"
          />
          <rect
            x="148"
            y="23"
            width="18"
            height="10"
            rx="3"
            className="fill-current opacity-55"
          />
          <text
            x="140"
            y="138"
            textAnchor="middle"
            className="fill-current opacity-50"
            fontSize="9"
            fontFamily="JetBrains Mono, monospace"
            letterSpacing="1.6"
          >
            96W · DUAL 4K · TB4
          </text>
        </svg>
      )}
      {svgKey === "acoustic-stand" && (
        <svg
          viewBox="0 0 240 180"
          className="w-3/5 max-w-45 h-auto"
          fill="none"
        >
          <ellipse
            cx="120"
            cy="144"
            rx="58"
            ry="12"
            className="fill-[#D6D6CE] dark:fill-[#262A33] stroke-current"
            strokeWidth="1.4"
          />
          <path
            d="M114 48 L126 48 L129 142 L111 142 Z"
            className="fill-[#E4E4DD] dark:fill-[#232730] stroke-current"
            strokeWidth="1.4"
          />
          <path
            d="M84 44 C84 32 100 26 120 26 C140 26 156 32 156 44 C156 49 150 52 142 52 H98 C90 52 84 49 84 44 Z"
            className="fill-[#25272C] dark:fill-[#343946] stroke-current"
            strokeWidth="1.3"
          />
          <line
            x1="120"
            y1="26"
            x2="120"
            y2="52"
            className="stroke-amber-600/80 dark:stroke-amber-400/80"
            strokeWidth="1.5"
          />
          <text
            x="120"
            y="172"
            textAnchor="middle"
            className="fill-current opacity-50"
            fontSize="9"
            fontFamily="JetBrains Mono, monospace"
            letterSpacing="1.6"
          >
            690G · MACHINED STEEL
          </text>
        </svg>
      )}
      {svgKey === "studio-tray" && (
        <svg
          viewBox="0 0 280 160"
          className="w-4/5 max-w-58.75 h-auto"
          fill="none"
        >
          <path
            d="M40 72 L140 36 L240 72 L140 108 Z"
            className="fill-[#DEDAD0] dark:fill-[#2A2D35] stroke-current"
            strokeWidth="1.4"
          />
          <path
            d="M62 72 L140 44 L218 72 L140 100 Z"
            className="fill-[#E9E6DE] dark:fill-[#1F2229] stroke-current opacity-70"
            strokeWidth="1"
          />
          <path
            d="M40 72 V90 L140 126 V108 Z"
            className="fill-[#CFCBC0] dark:fill-[#22252C] stroke-current"
            strokeWidth="1.3"
          />
          <path
            d="M240 72 V90 L140 126 V108 Z"
            className="fill-[#C4C0B5] dark:fill-[#1B1D23] stroke-current"
            strokeWidth="1.3"
          />
          <circle
            cx="148"
            cy="70"
            r="14"
            className="fill-amber-600/20 stroke-amber-600 dark:stroke-amber-400"
            strokeWidth="1.4"
          />
          <text
            x="140"
            y="148"
            textAnchor="middle"
            className="fill-current opacity-50"
            fontSize="9"
            fontFamily="JetBrains Mono, monospace"
            letterSpacing="1.6"
          >
            240 × 120 MM · TRAVERTINE
          </text>
        </svg>
      )}
    </div>
  );
}

export function ProductArtwork({
  product,
  className = "",
}: ProductArtworkProps) {
  const [failed, setFailed] = useState(false);

  if (product.imageUrl && !failed) {
    return (
      <img
        src={product.imageUrl}
        alt={product.name}
        referrerPolicy="no-referrer"
        onError={() => setFailed(true)}
        className={`w-full h-full object-cover ${className}`}
      />
    );
  }

  return (
    <ArchitecturalPlate
      svgKey={product.svgKey ?? "studio-tray"}
      name={product.name}
    />
  );
}
