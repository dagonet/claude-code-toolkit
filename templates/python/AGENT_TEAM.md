# Claude Code Agent Team Setup

## Version

v2.0

> Rationale: toolkit `docs/design-rationale.md#agent_teammd`

---

## How to Use This Document

Load on demand, not as a read-through (`CLAUDE.md` -> *Session Bootstrap*). `PROJECT_CONTEXT.md` defines the tech stack, commands, and **task source mode** — read that first, then look up your mode in the **Mode Behavior Table** below.

---

## Session Initialization

1. **Auto-assume PO role** — every session starts with the PO active.
2. **Validate PROJECT_CONTEXT.md** — surface gaps to the user before proceeding; if it doesn't exist, create it from the template `setup-project` ships.
3. **Load context** — read MEMORY.md and the current task source to see where the project left off.

---

## CRITICAL: Sub-Agent Tool Limitations

**A sub-agent only has the tools its `tools:` frontmatter lists**. Git needs `Bash`; GitHub writes need the matching `mcp__MCP_DOCKER__*` tool. **The agent file is the source of truth (`cct:<name>` = the cct plugin's `agents/<name>.md`; a project's own agents live in `.claude/agents/`) — read the target agent's `tools:` line before putting an operation in its spawn prompt.**

### Agents that can do their own git + GitHub I/O:
`cct:coder`/`<lang>-tools:<lang>-coder` if installed (`Bash` + PR tools); `cct:code-reviewer` (`Bash`, review-write); `cct:tester` (`Bash`, issue-comment).

### Agents without `Bash`:
`cct:architect` — cannot commit, push, create PRs, merge, or post comments.

### The rule that covers every tool, not just `Bash`
`cct:Explore`/`cct:code-reviewer` hold neither `Edit` nor `Write`. `cct:Explore`/`cct:architect`/`cct:ops` hold no GitHub MCP tool. `isolation: worktree` agents (`cct:coder`/language coders) cannot reach the main checkout for a sync.

**PO responsibility:** if an agent lacks a needed tool, it returns the work product and the PO performs the git/GitHub I/O.

---

## Roles

### Product Owner (PO)

- Primary interface with the human stakeholder; maintains/prioritizes the backlog (see `## Backlog`). Spawns the **Architect** for new features; reviews/publishes specs; plans sprints; monitors progress, handles escalations; writes a session summary after each sprint.
- **T1 delegated fixes** (see Tiered Sprint Model) — brief inline, no plan file needed. **The PO NEVER edits code, at any tier.** Write surface: `docs/plans/`, `PROJECT_STATE.md`, `PROJECT_CONTEXT.md`, `.claude/`, `AGENT_TEAM.md` — enforced by the cct plugin's `enforce-delegation` hook.
- **Never reviews code inline** — `cct:code-reviewer` is spawned T2+; T1 relies on the coder's gate run (an agent merge needs a review).
- **Read discipline**: Read/Grep only for targeted verification (1-2 files) and orchestration files; open-ended exploration goes to **`cct:Explore`** (see Model & Effort Policy).
- **Never runs builds or tests** — coders gate, tester verifies, `cct:ops` handles env/tool work; PO verifies via the gate artifact.
- Finishes items after merge; does **NOT** block the merge pipeline.
- **Open Brain context mediation**: search before spawning, include findings, capture insights after (*Open Brain Context for Agents*).
- **Keep `PROJECT_STATE.md` → `## Now` current** in every mode: goal, current step, next step, ≤ 1 KB; update it when the step changes. The plugin's `now-brief` hook re-shows it after compaction.

## Model & Effort Policy

- Orchestrator = session model via `/model`: `fable` for T3/T4, `opus` for T1/T2. Workers run `sonnet`; `cct:architect`/`cct:code-reviewer` run `opus` at `effort: xhigh`; `cct:Explore` runs `haiku` at `effort: low`.
- Session effort is deliberately **unset**; raise it per role via the agent file's `effort:`, or `/effort` for one session. Typed agents own their `model`; a spawn of a type without one (general-purpose, built-ins) that names no `model` is refused by the plugin's `model-floor` hook, which names the project default: pass `model` on every such spawn.
- Aliases only, never a pinned `claude-*` id.
- Model choice follows the user-level ladder: cheap first, one step up on failure; reviewers and the architect never below `opus`.
- Wrong answer despite full context -> bigger model. Skipped files/steps -> raise `effort`.

