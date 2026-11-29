# Nushell Profile

A native Nushell profile for Windows, macOS and Linux. Experimental replacement for [Bluzzi/powershell-profile](https://github.com/Bluzzi/powershell-profile).

## Features

- 📂 Jump to visited directories with `z`.
- ⇥ Tab completion for Git and `pnpm run` scripts.
- ⌨️ Windows-style editing shortcuts and prefix history search.
- 🐙 Git helpers: `git-commits`, `git-branches`, `git-first-commit`, `git-stats`.
- 🐘 PostgreSQL backup and restore through Docker: `backup-postgres`, `restore-postgres`.
- 📋 File and terminal utilities: `x`, `copy-to-clipboard`, `btoa`, `atob`, `all-text-content`, `reset-usb-disk`, and more.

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

Restart Nushell. Put optional environment variables in a `.env` file next to `config.nu`.

## Tests

```nu
nu -n -c 'nu-check --debug config.nu'
nu -n tests/run.nu
```
