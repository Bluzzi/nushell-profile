use postgres.nu [backup-files run-postgres]

# Select an existing dump and restore it to POSTGRESQL_TO_RESTORE_URL.
export def main [--postgres-version: string = 'latest', --file: path] {
    let selected = if $file == null {
        let files = (backup-files)
        if ($files | is-empty) { error make {msg: 'No PostgreSQL dumps found'} }
        $files | input list --fuzzy 'Select a PostgreSQL dump to restore'
    } else { $file }
    if $selected == null { return }
    if ($selected | path type) != 'file' {
        error make {msg: $"Dump file does not exist: ($selected)"}
    }
    let dump = ($selected | path expand --strict)
    let directory = ($dump | path dirname)
    let filename = ($dump | path basename)
    (run-postgres $postgres_version $"($directory):/backups:ro" POSTGRESQL_TO_RESTORE_URL
        'exec pg_restore --verbose --exit-on-error --clean --if-exists --no-owner --no-privileges --dbname="$POSTGRESQL_TO_RESTORE_URL" "$1"'
        $"/backups/($filename)")
}