## Workstream Model

An **independent pipeline** per task: `Developer -> Code Reviewer -> Tester -> merge`. No shared reviewer or tester.

## Mode Behavior Table

**Task source** in `PROJECT_CONTEXT.md` picks the column. Item states: `## Backlog`.

| Action | `github-issues` | `plan-files`, `open-brain` |
|--------|-----------------|----------------------------|
| **Task definition** | GitHub Issue with acceptance criteria | `docs/plans/sprint-N-*.md` with task sections |
| **RE output** | Issue markdown for PO to post | Plan file markdown for PO to save |
| **Architect guidance** | Comment on the GitHub Issue | Inline `## Architect Guidance` section in plan file |
| **Dev discovers task** | Dev reads issue via `mcp__MCP_DOCKER__issue_read` | PO inlines task AC + files in dev prompt |
| **Branch naming** | `feature/issue-{number}` or `bugfix/issue-{number}` | PO specifies per task (e.g. `feature/calendar-tz-fix`) |
| **Worktree naming** | `{base}/{project}-issue-{number}/` | `{base}/{project}-{branch-name}/` |
| **Commit convention** | `issue-{number}: {description}` | `feat:`/`fix:`/`chore:`/`test:`/`docs:` prefixes |

In every mode: review findings go in a PR review, test findings in a PR comment, and `PROJECT_STATE.md` `## Current Sprint` lists the sprint's items and PRs.

**Files that are not code** go into the data folder (`cct-data`), with a row in its `INDEX.md`; short-lived ones into its `tmp/`.

---

## Backlog

One backlog per project, in the place **Task source** names:

| | `open-brain` | `github-issues` | `plan-files` |
|---|---|---|---|
| open | `open` | open | a line |
| in progress | `in_progress` | label `in progress` | `[in progress]` |
| waiting | `blocked` | label `waiting` | `[waiting]` |
| done | `done` | closed, completed | under `### Done` |
| dropped | `cancelled` | closed, not planned | under `### Done`, `[dropped]` |
| priority | field | label `priority:1` to `5` | `[p1]` to `[p5]` |
| name | `T-12` | `#12` | `B-12` |

- `plan-files`: `PROJECT_STATE.md` `## Backlog` has `### Untriaged`, `### Ranked` and `### Done` (last 20).
- A line: `- B-<n> [p2] [in progress] [YYYY-MM-DD] <title>`. Tags are optional; the date is the last change; numbers are never reused.
- A `### Ranked` line without `[p…]` counts as prioritised: its place is its rank.
- `github-issues`: the PO creates a missing label when an item first needs it.
- `open-brain`: the PO creates items with the MCP tool `task_create`, `project` = `**Backlog project**`; `brain task set T-12` changes one.

**Priority:**

- **1:** blocks the goal now, or is urgent whatever the goal (data loss, a security hole)
- **2:** the next step towards the goal
- **3:** supports the goal
- **4:** nice to have
- **5:** parked

Use:

- Next is the open item with the highest priority; equal ones by age, in the file by position. 4 and 5 only when the user asks.
- An item with priority 1 to 3 says in one line how it helps the goal.
- A new finding or tech debt becomes a new item at once: priority 4, unless it brings the goal closer or is urgent.
- In a public project, an outsider's item gets a priority only from the user.

**Goal:**

- The user sets it with `/goal`. Store it as one item with priority 1. It is never the next item; sorting and counting skip it.
- Title: `Goal: <short title>`, worded by you, one line, at most 80 characters; on GitHub also the label `goal`.
- The user's full text goes, unchanged, into the item's body; in `plan-files` into one indented line under it, `Text: ...`, line breaks as spaces.
- New goal: its session closes the old goal item as dropped, whoever made it, adds the items the goal needs, sorts the open ones, then writes how they help.
- Goal reached: the session that gets there closes the goal item as done with the evidence, reports, suggests what is next, stops.
- No goal: ask.

