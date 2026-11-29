use std/assert
use std/testing *
use copy-to-clipboard.nu [main backend]

const module = (path self | path dirname | path join copy-to-clipboard.nu)

# Only the terminal fallback is exercised: the other backends would overwrite the real clipboard.
@test
def copy-to-clipboard-picks-the-platform-tool [] {
    let expected = match $nu.os-info.name { windows => 'powershell', macos => 'pbcopy', _ => 'osc52' }
    with-env {WAYLAND_DISPLAY: '', DISPLAY: ''} {
        assert equal (backend) $expected
        if $expected == 'osc52' {
            let script = $"use ($module | to nuon) [main]; 'hé' | copy-to-clipboard"
            let result = (^$nu.current-exe -n -c $script | complete)
            assert equal $result.exit_code 0 $result.stderr
            assert ($result.stdout | str contains ('hé' | encode base64))
        }
    }
}
