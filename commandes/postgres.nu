const profile_directory = (path self | path dirname | path dirname)

export def backup-directory [] {
    $env.NU_PROFILE_POSTGRES_BACKUPS? | default ($profile_directory | path join 'PostgresBackups') | path expand
}

export def backup-files [] {
    let home = $nu.home-dir
    let documents = if ($env.OneDrive? | is-not-empty) {
        [$env.OneDrive ( $env.OneDrive | path join 'Documents' )]
    } else { [] }
    let old_directories = if $nu.os-info.name == 'windows' {
        ([($home | path join 'Documents')] ++ $documents) | each {|root|
            ['PowerShell' 'WindowsPowerShell'] | each {|folder|
                $root | path join $folder 'PostgresBackups'
            }
        } | flatten
    } else {
        [($env.XDG_CONFIG_HOME? | default ($home | path join '.config') | path join 'powershell' 'PostgresBackups')]
    }
    ([ (backup-directory) ($env.NU_PROFILE_LEGACY_POSTGRES_BACKUPS? | default '') ] ++ $old_directories)
    | where {|directory| ($directory | is-not-empty) and (($directory | path type) == 'dir') }
    | each {|directory|
        cd $directory
        glob --no-dir --no-symlink '*.dump'
    }
    | flatten | uniq | sort-by -r {|file| $file | path basename }
}

# Pass the variable by name to Docker. Suppress output that could include connection data.
export def run-postgres [
    version: string, directory: path, variable: string, script: string, ...args: string
] {
    if (($env | get --optional $variable | default '') | is-empty) {
        error make {msg: $"Missing environment variable ($variable)"}
    }
    let executable = (which docker | get -o 0.path)
    if $executable == null {
        error make {msg: 'Docker is required for PostgreSQL backups and restores'}
    }
    let result = (^$executable run --rm --env $variable --volume $directory $"postgres:($version)" sh -c $script sh ...$args | complete)
    if $result.exit_code != 0 {
        error make {msg: $"Docker PostgreSQL command failed with exit code ($result.exit_code)"}
    }
}
