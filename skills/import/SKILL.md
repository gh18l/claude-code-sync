---
description: Restore a claude-code-sync tarball into ~/.claude with a preview-and-confirm workflow.
disable-model-invocation: true
argument-hint: <path-to-tarball>
---

The user invoked `/claude-code-sync:import <file>`. `$ARGUMENTS` is the tarball path (may be empty — in that case ask the user for the path and stop).

Follow this workflow exactly:

**Step 1 — Get the plan as JSON**

Run via Bash:
```
claude-code-sync import --plan "$ARGUMENTS"
```

Parse the JSON from stdout. Note:
- `manifest.source_user`, `manifest.source_host`, `manifest.scope`, `manifest.include_history`, `manifest.file_count`
- `projects_needing_input[]` — projects whose target dir does not exist on this machine
- `projects_resolved[]` — projects with a known target
- `projects_with_conflicts[]` — projects where local files would be overwritten (each has `target_encoded`, `target_path`, `overwrite_count`, `new_count`)
- `skills_with_conflicts[]` — skill folders where local files would be overwritten (each has `name`, `overwrite_count`, `new_count`)
- `plugins_with_conflicts[]` — installed plugins where local files would be overwritten (each has `name` in `<marketplace>/<plugin>` form, `overwrite_count`, `new_count`)
- `file_counts` — `new`, `overwrite`, `total_planned`

**Step 2 — Show the summary to the user**

Print a compact markdown summary covering: source host/user, creation time, scope, history included, and file counts (new vs overwrite).

**Step 3 — Resolve any `projects_needing_input`**

For each entry in `projects_needing_input`, use AskUserQuestion to ask the user where this project lives on this machine. Offer three options:
1. Use the suggested path (if `suggested_target` is non-null) — label like "Use /Users/you/code/foo"
2. Enter a different absolute path — label "Type a different path"
3. Skip this project — label "Skip (don't import)"

If the user picks option 2, ask a follow-up free-form question for the absolute path.

Collect results into two lists:
- `remap_args`: for each remapped project, `--remap=<encoded>=<abs_path>`
- `skip_args`: for each skipped project, `--skip=<encoded>`

**Step 4 — Resolve conflicts (projects, skills, plugins)**

For each entry in `projects_with_conflicts`, `skills_with_conflicts`, and `plugins_with_conflicts`, use AskUserQuestion to ask which policy to apply. Present three options:
1. "Use archive version (overwrite local files)" → policy `overwrite`
2. "Keep local version for conflicts (only add new files)" → policy `new-only`
3. "Skip this <unit type> entirely" → policy `skip`

Collect into `conflict_args`:
- project entry → `--project-conflict=<target_encoded>=<policy>`
- skill entry → `--skill-conflict=<name>=<policy>`
- plugin entry → `--plugin-conflict=<name>=<policy>` (name is already in `<marketplace>/<plugin>` form)

**Step 5 — Final confirm**

After remap+conflict decisions, rerun plan to get the final counts:
```
claude-code-sync import --plan <remap_args> <skip_args> <conflict_args> "$ARGUMENTS"
```

Show the user: "About to apply N new + M overwrite files. A backup of ~/.claude will be created first. Proceed?" — use AskUserQuestion with options "Yes, apply" / "Cancel".

**Step 6 — Apply**

If confirmed, run via Bash:
```
claude-code-sync import --yes <remap_args> <skip_args> <conflict_args> "$ARGUMENTS"
```

Show the CLI output to the user. When the `--remap` value starts with `-` (encoded project names always do), pass it in the `--remap=<value>` equals form so argparse doesn't misread it as a flag.

**Rules**

- Never run `claude-code-sync import` without `--plan` or `--yes` from within this skill — the interactive prompts won't work through the Bash tool.
- Never skip the confirm step.
- If any Bash step fails, stop and show the error.
