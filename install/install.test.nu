use std/assert
use std/testing *
use ../tests/helpers.nu [git-test make-repo]
use install.nu [install-profile supported]

# A repository standing for the profile's, with a config.nu. Returns its path.
def make-source [] {
    make-repo source
    'profile config' | save source/config.nu
    git-test -C source add config.nu | ignore
    git-test -C source commit --quiet -m config | ignore
    $env.PWD | path join source
}

@test
def install-checks-the-nushell-version [] {
    assert (supported {major: 0, minor: 117})
    assert (supported {major: 1, minor: 0})
    assert not (supported {major: 0, minor: 116})
}

@test
def install-checks-out-the-profile-in-an-empty-directory [] {
    let source = (make-source)
    install-profile new/nushell $source main
    assert equal (open --raw new/nushell/config.nu) 'profile config'
    assert equal (git-test -C new/nushell rev-parse --abbrev-ref '@{upstream}') 'origin/main'
}

@test
def install-backs-up-the-files-it-replaces [] {
    let source = (make-source)
    mkdir config
    'my config' | save config/config.nu
    'older backup' | save config/config.nu.bak
    'my env' | save config/env.nu
    'my history' | save config/history.txt
    install-profile config $source main
    assert equal (open --raw config/config.nu) 'profile config'
    assert equal (open --raw config/config.nu.bak) 'older backup'
    assert equal (open --raw config/config.nu.bak.1) 'my config'
    assert equal (open --raw config/env.nu.bak) 'my env'
    assert not ('config/env.nu' | path exists)
    assert equal (open --raw config/history.txt) 'my history'
}

@test
def install-updates-an-installed-profile [] {
    let source = (make-source)
    install-profile config $source main
    'my env' | save config/env.nu
    'newer' | save -f source/config.nu
    git-test -C source commit --quiet -am newer | ignore
    install-profile config $source main
    assert equal (open --raw config/config.nu) 'newer'
    assert equal (open --raw config/env.nu) 'my env'
}

@test
def install-resumes-after-a-failed-download [] {
    let source = ($env.PWD | path join source)
    assert error { install-profile config $source main }
    make-source
    install-profile config $source main
    assert equal (open --raw config/config.nu) 'profile config'
}

@test
def install-leaves-another-repository-alone [] {
    let source = (make-source)
    make-repo config
    git-test -C config remote add origin https://example.com/other.git | ignore
    'my config' | save config/config.nu
    assert error { install-profile config $source main }
    assert equal (open --raw config/config.nu) 'my config'
}
