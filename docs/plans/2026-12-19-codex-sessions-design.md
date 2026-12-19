# Codex sessions under the toolkit — design (2026-12-19)

Status: draft for the user's approval. Approach A was chosen by the user on 2026-12-19; the user's answers on hook
trust, sandbox, models and Windows are under "User decisions".

## Intent

The user wants OpenAI Codex CLI sessions to work **the same projects, next to the Claude Code sessions**, under the
same toolkit. Codex must follow the same rules as a Claude session **from its first day in a project, enforced, not
only written down**: no push to main, no merge without the gate, no hang-shaped commands, the delegation and model
rules, the secret-read guard, the template-owned files. "It should work the same way as Claude Code sessions" (user).

## Goals

1. One source for every rule: the hook scripts in `hooks/` and `plugins/*/hooks/` run unchanged in meaning under both
   agents. No Codex copy of any guard.
2. The dagonet marketplace delivers to Codex what it delivers to Claude: the same plugins, the same versions.
3. Codex reads the same project instructions as Claude in every bootstrapped or synced project.
4. The toolkit's agent types (coder, code-reviewer, tester, ops, architect, Explore, the language coders) exist in Codex
   with the same instructions and an equivalent model rung.
5. The installer sets up Codex on a machine, and the drift probe reports Codex drift the way it reports Claude drift.
6. The test suite proves every guard against Codex-shaped input, not only Claude-shaped input.

## Non-goals

- Codex desktop app and IDE extension; the CLI only.
- Changing how the Claude side works. A Claude session must see no behaviour change.
- A Codex version of the report style as a style: Codex has none (see Instructions).
- Jev routing for Codex (Jev is off everywhere; `cct-jev` stays Claude-only until someone asks).

## Anti-goals (a failure even if it technically works)

- A guard that is silently absent in Codex. Each rule is either proven to fire in Codex, or the gap is named in the
  release notes and the drift probe. A rule that cannot see Codex's input must **refuse**, never pass (fail-closed
  posture, as for Claude).
- A second copy of any rule, instruction file or agent body that can drift from the Claude one.
- Growing the always-loaded context of Claude sessions.

## Measured facts (2026-12-19, Codex CLI 0.179.0 on agent-host-1)

- `codex plugin marketplace add <repo>` reads our `.claude-plugin/marketplace.json` unchanged; all 12 plugins list,
  `codex plugin add cct@dagonet` installs 7.2.1.
- Plugin skills reach the model (`codex debug prompt-input`). Skills marked `disable-model-invocation` in Claude are
  offered to the Codex model like any other skill.
- Hooks: a PreToolUse hook gets `{"session_id","turn_id","transcript_path","cwd","hook_event_name","model",
  "permission_mode","tool_name":"Bash","tool_input":{"command":...},"tool_use_id"}` on stdin; **exit 2 + stderr
  blocks** the command and the model sees the reason. Same shape as Claude for `Bash`.
- A Claude-format plugin's `hooks/hooks.json` is loaded by Codex, with `${CLAUDE_PLUGIN_ROOT}` set. Proven with a
  throwaway plugin (installed by CLI, removed after; `~/.codex/config.toml` byte-identical afterwards).
- Non-managed hooks run only after the user trusts them in Codex (`/hooks`); trust is per hook hash, so every release
  that changes a hook needs a new review. Tests used `--dangerously-bypass-hook-trust` for one run each.

From Codex's documentation (not yet measured):

- Tool names: file edits are `apply_patch` (matchers `Edit`/`Write` match it, but `tool_name` is `apply_patch` and the
  input is patch text, not `file_path`); sub-agent spawn is `spawn_agent` (matcher `Agent` matches it); MCP tools are
  `mcp__<server>__<tool>` as in Claude. Codex has **no Read tool**: files are read through the shell.
- Events: PreToolUse, PostToolUse, UserPromptSubmit, Stop, SubagentStart, SubagentStop, SessionStart, SessionEnd,
  PreCompact/PostCompact and more. JSON `hookSpecificOutput.permissionDecision: "deny"` is honoured; `ask` is not.
- Agent types: TOML files in `~/.codex/agents/` or `.codex/agents/` with `name`, `description`,
  `developer_instructions`, optional `model`, `model_reasoning_effort`. They inherit the parent's sandbox; no per-agent
  tool list.
- Instructions: `AGENTS.md` per directory from the git root to cwd, plus `~/.codex/AGENTS.md`; 32 KiB default cap;
  `project_doc_fallback_filenames` lets Codex read another file name. No `@import`.
- Skills can opt out of implicit invocation with `allow_implicit_invocation: false` (in `agents/openai.yaml`).

## Approaches considered

