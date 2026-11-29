# Reparse the active configuration in the current interactive session.
export def main [] {
    if not $nu.is-interactive {
        error make {msg: 'reload requires an interactive Nushell session'}
    }
    let config = ($nu.config-path | to nuon)
    commandline edit --accept $"source ($config)"
}
