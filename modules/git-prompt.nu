# Git prompt ported from the PowerShell profile, which mirrored posh-git's
# Write-VcsStatus. It runs one git status per prompt, and no git process at all
# outside a repository.

# Status letters, by the counter they feed.
const change_kinds = {A: added, M: modified, R: modified, C: modified, D: deleted, U: unmerged}

# Operations in progress, each recognised by a file in the Git directory. The first match wins.
const operations = [
    [file suffix];
    [rebase-merge/interactive '|REBASE-i']
    [rebase-merge '|REBASE-m']
    [rebase-apply/rebasing '|REBASE']
    [rebase-apply/applying '|AM']
    [rebase-apply '|AM/REBASE']
    [MERGE_HEAD '|MERGING']
    [CHERRY_PICK_HEAD '|CHERRY-PICKING']
    [REVERT_HEAD '|REVERTING']
    [BISECT_LOG '|BISECTING']
]

def span [text: string, color: string] {
    if ($text | is-empty) { '' } else { $"(ansi $color)($text)(ansi reset)" }
}

def first-line [file: path] {
    try { open --raw $file | decode utf-8 | lines | get 0? | default '' } catch { '' }
}

# The worktree root and Git directory of the repository holding a directory, or
# null. A .git file (worktree, submodule) names the Git directory, possibly relative to it.
export def find-repo [directory: string] {
    if ($env.GIT_DIR? | is-not-empty) {
        let git_dir = ($env.GIT_DIR | str trim | path expand)
        return {root: ($env.GIT_WORK_TREE? | default ($git_dir | path dirname) | path expand), git_dir: $git_dir}
    }
    mut dir = $directory
    loop {
        let dot_git = ($dir | path join .git)
        match ($dot_git | path type) {
            dir => { return {root: $dir, git_dir: $dot_git} }
            file => {
                let target = (first-line $dot_git | parse --regex '^gitdir: (?<dir>.+)$' | get -o 0.dir)
                if $target != null { return {root: $dir, git_dir: ($dir | path join $target | path expand)} }
            }
            _ => {}
        }
        let parent = ($dir | path dirname)
        if ($parent | is-empty) or $parent == $dir { return null }
        $dir = $parent
    }
}

def count-changes [codes: list<string>] {
    let kinds = ($codes | each {|code| $change_kinds | get -o $code } | compact)
    [added modified deleted unmerged] | each {|kind| [$kind ($kinds | where $it == $kind | length)] } | into record
}

# Read git status --porcelain=v2 --branch: the branch headers, and change counts
# for the index and the working tree.
export def parse-status [output: string] {
    let lines = ($output | lines)
    let header = ($lines
        | parse --regex '^# branch\.(?<key>\S+) (?<value>.*)$'
        | reduce --fold {} {|row, header| $header | upsert $row.key $row.value })
    let ab = ($header.ab? | default '' | parse --regex '^\+(?<ahead>\d+) -(?<behind>\d+)$' | get -o 0)
    # Tracked changes start with "1 XY", "2 XY" (renamed) or "u XY" (unmerged):
    # X is the index side, Y the working tree side.
    let tracked = ($lines | where $it =~ '^[12u] ')
    let untracked = ($lines | where $it starts-with '? ' | each { 'A' })
    {
        head: ($header.head? | default '')
        oid: ($header.oid? | default '')
        upstream: ($header.upstream? | default '')
        ahead: ($ab.ahead? | default 0 | into int)
        behind: ($ab.behind? | default 0 | into int)
        # Git leaves out branch.ab when the upstream branch no longer exists.
        gone: ($header.upstream? != null and $header.ab? == null)
        index: (count-changes ($tracked | each { str substring 2..2 }))
        working: (count-changes (($tracked | each { str substring 3..3 }) ++ $untracked))
    }
}

def detached-name [oid: string] {
    let tags = (try { ^git --no-optional-locks tag --points-at HEAD | complete | get stdout | lines | str join ' ' } catch { '' })
    let name = if ($tags | is-not-empty) {
        $tags
    } else if ($oid | str length) >= 7 {
        ($oid | str substring 0..<7) + '...'
    } else { 'unknown' }
    $"\(($name)\)"
}

# Branch name with the operation in progress, e.g. feature|REBASE-i 2/5.
export def branch-name [status: record, git_dir: string] {
    let read = {|file| first-line ($git_dir | path join $file) }
    let operation = ($operations | where {|op| $git_dir | path join $op.file | path exists } | get -o 0.suffix | default '')
    # rebase-merge and rebase-apply never exist together, so joining their files reads the one in use.
    let rebased = ((do $read rebase-merge/head-name) + (do $read rebase-apply/head-name) | str replace --regex '^refs/heads/' '')
    let step = (do $read rebase-merge/msgnum) + (do $read rebase-apply/next)
    let total = (do $read rebase-merge/end) + (do $read rebase-apply/last)
    let progress = if ($step | is-not-empty) and ($total | is-not-empty) { $" ($step)/($total)" } else { '' }
    let branch = if ($rebased | is-not-empty) {
        $rebased
    } else if $status.head not-in ['' '(detached)'] {
        $status.head
    } else { detached-name $status.oid }
    $branch + $operation + $progress
}

def changes [counts: record, color: string] {
    let unmerged = if $counts.unmerged > 0 { $" !($counts.unmerged)" } else { '' }
    span $" +($counts.added) ~($counts.modified) -($counts.deleted)($unmerged)" $color
}

def has-changes [counts: record] { ($counts | values | math sum) > 0 }

# Render the bracketed status, e.g. [main ≡ +1 ~0 -0 !].
export def render-status [status: record] {
    let diverged = $status.ahead > 0 and $status.behind > 0
    let color = if $diverged { 'light_yellow' } else if $status.behind > 0 { 'light_red' } else { 'light_green' }
    let tracking = if ($status.upstream | is-empty) {
        ''
    } else if $status.gone {
        ' ×'
    } else if $diverged {
        $" ↓($status.behind) ↑($status.ahead)"
    } else if $status.behind > 0 {
        $" ↓($status.behind)"
    } else if $status.ahead > 0 {
        $" ↑($status.ahead)"
    } else { ' ≡' }
    let index = (has-changes $status.index)
    let working = (has-changes $status.working)
    [
        (span '[' dark_gray)
        (span $"($status.branch_name)($tracking)" $color)
        (if $index { changes $status.index green })
        (if $index and $working { span ' |' light_yellow })
        (if $working { (changes $status.working red) + (span ' !' red) } else if $index { span ' ~' light_cyan })
        (span ']' dark_gray)
    ] | compact | str join ''
}

# The path from the repository folder onwards, then the Git status.
export def main [] {
    let repo = if (which git | is-not-empty) { find-repo $env.PWD }
    if $repo == null { return $env.PWD }

    let output = (try {
        ^git --no-optional-locks status --porcelain=v2 --branch -unormal | complete | get stdout
    } catch { '' })
    let status = (parse-status $output)
    let status = ($status | insert branch_name (branch-name $status $repo.git_dir))
    let location = (try { $env.PWD | path relative-to ($repo.root | path dirname) } catch { $env.PWD })
    $"(span $location light_gray) (render-status $status)"
}
