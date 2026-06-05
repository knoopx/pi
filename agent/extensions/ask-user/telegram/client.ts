

import { resolveTelegramConfig, type TelegramConfig } from "./config";

interface TelegramUser {
  id: number;
  first_name?: string;
  username?: string;
}

interface TelegramChat {
  id: number;
  type?: string;
}

interface TelegramMessage {
  message_id: number;
  from?: TelegramUser;
  chat: TelegramChat;
  text?: string;
}

interface TelegramCallbackQuery {
  id: string;
  from?: TelegramUser;
  message?: TelegramMessage;
  chat_instance?: string;
  data?: string;
}

export interface TelegramUpdate {
  update_id: number;
  message?: TelegramMessage;
  callback_query?: TelegramCallbackQuery;
}

export interface TelegramResponse<T> {
  ok: boolean;
  result?: T;
  description?: string;
  error_code?: number;
}

type InlineKeyboardButton = { text: string; callback_data: string };
type InlineKeyboard = InlineKeyboardButton[][];


const CALLBACK_PREFIX = "ask:";


function botApiUrl(cfg: TelegramConfig, method: string): string {
  return `https://api.telegram.org/bot${cfg.botToken}/${method}`;
}

async function call<T>(
  cfg: TelegramConfig,
  method: string,
  params: Record<string, unknown>,
  timeoutMs: number,
  signal?: AbortSignal,
): Promise<TelegramResponse<T>> {
  const signals: AbortSignal[] = [AbortSignal.timeout(timeoutMs)];
  if (signal) signals.push(signal);
  const res = await fetch(botApiUrl(cfg, method), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(params),
    
    signal: signals.length > 1 ? AbortSignal.any(signals) : signals[0],
  });
  if (!res.ok) {
    const body = await res.text();
    
    
    
    
    
    if (res.status !== 409) {
      console.warn(`[ask-user] Bot API ${method} HTTP ${res.status}: ${body.slice(0, 200)}`);
    }
    
    try {
      return JSON.parse(body) as TelegramResponse<T>;
    } catch {
      return { ok: false, description: `HTTP ${res.status}`, error_code: res.status };
    }
  }
  return (await res.json()) as TelegramResponse<T>;
}


export function isTelegramConflict(res: { ok: boolean; error_code?: number }): boolean {
  return res.ok === false && res.error_code === 409;
}

export async function getUpdates(
  cfg: TelegramConfig,
  offset: number,
  longPollSeconds: number,
  signal?: AbortSignal,
): Promise<TelegramResponse<TelegramUpdate[]>> {
  return call<TelegramUpdate[]>(
    cfg,
    "getUpdates",
    { offset, timeout: longPollSeconds, allowed_updates: ["message", "callback_query"] },
    (longPollSeconds + 15) * 1000,
    signal,
  );
}

async function sendMessage(
  cfg: TelegramConfig,
  chatId: number,
  text: string,
  options: { replyToMessageId?: number; keyboard?: InlineKeyboard } = {},
): Promise<TelegramResponse<TelegramMessage>> {
  const params: Record<string, unknown> = { chat_id: chatId, text };
  if (options.replyToMessageId !== undefined) params.reply_to_message_id = options.replyToMessageId;
  if (options.keyboard && options.keyboard.length > 0) {
    params.reply_markup = { inline_keyboard: options.keyboard };
  }
  return call<TelegramMessage>(cfg, "sendMessage", params, 30_000);
}

export async function answerCallbackQuery(
  cfg: TelegramConfig,
  queryId: string,
  text?: string,
): Promise<TelegramResponse<boolean>> {
  const params: Record<string, unknown> = { callback_query_id: queryId };
  if (text) params.text = text;
  return call<boolean>(cfg, "answerCallbackQuery", params, 10_000);
}

function encodeOptionCallback(
  questionId: string,
  index: number,
): string {
  return `${CALLBACK_PREFIX}${questionId}:${index}`;
}

const ASK_CALLBACK_RE = /^ask:([a-f0-9]{8}):\d+$/;

export function decodeOptionCallback(
  payload: string | undefined,
): { questionId: string; index: number } | null {
  if (typeof payload !== "string") return null;
  const match = ASK_CALLBACK_RE.exec(payload);
  if (match === null) return null;
  const questionId = match[1];
  const index = Number(payload.slice(9 + 8 + 1)); 
  if (!Number.isSafeInteger(index) || index < 0) return null;
  return { questionId, index };
}

interface SendQuestionPayload {
  id?: string;
  questionText: string;
  options: Array<{ label: string; description?: string }>;
  provenance?: string;
  header?: string;
  context?: string;
}


export async function sendQuestion(
  chatId: number,
  payload: SendQuestionPayload,
): Promise<number> {
  const cfg = resolveTelegramConfig();
  if (!cfg) throw new Error("telegram is not configured (no credentials)");

  const { questionText, options, id, provenance, header, context } = payload;

  const idRef = id ? `Q${id}` : "";
  const provenancePart = provenance ? ` ${provenance}` : "";
  const headerLine = idRef ? `[ask-user ${idRef}]${provenancePart}` : undefined;

  const keyboard: InlineKeyboard = options.map((_option, i) => [
    { text: options[i].label, callback_data: encodeOptionCallback(id ?? "", i) },
  ]);

  const parts: string[] = [];
  if (headerLine) parts.push(headerLine);
  if (context) parts.push(context);
  if (header) parts.push(header);
  parts.push(questionText);

  if (options.length > 0 && options.some((o) => o.description)) {
    const legend = options
      .map((option, i) => {
        const desc = option.description ? ` — ${option.description}` : "";
        return `${i + 1}. ${option.label}${desc}`;
      })
      .join("\n");
    parts.push(legend);
  }

  const n = options.length;
  const replyHint = n > 0 ? `Reply 1..${n}, or type a reply` : "Type a reply";
  parts.push(replyHint);

  let res: TelegramResponse<TelegramMessage>;
  try {
    res = await sendMessage(cfg, chatId, parts.join("\n\n"), {
      keyboard: keyboard.length > 0 ? keyboard : undefined,
    });
  } catch (err) {
    throw new Error(
      `Telegram sendMessage failed: ${err instanceof Error ? err.message : String(err)}`,
    );
  }
  const result = res.result;
  if (!res.ok || result?.message_id === undefined) {
    throw new Error(
      `Telegram sendMessage rejected: ${res.description ?? `error_code ${res.error_code ?? "?"}`}`,
    );
  }
  return result.message_id;
}


export async function noteReply(chatId: number, text: string): Promise<void> {
  const cfg = resolveTelegramConfig();
  if (!cfg) return;
  try {
    await sendMessage(cfg, chatId, text);
  } catch {
    
  }
}


