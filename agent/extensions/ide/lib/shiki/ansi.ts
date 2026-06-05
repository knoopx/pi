import type { ThemedToken } from "shiki";

const BOLD = 1;
const ITALIC = 2;
const UNDERLINE = 4;
const STRIKETHROUGH = 8;

function hexToAnsi24(
  hex: string,
  themeType: "dark" | "light",
): string {
  const clean = hex.replace("#", "").slice(0, 8).padEnd(8, "ff");
  const r = parseInt(clean.slice(0, 2), 16);
  const g = parseInt(clean.slice(2, 4), 16);
  const b = parseInt(clean.slice(4, 6), 16);
  const a = parseInt(clean.slice(6, 8), 16) / 255;
  const mix = (c: number): number =>
    themeType === "dark"
      ? Math.round(c * a)
      : Math.round(c * a + 255 * (1 - a));
  return `\x1b[38;2;${mix(r)};${mix(g)};${mix(b)}m`;
}

function tokenToAnsi(
  token: ThemedToken,
  themeFg: string,
  themeType: "dark" | "light",
): string {
  let text = token.content;
  const color = token.color || themeFg;
  if (color) text = hexToAnsi24(color, themeType) + text;
  const style = token.fontStyle ?? 0;
  if (style & BOLD) text = `\x1b[1m${text}`;
  if (style & ITALIC) text = `\x1b[3m${text}`;
  if (style & UNDERLINE) text = `\x1b[4m${text}`;
  if (style & STRIKETHROUGH) text = `\x1b[9m${text}`;
  return text;
}

export function tokensToAnsi(
  tokens: ThemedToken[][],
  themeFg: string,
  themeType: "dark" | "light",
): string {
  let output = "";
  for (const line of tokens) {
    for (const token of line) output += tokenToAnsi(token, themeFg, themeType);
    output += "\n";
  }
  return output;
}
