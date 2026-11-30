# The tools offered, with their winget package and the command that proves they are
# installed, or null when only winget can tell: desktop apps, and Orca, whose name
# another Windows program shares.
const tools = [
    [name id command];
    ['Git' Git.Git git]
    ['Nushell' Nushell.Nushell nu]
    ['Node.js LTS' OpenJS.NodeJS.LTS node]
    ['pnpm' pnpm.pnpm pnpm]
    ['GitHub CLI' GitHub.cli gh]
    ['Visual Studio Code' Microsoft.VisualStudioCode code]
    ['Docker Desktop' Docker.DockerDesktop docker]
    ['Orca' StablyAI.Orca null]
    ['OpenCode CLI' Anomaly.OpenCode opencode]
    ['Claude Code CLI' Anthropic.ClaudeCode claude]
    ['Codex CLI' OpenAI.Codex codex]
    ['Claude desktop app (includes Claude Code)' Anthropic.Claude null]
]

# Whether each tool is installed: its command is on the PATH, or winget knows the package.
export def tool-status [tools: table] {
    $tools | par-each --keep-order {|tool|
        let installed = ($tool.command != null and (which $tool.command | is-not-empty)) or (try {
            (^winget list --id $tool.id --exact --accept-source-agreements --disable-interactivity | complete).exit_code == 0
        } catch { false })
        $tool | insert installed $installed
    }
}

# Install the latest version of a package, showing winget's progress and questions.
def install [tool: record] {
    print $"(ansi green_bold)Installing ($tool.name)(ansi reset)"
    try {
        ^winget install --id $tool.id --exact --source winget
        {name: $tool.name, result: 'installed'}
    } catch {
        {name: $tool.name, result: 'failed'}
    }
}

# Choose which missing development tools to install with winget (Windows only).
# Node.js comes in its LTS version, the other tools in their latest version.
# Tools already installed are left as they are.
export def main [
    --list # Only show which tools are installed.
]: nothing -> any {
    if $nu.os-info.name != windows {
        print --stderr $"(ansi yellow_bold)Warning:(ansi reset) install-tools relies on winget and only works on Windows. Nothing was installed."
        return
    }
    if (which winget | is-empty) {
        error make {msg: 'winget not found: install "App Installer" from the Microsoft Store'}
    }
    let status = (tool-status $tools)
    if $list { return ($status | select name installed) }

    let installed = ($status | where installed)
    if ($installed | is-not-empty) { print $"Already installed: ($installed.name | str join ', ')" }
    let missing = ($status | where not installed)
    if ($missing | is-empty) { print 'Every tool is installed.'; return }

    let chosen = ($missing | input list --multi --display name 'Space selects, a selects all, Enter installs, Esc cancels')
    if ($chosen | is-empty) { return }
    let results = ($chosen | each {|tool| install $tool })
    print 'Open a new terminal to use the installed tools.'
    $results
}
