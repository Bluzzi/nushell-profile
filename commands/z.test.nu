use std/assert
use std/testing *
use z.nu [main list-entries ranked-dirs track-visit]

const module = (path self | path dirname | path join z.nu)

def database [] { open ($nu.data-dir | path join directory-visits.db) }

def make-dirs [...names: string] {
    mkdir ...$names
    $names | each { path expand }
}

@test
def z-ranks-by-frecency [] {
    let dirs = (make-dirs 'older project' 'recent project' 'missing project')
    let old = $dirs.0
    let recent = $dirs.1
    let gone = $dirs.2
    for _ in 1..3 { track-visit $old 2026-11-10T00:00:00Z }
    track-visit $recent 2026-11-21T23:30:00Z
    track-visit $gone 2026-11-21T23:59:00Z
    rm $gone
    let ranked = (ranked-dirs [PROJECT] 2026-11-22T00:00:00Z)
    assert equal ($ranked | get path) [$gone $recent $old]
    assert equal ($ranked | get visits) [1 1 3]
    assert equal ($ranked | get score) [4.0 4.0 1.5]
}

@test
def z-matches-terms-in-order-and-the-last-in-the-last-component [] {
    let dirs = (make-dirs alpha/beta alpha/gamma)
    for dir in $dirs { track-visit $dir }
    assert equal (ranked-dirs [alpha beta] | get path) [$dirs.0]
    assert equal (ranked-dirs [alpha] | get path) []
    assert equal (ranked-dirs [beta alpha] | get path) []
}

@test
def z-jumps-skipping-the-current-and-missing-directories [] {
    let dirs = (make-dirs 'older project' 'recent project' 'missing project')
    let old = $dirs.0
    let recent = $dirs.1
    let gone = $dirs.2
    let now = (date now)
    for _ in 1..3 { track-visit $old ($now - 10day) }
    track-visit $recent ($now - 2hr)
    track-visit $gone ($now - 1min)
    rm $gone

    z $old
    assert equal (pwd) $old
    z project
    assert equal (pwd) $recent
    assert equal (database | query db 'SELECT path FROM visits ORDER BY path' | get path) [$old $recent]
    z project
    assert equal (pwd) $old
    z recent project
    assert equal (pwd) $recent
    assert error { z 'an unknown directory' }
}

# The list itself needs a terminal: only the cases that do not open it are tested.
@test
def z-without-words-fails-with-nothing-to-pick [] {
    assert error { z }
    let dirs = (make-dirs current missing)
    for dir in $dirs { track-visit $dir }
    rm $dirs.1
    cd $dirs.0
    assert error { z }
    assert equal (pwd) $dirs.0
}

@test
def z-ranks-every-directory-without-words [] {
    let dirs = (make-dirs older frequent)
    track-visit $dirs.0
    for _ in 1..3 { track-visit $dirs.1 }
    assert equal (ranked-dirs [] | get path) [$dirs.1 $dirs.0]
}

@test
def z-lists-names-then-paths-aligned [] {
    let dirs = [('projects' | path join app) ('projects' | path join 'été-site')]
    assert equal (list-entries $dirs) [
        {path: $dirs.0, label: $"app        ($dirs.0)"}
        {path: $dirs.1, label: $"été-site   ($dirs.1)"}
    ]
    assert equal (list-entries []) []
}

@test
def z-decays-visits-past-the-cap [] {
    let dirs = (make-dirs frequent new)
    track-visit $dirs.0
    database | query db 'UPDATE visits SET visits = 10000' | ignore
    track-visit $dirs.1
    assert equal (database | query db 'SELECT path, visits FROM visits') [{path: $dirs.0, visits: 9000}]
}

@test
def z-records-visits-from-concurrent-shells [] {
    let command = $"use ($module | to nuon) track-visit; track-visit ."
    let results = (1..8 | par-each { ^$nu.current-exe -n -c $command | complete })
    for result in $results { assert equal $result.exit_code 0 $result.stderr }
    assert equal (database | query db 'SELECT visits FROM visits' | get visits) [8]
}

@test
def z-hook-records-directory-changes-in-interactive-shells [] {
    let script = $"
        $env.config.hooks.env_change.PWD = [{|| 'existing hook' }]
        use ($module | to nuon) [main]
        let hooks = $env.config.hooks.env_change.PWD
        if \($hooks | length\) != 2 { exit 1 }
        do \($hooks | last\) null \(pwd\)
    "
    let result = (^$nu.current-exe -n -i -c $script | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert equal (database | query db 'SELECT path FROM visits' | get path) [(pwd)]
}
