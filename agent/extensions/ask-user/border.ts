import type { Component } from "@earendil-works/pi-tui";

export function renderBorderLine(
  width: number,
  color: (s: string) => string,
  top: boolean,
): string[] {
  const inner = Math.max(0, width - 2);
  const open = top ? "╭" : "╰";
  const close = top ? "╮" : "╯";
  return [color(`${open}${"─".repeat(inner)}${close}`)];
}

export class BoxBorderLine implements Component {
  private color: (s: string) => string;
  private top: boolean;

  constructor(color: (s: string) => string, top: boolean) {
    this.color = color;
    this.top = top;
  }

  invalidate(): void {}

  render(width: number): string[] {
    return renderBorderLine(width, this.color, this.top);
  }
}
