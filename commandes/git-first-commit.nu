# Print the first commit on the current branch that is absent from origin's default branch.
export def main [] {
    let branch = (^git symbolic-ref --quiet HEAD | complete)
    if $branch.exit_code != 0 {
        error make {msg: 'No current Git branch'}
    }

    let remote_head = (^git symbolic-ref --quiet refs/remotes/origin/HEAD | complete)
    if $remote_head.exit_code != 0 {
        error make {msg: 'Missing origin/HEAD. Run git remote set-head origin --auto after fetching.'}
    }
    let base = ($remote_head.stdout | str trim)
    if (^git rev-parse --verify --quiet $base | complete).exit_code != 0 {
        error make {msg: $"Missing default branch reference ($base). Fetch origin first."}
    }
    let current = ($branch.stdout | str trim)
    let commits = (^git rev-list --reverse --topo-order $"($base)..($current)" | complete)
    if $commits.exit_code != 0 {
        error make {msg: ($commits.stderr | str trim)}
    }
    let first_commit = ($commits.stdout | lines | first | default '')
    if ($first_commit | is-empty) {
        error make {msg: 'The current branch has no commits of its own'}
    }
    $first_commit
}
