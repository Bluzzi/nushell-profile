use pnpm-completions.nu *
use git-completions.nu complete-git

$env.config.completions.external.completer = {|place|
    let command = ($place.command.0? | default '' | path basename | str lowercase)
    if $command in ['git' 'git.exe'] { complete-git $place.command }
}
