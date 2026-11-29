use std/assert
use std/testing *
use git-prompt.nu [main branch-name find-repo parse-status render-status]
use ../tests/helpers.nu [git-test make-repo]

# git status --porcelain=v2 --branch output, keeping only the fields the prompt reads.
def status-output [...lines: string] { $lines | str join (char nl) }

def render [output: string, branch_name?: string] {
    let status = (parse-status $output)
    $status | insert branch_name ($branch_name | default $status.head) | render-status $in | ansi strip
}

@test
def git-prompt-renders-the-upstream-status [] {
    let head = ['# branch.oid 0123456789abcdef' '# branch.head main']
    let tracked = [...$head '# branch.upstream origin/main']
    assert equal (render (status-output ...$head)) '[main]'
    assert equal (render (status-output ...$tracked '# branch.ab +0 -0')) '[main ≡]'
    assert equal (render (status-output ...$tracked '# branch.ab +2 -0')) '[main ↑2]'
    assert equal (render (status-output ...$tracked '# branch.ab +0 -3')) '[main ↓3]'
    assert equal (render (status-output ...$tracked '# branch.ab +2 -3')) '[main ↓3 ↑2]'
    assert equal (render (status-output ...$tracked)) '[main ×]'
}

@test
def git-prompt-counts-index-and-working-tree-changes [] {
    let head = ['# branch.oid 0123456789abcdef' '# branch.head main']
    assert equal (render (status-output '# branch.oid (initial)' '# branch.head main' '? new.txt')) '[main +1 ~0 -0 !]'
    assert equal (render (status-output ...$head '1 M. a' '1 A. b' '1 D. c' "2 R. d\te")) '[main +1 ~2 -1 ~]'
    assert equal (render (status-output ...$head '1 MM a' '? b' '1 .D c' 'u UU d')) '[main +0 ~1 -0 !1 | +1 ~1 -1 !1 !]'
    assert equal (render (status-output '# branch.oid 0123456789abcdef' '# branch.head (detached)') '(v1.0)') '[(v1.0)]'
}

@test
def git-prompt-colors-each-part [] {
    let output = (status-output '# branch.head main' '# branch.upstream origin/main' '# branch.ab +1 -1' '1 .M a')
    let colored = (parse-status $output | insert branch_name main | render-status $in)
    let r = (ansi reset)
    assert equal $colored $"(ansi dark_gray)[($r)(ansi light_yellow)main ↓1 ↑1($r)(ansi red) +0 ~1 -0($r)(ansi red) !($r)(ansi dark_gray)]($r)"
}

@test
def git-prompt-names-the-operation-in-progress [] {
    mkdir fake-git/rebase-merge
    'refs/heads/feature' | save fake-git/rebase-merge/head-name
    '2' | save fake-git/rebase-merge/msgnum
    '5' | save fake-git/rebase-merge/end
    let detached = (parse-status (status-output '# branch.oid 0123456789abcdef' '# branch.head (detached)'))
    assert equal (branch-name $detached fake-git) 'feature|REBASE-m 2/5'
    '' | save fake-git/rebase-merge/interactive
    assert equal (branch-name $detached fake-git) 'feature|REBASE-i 2/5'
    rm -r fake-git/rebase-merge
    mkdir fake-git/rebase-apply
    '3' | save fake-git/rebase-apply/next
    '4' | save fake-git/rebase-apply/last
    '' | save fake-git/rebase-apply/applying
    assert equal (branch-name (parse-status '# branch.head main') fake-git) 'main|AM 3/4'
    rm -r fake-git/rebase-apply
    '' | save fake-git/MERGE_HEAD
    assert equal (branch-name (parse-status '# branch.head main') fake-git) 'main|MERGING'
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
    assert equal (git-prompt | ansi strip) 'clone [main ≡]'
    'changed' | save -f file.txt
    git-test add file.txt | ignore
    'new' | save new.txt
    mkdir sub
    cd sub
    assert equal (git-prompt | ansi strip) $"('clone' | path join sub) [main ≡ +0 ~1 -0 | +1 ~0 -0 !]"
    cd ..
    git-test stash --include-untracked --quiet | ignore
    git-test checkout --quiet --detach HEAD | ignore
    git-test tag prompt-tag | ignore
    assert equal (git-prompt | ansi strip) 'clone [(prompt-tag)]'
}

@test
def git-prompt-is-not-fooled-by-the-repository-name-higher-up [] {
    mkdir apps
    make-repo apps/app
    mkdir apps/app/src
    cd apps/app/src
    assert equal (git-prompt | ansi strip) $"('app' | path join src) [main]"
}
