use postgres.nu [backup-directory run-postgres]

# Back up POSTGRESQL_TO_BACKUP_URL as a timestamped custom-format dump.
export def main [name: string, --postgres-version: string = 'latest'] {
    if (($name | str trim) | is-empty) or $name =~ '[\\/:*?"<>|\x00-\x1f]' {
        error make {msg: 'Enter a backup name that can be used as a filename'}
    }
    let directory = (backup-directory)
    mkdir $directory
    let stamp = (date now | format date '%Y-%m-%d_%H-%M-%S')
    let suffix = (random uuid)
    let filename = $"($name)_($stamp)_($suffix).dump"
    let file = ($directory | path join $filename)
    let partial_name = $"($filename).partial"
    let partial = ($directory | path join $partial_name)
    try {
        (run-postgres $postgres_version $"($directory):/backups" POSTGRESQL_TO_BACKUP_URL
            'exec pg_dump --format=custom --verbose --no-owner --no-privileges --file="$1" --dbname="$POSTGRESQL_TO_BACKUP_URL"'
            $"/backups/($partial_name)")
        mv --no-clobber $partial $file
    } catch {|failure|
        if ($partial | path type) == 'file' { rm $partial }
        error make $failure.raw
    }
    $file
}
