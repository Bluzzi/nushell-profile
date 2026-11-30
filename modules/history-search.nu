# Each command once, the most recently run first. The input is oldest first, as history is.
export def entries [commands: list<string>]: nothing -> list<string> {
    $commands | reverse | uniq
}

# Pick a past command by fuzzy search and put it on the command line, without
# running it. Esc leaves the line as it was.
export def main [] {
    let commands = (entries (history | get -o command | default []))
    if ($commands | is-empty) { return }
    let chosen = ($commands
        | input list --fuzzy --display {|command| $command | str replace --all --regex '\r?\n' ' ' } 'History')
    if $chosen != null { commandline edit --replace $chosen }
}
