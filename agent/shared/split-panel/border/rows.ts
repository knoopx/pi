import type { Theme } from "@earendil-works/pi-coding-agent";
import { pad } from "../../format/ansi-text";
import { BOX } from "../../rendering/box";
import {
  createBorderFn,
  createFocusedRowRenderer,
  getBorderColor,
  getCenterBorderColor,
} from "./border-rendering";
import type {
  FocusedRowArgs,
  TopBorderArgs,
  TitleRowArgs,
  SeparatorRowArgs,
  BottomBorderArgs,
} from "./types";


interface FocusedChromeBase {
  leftFocus: boolean | undefined;
  rightFocus: boolean | undefined;
  theme: Theme;
  accent?: TopBorderArgs["accent"];
}


function renderFocusedChromeRow(
  base: FocusedChromeBase,
  row: FocusedRowArgs,
): string {
  const renderRow = createFocusedRowRenderer(
    base.leftFocus,
    base.rightFocus,
    base.theme,
    base.accent,
  );
  return renderRow(row);
}


export function renderTopBorder(args: TopBorderArgs): string {
  const { leftW, rightW } = args;
  return renderFocusedChromeRow(args, {
    leftStart: BOX.topLeft,
    leftContent: BOX.horizontal.repeat(leftW),
    middle: BOX.teeDown,
    rightContent: BOX.horizontal.repeat(rightW),
    rightEnd: BOX.topRight,
  });
}


export function renderTitleRow(args: TitleRowArgs): string {
  const { leftTitle, rightTitle, leftW, rightW } = args;
  return renderFocusedChromeRow(args, {
    leftStart: BOX.vertical,
    leftContent: args.theme.fg("accent", pad(leftTitle, leftW)),
    middle: BOX.vertical,
    rightContent: args.theme.fg("accent", pad(rightTitle, rightW)),
    rightEnd: BOX.vertical,
  });
}


export function renderSeparatorRow(args: SeparatorRowArgs): string {
  const { leftW, rightW } = args;
  return renderFocusedChromeRow(args, {
    leftStart: BOX.teeLeft,
    leftContent: BOX.horizontal.repeat(leftW),
    middle: BOX.cross,
    rightContent: BOX.horizontal.repeat(rightW),
    rightEnd: BOX.teeRight,
  });
}


export function renderBottomBorder(args: BottomBorderArgs): string[] {
  const { leftW, rightW, helpText, leftFocus, rightFocus, theme, accent } =
    args;
  const border = createBorderFn(theme);
  const lb = getBorderColor(leftFocus, accent);
  const rb = getBorderColor(rightFocus, accent);
  const separatorMb = getCenterBorderColor(leftFocus, rightFocus, accent);
  const separator =
    border(lb, BOX.teeLeft) +
    border(lb, BOX.horizontal.repeat(leftW)) +
    border(separatorMb, BOX.teeUp) +
    border(rb, BOX.horizontal.repeat(rightW)) +
    border(rb, BOX.teeRight);
  const helpRow =
    border("border", BOX.vertical) +
    theme.fg("dim", pad(` ${helpText}`, leftW + rightW + 1)) +
    border("border", BOX.vertical);
  const bottomRow =
    border("border", BOX.bottomLeft) +
    border("border", BOX.horizontal.repeat(leftW + rightW + 1)) +
    border("border", BOX.bottomRight);

  return [separator, helpRow, bottomRow];
}