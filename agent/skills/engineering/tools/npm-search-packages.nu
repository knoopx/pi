#!/usr/bin/env nu

const NPM_URL = "https://registry.npmjs.org/-/v1/search"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "markdown.nu")
source ($ROOT_LIB | path join "bridge-core.nu")

def main [] {
    let payload = (read-payload)

    let res = (try {
        let query = $payload.query
        let url = $"($NPM_URL)?text=($query | url encode)&size=100"
        let objects = (http-get $url | get objects)
        let out = (
            ranked-markdown-table (
                $objects | each {|p|
                    {
                      name: ($p.package.name),
                      version: ($p.package.version),
                      description: (markdown-cell-safe ($p.package.description | default "")),
                      author: (markdown-cell-safe ($p.package.publisher.username | default "")),
                    }
                  }
            )
        )
        { ok: true, text: $out }
    } catch {|e|
        { ok: false, text: $"npm registry search failed: ($e.msg)", error: $"npm registry search failed: ($e.msg)" }
    })

    if $res.ok {
        emit-result (ok-result $res.text)
    } else {
        emit-result (build-result $res.text {exit_code: 1, error: $res.error})
    }
}
