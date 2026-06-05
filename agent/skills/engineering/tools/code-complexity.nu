#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def fmt-val [v] {
    let desc = ($v | describe)
    let is_complex = (($desc | str starts-with "list") or (($desc | str starts-with "record")))
    if ($v == null) {
        "—"
    } else if ($is_complex) {
        ($v | to nuon)
    } else {
        ($v | into string)
    }
}

def render-fallow-md [raw: string, target: string] {
    let d = (try { $raw | from json } catch { null })
    if ($d == null) {
        $raw
    } else {
        let findings = ($d.findings? | default [])
        let n = (($findings | length))
        if ($n > 0) {
            $findings | each {|f| {path: ((fmt-val $f.path?) + ":" + (fmt-val $f.line?) + ":" + (fmt-val $f.col?)), symbol: (fmt-val $f.name?), complexity: (fmt-val $f.cyclomatic?)}} | to md
        } else {
            "_no complexity findings_"
        }
    }
}

def main [] {
    let payload = (read-payload)
    let target = ($payload | get path? | default "") | str trim
    if $target == "" {
        print (emit-result (err-result "Missing required parameter: path"))
    } else {
        let r = (^sh -c $"cd ($target) && NO_COLOR=1 timeout 60 bunx fallow health --complexity -f json" | complete)
        let stdout = ($r.stdout? | default "") | str trim
        let stderr = ($r.stderr? | default "") | str trim
        let code = ($r.exit_code? | default 1)
        # Parse stdout only: the stderr gate-failure line (e.g. "[X] Exit code 1...") would corrupt the JSON if concatenated.
        let is_json = (try { let _ = ($stdout | from json); true } catch { false })
        if $is_json {
            let md = (render-fallow-md $stdout $target)
            print (emit-result (ok-result $md {path: $target, kind: "health", format: "markdown", section: "complexity"}))
        } else {
            let out = (($stdout + "\n" + $stderr) | str trim)
            print (emit-result (err-result $out {path: $target, exit_code: $code}))
        }
    }
}