- **A. One rule set, registered for both agents (chosen).** The hook scripts learn Codex's tool names and input
  shapes; the existing plugin `hooks.json` files are loaded by Codex as they are (measured). Agent types are generated
  for Codex from the same `agents/*.md`. Cost: every guard is tested in two input shapes. Chosen because drift between
  copies is this project's most common defect class.
- **B. A separate Codex plugin wrapping the same scripts.** Keeps Codex apart, but a second package to release, and
  Codex loads `cct` from the same marketplace anyway, so the two would overlap. Rejected.
- **C. Git-level enforcement only.** Cheap and agent-agnostic, but covers only push/merge; not "the same way".
  Rejected as the approach; may be added later as an extra layer.

## Design

### 1. Hooks (the core)

- Keep the existing `hooks.json` files as the single registration. Codex matchers are regexes; verify each existing
  matcher string selects the intended Codex tool (`Bash`; `Edit|Write|...` → `apply_patch`; `Agent` → `spawn_agent`;
  `mcp__MCP_DOCKER__...` unchanged). Where a matcher misses in Codex, widen it in the same file (e.g. add
  `apply_patch`), never add a Codex-only file.
- Add one shared input layer in `hooks/lib/` that normalises a payload to the fields the guards read:
  - `apply_patch` → the list of target paths parsed from the patch text (`*** Add File:`, `*** Update File:`,
    `*** Delete File:`, `*** Move to:`), so `deny-claude-md-writes` and `enforce-delegation` check every path. A patch
    the parser cannot read → refuse.
  - `spawn_agent` → the agent type and model fields under Codex's names (to be measured), for `model-floor`.
  - Project root: `CLAUDE_PROJECT_DIR` when set, else `git -C "$cwd" rev-parse --show-toplevel`, else `cwd`.
- Guards with no Codex counterpart are named, not ported:
  - `read-size-gate` (Codex has no Read tool) — not applicable.
  - `deny-secret-reads` Read branch — not applicable; its Bash branch covers Codex reads.
  - `PowerShell` registrations — Windows Claude only.
- Answer format: every blocking guard already answers with exit 2 + stderr or JSON `deny`, both honoured by Codex.
  `read-size-gate` (the only `updatedInput` rewrite) is not applicable. `model-floor` must be checked: if Codex
  ignores a rewrite, the Codex form refuses a spawn without a model instead of setting one.
- Kill switches and project settings lookups that read `.claude/...` paths keep working (they are repo paths). Lookups
  of `~/.claude/settings.json` (run-hook.sh) need a Codex-side equivalent or a documented "Claude only".
- `enforce-agent-contract` (SubagentStop) parses Claude's transcript; it needs a Codex transcript reader or, if
  Codex's SubagentStop payload lacks the data, an explicit "not enforced in Codex" entry. To be measured.
- `enforce-delegation` keys on `agent_id` (sub-agent vs main session); Codex's payload must carry an equivalent or the
  guard's Codex behaviour must be decided (it is fail-open+WARN in Claude by design).

### 2. Instructions

- Project: the cct plugin's SessionStart hook adds `CLAUDE.md` and `.claude/project-instructions.md` as session
  context when it runs under Codex (see "Calls made after the builder check"). No `AGENTS.md` is written into
  projects; a project's own `AGENTS.md` is still read by Codex as usual. This replaces the earlier fallback-file idea,
  which failed for projects that have an `AGENTS.md` and for the `@` import.
- User level: `~/.codex/AGENTS.md` rendered by the installer from the same reference as `~/.claude/CLAUDE.md`, plus
  the pm-report rules (Codex has no output styles). Rendered, never hand-copied; the drift probe compares it.

### 3. Agent types

- The installer generates `~/.codex/agents/<name>.toml` from `agents/*.md` and the installed language plugins'
  `agents/*.md`: `name`, `description`, body → `developer_instructions`, `model` and `effort` mapped by a model table.
- The model table (Claude rung → Codex model) is a user decision (see open questions). Tool lists cannot be expressed;
  read-only types (reviewer, Explore) rely on instructions plus the guards.

### 4. Skills

- Already delivered. Each user-only skill (`sync-template`, `sprint`, `jev`, `commit`, `contribute-upstream`,
  `retro-review`) gets `agents/openai.yaml` with `allow_implicit_invocation: false`, so Codex never starts them on its
  own. Codex users start them with `$name`.

### 5. Tool servers (MCP)

- Our plugins ship `.mcp.json`; Codex's plugin format names `mcp.json`. Measure whether Codex loads `.mcp.json` from a
  Claude-format plugin. If not, ship the server definition once and have the installer register it with
  `codex mcp add` — generated from the same file, never hand-written.

### 6. Installer and drift probe

- `install-user-level-linux.sh --codex` (and the PowerShell installer later): `codex plugin marketplace add`, the same
  plugin set as for Claude, the MCP servers with their `disabled_tools`, the sandbox roots, `~/.codex/AGENTS.md`, the
  agent TOMLs. Backups first, as for `~/.claude`. Never touches Codex's login.
