# claude-code-sync

Move your Claude Code setup between machines with one command. Package your skills, installed plugins, project memory, and conversation history into a single tarball — transfer it however you like — then import it on the other machine with a preview-and-confirm workflow.

## Why

`git push`ing a project only carries that project's own `CLAUDE.md` and `.claude/`. It leaves behind the two things that hurt most to lose:

- **Global skills and installed plugins** — stored in `~/.claude/skills/` and `~/.claude/plugins/`, outside any project
- **Per-project auto-memory and conversation history** — stored in `~/.claude/projects/<encoded-abs-path>/`, also outside the project tree

`claude-code-sync` handles exactly that gap. Zero dependencies (Python stdlib only), no cloud, no account — just pack and unpack.

## Install

```bash
git clone <this-repo> ~/claude-code-sync
```

Then either run Claude Code with the plugin loaded ad-hoc:

```bash
claude --plugin-dir ~/claude-code-sync
```

or install it permanently from inside Claude Code:

```
/plugin install ~/claude-code-sync
```

When the plugin is active, `claude-code-sync` is on `PATH` automatically. You can also run the script directly from any shell:

```bash
~/claude-code-sync/bin/claude-code-sync --help
```

## Quick start

**On machine A (source):**

```bash
claude-code-sync export
# => claude-code-sync-<host>-<timestamp>.tar.gz in the current directory
```

Transfer the tarball however you like — AirDrop, `scp`, USB, cloud drive.

**On machine B (target):**

```bash
claude-code-sync import claude-code-sync-<host>-<timestamp>.tar.gz
```

The importer:
1. prints a summary and asks you what to do with any project paths that don't match locally,
2. prompts for each skill/plugin/project where local files would be overwritten,
3. prints the final change plan and waits for `y`,
4. backs up your existing `~/.claude/` to `~/.claude.bak-<timestamp>/`,
5. applies the changes.

Restart Claude Code so it picks up the new skills and plugins.

## Export

```bash
claude-code-sync export                              # everything (default)
claude-code-sync export --global                     # only skills + plugins
claude-code-sync export --project /path/to/proj      # one project by abs path
claude-code-sync export --all --no-history           # everything except conversation .jsonl files
claude-code-sync export -o ~/Desktop/snapshot.tar.gz # custom output path
```

Inside Claude Code: `/claude-code-sync:export [args]` — same flags.

## Import

Interactive in a terminal (recommended):

```bash
claude-code-sync import path/to/file.tar.gz
```

Non-interactive (for scripts or the slash-command layer):

```bash
claude-code-sync import --yes \
  "--remap=-Users-alice-code-foo=/Users/bob/work/foo" \
  "--skip=-Users-alice-scratch" \
  --skill-conflict=seo=new-only \
  --plugin-conflict=claude-plugins-official/feature-dev=skip \
  file.tar.gz
```

Inside Claude Code: `/claude-code-sync:import <file>` — walks you through remaps and conflicts via `AskUserQuestion`, then applies.

To inspect what would happen without touching anything:

```bash
claude-code-sync import --plan file.tar.gz
# prints a JSON summary of the manifest, any projects needing path input,
# and any conflicting skills/plugins/projects
```

## What gets packed

Whitelist approach — nothing outside this list ever makes it into the tarball:

**Global (root of `~/.claude/`)**
- `skills/` — your global skill folders
- `plugins/` — installed plugins (including their marketplace metadata)

**Per project (`~/.claude/projects/<encoded>/`)**
- `memory/` — auto-memory files
- `MEMORY.md` — memory index
- `*.jsonl` — conversation history (omitted with `--no-history`)

**Always excluded** (even if present in `~/.claude/`): credentials, caches, backups, debug/telemetry, session state, shell history, machine-local settings (`settings.local.json`).

## Path remapping

Claude Code stores project data under `~/.claude/projects/<encoded>/`, where the encoding is `/a/b/c` → `-a-b-c`. If you move the same project across machines with a different username or location — e.g. `/Users/alice/code/foo` on A, `/Users/bob/work/foo` on B — the encoded directory name doesn't match, and your memory/history would land in an orphaned directory.

On import, any project whose target directory doesn't exist locally triggers a prompt:

```
project from source: /Users/alice/code/foo
  (encoded dir: -Users-alice-code-foo)
  enter local abs path for this project (Enter=keep as-is, '-' to skip):
```

