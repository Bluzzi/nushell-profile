# Nushell Profile

A native Nushell profile for Windows, macOS and Linux. Experimental replacement for [Bluzzi/powershell-profile](https://github.com/Bluzzi/powershell-profile).

## Features

- 📂 Jump to visited directories with `z`, a replica of [zoxide](https://github.com/ajeetdsouza/zoxide).
- 💡 Tab completion for Git and `pnpm run` scripts.
- ⌨️ Windows-style editing shortcuts and prefix history search.
- 🕘 History capped at 10,000 entries, skipping commands prefixed with a space.
- 🌿 posh-git style prompt with the branch, upstream status and change counts.
- 🔄 Restart Nushell with a freshly loaded config using `reload`.
- 🐙 Git helpers: `git-commits`, `git-branches`, `git-first-commit`, `git-stats`.
- 📋 File and terminal utilities: `x` (alias of `start`), `copy-to-clipboard`, `all-text-content`, `colors`.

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

## Development

Run these commands in Nushell from the profile directory.

| Command | Purpose |
| --- | --- |
| `nu -n -c 'nu-check --debug config.nu'` | Check that the full profile parses and loads. |
| `nu -n tests/run.nu` | Run the unit tests. |
