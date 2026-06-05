#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "npm.nu")
source ($ROOT_LIB | path join "cache.nu")


def main [] {
    let payload = (read-payload)
    let source = $payload.source? | default null
    if $source == null or ($source | str trim) == "" {
        print (
            emit-result (
                build-result "Missing required parameter: source" {exit_code: 1, error: "Missing required parameter: source"}
            )
        )
    } else {
        let cached = (cache-get $source)
        if $cached != null {
            print (
                emit-result (
                    build-result $cached {source: $source, cached: true}
                )
            )
        } else {
            let res = (try {
        let text = (convert $source)
        cache-set $source $text
        { ok: true, text: $text }
      } catch {|e|
        { ok: false, text: ($e.msg | into string), error: ($e.msg | into string) }
      })
            if $res.ok {
                print (
                    emit-result (
                        build-result $res.text {source: $source, cached: false}
                    )
                )
            } else {
                print (
                    emit-result (
                        build-result $res.text {source: $source, exit_code: 1, error: $res.error}
                    )
                )
            }
        }
    }
}
