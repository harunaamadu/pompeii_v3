"use client";
import { useEffect, useState } from "react";
import { Tabs } from "radix-ui";

export function ProductTabs({ tabs }: { tabs: { id: string; label: string; content: React.ReactNode }[] }) {
  const [value, setValue] = useState(tabs[0]?.id);
  useEffect(() => {
    const open = () => {
      if (location.hash === "#questions") setValue("questions");
    };
    open();
    window.addEventListener("hashchange", open);
    return () => window.removeEventListener("hashchange", open);
  }, []);
  return (
    <Tabs.Root id="questions" value={value} onValueChange={setValue} className="grid gap-6 md:grid-cols-[200px_1fr] md:gap-10">
      <Tabs.List className="flex gap-6 overflow-x-auto border-b md:flex-col md:gap-4 md:border-0">
        {tabs.map((t) => (
          <Tabs.Trigger key={t.id} value={t.id}
            className="shrink-0 border-b-2 border-transparent pb-2 text-left font-semibold text-muted-foreground data-[state=active]:border-foreground data-[state=active]:text-foreground md:self-start">
            {t.label}
          </Tabs.Trigger>
        ))}
      </Tabs.List>
      {tabs.map((t) => <Tabs.Content key={t.id} value={t.id} className="min-w-0">{t.content}</Tabs.Content>)}
    </Tabs.Root>
  );
}
