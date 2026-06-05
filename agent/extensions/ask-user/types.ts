export interface QuestionOption {
  title: string;
  description: string;
}

export interface AnnotatedRow {
  line: string;
  selected: boolean;
}

export interface RenderSingleSelectRowsParams {
  options: QuestionOption[];
  selectedIndex: number;
  width: number;
  allowFreeform: boolean;
  allowComment?: boolean;
  commentEnabled?: boolean;
  maxRows?: number;
  hideDescriptions?: boolean;
}

export interface ItemBlock {
  itemIndex: number;
  lines: string[];
}

export type ListItem =
  | { type: "option"; option: QuestionOption }
  | { type: "comment-toggle"; option: { title: string } }
  | { type: "freeform"; option: { title: string } };

export type AskSingleSelectLayout = "auto" | "list";


interface AskUserQuestionParam {
  id: string;
  question: string;
  header: string;
  context: string;
  options: Array<{ label: string; description: string }>;
  allowMultiple: boolean;
}

export interface AskUserParams {
  questions: AskUserQuestionParam[];
}


export interface AskUserAnswer {
  id: string;
  
  selected: string[];
  
  custom?: string;
}


export interface AskUserDetails {
  answers: AskUserAnswer[];
  cancelled: boolean;
}

export type AskResponse =
  | {
      kind: "selection";
      selections: string[];
      comment?: string;
    }
  | {
      kind: "freeform";
      text: string;
    };

export type AskUIResult = AskResponse;

export interface NormalizedQuestion {
  id: string;
  question: string;
  header: string;
  context: string;
  options: QuestionOption[];
  allowMultiple: boolean;
}

export type ResolvedShortcut =
  | { disabled: false; spec: string; matches: (data: string) => boolean }
  | { disabled: true; spec: null; matches: (data: string) => false };

export interface ResolvedAskShortcuts {
  commentToggle: ResolvedShortcut;
}

export type AskMode = "select" | "freeform" | "comment";
