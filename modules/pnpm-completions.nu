# Scripts of the package.json in the current directory, with their command as description.
def scripts [] {
    let scripts = (try { open package.json | get -o scripts } catch { null })
    if ($scripts | describe) !~ '^record' { return [] }
    $scripts | transpose value description
    | update description {|row| if ($row.description | describe) == 'string' { $row.description } else { '' } }
}

# Script names for pnpm run, or null to fall back to file completion elsewhere.
export def main [spans: list<string>] {
    if ($spans | length) != 3 or $spans.1 != run { return null }
    let prefix = ($spans | last)
    scripts | where {|script| $script.value starts-with $prefix }
}
