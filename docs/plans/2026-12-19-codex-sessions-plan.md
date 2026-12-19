# Codex Sessions Under the Toolkit — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Codex CLI sessions work the toolkit's projects under the same enforced rules as Claude Code sessions, on Linux and the Windows PC.

**Architecture:** The existing hook scripts and plugin `hooks.json` files stay the only rule set; Codex loads them from the same marketplace (measured). A small shared layer in `hooks/lib/codex.sh` turns Codex payloads (`apply_patch`, `spawn_agent`) into the fields the guards already read. One cross-platform Python script, `scripts/codex-setup.py`, does every Codex-side install step (agent types, user instructions, tool servers, sandbox, trust policy) and has a `--check` mode the drift probe calls.

**Tech Stack:** bash hooks (existing `hooks/lib/json.sh`), Python 3 (stdlib only, `tomllib` for reading), Codex CLI 0.179.0.

**Spec:** `docs/plans/2026-12-19-codex-sessions-design.md` (approved by the user 2026-12-19 16:30).

## Global Constraints

- One source per rule, instruction and agent body. No Codex copy of any guard, `CLAUDE.md` or agent file; Codex forms are generated.
- A guard that cannot read a Codex payload **refuses** (fail-closed), except where the Claude guard is fail-open by design (`enforce-delegation`: fail-open + WARN), which keeps that posture.
- No behaviour change for Claude sessions: every existing `test-hooks.sh` row stays green unchanged.
- No growth of the always-loaded Claude context (check 35 caps only ever lowered).
- Model table (spec, User decision 3): haiku → `gpt-6-luna` default effort; sonnet → `gpt-6.2-sol` default; opus → `gpt-6.3-astra` medium; fable → `gpt-6.3-astra` high.
- Sandbox: workspace-write plus writable roots for the git directory, `~/git/.worktrees/` (PC `G:/git/.worktrees/`), `${TMPDIR:-/tmp}/cct-<uid>`; nothing else.
- MCP: same server names as in Claude; git-tools `git_push`, `git_commit`, `git_reset`, `git_rebase`, `git_revert` in `disabled_tools`.
- Codex trials only in throwaway folders; `~/.codex/config.toml` backed up first and verified byte-identical (or restored) after; never touch Codex's login; never print env values; run with `env -u TYPESAFE_API_KEY`.
- sudo is the user's job: root steps are printed for the user, never run.
- PC work only through the `cc-toolkit-windows` helper, with the motorsport all-clear and the user's go in that session.
- KISS: a guard that is costly to port is named as a gap in the CHANGELOG and the drift probe, not built around.
- Repo rules: LF files, `git add` and `git commit` separate, no `--no-verify`, never push to main.

## Review Focus

1. A multi-file `apply_patch` where only the third file is `CLAUDE.md` → refused (test in Task 2).
2. An `apply_patch` that moves an ordinary file **to** a protected path (`*** Move to: CLAUDE.md`) → refused (Task 2).
3. A Codex session started in a subdirectory of the repo → guards find the repo root, not the subdirectory (Task 1).
4. A user's existing `~/.codex/config.toml` with their own MCP servers, model and comments → kept byte-for-byte outside the toolkit-owned tables, backup written (Task 7).
5. A payload with an edit-shaped tool name the layer does not know (a future Codex rename) → path guards refuse with a message naming the tool (Task 2).

---

### Task 0: Measure the open Codex facts (throwaway runs, stop points)

**Files:**
- Create: `docs/plans/2026-12-19-codex-measurements.md` (one section per measurement: method, raw payload excerpt with no env values, verdict)

**Interfaces:**
- Produces: the measured values every later task consumes, under these headings exactly: `M1 spawn_agent input`, `M2 sub-agent marker`, `M3 SubagentStop payload`, `M4 SessionStart context`, `M5 plugin .mcp.json`, `M6 managed-hook trust`, `M7 sandbox roots`, `M8 apply_patch input`, `M9 Windows bash hooks`, `M10 Codex detection`.

