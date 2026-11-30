# Nushell Profile

A native Nushell profile for Windows, macOS and Linux. Experimental replacement for [Bluzzi/powershell-profile](https://github.com/Bluzzi/powershell-profile).

## Features

- 📂 Jump to visited directories with `z`, a replica of [zoxide](https://github.com/ajeetdsouza/zoxide): frecency ranking, terms matched in order with the last one in the last folder name.
- 💡 Tab completion for Git and `pnpm run` scripts.
- ⌨️ Windows-style editing shortcuts.
- 🕘 History capped at 10,000 entries.
- 🌿 posh-git style prompt with the branch, upstream status, change counts and operation in progress (rebase, merge…).
- 🚀 Short banner showing only the startup time.
- 🔄 Restart Nushell with a freshly loaded config using `reload`.
- 📋 File and terminal utilities: `x` (alias of `start`), `copy-to-clipboard`, `all-text-content`, `colors`.
- 📖 List the commands this profile adds with `my-commands`.
- 🔀 Open Nushell instead of PowerShell with `redirect-powershell`.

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

Run these commands in Nushell from the profile directory.

| Command | Purpose |
| --- | --- |
| `nu -n -c 'nu-check --debug config.nu'` | Check that the full profile parses and loads. |
| `nu -n tests/run.nu [filter]` | Run the tests, or only those whose file or name contains `filter`. |
