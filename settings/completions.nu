$env.config.completions.partial = false

# Completers that need the whole command line, keyed by command name.
$env.config.completions.external.completer = {|place|
    use ../modules/docker-completions.nu
    use ../modules/pnpm-completions.nu
    use ../modules/winget-completions.nu
    match ($place.command.0? | default '' | path parse | get stem | str lowercase) {
        docker => { docker-completions $place.command }
        pnpm => { pnpm-completions $place.command }
        winget => { winget-completions $place.command }
        _ => null
    }
}
