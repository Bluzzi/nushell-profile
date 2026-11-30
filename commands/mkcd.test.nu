use std/assert
use std/testing *
use mkcd.nu [main]

@test
def mkcd-creates-the-parents-and-moves-there [] {
    let start = (pwd)
    mkcd 'new parent/child'
    assert equal (pwd) ($start | path join 'new parent' child)
}

@test
def mkcd-moves-into-an-existing-directory [] {
    let start = (pwd)
    mkdir existing
    mkcd existing
    assert equal (pwd) ($start | path join existing)
}
