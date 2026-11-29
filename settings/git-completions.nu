# Ask Git itself for the installed subcommands, local aliases and builtin options.
const option_commands = [
    add branch checkout cherry-pick clean clone commit diff fetch log merge pull push
    rebase reset restore revert show stash status switch tag worktree
]

def git-lines [...args: string] {
    try {
        let result = (^git ...$args | complete)
        if $result.exit_code == 0 { $result.stdout | lines } else { [] }
    } catch { [] }
}

def git-options [command: string] {
    if $command not-in $option_commands { return [] }
    try {
        let result = (^git $command --git-completion-helper | complete)
        $result.stdout | split row --regex '\s+' | where {|flag| $flag starts-with '--'}
    } catch { [] }
}

def git-refs [scopes: list<string>] {
    git-lines for-each-ref '--format=%(refname:short)' ...$scopes
}

export def complete-git [spans: list<string>] {
    let prefix = ($spans | last)
    let command = ($spans.1? | default '')
    let arguments = ($spans | skip 2 | drop)
    let suggestions = if ($spans | length) <= 2 {
        if $prefix starts-with '-' {
            [--version --help --no-pager --git-dir= --work-tree= --no-optional-locks]
        } else {
            git-lines '--list-cmds=main,others,alias'
        }
    } else if '--' in $arguments {
        return null
    } else if $prefix starts-with '-' {
        git-options $command
    } else {
        let positionals = ($arguments | where {|arg| not ($arg starts-with '-')})
        match $command {
            'push' | 'pull' | 'fetch' => {
                if ($positionals | is-empty) {
                    git-lines remote
                } else {
                    git-refs ['refs/heads/' 'refs/tags/']
                }
            }
            'remote' => {
                if ($positionals | is-empty) {
                    [add rename remove set-head set-branches get-url set-url show prune update]
                } else { git-lines remote }
            }
            'branch' => { git-refs ['refs/heads/' 'refs/remotes/'] }
            'switch' => { git-refs ['refs/heads/' 'refs/remotes/'] }
            'tag' => { git-refs ['refs/tags/'] }
            'checkout' | 'diff' | 'log' | 'merge' | 'rebase' | 'reset' | 'show' | 'cherry-pick' | 'revert' => {
                ['HEAD'] ++ (git-refs ['refs/heads/' 'refs/remotes/' 'refs/tags/'])
            }
            _ => { return null }
        }
    }
    let matching = ($suggestions | where {|value| $value starts-with $prefix} | uniq | sort)
    if ($matching | is-empty) and not ($prefix starts-with '-') and $command in [checkout diff log show reset] {
        return null
    }
    $matching
}
