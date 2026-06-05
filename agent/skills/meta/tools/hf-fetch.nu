#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "markdown.nu")
def main [] {
    let p = (read-payload)

    let res = (try {
        let repo = $p.repo

        let meta_url = $"https://huggingface.co/api/models/($repo | url encode)"
        let siblings_url = $"($meta_url)?expand[]=siblings"

        let meta = (try {
            http-get $meta_url
        } catch {|e|
            error make { msg: $"Failed to fetch model metadata: ($e.msg)" }
        })

        let siblings = (try {
            (http-get $siblings_url | get siblings | default [])
        } catch {|e|
            error make { msg: $"Failed to fetch model siblings: ($e.msg)" }
        })

        let gguf = $meta | get gguf? | default {}
        let cardData = $meta.cardData? | default {}

        let rec = {
            repo: $meta.id,
            author: $meta.author,
            downloads: ($meta.downloads | into string),
            likes: ($meta.likes | into string),
            pipeline_tag: ($meta.pipeline_tag? | default ""),
            library_name: ($meta.library_name? | default ""),
            gated: ($meta.gated | into string),
            private: ($meta.private | into string),
            disabled: ($meta.disabled | into string),
            sha: $meta.sha,
            created_at: ($meta.createdAt | format date "%Y-%m-%d %H:%M:%S"),
            last_modified: ($meta.lastModified | format date "%Y-%m-%d %H:%M:%S"),
            used_storage_bytes: ($meta.usedStorage | into string),
            used_storage_gb: ($meta.usedStorage / 1_000_000_000.0 | math round --precision 2),
            architecture: ($gguf | get architecture? | default ""),
            context_length: ($gguf | get context_length? | default 0 | into string),
            gguf_total: ($gguf | get total? | default 0 | into string),
            total_file_size_bytes: ($gguf | get totalFileSize? | default 0 | into string),
            total_file_size_gb: ($gguf | get totalFileSize? | default 0 | $in / 1_000_000_000.0 | math round --precision 2),
            license: ($cardData | get license? | default ""),
            base_model: ($cardData | get base_model? | default [] | str join ","),
            tags: ($meta.tags | default [] | str join ","),
            siblings_count: ($siblings | length | into string),
            siblings: ($siblings | get rfilename | default [] | str join ","),
            gguf_files: ($siblings | where {|s| $s.rfilename | str ends-with ".gguf"} | get rfilename | str join ","),
        }

        {
            ok: true,
            text: (keyvalue-markdown-table $rec),
        }
    } catch {|e|
        { ok: false, text: $e.msg, error: $e.msg }
    })

    let details = (if $res.ok { {} } else { { exit_code: 1, error: ($res.error? | default "") } })
    print (emit-result (build-result ($res.text? | default "") $details))
}
