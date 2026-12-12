const start_marker = '# >>> redirect-powershell (undo with the Nushell command: redirect-powershell --remove) >>>'
const end_marker = '# <<< redirect-powershell <<<'

# PowerShell code that replaces an interactive PowerShell session with Nushell.
# Sessions running -NonInteractive, or a command or script without -NoExit, stay in
# PowerShell, and so does every session when nu is not on the PATH. Terminals such as
# Orca start their shell with -NoExit -EncodedCommand <setup>, which must redirect:
# every Orca terminal opens Nushell, and so receives the commands Orca types in them.
# (A Nushell raw string cannot start with #, hence the markers are added separately.)
const body = r#'$redirectArgs = @([Environment]::GetCommandLineArgs() | Select-Object -Skip 1)
$redirectRunsCommand = $redirectArgs -match '^-(com|c$|fi|f$|enc|e$|ec$)'
$redirectKeepsOpen = $redirectArgs -match '^-noe'
if ([Environment]::UserInteractive -and (Get-Command nu -ErrorAction SilentlyContinue) -and
    -not ($redirectArgs -match '^-noni') -and (-not $redirectRunsCommand -or $redirectKeepsOpen)) {
  nu; exit $LASTEXITCODE
}
Remove-Variable redirectArgs, redirectRunsCommand, redirectKeepsOpen'#
const redirect = $"($start_marker)\n($body)\n($end_marker)"

# The current-user profile path of an installed PowerShell, or null when it is missing.
export def profile-path [shell: string]: nothing -> oneof<string, nothing> {
    if (which $shell | is-empty) { return null }
    let path = (^$shell -NoLogo -NoProfile -NonInteractive -Command '$PROFILE' | str trim)
    if ($path | is-empty) { null } else { $path }
}

# Remove the redirection block, and the blank lines around it, from profile text.
export def strip [text: string]: nothing -> string {
    let lines = ($text | lines)
    let start = ($lines | enumerate | where item == $start_marker | get index.0?)
    let end = ($lines | enumerate | where item == $end_marker | get index.0?)
    if $start == null or $end == null or $end < $start { return $text }
    let before = ($lines | take $start | str join "\n" | str trim --right)
    let after = ($lines | skip ($end + 1) | str join "\n" | str trim --left)
    [$before $after] | where {|part| $part | is-not-empty } | str join "\n\n"
}

# Add the redirection block at the top of profile text, replacing any previous one.
export def insert [text: string]: nothing -> string {
    let rest = (strip $text)
    if ($rest | is-empty) { $redirect } else { $"($redirect)\n\n($rest)" }
}

# Add or remove the redirection in the profile file at path.
export def apply [path: string, --remove] {
    let current = (if ($path | path exists) { open --raw $path } else { '' })
    let updated = (if $remove { strip $current } else { insert $current })
    if $updated == $current { return }
    mkdir ($path | path dirname)
    $"($updated | str trim --right)\n" | save --force $path
}

# Make interactive PowerShell 7 (pwsh) sessions open Nushell instead, for software that
# only offers to open PowerShell. Windows PowerShell stays as it is. Use --remove to
# restore PowerShell.
export def main [
    --remove # Remove the redirection from the PowerShell profile.
] {
    let path = (profile-path pwsh)
    if $path == null {
        error make {msg: 'PowerShell 7 (pwsh) is not installed'}
    }
    apply $path --remove=$remove
    print $"(if $remove { 'Removed from' } else { 'Added to' }) ($path)"
    # Earlier versions also redirected Windows PowerShell: take it out of its profile.
    let windows = (profile-path powershell)
    if $windows != null { apply $windows --remove }
}
