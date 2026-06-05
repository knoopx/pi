

import type {
  AgentToolUpdateCallback,
  ExtensionAPI,
  ExtensionContext,
  Theme,
} from "@earendil-works/pi-coding-agent";
import type {
  KeybindingsManager,
  TUI,
} from "@earendil-works/pi-tui";
import { AskComponent, createFreeformResponse } from "./index";
import { isTelegramConfigured } from "./telegram/config";
import { runTelegramRace, type TuiSettleHandle } from "./telegram-ask";
import type {
  AskSingleSelectLayout,
  AskUIResult,
  AskUserAnswer,
  AskUserDetails,
  NormalizedQuestion,
  QuestionOption,
  ResolvedAskShortcuts,
} from "./types";

function buildProvenance(): string {
  const sessionId = process.env.PI_SESSION_ID?.slice(0, 8);
  return sessionId ? `pi · session ${sessionId}` : "pi";
}


async function raceTelegram(
  question: NormalizedQuestion,
  chatId: number,
  signal: AbortSignal | undefined,
  handle: TuiSettleHandle,
) {
  return runTelegramRace({
    chatId,
    signal,
    handle,
    questionText: question.question,
    header: question.header,
    context: question.context,
    optionDescriptions: question.options.map((o) => ({
      label: o.title,
      description: o.description,
    })),
    provenance: buildProvenance(),
  });
}

function formatOptionsForMessage(options: QuestionOption[]): string {
  return options
    .map(
      (option, index) => `${index + 1}. ${option.title} — ${option.description}`,
    )
    .join("\n");
}

export function buildPlainTextPrompt(questions: NormalizedQuestion[]): string {
  const blocks = questions.map((question, index) => {
    const lines = [`${index + 1}. [${question.id}] ${question.question}`];
    if (question.header) lines.push(question.header);
    if (question.options.length > 0) {
      lines.push("Options:");
      lines.push(formatOptionsForMessage(question.options));
    } else {
      lines.push("(freeform answer)");
    }
    return lines.join("\n");
  });
  return `Ask requires interactive mode. Please answer:\n\n${blocks.join("\n\n")}`;
}

function toAnswer(
  question: NormalizedQuestion,
  result: AskUIResult,
): AskUserAnswer {
  if (result.kind === "freeform") {
    return { id: question.id, selected: [], custom: result.text };
  }
  const answer: AskUserAnswer = {
    id: question.id,
    selected: result.selections,
  };
  if (result.comment !== undefined) answer.custom = result.comment;
  return answer;
}


function takeResult(
  question: NormalizedQuestion,
  result: AskUIResult | null,
  answers: AskUserAnswer[],
  pi: ExtensionAPI,
): boolean {
  if (result === null) return false;
  const answer = toAnswer(question, result);
  answers.push(answer);
  pi.events.emit("ask:answered", { question, answer });
  return true;
}

function buildCustomFactory(
  question: NormalizedQuestion,
  signal: AbortSignal | undefined,
  shortcuts: ResolvedAskShortcuts,
  singleSelectLayout: AskSingleSelectLayout,
  allowComment: boolean,
  settleSink?: { settle?: (result: AskUIResult | null) => void },
): (
  tui: TUI,
  theme: Theme,
  keybindings: KeybindingsManager,
  done: (result: AskUIResult | null) => void,
) => AskComponent {
  return (tui, theme, keybindings, done) => {
    
    
    let settled = false;
    const onAbort = () => {
      if (settled) return;
      settled = true;
      done(null);
    };
    const settle = (result: AskUIResult | null) => {
      if (settled) return;
      settled = true;
      signal?.removeEventListener("abort", onAbort);
      done(result);
    };
    if (signal) signal.addEventListener("abort", onAbort, { once: true });
    
    
    
    
    if (settleSink) settleSink.settle = settle;

    return new AskComponent(
      question.question,
      question.header,
      question.options,
      question.allowMultiple,
      true, 
      allowComment,
      singleSelectLayout,
      tui,
      theme,
      keybindings,
      shortcuts,
      settle,
    );
  };
}

export async function askAllQuestions(
  pi: ExtensionAPI,
  ctx: ExtensionContext,
  signal: AbortSignal | undefined,
  questions: NormalizedQuestion[],
  shortcuts: ResolvedAskShortcuts,
  singleSelectLayout: AskSingleSelectLayout,
  allowComment: boolean,
  onUpdate: AgentToolUpdateCallback<AskUserDetails> | undefined,
): Promise<{ answers: AskUserAnswer[]; cancelled: boolean }> {
  const answers: AskUserAnswer[] = [];
  let cancelled = false;

  
  
  
  
  
  const tg = isTelegramConfigured();
  const tgOk = tg.ok && tg.chatId !== undefined;
  const tgChatId = tg.chatId;

  for (const [index, question] of questions.entries()) {
    if (signal?.aborted) {
      cancelled = true;
      break;
    }

    onUpdate?.({
      content: [
        {
          type: "text",
          text: `Waiting for answer to question ${index + 1}/${questions.length}...`,
        },
      ],
      details: { answers, cancelled: false },
    });

    if (question.options.length === 0) {
      
      
      
      const prompt = question.header
        ? `${question.header}\n\n${question.question}`
        : question.question;
      pi.events.emit("herdr:blocked", {
        active: true,
        label: "Waiting for user response",
      });
      
      
      
      const inputAbort = new AbortController();
      const inputSignal = signal
        ? AbortSignal.any([signal, inputAbort.signal])
        : inputAbort.signal;
      const inputPromise = ctx.ui.input(prompt, "Type your answer...", {
        signal: inputSignal,
      });
      let result: AskUIResult | null;
      try {
        if (tgOk) {
          const handle: TuiSettleHandle = {
            kind: "freeform",
            inputPromise,
            dismiss: () => inputAbort.abort(),
          };
          const race = await raceTelegram(
            question,
            tgChatId!,
            signal,
            handle,
          );
          result = race.result;
        } else {
          const raw = await inputPromise;
          result = createFreeformResponse(raw);
        }
      } finally {
        pi.events.emit("herdr:blocked", { active: false });
      }

      
      if (!takeResult(question, result, answers, pi)) {
        cancelled = true;
        break;
      }
      continue;
    }

    pi.events.emit("herdr:blocked", {
      active: true,
      label: "Waiting for user response",
    });
    
    
    const settleSink: { settle?: (result: AskUIResult | null) => void } = {};
    let result: AskUIResult | null | undefined;
    try {
      const tuiPromise = ctx.ui.custom<AskUIResult | null>(
        buildCustomFactory(
          question,
          signal,
          shortcuts,
          singleSelectLayout,
          allowComment,
          settleSink,
        ),
      );
      if (tgOk) {
        
        
        
        const handle: TuiSettleHandle = {
          kind: "option",
          resultPromise: tuiPromise,
          settleSink,
          optionLabels: question.options.map((option) => option.title),
        };
        const race = await raceTelegram(
          question,
          tgChatId!,
          signal,
          handle,
        );
        result = race.result;
      } else {
        result = await tuiPromise;
      }
    } finally {
      pi.events.emit("herdr:blocked", { active: false });
    }

    if (result === undefined) {
      
      
      throw new Error(buildPlainTextPrompt(questions.slice(index)));
    }

    
    if (!takeResult(question, result, answers, pi)) {
      cancelled = true;
      break;
    }
  }

  return { answers, cancelled };
}
