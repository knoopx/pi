

import { readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

export interface TelegramConfig {
  botToken: string;
  allowedChatIds: number[];
  enabled: boolean;
}

interface TelegramConfigured {
  ok: boolean;
  reason?: string;
  chatId?: number;
}

interface AuthTelegram {
  botToken?: unknown;
  allowedChatIds?: unknown;
}

interface AskUserTelegramSettings {
  enabled?: unknown;
}

function agentDir(): string {
  return join(homedir(), ".pi", "agent");
}

function readJson<T>(path: string): T | null {
  try {
    return JSON.parse(readFileSync(path, "utf-8")) as T;
  } catch {
    return null;
  }
}

export function resolveTelegramConfig(): TelegramConfig | null {
  const auth = readJson<{ telegram?: AuthTelegram }>(join(agentDir(), "auth.json"));
  const tg = auth?.telegram;
  const botToken =
    typeof tg?.botToken === "string" && tg.botToken !== "" ? tg.botToken : undefined;
  if (!botToken) return null;

  
  
  const rawIds = Array.isArray(tg?.allowedChatIds) ? (tg!.allowedChatIds as unknown[]) : [];
  const allowedChatIds: number[] = [];
  for (const id of rawIds) {
    const n =
      typeof id === "number" ? id : typeof id === "string" ? Number(id) : NaN;
    if (Number.isFinite(n)) allowedChatIds.push(n);
  }
  const settings = readJson<{ askUser?: { telegram?: AskUserTelegramSettings } }>(
    join(agentDir(), "settings.json"),
  );
  const tgSettings = settings?.askUser?.telegram;
  const enabled = typeof tgSettings?.enabled === "boolean" ? tgSettings.enabled : true;

  return { botToken, allowedChatIds, enabled };
}

export function isTelegramConfigured(): TelegramConfigured {
  const cfg = resolveTelegramConfig();
  if (!cfg) {
    return {
      ok: false,
      reason: "telegram credentials not found (auth.json telegram.botToken missing)",
    };
  }
  if (!cfg.enabled) {
    return {
      ok: false,
      reason: "telegram channel disabled (settings askUser.telegram.enabled=false)",
    };
  }
  const chatId = cfg.allowedChatIds[0];
  if (chatId === undefined) {
    return {
      ok: false,
      reason: "no allowed chat id (auth.json telegram.allowedChatIds is empty)",
    };
  }
  return { ok: true, chatId };
}
