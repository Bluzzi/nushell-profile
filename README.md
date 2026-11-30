# Nushell Profile

A native Nushell profile for Windows, macOS and Linux. Experimental replacement for [Bluzzi/powershell-profile](https://github.com/Bluzzi/powershell-profile).

## Features

- 📂 Jump to visited directories with `z`, inspired by [zoxide](https://github.com/ajeetdsouza/zoxide): type `z` alone to pick one in a list.
- 🌿 Git status in the prompt: branch, sync state and pending changes.
- 💡 Tab completion for Git, GitHub CLI, Pnpm, Docker and winget.
- ⌨️ Windows-style editing shortcuts.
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

Install [Nushell](https://www.nushell.sh/book/installation.html) 0.117+ and [Git](https://git-scm.com/), then run in Nushell:

```nu
cd $nu.default-config-dir
rm -f config.nu env.nu
git init -b main
git remote add origin https://github.com/Bluzzi/nushell-profile.git
git fetch origin
git checkout -t origin/main
```

Restart Nushell.

> [!TIP]
> Some software can only open PowerShell. Run `redirect-powershell` to make interactive PowerShell sessions open Nushell instead: it adds a few lines to the profile of each installed PowerShell (`pwsh` and Windows PowerShell). Scripts and commands run through PowerShell are not affected, and `redirect-powershell --remove` undoes it.

## Development

Run these commands in Nushell from the profile directory. The tests require [pnpm](https://pnpm.io/installation) and [Node.js](https://nodejs.org/).

| Command | Purpose |
| --- | --- |
| `nu -n -c 'nu-check --debug config.nu'` | Check that the full profile parses and loads. |
| `nu -n tests/run.nu [filter]` | Run the tests, or only those whose file or name contains `filter`. |