- Enter a new absolute path — your memory and conversations land there
- Press Enter — keep the source path as-is (only useful if you'll clone the project to that path later)
- Type `-` — skip this project entirely

When the only difference is the username (`/Users/alice/...` → `/Users/bob/...`), `claude-code-sync` auto-suggests the remap and you just press Enter to accept.

From the CLI or slash command, remaps are declarative:

```bash
--remap=<encoded-source>=<abs-local-path>
--skip=<encoded-source>
```

**Note**: encoded project names start with `-`, so use the `--remap=<value>` form (with `=`), otherwise argparse will treat the value as a flag.

## Conflicts

If the archive would overwrite existing files on the target machine, `claude-code-sync` detects the conflict at the unit level and asks you what to do. A **unit** is one of:

- a **project** (`projects/<encoded>/`)
- a **skill** (`skills/<name>/`)
- a **plugin** (`plugins/marketplaces/<marketplace>/plugins/<name>/`)

For each conflicting unit, choose:

| Policy | Effect |
|---|---|
| `overwrite` (default) | Archive wins — replace local files in this unit. Local-only files within the same unit are **kept** |
| `new-only` | Keep local files where they collide; still add files the archive has that you don't |
| `skip` | Don't touch this unit at all |

```
skill "seo" has conflicts:
  9 files already exist locally, 0 would be newly added
  [a] use archive version (overwrite local)  [default]
  [b] keep local version for conflicts (only add new files)
  [c] skip this skill entirely
  choose [a/b/c]:
```

Non-interactive flags (repeatable):

```bash
--project-conflict=<encoded>=<policy>
--skill-conflict=<name>=<policy>
--plugin-conflict=<marketplace>/<name>=<policy>
```

Top-level files under `plugins/` (`blocklist.json`, `known_marketplaces.json`, etc.) are machine-local plugin registry state, not individual plugins — they follow plain archive-wins without per-unit choice.

## Safety

Everything the importer does is reversible:

- Before applying anything, the entire existing `~/.claude/` is copied to `~/.claude.bak-<timestamp>/`. Multiple imports in the same second get `-1`, `-2` suffixes.
- Nothing is ever deleted. Import is a per-file merge — only creating new files and overwriting colliding ones; local-only files are always kept.
- The importer stops and asks `y/N` before writing anything.
- Credentials (`.credentials.json`) are never packaged, so importing on a new machine never bypasses the login step.

If something goes wrong:

```bash
ls ~/.claude.bak-*                          # find the backup
cp -r ~/.claude.bak-<ts>/skills/foo/ \
      ~/.claude/skills/foo/                 # restore a single skill
# or wholesale:
rm -rf ~/.claude && mv ~/.claude.bak-<ts> ~/.claude
```

Backups are not auto-deleted — clean them up when you're confident.

## Common scenarios

| Scenario | Command |
|---|---|
| First move to a new laptop, take everything | A: `claude-code-sync export` → B: `claude-code-sync import file.tar.gz`, overwrite all conflicts |
| Share only your global skills, not projects | A: `claude-code-sync export --global` |
| Carry one project's memory to another machine | A: `claude-code-sync export --project /path --no-history` |
| Both machines have been used, don't stomp local edits | B: on import, pick `new-only` or `skip` for each conflicted unit |
| Inspect a tarball without importing | `claude-code-sync import --plan file.tar.gz` |

## CLI reference

```
claude-code-sync export [--global|--project PATH|--all] [--no-history] [-o FILE]
claude-code-sync import FILE
                   [-y|--yes]
                   [--plan]
                   [--remap=ENCODED=/abs/path ...]
                   [--skip=ENCODED ...]
                   [--project-conflict=ENCODED=POLICY ...]
                   [--skill-conflict=NAME=POLICY ...]
                   [--plugin-conflict=MARKETPLACE/NAME=POLICY ...]
                   [-v|--verbose]
```

Run any subcommand with `--help` for full flag details.

## Slash commands

When the plugin is loaded inside Claude Code:

- `/claude-code-sync:export [args]` — thin wrapper over the CLI; passes `$ARGUMENTS` through
- `/claude-code-sync:import <file>` — runs `--plan` first, walks you through remap and conflict choices with `AskUserQuestion`, then applies

Both skills set `disable-model-invocation: true` — they only run when you call them explicitly.

## Requirements

- Python 3.8+ (stdlib only; no pip install)
- Claude Code (for the slash-command layer; the CLI works standalone)
- Same encoding scheme assumed on both machines (Claude Code's project directory encoding hasn't changed across versions we've tested)

## Status

v0.1 — end-to-end migration works: export, diff (via `--plan`), import, conflict handling, path remap, backup.

**Not yet in**:
- True three-way merge for `MEMORY.md` (today, archive-wins or local-wins can desync memory files from the index)
- Line-level diff of conflicting files (only unit-level choice for now)
- Incremental sync (every export packs the whole selection)
- Marketplace submission (install via `git clone` + `--plugin-dir` or local `/plugin install` for now)

Contributions and issue reports welcome.
