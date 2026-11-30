use std/assert
use std/testing *
use ../tests/helpers.nu [git-test make-repo]
use git-clean-branches.nu [main]

# A clone with two branches whose remote branch is gone, one merged and one not,
# plus a branch still on the remote and one that was never pushed.
def --env make-clone [] {
    make-repo source
    git-test clone --quiet source clone | ignore
    cd clone
    git-test config user.name test | ignore
    git-test config user.email test@example.com | ignore
    for branch in [merged unmerged kept] {
        git-test switch --quiet --create $branch main | ignore
        if $branch == unmerged { git-test commit --quiet --allow-empty -m work | ignore }
        git-test push --quiet --set-upstream origin $branch | ignore
    }
    git-test switch --quiet main | ignore
    git-test branch local-only | ignore
    git-test -C ../source branch -D merged unmerged | ignore
}

def branches [] {
    git-test for-each-ref '--format=%(refname:lstrip=2)' refs/heads | lines
}

@test
def git-clean-branches-deletes-only-merged-gone-branches [] {
    make-clone
    let result = (git-clean-branches)
    assert equal ($result | get branch) [merged unmerged]
    assert equal $result.0.result deleted
    assert ($result.1.result starts-with 'kept: ')
    assert equal (branches) [kept local-only main unmerged]
}

@test
def git-clean-branches-force-deletes-unmerged-branches [] {
    make-clone
    git-clean-branches --force
    assert equal (branches) [kept local-only main]
}

@test
def git-clean-branches-dry-run-deletes-nothing [] {
    make-clone
    assert equal (git-clean-branches --dry-run | get branch) [merged unmerged]
    assert equal (branches) [kept local-only main merged unmerged]
}

@test
def git-clean-branches-keeps-checked-out-branches [] {
    make-clone
    git-test switch --quiet merged | ignore
    git-test worktree add --quiet ../worktree unmerged | ignore
    assert equal (git-clean-branches --force) []
}
