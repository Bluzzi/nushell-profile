# Ask Git itself for the installed subcommands, local aliases, refs, remotes and builtin options.

# Subcommands asked for their options with --git-completion-helper. Only builtins
# support it, and an alias given it would run.
const option_commands = [
    add branch checkout cherry-pick clean clone commit diff fetch log merge pull push
    rebase reset restore revert show stash status switch tag worktree
]

def --wrapped git-lines [...args: string] {
    try {
        let result = (^git ...$args | complete)
        if $result.exit_code == 0 { $result.stdout | lines } else { [] }
    } catch { [] }
}

def refs [...scopes: string] {
    git-lines for-each-ref '--format=%(refname:short)' ...$scopes
}

# Suggestions for the last word of a git command line, or null to fall back to file completion.
export def main [spans: list<string>] {
    let prefix = ($spans | last)
    let command = ($spans.1? | default '')
    let arguments = ($spans | skip 2 | drop)
    let positionals = ($arguments | where not ($it starts-with '-'))
    let suggestions = if ($spans | length) <= 2 {
        if $prefix starts-with '-' {
            [--version --help --no-pager --git-dir= --work-tree= --no-optional-locks]
        } else {
            git-lines '--list-cmds=main,others,alias'
        }
    } else if '--' in $arguments {
        []
    } else if $prefix starts-with '-' {
        if $command in $option_commands {
            git-lines $command --git-completion-helper | split row --regex '\s+' | where $it starts-with '--'
        } else { [] }
    } else {
        match $command {
            push | pull | fetch => {
                if ($positionals | is-empty) { git-lines remote } else { refs refs/heads/ refs/tags/ }
            }
            remote => {
                if ($positionals | is-empty) {
                    [add rename remove set-head set-branches get-url set-url show prune update]
                } else { git-lines remote }
            }
            branch | switch => { refs refs/heads/ refs/remotes/ }
            tag => { refs refs/tags/ }
            checkout | diff | log | merge | rebase | reset | show | cherry-pick | revert => {
                [HEAD ...(refs refs/heads/ refs/remotes/ refs/tags/)]
            }
            _ => []
        }
    }
    let matching = ($suggestions | where $it starts-with $prefix | uniq | sort)
    if ($matching | is-empty) { null } else { $matching }
}
