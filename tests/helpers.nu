use std/assert

# Run git, failing the test on a non-zero exit, and return its trimmed output.
export def --wrapped git-test [...args: string] {
    let result = (^git ...$args | complete)
    assert equal $result.exit_code 0 $result.stderr
    $result.stdout | str trim
}

# Create a repository with two commits of file.txt on main.
export def make-repo [path: string] {
    mkdir $path
    cd $path
    git-test init --quiet -b main | ignore
    for n in [1 2] {
        $'($n)' | save -f file.txt
        git-test add file.txt | ignore
        git-test -c user.name=test -c user.email=test@example.com commit --quiet -m $'commit ($n)' | ignore
    }
}
