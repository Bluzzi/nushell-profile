use std/clip

# The clipboard tool for this system, falling back to the terminal's OSC 52.
export def backend []: nothing -> string {
    let os = $nu.os-info.name
    if $os == windows {
        'powershell'
    } else if $os == macos {
        'pbcopy'
    } else if $os == linux and ($env.WAYLAND_DISPLAY? | is-not-empty) and (which wl-copy | is-not-empty) {
        'wl-copy'
    } else if $os == linux and ($env.DISPLAY? | is-not-empty) and (which xclip | is-not-empty) {
        'xclip'
    } else {
        'osc52'
    }
}

# Copy text from the pipeline to the system or terminal clipboard.
export def main []: string -> nothing {
    let text = $in
    match (backend) {
        powershell => {
            $text | encode base64 | ^powershell.exe -NoProfile -NonInteractive -STA -Command '
                $ErrorActionPreference = "Stop"
                $bytes = [Convert]::FromBase64String([Console]::In.ReadToEnd())
                Set-Clipboard -Value ([System.Text.Encoding]::UTF8.GetString($bytes))
            '
        }
        pbcopy => { $text | ^pbcopy }
        wl-copy => { $text | ^wl-copy }
        xclip => { $text | ^xclip -selection clipboard }
        osc52 => { $text | clip copy52 }
    }
}
