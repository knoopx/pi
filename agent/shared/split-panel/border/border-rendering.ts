import type { Theme } from "@earendil-works/pi-coding-agent";
import { ensureWidth } from "../../format/ansi-text";
import { BOX } from "../../rendering/box";
import type {
  BorderColor,
  PanelRowArgs,
  BorderRowArgs,
  FocusedRowArgs,
} from "./types";


export function createBorderFn(
  theme: Theme,
): (color: BorderColor, s: string) => string {
  return (color, s) => theme.fg(color, s);
}


export function getBorderColor(
  focus: boolean | undefined,
  accent: BorderColor = "borderAccent",
): BorderColor {
  return focus ? accent : "border";
}


export function getCenterBorderColor(
  leftFocus: boolean | undefined,
  rightFocus: boolean | undefined,
  accent: BorderColor = "borderAccent",
): BorderColor {
  return leftFocus || rightFocus ? accent : "border";
}


export function renderPanelRow(args: PanelRowArgs): string {
  const { leftContent, rightContent, leftW, rightW, lb, rb, mb, border } =
    args;
  return (
    border(lb, BOX.vertical) +
    ensureWidth(leftContent, leftW) +
    border(mb, BOX.vertical) +
    ensureWidth(rightContent, rightW) +
    border(rb, BOX.vertical)
  );
}

function renderBorderRow(args: BorderRowArgs): string {
  const {
    leftColor,
    middleColor,
    rightColor,
    leftStart,
    leftContent,
    middle,
    rightContent,
    rightEnd,
    border,
  } = args;
  return (
    border(leftColor, leftStart) +
    border(leftColor, leftContent) +
    border(middleColor, middle) +
    border(rightColor, rightContent) +
    border(rightColor, rightEnd)
  );
}


export function createFocusedRowRenderer(
  leftFocus: boolean | undefined,
  rightFocus: boolean | undefined,
  theme: Theme,
  accent: BorderColor = "borderAccent",
): (args: FocusedRowArgs) => string {
  const border = createBorderFn(theme);
  const lb = getBorderColor(leftFocus, accent);
  const mb = getCenterBorderColor(leftFocus, rightFocus, accent);
  const rb = getBorderColor(rightFocus, accent);

  return (args: FocusedRowArgs): string =>
    renderBorderRow({
      ...args,
      leftColor: lb,
      middleColor: mb,
      rightColor: rb,
      border,
    });
}


export function getPanelBorderConfig(
  leftFocus: boolean | undefined,
  rightFocus: boolean | undefined,
  theme: Theme,
  accent: BorderColor = "borderAccent",
) {
  const lb: BorderColor = getBorderColor(leftFocus, accent);
  const rb: BorderColor = getBorderColor(rightFocus, accent);
  const border = (color: BorderColor, s: string) => theme.fg(color, s);
  return { lb, rb, border };
}


export function getOrPad(row: string | undefined, width: number): string {
  return row || " ".repeat(width);
}