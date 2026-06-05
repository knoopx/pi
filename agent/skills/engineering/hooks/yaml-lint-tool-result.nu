#!/usr/bin/env nu

const LIB = (path self | path dirname | path join ".." "lib")
source ($LIB | path join "file-extension.nu")
source ($LIB | path join "hook-file-paths.nu")

def yq-cmd [] {
    let store = "/nix/store/dmcm5z66qrywifn6aymsdhfx6rdiazpy-yq-go-4.53.3/bin/yq"
    let ref = "github:NixOS/nixpkgs/2c423e03bbafcff28bfadc6781a4a8257f205cb5#yq-go"
    if (try {
        $store | open --raw | ignore
        true
    } catch { false }) { $store } else { $ref }
}

def yq-lint [file] {
    let yq = yq-cmd
    let slash = "/"
    if ($yq | str starts-with $slash) {
        (^timeout 15s $yq "." $file) | complete
    } else {
        (^timeout 15s nix run $yq "." $file) | complete
    }
}

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if ($tool != null) and ($tool in ["write" "edit"]) {
        let paths = extract-path $payload.event
        for file in $paths {
            let ext = (file-extension $file)
            if $ext in ["yaml" "yml"] {
                let r = yq-lint $file
                if $r.exit_code != 0 {
                    let lines = ($r.stderr + "\n" + $r.stdout) | lines | uniq | first 50
                    if ($lines | length) > 0 {
                        let msg = "yaml-lint for " + $file + ":\n" + ($lines | str join "\n")
                        {
                            content: [
                                {type: "text", text: $msg}
                            ]
                            isError: true
                        } | to json | print
                    }
                }
            }
        }
    }
} catch { null }
}
