export interface FileChange {
  status: string;
  path: string;
  insertions?: number;
  deletions?: number;
  conflicted?: boolean;
}
export interface Change {
  changeId: string;
  commitId: string;
  description: string;
  author?: string;
  timestamp?: string;
  empty: boolean;
  immutable: boolean;
  parentIds?: string[];
  hasConflicts?: boolean;
}
export type BookmarkFilterMode =
  | "all"
  | "bookmarks"
  | "descriptions"
  | "authors";
export type KeyPattern = string | (string & {});
