# Update Nushell, the way it was installed, then pull the latest profile.

const profile = (path self | path dirname | path dirname)
const release = 'https://github.com/nushell/nushell/releases/latest/download'
# The exit code of winget upgrade when no newer version is available.
const winget_up_to_date = -1978335189

# How the Nushell running from executable was installed: with Homebrew, with winget,
# as a release binary in ~/.local/bin (see install.sh), or in some other way.
export def install-method [executable: string, home: string, os: string]: nothing -> string {
    let path = ($executable | str replace --all '\' '/')
    if $os == windows {
        if $path =~ '(?i)/(Programs/nu|Program Files/nu|WinGet)/' { 'winget' } else { 'other' }
    } else if $path =~ '/(Cellar|opt)/nushell/' or $path =~ '(homebrew|linuxbrew)/' {
        'brew'
    } else if ($path | path dirname) == $"($home)/.local/bin" {
        'binary'
    } else {
        'other'
    }
}

# The release archive for a system, found in the content of the SHA256SUMS file.
export def find-asset [sums: string, os: string, arch: string]: nothing -> record<name: string, version: string, sha256: string> {
    let target = match [$os $arch] {
        ['linux' 'x86_64'] => 'x86_64-unknown-linux-musl'
        ['linux' 'aarch64'] => 'aarch64-unknown-linux-musl'
        ['linux' 'arm'] => 'armv7-unknown-linux-musleabihf'
        ['macos' 'x86_64'] => 'x86_64-apple-darwin'
        ['macos' 'aarch64'] => 'aarch64-apple-darwin'
        _ => { error make {msg: $"No Nushell binary for ($os) ($arch)"} }
    }
    let found = ($sums
        | lines
        | parse --regex '^(?<sha256>[0-9a-f]{64})\s+(?<name>nu-(?<version>[^-]+)-(?<target>.+)\.tar\.gz)$'
        | where target == $target)
    if ($found | is-empty) { error make {msg: $"No Nushell release for ($target)"} }
    $found | first | select name version sha256
}

# Run a download, trying it up to three times. In CI, GitHub once answered HTTP 618
# for SHA256SUMS, seconds after install.sh had downloaded the same file. The likely
# cause, unconfirmed, is its temporary download URL being seen as expired.
export def retry [download: closure, --delay: duration = 2sec] {
    for attempt in 1..2 {
        try {
            return (do $download)
        } catch {
            sleep ($delay * $attempt)
        }
    }
    do $download
}

# The content of a file of the latest Nushell release.
export def fetch-release [file: string]: nothing -> binary {
    # Read whole inside retry, so that an interrupted transfer is tried again too.
    retry { http get --raw $"($release)/($file)" | into binary }
}

# Replace the binaries of directory with the latest release, unless current is it.
# fetch returns the content of a release file from its name.
export def update-binary [directory: path, current: string, fetch: closure] {
    let sums = (do $fetch SHA256SUMS | into binary | decode utf-8)
    let asset = (find-asset $sums $nu.os-info.name $nu.os-info.arch)
    if $asset.version == $current {
        print $"Nushell ($current) is up to date."
        return
    }
    let temp = (mktemp --directory --tmpdir 'nushell-update.XXXXXXXX')
    try {
        let archive = ($temp | path join $asset.name)
        do $fetch $asset.name | save --raw $archive
        if (open --raw $archive | hash sha256) != $asset.sha256 {
            error make {msg: $"Checksum mismatch for ($asset.name)"}
        }
        ^tar -xzf $archive -C $temp
        let extracted = ($temp | path join ($asset.name | str replace '.tar.gz' ''))
        for file in (ls $extracted | get name | where {|file| $file | path basename | str starts-with nu }) {
            let target = ($directory | path join ($file | path basename))
            # Renaming over a running program works, writing into it does not.
            cp $file $"($target).new"
            mv --force $"($target).new" $target
        }
    } catch {|failure|
        rm --recursive --force $temp
        error make $failure.raw
    }
    rm --recursive --force $temp
    print $"Nushell updated to ($asset.version)."
}

def update-with-winget [] {
    # Without this argument, winget would update a machine-wide install for the user only.
    let machine = if ($nu.current-exe | str contains 'Program Files') {
        [--override 'ALLUSERS=1 /passive /norestart']
    } else { [] }
    try {
        ^winget upgrade --id Nushell.Nushell --exact --source winget ...$machine
    } catch {|failure|
        if $failure.exit_code? != $winget_up_to_date { error make $failure.raw }
    }
}

def update-nushell [] {
    match (install-method $nu.current-exe $nu.home-dir $nu.os-info.name) {
        'winget' => { update-with-winget }
        'brew' => { ^brew upgrade nushell }
        'binary' => {
            update-binary ($nu.current-exe | path dirname) (version).version {|file| fetch-release $file }
        }
        _ => {
            print --stderr $"(ansi yellow_bold)Warning:(ansi reset) update-profile does not know how ($nu.current-exe) was installed. Update Nushell yourself."
        }
    }
}

# Pull the profile repository, refusing to merge or to overwrite local changes.
export def pull-profile [directory: path] {
    ^git -C $directory pull --ff-only
}

# Update Nushell and this profile to their latest versions.
export def main [] {
    print $"(ansi green_bold)Updating Nushell(ansi reset)"
    update-nushell
    print $"(ansi green_bold)Updating the profile(ansi reset)"
    pull-profile $profile
    print 'Open a new terminal to use the new versions.'
}
