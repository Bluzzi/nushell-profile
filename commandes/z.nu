const database = (path self | path dirname | path dirname | path join data directory-visits.db)

def database-path [] { $database }

def visit-db [file: path] {
    let existing = (try { open $file } catch { null })
    if ($existing | describe) == 'SQLiteDatabase' { return $existing }

    mkdir ($file | path dirname)
    let db = (stor open)
    # SQLite coordinates first-time creation across processes.
    $db | query db 'ATTACH DATABASE ? AS profile_visits' --params [($file | path expand)] | ignore
    try {
        $db | query db 'CREATE TABLE IF NOT EXISTS profile_visits.visits (
            path TEXT PRIMARY KEY, visits INTEGER NOT NULL, last_visit INTEGER NOT NULL
        )' | ignore
    } catch {|failure|
        $db | query db 'DETACH DATABASE profile_visits' | ignore
        error make $failure.raw
    }
    $db | query db 'DETACH DATABASE profile_visits' | ignore
    open $file
}

export def track-visit [directory: directory, at?: datetime] {
    let db = (visit-db (database-path))
    let path = ($directory | path expand --strict)
    ($db | query db 'INSERT INTO visits VALUES (?, 1, ?)
        ON CONFLICT(path) DO UPDATE SET
            visits = visits + 1, last_visit = max(last_visit, excluded.last_visit)'
        --params [$path ($at | default (date now) | into int)]) | ignore
}

export def ranked-dirs [terms: list<string>, at?: datetime] {
    let file = (database-path)
    if not ($file | path exists) { return [] }

    let db = (visit-db $file)
    ($db | query db 'SELECT path, visits, last_visit,
        visits * CASE
            WHEN max(0, ?1 - last_visit) < 3600000000000 THEN 4.0
            WHEN ?1 - last_visit < 86400000000000 THEN 2.0
            WHEN ?1 - last_visit < 604800000000000 THEN 1.0
            ELSE 0.5
        END AS score
        FROM visits ORDER BY score DESC, last_visit DESC, path'
        --params [($at | default (date now) | into int)])
    | where {|row|
        let path = ($row.path | str lowercase)
        ($terms | all {|term| $path | str contains ($term | str lowercase)}) and (($row.path | path type) == 'dir')
    }
}

# Jump to an existing directory or the highest-ranked directory matching all words.
export def --env main [...terms: string] {
    if ($terms | is-empty) { cd ~; return }
    if ($terms | length) == 1 and (($terms.0 | path type) == 'dir') {
        cd $terms.0
        return
    }

    let matches = (ranked-dirs $terms)
    if ($matches | is-empty) {
        error make {msg: $"No visited directory matches ($terms | str join ' ')"}
    }
    cd ($matches | first | get path)
}
