# Show the 16 ANSI foreground colors on each of the 16 backgrounds.
export def main []: nothing -> string {
    let palette = [
        black red green yellow blue magenta cyan white
        dark_gray light_red light_green light_yellow light_blue light_magenta light_cyan light_gray
    ]
    $palette | each {|background|
        let cells = ($palette | each {|foreground|
            $"(ansi --escape {fg: $foreground, bg: $background}) ($foreground | fill --width 13) (ansi reset)"
        } | str join '')
        $"($cells) on ($background)"
    } | str join (char nl)
}
