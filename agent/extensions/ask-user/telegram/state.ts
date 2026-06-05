/**
 * All pi instances share the Bot API getUpdates offset, so they share their
 * poll position instead of each independently polling the same bot
 * (which yields HTTP 409).
 */
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";

const TELEGRAM_STATE_PATH = join(
  homedir(),
  ".local",
  "state",
  "pi",
  "telegram.json",
);

export function readTelegramOffset(path: string = TELEGRAM_STATE_PATH): number {
  try {
    const s = JSON.parse(readFileSync(path, "utf-8")) as { offset?: unknown };
    return typeof s.offset === "number" && Number.isFinite(s.offset) ? s.offset : 0;
  } catch {
    return 0;
  }
}

/** Persist the MAX of the current and new offset (offsets only advance); best-effort. */
export function syncTelegramOffset(
  newOffset: number,
  path: string = TELEGRAM_STATE_PATH,
): void {
  try {
    const offset = Math.max(readTelegramOffset(path), newOffset);
    mkdirSync(dirname(path), { recursive: true });
    writeFileSync(path, JSON.stringify({ offset }, null, 2) + "\n", "utf-8");
  } catch {
    // best-effort: ignore a failed offset sync.
  }
}
