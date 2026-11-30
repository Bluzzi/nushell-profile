use std/assert
use std/testing *
source ../settings/completions.nu

# Put first on PATH a fake pnpm that runs the given shell and batch lines.
def --env fake-pnpm [sh: string, cmd: string] {
    mkdir bin
    if $nu.os-info.name == windows {
        $"@echo off\r\n($cmd)\r\n" | save -f bin/pnpm.cmd
    } else {
        $"#!/bin/sh\n($sh)\n" | save -f bin/pnpm
        ^chmod +x bin/pnpm
    }
    $env.PATH = ($env.PATH | prepend ($env.PWD | path join bin))
}

# Runs the installed pnpm, to catch changes in its completion protocol.
@test
def pnpm-completions-offer-the-candidates-of-pnpm [] {
    {scripts: {build: 'echo bundled', 'build:watch': 'echo watching', dev: 'echo serving'}}
    | to json | save package.json
    assert equal ('pnpm run ' | commandline complete | sort) [build 'build:watch' dev]
    assert equal ('pnpm run bu' | commandline complete | sort) [build 'build:watch']
    assert ('dlx' in ('pnpm dl' | commandline complete))
    assert ('--frozen-lockfile' in ('pnpm install --fro' | commandline complete))
}

@test
def pnpm-completions-fall-back-to-files [] {
    touch notes.txt
    fake-pnpm 'echo broken; exit 1' "echo broken\r\nexit /b 1"
    assert equal ('pnpm run no' | commandline complete) [notes.txt]
    fake-pnpm 'exit 0' 'exit /b 0'
    assert equal ('pnpm run no' | commandline complete) [notes.txt]
    $env.PATH = []
    assert equal ('pnpm run no' | commandline complete) [notes.txt]
}
