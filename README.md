# claude-code-sync

Move your Claude Code setup between machines. Pack your global skills/plugins, or a whole project folder (source + memory + conversation history) into a tarball; on the other machine, one command imports it.

Pure CLI, Python stdlib only, no cloud, no account.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/gh18l/claude-code-sync/main/install.sh | bash
```

The script drops a single file at `~/.local/bin/claude-code-sync` and tells you if `PATH` needs adjusting.

## Commands

| Command | Run from | Result |
|---|---|---|
| `claude-code-sync export` | anywhere | Tarball of global skills + plugins (`~/.claude/skills`, `~/.claude/plugins`). Written to current dir. |
| `claude-code-sync export-folder` | inside a project | Tarball of **everything** in the current folder, plus that project's Claude memory and conversation history. |
| `claude-code-sync import <file>` | anywhere | Auto-detects the tarball type and applies it. See below. |
| `claude-code-sync restore` | anywhere | Swap `~/.claude` ↔ `~/.claude.bak`. Run again to swap back. |
| `claude-code-sync status` | anywhere | Show whether `~/.claude` is in original or imported state, and whether a backup exists. |

## How import works

When you run `import`:

- **global tarball** → installs skills and plugins into `~/.claude/`.
- **folder tarball** → creates `<basename>/` in the current directory and unpacks the source code there; the project's Claude memory + history go into `~/.claude/projects/<encoded>/` so `claude --resume` picks them up. If the source folder contained multiple Claude Code projects (nested anywhere inside), each one's memory and history is restored to its corresponding new location automatically. **If `<basename>/` already exists, the command aborts without touching anything.**

Before any change to `~/.claude`, the existing `~/.claude` is snapshotted to `~/.claude.bak` (only the first time — subsequent imports do not re-snapshot, so the backup always reflects your pre-sync state). Run `claude-code-sync restore` any time to swap; `status` shows where you are.

`.credentials.json` is never packaged.

## Typical flow

On machine A:

```bash
claude-code-sync export                  # global skills + plugins
cd ~/code/foo && claude-code-sync export-folder   # one project, source + memory
```

Transfer the two tarballs to machine B (AirDrop / scp / USB / cloud).

On machine B:

```bash
claude-code-sync import claude-code-sync-global-*.tar.gz
cd ~/work && claude-code-sync import /path/to/claude-code-sync-folder-foo-*.tar.gz
cd ~/work/foo && claude --resume         # pick up where you left off
```

Don't like the result?

```bash
claude-code-sync restore                 # back to your pre-import state
claude-code-sync restore                 # forward again
```

## Status

Early alpha — works on the author's machines, not yet exercised across many environments. Read what each command prints, and keep `~/.claude.bak` until you're confident.
