use std/assert
use std/testing *

const profile = (path self | path dirname)

@test
def profile-parses [] {
    assert (nu-check --debug ($profile | path join config.nu))
}

@test
def profile-loads-without-git [] {
    let check = '
        if $env.config.history.file_format != sqlite { error make {msg: "history"} }
        if (scope commands | where name =~ "^gh " | is-not-empty) { error make {msg: "gh extra commands"} }
        if $env.config.show_banner != short { error make {msg: "banner"} }
        if ($env.PROMPT_INDICATOR | ansi strip) != " ❯ " { error make {msg: "indicator"} }
        if (scope commands | where name =~ "^z " | is-not-empty) { error make {msg: "z helpers leaked"} }
    '
    let result = (with-env {PATH: []} {
        ^$nu.current-exe --config-home $profile --config ($profile | path join config.nu) -c $check | complete
    })
    assert equal $result.exit_code 0 $result.stderr
    assert equal $result.stderr ''
}
