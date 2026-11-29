use std/assert
use std/testing *
use reload.nu [main]

@test
def reload-refuses-a-non-interactive-session [] {
    assert error { reload }
}
