# Bits of the directive ending Docker's answer: the request failed (1), or Docker
# expects file names (8) or directory names (16).
const use_files = [1 8 16]
const no_files = 4

# Candidates computed by Docker itself, or null to fall back to file completion.
export def main [spans: list<string>] {
    let result = (try { ^docker __complete ...($spans | skip 1) | complete } catch { null })
    if $result == null or $result.exit_code != 0 { return null }
    let lines = ($result.stdout | lines)
    let directive = ($lines | where $it =~ '^:\d+$' | get -o 0 | default ':1' | str substring 1.. | into int)
    if ($use_files | any {|bit| ($directive | bits and $bit) != 0 }) { return null }
    let candidates = ($lines
        | take while {|line| $line !~ '^:\d+$' }
        | each {|line|
            let parts = ($line | split row --number 2 "\t")
            {value: $parts.0, description: ($parts.1? | default '')}
        })
    if ($candidates | is-empty) and ($directive | bits and $no_files) == 0 { null } else { $candidates }
}
