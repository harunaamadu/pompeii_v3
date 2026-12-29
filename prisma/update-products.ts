import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";

// Feature bullets taken from each product's own description.
const features: Record<string, string[]> = {
  "obsidian-nc1": [
    "CNC-milled anodized aluminum",
    "Adaptive noise cancellation",
    "42-hour battery",
  ],
  "alabaster-dome-lamp": [
    "Hand-finished translucent alabaster shade",
    "Bent brushed brass stem",
    "Stepless warm dimming",
  ],
  "vesuvio-espresso-mk2": [
    "PID temperature control",
    "Matte graphite steel housing",
    "Walnut portafilter trim",
  ],
  "strata-75-keyboard": [
    "Gasket-mounted 75% layout",
    "Bead-blasted aluminum body",
    "Tactile stone PBT caps",
  ],
  "solis-wool-speaker": [
    "Omnidirectional sound",
    "Acoustic slate wool wrap",
    "Machined rotary volume ring",
  ],
  "datum-usb-dock": [
    "Single-cable Thunderbolt connection",
    "96W host charging",
    "Dual 4K display output",
    "SD 4.0 card access",
  ],
  "monolith-headphone-stand": [
    "Weighted machined base",
    "Soft silicone cradle",
  ],
  "travertine-desk-tray": [
    "Natural unfilled travertine",
    "For watches, keys and small items",
  ],
};

async function main() {
  const db = new PrismaClient({
    adapter: new PrismaPg({ connectionString: process.env.DATABASE_URL! }),
  });
  // Only features are written, so your prices and stock stay as they are.
  for (const [id, list] of Object.entries(features)) {
    const { count } = await db.product.updateMany({
      where: { id },
      data: { features: list },
    });
    console.log(`${id}: ${count ? "updated" : "not found"}`);
  }
  await db.$disconnect();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
