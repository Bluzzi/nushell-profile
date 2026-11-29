# Agent guidelines

## Commands

- Each user-facing command lives in its own file, `commandes/<command-name>.nu`, named exactly after the command.
- The file exports the command as `main`, so `use commandes/<command-name>.nu` in `config.nu` exposes it under the file's name. Never import a command file with `*`.
- Helpers used only by that command stay private (no `export`) in the same file. Helpers that tests need may be exported under their own name.
- Nushell cannot export an alias as `main`, so write aliases as a `main` command that calls the target (see `commandes/x.nu`).
- When adding, renaming or removing a command, update `config.nu`, the README features list and `tests/run.nu`.

## Checks

Run from the profile directory:

- `nu -n -c 'nu-check --debug config.nu'` checks that the profile loads.
- `nu -n tests/run.nu` runs the tests.
