import type { LanguageRegistration } from "shiki";
import bash from "@shikijs/langs/bash";
import c from "@shikijs/langs/c";
import cpp from "@shikijs/langs/cpp";
import css from "@shikijs/langs/css";
import csharp from "@shikijs/langs/csharp";
import dart from "@shikijs/langs/dart";
import dockerfile from "@shikijs/langs/dockerfile";
import elixir from "@shikijs/langs/elixir";
import erb from "@shikijs/langs/erb";
import go from "@shikijs/langs/go";
import graphql from "@shikijs/langs/graphql";
import handlebars from "@shikijs/langs/handlebars";
import html from "@shikijs/langs/html";
import java from "@shikijs/langs/java";
import javascript from "@shikijs/langs/javascript";
import json from "@shikijs/langs/json";
import jsonc from "@shikijs/langs/jsonc";
import jsx from "@shikijs/langs/jsx";
import kotlin from "@shikijs/langs/kotlin";
import lua from "@shikijs/langs/lua";
import make from "@shikijs/langs/make";
import markdown from "@shikijs/langs/markdown";
import mdx from "@shikijs/langs/mdx";
import nim from "@shikijs/langs/nim";
import nix from "@shikijs/langs/nix";
import php from "@shikijs/langs/php";
import python from "@shikijs/langs/python";
import ruby from "@shikijs/langs/ruby";
import rust from "@shikijs/langs/rust";
import scss from "@shikijs/langs/scss";
import sql from "@shikijs/langs/sql";
import swift from "@shikijs/langs/swift";
import svelte from "@shikijs/langs/svelte";
import toml from "@shikijs/langs/toml";
import tsx from "@shikijs/langs/tsx";
import typescript from "@shikijs/langs/typescript";
import vue from "@shikijs/langs/vue";
import xml from "@shikijs/langs/xml";
import yaml from "@shikijs/langs/yaml";
import zig from "@shikijs/langs/zig";

/**
 * Statically loaded shiki language registrations for every language the
 * IDE's `lang()` resolver can return. Loading languages by registration
 * object (instead of by id string) keeps the grammars inside the
 * extension's own module graph — the shiki factory's string form
 * triggers a runtime dynamic import of @shikijs/langs/* that the pi
 * extension runtime cannot resolve.
 */
const LANGS: Record<string, readonly LanguageRegistration[]> = {
  bash,
  c,
  cpp,
  css,
  csharp,
  dart,
  dockerfile,
  elixir,
  erb,
  go,
  graphql,
  handlebars,
  html,
  java,
  javascript,
  json,
  jsonc,
  jsx,
  kotlin,
  lua,
  make,
  markdown,
  mdx,
  nim,
  nix,
  php,
  python,
  ruby,
  rust,
  scss,
  sql,
  swift,
  svelte,
  toml,
  tsx,
  typescript,
  vue,
  xml,
  yaml,
  zig,
};

export function getLanguageRegistrations(
  language: string,
): readonly LanguageRegistration[] | undefined {
  return LANGS[language];
}
