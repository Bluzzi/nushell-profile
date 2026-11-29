use ../commandes/z.nu track-visit

if $nu.is-interactive {
    $env.config.hooks.env_change.PWD = [{|_, after|
        try { track-visit $after } catch {
            print --stderr 'z: could not record the directory visit'
        }
    }]
}
