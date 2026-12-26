# Project Context

This is the toolkit's OWN context file, not a template artifact. It exists so the
toolkit is gated by the same three git hooks it ships: `hooks/pre-commit-test.sh`,
`hooks/no-push-main.sh` and `hooks/gate-before-merge.sh` all read this file, and
without it they no-op in this repository — which is how every toolkit PR up to
v2.2.4 merged through the artifact path as a silent no-op.

The template copies live at `templates/<variant>/PROJECT_CONTEXT.md` and are
placeholder-bearing; this one is filled in, because it describes a real project.

## Project

- **Name**: claude-code-toolkit
- **Tech stack**: Bash (hooks, verification scripts), Markdown (templates, docs), PowerShell (setup script)
- **Repository**: https://github.com/dagonet/claude-code-toolkit
- **Branch strategy**: feature branches per task, PR into the trunk — the branch named on the `**Protected branches**:` line directly below. Prose for humans — no hook reads this line.
<!-- THE line the protection hooks read; space- or comma-separated names. -->
- **Protected branches**: main
<!-- Optional. A merge onto a matching branch still needs a fresh gate
     artifact, exactly like a protected branch, but a PUSH to it stays
     ungated -- for a session/worktree branch that lands milestones before one
     PR. GLOBS, space- or comma-separated. Absent, `none`, or empty all mean
     "no gate-checked branches"; an unfilled {{...}} is reported, not silently
     dropped. A branch listed here AND above is still protected. -->
- **Gate-checked branches**: none

## Commands

The Test/Gate split is the point of this file. **Test** runs on EVERY commit, so it
has to stay fast; **Gate** is the merge-only artifact command and runs the full
pair. Measured on the release host across several runs: Test **58-117s**, Gate
**512-619s** — the difference is `test-hooks.sh`, which builds a throwaway git
repo per fixture. Collapsing them into one command would put ten minutes on every
commit in this repo, which is the exact trap a consumer is living in. The spread
inside each range is filesystem-cache and concurrency noise on Windows, so treat
the absolute numbers as host-local; the ~10x ratio is the part that travels.

- **Build**: `bash scripts/verify-template-consistency.sh`
- **Test**: `bash scripts/verify-template-consistency.sh`
- **Test timeout**: 1200
<!-- The 540 s default refused v4.4.0's commits on the Windows release host: the same Test measured 299 s on 2026-10-05 and 755-1648 s on 2026-10-06 (machine variance -- ed18b34 itself took 828 s that day). 1200 is the user's choice (2026-10-06). -->
- **Format**: none — every file is LF-only Markdown or shell; `verify-template-consistency.sh` asserts the line endings
- **Lint**: none — see Build
- **Gate**: `bash scripts/verify-template-consistency.sh && bash scripts/test-hooks.sh && bash scripts/test-server.sh`
- **Gate extra**: `bash scripts/test-hooks.sh && bash scripts/test-server.sh`
<!-- Opts this repo in: Gate == Test && Gate extra (R-A holds), so hooks/run-gate.sh may reuse a passing commit-time **Test** run instead of re-running verify-template-consistency.sh at merge time. The comment MUST sit on its own line -- GC_KEY_PRE anchors the **Gate extra** field's own line at column 0 (after an optional BOM/list-marker), and a trailing comment on the SAME line would leave the field's own sed-stripped value carrying a stray `<!--...-->` tail, silently breaking R-A's equality check. -->
- **Post-edit build**: none
<!-- Post-edit build runs after every Edit/Write via plugins/cct-guards/hooks/post-edit-build.sh; `none` is a real no-op here (unlike Gate), and an unfilled {{...}} is reported to stderr rather than run. -->
- **Always ask paths**: user-level-reference/ templates/ agents/ plugins/
<!-- Read from the trunk: an agent never merges a pull request that touches these (/cct:merges). -->
- **PO write surface**: none
<!-- extra path prefixes the PO may write directly, space-separated; `none` = the template default -->
<!-- Join Gate command steps with `&&`, never `;` — `;` discards an earlier step's failure status, so `<real gate> ; <anything>` exits 0 and the gate mints a pass artifact on a failing suite. -->

## Paths

- **Worktree base**: `.claude/worktrees`
- **Architecture docs**: `README.md`, `CLAUDE.md`, `docs/`
- **Log location**: none — the scripts print to stdout

## Workflow Configuration

- **Task source**: `plan-files`
- **Max parallel workstreams**: 5
- **Commit convention**: `feat:`, `fix:`, `chore:`, `test:`, `docs:`, `release:` prefixes
