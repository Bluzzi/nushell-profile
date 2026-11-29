use std/assert
use std/testing *
source ../settings/completions.nu

@test
def pnpm-completions-offer-the-scripts-of-the-current-package [] {
    mkdir workspace/packages/web
    {scripts: {root: 'echo root'}} | to json | save workspace/package.json
    cd workspace/packages/web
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
    assert not ('pnpm install bu' | commandline complete | any {|value| $value == 'build:watch' })
}
