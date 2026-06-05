#!/usr/bin/env nu

# npm registry client: URL parsing, field extraction, and markdown rendering
# for package / version / versions lookups. Shared by npm-fetch (and any future
# npm tool) so the tool script stays a thin payload -> main wrapper.

const LIB_DIR = (path self | path dirname)
source ($LIB_DIR | path join "bridge-core.nu")
source ($LIB_DIR | path join "markdown.nu")
source ($LIB_DIR | path join "http-client.nu")


# --- field extractors ---
export def license-string [lic] {
    if $lic == null {
        ""
    } else if ($lic | describe) == "string" {
        $lic | str trim
    } else {
        let t = $lic | get type? | default null
        if $t != null {
            $t | into string
        } else { "" }
    }
}

export def author-name [author] {
    if $author == null {
        ""
    } else if ($author | describe) == "string" {
        $author | str trim
    } else {
        let n = $author | get name? | default null
        if $n != null {
            $n | into string
        } else { "" }
    }
}

export def deps-joined [deps] {
    if $deps == null {
        ""
    } else {
        (
            $deps
            | columns
            | each {|k| $"($k): ($deps | get $k)" }
            | str join "; "
        )
    }
}

export def repo-url [repo] {
    if $repo == null {
        ""
    } else if ($repo | describe) == "string" {
        $repo | into string
    } else {
        ($repo | get url? | default "") | into string
    }
}

# --- URL parsing ---
export def is-version-string [seg: string] {
    if ($seg | str starts-with "v") {
        true
    } else {
        mut i = 0
        let len = $seg | str length
        while $i < $len and ("0123456789" | str contains ($seg | str substring $i..$i)) { $i = $i + 1 }
        $i > 0 and $i < $len and ($seg | str substring $i..$i) == "."
    }
}

export def parse-npm-url [url: string] {
    let trimmed = ($url | str trim)
    if ($trimmed | str contains "://") == false {
        if $trimmed == "" {
            null
        } else {
            {kind: "package", name: $trimmed}
        }
    } else {
        let u = $trimmed | url parse
        let host = $u.host | str lowercase
        if $host == "registry.npmjs.org" {
            let segs = $u.path | split row "/" | where {|s| $s != "" }
            if ($segs | length) < 1 {
                null
            } else {
                let name = (
                    try {
                        $segs | get 0 | url decode
                    } catch {
                        $segs | get 0
                    }
                )
                {kind: "registry", name: $name}
            }
        } else if $host != "www.npmjs.com" and $host != "npmjs.com" {
            null
        } else {
            let segs = $u.path | split row "/" | where {|s| $s != "" }
            if ($segs | get 0?) != "package" {
                null
            } else if ($segs | length) < 2 {
                null
            } else {
                let name = (
                    try {
                        $segs | get 1 | url decode
                    } catch {
                        $segs | get 1
                    }
                )
                let vseg = (
                    if ($segs | length) > 2 {
                        $segs | get 2
                    } else { null }
                )
                let rest = (
                    if $vseg == "v" and ($segs | length) > 3 {
                        $segs | get 3
                    } else {
                        $vseg
                    }
                )
                if $rest != null and (is-version-string $rest) {
                    {kind: "version", name: $name, version: $rest}
                } else {
                    {kind: "package", name: $name}
                }
            }
        }
    }
}

# --- registry lookups (markdown output) ---
export def latest-version [data: record] {
    let dtag = (
        $data
        | get "dist-tags"?
        | get latest?
        | default null
    )
    if $dtag != null and $dtag != "" {
        $dtag
    } else {
        ($data | get version? | default "unknown") | into string
    }
}

export def handle-package [name: string] {
    let json_text = (http-get-text $"https://registry.npmjs.org/($name)" "npm")
    let data = $json_text | from json
    if ($data | get name? | default null) == null {
        error make {msg: $"Package ($name) not found on npm"}
    }
    keyvalue-markdown-table {
        kind: "package"
        name: ($data | get name)
        description: (markdown-cell-safe ($data | get description? | default ""))
        version: (latest-version $data)
        license: (license-string ($data | get license?))
        author: (author-name ($data | get author?))
        maintainers: (($data | get maintainers? | default []) | get name | str join ", ")
        keywords: (($data | get keywords? | default []) | str join ", ")
        dependencies: (markdown-cell-safe (deps-joined ($data | get dependencies?)))
        homepage: (str-coerce ($data | get homepage?))
        repository: (repo-url ($data | get repository?))
        published: (str-coerce ($data | get date?))
        npm_url: $"https://www.npmjs.com/package/($name)"
    }
}

export def handle-version [name: string, version: string] {
    let json_text = (http-get-text $"https://registry.npmjs.org/($name)/($version)" "npm")
    let data = $json_text | from json
    if ($data | get name? | default null) == null {
        error make {msg: $"Version ($version) not found for ($name)"}
    }
    keyvalue-markdown-table {
        kind: "version"
        name: ($data | get name)
        version: (str-coerce ($data | get version?))
        description: (markdown-cell-safe ($data | get description? | default ""))
        license: (license-string ($data | get license?))
        main: (str-coerce ($data | get main?))
        browser: (str-coerce ($data | get browser?))
        bin: (markdown-cell-safe (deps-joined ($data | get bin?)))
        dependencies: (markdown-cell-safe (deps-joined ($data | get dependencies?)))
        scripts: (markdown-cell-safe (deps-joined ($data | get scripts?)))
        published: (str-coerce ($data | get date?))
        npm_url: $"https://www.npmjs.com/package/($name)/v/($version)"
    }
}

export def handle-registry [name: string] {
    let json_text = (http-get-text $"https://registry.npmjs.org/($name)" "npm")
    let data = $json_text | from json
    if ($data | get name? | default null) == null {
        error make {msg: $"Package ($name) not found on npm"}
    }
    let versions = ($data | get versions? | default {}) | columns
    let dist_tags = $data | get "dist-tags"? | default {}
    let dist = (deps-joined $dist_tags)
    keyvalue-markdown-table {
        kind: "versions"
        name: ($data | get name)
        version_count: ($versions | length | into string)
        dist_tags: $dist
        versions: ($versions | str join "; ")
        npm_url: $"https://www.npmjs.com/package/($name)"
    }
}

# --- entry point ---
export def convert [source: string] {
    let parsed = (parse-npm-url $source)
    if $parsed == null {
        error make {msg: $"Unable to parse npm URL: ($source)"}
    }
    match $parsed.kind {
        "package" => (handle-package $parsed.name)
        "version" => (handle-version $parsed.name $parsed.version)
        "latest" => (handle-package $parsed.name)
        "registry" => (handle-registry $parsed.name)
        _ => { error make {msg: $"Unknown npm path type: ($parsed.kind)"} }
    }
}

