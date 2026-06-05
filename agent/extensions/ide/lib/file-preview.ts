import type { Theme } from "@earendil-works/pi-coding-agent";
import { highlightCode } from "./shiki/highlight";
import { lang } from "./language";
import { readFile } from "node:fs/promises";

export function loadFilePreviewWithShiki(
  filePath: string,
  content: string,
  theme: Theme,
): Promise<string[]> {
  try {
    const mutedColor = theme.getFgAnsi("muted");
    const language = lang(filePath);
    return highlightCode(content, language, mutedColor);
  } catch {
    return Promise.resolve(content.split("\n"));
  }
}

export async function loadPreviewFromPath(
  filePath: string,
  theme: Theme,
): Promise<string[]> {
  try {
    const content = await readFile(filePath, "utf8");
    return loadFilePreviewWithShiki(filePath, content, theme);
  } catch {
    return [];
  }
}
