# Nushell Profile

A native Nushell profile for Windows, macOS and Linux. Experimental replacement for [Bluzzi/powershell-profile](https://github.com/Bluzzi/powershell-profile).

## Features

- 📂 Jump to visited directories with `z`, inspired by [zoxide](https://github.com/ajeetdsouza/zoxide): type `z` alone to pick one in a list.
- 🌿 Git status in the prompt: branch, sync state and pending changes.
- 💡 Tab completion for Git, GitHub CLI, Pnpm, Docker and winget.
- ⌨️ Windows-style editing shortcuts.
- 🔄 Update Nushell and the profile with `update-profile`.
- 📖 Discover all the available commands with `my-commands`.

## Tips

| Type or press | Effect |
| --- | --- |
| `..`, `...` | Go up one or two directories, without `cd`. |
| `./src` | Enter a directory, without `cd`. |
| `cd -` | Go back to the previous directory. |
| `z app` | Jump to the best visited directory matching `app`. |
| `z` | Choose a visited directory in a list. |
| `cd` | Go to the home directory. |
| Ctrl+R | Search the history: type a few letters, even apart (`gco` finds `git checkout`), then Enter. |
| ↑ | Recall the previous commands starting with what is typed. |
| → | Accept the suggestion shown in grey. |
| Tab | Complete a command, an option or a path. |
| Ctrl+L | Clear the screen. |
| F1 | Search the help menu. |

## Installation

One command installs [Git](https://git-scm.com/), [Nushell](https://www.nushell.sh/) and the profile.

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/Bluzzi/nushell-profile/main/install/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/Bluzzi/nushell-profile/main/install/install.ps1 | iex
```

Then open a new terminal and run `nu`.

- Git and Nushell are kept if already installed (the profile requires Nushell 0.117+). Otherwise Nushell comes from winget on Windows, from Homebrew when it is there, and else from its latest release, in `~/.local/bin`.
- Your existing `config.nu` and `env.nu` are renamed with a `.bak` extension. The history is kept.
- Later, `update-profile` updates both Nushell and the profile.

> [!TIP]
> Some software can only open PowerShell. Run `redirect-powershell` to make interactive PowerShell sessions open Nushell instead: it adds a few lines to the profile of each installed PowerShell (`pwsh` and Windows PowerShell). Scripts and commands run through PowerShell are not affected, and `redirect-powershell --remove` undoes it.

## Development

Run these commands in Nushell from the profile directory. The tests require [pnpm](https://pnpm.io/installation) and [Node.js](https://nodejs.org/).

| Command | Purpose |
| --- | --- |
| `nu -n -c 'nu-check --debug config.nu'` | Check that the full profile parses and loads. |
| `nu -n tests/run.nu [filter]` | Run the tests, or only those whose file or name contains `filter`. |