Each run: logging hook as in the 2026-12-19 spike (`/tmp/claude-1000/s/973649489185/scratchpad/cxs/hook.sh` pattern), `codex exec --skip-git-repo-check --dangerously-bypass-hook-trust` in a scratch folder, config backed up and compared after.

- [ ] **M1–M3, M8, M10:** one run whose prompt spawns a sub-agent that edits a file with `apply_patch` and returns; log PreToolUse (`spawn_agent`, `apply_patch`, from main and from the sub-agent), SubagentStart/SubagentStop and SessionStart payloads. Record: the field names for agent type and model in `spawn_agent`; what distinguishes a sub-agent's payload from the main session's (M2); whether SubagentStop carries a transcript path and its format (M3); the exact `apply_patch` `tool_input` shape (M8); a field or variable that tells a hook it runs under Codex (M10, e.g. `turn_id` present).
  - **Stop point S1:** no sub-agent marker (M2) → stop, report to the user (spec: delegation must not ship as a no-op or a lock-out).
- [ ] **M4:** SessionStart hook returning `hookSpecificOutput.additionalContext` with a marker sentence; ask the model to repeat it. Verdict: the model saw it, yes/no.
  - **Stop point S2:** no → stop, report (the instructions design depends on it).
- [ ] **M5:** throwaway Claude-format plugin with a `.mcp.json` naming a trivial stdio server; check `codex mcp list` and the model's tool list.
- [ ] **M6:** the user runs the printed root command that places the managed-hook policy (prepared by the controller in the scratch folder; the controller never runs sudo). Then a run **without** `--dangerously-bypass-hook-trust`: the plugin hook fires exactly once per call (count log lines), and still fires after bumping the throwaway plugin's version and reinstalling. Afterwards the user runs the printed removal command.
  - **Stop point S3:** fires twice or not at all, or stops after the bump → stop, report.
