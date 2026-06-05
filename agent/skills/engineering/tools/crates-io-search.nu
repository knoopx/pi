#!/usr/bin/env nu

const CRATES_URL = "https://crates.io/api/v1/crates"
const USER_AGENT = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "markdown.nu")

def main [] {
    let payload = (read-payload)
    let p = $payload

    let res = (try {
        let query = $p.query
        let limit = $p.limit? | default 10
        let offset_raw = ($p.offset? | default 0 | into int)
        let offset = (if $offset_raw < 0 { 0 } else { $offset_raw })
        let page = (if ($limit > 0 and $offset > 0) { (($offset / $limit) | math floor | into int) + 1 } else { 1 })

        let url = $"($CRATES_URL)?q=($query | url encode)&per_page=($limit)&page=($page)"

        let data = (http-get $url $USER_AGENT)
        let out = (ranked-markdown-table (
            $data.crates
            | each {|c|
                {
                    name: (markdown-cell-safe ($c.name | default "")),
                    description: (markdown-cell-safe ($c.description | default "")),
                    downloads: ($c.downloads | default 0),
                    recent_downloads: ($c.recent_downloads | default 0),
                    version: ($c.newest_version | default ""),
                    homepage: (markdown-cell-safe ($c.homepage | default "")),
                    repository: (markdown-cell-safe ($c.repository | default "")),
                    created_at: ($c.created_at | default ""),
                    updated_at: ($c.updated_at | default ""),
                }
              }
            | sort-by recent_downloads --reverse
        ))

        { ok: true, text: $out }
    } catch {|e|
        { ok: false, text: $"Crates.io search failed: ($e.msg)", error: $"Crates.io search failed: ($e.msg)" }
    })

    if $res.ok {
        print (emit-result (build-result $res.text {status: ($res.status? | default "ok")}))
    } else {
        print (emit-result (build-result $res.text {exit_code: 1, error: $res.error}))
    }
}
