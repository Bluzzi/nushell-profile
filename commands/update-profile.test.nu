use std/assert
use std/testing *
use ../tests/helpers.nu [git-test make-repo]
use update-profile.nu [find-asset install-method pull-profile retry update-binary]

# A download that fails the given number of times, counting its attempts in a file.
def flaky [failures: int] {
    '.' | save --append attempts
    if (open --raw attempts | str length) <= $failures { error make {msg: 'refused'} }
    'content'
}

@test
def update-profile-retries-a-failed-download [] {
    assert equal (retry --delay 0sec { flaky 2 }) 'content'
    assert equal (open --raw attempts) '...'
}

@test
def update-profile-gives-up-after-three-attempts [] {
    assert error { retry --delay 0sec { flaky 3 } }
    assert equal (open --raw attempts) '...'
}

@test
def update-profile-detects-how-nushell-was-installed [] {
    let cases = [
        [executable os method];
        ['C:\Users\me\AppData\Local\Programs\nu\bin\nu.exe' windows winget]
        ['C:\Program Files\nu\bin\nu.exe' windows winget]
        ['C:\Users\me\scoop\apps\nu\current\nu.exe' windows other]
        ['/opt/homebrew/Cellar/nushell/0.117.0/bin/nu' macos brew]
        ['/usr/local/opt/nushell/bin/nu' macos brew]
        ['/home/linuxbrew/.linuxbrew/bin/nu' linux brew]
        ['/home/me/.local/bin/nu' linux binary]
        ['/usr/bin/nu' linux other]
    ]
    for case in $cases {
        assert equal (install-method $case.executable /home/me $case.os) $case.method $case.executable
    }
}

@test
def update-profile-finds-the-release-of-the-system [] {
    let hash = ('' | hash sha256)
    let sums = ([x86_64-unknown-linux-gnu x86_64-unknown-linux-musl aarch64-apple-darwin]
        | each {|target| $"($hash)  nu-1.2.3-($target).tar.gz" }
        | str join "\n")
    assert equal (find-asset $sums linux x86_64) {name: 'nu-1.2.3-x86_64-unknown-linux-musl.tar.gz', version: '1.2.3', sha256: $hash}
    assert equal (find-asset $sums macos aarch64).name 'nu-1.2.3-aarch64-apple-darwin.tar.gz'
    assert error { find-asset $sums linux aarch64 }
    assert error { find-asset $sums freebsd x86_64 }
}

# A release directory holding a fake 9.9.9 archive for this system, and its checksums.
def make-release [--corrupt] {
    let targets = {
        linux: {x86_64: x86_64-unknown-linux-musl, aarch64: aarch64-unknown-linux-musl}
        macos: {x86_64: x86_64-apple-darwin, aarch64: aarch64-apple-darwin}
    }
    let name = $"nu-9.9.9-($targets | get $nu.os-info.name | get $nu.os-info.arch)"
    mkdir $name release installed
    'new nu' | save $"($name)/nu"
    'new plugin' | save $"($name)/nu_plugin_query"
    'readme' | save $"($name)/README.txt"
    ^tar -czf $"release/($name).tar.gz" $name
    let hash = if $corrupt { '' | hash sha256 } else { open --raw $"release/($name).tar.gz" | hash sha256 }
    $"($hash)  ($name).tar.gz\n" | save release/SHA256SUMS
    'old nu' | save installed/nu
}

# Release binaries are only installed on Linux and macOS.
@test
def update-profile-replaces-the-binaries-with-a-newer-release [] {
    if $nu.os-info.name == windows { return }
    make-release
    update-binary installed '1.0.0' {|file| open --raw $"release/($file)" }
    assert equal (open --raw installed/nu) 'new nu'
    assert equal (ls installed | get name | path basename | sort) [nu nu_plugin_query]
}

@test
def update-profile-keeps-binaries-already-up-to-date [] {
    if $nu.os-info.name == windows { return }
    make-release
    update-binary installed '9.9.9' {|file| open --raw $"release/($file)" }
    assert equal (open --raw installed/nu) 'old nu'
}

@test
def update-profile-rejects-a-corrupted-download [] {
    if $nu.os-info.name == windows { return }
    make-release --corrupt
    assert error { update-binary installed '1.0.0' {|file| open --raw $"release/($file)" } }
    assert equal (open --raw installed/nu) 'old nu'
}

@test
def update-profile-pulls-new-commits [] {
    make-repo source
    git-test clone --quiet source profile | ignore
    'newer' | save -f source/file.txt
    git-test -C source commit --quiet -am newer | ignore
    pull-profile profile
    assert equal (open --raw profile/file.txt) 'newer'
}

@test
def update-profile-never-overwrites-local-changes [] {
    make-repo source
    git-test clone --quiet source profile | ignore
    'newer' | save -f source/file.txt
    git-test -C source commit --quiet -am newer | ignore
    'mine' | save -f profile/file.txt
    assert error { pull-profile profile }
    assert equal (open --raw profile/file.txt) 'mine'
}
