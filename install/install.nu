# Put the profile in the Nushell configuration directory, as a Git repository that
# update-profile can pull. install.sh and install.ps1 run this once Git and Nushell
# are installed.

# The oldest Nushell version the profile supports.
const minimum = {major: 0, minor: 117}

def --wrapped git-in [directory: path, ...args: string] {
    ^git -C $directory ...$args
}

# Whether a Nushell version is recent enough for the profile.
export def supported [version: record<major: int, minor: int>]: nothing -> bool {
    $version.major > $minimum.major or ($version.major == $minimum.major and $version.minor >= $minimum.minor)
}

# Rename a file to the first free name among file.bak, file.bak.1, file.bak.2…
def back-up [file: path] {
    mut target = $"($file).bak"
    mut index = 0
    while ($target | path exists) {
        $index += 1
        $target = $"($file).bak.($index)"
    }
    mv $file $target
    print $"Saved your ($file | path basename) as ($target)"
}

# Check out the profile in directory, or update it when it is already there. Files it
# would replace are renamed first, as well as env.nu, which would change how it loads.
export def install-profile [directory: path, repo: string, branch: string] {
    mkdir $directory
    let directory = ($directory | path expand)
    if not ($directory | path join .git | path exists) {
        git-in $directory init --quiet -b $branch
    }

    let origin = (git-in $directory remote | lines | where $it == origin)
    if ($origin | is-empty) {
        git-in $directory remote add origin $repo
    } else {
        let url = (git-in $directory remote get-url origin | str trim)
        if $url != $repo {
            error make {msg: $"($directory) is already a Git repository of ($url). Move it elsewhere, then install again."}
        }
    }

    if (git-in $directory rev-parse --verify --quiet HEAD | complete).exit_code == 0 {
        git-in $directory pull --ff-only
        print $"Profile updated in ($directory)"
        return
    }

    git-in $directory fetch --quiet origin $branch
    git-in $directory ls-tree -r -z --name-only $"origin/($branch)"
    | split row (char nul)
    | append env.nu
    | uniq
    | where {|file| $file | is-not-empty }
    | each {|file| $directory | path join $file }
    | where {|file| ($file | path type) in [file symlink] }
    | each {|file| back-up $file }
    git-in $directory checkout --quiet -B $branch --track $"origin/($branch)"
    print $"Profile installed in ($directory)"
}

export def main [repo: string, branch: string] {
    let current = (version)
    if not (supported $current) {
        error make {msg: $"The profile requires Nushell ($minimum.major).($minimum.minor) or newer, found ($current.version): update it, then install again."}
    }
    install-profile $nu.default-config-dir $repo $branch
}
