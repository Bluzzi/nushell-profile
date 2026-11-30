# Local branches whose upstream branch no longer exists, except those checked out in a worktree.
def gone-branches [] {
    ^git for-each-ref '--format=%(refname:lstrip=2)%09%(upstream:track)%09%(worktreepath)' refs/heads
    | lines
    | each {|line|
        let fields = ($line | split row "\t")
        {branch: $fields.0, track: $fields.1, worktree: $fields.2}
    }
    | where track == '[gone]' and worktree == ''
    | get branch
}

# Fetch, then delete the local branches whose remote branch was deleted.
# Git keeps the branches holding unmerged commits, including squash-merged ones.
export def main [
    --dry-run # List the branches without deleting them.
    --force # Also delete the branches Git considers unmerged: their commits may be lost.
]: nothing -> table<branch: string, result: string> {
    ^git fetch --all --prune --quiet
    let flag = if $force { '-D' } else { '-d' }
    gone-branches | each {|branch|
        let result = if $dry_run {
            'would be deleted'
        } else {
            let deletion = (^git branch $flag -- $branch | complete)
            if $deletion.exit_code == 0 { 'deleted' } else { $"kept: ($deletion.stderr | lines | first)" }
        }
        {branch: $branch, result: $result}
    }
}
