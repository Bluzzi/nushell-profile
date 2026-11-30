$env.config.completions.partial = false

# Completers that need the whole command line, keyed by command name.
$env.config.completions.external.completer = {|place|
    use ../modules/pnpm-completions.nu
    match ($place.command.0? | default '' | path parse | get stem | str lowercase) {
        pnpm => { pnpm-completions $place.command }
        _ => null
    }
}
