# The tools offered, with their winget package and the command that proves they are
# installed, or null when only winget can tell: desktop apps, and Orca, whose name
# another Windows program shares.
const tools = [
    [name id command];

    # Development
    ['Git' Git.Git git]
    ['Nushell' Nushell.Nushell nu]
    ['Node.js LTS' OpenJS.NodeJS.LTS node]
    ['pnpm' pnpm.pnpm pnpm]
    ['Visual Studio Code' Microsoft.VisualStudioCode code]
    ['WSL (required by Docker Desktop)' Microsoft.WSL null] # Windows ships a wsl stub
    ['Docker Desktop' Docker.DockerDesktop docker]
    ['Beekeeper Studio' beekeeper-studio.beekeeper-studio null]
    ['Tiny RDM' TinyCraft.TinyRDM null]

    # CLI
    ['GitHub CLI' GitHub.cli gh]
    ['OpenCode CLI' Anomaly.OpenCode opencode]
    ['Claude Code CLI' Anthropic.ClaudeCode claude]
    ['Codex CLI' OpenAI.Codex codex]

    # AI apps
    ['Orca' StablyAI.Orca null]
    ['Claude desktop app (includes Claude Code)' Anthropic.Claude null]

    # Work apps
    ['Notion' Notion.Notion null]
    ['1Password' AgileBits.1Password null]

    # Apps
    ['Google Chrome' Google.Chrome null]
    ['Discord' Discord.Discord null]
    ['Discord PTB' Discord.Discord.PTB null]
    ['Spotify' Spotify.Spotify null]
    ['OBS Studio' OBSProject.OBSStudio null]
    ['LocalSend' LocalSend.LocalSend null]

    # Sport
    ['Zwift' Zwift.Zwift null]
]

# Whether winget lists the package among the installed ones.
def winget-knows [id: string] {
    try {
        (^winget list --id $id --exact --accept-source-agreements --disable-interactivity | complete).exit_code == 0
    } catch { false }
}

# Whether an app is installed in a way its winget package does not reveal.
def installed-otherwise [id: string] {
    match $id {
        # winget can mistake Chrome for its Dev channel, so look for the program.
        'Google.Chrome' => {
            [$env.ProgramFiles? $env.LOCALAPPDATA?] | compact | any {|root|
                $root | path join Google Chrome Application chrome.exe | path exists
            }
        }
        # The Microsoft Store version of Spotify has its own id.
        'Spotify.Spotify' => (winget-knows 9NCBCSZSJRSB)
        _ => false
    }
}

# Whether each tool is installed: its command is on the PATH, winget knows the
# package, or it was installed another way.
export def tool-status [tools: table] {
    $tools | par-each --keep-order {|tool|
        let installed = (
            ($tool.command != null and (which $tool.command | is-not-empty))
            or (winget-knows $tool.id)
            or (installed-otherwise $tool.id)
        )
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

# Choose which missing tools and apps to install with winget (Windows only).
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
