use std/assert
use std/testing *
use ../tests/helpers.nu [git-test make-repo]
use git-completions.nu git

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
    assert (completes 'git commit -' '-m')
    assert (completes 'git commit -' '--message')
    assert (completes 'git stash ' pop)
    assert (completes 'git switch migration-f' migration-fixture)
    assert (completes 'git show migration-t' migration-tag)
    assert (completes 'git fetch ot' other)
}

@test
def git-completions-pass-arguments-to-git-unchanged [] {
    make-repo repository
    cd repository
    git commit --quiet --allow-empty -m 'two words' --author='Ada Lovelace <ada@example.com>'
    assert equal (git-test log -1 --format=%s) 'two words'
    assert equal (git log -1 --format=%an | str trim) 'Ada Lovelace'
}