**Staying right:**

- Before picking the next task, groom the backlog: close finished items, rank every untriaged item, re-check the top three. Untriaged = open without a priority.
- Fix what the session-start backlog line reports.
- An item exists before its work starts; its state changes in the same turn as the work.
- Done needs evidence: a merge, a test result or a live result.
- Close only your session's items (exceptions: see Goal); for another session's item, send it the evidence.
- The user reports a merge made on the website: check it, finish the item, run `cct-clean --do`.
- The place cannot be reached: work continues, merges by agents wait.

**Pull requests:**

- One item = one pull request: split a larger item when you rank it.
- `github-issues`: `Closes #N` in the PR body.
- `plan-files`: the PR moves the item into `### Done`.
- `open-brain`: a commit trailer `Item: T-12`. An agent's merge sets it `done`; else set it yourself.
- No item (T1 and template sync only; counted): `Item: none`, as a PR-body line for `github-issues`, else in the commit's last trailer block.
- Grooming lands on the trunk before any helper starts (`plan-files`): a PR that touches only `PROJECT_STATE.md` needs no item.

---

## Tiered Sprint Model

The PO selects the tier by complexity:

| Tier | Criteria | Agents | Testing Discipline |
|------|----------|--------|--------------------|
| **T1 Trivial** | < 10 lines, style/config, no logic | 1 coder (solo) | No new tests. Coder runs the gate before merging. |
| **T2 Simple** | 1-2 files, < 50 lines, clear root cause | coder + code-reviewer | Tests if logic changed. Coder runs the gate; reviewer approves. |
| **T3 Standard** | Multi-file, < 200 lines, needs tests | Dev + reviewer + tester | **TDD required.** Failing tests first. |
| **T4 Complex** | Architectural, > 200 lines, new entities | Architect + dev + reviewer + tester, or **"use a workflow"** if too big for one pass | **Full BDD/TDD.** Scenarios from AC, failing tests first, architect reviews test strategy. |

### Tier Selection Guidelines

- **Lowest defensible tier wins**; justify escalation, not restraint. The tier table is a **cap**, not a menu.
- **Single file/symbol => T1.** Question-shaped turns spawn at most one `cct:Explore`/`cct:ops`, never a team. Never spawn `cct:Explore` on an already-named file — hand the dev the path.
- **Same-file rule**: 2+ fixes touching one file go to a **single dev agent**, regardless of tier.
- **Style/config-only**: T1 unless it affects data binding or behavior. Known-root-cause bug fix: T2 single-file, T3 multi-file/needs tests. New features/refactors: T3 minimum, T4 if architectural.
- **Tester**: T3 runs existing tests + log checks, no new cases; T4 full verification incl. new cases; T1-T2 skip it — the coder's gate run covers it.
- **Visual verification, capture by agent, judgment by PO**: coder/tester captures screenshots; PO reviews and never launches the app itself.

### Tiered Definition of Done

Every tier: existing tests pass, build clean and formatted, no `TODO`/`FIXME`/`HACK` in changed files, post-rebase verification, PR squash-merged, worktree cleaned up, item finished (`## Backlog`).

| Checkpoint | T1 | T2 | T3 | T4 |
|---|---|---|---|---|
| Acceptance criteria verified by | PO | PO | Tester | Tester |
| New tests for changed logic | — | if logic changed | Yes | Yes |
| Code reviewer approved | agent merge only | Yes | Yes | Yes |
| BDD scenarios / architect guidance followed | — | — | — | Yes |
| Plan challenged | — | — | Yes | Yes |

### Lean Dev Prompt Templates

Both templates carry the five *Task Brief Upfront* headings — an issue link or a plan path
is a reference, never a substitute for the brief.

**github-issues mode (T2-T3):**

