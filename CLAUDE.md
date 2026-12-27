# claude-code-toolkit

The source of the plugin `cct`, of six project templates and of their setup. No application code: the configuration is the product.

## Layout

- `templates/<variant>/`: `general`, `dotnet`, `dotnet-maui`, `rust-tauri`, `java`, `python`.
- `agents/`, `skills/`, `output-styles/`, `hooks/`, `bin/`: the plugin `cct`. **Its root is the root of this repository.**
- `plugins/<name>/`: the optional plugins.
- `user-level-reference/`: the source for `~/.claude/`.
- `server/`: the MCP server behind `/cct:sync-template`.
- `scripts/`: checks, tests, installer. `setup-project.sh` and `.ps1` set up a project.
- `docs/plans/`: plans are committed files here, never only in plan mode.

More: `docs/architecture.md`. Writing about the toolkit: short sentences, no line over 400 characters (check 91).

## Gate

All three must be green before a commit counts as done:

1. `bash scripts/verify-template-consistency.sh` (also runs the setup tests, check 27)
2. `bash scripts/test-hooks.sh`
3. `bash scripts/test-server.sh`. It needs `bash server/install.sh` once per checkout, and fails without it

- **At each commit** `hooks/pre-commit-test.sh` runs `**Test**`: only the first script.
- **Before a merge** `bash hooks/run-gate.sh` runs `**Gate**`: all three. It leaves its result in `<common git dir>/gate/`, where `hooks/gate-before-merge.sh` looks for it. Do not make one command of both.
- **This repository guards itself:** the root `PROJECT_CONTEXT.md` holds the commands, the root `.claude/settings.json` registers the hooks. Without either one the gates do nothing. The consistency script checks both.
- **Is a gate active?** Read the registration, or look for something the hook leaves behind. Do not measure time: a hook ends before the command starts.
- **`.claude/` is ignored** except `settings.json` and `skills/self-review/`. A new tracked file there needs its own line in `.gitignore`.
- **`test-hooks.sh` clears `RUN_GATE_ACTIVE`,** which `run-gate.sh` exports. Keep it so: the suite must give the same answer whoever starts it.
- **Counts of tests and skips** stand only in the CHANGELOG.

### Around a release

- **`bash scripts/test-hooks-parser-matrix.sh`**, also after a change in `hooks/lib/json.sh` or in a hook with a node program. It runs the suite with node, with python3 only and with jq only, and takes about 12 minutes with `TEST_HOOKS_JOBS=10` (alone about 90), so it is not part of the gate. Never do these runs by hand. A restricted run without skips proves that the restriction did not work.
- **After the release, `bash scripts/verify-user-level-drift.sh`** compares `~/.claude/` with it. The reference leads, the live copy follows by the CHANGELOG's migration steps. **A release is not done until it reports 0 drift.**

### When a hook blocks its own repair

A bug in `pre-commit-test.sh`, `hooks/lib/json.sh`, `hooks/lib/git-cmd.sh` or the consistency script can block the commit that repairs it.

1. **Read the message first.** Most often the gate is really red.
2. If it is the hook: create `.claude/git-guard-off` in the current folder, make this one repair, delete the file.
3. Never leave it there, never commit it.

## Invariants

- **The same in all six variants, byte for byte:** `AGENT_TEAM.md` and `.claude/settings.json`. Edit `templates/general/`, then `cp` to the others.
- **`VERSION` equals `version` in `.claude-plugin/plugin.json`** (check 72). Without the new number no machine gets the update.
- **Never track a root `.mcp.json`, `settings.json`, `commands/` or `.lsp.json`:** the plugin would load it in every project.
- **No `hooks:` in the head of `agents/*.md`** (check 75): it would block in repositories without a `hooks/` folder.
- **LF only.** `template_propagate_to_variants` can write CRLF: normalize afterwards.
- **Never rewrite a file with non-ASCII characters through PowerShell** `Get-Content` or `WriteAllText`: 5.1 breaks UTF-8. Use Bash or the Edit tool.
- **`context-mode`:** this word must stay in this file and in every variant's `CLAUDE.md` (check 37). That plugin adds 63 lines to a `CLAUDE.md` without it, at every start of its server.

## Every release

- **Measure the always-loaded files** and add a column to the table in `docs/architecture.md` → *Context Budget*, and only there. What counts and how: `architecture.md` → *How it is measured*. Use `wc -c` at the release's commit; never carry a number forward or calculate it, never show an old column as today's.
- **Run `/self-review`** and ship its report, `docs/self-review/<date>.md`, in the release's pull request. Apply nothing from it without the user's approval of that item.
