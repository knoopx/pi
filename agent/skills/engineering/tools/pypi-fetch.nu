#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "markdown.nu")
source ($ROOT_LIB | path join "http-client.nu")
source ($ROOT_LIB | path join "cache.nu")


def is-version-string [s: string] {
    if ($s | str starts-with "v") {
        true
    } else {
        mut i = 0
        let len = $s | str length
        while $i < $len and ("0123456789" | str contains ($s | str substring $i..$i)) { $i = $i + 1 }
        $i > 0 and $i < $len and ($s | str substring $i..$i) == "."
    }
}

def parse-pypi-url [url: string] {
    let u = $url | url parse
    let host = $u.host | str lowercase
    if $host != "pypi.org" and $host != "www.pypi.org" {
        null
    } else {
        let segs = $u.path | split row "/" | where {|s| $s != "" }
        if ($segs | get 0?) != "project" {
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
            let rest = (
                if ($segs | length) > 2 {
                    $segs | skip 2 | str join "/"
                } else { null }
            )
            if $rest != null and (is-version-string $rest) {
                {kind: "version", name: $name, version: $rest}
            } else {
                {kind: "package", name: $name}
            }
        }
    }
}


def has-key [rec: record, key: string] {
    ($rec | columns | any {|c| $c == $key })
}

def extract-license [info: record] {
    let expr = $info | get license_expression? | default null
    if $expr != null and ($expr | str trim) != "" {
        $expr | str trim
    } else {
        let lic = $info | get license? | default null
        if $lic == null {
            ""
        } else {
            let val = (if ($lic | describe) == "record" {
        (if (($lic | get license_expression?) != null) { $lic | get license_expression } else { $lic | get name? | default null })
      } else { $lic })
            if $val == null {
                ""
            } else {
                ($val | str trim)
            }
        }
    }
}

def collect-links [info: record] {
    mut links = []
    let home = $info | get home_page? | default null
    if $home != null { $links = ($links | append { label: "Homepage", url: $home }) }
    let purls = $info | get project_urls? | default null
    if $purls != null {
        for k in ($purls | columns) {
            let u = $purls | get $k
            if not ($links | any {|l| $l.url == $u }) {
                $links = ($links | append { label: $k, url: $u })
            }
        }
    }
    ($links | each {|l| $"($l.label): ($l.url)" } | str join "; ")
}

def format-classifiers [classifiers] {
    if $classifiers == null or ($classifiers | is-empty) {
        ""
    } else {
        mut grouped = {}
        for c in $classifiers {
            let parts = $c | split row " :: "
            let key = (
                if ($parts | length) >= 2 {
                    $parts | get 0
                } else { "Other" }
            )
            let val = (
                if ($parts | length) >= 2 {
                    $parts | skip 1 | str join " :: "
                } else { $c }
            )
            if (has-key $grouped $key) {
                $grouped = ($grouped | upsert $key (($grouped | get $key) | append $val))
            } else {
                $grouped = ($grouped | upsert $key [$val])
            }
        }
        let grouped2 = $grouped
        let sep = ", "
        let sep2 = "; "
        (
            $grouped2
            | columns
            | each {|k| $"($k): (($grouped2 | get $k) | str join $sep)" }
            | str join $sep2
        )
    }
}

def downloads-30d [info: record] {
    let fills = (
        $info
        | get downloads?
        | get period_30d?
        | get fills?
        | default null
    )
    if $fills == null {
        ""
    } else {
        (($fills * 1000000) | math round | into string)
    }
}

def wheel-entries [urls] {
    if $urls == null or ($urls | is-empty) {
        ""
    } else {
        let dists = (
            $urls
            | where {|u| ($u | get packagetype? | default "") == "bdist_wheel" }
        )
        if ($dists | is-empty) {
            ""
        } else {
            ($dists | each {|u|
        let size = if ($u.size? == null) { "" } else { " (" + (($u | get size) / 1024 | math round --precision 1 | into string) + " KB)" }
        $"($u | get filename)($size) ($u | get url)"
      } | str join "; ")
        }
    }
}


def handle-package [name: string] {
    let json_text = (http-get-text $"https://pypi.org/pypi/($name)/json" "PyPI")
    let data = $json_text | from json
    let info = $data.info
    if ($info | get name? | default null) == null {
        error make {msg: $"Package ($name) not found on PyPI"}
    }
    [
        {
            kind: "package"
            name: (markdown-cell-safe ($info | get name))
            summary: (markdown-cell-safe (str-coerce ($info | get summary?)))
            version: (markdown-cell-safe (str-coerce ($info | get version?)))
            license: (markdown-cell-safe (extract-license $info))
            author: (markdown-cell-safe (str-coerce ($info | get author?)))
            maintainer: (markdown-cell-safe (str-coerce ($info | get maintainer?)))
            requires_python: (markdown-cell-safe (str-coerce ($info | get requires_python?)))
            keywords: (markdown-cell-safe (str-coerce ($info | get keywords?)))
            classifiers: (markdown-cell-safe (format-classifiers ($info | get classifiers?)))
            links: (markdown-cell-safe (collect-links $info))
            downloads_30d: (markdown-cell-safe (downloads-30d $info))
            wheels: (markdown-cell-safe (wheel-entries ($data | get urls?)))
            pypi_url: (markdown-cell-safe $"https://pypi.org/project/($name)/")
        }
    ] | to md
}


def handle-version [name: string, version: string] {
    let json_text = (http-get-text $"https://pypi.org/pypi/($name)/($version)/json" "PyPI")
    let data = $json_text | from json
    let info = $data.info
    if ($info | get name? | default null) == null {
        error make {msg: $"Version ($version) not found for ($name)"}
    }
    let files = ($data | get urls? | default []) | get filename | str join "; "
    [
        {
            kind: "version"
            name: (markdown-cell-safe ($info | get name))
            version: (markdown-cell-safe $version)
            summary: (markdown-cell-safe (str-coerce ($info | get summary?)))
            license: (markdown-cell-safe (extract-license $info))
            author: (markdown-cell-safe (str-coerce ($info | get author?)))
            maintainer: (markdown-cell-safe (str-coerce ($info | get maintainer?)))
            requires_python: (markdown-cell-safe (str-coerce ($info | get requires_python?)))
            files: (markdown-cell-safe $files)
            wheels: (markdown-cell-safe (wheel-entries ($data | get urls?)))
            pypi_url: (markdown-cell-safe $"https://pypi.org/project/($name)/($version)/")
        }
    ] | to md
}

def convert [source: string] {
    let parsed = (parse-pypi-url $source)
    if $parsed == null {
        error make {msg: $"Unable to parse PyPI URL: ($source)"}
    }
    match $parsed.kind {
        "package" => (handle-package $parsed.name)
        "version" => (handle-version $parsed.name $parsed.version)
        _ => { error make {msg: $"Unknown PyPI path type: ($parsed.kind)"} }
    }
}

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
