# Candidates computed by winget itself, or null to fall back to file completion.
export def main [spans: list<string>] {
    let line = ($spans | str join ' ')
    let result = (try {
        ^winget complete $"--word=($spans | last)" $"--commandline=($line)" $"--position=($line | str length)" | complete
    } catch { null })
    if $result == null or $result.exit_code != 0 { return null }
    # Names holding spaces must reach winget as a single argument.
    let candidates = ($result.stdout | lines | compact --empty
        | each {|value| if ($value | str contains ' ') { $'"($value)"' } else { $value } })
    if ($candidates | is-empty) { null } else { $candidates }
}
