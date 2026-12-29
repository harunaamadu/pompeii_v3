"use client";
import { useState } from "react";
import Image from "next/image";
import { Badge } from "../ui/badge";

export function ProductGallery({
  images,
  name,
  discount,
}: {
  images: string[];
  name: string;
  discount: number;
}) {
  const [active, setActive] = useState(0);
  return (
    <div className="space-y-3">
      <div className="relative aspect-4/5 overflow-hidden rounded-lg bg-muted">
        {images[active] && (
          <Image
            src={images[active]}
            alt={name}
            fill
            loading="eager"
            fetchPriority="high"
            sizes="(min-width: 768px) 50vw, 100vw"
            className="object-cover"
          />
        )}
        {discount > 0 && (
          <Badge className="absolute left-4 top-4 rounded bg-emerald-600 text-xs font-bold text-white">
            -{discount}%
          </Badge>
        )}
      </div>
      {images.length > 1 && (
        <div className="grid grid-cols-4 gap-3">
          {images.map((src, i) => (
            <button
              key={src}
              type="button"
              onClick={() => setActive(i)}
              aria-label={`Show image ${i + 1}`}
              aria-pressed={i === active}
              className={`relative aspect-3/4 overflow-hidden rounded-md border-2 bg-muted ${i === active ? "border-foreground" : "border-transparent"}`}
            >
              <Image
                src={src}
                alt=""
                fill
                sizes="160px"
                className="object-cover"
              />
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
