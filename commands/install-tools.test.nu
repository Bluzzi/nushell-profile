use std/assert
use std/testing *
use ../tests/helpers.nu fake-command
use install-tools.nu [main tool-status]

const tools = [
    [name id command];
    [Present Example.Present present-tool]
    [Known Example.Known known-tool]
    [Absent Example.Absent absent-tool]
    [App Example.Known null]
]

# Nothing is ever installed: the tests only read the status, with a fake winget.
@test
def install-tools-detects-tools-from-their-command-or-winget [] {
    fake-command present-tool 'exit 0' 'exit /b 0'
    # This winget only knows the package Example.Known, its third argument.
    fake-command winget '[ "$3" = Example.Known ]' "if \"%3\"==\"Example.Known\" exit /b 0\r\nexit /b 1"
    $env.PATH = [($env.PWD | path join bin)]
    assert equal (tool-status $tools | get installed) [true true false true]
}

@test
def install-tools-works-without-winget [] {
    fake-command present-tool 'exit 0' 'exit /b 0'
    $env.PATH = [($env.PWD | path join bin)]
    assert equal (tool-status $tools | get installed) [true false false false]
}

@test
def install-tools-only-warns-outside-windows [] {
    if $nu.os-info.name == windows { return }
    assert equal (install-tools) null
}
