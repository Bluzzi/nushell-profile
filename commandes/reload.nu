# Restart Nushell so the whole configuration loads from scratch in this terminal.
# On Windows, exec runs the new shell and exits once it does.
export def main [] {
    if not $nu.is-interactive {
        error make {msg: 'reload requires an interactive Nushell session'}
    }
    exec $nu.current-exe
}
