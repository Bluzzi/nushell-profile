# Listening sockets in the output of lsof -Fpn: a p line gives the process of the n lines below it.
export def parse-lsof [output: string] {
    $output | lines | reduce --fold {pid: 0, rows: []} {|line, state|
        let value = ($line | str substring 1..)
        match ($line | str substring 0..0) {
            p => ($state | update pid ($value | into int))
            n => {
                let address = ($value | str replace --regex ':\d+$' '' | str replace --all --regex '[\[\]]' '')
                $state | update rows ($state.rows | append {pid: $state.pid, address: $address})
            }
            _ => $state
        }
    } | get rows
}

def listeners [port: int] {
    if $nu.os-info.name == windows {
        let script = $"ConvertTo-Json -Compress -InputObject @\(Get-NetTCPConnection -State Listen -LocalPort ($port) -ErrorAction SilentlyContinue | Select-Object LocalAddress, OwningProcess\)"
        ^powershell.exe -NoProfile -NonInteractive -Command $script
        | from json
        | each {|row| {pid: $row.OwningProcess, address: $row.LocalAddress} }
    } else {
        # lsof exits with an error when nothing listens on the port.
        parse-lsof (^lsof -nP $"-iTCP:($port)" -sTCP:LISTEN -Fpn | complete | get stdout)
    }
}

# The name of a process from ps --long. Linux reports the name of the main thread,
# which Node.js sets to MainThread: the program of the command line is used then.
export def process-name [process: record]: nothing -> string {
    if $process.name == 'MainThread' {
        $process.command | split row ' ' | first | path basename
    } else {
        $process.name
    }
}

def stop-process-id [pid: int] {
    if $nu.os-info.name == windows {
        # Nushell's kill fails on the non-UTF-8 messages of a localized Windows.
        ^taskkill /F /PID $pid | ignore
    } else {
        kill --force $pid
    }
}

# Show the processes listening on a TCP port. The lan column tells whether the
# address can be reached from other devices, firewall permitting.
export def main [
    port: int
    --kill # Stop these processes. A port published by a container belongs to Docker itself.
]: nothing -> table<pid: int, name: string, address: string, lan: bool> {
    let found = (listeners $port)
    if ($found | is-empty) { return [] }
    let processes = (ps --long)
    let owners = ($found | each {|row|
        let process = ($processes | where pid == $row.pid | get -o 0)
        {
            pid: $row.pid
            name: (if $process == null { '' } else { process-name $process })
            address: $row.address
            lan: ($row.address !~ '^(127\.|::1$)')
        }
    } | uniq | sort-by pid address)
    if $kill {
        for pid in ($owners | get pid | uniq) { stop-process-id $pid }
    }
    $owners
}
