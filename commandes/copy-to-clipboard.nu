use std/clip

# Copy text from the pipeline to the system or terminal clipboard.
export def main []: string -> nothing {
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
