import { appendFileSync } from "node:fs";
import {
  getSingletonHighlighter,
  type BundledLanguage,
  type BundledTheme,
} from "shiki";
import { createLRUCache } from "../lru-cache";
import { tokensToAnsi } from "./ansi";
import { THEME, MAX_HL_CHARS, CACHE_LIMIT, type ShikiTheme } from "./constants";
import { normalizeShikiContrast } from "./contrast";
import { getLanguageRegistrations } from "./langs";
import { resolveShikiTheme } from "./pi-theme";

void getSingletonHighlighter().catch(() => {});

const SHIKI_ERROR_LOG = "/tmp/ide-shiki-error.log";
let shikiErrorLogCount = 0;
export function logShikiError(context: string, error: unknown): void {
  if (shikiErrorLogCount >= 20) return;
  shikiErrorLogCount += 1;
  try {
    appendFileSync(
      SHIKI_ERROR_LOG,
      `${new Date().toISOString()} [${context}] ${
        error instanceof Error ? (error.stack ?? error.message) : String(error)
      }\n`,
    );
  } catch {
    // logging must never break rendering
  }
}

function shouldHighlight(
  code: string,
  language: BundledLanguage | undefined,
): language is BundledLanguage {
  return !!(language && code.length <= MAX_HL_CHARS);
}

function cacheKey(language: string, code: string): string {
  return `${THEME}\0${language}\0${code}`;
}

function processAnsiOutput(ansi: string): string[] {
  return (ansi.endsWith("\n") ? ansi.slice(0, -1) : ansi).split("\n");
}

export async function highlightToAnsi(
  code: string,
  language: BundledLanguage,
  theme: ShikiTheme,
): Promise<string> {
  const shiki = await getSingletonHighlighter();
  await shiki.loadTheme(await resolveShikiTheme(theme));
  const registrations = getLanguageRegistrations(language);
  if (registrations) await shiki.loadLanguage(...registrations);
  else await shiki.loadLanguage(language);
  const tokens = shiki.codeToTokensBase(code, {
    lang: language,
    theme: theme as BundledTheme,
  });
  const themeReg = shiki.getTheme(theme);
  return tokensToAnsi(tokens, themeReg.fg, themeReg.type);
}

async function doHighlight(
  code: string,
  language: BundledLanguage,
  mutedColor: string,
): Promise<string[]> {
  const ansi = normalizeShikiContrast(
    await highlightToAnsi(code, language, THEME),
    mutedColor,
  );
  return processAnsiOutput(ansi);
}

const _cache = createLRUCache<string, string[]>(CACHE_LIMIT);

export async function highlightCode(
  code: string,
  language: BundledLanguage | undefined,
  mutedColor = "\x1b[38;2;187;187;187m",
): Promise<string[]> {
  if (!code) return [""];
  if (!shouldHighlight(code, language)) return code.split("\n");
  const k = cacheKey(language, code);
  const cached = getCachedHighlight(k);
  if (cached) return cached;
  return highlightAndCache(code, language, mutedColor, k);
}

function getCachedHighlight(key: string): string[] | null {
  const hit = _cache.get(key);
  if (!hit) return null;
  return _cache.touch(key, hit);
}

async function highlightAndCache(
  code: string,
  language: BundledLanguage,
  mutedColor: string,
  key: string,
): Promise<string[]> {
  try {
    const out = await doHighlight(code, language, mutedColor);
    return _cache.touch(key, out);
  } catch (error) {
    logShikiError(`highlight:${language}`, error);
    return code.split("\n");
  }
}
