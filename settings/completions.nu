$env.config.completions.partial = false

# Completers that need the whole command line, keyed by command name.
$env.config.completions.external.completer = {|place|
    use ../modules/git-completions.nu
    use ../modules/pnpm-completions.nu
    match ($place.command.0? | default '' | path parse | get stem | str lowercase) {
        git => { git-completions $place.command }
        pnpm => { pnpm-completions $place.command }
        _ => null
    }
}
