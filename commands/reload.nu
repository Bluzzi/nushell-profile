# Restart Nushell so the whole configuration loads again in this terminal.
# The new shell inherits the current string environment variables and starts
# without the original launch flags. On Windows, exec runs the new shell as a
# child and exits once it does, so each reload keeps one more nu process alive.
export def main [] {
    if not $nu.is-interactive {
        error make {msg: 'reload requires an interactive Nushell session'}
    }
    exec $nu.current-exe
}
