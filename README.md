# claude-code-sync

Move your Claude Code setup between machines in one command. Packs skills, installed plugins, project memory, and conversation history into a single tarball; imports with a preview-and-confirm workflow and a full backup of `~/.claude/` beforehand.

Python stdlib only — no cloud, no account, no dependencies.

## Why

`git push` only carries a project's own `CLAUDE.md` and `.claude/`. It leaves behind:

- Global skills and installed plugins (`~/.claude/skills/`, `~/.claude/plugins/`)
- Per-project auto-memory and conversation history (`~/.claude/projects/<encoded>/`)

`claude-code-sync` handles exactly that gap.

## Install

```bash
git clone https://github.com/gh18l/claude-code-sync.git ~/claude-code-sync
```

Load it into Claude Code per session:

```bash
claude --plugin-dir ~/claude-code-sync
```

Make it default with a shell alias:

```bash
alias claude='claude --plugin-dir ~/claude-code-sync'
```

(Marketplace-based permanent install is on the roadmap.)

The CLI also works standalone without Claude Code:

```bash
~/claude-code-sync/bin/claude-code-sync --help
```

## Quick start

On the source machine:

```bash
claude-code-sync export
# → claude-code-sync-<host>-<timestamp>.tar.gz
```

Transfer the tarball however you like (AirDrop, `scp`, USB, cloud drive). On the target:

```bash
claude-code-sync import <file>.tar.gz
```

The importer previews changes, asks about any mismatched paths or conflicts, backs up your existing `~/.claude/`, then applies the changes. Restart Claude Code after to pick up new skills and plugins.

Inside Claude Code, use the slash commands `/claude-code-sync:export` and `/claude-code-sync:import <file>` — same behavior, with `AskUserQuestion` prompts.

## What gets packed

Whitelist only — nothing outside this list ever enters the tarball.

**Global** (`~/.claude/`): `skills/`, `plugins/`
**Per project** (`~/.claude/projects/<encoded>/`): `memory/`, `MEMORY.md`, conversation `*.jsonl` files (skip with `--no-history`)

Credentials, caches, session state, shell history, and machine-local settings are always excluded.

### Export flags

```bash
claude-code-sync export                              # everything (default)
claude-code-sync export --global                     # only skills + plugins
claude-code-sync export --project /path/to/proj      # one project
claude-code-sync export --all --no-history           # skip conversation .jsonl
claude-code-sync export -o ~/Desktop/snapshot.tar.gz # custom output path
```

## Path remapping

Claude Code stores project data at `~/.claude/projects/<encoded>/`, where `/a/b/c` encodes to `-a-b-c`. If the same project lives at a different path on the target machine, the import will ask where it should go. A username-only difference (`/Users/A/...` → `/Users/B/...`) is auto-suggested; otherwise you type the local absolute path, or skip the project.

Non-interactive equivalents (encoded names start with `-`, so always use the `--flag=value` form):

```bash
--remap=<encoded-source>=<abs-local-path>
--skip=<encoded-source>
```

## Conflicts

A **unit** is one project, one skill, or one plugin. When the archive contains a unit that already exists locally with overlapping files, the importer asks per unit — nothing is chosen for you:

| Policy | Effect |
|---|---|
| `overwrite` | Use the incoming version for colliding files; local-only files in the unit are kept |
| `new-only` | Keep local versions on collision; still add files the archive has that you don't |
| `skip` | Leave this unit untouched |

In interactive mode you pick a/b/c for each conflicted unit. In non-interactive mode (`--yes`), every conflicted unit must be covered by a `--*-conflict=` flag or the import aborts before touching anything.

Nothing is ever deleted — every import is a per-file merge, and the pre-change backup of `~/.claude/` lets you revert wholesale.

Non-interactive flags (repeatable):

```bash
--project-conflict=<encoded>=<policy>
--skill-conflict=<name>=<policy>
--plugin-conflict=<marketplace>/<name>=<policy>
```

Top-level files under `plugins/` (`blocklist.json`, registry state, etc.) are not individual plugins — they follow `incoming` without per-unit choice.

## Safety

- The full `~/.claude/` is copied to `~/.claude.bak-<timestamp>/` before any write. Multiple imports in the same second get `-1`, `-2` suffixes.
- No delete step — import only adds and merges. Local-only files are always kept.
- Import always previews and waits for `y/N` before touching anything.
- `.credentials.json` is never packaged.

To roll back:

```bash
rm -rf ~/.claude && mv ~/.claude.bak-<ts> ~/.claude
```

Backups are not auto-deleted — clean them up when you're confident.

## Inspect without applying

```bash
claude-code-sync import --plan <file>.tar.gz
```

Prints a JSON summary of the manifest and any path/conflict decisions needed.

## Status

Early alpha. Tested on the author's own machines — end-to-end migration, path remap, conflict handling, and backup all work, but the tool has not been exercised across many environments. Please read the plan and keep the backup until you're confident.

Not yet in: three-way merge for `MEMORY.md` (index can desync from memory files when policies differ), line-level diff, incremental sync, marketplace distribution.

Issues and contributions welcome.
