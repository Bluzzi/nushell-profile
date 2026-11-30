use std/assert
use std/testing *
use redirect-powershell.nu [main apply insert strip]

# The real PowerShell profiles are never touched: the tests work on a local file.
@test
def redirect-powershell-adds-the-block-once-above-the-profile [] {
    'Set-Alias ll ls' | save profile.ps1
    apply profile.ps1
    apply profile.ps1
    let text = (open --raw profile.ps1)
    assert ($text | str starts-with '# >>> redirect-powershell')
    assert ($text | str ends-with "\n\nSet-Alias ll ls\n")
    assert equal ($text | split row '<<< redirect-powershell <<<' | length) 2
}

@test
def redirect-powershell-creates-a-missing-profile [] {
    apply PowerShell/profile.ps1
    assert ((open --raw PowerShell/profile.ps1 | str trim) == (insert ''))
}

@test
def redirect-powershell-removes-only-its-block [] {
    let original = "Set-Alias ll ls\n\nfunction hi { 'hi' }\n"
    $original | save profile.ps1
    apply profile.ps1
    apply profile.ps1 --remove
    assert equal (open --raw profile.ps1) $original
}

@test
def redirect-powershell-leaves-a-profile-without-block-unchanged [] {
    assert equal (strip "Set-Alias ll ls\n") "Set-Alias ll ls\n"
}