```
Task #{n}: issue #{issue}. Worktree: {path}, branch: feature/issue-{issue}.
Item: {B-<n> | #N | open-brain id | none}

## Goal
{1-2 sentences}

## Constraints
{what must not change; platform/style rules}

## Acceptance Criteria
- [ ] {criterion 1}

## Files in scope
- {file} — {what to change}   (out of scope: {paths})

## Definition of done
{tests to pass} + `cct-gate` green (it gates the current directory, or the work tree given: `cct-gate <absolute worktree path>`), then PR.

Context: the GitHub issue. Workflow: implement -> commit -> gate -> push -> create PR (`--body-file`, with `Closes #N` and, if no document changed, `Docs: none, <reason>`) -> report the PR URL.
```

**plan-files and open-brain (T2-T3):** same shape, but the Task line is `Task: {title}. Worktree: {path}, branch: {branch}.` Add `Architect guidance: {summary or "none"}` and `Context: {plan_file_path}`. Finish the item as `## Backlog` says.

---

## Parallel Development via Git Worktrees

### Setup

Prefer `isolation: worktree` in the agent's frontmatter (or on the Agent call) and let Claude Code create/attach the worktree — the PO does not run `git worktree add` by hand.

Fallback only (a developer agent creating its own):

```
git worktree add {worktree_base}/{project}-issue-{number} -b feature/issue-{number} main   # github-issues
git worktree add {worktree_base}/{project}-{branch-name} -b {branch-name} main             # other modes
```

See `PROJECT_CONTEXT.md` for the worktree base path.

### Rules

- Each developer works **only** in its assigned worktree.
- Max parallel workstreams: `PROJECT_CONTEXT.md`. Architect **must** flag scope conflicts before parallel work begins.
- `isolation: worktree` cuts from **`origin/main`**, not local `main` or the session branch — a worktree coder lags until an unlanded session PR lands. PO check: `git rev-list --count <base>..<session-branch>` = 0, and `git cat-file -e <base>:<path>` succeeds for every file the brief names. Untracked files are never in the worktree — hand the coder an absolute path.
- A coder with `isolation: worktree` works where the harness puts it (`<repo>/.claude/worktrees/agent-<id>`), not in a folder the brief names. That worktree holds the coder's branch until it is removed: remove the worktree before checking that branch out elsewhere. The harness removes an unchanged one itself.

**Inside an isolated worktree, the harness refuses only git aimed outside it** (since Claude Code 2.1.345). An agent therefore:
- never points `git -C` or `cd` at the shared checkout;
- creates another worktree from its own worktree, `git worktree add <abs path> -b <branch>`, not via `-C`; to gate a worktree, pass its path to `cct-gate`.

**Background jobs outlive the agent that spawned them.** Clean up in the agent's OWN final turn, or hand it to a NAMED successor. If the kill is denied, report the pid and command line; never assume the job stopped.

---

## Merge Protocol

With merge consent (the user types `/cct:merges on`), the developer merges after review and test. Without it, or on an always-ask path, the user merges.

### Steps

```
1. Pull latest main into the worktree (`git pull --rebase origin main`).
2. Conflicts: resolve (prefer both changes), reformat, rebuild+retest (0 errors,
   0 new failures), commit the resolution, force-push. >10 files or >100 lines:
   message the PO to (a) guide, (b) defer, or (c) re-spawn architect.
3. Open the PR (at most 200 words): change a document, or add `Docs: none, <reason>` to its text.
   Check CI with gh_workflow_list; fix failures.
4. Gate the rebased head: `cct-gate` (or `cct-gate <absolute worktree path>`); its
   artifact (< 60 min) is the ONLY accepted green. `cct:code-reviewer` must have approved this
   change (T1 too).
5. Squash-merge with `merge_pull_request` (GitHub MCP; `expectedHeadSha` = the gated commit)
   from the PR's checkout, all pushed; verify. Never `gh` or auto-merge.
6. Delete the remote branch, notify the PO. When the coder has ended, the PO runs
   `cct-clean --do` in the main checkout.
```

### Merge Ordering

**First-ready, first-merge**.

---

## Workflow

### Task Brief Upfront

Every spawn states: **Goal** (1-2 sentences), **Constraints**, **Acceptance criteria**, **Files in scope** (in and explicitly out), **Definition of done** (tests + `cct-gate`).

