# Features

## Interactive shell

- `z [terms...]` jumps directly to an existing directory or finds a visited path containing all the terms, ignoring case. A PWD hook records visits in a local SQLite database shared by Nushell sessions. The database defaults to `directory-visits.db` under `$nu.data-dir`. Use `NU_PROFILE_Z_DB` to override it. The score is the visit count multiplied by 4 for the last hour, 2 for the last day, 1 for the last week, and 0.5 for older visits. Missing directories are hidden from results.
- `Tab` opens Reedline's completion menu when there are multiple matches. For `pnpm run`, it reads scripts from the current package's `package.json` and includes their definitions as descriptions. Git completes subcommands, local aliases, common long options, branches, tags and remotes. Options and references depend on the Git subcommand. Commands outside this coverage use Nushell's usual completion behavior where applicable.
- `↑` and `↓` search history by prefix when the cursor is at the end of a single line. Reedline places the cursor at the end of a recalled line. Prefix matching is case-sensitive. With the cursor elsewhere, the arrows navigate history or move between lines of a multiline buffer. Repeated entries can reappear with the arrow keys when another matching command separates them. Use `Ctrl+R` to open the native history menu, which shows unique commands in a list.
- Windows-style editing shortcuts replace some Emacs defaults: `Ctrl+A` selects the whole command line, `Ctrl+Z` undoes, `Ctrl+Y` redoes, and `Ctrl+Backspace` / `Ctrl+Delete` delete the word before or after the cursor. `Shift` with the arrows, `Home` or `End` selects characters or up to the line edge, and `Ctrl+Shift` with the arrows selects by word. Typing or `Delete` replaces the selection. Use `Home` to reach the line start. `Ctrl+C` keeps interrupting commands and `Ctrl+V` pastes through the terminal, because this Nushell build has no system clipboard support.
- Plain-text command history is capped at 10,000 entries and saved before the next prompt. Commands prefixed with a space stay out of the saved history.
- `reload` rereads the active `config.nu` in the current shell. Start a fresh session for history backend settings such as `file_format`, `max_size`, `path` and `isolation`, for changes to `env.nu`, or to clear removed command and environment definitions. Reopen with `nu --config-home "<profile-repository>"` if you use a separate checkout.

## Git

| Command | Usage |
| --- | --- |
| `git-commits` | Show a compact colored log. Add `--with-committer` for committer information. Additional arguments are passed to `git log`. |
| `git-branches` | List branches by latest commit date. Use `--remote` for remote-tracking branches, `--with-committer` for the committer, or `--with-upstream-status` for local upstream details. |
| `git-first-commit` | Print the full hash of the earliest commit unique to the current branch. Uses the local remote-tracking reference `origin/HEAD`. If it is missing, fetch and run `git remote set-head origin --auto`. |
| `git-stats` | Count additions and deletions per path, sorted by additions then deletions. Use `--top <n>` to change the default of 10. Rename changes are counted under the destination path for that commit. Binary changes are omitted. |

## PostgreSQL

- `backup-postgres <name> [--postgres-version <tag>]` reads `POSTGRESQL_TO_BACKUP_URL` and writes a timestamped custom-format `.dump`. A failed dump is excluded from restore selection.
- `restore-postgres [--postgres-version <tag>] [--file <path>]` uses `POSTGRESQL_TO_RESTORE_URL` and offers an interactive dump selector. The restore cleans existing objects covered by the archive.
- The tag defaults to `latest` for both commands. Restore includes dumps in the repository's `PostgresBackups` by default, the legacy directory override, and existing `PostgresBackups` folders in the usual old profile locations. Docker failures surface as Nushell errors with the exit code.

## Files and terminal

| Command | Usage |
| --- | --- |
| `reset-usb-disk [number] [label] [fast\|full]` | On Windows, inspect USB disks with the Storage cmdlets and run DiskPart with administrative privileges. Fast removes the partition table. Full overwrites the disk. Both create a FAT32 volume and require typing `ERASE DISK <number>` after verifying the displayed disk. |
| `btoa`, `atob` | Encode or decode Base64 UTF-8 text. Accept text as arguments or from the pipeline. |
| `convert-to-base64-file <input> <output>` | Write the file bytes as Base64 to the specified output file. |
| `absolute-path <directory>` | Resolve an existing directory to an absolute path, preserving volume roots. |
| `all-text-content <path>` | Read a UTF-8 file or concatenate UTF-8 files in a directory tree in path order. Preserves existing line endings and skips binary files during directory scans. |
| `copy-to-clipboard` | Copy piped text with the Windows clipboard, `pbcopy` on macOS, or `wl-copy` / `xclip` on Linux when available. Otherwise uses OSC 52 on Linux, which requires a terminal that accepts clipboard writes. |
| `x [path]` | Open a directory or file in the file manager: Explorer on Windows, `open` on macOS, `xdg-open` on Linux. Defaults to the current directory, so `x .` and `x` behave the same. |
| `colors` | Print the ANSI foreground/background color grid. |

