#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "markdown.nu")
source ($ROOT_LIB | path join "cache.nu")


def parse-url [source: string] {
    let u = $source | url parse
    let host = ($u | get host? | default "" | str lowercase)

    # Raw file URLs: raw.githubusercontent.com/{owner}/{repo}/{ref}/{path}
    if $host == "raw.githubusercontent.com" {
        let parts = ($u | get path? | default "" | split row "/" | skip 1)
        {
            kind: "file"
            owner: ($parts | get 0)
            repo: (($parts | get 1? | default "") | str replace ".git" "")
            branch: ($parts | get 2? | default "HEAD")
            path: ($parts | skip 3 | str join "/")
        }
    } else {
        let path = ($source
        | str replace "https://github.com/" ""
        | str replace "http://github.com/" "")

        let parts = $path | split row "/"

        if ($path | str starts-with "search?") {
            let params = (
                $source
                | url parse
                | get query?
                | default ""
                | from url
            )
            let q = $params | get q? | default ""
            let type_val = $params | get type? | default "repositories"
            {kind: "search", query: $q, type: $type_val}
        } else {
            let owner = $parts | get 0
            let repo = $parts | get 1?
            if $repo == null or $repo == "" {
                {kind: "user", owner: $owner}
            } else {
                let repo_clean = $repo | str replace ".git" ""
                let rest = $parts | skip 2
                if ($rest | length) == 0 {
                    {kind: "repo", owner: $owner, repo: $repo_clean}
                } else {
                    (parse-github-section $owner $repo_clean $rest)
                }
            }
        }
    }
}

def parse-github-section [owner: string, repo: string, rest: list<any>] {
    let section = $rest | get 0
    match $section {
        "blob" => {
            let branch = $rest | get 1? | default "HEAD"
            let file_path = $rest | skip 2 | str join "/"
            {
                kind: "file"
                owner: $owner
                repo: $repo
                branch: $branch
                path: $file_path
            }
        }
        "tree" => {
            let branch = $rest | get 1? | default "HEAD"
            let dir_path = $rest | skip 2 | str join "/"
            {
                kind: "tree"
                owner: $owner
                repo: $repo
                branch: $branch
                path: $dir_path
            }
        }
        "pull" => {
            let num = $rest | get 1? | default "1"
            {
                kind: "pr"
                owner: $owner
                repo: $repo
                number: $num
            }
        }
        "issues" => {
            let num = $rest | get 1? | default "1"
            {
                kind: "issue"
                owner: $owner
                repo: $repo
                number: $num
            }
        }
        "releases" => {
            if ($rest | length) > 1 and (($rest | get 1?) == "tag") {
                let tag = $rest | skip 2 | str join "/"
                {
                    kind: "release"
                    owner: $owner
                    repo: $repo
                    tag: $tag
                }
            } else {
                {kind: "releases", owner: $owner, repo: $repo}
            }
        }
        "commit" => {
            let sha = $rest | skip 1 | str join "/"
            {
                kind: "commit"
                owner: $owner
                repo: $repo
                sha: $sha
            }
        }
        _ => {
            let path = $rest | str join "/"
            {
                kind: "tree"
                owner: $owner
                repo: $repo
                branch: "HEAD"
                path: $path
            }
        }
    }
}


def fetch-repo [owner: string, repo: string] {
    let r = (
        capture-check (
            ^gh repo view $"($owner)/($repo)" --json name,description,stargazerCount,forkCount,primaryLanguage,homepageUrl,url,visibility
            | complete
        ) "gh repo view"
    )
    let data = $r.stdout | from json
    keyvalue-markdown-table {
        kind: "repo"
        name: $data.name
        description: (markdown-cell-safe ($data.description | default ""))
        stars: ($data.stargazerCount | default 0 | into string)
        forks: ($data.forkCount | default 0 | into string)
        language: ($data.primaryLanguage | get name? | default "")
        homepage: ($data.homepageUrl | default "")
        url: $data.url
        visibility: ($data.visibility | default "")
    }
}

