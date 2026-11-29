# Git prompt ported from the PowerShell profile, which mirrored posh-git's
# Write-VcsStatus. It runs one git status per prompt, and no git process at all
# outside a repository.

# posh-git's ConsoleColor to ANSI foreground codes.
const colors = {
    dark_green: 32, dark_red: 31, dark_gray: 90, red: 91, green: 92, yellow: 93, cyan: 96, white: 97
}

def span [text: string, color: string] {
    if ($text | is-empty) { return '' }
    $"(ansi escape)[($colors | get $color)m($text)(ansi escape)[39m"
}

def first-line [file: path] {
    try { open --raw $file | decode utf-8 | lines | get 0? | default '' } catch { '' }
}

# Walk up to the nearest .git entry: a directory, or a file for worktrees and submodules.
export def find-git-dir [directory: string] {
    if ($env.GIT_DIR? | is-not-empty) { return ($env.GIT_DIR | str trim) }
    mut dir = $directory
    loop {
        let git_dir = ($dir | path join '.git')
        if ($git_dir | path exists) {
            if ($git_dir | path type) == 'file' {
                let found = (first-line $git_dir | parse --regex '^gitdir: (?<dir>.+)$')
                if ($found | is-not-empty) { return $found.0.dir }
            }
            return $git_dir
        }
        let parent = ($dir | path dirname)
        if ($parent | is-empty) or $parent == $dir { return null }
        $dir = $parent
    }
}

# Count changes and read the branch line of git status --short --branch.
export def parse-status [output: string] {
    let branch_pattern = '^## (?<branch>\S+?)(?:\.\.\.(?<upstream>\S+))?(?: \[(?:ahead (?<ahead>\d+))?(?:, )?(?:behind (?<behind>\d+))?(?<gone>gone)?\])?$'
    mut status = {
        branch: '', upstream: '', ahead: 0, behind: 0, gone: false
        index_added: 0, index_modified: 0, index_deleted: 0, index_unmerged: 0
        working_added: 0, working_modified: 0, working_deleted: 0, working_unmerged: 0
    }
    for line in ($output | lines) {
        if ($line | is-empty) { continue }
        let change = ($line | parse --regex '^(?<index>[^#])(?<working>.) ')
        let branch = ($line | parse --regex $branch_pattern)
        if ($change | is-not-empty) {
            let field = match $change.0.index {
                'A' => 'index_added'
                'M' | 'R' | 'C' => 'index_modified'
                'D' => 'index_deleted'
                'U' => 'index_unmerged'
                _ => null
            }
            if $field != null { $status = ($status | update $field {|s| ($s | get $field) + 1 }) }
            let field = match $change.0.working {
                '?' | 'A' => 'working_added'
                'M' => 'working_modified'
                'D' => 'working_deleted'
                'U' => 'working_unmerged'
                _ => null
            }
            if $field != null { $status = ($status | update $field {|s| ($s | get $field) + 1 }) }
        } else if ($branch | is-not-empty) {
            let found = $branch.0
            $status.branch = $found.branch
            $status.upstream = ($found.upstream | default '')
            $status.ahead = ($found.ahead | default 0 | into int)
            $status.behind = ($found.behind | default 0 | into int)
            $status.gone = ($found.gone == 'gone')
        } else {
            let unborn = ($line | parse --regex '^## No commits yet on (?<branch>\S+)$')
            if ($unborn | is-not-empty) { $status.branch = $unborn.0.branch }
        }
    }
    $status
    | insert has_index ($status.index_added + $status.index_modified + $status.index_deleted + $status.index_unmerged > 0)
    | insert has_working ($status.working_added + $status.working_modified + $status.working_deleted + $status.working_unmerged > 0)
}

