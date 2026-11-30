use std/assert
use std/testing *
use git-prompt.nu [main find-repo head-state parse-status render-status]
use ../tests/helpers.nu [git-test make-repo]

# git status --porcelain=v2 --branch output, keeping only the fields the prompt reads.
def status-output [...lines: string] { $lines | str join (char nl) }

def render [output: string, head?: record] {
    let status = (parse-status $output)
    $status | merge ($head | default {branch: $status.head, operation: null}) | render-status $in | ansi strip
}

@test
def git-prompt-renders-the-upstream-status [] {
    let head = ['# branch.oid 0123456789abcdef' '# branch.head main']
    let tracked = [...$head '# branch.upstream origin/main']
    assert equal (render (status-output ...$head)) 'on main'
    assert equal (render (status-output ...$tracked '# branch.ab +0 -0')) 'on main'
    assert equal (render (status-output ...$tracked '# branch.ab +2 -0')) 'on main ↑2'
    assert equal (render (status-output ...$tracked '# branch.ab +0 -3')) 'on main ↓3'
    assert equal (render (status-output ...$tracked '# branch.ab +2 -3')) 'on main ↓3 ↑2'
    assert equal (render (status-output ...$tracked)) 'on main ×'
}

@test
def git-prompt-counts-changes-and-conflicts [] {
    let head = ['# branch.oid 0123456789abcdef' '# branch.head main']
    assert equal (render (status-output '# branch.oid (initial)' '# branch.head main' '? new.txt')) 'on main changed +1'
    assert equal (render (status-output ...$head '1 M. a' '1 A. b' '1 D. c' "2 R. d\te" '1 T. f')) 'on main staged +1 ~3 -1'
    assert equal (render (status-output ...$head '1 MM a' '? b' '1 .D c' 'u UU d' 'u DD e')) 'on main staged ~1 changed +1 ~1 -1 conflicts 2'
    assert equal (render (status-output ...$head) {branch: feature, operation: 'rebase 2/5'}) 'on feature (rebase 2/5)'
}

@test
def git-prompt-colors-each-part [] {
    let output = (status-output '# branch.head main' '# branch.upstream origin/main' '# branch.ab +1 -1' '1 MM a' 'u UU b')
    let colored = (parse-status $output | merge {branch: main, operation: merge} | render-status $in)
    let paint = {|text, color| $"(ansi $color)($text)(ansi reset)" }
    let expected = ([
        $"(do $paint on dark_gray) (do $paint main cyan) (do $paint '↓1 ↑1' purple) (do $paint '(merge)' red)"
        (do $paint 'staged ~1' green)
        (do $paint 'changed ~1' yellow)
        (do $paint 'conflicts 1' red)
    ] | str join ' ')
    assert equal $colored $expected
}

@test
def git-prompt-names-the-operation-in-progress [] {
    mkdir fake-git/rebase-merge
    'refs/heads/feature' | save fake-git/rebase-merge/head-name
    '2' | save fake-git/rebase-merge/msgnum
    '5' | save fake-git/rebase-merge/end
    let detached = (parse-status (status-output '# branch.oid 0123456789abcdef' '# branch.head (detached)'))
    assert equal (head-state $detached fake-git) {branch: feature, operation: 'rebase 2/5'}
    rm -r fake-git/rebase-merge
    mkdir fake-git/rebase-apply
    '3' | save fake-git/rebase-apply/next
    '4' | save fake-git/rebase-apply/last
    '' | save fake-git/rebase-apply/applying
    assert equal (head-state (parse-status '# branch.head main') fake-git) {branch: main, operation: 'am 3/4'}
    rm -r fake-git/rebase-apply
    '' | save fake-git/MERGE_HEAD
    assert equal (head-state (parse-status '# branch.head main') fake-git) {branch: main, operation: merge}
}

@test
def git-prompt-finds-worktrees-and-relative-git-files [] {
    make-repo repo
    mkdir repo/sub
    let root = ('repo' | path expand)
    assert equal (find-repo ($root | path join sub)) {root: $root, git_dir: ($root | path join .git)}

    cd repo
    git-test worktree add --quiet ../worktree | ignore
    cd ..
    let worktree = ('worktree' | path expand)
    assert equal (find-repo $worktree) {root: $worktree, git_dir: ($root | path join .git worktrees worktree | path expand)}

    mkdir module/deep real-git
    'gitdir: ../real-git' | save module/.git
    let module = ('module' | path expand)
    assert equal (find-repo ($module | path join deep)) {root: $module, git_dir: ('real-git' | path expand)}
}

@test
def git-prompt-shows-the-path-from-the-repository [] {
    mkdir not-a-repo
    let outside = ('not-a-repo' | path expand)
    cd $outside
    assert equal (git-prompt | ansi strip) $outside
    cd ..

    make-repo source
    git-test clone --quiet source clone | ignore
    cd clone
    assert equal (git-prompt | ansi strip) 'clone on main'
    'changed' | save -f file.txt
    git-test add file.txt | ignore
    'new' | save new.txt
    mkdir sub
    cd sub
    assert equal (git-prompt | ansi strip) $"('clone' | path join sub) on main staged ~1 changed +1"
    cd ..
    git-test stash --include-untracked --quiet | ignore
    git-test checkout --quiet --detach HEAD | ignore
    git-test tag prompt-tag | ignore
    assert equal (git-prompt | ansi strip) 'clone on tag prompt-tag'
}

@test
def git-prompt-is-not-fooled-by-the-repository-name-higher-up [] {
    mkdir apps
    make-repo apps/app
    mkdir apps/app/src
    cd apps/app/src
    assert equal (git-prompt | ansi strip) $"('app' | path join src) on main"
}
