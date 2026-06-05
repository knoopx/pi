#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "markdown.nu")
def main [] {
    let p = (read-payload)

    let res = (try {
        let query = $p.query
        let url = $"https://huggingface.co/api/models?search=($query | url encode)&sort=downloads&direction=-1&limit=100"
        let data = (http-get $url)

        {
            ok: true,
            text: (ranked-markdown-table ($data | each {|r|
                {
                    id: $r.id,
                    downloads: ($r.downloads | into string),
                    likes: ($r.likes | into string),
                    pipeline: ($r.pipeline_tag? | default ""),
                    tags: ($r.tags? | default [] | str join ","),
                    created_at: ($r.createdAt? | default ""),
                    modelId: $r.modelId?,
                }
            })),
        }
    } catch {|e|
        { ok: false, text: $e.msg, error: $e.msg }
    })

    let details = (if $res.ok { {} } else { { exit_code: 1, error: ($res.error? | default "") } })
    print (emit-result (build-result ($res.text? | default "") $details))
}
