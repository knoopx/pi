import { describe, it, expect } from "vitest";
import { formatRelativeTime } from "./stats";

describe("formatRelativeTime", () => {
  describe("given a time less than an hour ago", () => {
    it("then returns minutes ago", () => {
      const now = new Date();
      const fiveMinAgo = new Date(now.getTime() - 5 * 60_000);
      expect(formatRelativeTime(fiveMinAgo.toISOString(), now)).toBe("5m ago");
    });

    it("then returns 0m ago for the current time", () => {
      const now = new Date();
      expect(formatRelativeTime(now.toISOString(), now)).toBe("0m ago");
    });
  });

  describe("given a time between 1 and 23 hours ago", () => {
    it("then returns hours ago", () => {
      const now = new Date();
      const threeHoursAgo = new Date(now.getTime() - 3 * 60 * 60_000);
      expect(formatRelativeTime(threeHoursAgo.toISOString(), now)).toBe(
        "3h ago",
      );
    });

    it("then returns 1h ago for one hour ago", () => {
      const now = new Date();
      const oneHourAgo = new Date(now.getTime() - 60 * 60_000);
      expect(formatRelativeTime(oneHourAgo.toISOString(), now)).toBe("1h ago");
    });
  });

  describe("given a time between 1 and 29 days ago", () => {
    it("then returns days ago", () => {
      const now = new Date();
      const fiveDaysAgo = new Date(now.getTime() - 5 * 24 * 60 * 60_000);
      expect(formatRelativeTime(fiveDaysAgo.toISOString(), now)).toBe("5d ago");
    });

    it("then returns 1d ago for one day ago", () => {
      const now = new Date();
      const oneDayAgo = new Date(now.getTime() - 24 * 60 * 60_000);
      expect(formatRelativeTime(oneDayAgo.toISOString(), now)).toBe("1d ago");
    });
  });

  describe("given a time 30 or more days ago", () => {
    it("then returns the locale date string", () => {
      const now = new Date();
      const twoMonthsAgo = new Date(now.getTime() - 60 * 24 * 60 * 60_000);
      const result = formatRelativeTime(twoMonthsAgo.toISOString(), now);
      expect(result).not.toContain("d ago");
      expect(result).toContain("/");
    });
  });
});