- Prints the one-time root command for hook trust (User decision 1) when the machine policy is not yet in place.
- `verify-user-level-drift.sh` gains a Codex section, run only when `codex` is installed: plugin versions,
  `AGENTS.md` rendered equal, agent TOMLs equal, and hooks **trusted** (if Codex can report it; otherwise a printed
  reminder). Untrusted hooks = drift, because an untrusted guard does not run.

### 7. Tests

- `test-hooks.sh`: every guard that applies to Codex gets Codex-shaped fixtures (`Bash` as measured; `apply_patch`
  with add/update/delete/move and an unreadable patch; `spawn_agent` once its fields are measured), asserting the same
  verdict as the Claude fixture. A missing Codex fixture for an applicable guard fails a consistency check.
- A live smoke test (one `codex exec` per release, user's go, throwaway folder) proves the installed plugin's hooks
  block a marked command.

### 8. Permissions

- Claude's `permissions` and `autoMode` do not carry over. The hard rules are the hooks above, plus the MCP
  `disabled_tools` (see Calls). The sandbox is set by the installer as in User decision 2; the approval mode stays the
  user's choice.

## Calls made after the builder check (author's calls; the user may overrule)

- **MCP write tools.** Claude blocks the git-tools write tools (`git_push`, `git_commit`, `git_reset`, `git_rebase`,
  `git_revert`) by `permissions.deny`, which Codex never reads. The installer registers the toolkit's MCP servers in
  Codex itself, under the **same server names** as in Claude, with those tools in the server's `disabled_tools`. The
  merge gate's matchers then see the same `mcp__<server>__<tool>` names. The drift probe checks the server names and
  the disabled list. No change on the Claude side.
- **Delegation.** "Works the same way" means the Codex main session is held to the delegation rule like a Claude main
  session. The builder measures Codex's sub-agent marker in the hook payload; if none exists, the plan stops and
  reports it rather than ship a guard that does nothing or locks Codex out.
- **Instructions in every project.** The fallback file name does not apply where a project already has an `AGENTS.md`
  (this repo has one), and Codex ignores the `@.claude/project-instructions.md` import. So the project instructions
  reach Codex through the cct plugin's SessionStart hook instead: under Codex it adds `CLAUDE.md` and
  `.claude/project-instructions.md` as session context. Same files, no copy, no per-project change. The fallback-file
  setting is dropped. The builder measures that Codex shows SessionStart context to the model.
- **Claude and Codex side by side.** The existing rules for parallel sessions apply unchanged: one worktree per
  session, the gate is machine-wide and announced. No cross-agent lock in this release.

## User decisions (2026-12-19)

1. **Hook trust: one-time root setup.** Once per machine the user runs one root command (sudo is the user's job; the
   installer prints it) that makes the toolkit's hooks trusted by machine policy (Codex's managed hooks, e.g.
   `/etc/codex/` or `requirements.toml`), so no `/hooks` review per update. The builder first measures, in a throwaway
   run, that this trusts the plugin's hooks **without registering them twice** and that it keeps working across a
   plugin version bump. If it cannot, the plan stops and reports before building around it. Windows: the equivalent
   machine-policy location, measured the same way.
2. **Sandbox: the toolkit opens exactly what the workflow needs.** The installer sets Codex's sandbox to
   workspace-write with writable roots for the repo's git directory (commits, `<common git dir>/gate/`),
   `~/git/.worktrees/` (PC: `G:/git/.worktrees/`), and the hook marker folder `${TMPDIR:-/tmp}/cct-<uid>`. Nothing
   else. §8's "sets none" is replaced by this. The builder measures which exact roots are needed.
3. **Model table** (one file, the generator's only source):
   | Rung | Codex model | Effort |
   |---|---|---|
   | haiku (lookups) | gpt-6-luna | default |
   | sonnet (coding) | gpt-6.2-sol | default |
   | opus (reviews, architecture) | gpt-6.3-astra | medium |
   | fable (top step) | gpt-6.3-astra | high |
4. **Windows in the same release.** The PowerShell installer gets the same `--codex` part; the PC helper session runs
   the Windows measurements and the suite (PC heavy jobs need the motorsport all-clear and the user's go there). First
   measurement on the PC: whether Codex on Windows runs the plugin's bash hook commands at all (Git Bash). If not, the
   PC part stops and is reported before anything is built around it.

## Left to the builder

- Measuring the open Codex facts above (spawn_agent fields, `.mcp.json` loading, SubagentStop payload, `agent_id`
  equivalent, hook trust reporting) in throwaway runs, before the plan is fixed.
- The patch-path parser and the normaliser layout in `hooks/lib/`.
- Release packaging (likely one minor release; KISS: if the measurements show a guard is costly to port, name it as a
  gap rather than build around it).
