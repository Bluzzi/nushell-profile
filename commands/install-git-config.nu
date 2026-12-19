# The Git settings shared by every machine, kept in the profile.
const shared = (path self | path dirname | path dirname | path join git config)

# A path as Git expects it in include.path: with forward slashes, also on Windows.
export def git-path [path: string]: nothing -> string {
    $path | path expand | str replace --all '\' '/'
}

# The include.path entries of the global Git configuration.
export def includes []: nothing -> list<string> {
    # git config exits with 1 when the key is missing.
    ^git config --global --get-all include.path | complete | get stdout | lines
}

# Include file from the global Git configuration, or take it out with --remove.
export def apply [file: string, --remove] {
    let target = (git-path $file)
    let present = ((includes) | any {|entry| (git-path $entry) == $target })
    if $remove {
        if $present { ^git config --global --fixed-value --unset-all include.path $target }
    } else if not $present {
        ^git config --global --add include.path $target
    }
}

# Apply the Git settings of the profile (git/config) on this machine, by including them
# from the global Git configuration. Run it once per machine: update-profile then
# brings their changes. Use --remove to stop including them.
export def main [
    --remove # Remove the include from the global Git configuration.
] {
    if (which git | is-empty) {
        error make {msg: 'Git is not installed'}
    }
    apply $shared --remove=$remove
    print $"(if $remove { 'Removed' } else { 'Included' }) (git-path $shared) (if $remove { 'from' } else { 'in' }) the global Git configuration"
}
