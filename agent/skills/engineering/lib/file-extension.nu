export def file-extension [path] {
    if ($path | split row "." | length) > 1 {
        $path | split row "." | last
    } else { "" }
}
