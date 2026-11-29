def disks [] {
    let result = (^powershell.exe -NoProfile -NonInteractive -Command '
        $ErrorActionPreference = "Stop"
        [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
        $disks = @(Get-Disk | Select-Object Number,FriendlyName,Size,
            @{Name="BusType";Expression={[string]$_.BusType}},UniqueId,SerialNumber,IsBoot,IsSystem,IsOffline)
        ConvertTo-Json -InputObject $disks -Compress
    ' | complete)
    if $result.exit_code != 0 {
        error make {msg: 'Windows could not enumerate storage disks'}
    }
    $result.stdout | from json
}

# Validate inventory and inputs and build the DiskPart script without running it.
export def usb-reset-plan [inventory: list<record>, number: int, label: string, mode: string] {
    let selected = ($inventory | where Number == $number)
    if ($selected | length) != 1 { error make {msg: $"Disk ($number) was not found uniquely"} }

    let disk = ($selected | first)
    if $disk.BusType != 'USB' or $disk.IsBoot or $disk.IsSystem or $disk.IsOffline {
        error make {msg: 'Select an online USB disk that is neither a boot nor a system disk'}
    }
    let unique_id = ($disk.UniqueId | default '' | str trim)
    let serial = ($disk.SerialNumber | default '' | str trim)
    if ($unique_id | is-empty) and ($serial | is-empty) {
        error make {msg: 'The USB disk has no identifier for revalidation'}
    }
    let wipe = match ($mode | str lowercase) {
        fast => { 'clean' }
        full => { 'clean all' }
        _ => { error make {msg: 'Mode must be fast or full'} }
    }
    let volume_label = ($label | str trim | default --empty 'USB')
    if $volume_label !~ '^[A-Za-z0-9 _-]{1,11}$' {
        error make {msg: 'FAT32 label must contain 1–11 ASCII letters, digits, spaces, hyphens or underscores'}
    }
    let lines = [
        $"select disk ($number)"
        'attributes disk clear readonly'
        $wipe
        'convert mbr'
        'create partition primary'
        $'format fs=fat32 quick label="($volume_label)"'
        'assign'
        'exit'
    ]
    let confirmation = $"ERASE DISK ($number)"
    {disk: $disk, operation: $wipe, confirmation: $confirmation, script: (($lines | str join (char crlf)) + (char crlf))}
}

# Erase and repartition a Windows USB disk after explicit confirmation.
export def main [number?: int, label?: string, mode?: string] {
    if $nu.os-info.name != 'windows' { error make {msg: 'reset-usb-disk requires Windows'} }
    let inventory = (disks)
    let number = if $number == null {
        let usb = ($inventory | where BusType == 'USB')
        if ($usb | is-empty) { error make {msg: 'No USB disks found'} }
        let choice = ($usb | each {|disk|
            {value: $disk.Number, description: $"Disk ($disk.Number) ($disk.FriendlyName) (($disk.Size | into filesize))"}
        } | input list --display description 'Select USB disk')
        if $choice == null { return }
        $choice.value
    } else { $number }
    let mode = if $mode == null { [fast full] | input list 'Reset mode' } else { $mode }
    if $mode == null { return }
    let label = if $label == null { input 'FAT32 volume label (default USB): ' } else { $label }
    let plan = (usb-reset-plan $inventory $number $label $mode)
    print $"($plan.disk.FriendlyName), disk ($number), ($plan.disk.Size | into filesize), operation: ($plan.operation)"
    if (input $"Type ($plan.confirmation) to erase this disk: ") != $plan.confirmation {
        error make {msg: 'USB reset cancelled'}
    }

    let script_file = (mktemp --suffix '.txt')
    try {
        $plan.script | save --raw --force $script_file
        let checked = (usb-reset-plan (disks) $number $label $mode)
        if $checked.disk != $plan.disk {
            error make {msg: 'Disk identity or status changed after selection'}
        }
        let result = (^diskpart.exe /s $script_file | complete)
        if ($result.stdout | is-not-empty) { print --no-newline $result.stdout }
        if ($result.stderr | is-not-empty) { print --no-newline --stderr $result.stderr }
        if $result.exit_code != 0 {
            error make {msg: $"DiskPart failed with exit code ($result.exit_code)"}
        }
    } catch {|failure|
        rm $script_file
        error make $failure.raw
    }
    rm $script_file
}