- [ ] **M7:** in a throwaway git repo with a worktree, under `--sandbox workspace-write`: try `git commit`, writing `<common git dir>/gate/x`, writing in the worktree folder, writing `${TMPDIR:-/tmp}/cct-<uid>/x`; record which fail and which `sandbox_workspace_write.writable_roots` entries fix each.
- [ ] **M9 (PC, via `cc-toolkit-windows`, after its all-clear and the user's go there):** the same spike as 2026-12-19 run 2 on Windows: a Claude-format plugin whose hook runs `bash "${CLAUDE_PLUGIN_ROOT}/hooks/hook.sh"`; verdict: blocks yes/no, and the `tool_name` for the shell tool on Windows.
  - **Stop point S4:** no → the PC part stops; Linux continues; report.
- [ ] **Amend this plan:** fill the measured names into Tasks 1–9 (marked `⟨M#⟩` below), commit measurements and amendment together, and show the user the amended plan before Task 1 if any stop point fired or any measurement changed a task's scope.

---

### Task 1: Codex payload layer

**Files:**
- Create: `hooks/lib/codex.sh`
- Test: `scripts/test-hooks.sh` (new section `codex layer`)

**Interfaces:**
- Consumes: `hooks/lib/json.sh` field readers; M8, M10.
- Produces (sourced by guards):
  - `cx_is_codex <payload>` → rc 0 when the payload is Codex's (rule from M10).
  - `cx_patch_paths <payload>` → prints every path an `apply_patch` touches, one per line (Add, Update, Delete, and both sides of a Move), relative paths resolved against `cwd`; rc 3 when the patch text cannot be parsed.
  - `cx_project_root <payload>` → `CLAUDE_PROJECT_DIR` if set, else `git -C <cwd> rev-parse --show-toplevel`, else `cwd`.

- [ ] **Step 1: failing tests** — rows labelled `codex layer: ...`:
  - patch with Add `a.txt`, Update `src/b.py`, Delete `c.md` → three paths;
  - `*** Update File: x` + `*** Move to: CLAUDE.md` → both `x` and `CLAUDE.md`;
  - truncated patch with no `*** Begin Patch` → rc 3;
  - payload with `cwd` = `<repo>/sub/dir`, no `CLAUDE_PROJECT_DIR` → root `<repo>` (Review Focus 3);
  - Claude `Edit` payload → `cx_is_codex` rc 1; measured Codex payload → rc 0.
- [ ] **Step 2:** run `bash scripts/test-hooks.sh 2>&1 | grep 'codex layer'` → the new rows FAIL.
- [ ] **Step 3:** implement the three functions (bash + the parser available through `json.sh`; no new dependency).
- [ ] **Step 4:** same command → all `codex layer` rows PASS; full suite: no previously passing row fails.
- [ ] **Step 5:** commit `feat(hooks): Codex payload layer`.

### Task 2: Path guards understand `apply_patch`

**Files:**
- Modify: `hooks/deny-claude-md-writes.sh`, `hooks/enforce-delegation.sh`, `hooks/hooks.json` (matchers: add `apply_patch` where `Edit|Write|...` appears, only if Task 0 shows the existing matcher misses)
- Test: `scripts/test-hooks.sh`

**Interfaces:**
- Consumes: `cx_patch_paths`, `cx_project_root`, `cx_is_codex` (Task 1); M2.

- [ ] **Step 1: failing tests** (`codex: deny-claude-md-writes ...`, `codex: enforce-delegation ...`), each asserting the same verdict as the existing Claude row for the same file:
  - single-file patch on `CLAUDE.md` → refused;
  - three-file patch, third is `CLAUDE.md` → refused (Review Focus 1);
  - Move to `CLAUDE.md` → refused (Review Focus 2);
  - unparseable patch → refused, message contains "cannot read";
  - unknown edit-shaped tool name (e.g. `apply_patch_v2`) reaching the guard → refused, message names the tool (Review Focus 5);
  - `enforce-delegation`: main-session Codex patch on a source file → deny; same from a sub-agent (marker from M2) → allow.
- [ ] **Step 2:** run, see the new rows FAIL.
- [ ] **Step 3:** in each guard, when `cx_is_codex`, take the path list from `cx_patch_paths` and apply the existing per-path check to each path; rc 3 → refuse.
- [ ] **Step 4:** run → PASS; full suite green.
- [ ] **Step 5:** commit `feat(hooks): path guards check every file of a Codex patch`.

### Task 3: Shell, merge and spawn guards under Codex

**Files:**
- Modify: `hooks/model-floor.sh` (Codex branch, M1), others only if a fixture fails
- Test: `scripts/test-hooks.sh`

**Interfaces:**
- Consumes: `cx_is_codex`; M1.

- [ ] **Step 1: fixtures** (`codex: ...`), Codex-shaped payloads, same verdict as the Claude row: `no-push-main` (push to main refused), `deny-hang-shapes` (a `while ...; sleep` loop refused), `deny-secret-reads` Bash branch (`cat .env` refused), `pre-commit-test`, `git-pre-push`, `gate-before-merge` and `backlog-item-check` via `mcp__MCP_DOCKER__merge_pull_request`; `model-floor` with a `spawn_agent` payload without a model (field names from M1).
- [ ] **Step 2:** run; record which fail.
- [ ] **Step 3:** fix only the failing guards. `model-floor` under Codex: if M1 shows Codex honours `updatedInput`, set the floor model from the model table; otherwise refuse a spawn with no model, message naming the rung's Codex model.
- [ ] **Step 4:** run → PASS; full suite green.
- [ ] **Step 5:** commit `feat(hooks): shell, merge and spawn guards proven on Codex input`.

### Task 4: Project instructions at Codex session start

**Files:**
- Create: `hooks/codex-context.sh`
- Modify: `hooks/hooks.json` (SessionStart entry)
- Test: `scripts/test-hooks.sh`

**Interfaces:**
- Consumes: `cx_is_codex`, `cx_project_root`; M4.
- Produces: under Codex only, JSON `{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":<CLAUDE.md + "\n\n" + .claude/project-instructions.md>}}`; under Claude, no output and rc 0.

- [ ] **Step 1: failing tests:** Claude payload → empty output; Codex payload in a fixture repo with both files → context contains a marker line from each; repo without `project-instructions.md` → only `CLAUDE.md`; repo without `CLAUDE.md` → no output, rc 0.
- [ ] **Step 2–4:** fail, implement, pass.
- [ ] **Step 5:** commit `feat(hooks): Codex sessions receive the project instructions at start`.

### Task 5: Agent contract at SubagentStop

**Files:**
- Modify: `hooks/enforce-agent-contract.sh` (Codex reader) — or, if M3 shows no usable transcript, `CHANGELOG.md` gap entry plus a `codex-guards.txt` line `enforce-agent-contract n/a: <M3 reason>`
- Test: `scripts/test-hooks.sh`

- [ ] **Step 1:** fixture from the M3 payload and transcript excerpt: a sub-agent that ends without its required report → blocked, same verdict as the Claude row.
- [ ] **Step 2–4:** fail, implement the Codex transcript reader beside the Claude one, pass.
- [ ] **Step 5:** commit `feat(hooks): agent contract checked for Codex sub-agents`.

### Task 6: Coverage list, user-only skills, consistency checks

**Files:**
- Create: `scripts/lib/codex-guards.txt` (one line per hook script registered in any `hooks.json`: `<script> applies` or `<script> n/a: <reason>`; n/a lines from the spec: `read-size-gate`, the Read branch of `deny-secret-reads`, PowerShell registrations, `cct-jev` hooks)
- Create: `agents/openai.yaml` in each of `skills/sync-template`, `skills/sprint`, `plugins/cct-jev/skills/jev`, `plugins/cct-helpers/skills/commit`, `plugins/cct-helpers/skills/contribute-upstream`, `plugins/cct-learning/skills/retro-review` with `allow_implicit_invocation: false`
- Modify: `scripts/verify-template-consistency.sh` (checks 89 and 90)

- [ ] **Step 1: failing checks:** check 89 — every `SKILL.md` with `disable-model-invocation: true` has a sibling `agents/openai.yaml` containing `allow_implicit_invocation: false`; check 90 — every script registered in any `hooks.json` has exactly one line in `codex-guards.txt`, and every `applies` script has at least one `test-hooks.sh` row whose label starts `codex: <script>`. Prove both two-sided: remove one yaml / one fixture label in a temp copy → red.
- [ ] **Step 2–4:** add the files, run `bash scripts/verify-template-consistency.sh` → green.
- [ ] **Step 5:** commit `feat(codex): user-only skills stay user-only; every guard's Codex coverage is checked`.

### Task 7: `scripts/codex-setup.py`

**Files:**
- Create: `scripts/codex-setup.py`, `scripts/lib/codex-models.json` (the model table, verbatim from Global Constraints)
- Test: `scripts/test-hooks.sh` section `codex-setup` (runs against a temp `CODEX_HOME` and temp HOME; never the live ones)

**Interfaces:**
- Consumes: `agents/*.md`, `plugins/*-tools/agents/*.md`, `user-level-reference/CLAUDE.md`, `output-styles/pm-report.md`, `plugins/*/.mcp.json`, M5, M6, M7.
- Produces: `codex-setup.py [--codex-home DIR] [--check] [--print-root-steps]`; exit 0 = in sync / applied, 1 = drift (with one line per drift item), 2 = usage error. Writes:
  - `<codex-home>/agents/<name>.toml` per agent (`name`, `description`, `developer_instructions` = body, `model`/`model_reasoning_effort` from the table by the agent's `model:` rung);
  - `<codex-home>/AGENTS.md` = rendered user `CLAUDE.md` + the pm-report rules;
  - in `config.toml`: marketplace + the plugin set (via `codex plugin` CLI when present), `[mcp_servers.<same name>]` with `disabled_tools` (only if M5 shows `.mcp.json` is not loaded), sandbox writable roots per M7;
  - `--print-root-steps`: the root command text for the M6 trust policy, OS-specific.

- [ ] **Step 1: failing tests:**
  - fresh temp home → `--check` exit 1; after apply → `--check` exit 0;
  - `coder.toml` has `model = "gpt-6.2-sol"`; `code-reviewer.toml` `gpt-6.3-astra` + `medium`;
  - existing `config.toml` with a user MCP server, a comment and `model = "x"` → after apply those lines are byte-identical and a `config.toml.bak-<UTC>` exists (Review Focus 4);
  - git-tools server entry lists the five disabled tools;
  - editing one generated TOML by hand → `--check` exit 1 naming that file;
  - no output line contains an env value (scan for `TYPESAFE`, `KEY=`, `TOKEN=`).
- [ ] **Step 2–4:** fail, implement (stdlib only; TOML written by a small emitter for the toolkit-owned tables, user tables copied through untouched), pass.
- [ ] **Step 5:** commit `feat(codex): one setup script for agent types, instructions, tool servers and sandbox`.

### Task 8: Installer and drift probe

**Files:**
- Modify: `scripts/install-user-level-linux.sh` (`--codex` flag → runs `codex-setup.py`, then prints `--print-root-steps` if the policy is absent), `scripts/verify-user-level-drift.sh` (Codex section when `command -v codex`: `codex-setup.py --check`, plugin versions via `codex plugin list` equal `VERSION`, trust policy present)
- Test: `scripts/test-hooks.sh` rows for both flags with a stub `codex` on PATH (stub resolves the real tools by skipping `*/rm-guard/*` dirs, as in the v5.2.1 row, and runs under `timeout`)

- [ ] **Step 1–4:** failing rows (installer without `--codex` touches no Codex path; with it, `--check` then exit 0; drift probe reports a missing trust policy as drift), implement, pass.
- [ ] **Step 5:** commit `feat(install): --codex for the Linux installer; drift probe covers Codex`.

### Task 9: Windows

Runs through `cc-toolkit-windows` (all-clear + user's go there). Skipped entirely if stop point S4 fired.

- [ ] **Step 1:** helper runs `python scripts/codex-setup.py --check` and the apply on the PC against a temp `CODEX_HOME`; reports results.
- [ ] **Step 2:** fix Windows-only differences in `codex-setup.py` (paths `G:/git/.worktrees/`, root-step text) with rows in the suite; helper runs the hook suite on the PC.
- [ ] **Step 3:** document the PC install line in the README Codex section (Task 10).
- [ ] **Step 4:** commit `feat(codex): Windows support for codex-setup`.

### Task 10: Release v7.3.0

**Files:**
- Modify: `VERSION`, every `plugin.json` version, server `VERSION`, `CHANGELOG.md` (Codex section: what works, named gaps from `codex-guards.txt`, the one-time root step, the `/hooks` fallback), `README.md` (Codex section: install lines Linux and PC), `docs/architecture.md` (Context Budget column, measured `wc -c`; Codex rows separate), `PROJECT_STATE.md`
- [ ] **Step 1:** bump and document; `bash scripts/verify-template-consistency.sh` green.
- [ ] **Step 2:** `/self-review` is typed by the user; its report ships in the release PR.
- [ ] **Step 3:** gate (user's go, pinned), parser matrix, PC suite, one live Codex smoke run (installed plugin blocks a marked command, without the bypass flag, trust via the M6 policy).
- [ ] **Step 4:** commit `chore(release): v7.3.0`; PR opened on the user's word.
