use std/assert
use std/testing *
use ../tests/helpers.nu fake-command
use winget-completions.nu

@test
def winget-completions-offer-the-candidates-of-winget [] {
    fake-command winget "printf 'Git\\nVisual Studio\\n'" "echo Git\r\necho Visual Studio"
    assert equal (winget-completions [winget install '']) [Git '"Visual Studio"']
}

@test
def winget-completions-fall-back-to-files [] {
    fake-command winget 'exit 1' 'exit /b 1'
    assert equal (winget-completions [winget install '']) null
    fake-command winget 'exit 0' 'exit /b 0'
    assert equal (winget-completions [winget install '']) null
}
