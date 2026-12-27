# Project Context

The toolkit's own context file. Its hooks read it here as they do in any project; without it they do nothing in this
repository. The templates of this file are in `templates/<variant>/`.

## Project

- **Name**: claude-code-toolkit
- **Tech stack**: Bash (hooks, verification scripts), Markdown (templates, docs), PowerShell (setup script)
- **Repository**: https://github.com/dagonet/claude-code-toolkit
- **Branch strategy**: feature branches per task, PR into the trunk — the branch named on the `**Protected branches**:` line directly below. Prose for humans — no hook reads this line.
<!-- THE line the protection hooks read; space- or comma-separated names. -->
- **Protected branches**: main
<!-- Optional: more branches whose merges need a passed gate, while a push stays free. Globs, separated by blanks or
     commas. `none` means there are none. A branch that is also in the line above stays protected. -->
- **Gate-checked branches**: none

## Commands

The test runs on every commit, so it has to be fast. The gate runs before a merge and does everything.

- The test takes 58 to 117 s, on Windows up to 1648 s.
- The gate takes 338 s on the Linux server (v7.4.0), where `test-hooks.sh` runs in ten parts side by side. On Windows that
  suite alone takes about half an hour.

- **Build**: `bash scripts/verify-template-consistency.sh`
- **Test**: `bash scripts/verify-template-consistency.sh`
- **Test timeout**: 1200
<!-- The default of 540 s refused commits on Windows (measured 755 to 1648 s on 2026-10-06). 1200 is the user's choice. -->
- **Format**: none — every file is LF-only Markdown or shell; `verify-template-consistency.sh` asserts the line endings
- **Lint**: none — see Build
- **Gate**: `bash scripts/verify-template-consistency.sh && bash scripts/test-hooks.sh && bash scripts/test-server.sh`
- **Gate extra**: `bash scripts/test-hooks.sh && bash scripts/test-server.sh`
<!-- Gate is Test plus this line, so run-gate.sh may take over a Test that passed at the commit. The three lines must
     fit together exactly. Keep this comment on its own line: behind the value it would become part of it. -->
- **Post-edit build**: none
<!-- What cct-guards runs after every edit. `none` = nothing. -->
- **Always ask paths**: user-level-reference/ templates/ agents/ plugins/
<!-- An agent never merges a pull request that touches these (/cct:merges). Read from the trunk. -->
- **PO write surface**: none
<!-- More paths that the main session may edit, separated by blanks. `none` = the default. -->
<!-- Join the steps of a command with `&&`, never `;`: after `;` a red step no longer counts. -->

## Paths

- **Worktree base**: `.claude/worktrees`
- **Architecture docs**: `README.md`, `CLAUDE.md`, `docs/`
- **Log location**: none — the scripts print to stdout

## Workflow Configuration

- **Task source**: `plan-files`
- **Max parallel workstreams**: 5
- **Commit convention**: `feat:`, `fix:`, `chore:`, `test:`, `docs:`, `release:` prefixes
