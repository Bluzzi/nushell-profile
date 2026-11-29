# Display the 16 ANSI foreground colors on each of the 16 backgrounds.
export def main [] {
    let palette = [
        black red green yellow blue magenta cyan white
        dark_gray light_red light_green light_yellow light_blue light_magenta light_cyan light_gray
    ]
    for background in $palette {
        let cells = ($palette | each {|foreground|
            let style = (ansi --escape {fg: $foreground, bg: $background})
            $"($style) ($foreground | fill --width 13) (ansi reset)"
        } | str join '')
        print $"($cells) on ($background)"
    }
}
