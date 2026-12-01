# Check the machine after install.sh or install.ps1, and run update-profile on it.
# It changes the installed Nushell and profile: only CI runs it, on a disposable machine.
#
# nu -n tests/check-install.nu

use std/assert
use ../commands/update-profile.nu [install-method update-binary]

const release = 'https://github.com/nushell/nushell/releases/latest/download'

def main [] {
    let config = ($nu.default-config-dir | path join config.nu)
    assert (nu-check --debug $config)

    let method = (install-method $nu.current-exe $nu.home-dir $nu.os-info.name)
    print $"Nushell ($nu.current-exe), installed with: ($method)"
    assert ($method != other)

    ^$nu.current-exe --config $config --commands update-profile

    # The release just installed is the latest one: claim an older version to download it again.
    if $method == binary {
        update-binary ($nu.current-exe | path dirname) '0.0.0' {|file| http get --raw $"($release)/($file)" }
        ^$nu.current-exe --no-config-file --commands version
    }
    print 'The installation works.'
}