def fetch-file [
    owner: string
    repo: string
    branch: string
    path: string
] {
    let api_path = $"repos/($owner)/($repo)/contents/($path)"
    let ref = $branch | str replace "HEAD" ""
    let endpoint = (if $ref != "" { $"($api_path)?ref=($ref)" } else { $api_path })
    let r = (
        capture-check (^gh api $endpoint --jq '{name, size, content, encoding}' | complete) "gh api file"
    )
    let data = $r.stdout | from json
    if $data.content? != null {
        let decoded = $data.content | str replace "\n" "" | ^base64 -d
        let table = (
            [
                {
                    name: $data.name
                    size: ($data.size | into string)
                    type: "file"
                    path: $path
                }
            ]
            | to md
        )
        $table + (char nl) + (char nl) + $decoded
    } else {
        let table = (
            [
                {
                    name: ($data.name | default "")
                    size: ""
                    type: ($data.type | default "")
                    path: $path
                }
            ]
            | to md
        )
        $table + (char nl) + (char nl) + ($r.stdout | into string)
    }
}

def fetch-tree [
    owner: string
    repo: string
    branch: string
    path: string
] {
    let ref = $branch | str replace "HEAD" ""
    let base = $"repos/($owner)/($repo)/contents"
    let endpoint = (if $path != "" {
    let p = $"($base)/($path)"
    if $ref != "" { $"($p)?ref=($ref)" } else { $p }
  } else {
    if $ref != "" { $"($base)?ref=($ref)" } else { $base }
  })
    let r = capture-check (^gh api $endpoint | complete) "gh api tree"
    let items = $r.stdout | from json
    ranked-markdown-table ($items | each {|i| { path: $i.path, type: $i.type, size: ($i.size | default "" | into string) } })
}

def fetch-pr [owner: string, repo: string, number: string] {
    let r = (
        capture-check (
            ^gh pr view $number --repo $"($owner)/($repo)" --json title,state,author,createdAt,body,mergedAt
            | complete
        ) "gh pr view"
    )
    let data = $r.stdout | from json
    keyvalue-markdown-table {
        kind: "pr"
        title: (markdown-cell-safe ($data.title | default ""))
        state: ($data.state | default "")
        author: ($data.author | get login? | default "")
        created_at: ($data.createdAt | default "")
        body: (markdown-cell-safe ($data.body | default ""))
        merged_at: ($data.mergedAt | default "")
    }
}

def fetch-issue [owner: string, repo: string, number: string] {
    let r = (
        capture-check (
            ^gh issue view $number --repo $"($owner)/($repo)" --json title,state,body,author,createdAt,comments
            | complete
        ) "gh issue view"
    )
    let data = $r.stdout | from json
    keyvalue-markdown-table {
        kind: "issue"
        title: (markdown-cell-safe ($data.title | default ""))
        state: ($data.state | default "")
        author: ($data.author | get login? | default "")
        created_at: ($data.createdAt | default "")
        body: (markdown-cell-safe ($data.body | default ""))
        comments: ($data.comments | default "")
    }
}

def fetch-release [owner: string, repo: string, tag: string] {
    let r = (
        capture-check (
            ^gh release view $tag --repo $"($owner)/($repo)" --json name,tagName,body,publishedAt
            | complete
        ) "gh release view"
    )
    let data = $r.stdout | from json
    keyvalue-markdown-table {
        kind: "release"
        name: (markdown-cell-safe ($data.name | default ""))
        tag: ($data.tagName | default "")
        published_at: ($data.publishedAt | default "")
        body: (markdown-cell-safe ($data.body | default ""))
    }
}

def fetch-releases-list [owner: string, repo: string] {
    let r = (
        capture-check (
            ^gh release list --repo $"($owner)/($repo)" --json name,tagName,publishedAt --limit 10
            | complete
        ) "gh release list"
    )
    let items = $r.stdout | from json
    ranked-markdown-table ($items | each {|i| { name: $i.name, tag: $i.tagName, published_at: $i.publishedAt } })
}

def fetch-commit [owner: string, repo: string, sha: string] {
    let r = (
        capture-check (
            ^gh api $"repos/($owner)/($repo)/commits/($sha)" --jq '{message: .commit.message, author: {name: .commit.author.name, date: .commit.author.date}, sha: .sha, files: [.files[] | {filename, status, additions, deletions}]}'
            | complete
        ) "gh api commit"
    )
    let data = $r.stdout | from json
    let files = (try {
    $data.files | each {|f| $"($f.filename) ($f.status) +($f.additions | into string) -($f.deletions | into string)" } | str join "; "
  } catch { "" })
    keyvalue-markdown-table {
        kind: "commit"
        sha: $data.sha
        message: (markdown-cell-safe ($data.message | default ""))
        author: ($data.author | get name? | default "")
        date: ($data.author | get date? | default "")
        files: (markdown-cell-safe $files)
    }
}

