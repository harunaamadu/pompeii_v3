#!/usr/bin/env bash
# Run from the project root.
set -euo pipefail
f=src/app/globals.css
[ -f "$f" ] || { echo "Run this in the project root."; exit 1; }
cp "$f" "$f.$(date +%s).bak"
node -e '
const fs = require("fs"), f = "src/app/globals.css";
let css = fs.readFileSync(f, "utf8").replace(/^@custom-variant dark .*\n?/gm, "");
css = css.replace(/(@import ["\x27]tailwindcss["\x27];)/, "$1\n@custom-variant dark (&:where(.dark, .dark *));");
if (!css.includes("html.dark {")) css += "\nhtml.dark { color-scheme: dark; }\n";
if (!/^\s*\.dark\s*\{/m.test(css)) css += "html.dark body { background: #111318; color: #F3F4F6; }\n";
fs.writeFileSync(f, css);
'
rm -rf .next
grep -n "custom-variant\|dark" "$f" | head
echo "Done. Restart: npm run dev"
