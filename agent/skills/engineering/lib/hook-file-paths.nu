
export def extract-path [event] {
    if ($event.input?.path? | describe) == "string" { [$event.input?.path?] } else { [] }
}

export def extract-paths [details] {
    if $details == null {
        []
    } else if $details.paths? != null {
        if ($details.paths? | describe) == "string" {
            [$details.paths?]
        } else {
            $details.paths? | where {|p| ($p | describe) == "string" }
        }
    } else {
        $details
        | transpose key value
        | where {|r| $r.value != null and (($r.value | describe) | str starts-with "list") }
        | where {|r| $r.value | all {|x| ($x | describe) == "string" } }
        | get value
        | default []
        | flatten
    }
}
