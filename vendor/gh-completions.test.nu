use std/assert
use std/testing *
use gh-completions.nu gh

# Only completions that need neither gh nor the network.
@test
def gh-completions-offer-commands-and-options [] {
    assert ('checkout' in ('gh pr che' | commandline complete))
    assert ('--draft' in ('gh pr create --dr' | commandline complete))
}
