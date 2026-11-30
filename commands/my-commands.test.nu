use std/assert
use std/testing *
use my-commands.nu [main format-params]

def sample [path: string, count?: int, ...rest, --mode (-m): string, --force] {}

@test
def my-commands-lists-profile-commands-only [] {
    let names = (my-commands --data | get name)
    assert ('my-commands' in $names)
    assert ('banner' not-in $names)
    assert ('pwd' not-in $names)
}

@test
def my-commands-formats-each-kind-of-parameter [] {
    let params = (help commands | where name == sample | get 0.params)
    assert equal (format-params $params) '<path> [count] ...rest --mode(-m) <string> --force'
}

@test
def my-commands-separates-each-command-with-a-line [] {
    let lines = (my-commands | ansi strip | lines)
    let commands = (my-commands --data | length)
    assert equal ($lines | where {|line| $line starts-with '├' } | length) $commands
}
