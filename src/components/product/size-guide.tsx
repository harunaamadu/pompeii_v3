"use client";
import { Ruler, X } from "lucide-react";
import { Dialog } from "radix-ui";

export function SizeGuide({ name, dimensions }: { name: string; dimensions: string }) {
  return (
    <Dialog.Root>
      <Dialog.Trigger className="flex items-center gap-2 text-sm font-medium hover:text-primary"><Ruler className="size-4" />Size guide</Dialog.Trigger>
      <Dialog.Portal>
        <Dialog.Overlay className="fixed inset-0 z-50 bg-black/50" />
        <Dialog.Content className="fixed left-1/2 top-1/2 z-50 w-[min(90vw,26rem)] -translate-x-1/2 -translate-y-1/2 space-y-3 rounded-lg border bg-background p-6">
          <Dialog.Title className="pr-8 text-lg font-bold">{name}</Dialog.Title>
          <Dialog.Description className="text-sm text-muted-foreground">Dimensions and weight. This item comes in one size.</Dialog.Description>
          <p className="font-medium">{dimensions}</p>
          <Dialog.Close aria-label="Close" className="absolute right-4 top-4"><X className="size-4" /></Dialog.Close>
        </Dialog.Content>
      </Dialog.Portal>
    </Dialog.Root>
  );
}
