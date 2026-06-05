#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "markdown.nu")
source ($ROOT_LIB | path join "bridge-core.nu")

def main [] {
    let payload = (read-payload)
    let query = $payload | get query?
    if $query == null or ($query | str trim) == "" {
        emit-result (
            build-result "Missing required parameter: query" {exit_code: 1, error: "Missing required parameter: query"}
        )
    } else {
        let res = (try {
        let encoded = $query | url encode
        let url = $"https://pypi.org/pypi/($encoded)/json"
        let resp = (http-get $url)
        let info = $resp | get info?
        let out = ([{
            name: (markdown-cell-safe ($info.name | default "")),
            version: (markdown-cell-safe ($info.version | default "")),
            summary: (markdown-cell-safe ($info.summary | default "")),
          }] | to md)
        { ok: true, text: $out }
    } catch {|e|
        { ok: false, text: $"PyPI lookup failed: ($e.msg)", error: $"PyPI lookup failed: ($e.msg)" }
    })

        if $res.ok {
            emit-result (ok-result $res.text)
        } else {
            emit-result (build-result $res.text {exit_code: 1, error: $res.error})
        }
    }
}
