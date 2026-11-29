def read-text [file: path] {
    let bytes = (open --raw $file | into binary)
    let text = ($bytes | decode utf-8)
    if ($text | str contains (char nul)) or (($text | into binary) != $bytes) {
        error make {msg: $"Not a UTF-8 text file: ($file)"}
    }
    $text
}

# Files under the current directory, minus .env files. In a Git repository, Git
# lists them, which skips .git and ignored files; elsewhere .git and node_modules are skipped.
def candidate-files [] {
    let git = (try { ^git ls-files -z --cached --others --exclude-standard | complete } catch { {exit_code: 1} })
    let tracked = if $git.exit_code == 0 { $git.stdout | split row (char nul) | compact --empty } else { [] }
    if ($tracked | is-not-empty) { $tracked } else {
        glob --no-dir --no-symlink --exclude ['**/.git/**' '**/node_modules/**'] '**/*'
    }
    | where {|file| ($file | path basename) !~ '^\.env(\..*)?$' }
}

# Read UTF-8 files in path order, preserving their line endings.
export def main [path: path]: nothing -> string {
    match ($path | path type) {
        file => { read-text $path }
        dir => {
            cd $path
            candidate-files | sort | each {|file| try { read-text $file } } | str join ''
        }
        _ => { error make {msg: $"Not an existing file or directory: ($path)"} }
    }
}
