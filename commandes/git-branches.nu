# List branches newest first, optionally including committer and upstream details.
export def main [--remote, --with-committer, --with-upstream-status] {
    let refs = if $remote { 'refs/remotes/' } else { 'refs/heads/' }
    let format = '%(refname:lstrip=2)%00%(symref)%00%(authordate:iso-strict)%00%(authorname)%00%(committerdate:iso-strict)%00%(committerdate:relative)%00%(committername)%00%(upstream:short)%00%(upstream:track)%00%(subject)'
    let output = (^git for-each-ref --sort=-committerdate $"--format=($format)" $refs | complete)
    if $output.exit_code != 0 {
        error make {msg: ($output.stderr | str trim)}
    }

    $output.stdout | lines | each {|line|
        let fields = ($line | split row (char nul))
        if ($fields.1 | is-empty) {
            mut branch = {
                branch: $fields.0
                author_date: ($fields.2 | into datetime)
                author: $fields.3
                commit_date: ($fields.4 | into datetime)
                last_modification: $fields.5
                message: $fields.9
            }
            if $with_committer {
                $branch = ($branch | insert committer (if $fields.3 != $fields.6 { $fields.6 }))
            }
            if $with_upstream_status and not $remote {
                $branch = ($branch | insert upstream (if ($fields.7 | is-empty) { null } else { $fields.7 })
                    | insert upstream_status ($fields.8 | str trim --char '[' | str trim --char ']'))
            }
            $branch
        }
    }
}
