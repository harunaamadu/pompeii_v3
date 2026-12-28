"use client";

import { useSyncExternalStore } from "react";
import { useTheme } from "next-themes";

const subscribe = () => () => {};

export function FooterTheme() {
  const { resolvedTheme, setTheme } = useTheme();
  // The theme is only known in the browser.
  const mounted = useSyncExternalStore(subscribe, () => true, () => false);
  const dark = mounted && resolvedTheme === "dark";

  return (
    <button
      type="button"
      onClick={() => setTheme(dark ? "light" : "dark")}
      className="hover:text-[#141517] dark:hover:text-white cursor-pointer"
    >
      Appearance: {dark ? "Dark" : "Light"}
    </button>
  );
}