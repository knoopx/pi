

import { randomUUID } from "node:crypto";
import type { AskUIResult } from "./types";
import {
  answerCallbackQuery,
  decodeOptionCallback,
  getUpdates,
  isTelegramConflict,
  noteReply,
  sendQuestion,
  type TelegramResponse,
  type TelegramUpdate,
} from "./telegram/client";
import { resolveTelegramConfig } from "./telegram/config";
import { readTelegramOffset, syncTelegramOffset } from "./telegram/state";


export type TuiSettleHandle =
  | {
      kind: "option";
      resultPromise: Promise<AskUIResult | null>;
      settleSink: { settle?: (result: AskUIResult | null) => void };
      optionLabels: string[];
    }
  | {
      kind: "freeform";
      inputPromise: Promise<string | undefined>;
      
      dismiss: () => void;
    };

interface TelegramRaceParams {
  
  chatId: number;
  signal?: AbortSignal;
  handle: TuiSettleHandle;
  questionText: string;
  header?: string;
  context?: string;
  optionDescriptions?: Array<{ label: string; description?: string }>;
  provenance?: string;
}

interface TelegramRaceOutcome {
  winner: "phone" | "tui";
  
  result: AskUIResult | null;
}

function mapInputText(text: string | undefined): AskUIResult | null {
  const trimmed = text?.trim();
  return trimmed ? { kind: "freeform", text: trimmed } : null;
}

function terminalNoteText(result: AskUIResult): string {
  const value = result.kind === "freeform" ? result.text : result.selections.join(", ");
  return `Answered in terminal: ${value}`;
}

export async function runTelegramRace(
  params: TelegramRaceParams,
): Promise<TelegramRaceOutcome> {
  const {
    chatId,
    signal,
    handle,
    questionText,
    header,
    context,
    optionDescriptions,
    provenance,
  } = params;

  const optionLabels = handle.kind === "option" ? handle.optionLabels : [];

  const questionId = randomUUID().replace(/-/g, "").slice(0, 8);

  let phoneSettled = false;
  let phoneResolveFn: (value: string | null) => void;
  const phonePromise = new Promise<string | null>((resolve) => {
    phoneResolveFn = resolve;
  });
  const settlePhone = (value: string | null): void => {
    if (phoneSettled) return;
    phoneSettled = true;
    phoneResolveFn(value);
  };

  const onAbort = () => settlePhone(null);
  if (signal) {
    if (signal.aborted) {
      settlePhone(null);
    } else {
      signal.addEventListener("abort", onAbort, { once: true });
    }
  }

  let sent = false;
  try {
    await sendQuestion(chatId, {
      questionText,
      options: optionDescriptions ?? optionLabels.map((label) => ({ label })),
      header,
      context,
      id: questionId,
      provenance,
    });
    sent = true;
  } catch {
    
    settlePhone(null);
  }

  if (sent && !phoneSettled) {
    const cfg = resolveTelegramConfig();
    if (cfg) {
      void (async () => {
        
        
        let offset = readTelegramOffset();
        try {
          const drain = await getUpdates(cfg, offset, 0);
          
          
          if (isTelegramConflict(drain)) return;
          for (const update of drain.result ?? []) {
            offset = Math.max(offset, update.update_id + 1);
          }
          syncTelegramOffset(offset);
        } catch {
          
        }

        while (!phoneSettled && !signal?.aborted) {
          let res: TelegramResponse<TelegramUpdate[]>;
          try {
            res = await getUpdates(cfg, offset, 25, signal);
          } catch {
            
            
            continue;
          }
          
          
          
          if (isTelegramConflict(res)) break;
          if (!res.ok) continue;

          for (const update of res.result ?? []) {
            offset = Math.max(offset, update.update_id + 1);

            const cb = update.callback_query;
            if (cb) {
              
              const cbChatId = cb.message?.chat?.id;
              if (cbChatId === undefined || cbChatId !== chatId) continue;

              const decoded = decodeOptionCallback(cb.data);
              if (
                decoded &&
                decoded.questionId === questionId &&
                decoded.index < optionLabels.length &&
                !phoneSettled
              ) {
                settlePhone(optionLabels[decoded.index]);
              }
              
              void answerCallbackQuery(cfg, cb.id).catch(() => {});
              continue;
            }

            const msg = update.message;
            if (!msg) continue;
            if (msg.chat?.id !== chatId) continue;
            const text = (msg.text ?? "").trim();
            if (text === "") continue;

            const lower = text.toLowerCase();
            const matchIdx = optionLabels.findIndex(
              (label) => label.toLowerCase() === lower,
            );
            if (matchIdx >= 0 && !phoneSettled) {
              settlePhone(optionLabels[matchIdx]);
              continue;
            }

            if (optionLabels.length === 0 && !phoneSettled) {
              settlePhone(text);
            }
          }
          
          if ((res.result?.length ?? 0) > 0) syncTelegramOffset(offset);
        }
      })();
    }
  }

  const tuiPromise: Promise<unknown> =
    handle.kind === "option" ? handle.resultPromise : handle.inputPromise;

  const race = await new Promise<"phone" | "tui">((resolve) => {
    let decided = false;
    phonePromise.then((answer) => {
      if (decided) return;
      if (answer === null) return; 
      decided = true;
      if (handle.kind === "option") {
        const result = optionLabels.includes(answer)
          ? { kind: "selection" as const, selections: [answer] }
          : { kind: "freeform" as const, text: answer };
        handle.settleSink.settle?.(result);
      } else {
        handle.dismiss();
      }
      resolve("phone");
    });
    tuiPromise.then(() => {
      if (decided) return;
      decided = true;
      resolve("tui");
    });
  });

  let result: AskUIResult | null;
  if (race === "phone") {
    
    const phoneAnswer = await phonePromise;
    result =
      phoneAnswer !== null
        ? optionLabels.includes(phoneAnswer)
          ? { kind: "selection", selections: [phoneAnswer] }
          : { kind: "freeform", text: phoneAnswer }
        : null;
    
    if (result !== null && sent) {
      const value = result.kind === "selection" ? result.selections.join(", ") : result.text;
      void noteReply(chatId, `\u2705 Q${questionId}: ${value}`).catch(() => {});
    }
  } else {
    const tuiValue = await tuiPromise;
    result =
      handle.kind === "option"
        ? (tuiValue as AskUIResult | null)
        : mapInputText(tuiValue as string | undefined);
    if (sent && result !== null) {
      await noteReply(chatId, terminalNoteText(result)).catch(() => {});
    }
  }

  signal?.removeEventListener("abort", onAbort);

  return { winner: race, result };
}
