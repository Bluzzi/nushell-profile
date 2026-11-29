use std/assert
use ../commandes/text.nu *
use ../commandes/git-stats.nu [main summarize-numstat]
use ../commandes/git-commits.nu
use ../commandes/git-branches.nu
use ../commandes/git-first-commit.nu
use ../commandes/reset-usb-disk.nu usb-reset-plan
source ../settings/completions.nu

const repository = (path self | path dirname | path dirname)

# Copy the profile so z writes its database under the copy's data folder.
def copy-profile [temp: directory, name: string] {
    let profile = ($temp | path join $name)
    mkdir $profile
    cp ($repository | path join config.nu) $profile
    for folder in [commandes settings] {
        let destination = ($profile | path join $folder)
        mkdir $destination
        cd ($repository | path join $folder)
        for file in (glob --no-dir '*.nu') { cp $file $destination }
    }
    $profile
}

def check-text [temp: directory] {
    let folder = ($temp | path join 'text [fixture]')
    mkdir $folder
    let text = $"Crème 🍋(char crlf)ça va(char nl)"
    let source = ($folder | path join '01.txt')
    let encoded = ($temp | path join 'encoded.txt')
    $text | save --raw $source
    'déjà vu' | save --raw ($folder | path join '02.txt')
    0x[00 ff] | save --raw ($folder | path join '03.bin')

    assert equal ('Crème 🍋' | btoa | atob) 'Crème 🍋'
    assert equal (btoa hello world | atob) 'hello world'
    assert error { atob '***' }
    assert error { convert-to-base64-file ($temp | path join missing.txt) $encoded }
    convert-to-base64-file $source $encoded
    assert equal (open --raw $encoded | atob) $text
    assert equal (all-text-content $source) $text
    assert equal (all-text-content $folder) ($text + 'déjà vu')
    assert error { all-text-content ($folder | path join '03.bin') }
    assert equal (absolute-path $"($folder)/") $folder
    if $nu.os-info.name == 'windows' {
        assert equal (absolute-path ($folder + '\')) $folder
    }
    let root = ($folder | path split | first)
    assert equal (absolute-path $root) $root
    assert error { absolute-path ($temp | path join missing) }
    assert error { absolute-path '' }
    let missing = ({} | get -o directory)
    assert error { absolute-path $missing }
    assert error { absolute-path $source }
}

def check-navigation [temp: directory] {
    let profile = (copy-profile $temp navigation-profile)
    let old = ($temp | path join 'older project')
    let recent = ($temp | path join 'recent project')
    let gone = ($temp | path join 'missing project')
    mkdir $old $recent $gone
    r#'use std/assert
use commandes/z.nu [main ranked-dirs track-visit]

def main [old: string, recent: string, gone: string] {
    for _ in 1..3 { track-visit $old 2026-11-10T00:00:00Z }
    track-visit $recent 2026-11-21T23:30:00Z
    track-visit $gone 2026-11-21T23:59:00Z
    rm $gone
    let ranked = (ranked-dirs [PROJECT] 2026-11-22T00:00:00Z)
    assert equal ($ranked | get path) [$recent $old]
    assert equal ($ranked | get visits) [1 3]
    assert equal ($ranked | get score) [4.0 1.5]
    z $old
    assert equal (pwd) $old
    z recent project
    assert equal (pwd) $recent
    assert error { z 'an unknown directory' }
}'# | save ($profile | path join check-navigation.nu)
    let result = (^$nu.current-exe -n ($profile | path join check-navigation.nu) $old $recent $gone | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert (($profile | path join data directory-visits.db) | path exists)
}

def check-concurrent-visits [temp: directory] {
    let profile = (copy-profile $temp concurrent-profile)
    let executable = $nu.current-exe
    let module_path = ($profile | path join commandes z.nu | to nuon)
    let command = $"use ($module_path) track-visit; track-visit ."
    cd $temp
    let results = (1..8 | par-each { ^$executable -n -c $command | complete })
    for result in $results { assert equal $result.exit_code 0 $result.stderr }
    let visits = (open ($profile | path join data directory-visits.db) | query db 'SELECT visits FROM visits')
    assert equal ($visits | get visits) [8]
}

def check-pnpm [temp: directory] {
    let workspace = ($temp | path join workspace)
    let package = ($workspace | path join packages web)
    mkdir $package
    {scripts: {root: 'echo root'}} | to json | save ($workspace | path join package.json)
    cd $package
    assert equal ('pnpm run ' | commandline complete) []
    'invalid JSON' | save package.json
    assert equal ('pnpm run ' | commandline complete) []
    {name: web} | to json | save -f package.json
    assert equal ('pnpm run ' | commandline complete) []
    {scripts: {build: 'echo bundled', 'build:watch': 'echo watching', dev: 'echo serving'}}
    | to json | save -f package.json
    assert equal ('pnpm run ' | commandline complete | sort) [build 'build:watch' dev]
    assert equal ('pnpm run bu' | commandline complete | sort) [build 'build:watch']
    assert equal ('pnpm run dev' | commandline complete --detailed | first | get description) 'echo serving'
    assert not ('pnpm install bu' | commandline complete | any {|arg| $arg == 'build:watch'})
}

def check-numstat [] {
    let t = (char tab)
    let n = (char nul)
    let log = ($"3($t)1($t)a file.txt($n)2($t)4($t)($n)previous name.txt($n)a file.txt($n)"
        + $"(char nl)5($t)1($t)other.txt($n)-($t)-($t)binary file($n)"
        + $"0($t)0($t)($n)old binary-looking name($n)renamed.txt($n)")
    assert equal (summarize-numstat $log) [
        {path: 'a file.txt', additions: 5, deletions: 5}
        {path: 'other.txt', additions: 5, deletions: 1}
        {path: 'renamed.txt', additions: 0, deletions: 0}
    ]
}

def --wrapped git-test [...args: string] {
    let result = (^git ...$args | complete)
    assert equal $result.exit_code 0 $result.stderr
    $result.stdout | str trim
}

def check-git [temp: directory] {
    let source = ($temp | path join git-source)
    let clone = ($temp | path join git-fixture)
    mkdir $source
    cd $source
    git-test init --quiet -b main | ignore
    for n in [1 2] {
        $'($n)' | save -f file.txt
        git-test add file.txt | ignore
        git-test -c user.name=test -c user.email=test@example.com commit --quiet -m $'commit ($n)' | ignore
    }
    git-test clone --quiet $source $clone | ignore
    cd $clone
    let latest = (git-test rev-parse HEAD)
    let default_branch = (git-test symbolic-ref refs/remotes/origin/HEAD)
    assert error { git-first-commit }
    git-test update-ref $default_branch 'HEAD~1' | ignore
    assert equal (git-first-commit) $latest
    git-test branch migration-fixture | ignore
    git-test tag migration-tag | ignore
    git-test remote add other $source | ignore
    assert ('git che' | commandline complete | any {|arg| $arg == 'checkout'})
    assert ('git checkout --de' | commandline complete | any {|arg| $arg == '--detach'})
    assert ('git switch migration-f' | commandline complete | any {|arg| $arg == 'migration-fixture'})
    assert ('git show migration-t' | commandline complete | any {|arg| $arg == 'migration-tag'})
    assert ('git fetch ot' | commandline complete | any {|arg| $arg == 'other'})
    assert (git-branches --with-upstream-status | any {|row| $row.branch == 'migration-fixture'})
    assert (git-branches --remote | all {|row| $row.branch != 'origin/HEAD'})
    assert equal (git-stats --top 1 | length) 1
    assert equal (git-commits --with-committer -1 --format=%H | ansi strip | str trim) $latest
    git-test checkout --quiet --detach HEAD | ignore
    assert error { git-first-commit }
    git-test checkout --quiet migration-fixture | ignore
    git-test symbolic-ref --delete refs/remotes/origin/HEAD | ignore
    assert error { git-first-commit }
}

def check-usb [] {
    let disk = {
        Number: 7, FriendlyName: 'USB Fixture', BusType: 'USB', Size: 4000000,
        UniqueId: 'test-id', SerialNumber: 'test-serial', IsBoot: false, IsSystem: false, IsOffline: false
    }
    let fast = (usb-reset-plan [$disk] 7 '' fast)
    assert equal $fast.confirmation 'ERASE DISK 7'
    assert equal ($fast.script | lines | get 2) 'clean'
    assert ($fast.script | str contains 'format fs=fat32 quick label="USB"')
    let full = (usb-reset-plan [$disk] 7 'Example' full)
    assert equal ($full.script | lines | get 2) 'clean all'
    assert error { usb-reset-plan [$disk] 8 USB fast }
    assert error { usb-reset-plan [$disk $disk] 7 USB fast }
    assert error { usb-reset-plan [$disk] 7 USB slow }
    assert error { usb-reset-plan [$disk] 7 'USB"extra' fast }
    assert error { usb-reset-plan [($disk | update BusType SATA)] 7 USB fast }
    assert error { usb-reset-plan [($disk | update IsBoot true)] 7 USB fast }
    assert error { usb-reset-plan [($disk | update IsOffline true)] 7 USB fast }
}

def check-startup [temp: directory] {
    let profile = (copy-profile $temp profile)
    let config = ($profile | path join config.nu)
    cd $temp
    let executable = $nu.current-exe
    let check_config = 'if $env.config.history.max_size != 10000 { exit 1 }'
    let plain = (with-env {PATH: []} {
        ^$executable --config-home $profile --config $config -c $check_config | complete
    })
    assert equal $plain.exit_code 0
    assert equal $plain.stderr ''
}

let temp = (mktemp -d -t 'nu-profile-tests.XXXXXXXX' | path expand --strict)
let cleanup = {
    if (($temp | path type) == 'dir'
        and (($temp | path expand --strict) == $temp)
        and (($temp | path basename) starts-with 'nu-profile-tests.')) {
        rm -r $temp
    }
}
try {
    assert (nu-check --debug ($repository | path join config.nu))
    check-text $temp
    check-navigation $temp
    check-concurrent-visits $temp
    check-pnpm $temp
    check-numstat
    check-usb
    check-startup $temp
    if (which git | is-not-empty) {
        check-git $temp
    } else {
        print 'Skipped Git integration tests (Git required)'
    }
} catch {|failure|
    do $cleanup
    error make $failure.raw
}
do $cleanup
print 'Profile tests passed'

