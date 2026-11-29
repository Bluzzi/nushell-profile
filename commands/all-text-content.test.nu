use std/assert
use std/testing *
use all-text-content.nu [main]
use ../tests/helpers.nu make-repo

@test
def all-text-content-reads-utf8-files-in-order [] {
    mkdir 'text [fixture]'
    let text = $"Crème 🍋(char crlf)ça va(char nl)"
    $text | save --raw 'text [fixture]/01.txt'
    'déjà vu' | save --raw 'text [fixture]/02.txt'
    0x[00 ff] | save --raw 'text [fixture]/03.bin'

    assert equal (all-text-content 'text [fixture]/01.txt') $text
    assert equal (all-text-content 'text [fixture]') ($text + 'déjà vu')
    assert error { all-text-content 'text [fixture]/03.bin' }
    assert error { all-text-content missing }
}

@test
def all-text-content-skips-git-dependencies-and-env [] {
    mkdir plain/.git plain/node_modules/lib
    'kept' | save plain/a.txt
    'git internals' | save plain/.git/config
    'dependency' | save plain/node_modules/lib/index.js
    'SECRET=1' | save plain/.env
    'SECRET=2' | save plain/.env.local
    assert equal (all-text-content plain) 'kept'
}

@test
def all-text-content-follows-gitignore-in-a-repository [] {
    make-repo repo
    "ignored.txt\n" | save repo/.gitignore
    'ignored' | save repo/ignored.txt
    'untracked' | save repo/untracked.txt
    assert equal (all-text-content repo) "ignored.txt\n2untracked"
}
