use std/assert
use std/testing *
use colors.nu [main]

@test
def colors-shows-each-foreground-on-each-background [] {
    let rows = (colors | ansi strip | lines)
    let backgrounds = ($rows | each {|row| $row | split row ' on ' | last })
    assert equal ($backgrounds | length) 16
    assert equal ($backgrounds | uniq | length) 16
    assert ($rows | all {|row| $row starts-with ' black ' and ($row | str contains ' light_gray ') })
}
