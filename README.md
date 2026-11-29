# Nushell Profile

A native Nushell profile for Windows, macOS and Linux, targeting Nushell 0.117. See [FEATURES.md](FEATURES.md) for commands and settings.

> [!NOTE]
> This Nushell profile is an experimental replacement for my main profile, available at [Bluzzi/powershell-profile](https://github.com/Bluzzi/powershell-profile).

## Installation

1. Install [Nushell](https://www.nushell.sh/book/installation.html) 0.117 or newer (`winget install Nushell.Nushell` on Windows) and [Git](https://git-scm.com/).
2. Open Nushell and paste:

   ```nu
   cd $nu.default-config-dir
   rm -f config.nu env.nu
   git init -b main
   git remote add origin https://github.com/Bluzzi/PowerShell-Profile.git
   git fetch origin
   git checkout -t origin/main
   ```

3. Restart Nushell.

Everything should work! 🎉

The block deletes the `config.nu` and `env.nu` files that Nushell creates on first launch. Back them up first if you edited them. Your history is kept.

Nushell runs the profile without third-party plugins. Git is used to clone the profile and for Git commands. pnpm is required to run package scripts. Docker is required when using the PostgreSQL commands. The Windows clipboard and USB commands use tools supplied with Windows.

## Local configuration

Put optional environment variables in a `.env` file beside the repository's `config.nu`. Nushell reads the same file regardless of where you start the shell. The file is ignored by Git. A parse or load error is reported without showing variable values.

For an existing `PostgresBackups` directory outside the checkout, set `NU_PROFILE_LEGACY_POSTGRES_BACKUPS` to its absolute path. Set `NU_PROFILE_POSTGRES_BACKUPS` to choose a different directory for new dumps. The restore command also accepts an explicit path.

## Tests

From the repository root:

```nu
nu -n -c 'nu-check --debug config.nu'
nu -n tests/run.nu
```

The suite uses `std/assert`. Git integration tests use a temporary clone when Git and repository history are available. Startup tests use an isolated profile and sample dotenv data. USB validation uses a simulated inventory.