# Branch display name with the ongoing operation suffix (|REBASE-i 1/3, |MERGING...).
export def branch-name [status: record, git_dir: string] {
    let at = {|name| $git_dir | path join $name }
    mut name = ''
    mut suffix = ''
    mut step = ''
    mut total = ''
    if (do $at rebase-merge | path exists) {
        $suffix = if (do $at rebase-merge/interactive | path exists) { '|REBASE-i' } else { '|REBASE-m' }
        $name = (first-line (do $at rebase-merge/head-name))
        $step = (first-line (do $at rebase-merge/msgnum))
        $total = (first-line (do $at rebase-merge/end))
    } else if (do $at rebase-apply | path exists) {
        $step = (first-line (do $at rebase-apply/next))
        $total = (first-line (do $at rebase-apply/last))
        $suffix = if (do $at rebase-apply/rebasing | path exists) { '|REBASE' } else if (do $at rebase-apply/applying | path exists) { '|AM' } else { '|AM/REBASE' }
    } else if (do $at MERGE_HEAD | path exists) {
        $suffix = '|MERGING'
    } else if (do $at CHERRY_PICK_HEAD | path exists) {
        $suffix = '|CHERRY-PICKING'
    } else if (do $at REVERT_HEAD | path exists) {
        $suffix = '|REVERTING'
    } else if (do $at BISECT_LOG | path exists) {
        $suffix = '|BISECTING'
    }
    if ($step | is-not-empty) and ($total | is-not-empty) { $suffix = $"($suffix) ($step)/($total)" }

    let branch = if ($name | is-not-empty) {
        $name
    } else if ($status.branch | is-not-empty) {
        $status.branch
    } else {
        # Detached HEAD: tags pointing at HEAD, else the ref or short SHA from .git/HEAD.
        let tags = (try { ^git --no-optional-locks tag --points-at HEAD | complete | get stdout | lines | str join ' ' } catch { '' })
        let head = (first-line (do $at HEAD))
        let detached = if ($tags | is-not-empty) {
            $tags
        } else if ($head starts-with 'ref: ') {
            $head | str substring 5..
        } else if ($head | str length) >= 7 {
            ($head | str substring 0..<7) + '...'
        } else { 'unknown' }
        $"\(($detached)\)"
    }
    $branch + $suffix
}

# Render the bracketed status, e.g. [main ≡ +1 ~0 -0 !].
export def render-status [status: record] {
    let branch_color = if $status.behind >= 1 and $status.ahead >= 1 {
        'yellow'
    } else if $status.behind >= 1 { 'red' } else { 'green' }
    let branch_status = if ($status.upstream | is-empty) {
        ''
    } else if $status.gone {
        '×'
    } else if $status.ahead == 0 and $status.behind == 0 {
        '≡'
    } else if $status.behind >= 1 and $status.ahead >= 1 {
        $"↓($status.behind) ↑($status.ahead)"
    } else if $status.behind >= 1 {
        $"↓($status.behind)"
    } else { $"↑($status.ahead)" }

    mut prompt = ' ' + (span '[' dark_gray) + (span $status.branch_name $branch_color)
    if ($branch_status | is-not-empty) { $prompt += (span $" ($branch_status)" $branch_color) }
    if $status.has_index {
        $prompt += (span $" +($status.index_added)" dark_green) + (span $" ~($status.index_modified)" dark_green) + (span $" -($status.index_deleted)" dark_green)
        if $status.index_unmerged > 0 { $prompt += (span $" !($status.index_unmerged)" dark_green) }
        if $status.has_working { $prompt += (span ' |' yellow) }
    }
    if $status.has_working {
        $prompt += (span $" +($status.working_added)" dark_red) + (span $" ~($status.working_modified)" dark_red) + (span $" -($status.working_deleted)" dark_red)
        if $status.working_unmerged > 0 { $prompt += (span $" !($status.working_unmerged)" dark_red) }
        $prompt += (span ' !' dark_red)
    } else if $status.has_index {
        $prompt += (span ' ~' cyan)
    }
    $prompt + (span ']' dark_gray)
}

# Full prompt: the path from the repository name onwards, the Git status, then " > ".
export def main [] {
    let path = $env.PWD
    let arrow = (span ' > ' white)
    let git_dir = if (which git | is-not-empty) { find-git-dir $path }
    if $git_dir == null { return $"($path)($arrow)" }

    let output = (try {
        ^git --no-optional-locks -c core.quotepath=false -c color.status=false status -unormal --short --branch
        | complete | get stdout
    } catch { '' })
    let status = (parse-status $output)
    let status = ($status | insert branch_name (branch-name $status $git_dir))
    let repo = ($git_dir | path dirname | path basename | str replace --all --regex '([\\.^$|?*+()\[\]{}])' '\$1')
    let relative = ($path | str replace --regex ('(?i)^.*?(' + $repo + '.*)') '$1')
    $"(span $relative white)(render-status $status)($arrow)"
}
