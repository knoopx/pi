import type { Theme } from "@earendil-works/pi-coding-agent";
import { truncateAnsi } from "../format/ansi-text";
import { Row } from "./row";
import { applySelectionBackground } from "./text";

interface ListRowProps {
  text: string;
  width: number;
  isSelected?: boolean;
  isCurrent?: boolean;
  theme?: Theme;
}


export class ListRow extends Row<Omit<ListRowProps, "width">> {
  protected renderLine(width: number): string {
    const truncated = truncateAnsi(this.props.text, width);
    return this.applyRowStyle(truncated, width);
  }

  private applyRowStyle(truncated: string, width: number): string {
    const theme = this.props.theme;
    if (!theme) {
      return truncated;
    }
    if (this.props.isSelected) {
      return this.renderSelected(truncated, width, theme);
    }
    if (this.props.isCurrent) {
      return this.renderCurrent(truncated, theme);
    }
    return truncated;
  }

  private renderSelected(
    truncated: string,
    width: number,
    theme: Theme,
  ): string {
    const styled = theme.fg("accent", theme.bold(truncated));
    return applySelectionBackground(styled, width, theme);
  }

  private renderCurrent(truncated: string, theme: Theme): string {
    return theme.fg("warning", truncated);
  }
}