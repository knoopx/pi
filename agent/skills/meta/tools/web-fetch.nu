#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "http-client.nu")
source ($ROOT_LIB | path join "cache.nu")


def strip-md-images [content: string] {
  $content | lines | each {|line|
    $line | (seq 1 10) | reduce --fold $line {|it, acc|
      let i = ($acc | str index-of "![")
      if $i < 0 { $acc } else {
        let pre = (if $i == 0 { "" } else { $acc | str substring 0..($i - 1) })
        let tail = ($acc | str substring $i..($acc | str length --chars))
        let close = ($tail | str index-of "](")
        if $close < 2 { $acc } else {
          let alt = ($tail | str substring 2..($close - 1))
          let rest = ($tail | str substring ($close + 2)..($tail | str length --chars))
          let paren = ($rest | str index-of ")")
          let rest_after = (if $paren < 0 { "" } else { $rest | str substring ($paren + 1)..($rest | str length --chars) })
          $pre + $alt + $rest_after
        }
      }
    }
  } | str join (char newline)
}


def is-html-content [content: string] {
  let t = (str-coerce $content | str trim | str lowercase)
  let head = ($t | str substring 0..1023)
  let is_html_head = (($head | str starts-with "<html") or ($head | str starts-with "<!doctype") or ($head | str starts-with "<head") or ($head | str starts-with "<body"))
  let low = (str-coerce $content | str lowercase)
  let is_html_body = (($low | str contains "<img") or ($low | str contains "<table") or ($low | str contains "<thead") or ($low | str contains "<tbody") or ($low | str contains "<tfoot") or ($low | str contains "<tr") or ($low | str contains "<th") or ($low | str contains "<td") or ($low | str contains "<div") or ($low | str contains "<span") or ($low | str contains "<pre") or ($low | str contains "<code") or ($low | str contains "<blockquote") or ($low | str contains "<hr"))
  $is_html_head or $is_html_body
}


def obscura-fetch [fetch_target: string, source: string] {
  let r = (^timeout 60 obscura fetch $fetch_target --dump markdown --quiet --timeout 30 | complete)
  if $r.exit_code != 0 {
    error make { msg: $"obscura fetch failed: ($r.stderr | str trim)" }
  }
  let page = ({ source: $source, kind: "web", content: ($r.stdout | into string) } | to yaml | from yaml)
  { kind: $page.kind, source: $page.source, content: (strip-md-images $page.content) }
}

def convert [source: string] {
  let content = (str-coerce $source)
  let is_url = (($content | str starts-with "http://") or ($content | str starts-with "https://"))
  if $is_url {
    let page = (obscura-fetch $content $content)
    $page.content
  } else if not ($content | path exists) {
    error make { msg: $"File not found: ($content)" }
  } else {
    let raw = ($content | open --raw)
    if (is-html-content $raw) {
      let page = (obscura-fetch $"file://($content)" $content)
      $page.content
    } else {
      strip-md-images $raw
    }
  }
}

def main [] {
  let payload = (^cat | from json)
  let source = ($payload | get params? | get source?)
  if $source == null or ((str-coerce $source | str trim) == "") {
    print ({ content: [{ type: "text", text: "Missing required parameter: source" }], details: { exit_code: 1, error: "Missing required parameter: source" } } | to json)
  } else {
    let cached = (cache-get $source)
    if $cached != null {
      print ({ content: [{ type: "text", text: $cached }], details: { source: $source, cached: true } } | to json)
    } else {
      let res = (try {
        let text = (convert $source)
        cache-set $source $text
        { ok: true, text: $text }
      } catch {|e|
        { ok: false, text: ($e.msg | into string), error: ($e.msg | into string) }
      })
      if $res.ok {
        print ({ content: [{ type: "text", text: $res.text }], details: { source: $source, cached: false } } | to json)
      } else {
        print ({ content: [{ type: "text", text: $res.text }], details: { source: $source, exit_code: 1, error: $res.error } } | to json)
      }
    }
  }
}
