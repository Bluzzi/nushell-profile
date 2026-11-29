# Show a compact Git log. Unrecognized arguments are passed to git log.
export def --wrapped main [--with-committer, ...args: string] {
    let committer = if $with_committer { ' %C(red)%cd %<(18)%C(blue)%cn' } else { '' }
    let format = ('%C(yellow)%h %C(red)%ad %<(18)%C(blue)%an' + $committer + '%C(green)%d%C(reset) %s')
    ^git log --color=always --date=iso $"--pretty=format:($format)" ...$args
}
