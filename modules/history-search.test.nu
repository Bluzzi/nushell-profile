use std/assert
use std/testing *
use history-search.nu entries

const profile = (path self | path dirname | path dirname)

@test
def history-search-lists-each-command-once-newest-first [] {
    assert equal (entries [ls 'git status' ls pwd]) [pwd ls 'git status']
    assert equal (entries []) []
}

# Runs what Ctrl+R runs, from another directory. The shell running it gets an empty
# configuration directory, hence an empty history, so no list opens. It stops
# before the search if that history is not empty, instead of waiting for a key.
@test
def history-search-is-bound-to-ctrl-r [] {
    # Nushell warns about a configuration directory that holds nothing.
    mkdir nushell
    touch nushell/config.nu
    let check = '
        let binding = ($env.config.keybindings | where modifier == control and keycode == char_r | last)
        let script = $"if \(history | is-not-empty\) { error make {msg: history} }; ($binding.event.cmd)"
        with-env {XDG_CONFIG_HOME: $env.PWD} { ^$nu.current-exe --no-config-file --commands $script }
    '
    let result = (^$nu.current-exe --config-home $profile --config ($profile | path join config.nu) -c $check | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert equal $result.stderr ''
}
