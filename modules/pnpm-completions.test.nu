use std/assert
use std/testing *
use ../tests/helpers.nu fake-command
source ../settings/completions.nu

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
    fake-command pnpm 'echo broken; exit 1' "echo broken\r\nexit /b 1"
    assert equal ('pnpm run no' | commandline complete) [notes.txt]
    fake-command pnpm 'exit 0' 'exit /b 0'
    assert equal ('pnpm run no' | commandline complete) [notes.txt]
    $env.PATH = []
    assert equal ('pnpm run no' | commandline complete) [notes.txt]
}