def fetch-search [query: string, type: string] {
    match $type {
        "code" => {
            let r = (
                capture-check (
                    ^gh search code $query --json repository,path --limit 20
                    | complete
                ) "gh search"
            )
            let items = $r.stdout | from json
            ranked-markdown-table ($items | each {|i| { repo: ($i.repository | get fullName? | default ""), path: $i.path } })
        }
        "issues" => {
            let r = (
                capture-check (
                    ^gh search issues $query --json title,state,owner,repository,number --limit 20
                    | complete
                ) "gh search"
            )
            let items = $r.stdout | from json
            ranked-markdown-table ($items | each {|i| { title: (markdown-cell-safe ($i.title | default "")), state: $i.state, owner: ($i.owner | get login? | default ""), repo: ($i.repository | get fullName? | default ""), number: ($i.number | into string) } })
        }
        "commits" => {
            let r = (
                capture-check (
                    ^gh search commits $query --json sha,repository,author --limit 20
                    | complete
                ) "gh search"
            )
            let items = $r.stdout | from json
            ranked-markdown-table ($items | each {|i| { sha: $i.sha, repo: ($i.repository | get fullName? | default ""), author: ($i.author | get login? | default "") } })
        }
        "users" => {
            let r = (
                capture-check (
                    ^gh search users $query --json login,public_repos,followers --limit 20
                    | complete
                ) "gh search"
            )
            let items = $r.stdout | from json
            ranked-markdown-table ($items | each {|i| { login: $i.login, public_repos: ($i.public_repos | default 0 | into string), followers: ($i.followers | default 0 | into string) } })
        }
        _ => {
            let r = (
                capture-check (
                    ^gh search repos $query --json name,description,stargazersCount,language,owner --limit 20
                    | complete
                ) "gh search"
            )
            let items = $r.stdout | from json
            ranked-markdown-table ($items | each {|i| { name: $i.name, description: (markdown-cell-safe ($i.description | default "")), stars: ($i.stargazersCount | default 0 | into string), language: ($i.language | default ""), owner: ($i.owner | get login? | default "") } })
        }
    }
}

def fetch-user [owner: string] {
    let r = (
        capture-check (
            ^gh api $"users/($owner)" --jq '{login, name, bio, public_repos, followers, following, created_at}'
            | complete
        ) "gh api user"
    )
    let data = $r.stdout | from json
    keyvalue-markdown-table {
        kind: "user"
        login: $data.login
        name: ($data.name | default "")
        bio: (markdown-cell-safe ($data.bio | default ""))
        public_repos: ($data.public_repos | default 0 | into string)
        followers: ($data.followers | default 0 | into string)
        following: ($data.following | default 0 | into string)
        created_at: ($data.created_at | default "")
    }
}


def convert [source: string] {
    let parsed = (parse-url $source)
    match $parsed.kind {
        "repo" => { fetch-repo $parsed.owner $parsed.repo }
        "file" => { fetch-file $parsed.owner $parsed.repo $parsed.branch $parsed.path }
        "tree" => { fetch-tree $parsed.owner $parsed.repo $parsed.branch $parsed.path }
        "pr" => { fetch-pr $parsed.owner $parsed.repo $parsed.number }
        "issue" => { fetch-issue $parsed.owner $parsed.repo $parsed.number }
        "release" => { fetch-release $parsed.owner $parsed.repo $parsed.tag }
        "releases" => { fetch-releases-list $parsed.owner $parsed.repo }
        "commit" => { fetch-commit $parsed.owner $parsed.repo $parsed.sha }
        "search" => { fetch-search $parsed.query $parsed.type }
        "user" => { fetch-user $parsed.owner }
        _ => { error make {msg: $"Unsupported GitHub URL type: ($parsed.kind)"} }
    }
}

def is-github-url [source: string] {
    let host = ($source | url parse | get host? | default "" | str lowercase)
    $host == "github.com" or $host == "raw.githubusercontent.com"
}

def main [] {
    let payload = (read-payload)
    let source = $payload.source? | default null
    if $source == null or ($source | str trim) == "" {
        print (
            emit-result (err-result "Missing required parameter: source")
        )
    } else if not (is-github-url $source) {
        let err = $"Not a GitHub URL: ($source)"
        print (
            emit-result (err-result $err)
        )
    } else {
        let cached = (cache-get $source)
        if $cached != null {
            print (
                emit-result (build-result $cached {source: $source, cached: true})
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
                    emit-result (build-result $res.text {source: $source, cached: false})
                )
            } else {
                print (
                    emit-result (build-result $res.text {source: $source, exit_code: 1, error: $res.error})
                )
            }
        }
    }
}
