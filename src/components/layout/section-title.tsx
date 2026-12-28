import { ArrowRight } from "lucide-react";
import Link from "next/link";

import { cn } from "@/lib/utils";

type SectionTitleProps = {
  title: string;
  subtitle?: string;
  link?: {
    href: string;
    label: string;
  };
  className?: string;
};

export function SectionTitle({
  title,
  subtitle,
  link,
  className,
}: SectionTitleProps) {
  return (
    <div className={cn("mb-5 flex items-center justify-between gap-4", className, subtitle && "items-end")}>
      <div className="min-w-0 space-y-1">
        <h2 className="font-display text-lg font-bold">{title}</h2>

        {subtitle && (
          <p className="text-sm font-medium text-muted-foreground">
            {subtitle}
          </p>
        )}
      </div>

      {link && (
        <Link
          href={link.href}
          className="inline-flex shrink-0 items-center gap-2 text-xs font-medium transition-colors hover:text-primary"
        >
          {link.label}
          <ArrowRight className="size-3.5" aria-hidden="true" />
        </Link>
      )}
    </div>
  );
}
