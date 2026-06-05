import { Key } from "@earendil-works/pi-tui";

export const BOX_BORDER_LEFT = "│ ";
export const BOX_BORDER_RIGHT = " │";
export const BOX_BORDER_OVERHEAD =
  BOX_BORDER_LEFT.length + BOX_BORDER_RIGHT.length;

export const ASK_MAX_HEIGHT_RATIO = 0.85;
export const ASK_MIN_RENDER_LINES = 8;
export const SINGLE_SELECT_SPLIT_PANE_MIN_WIDTH = 84;
export const SINGLE_SELECT_SPLIT_PANE_LEFT_MIN_WIDTH = 32;
export const SINGLE_SELECT_SPLIT_PANE_RIGHT_MIN_WIDTH = 28;
export const SINGLE_SELECT_SPLIT_PANE_SEPARATOR = " │ ";
export const COMMENT_TOGGLE_LABEL = "Add extra context after selection";
export const DEFAULT_COMMENT_TOGGLE_KEY = "ctrl+g";
export const INLINE_CONTEXT_MAX_ROWS = 3;

export const CONTEXT_TOGGLE_KEYS = [Key.ctrl("e"), Key.ctrl("x"), Key.ctrl("y")];


export const VIM_SELECT_UP_KEY = Key.ctrl("k");
export const VIM_SELECT_DOWN_KEY = Key.ctrl("j");
export const PROMPT_SCROLL_PAGE_UP_KEY = Key.pageUp;
export const PROMPT_SCROLL_PAGE_DOWN_KEY = Key.pageDown;
export const PROMPT_SCROLL_HOME_KEY = Key.home;
export const PROMPT_SCROLL_END_KEY = Key.end;
export const PROMPT_SCROLL_HALF_PAGE_UP_KEY = Key.ctrl("u");
export const PROMPT_SCROLL_HALF_PAGE_DOWN_KEY = Key.ctrl("d");
