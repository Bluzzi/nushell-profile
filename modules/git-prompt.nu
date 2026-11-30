# Git prompt in plain words, e.g. app on main ↑2 staged ~1 changed +1 -1.
# It runs one git status per prompt, and no git process at all outside a repository.

# Status letters, by the counter they feed.
const change_kinds = {A: added, M: modified, R: modified, C: modified, T: modified, D: deleted}

# Operations in progress, each recognised by a file in the Git directory. The first match wins.
const operations = [
    [file name];
    [rebase-merge 'rebase']
    [rebase-apply/rebasing 'rebase']
    [rebase-apply/applying 'am']
    [rebase-apply 'am/rebase']
    [MERGE_HEAD 'merge']
    [CHERRY_PICK_HEAD 'cherry-pick']
    [REVERT_HEAD 'revert']
    [BISECT_LOG 'bisect']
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
    [added modified deleted] | each {|kind| [$kind ($kinds | where $it == $kind | length)] } | into record
}

# Read git status --porcelain=v2 --branch: the branch headers, change counts for
# the index and the working tree, and the number of conflicts.
export def parse-status [output: string] {
    let lines = ($output | lines)
    let header = ($lines
        | parse --regex '^# branch\.(?<key>\S+) (?<value>.*)$'
        | reduce --fold {} {|row, header| $header | upsert $row.key $row.value })
    let ab = ($header.ab? | default '' | parse --regex '^\+(?<ahead>\d+) -(?<behind>\d+)$' | get -o 0)
    # Tracked changes start with "1 XY" or "2 XY" (renamed): X is the index side, Y
    # the working tree side. Conflicts start with "u " and are only counted as such.
    let tracked = ($lines | where $it =~ '^[12] ')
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
        conflicts: ($lines | where $it starts-with 'u ' | length)
    }
}

def detached-name [oid: string] {
    let tags = (try { ^git --no-optional-locks tag --points-at HEAD | complete | get stdout | lines | str join ' ' } catch { '' })
    if ($tags | is-not-empty) {
        $"tag ($tags)"
    } else if ($oid | str length) >= 7 {
        $"commit ($oid | str substring 0..<7)"
    } else { 'unknown' }
}

# The branch, and the operation in progress with its step or null, e.g.
# {branch: feature, operation: 'rebase 2/5'}.
export def head-state [status: record, git_dir: string] {
    let read = {|file| first-line ($git_dir | path join $file) }
    let name = ($operations | where {|op| $git_dir | path join $op.file | path exists } | get -o 0.name)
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
    {branch: $branch, operation: (if $name != null { $name + $progress })}
}

# A labelled group of nonzero counts, e.g. staged +1 ~2, or null without changes.
def changes [label: string, counts: record, color: string] {
    let parts = ([[sign count]; ['+' $counts.added] ['~' $counts.modified] ['-' $counts.deleted]]
        | where count > 0
        | each {|part| $"($part.sign)($part.count)" })
    if ($parts | is-not-empty) { span $"($label) ($parts | str join ' ')" $color }
}

# Render the status, e.g. on main ↓3 ↑2 staged ~1 conflicts 1.
export def render-status [status: record] {
    let tracking = if $status.gone {
        '×'
    } else {
        [(if $status.behind > 0 { $"↓($status.behind)" }) (if $status.ahead > 0 { $"↑($status.ahead)" })]
        | compact
        | str join ' '
    }
    let head = ([
        (span 'on' dark_gray)
        (span $status.branch cyan)
        (if ($tracking | is-not-empty) { span $tracking purple })
        (if $status.operation != null { span $"\(($status.operation)\)" red })
    ] | compact | str join ' ')
    [
        $head
        (changes staged $status.index green)
        (changes changed $status.working yellow)
        (if $status.conflicts > 0 { span $"conflicts ($status.conflicts)" red })
    ] | compact | str join ' '
}

# The path from the repository folder onwards, then the Git status.
export def main [] {
    let repo = if (which git | is-not-empty) { find-repo $env.PWD }
    if $repo == null { return $env.PWD }

    let output = (try {
        ^git --no-optional-locks status --porcelain=v2 --branch -unormal | complete | get stdout
    } catch { '' })
    let status = (parse-status $output)
    let status = ($status | merge (head-state $status $repo.git_dir))
    let location = (try { $env.PWD | path relative-to ($repo.root | path dirname) } catch { $env.PWD })
    $"(span $location light_gray) (render-status $status)"
}
