
export def clean-json-safe [s: string] {
    $s | str replace -r -a '[\x01-\x08\x0B\x0C\x0E-\x1F\x7F]' ''
}
