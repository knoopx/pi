#!/usr/bin/env nu

def read-payload [] {
    let raw = (try { ^cat | from json } catch {|err|
        let m = "subtask-write: malformed payload (stdin did not parse as JSON: " + ($err.msg | into string) + ")"
        error make { msg: $m }
    })
    if ($raw | describe | str starts-with "record") { $raw } else {
        let m = (
            "subtask-write: malformed payload (expected a JSON record, got " + ($raw | describe | into string) + ")"
        )
        error make {msg: $m}
    }
}

def resolve-session-id [p] {
    let param = (
        $p
        | get params?
        | default {}
        | get session_id?
        | default ""
        | into string
        | str trim
    )
    if ($param | is-empty) {
        let ctx = (
            $p
            | get context?
            | default {}
            | get sessionManager?
            | default {}
            | get sessionId?
            | default ""
            | into string
            | str trim
        )
        if ($ctx | is-empty) {
            ""
        } else { $ctx }
    } else { $param }
}

def snapshot-file [session: string] {
    let xdg = (
        try {
            $env.XDG_STATE_HOME | into string
        } catch { null }
    )
    let root = (
        if $xdg == null or ($xdg | is-empty) {
            $env.HOME | path join ".local" "state"
        } else { $xdg }
    )
    $root | path join "pi" $session "subtasks.json"
}

def write-snapshot [session: string, subtasks: list<any>] {
    let f = (snapshot-file $session)
    mkdir ($f | path dirname)
    {subtasks: $subtasks} | to json | save -f $f
    $f
}

def json-quote [s] {
    $s | into string | to json
}

def content-error [it] {
    let c = $it | get content? | default null
    if ($c | describe | str starts-with "string") { ($c | str trim | is-empty) } else { true }
}

def trimmed-content [it] {
    $it | get content? | default null | if $in == null { null } else { $in | into string | str trim }
}

def duplicate-content [subtasks: list<any>] {
    let cs = $subtasks | each {|it| trimmed-content $it} | where {|c| $c != null }
    (
        $cs
        | each {|c| if (($cs | where {|x| $x == $c} | length) > 1) { $c } else { null } }
        | compact
        | first
        | default null
    )
}

def status-error [it] {
    let s = $it | get status? | default null
    if ($s | describe | str starts-with "string") { ($s in ["pending" "in_progress" "completed"]) == false } else { true }
}

def agent-error [it] {
    let a = $it | get agent? | default null
    if ($a | describe | str starts-with "string") { ($a | str trim | is-empty) } else { true }
}

def final-report-error [it] {
    let c = (trimmed-content $it)
    if $c == null { false } else { ($c =~ '(?i)^(.*\s)?(compose|write|deliver|prepare|generate|craft|produce)\s+(the\s+)?final\s+(itemized\s+)?(report|response)') }
}

def drop-final-report [subtasks] {
    if (is-array $subtasks) { ($subtasks | where {|it| (final-report-error $it) == false }) } else { $subtasks }
}

def any-final-report-fail [subtasks: list<any>] {
    (
        $subtasks
        | each {|it| final-report-error $it }
        | where {|b| $b == true }
        | is-empty
    ) == false
}

def final-report-contents [subtasks: list<any>] {
    ($subtasks | each {|it| if (final-report-error $it) { (trimmed-content $it) } else { null } } | compact)
}

def vcs-check-error [it] {
    let c = (trimmed-content $it)
    if $c == null { false } else { ($c =~ '(?i)\b(jj|git|jujutsu)\b') }
}

def any-vcs-fail [subtasks: list<any>] {
    (
        $subtasks
        | each {|it| vcs-check-error $it }
        | where {|b| $b == true }
        | is-empty
    ) == false
}

def vcs-contents [subtasks: list<any>] {
    ($subtasks | each {|it| if (vcs-check-error $it) { (trimmed-content $it) } else { null } } | compact)
}

def any-content-fail [subtasks: list<any>] {
    (
        $subtasks
        | each {|it| content-error $it }
        | where {|b| $b == true }
        | is-empty
    ) == false
}

def any-status-fail [subtasks: list<any>] {
    (
        $subtasks
        | each {|it| status-error $it }
        | where {|b| $b == true }
        | is-empty
    ) == false
}

def any-agent-fail [subtasks: list<any>] {
    (
        $subtasks
        | each {|it| agent-error $it }
        | where {|b| $b == true }
        | is-empty
    ) == false
}

