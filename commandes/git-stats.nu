# Aggregate NUL-delimited output from git log --numstat.
export def summarize-numstat [output: string] {
    # With -z, a rename has an empty path followed by two NUL-terminated paths.
    let parts = ($output | split row (char nul))
    mut counts = {}
    mut index = 0
    while $index < (($parts | length) - 1) {
        let fields = ($parts | get $index | str trim --left --char (char nl) | split row --number 3 (char tab))
        $index = $index + 1
        let path = if ($fields.2 | is-empty) {
            let destination = ($parts | get ($index + 1))
            $index = $index + 2
            $destination
        } else { $fields.2 }

        if $fields.0 != '-' and $fields.1 != '-' {
            let previous = ($counts | get --optional $path | default {additions: 0, deletions: 0})
            $counts = ($counts | upsert $path {
                additions: ($previous.additions + ($fields.0 | into int))
                deletions: ($previous.deletions + ($fields.1 | into int))
            })
        }
    }
    $counts | transpose path counts | flatten | sort-by -r additions deletions
}

# Count changed lines by path. Rename entries count toward their destination path.
export def main [--top: int = 10] {
    if $top < 0 { error make {msg: '--top must be nonnegative'} }
    let output = (^git log --format= --numstat -z --find-renames --no-show-signature | complete)
    if $output.exit_code != 0 {
        error make {msg: ($output.stderr | str trim)}
    }
    summarize-numstat $output.stdout | first $top
}
