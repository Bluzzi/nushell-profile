use std/assert
use std/testing *
use ../tests/helpers.nu [git-test make-repo]
source ../settings/completions.nu

def completes [line: string, expected: string] {
    $line | commandline complete | any {|value| $value == $expected }
}

@test
def git-completions-offer-commands-options-refs-and-remotes [] {
    make-repo source
    git-test clone --quiet source clone | ignore
    cd clone
    git-test branch migration-fixture | ignore
    git-test tag migration-tag | ignore
    git-test remote add other ../source | ignore
    assert (completes 'git che' checkout)
    assert (completes 'git checkout --de' '--detach')
    assert (completes 'git switch migration-f' migration-fixture)
    assert (completes 'git show migration-t' migration-tag)
    assert (completes 'git fetch ot' other)
    assert (completes 'git.exe che' checkout)
}
