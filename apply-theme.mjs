// Run from the project root: node apply-theme.mjs   (add --dry to preview)
import fs from "node:fs";
import path from "node:path";

const dry = process.argv.includes("--dry");
const COLOR = /^((?:[\w-]+:)*)(bg|text|border(?:-[tblrxy])?)-(\[#([0-9a-fA-F]{6})\]|white|black)(\/\d+)?$/;
const AMBER = /^((?:[\w-]+:)*)(bg|text|border(?:-[tblrxy])?|ring|fill|stroke|outline|from|via|to|decoration|accent|shadow)-amber-(\d+)(\/\d+)?$/;

const brightness = (c, hex) => {
  if (c === "white") return 255;
  if (c === "black") return 0;
  const [r, g, b] = [0, 2, 4].map((i) => parseInt(hex.slice(i, i + 2), 16));
  return 0.299 * r + 0.587 * g + 0.114 * b;
};

function token(prop, light) {
  if (prop.startsWith("border")) return "border";
  if (prop === "bg") return light > 250 ? "card" : light > 200 ? "muted" : light < 60 ? "primary" : null;
  return light < 60 ? "foreground" : light < 180 ? "muted-foreground" : null;
}

function convert(chunk) {
  const parts = chunk.split(/(\s+)/);
  // Light/dark pairs, keyed by variant and property, e.g. "hover:|bg".
  const darkKeys = new Set();
  for (const p of parts) {
    const m = p.replace("dark:", "").match(COLOR);
    if (p.includes("dark:") && m) darkKeys.add(`${m[1]}|${m[2]}`);
  }
  const replaced = new Set();
  const out = parts.map((p) => {
    if (p.includes("dark:")) return p;
    const amber = p.match(AMBER);
    if (amber) {
      const [, variant, prop, shade, opacity = ""] = amber;
      replaced.add(`${variant}|${prop}`);
      const tint = prop === "bg" && +shade <= 100 ? "/10" : variant.includes("hover:") && prop === "bg" ? "/90" : "";
      return `${variant}${prop}-primary${opacity || tint}`;
    }
    const m = p.match(COLOR);
    if (!m || !darkKeys.has(`${m[1]}|${m[2]}`)) return p; // single-mode colours stay
    const name = token(m[2], brightness(m[3], m[4]));
    if (!name) return p;
    replaced.add(`${m[1]}|${m[2]}`);
    return `${m[1]}${m[2]}-${name}${m[5] ?? ""}`;
  });
  // A token already adapts to dark mode, so drop the matching dark: class.
  const kept = out.map((p) => {
    if (!p.includes("dark:")) return p;
    const bare = p.replace("dark:", "");
    const m = bare.match(COLOR) ?? bare.match(AMBER);
    return m && replaced.has(`${m[1]}|${m[2]}`) ? "" : p;
  });
  let result = kept.join("").replace(/ {2,}/g, " ");
  if (/(^|\s)bg-primary(\s|$)/.test(result)) result = result.replace(/(^|\s)text-white(?=\s|$)/, "$1text-primary-foreground");
  return result;
}

const walk = (dir) =>
  fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) =>
    e.isDirectory() ? walk(path.join(dir, e.name)) : e.name.endsWith(".tsx") ? [path.join(dir, e.name)] : [],
  );

let count = 0;
for (const file of [...walk("src/components"), ...walk("src/app")]) {
  if (file.includes(path.join("components", "ui"))) continue;
  const before = fs.readFileSync(file, "utf8");
  // Only quoted strings and template text are touched, including strings nested in ${...}.
  const swap = (source) =>
    source.replace(/(["'`])((?:(?!\1)[^\\\n]|\n)*?)\1/g, (all, q, body) => {
      const inner = q === "`" ? swap(body) : body;
      return q + (/-amber-|dark:/.test(inner) ? convert(inner) : inner) + q;
    });
  // Final sweep for any amber class the pass above missed.
  const after = swap(before)
    .replace(/ ?dark:(?:[\w-]+:)*(?:bg|text|border|fill|ring)-amber-\d+(?:\/\d+)?/g, "")
    .replace(/\b(bg|text|border|ring|fill|stroke|outline)-amber-\d+/g, "$1-primary")
    .replace(/hover:bg-primary(?![\/\w-])/g, "hover:bg-primary/90");
  if (after === before) continue;
  count++;
  console.log(file);
  if (dry) continue;
  const backup = path.join(".theme-backup", file);
  fs.mkdirSync(path.dirname(backup), { recursive: true });
  if (!fs.existsSync(backup)) fs.copyFileSync(file, backup);
  fs.writeFileSync(file, after);
}
console.log(`${count} file(s) ${dry ? "would change" : "updated; originals are in .theme-backup/"}`);
