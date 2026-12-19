# Nushell Profile

A native Nushell profile for Windows, macOS and Linux. Experimental replacement for [Bluzzi/powershell-profile](https://github.com/Bluzzi/powershell-profile).

## Features

- 📂 Jump to visited directories with `z`, inspired by [zoxide](https://github.com/ajeetdsouza/zoxide): type `z` alone to pick one in a list.
- 🌿 Git status in the prompt: branch, sync state and pending changes.
- 💡 Tab completion for Git, GitHub CLI, Pnpm, Docker and winget.
- ⌨️ Windows-style editing shortcuts.
- 📊 See the GitHub Actions minutes, storage and cost of the current repository, and how much of your plan's free usage is left, with `gh-actions-usage`.
- ⚙️ Shared Git settings ([`git/config`](git/config)), such as stashing local changes during a pull, merge or rebase: run `install-git-config` once per machine.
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

One command installs the profile, along with [Git](https://git-scm.com/) and [Nushell](https://www.nushell.sh/) **only if they are missing**.

> [!IMPORTANT]
> A Git or Nushell already on your `PATH` is left as it is: not reinstalled, not updated, not reconfigured, however you installed it. The profile requires Nushell 0.117+, so an older one has to be updated first.

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/Bluzzi/nushell-profile/main/install/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/Bluzzi/nushell-profile/main/install/install.ps1 | iex
```

Then open a new terminal and run `nu`.

- A missing Git comes from winget on Windows, from Homebrew or Apple's developer tools on macOS, and from the distribution's package manager on Linux.
- A missing Nushell comes from winget on Windows, from Homebrew when it is there, and else from its latest release, in `~/.local/bin`.
- Your existing `config.nu` and `env.nu` are renamed with a `.bak` extension. The history is kept.
- Later, `update-profile` updates both Nushell and the profile.

> [!TIP]
> Some software can only open PowerShell. Run `redirect-powershell` to make interactive PowerShell 7 (`pwsh`) sessions open Nushell instead: it adds a few lines to its profile. Windows PowerShell stays as it is, scripts and commands run through PowerShell are not affected, and `redirect-powershell --remove` undoes it.

## Development

The installed profile directory is a Git clone of this repository: work and commit in it directly.

Run these commands in Nushell from the profile directory. The tests require [pnpm](https://pnpm.io/installation) and [Node.js](https://nodejs.org/).

| Command | Purpose |
| --- | --- |
| `nu -n -c 'nu-check --debug config.nu'` | Check that the full profile parses and loads. |
| `nu -n tests/run.nu [filter]` | Run the tests, or only those whose file or name contains `filter`. |