**Agent budget:** one agent has about 120 tool calls. Split a large docs restructure into tasks of at most ~80 tool calls each, one file group per task.

**Plan files are optional** — write one in `docs/plans/` when work spans sessions or several workstreams need a shared reference.

T3 and T4: the plan is challenged (`challenge` skill) before coding starts; at T4 the architect runs it as part of its design review.

---

## Rules

1. **No direct pushes to main** — everything through PRs, including T1.
2. **One task per developer, one worktree**, within the workstream limit (Git Worktrees → Rules).
3. **Architect reviews BEFORE development** (T4).
4. **Developers own the merge (if consented) and its order** — wait for the PO's go-ahead. Template syncs are PO-run.
5. **Max 3 fix cycles per task** — then Escalation Protocol applies.
6. **Workstream agents are ephemeral** — shut down after their phase.
7. **Permission propagation** — requested once at sprint start; agents spawned with `mode: bypassPermissions`.
8. **Mode consistency** — see Mode Behavior Table; T1/T2 hotfixes may bypass mode formalities but still run the gate.

---

## Escalation Protocol

- **Developer stuck** (>3 fix cycles): PO selects (a) scope reduction — simplify and restart, (b) architect re-design — re-spawn with failure context, or (c) human escalation — task, what was tried, failure, recommended next steps.
- **Tester can't verify**: reports why; PO routes to a developer.
- **Scope conflict mid-sprint**: PO pauses workstreams, re-spawns architect.
- **Any agent stuck after escalation**: PO notifies the human.
- **Missing/empty report** (runbook):
  1. A **foreground** Agent call cannot stall — final message or error; an error is a failed dispatch, re-dispatch it.
  2. A **background** agent reports via the completion notification. Check once (or `ListAgents`); past budget with no completion, treat as failed.
  3. Verify actual state via `git log`/`git status`/`list_pull_requests` — never trust the agent's last claim.
  4. Count it as one strike toward the 3-cycle escalation, re-dispatch with a TIGHTER brief. **Never self-perform the failed agent's work.**
  5. **Dead-coder merge handoff**: a pushed branch with an open PR gets a FRESH coder (PR URL, branch, worktree path) to rebase, re-gate, and merge or hand to the user — the PO never merges by hand.
  6. **Report agents**: their report IS the deliverable — none means a failed run, re-dispatch citing the mandate. The plugin's `enforce-agent-contract` hook catches coder/reviewer cases mechanically.
  7. If `cct-learning` is installed, its `retro-ledger` hook records repeated failures and replays them at session start — fix the cause, not the symptom.

---

## Skills on demand

[superpowers](https://github.com/anthropics/claude-plugins-official/tree/main/superpowers) handles implementation mechanics; this file owns the quality gates. Each agent opens skills from its definition's `## Skills` table; the PO injects no skills block.

To require a skill for one task, write it under **Constraints** (T3/T4: "TDD (`superpowers:test-driven-development`): failing test first"). PO reference only: `using-git-worktrees`, `finishing-a-development-branch`, `dispatching-parallel-agents`, `subagent-driven-development`.

---

## Open Brain Context for Agents

Spawned agents cannot access Open Brain directly — the PO searches for relevant context and includes it in spawn prompts, then captures durable insights after the agent returns.

### Before Spawning

| Agent Type | Search Query |
|---|---|
| Architect | architecture/tech-debt/feature/scope for the component |
| Code Reviewer | bug pattern / review history for the component |
| Coder | implementation notes / pitfalls for the component |
| Tester | failure mode / regression / edge case / test pattern for the feature |

### After Agent Returns

Capture durable insights, not routine results ("no issues found", "all tests pass"): decisions with rationale, rejected alternatives, tech debt found, non-trivial bug patterns, non-obvious implementation calls, bugs with root cause.

---

<!-- PROJECT-CUSTOM:BEGIN — sync-template preserves everything between these markers -->
<!-- Project-specific rules, routing blocks, and extensions go here. -->
<!-- PROJECT-CUSTOM:END -->