def first-error [subtasks: list<any>] {
    let dup = (duplicate-content $subtasks)
    let dup_q = (if $dup != null { (json-quote $dup) } else { null })
    let vcs = (vcs-contents $subtasks)
    let vcs_q = (if ($vcs | is-empty) { null } else { ($vcs | str join ", ") })
    [
        (
            if (any-content-fail $subtasks) { "content must be a non-empty string" } else { null }
        )
        (
            if $dup_q != null { $"duplicate content: ($dup_q)" } else { null }
        )
        (
            if (any-status-fail $subtasks) { "status must be one of: pending, in_progress, completed" } else { null }
        )
        (
            if (any-agent-fail $subtasks) { "agent must be a non-empty string" } else { null }
        )
        (
            if $vcs_q != null { "content names a VCS check (jj/git): " + $vcs_q + " -- VCS operations are the user's domain (protocol-rule vcs-is-user-concern); remove VCS steps from the subtask list" } else { null }
        )
    ] | compact | first | default null
}

def counts [subtasks: list<any>] {
    {
        pending: ($subtasks | where {|t| $t.status == "pending"} | length)
        inProgress: ($subtasks | where {|t| $t.status == "in_progress"} | length)
        completed: ($subtasks | where {|t| $t.status == "completed"} | length)
    }
}

def render-items [subtasks: list<any>] {
    ($subtasks | enumerate | each {|r|
        { index: ($r.index + 1), status: ($r.item.status | into string), agent: ($r.item | get agent? | default ""), content: ($r.item | get content? | default "") }
    } | to md)
}

def is-array [v] {
    let d = $v | describe | into string
    (($d | str starts-with "list") or ($d | str starts-with "table"))
}

def parse-subtasks [raw] {
    if ($raw | is-empty) {
        null
    } else {
        if (is-array $raw) { $raw } else {
            try {
                $raw | into string | from json
            } catch {|err| {
                malformed: ($err.msg | into string)
            } }
        }
    }
}

def not-list-error [raw] {
    if ($raw | is-empty) {
        "missing required parameter 'subtasks'"
    } else {
        "'subtasks' must be an array of {content, status, agent} items"
    }
}

def input-error [raw, subtasks] {
    if (is-array $subtasks) { (first-error $subtasks) } else { (not-list-error $raw) }
}

def active-subtask [subtasks: list<any>] {
    let in_prog = (
        $subtasks
        | where {|t| ($t | get status? | default "") == "in_progress"}
        | first
    )
    if $in_prog != null { $in_prog } else { ($subtasks | where {|t| ($t | get status? | default "") == "pending"} | first) }
}

def subtask-title [subtasks: list<any>] {
    let active = (active-subtask $subtasks)
    if $active == null {
        null
    } else {
        let agent = (
            $env
            | get PI_AGENT_NAME?
            | default ""
            | into string
            | str trim
        )
        let content = (
            $active
            | get content?
            | default ""
            | into string
            | str replace (char newline) " "
            | str trim
            | str substring 0..19 --grapheme-clusters
        )
        if ($agent | is-empty) { $content } else { ($agent + ": " + $content) }
    }
}

def set-kitty-tab-title [title] {
    let win = $env | get KITTY_WINDOW_ID? | default ""
    if ($win | is-empty) {
        null
    } else if $title == null {
        null
    } else if ($title | is-empty) {
        null
    } else if (try { which kitten } catch { null }) == null {
        null
    } else {
        try {
            let tabs = (
                ^kitten "@" ls
                | complete
                | get stdout
                | from json
            )
            let tab = ($tabs | each {|w| $w | get tabs? | default [] } | flatten | where {|t|
                let wins = $t | get windows? | default []
                ($wins | each {|w| ($w | get id? | default "" | into string) } | any {|id| $id == $win})
            } | first | default null)
            if $tab != null {
                ^kitten "@" set-tab-title --match $"id:($tab | get id | into string)" $title | complete | ignore
            } else {
                ^kitten "@" set-window-title --temporary --match $"id:($win)" $title | complete | ignore
            }
        } catch { null }
    }
}

def main [] {
let payload = (read-payload)
let session = (resolve-session-id $payload)
let raw = (
    $payload
    | get params?
    | default {}
    | get subtasks?
    | default null
)
let subtasks = (parse-subtasks $raw)
let subtasks = (drop-final-report $subtasks)
let error = (input-error $raw $subtasks)
if ($session | is-empty) {
    {
        content: [{type: "text", text: "subtask-write: missing session id (params.session_id omitted and context.sessionManager.sessionId missing)"}]
        details: {status: "error", message: "missing session id"}
    } | to json | print
    exit 0
}
if $error != null {
    {
        content: [{type: "text", text: $error}]
        details: {status: "error", message: $error}
    } | to json | print
    exit 0
} else {
    let c = (counts $subtasks)
    let items = (render-items $subtasks)
    let path = (write-snapshot $session $subtasks)
    set-kitty-tab-title (subtask-title $subtasks) | ignore
    {
        content: [
            {type: "text", text: $items}
        ]
        details: {
            subtasks: $subtasks
            counts: $c
            snapshot: $path
            status: "ok"
            note: $"Updated subtask list: ($c.pending) pending, ($c.inProgress) in progress, ($c.completed) completed."
        }
    } | to json | print
}
}
