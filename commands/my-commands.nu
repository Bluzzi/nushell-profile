# List the custom commands defined by this profile, leaving out the ones Nushell defines itself.
# Prints a table with a line between commands; use --data to get the records instead.
export def main [--data]: nothing -> any {
    let commands = (list-commands)
    if $data { $commands } else { $commands | table --theme thin --index false }
}

# The custom commands defined by this profile, with their usage line and description.
export def list-commands []: nothing -> table<name: string, params: string, description: string> {
    let builtin = (^$nu.current-exe --no-config-file --commands 'scope commands | where type == custom | get name | to nuon' | from nuon)
    help commands
        | where command_type == custom and name not-in $builtin
        | each {|command| {name: $command.name, params: (format-params $command.params), description: $command.description} }
        | sort-by name
}

# Format parameters as a usage line: <required> [optional] ...rest --flag <type> --switch.
export def format-params [params: table]: nothing -> string {
    $params
        | where name != '--help(-h)'
        | each {|param|
            if ($param.name | str starts-with '-') {
                if $param.type == switch { $param.name } else { $"($param.name) <($param.type)>" }
            } else if ($param.name | str starts-with '...') {
                $param.name
            } else if not $param.required {
                $"[($param.name)]"
            } else {
                $"<($param.name)>"
            }
        }
        | str join ' '
}
