/**
 * Runtime deps on index.ts and question-flow.ts are call-time only (no
 * top-level references), so the index<->execute cycle is safe.
 */

import type {
  AgentToolResult,
  AgentToolUpdateCallback,
  ExtensionAPI,
  ExtensionContext,
} from "@earendil-works/pi-coding-agent";
import { DEFAULT_COMMENT_TOGGLE_KEY } from "./constants";
import { parseBooleanPreference, resolveShortcut } from "./index";
import { askAllQuestions, buildPlainTextPrompt } from "./question-flow";
import type {
  AskSingleSelectLayout,
  AskUserAnswer,
  AskUserDetails,
  AskUserParams,
  NormalizedQuestion,
  ResolvedAskShortcuts,
} from "./types";

/** Trim only: the TypeBox schema already validated the shape. */
function normalizeQuestions(params: AskUserParams): NormalizedQuestion[] {
  return params.questions.map((question) => ({
    id: question.id.trim(),
    question: question.question.trim(),
    header: question.header.trim(),
    context: question.context.trim(),
    options: question.options.map((option) => ({
      title: option.label.trim(),
      description: option.description.trim(),
    })),
    allowMultiple: question.allowMultiple,
  }));
}

/** Reject duplicate question text: duplicates would be indistinguishable. */
function assertUniqueQuestions(normalized: NormalizedQuestion[]): void {
  const seenQuestionText = new Map<string, string[]>();
  for (const question of normalized) {
    const text = question.question.trim();
    const ids = seenQuestionText.get(text) ?? [];
    ids.push(question.id);
    seenQuestionText.set(text, ids);
  }
  for (const [text, ids] of seenQuestionText) {
    if (ids.length > 1) {
      throw new Error(
        `Duplicate question text "${text}" is shared by ${ids.length} questions (${ids.join(", ")}). ` +
          `Each question must have unique text; give the duplicated questions distinct question strings. ` +
          `Call ask-user again with corrected question text.`,
      );
    }
  }
}

/** Reject duplicate option labels within a question: indistinguishable. */
function assertUniqueOptionLabels(normalized: NormalizedQuestion[]): void {
  for (const question of normalized) {
    const seenLabels = new Map<string, number>();
    for (const option of question.options) {
      seenLabels.set(option.title, (seenLabels.get(option.title) ?? 0) + 1);
    }
    for (const [label, count] of seenLabels) {
      if (count > 1) {
        throw new Error(
          `Duplicate option label "${label}" is used ${count} times in question "${question.id}". ` +
            `Each option label must be unique within a question; give the duplicated options distinct labels. ` +
            `Call ask-user again with corrected options.`,
        );
      }
    }
  }
}

function resolveEnvConfig(): {
  singleSelectLayout: AskSingleSelectLayout;
  allowComment: boolean;
  shortcuts: ResolvedAskShortcuts;
} {
  const envSingleSelectLayout =
    process.env.PI_ASK_USER_SINGLE_SELECT_LAYOUT?.trim().toLowerCase();
  const singleSelectLayout: AskSingleSelectLayout =
    envSingleSelectLayout === "list" ? "list" : "auto";
  const allowComment =
    parseBooleanPreference(process.env.PI_ASK_USER_ALLOW_COMMENT) ?? false;
  const shortcuts: ResolvedAskShortcuts = {
    // The comment-toggle key stays an internal keybinding (env-
    // configurable), not an exposed parameter.
    commentToggle: resolveShortcut(
      undefined,
      process.env.PI_ASK_USER_COMMENT_TOGGLE_KEY,
      DEFAULT_COMMENT_TOGGLE_KEY,
    ),
  };
  return { singleSelectLayout, allowComment, shortcuts };
}

function buildToolResult(
  answers: AskUserAnswer[],
  cancelled: boolean,
): AgentToolResult<AskUserDetails> {
  if (cancelled) {
    return {
      content: [
        {
          type: "text",
          text: JSON.stringify({ answers, cancelled: true }),
        },
      ],
      details: { answers, cancelled: true },
    };
  }
  return {
    content: [{ type: "text", text: JSON.stringify({ answers }) }],
    details: { answers, cancelled: false },
  };
}

export async function executeAskUser(
  pi: ExtensionAPI,
  ctx: ExtensionContext,
  signal: AbortSignal | undefined,
  params: AskUserParams,
  onUpdate: AgentToolUpdateCallback<AskUserDetails> | undefined,
): Promise<AgentToolResult<AskUserDetails>> {
  const normalized = normalizeQuestions(params);

  assertUniqueQuestions(normalized);
  assertUniqueOptionLabels(normalized);

  // Non-interactive session (mode !== "tui", or no custom-component
  // support at runtime): throw an Error carrying the questions and
  // options as plain text so the model can present them inline.
  // pi 0.84.1 derives isError: true from the thrown error.
  if (ctx.mode !== "tui" || !ctx.hasUI || !ctx.ui || !ctx.ui.custom) {
    throw new Error(buildPlainTextPrompt(normalized));
  }

  const { singleSelectLayout, allowComment, shortcuts } = resolveEnvConfig();
  const { answers, cancelled } = await askAllQuestions(
    pi,
    ctx,
    signal,
    normalized,
    shortcuts,
    singleSelectLayout,
    allowComment,
    onUpdate,
  );

  if (cancelled) {
    pi.events.emit("ask:cancelled", { answers, cancelled: true });
  }
  return buildToolResult(answers, cancelled);
}
