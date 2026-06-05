import { existsSync, readdirSync, readFileSync } from "node:fs";
import { homedir } from "node:os";
import path from "node:path";
import { parse as parseYaml } from "yaml";

export interface SkillEntry {
  name: string;
  topic: string;
  description: string;
  path: string;
  keywords: string[];
}

// Mirrors the canonical enumeration in agent/skills/meta/commands/skills.nu:
// every *.md under ~/.pi/agent/skills with YAML frontmatter carrying a
// non-empty `name` is a skill.
function skillsRoot(): string {
  return path.join(homedir(), ".pi", "agent", "skills");
}

function collectMarkdown(dir: string, out: string[]): void {
  let entries;
  try {
    entries = readdirSync(dir, { withFileTypes: true });
  } catch {
    return;
  }
  for (const entry of entries) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      if (entry.name === "node_modules") continue;
      collectMarkdown(full, out);
    } else if (entry.isFile() && entry.name.endsWith(".md")) {
      out.push(full);
    }
  }
}

function str(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function keywordsList(value: unknown): string[] {
  if (Array.isArray(value)) {
    return value.filter((k): k is string => typeof k === "string");
  }
  if (typeof value === "string") {
    return value
      .split(",")
      .map((k) => k.trim())
      .filter((k) => k !== "");
  }
  return [];
}

function parseSkill(file: string): SkillEntry | null {
  try {
    const lines = readFileSync(file, "utf8").split("\n");
    if (lines[0] !== "---") return null;
    let end = -1;
    for (let i = 1; i < lines.length; i += 1) {
      if (lines[i].trim() === "---") {
        end = i;
        break;
      }
    }
    if (end === -1) return null;
    const meta: unknown = parseYaml(lines.slice(1, end).join("\n"));
    if (meta === null || typeof meta !== "object") return null;
    const record = meta as Record<string, unknown>;
    const name = str(record.name);
    if (name === "") return null;
    const category = str(record.category);
    const subcategory = str(record.subcategory);
    return {
      name,
      topic: category || subcategory || name,
      description: str(record.description),
      path: file,
      keywords: keywordsList(record.keywords),
    };
  } catch {
    return null;
  }
}

class SkillsRegistry {
  getAll(): SkillEntry[] {
    const root = skillsRoot();
    if (!existsSync(root)) return [];
    const files: string[] = [];
    collectMarkdown(root, files);
    const entries: SkillEntry[] = [];
    for (const file of files) {
      const entry = parseSkill(file);
      if (entry !== null) entries.push(entry);
    }
    entries.sort(
      (a, b) => a.topic.localeCompare(b.topic) || a.name.localeCompare(b.name),
    );
    return entries;
  }
}

export const registry = new SkillsRegistry();