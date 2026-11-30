# Jump to visited directories ranked by frecency, after zoxide. Every directory
# change is recorded once config.nu imports this file.

# Past this total, every visit count decays by 10%, as zoxide's _ZO_MAXAGE.
const max_total_visits = 10000

def database-path [] { $nu.data-dir | path join directory-visits.db }

def visit-db [] {
    let file = (database-path)
    # Another shell may have created the file without its table yet: it is then still empty.
    let existing = (try { open $file } catch { null })
    if ($existing | describe) == 'SQLiteDatabase' { return $existing }

    mkdir ($file | path dirname)
    # ATTACH creates the file, and IF NOT EXISTS lets concurrent shells race safely.
    let memory = (stor open)
    $memory | query db 'ATTACH DATABASE ? AS profile_visits' --params [$file] | ignore
    try {
        $memory | query db 'CREATE TABLE IF NOT EXISTS profile_visits.visits (
            path TEXT PRIMARY KEY, visits INTEGER NOT NULL, last_visit INTEGER NOT NULL
        )' | ignore
    } catch {|failure|
        $memory | query db 'DETACH DATABASE profile_visits' | ignore
        error make $failure.raw
    }
    $memory | query db 'DETACH DATABASE profile_visits' | ignore
    open $file
}

export def track-visit [directory: directory, at?: datetime] {
    let db = (visit-db)
    let path = ($directory | path expand --strict)
    $db | query db 'INSERT INTO visits VALUES (?, 1, ?) ON CONFLICT(path) DO UPDATE SET
        visits = visits + 1, last_visit = max(last_visit, excluded.last_visit)' --params [$path ($at | default (date now) | into int)] | ignore
    $db | query db 'UPDATE visits SET visits = visits * 0.9 WHERE (SELECT sum(visits) FROM visits) > ?' --params [$max_total_visits] | ignore
    $db | query db 'DELETE FROM visits WHERE visits < 1' | ignore
}

def forget [path: string] {
    open (database-path) | query db 'DELETE FROM visits WHERE path = ?' --params [$path] | ignore
}

# zoxide's rule: the terms appear in order, ignoring case, and the last one in the last component.
# Without terms, every path matches.
def matches [path: string, terms: list<string>] {
    if ($terms | is-empty) { return true }
    let path = ($path | str lowercase)
    let terms = ($terms | str lowercase)
    if not ($path | path basename | str contains ($terms | last)) { return false }
    mut rest = $path
    for term in $terms {
        let parts = ($rest | split row --number 2 $term)
        if ($parts | length) < 2 { return false }
        $rest = $parts.1
    }
    true
}

# Visited directories matching the terms, best first, without the current one.
# They may no longer exist. Timestamps are in nanoseconds: 1 hour, 1 day, 1 week.
export def ranked-dirs [terms: list<string>, at?: datetime] {
    let file = (database-path)
    if not ($file | path exists) { return [] }
    let here = ($env.PWD | path expand)
    open $file | query db 'SELECT path, visits, last_visit, visits * CASE
            WHEN ?1 - last_visit < 3600000000000 THEN 4.0
            WHEN ?1 - last_visit < 86400000000000 THEN 2.0
            WHEN ?1 - last_visit < 604800000000000 THEN 1.0
            ELSE 0.5
        END AS score
        FROM visits ORDER BY score DESC, last_visit DESC, path' --params [($at | default (date now) | into int)]
    | where {|row| $row.path != $here and (matches $row.path $terms) }
}

# Each directory with its line in the list: its name, then its full path, both aligned.
export def list-entries [directories: list<string>]: nothing -> table<path: string, label: string> {
    let names = ($directories | each {|path| $path | path basename })
    let width = (if ($names | is-empty) { 0 } else { $names | str length --grapheme-clusters | math max })
    $directories | zip $names | each {|pair|
        {path: $pair.0, label: $"($pair.1 | fill --width $width)   ($pair.0)"}
    }
}

# Pick the visited directory to jump to in a list: type to filter, Esc to stay.
def --env pick [] {
    let directories = (ranked-dirs [] | get path | where {|path| ($path | path type) == 'dir' })
    if ($directories | is-empty) { error make {msg: 'No other visited directory yet'} }
    let chosen = (list-entries $directories | input list --fuzzy --display label 'Jump to')
    if $chosen != null { cd $chosen.path }
}

# Jump to an existing directory or the highest-ranked directory matching all words.
# Without words, pick one of the visited directories in a list.
export def --env main [...terms: string] {
    if ($terms | is-empty) { pick; return }
    if ($terms | length) == 1 and (($terms.0 | path type) == 'dir') {
        cd $terms.0
        return
    }
    for directory in (ranked-dirs $terms | get path) {
        if ($directory | path type) == 'dir' { cd $directory; return }
        forget $directory
    }
    error make {msg: $"No visited directory matches ($terms | str join ' ')"}
}

export-env {
    if $nu.is-interactive {
        $env.config.hooks.env_change.PWD = ($env.config.hooks.env_change.PWD? | default [] | append {|_, after|
            try { track-visit $after } catch { print --stderr 'z: could not record the directory visit' }
        })
    }
}
