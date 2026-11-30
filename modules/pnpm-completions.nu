# Candidates computed by pnpm itself, or null to fall back to file completion.
export def main [spans: list<string>] {
    let result = (try { ^pnpm completion-server -- ...$spans | complete } catch { null })
    if $result == null or $result.exit_code != 0 { return null }
    let candidates = ($result.stdout | lines)
    if ($candidates | is-empty) { null } else { $candidates }
}
