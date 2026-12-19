use std/assert
use std/testing *
use install-git-config.nu [main apply git-path includes]

const shared = (path self | path dirname | path dirname | path join git config)

# The real global Git configuration is never touched: Git reads a local file instead.
def --env use-local-config [] {
    $env.GIT_CONFIG_GLOBAL = ($env.PWD | path join gitconfig)
}

@test
def install-git-config-adds-the-include-once [] {
    use-local-config
    "[user]\n\tname = test\n" | save gitconfig
    apply $shared
    apply $shared
    assert equal (includes) [(git-path $shared)]
    assert equal (^git config --global user.name | str trim) test
}

@test
def install-git-config-applies-the-shared-settings [] {
    use-local-config
    apply $shared
    assert equal (^git config --global --includes --get merge.autoStash | str trim) 'true'
    assert equal (^git config --global --includes --get rebase.autoStash | str trim) 'true'
}

@test
def install-git-config-recognizes-an-include-with-backslashes [] {
    use-local-config
    ^git config --global --add include.path ($shared | path expand)
    apply $shared
    assert equal (includes | length) 1
}

@test
def install-git-config-removes-only-its-include [] {
    use-local-config
    ^git config --global --add include.path other.config
    apply $shared
    apply $shared --remove
    assert equal (includes) [other.config]
}
