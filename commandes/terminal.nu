use std/clip

# Copy text from the pipeline to the system or terminal clipboard.
export def copy-to-clipboard []: string -> nothing {
    let text = $in
    match $nu.os-info.name {
        windows => {
            $text | encode base64 | ^powershell.exe -NoProfile -NonInteractive -STA -Command '
                $ErrorActionPreference = "Stop"
                $bytes = [Convert]::FromBase64String([Console]::In.ReadToEnd())
                Set-Clipboard -Value ([System.Text.Encoding]::UTF8.GetString($bytes))
            '
        }
        macos => { $text | ^pbcopy }
        linux => {
            if ($env.WAYLAND_DISPLAY? | is-not-empty) and (which wl-copy | is-not-empty) {
                $text | ^wl-copy
            } else if ($env.DISPLAY? | is-not-empty) and (which xclip | is-not-empty) {
                $text | ^xclip -selection clipboard
            } else {
                $text | clip copy52
            }
        }
        _ => { $text | clip copy52 }
    }
}

# Open a directory or file in the system file manager (current directory by default).
export def x [target: path = '.'] {
    let target = ($target | path expand)
    if not ($target | path exists) {
        error make {msg: $"x: path not found: ($target)"}
    }
    match $nu.os-info.name {
        # explorer.exe exits with 1 even on success, so its status is ignored.
        windows => { ^explorer.exe $target | complete | ignore }
        macos => { ^open $target }
        _ => { ^xdg-open $target }
    }
}

# Display the 16 ANSI foreground colors on each of the 16 backgrounds.
export def colors [] {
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
