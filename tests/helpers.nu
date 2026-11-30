use std/assert

# Run git, failing the test on a non-zero exit, and return its trimmed output.
export def --wrapped git-test [...args: string] {
    let result = (^git ...$args | complete)
    assert equal $result.exit_code 0 $result.stderr
    $result.stdout | str trim
}

# Put first on PATH a fake command that runs the given shell and batch lines.
export def --env fake-command [name: string, sh: string, cmd: string] {
    mkdir bin
    if $nu.os-info.name == windows {
        $"@echo off\r\n($cmd)\r\n" | save -f $"bin/($name).cmd"
    } else {
        $"#!/bin/sh\n($sh)\n" | save -f $"bin/($name)"
        ^chmod +x $"bin/($name)"
    }
    $env.PATH = ($env.PATH | prepend ($env.PWD | path join bin))
}

# Create a repository with two commits of file.txt on main.
export def make-repo [path: string] {
    mkdir $path
    cd $path
    git-test init --quiet -b main | ignore
    # Stored in the repository so that commits also work without a global identity, as on CI.
    git-test config user.name test | ignore
    git-test config user.email test@example.com | ignore
    for n in [1 2] {
        $'($n)' | save -f file.txt
        git-test add file.txt | ignore
        git-test commit --quiet -m $'commit ($n)' | ignore
    }
}
