# Encode UTF-8 text as Base64.
export def btoa [...words: string]: [nothing -> string, string -> string] {
    ($in | default ($words | str join ' ')) | encode base64
}

# Decode Base64 text as UTF-8.
export def atob [...words: string]: [nothing -> string, string -> string] {
    ($in | default ($words | str join ' '))
    | str replace --all --regex '[[:space:]]' ''
    | decode base64
    | decode utf-8
}

# Encode a file to Base64 and save the result.
export def convert-to-base64-file [input: path, output: path] {
    if ($input | path type) != 'file' {
        error make {msg: $"Input file does not exist: ($input)"}
    }
    open --raw $input | encode base64 | save --raw --force $output
}

# Resolve an existing directory to an absolute path.
export def absolute-path [directory: string]: nothing -> string {
    if ($directory | is-empty) or (($directory | path type) != 'dir') {
        error make {msg: $"Not an existing directory: ($directory)"}
    }
    $directory | path expand --strict
}

def read-text [file: path] {
    let bytes = (open --raw $file | into binary)
    let text = ($bytes | decode utf-8)
    if ($text | str contains (char nul)) or (($text | into binary) != $bytes) {
        error make {msg: $"Not a UTF-8 text file: ($file)"}
    }
    $text
}

# Read UTF-8 files in path order, preserving their line endings.
export def all-text-content [path: path]: nothing -> string {
    match ($path | path type) {
        file => { read-text $path }
        dir => {
            cd $path
            glob --no-dir --no-symlink --exclude ['**/.env'] '**/*'
            | sort
            | each {|file| try { read-text $file } }
            | str join ''
        }
        _ => { error make {msg: $"Not an existing file or directory: ($path)"} }
    }
}
