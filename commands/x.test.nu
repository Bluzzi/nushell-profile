use std/assert
use std/testing *
use x.nu [main]

# Opening an existing path would launch an application, so only the failure is checked.
@test
def x-rejects-a-missing-path [] {
    assert error { x missing-file.txt }
}
