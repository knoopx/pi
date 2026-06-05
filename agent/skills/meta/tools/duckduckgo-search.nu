#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "markdown.nu")

def main [] {
    let payload = (^cat | from json)
    let p = $payload.params

    let res = (try {
        let query = $p.query
        let encoded = $query | url encode
        let url = $"https://html.duckduckgo.com/html/?q=($encoded)"
        let raw = (do { ^timeout 60 obscura fetch $url --eval (
          "(() => {
            const clean = (u) => {
              if (!u) return '';
              try {
                const p = new URL(u, 'https://html.duckduckgo.com');
                if (p.hostname === 'duckduckgo.com' && p.pathname === '/l/') {
                  const target = p.searchParams.get('uddg');
                  if (target) return decodeURIComponent(target);
                }
                return p.href;
              } catch { return u; }
            };
            return JSON.stringify(Array.from(document.querySelectorAll('div.result')).map((item, idx) => {
              const a = item.querySelector('h2.result__title a.result__a');
              const link = a?.href || '';
              const title = a?.textContent?.trim() || '';
              const snippet = item.querySelector('a.result__snippet')?.textContent?.trim() || '';
              return { title, url: clean(link), snippet, index: idx };
            }));
          })()"
        ) } | complete)
        let output = $raw.stdout | str trim
        if ($output == "[]" or $output == "") {
            { ok: true, text: "", status: "no-results" }
        } else {
            let out = ($output | from json | where ($in.url != "") | each {|r|
                {
                  "rank": ($r.index + 1),
                  title: (markdown-cell-safe $r.title),
                  url: $r.url,
                  snippet: (markdown-cell-safe ($r.snippet | str trim | str substring 0..99)),
                }
              } | to md)
            { ok: true, text: $out }
        }
    } catch {|e|
        { ok: false, text: $"DuckDuckGo search failed: ($e.msg)", error: $"DuckDuckGo search failed: ($e.msg)" }
    })

    if $res.ok {
        {
            content: [
                {type: "text", text: $res.text}
            ]
            details: {
                status: ($res.status? | default "ok")
            }
        } | to json
    } else {
        {
            content: [
                {type: "text", text: $res.text}
            ]
            details: {exit_code: 1, error: $res.error}
        } | to json
    }
}
