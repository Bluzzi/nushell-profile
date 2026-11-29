# Run the @test commands of every *.test.nu file in the profile. Each test runs in
# its own Nushell process, inside a fresh temporary directory that is also the
# parent of $nu.data-dir, and the runner deletes that directory afterwards.
#
# nu -n tests/run.nu [filter]   only runs the tests whose file or name contains filter.

const root = (path self | path dirname | path dirname)

def nu-run [script: string] {
    ^$nu.current-exe --no-config-file --commands $script | complete
}

def list-tests [file: string] {
    let result = (nu-run $"source ($file | to nuon)
        scope commands | where {|command| $command.attributes | any {|attribute| $attribute.name == test } } | get name | to nuon")
    if $result.exit_code != 0 { error make {msg: $"Could not load ($file):\n($result.stderr)"} }
    $result.stdout | from nuon | each {|name| {file: $file, name: $name} }
}

def run-test [test: record] {
    let temp = (mktemp --directory --tmpdir 'nu-profile-test.XXXXXXXX' | path expand)
    let result = (do {
        cd $temp
        with-env {XDG_DATA_HOME: $temp} { nu-run $"source ($test.file | to nuon); ($test.name)" }
    })
    rm --recursive --force $temp
    $test | insert result $result
}

def main [filter: string = ''] {
    cd $root
    let tests = (glob '**/*.test.nu' --exclude ['.git/**']
        | par-each {|file| list-tests $file }
        | flatten
        | where {|test| ($test.file | str contains $filter) or ($test.name | str contains $filter) })
    let results = ($tests | par-each {|test| run-test $test } | sort-by file name)
    for test in $results {
        let label = $"($test.file | path relative-to $root) › ($test.name)"
        if $test.result.exit_code == 0 {
            print $"(ansi green)✓(ansi reset) ($label)"
        } else {
            print $"(ansi red)✗ ($label)(ansi reset)\n($test.result.stderr)"
        }
    }
    let failed = ($results | where result.exit_code != 0 | length)
    print $"($results | length) tests, ($failed) failed"
    if $failed > 0 or ($results | is-empty) { exit 1 }
}
