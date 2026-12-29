const colors: Record<string, string> = {
  Obsidian: "#17181a", Graphite: "#4a4d52", "Warm Silver": "#cbc6bd", "Brushed Brass": "#b5944f", "Aged Bronze": "#6e5434",
  "Graphite & Walnut": "linear-gradient(135deg,#4a4d52 50%,#6b4428 50%)", "Matte Sand & Oak": "linear-gradient(135deg,#d6c7ab 50%,#b08a5a 50%)",
  "Raw Silver": "#c5c8cc", "Slate Charcoal": "#3d4147", "Slate Wool": "#70757c", "Basalt Black": "#222325",
  "Anodized Silver": "#bfc3c8", "Matte Charcoal": "#33363a", "Warm Brass": "#bf9a55", "Roman Travertine": "#d8cbb5", "Smoked Slate": "#575a5e",
};
export const swatch = (name: string) => colors[name] ?? "#a3a3a3";
