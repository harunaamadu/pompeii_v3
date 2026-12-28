import type { Metadata } from "next";

export const metadata: Metadata = {
  title: { default: "Pompeii", template: "%s | Pompeii" },
  description: "Objects for desk, kitchen and listening room.",
};

export default function StorefrontLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return <>{children}</>;
}
