# Agent guidelines

## Layout

| Path | Holds |
| --- | --- |
| `config.nu` | Entry point: imports the commands and vendored files, then sources the settings. |
| `commands/<name>.nu` | One user-facing command, named exactly after the file. |
| `modules/<name>.nu` | Logic the settings call (prompt, completers). Never imported into the shell. |
| `settings/<area>.nu` | One area of `$env.config` (banner, completions, history, keybindings, prompt), sourced by `config.nu`. |
| `vendor/` | Third-party files, kept unmodified. `vendor/README.md` records their source and commit. |
| `git/config` | Git settings shared by every machine, included from the global Git configuration by `install-git-config`. |
| `install/` | One-command installers: `install.sh` (macOS and Linux) and `install.ps1` (Windows) install Git and Nushell if missing, then run `install.nu`, which puts the profile in the configuration directory. |
| `<file>.test.nu` | Tests of `<file>.nu`, next to it. |
| `tests/` | The test runner, helpers shared by test files, and `check-install.nu`. |

## Reuse before writing

- Before writing completions, or any other feature, check [nushell/nu_scripts](https://github.com/nushell/nu_scripts) for a ready-made solution and prefer it over our own.
- Read a third-party file before running it, then copy it unmodified into `vendor/` with its license, pinned to a commit.
- Import from it only what the shell needs, in `config.nu` (`use vendor/git-completions.nu git`).
- Do not copy its upstream tests: testing it is the source project's responsibility. Write our own tests on top when needed, for instance to check how the profile integrates it.

## Commands and modules

- Each file in `commands/` and `modules/` exports its entry point as `main`, so callers get it under the file's name.
- Import only what you call. `config.nu` uses `use commands/<name>.nu [main]`, and settings import a module inside the closure that calls it (`{|| use ../modules/git-prompt.nu; git-prompt }`). A plain `use` would add every exported helper to the shell as a subcommand (`z track-visit`), and `use … *` would add them as top-level commands.
- Thanks to that rule, exporting a helper is harmless: export it when a test or another file needs it, keep it private otherwise.
- Startup side effects that belong to a command, such as hooks, go in its file's `export-env` block, which runs when `config.nu` imports it (see `commands/z.nu`).
- Nushell cannot export an alias as `main`, so write aliases as a `main` command that calls the target (see `commands/x.nu`).
- When adding, renaming or removing a command, update `config.nu`, the README features list and its `.test.nu` file.

## Settings

- Set only what differs from Nushell's defaults. Check a default with `nu -n -c '$env.config.<path>'`.
- Settings files are sourced into the user's scope, so they must not define variables or commands: assign `$env.config` directly.

## Tests

- A test is a command marked `@test` (from `use std/testing *`) in a `.test.nu` file. Name it in kebab-case, starting with the command or module it tests.
- `tests/run.nu` runs each test in its own Nushell process, from a fresh temporary directory that also holds `$nu.data-dir`, then deletes it. So tests create their fixtures with relative paths, never clean up, and cannot touch the real profile data.
- Never let a test change the user's machine outside that directory: no real clipboard, no launched application.
- Git-based tests build their repositories with `make-repo` and run Git through `git-test` from `tests/helpers.nu`.
- pnpm completion tests run the installed pnpm, so running them requires it.
- `tests/check-install.nu` checks a machine after the install scripts and updates it, so only `ci-install.yml` runs it. It is not a `.test.nu` file, which keeps `tests/run.nu` from running it.

## CI

- `ci.yml` checks and tests the profile, `ci-install.yml` runs the install scripts.
- `retry-unstarted.yml` re-runs a failed run of either when its only problem is jobs that no runner picked up (frequent on macOS), up to 6 attempts. GitHub only runs it from `main`.
- CI must always test against the latest version of every tool it runs (Nushell, pnpm): never pin a tool version in `.github/workflows/`.
- This does not apply to GitHub Actions, which stay pinned to a commit SHA and updated by Dependabot.

## Conventions

- Code, comments and documentation are in English.

## Checks

Run from the profile directory:

- `nu -n -c 'nu-check --debug config.nu'` checks that the profile loads.
- `nu -n tests/run.nu [filter]` runs the tests, or only those whose file or name contains `filter`.

## Installation requires user approval

Never install, upgrade or downgrade anything (project dependencies, global tools, system software, extensions, runtimes) without explicit user approval. This covers both the project and the computer.

To ask, give the exact command, package name and version, and source (registry or URL). Once approved, run only that command. Any change, or any later install, needs a new approval. If the user refuses, do not work around it.

## Skills for Claude agents

**This section applies only to Claude agents (Claude Code).** If you are any other agent (Codex, Gemini, Cursor, Copilot, etc.), skip this section and do nothing about it.

If you are a Claude agent, check whether `.agents/skills/` exists at the project root:

- **If `.agents/skills/` does not exist**, do nothing. Create no folder, link or `.gitignore` entry, and say nothing to the user about skills.
- **If `.agents/skills/` exists**, it holds the project skills, but Claude Code only discovers skills in `.claude/skills/`. If `.claude/skills` does not exist yet, link it to `.agents/skills` before starting the task, then tell the user that the skills will load in the next session:
  - macOS and Linux: `mkdir -p .claude && ln -s ../.agents/skills .claude/skills`
  - Windows (PowerShell, a directory junction needs no administrator rights): `New-Item -ItemType Directory -Force .claude; New-Item -ItemType Junction -Path .claude\skills -Target "$PWD\.agents\skills"`

  Then make sure the root `.gitignore` contains `**/.claude/` (add it if missing), so the link stays local. Never commit it, and never copy the skills instead of linking them.
