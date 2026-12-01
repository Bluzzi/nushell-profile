# Install Git, Nushell and the profile on Windows. Safe to run again.
#
# irm https://raw.githubusercontent.com/Bluzzi/nushell-profile/main/install/install.ps1 | iex
#
# NUSHELL_PROFILE_REPO and NUSHELL_PROFILE_BRANCH install the profile from elsewhere.

# A script block keeps variables out of the caller's session, and errors are thrown
# because "exit" would close the terminal running "irm | iex".
& {
    $ErrorActionPreference = 'Stop'
    $repo = if ($env:NUSHELL_PROFILE_REPO) { $env:NUSHELL_PROFILE_REPO } else { 'https://github.com/Bluzzi/nushell-profile.git' }
    $branch = if ($env:NUSHELL_PROFILE_BRANCH) { $env:NUSHELL_PROFILE_BRANCH } else { 'main' }

    foreach ($tool in @(@{ command = 'git'; id = 'Git.Git' }, @{ command = 'nu'; id = 'Nushell.Nushell' })) {
        if (Get-Command $tool.command -ErrorAction SilentlyContinue) { continue }
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            throw 'winget not found: install "App Installer" from the Microsoft Store, then run this script again.'
        }
        Write-Host "`n==> Installing $($tool.id)"
        winget install --id $tool.id --exact --source winget --accept-source-agreements --accept-package-agreements
        if ($LASTEXITCODE -ne 0) { throw "winget could not install $($tool.id)." }
        # The installer changed the PATH of new terminals only: read it again.
        $env:Path = @($env:Path, [Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User')) -join ';'
        if (-not (Get-Command $tool.command -ErrorAction SilentlyContinue)) {
            throw "$($tool.command) is installed but not found: open a new terminal and run this script again."
        }
    }

    Write-Host "`n==> Installing the profile"
    $temp = Join-Path ([IO.Path]::GetTempPath()) "nushell-profile-$([Guid]::NewGuid())"
    try {
        git clone --quiet --depth 1 --branch $branch $repo $temp
        if ($LASTEXITCODE -ne 0) { throw "Could not download the profile from $repo." }
        nu --no-config-file (Join-Path $temp 'install/install.nu') $repo $branch
        if ($LASTEXITCODE -ne 0) { throw 'Could not install the profile.' }
    }
    finally {
        if (Test-Path $temp) { Remove-Item -Recurse -Force $temp }
    }

    Write-Host "`n==> Done`nOpen a new terminal, then run: nu"
}
