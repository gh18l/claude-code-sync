---
description: Package ~/.claude (skills, memory, configs, conversations) into a tarball for transfer to another machine.
disable-model-invocation: true
argument-hint: [--global|--project PATH|--all] [--no-history] [-o OUTPUT]
---

Run the Bash tool with exactly this command:

```
claude-code-sync export $ARGUMENTS
```

If `$ARGUMENTS` is empty, the default is `--all` (global + every project) with full history.

Show the command's stdout/stderr to the user verbatim. Do not rephrase or summarize — the CLI already prints a final path and size. Do not add commentary beyond one short sentence stating the tarball is ready.
