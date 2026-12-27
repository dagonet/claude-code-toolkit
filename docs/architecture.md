# Architecture

[Back to README](../README.md)

This page explains what the toolkit consists of, how a tool call passes its hooks, and where things live. It describes today. How it got here is in [`history.md`](history.md) and the [CHANGELOG](../CHANGELOG.md).

The toolkit ships no application code. It ships two things:

- **The plugin `cct`:** agents, skills, hooks and a report style for every Claude Code session on a machine.
- **Project templates:** instruction and settings files that a setup script copies into a project.

## The parts

```mermaid
flowchart LR
  U["User files<br/>~/.claude"] --> S(["Claude session"])
  P["Plugin cct"] --> S
  O["Optional plugins"] --> S
  J["Project files"] --> S
  T["templates/"] -->|"setup, sync"| J
```

| Part | Holds | Changed by |
|---|---|---|
| User files | `CLAUDE.md` and `settings.json` in `~/.claude` | the user; the source is `user-level-reference/` |
| Plugin `cct` | `agents/`, `skills/`, `hooks/`, `output-styles/`, `bin/` | a plugin update |
| Optional plugins | extra hooks, skills, language coders, MCP servers | the user installs them by name |
| Project files | see the next table | setup once, then `/cct:sync-template` |

- For settings and other items with the same name, the project wins over the user level.
- Plugin agents have a prefix: `cct:coder`. A project's own agent stands beside them and never replaces one.

### Files in a project

| File | Purpose | Owner |
|---|---|---|
| `CLAUDE.md` | How the session works. Its last line imports the next file | template |
| `.claude/project-instructions.md` | The project's own instructions | project |
| `AGENT_TEAM.md` | Roles, tiers, merge steps. Read on demand | template |
| `PROJECT_CONTEXT.md` | Commands, paths, and the keys that hooks read, such as `**Gate**` | project |
| `PROJECT_STATE.md` | Goal, current step and, in one mode, the backlog | project |
| `VERIFICATION_PLAYBOOK.md` | How to prove that work is done. Read on demand | project |
| `.claude/rules/*.md` | Language rules, loaded when a matching file is touched | template |
| `.claude/rules/project.md` | The project's own rules, always loaded | project |
| `.claude/settings.json` | Permissions and the plugin-off guard | template |
| `hooks/` | Only `git-pre-push.sh` and two libraries. All other hooks run from the plugin | template |

"Template" files are updated by a sync, "project" files are filled once and then left alone. The exact list is `templates/ownership.json`; how a sync works is in [`template-sync.md`](template-sync.md).

`AGENT_TEAM.md` and `.claude/settings.json` are byte-identical in all six variants. The [variants](templates.md) differ in `CLAUDE.md`, `PROJECT_CONTEXT.md`, the language rules, formatter files and `gitignore`.

## The plugins

```mermaid
flowchart LR
  M["Marketplace<br/>dagonet"] --> C["cct<br/>the core"]
  M --> W["Work habits:<br/>cct-guards, cct-learning,<br/>cct-helpers, cct-jev"]
  M --> L["Languages:<br/>dotnet-, python-,<br/>rust-, java-tools"]
  M --> V["MCP servers:<br/>git-, github-,<br/>ollama-tools"]
```

`cct` is the core: six agents, four skills, the report style and every hook that keeps a project safe. Nothing else is installed by default. Texts that mention an optional part say "if it is installed". Install lines are in the [README](../README.md#optional-plugins).

| Plugin | What it adds |
|---|---|
| `cct-guards` | Limits for file reads, command output and tool calls; a build after an edit |
| `cct-learning` | A list of agent failures, shown at session start; the skill `retro-review` |
| `cct-helpers` | The skills `commit`, `contribute-upstream`, `karpathy-guidelines`, `mcp-usage` |
| `cct-jev` | Model choice by an outside service; the skill `jev` |
| `dotnet-tools`, `python-tools`, `rust-tools` | A language coder and its MCP server |
| `java-tools` | A language coder |
| `git-tools`, `github-tools`, `ollama-tools` | An MCP server |

- The root of this repository is the root of `cct`. The others live in `plugins/<name>/`.
- A plugin can use only its own files. So some hook libraries exist in several plugins; a consistency check keeps the copies equal.
- All plugins carry the version in `VERSION`.

## One tool call

```mermaid
flowchart LR
  C["Claude wants<br/>to use a tool"] --> H{"Hooks for<br/>this tool"}
  H -->|"one refuses"| X["Refused:<br/>Claude reads why"]
  H -->|"none refuses"| P{"Permission<br/>rules"}
  P -->|"denied"| X
  P -->|"allowed"| T["Tool runs"]
  T --> A["Hooks after<br/>the call"]
  A --> R["Claude reads<br/>the result"]
```

1. Claude Code hands the call to every hook that is registered for this tool. One refusal is enough.
2. For a shell command there is one entry, `hooks/dispatch.sh`. It runs the guards one after the other in one process and stops at the first refusal. Its tables are the list of guards; the reasons are in the [design](plans/2026-11-01-v6.0-hook-dispatcher-design.md).
3. All other `cct` hooks start through `hooks/run-hook.sh`, apart from the session marker.
4. Hooks after the call cannot undo it. They shorten output or add a note.

### Where a hook acts

- **In every repository:** `no-push-main`, `deny-secret-reads`, `deny-hang-shapes`, `model-floor`, `merge-consent`, `verify-hooks`, `bash-output-guard`, the session markers, and the hooks for Codex and Jev when those are in use.
- **Only in a toolkit project,** one with `.claude/template-manifest.json`: all others.
- **The toolkit's own repository** has no such file. It registers these hooks in its `.claude/settings.json`; consistency check 92 names the ones left out, with the reason.
- A plugin hook steps aside when the project or the user still registers its own copy, so that none runs twice.

### When a hook itself is broken

| Hooks | A missing script |
|---|---|
| The safety hooks: `no-push-main`, `deny-secret-reads`, `pre-commit-test`, `gate-before-merge`, `backlog-item-check`, `deny-claude-md-writes` | refuses the call |
| `enforce-delegation`, `read-size-gate`, `agent-budget-warn` | warns and lets the call pass |
| All others | lets the call pass silently |

Where a hook acts and what a missing script does is set in `hooks/lib/hook-class.sh`, one file per plugin. If the plugin's files are missing, shell commands, reads, edits and the guarded GitHub tools are refused.

A sound hook judges the arguments of the call, not a state that the call can change first. `git checkout main && git push` is why: before the call the branch is still another one. More in [`verification.md`](verification.md).

### Switches

- **`.claude/git-guard-off`** in the current folder opens the git guards and `deny-hang-shapes` for one repair. It never opens the merge of a pull request, and `git-pre-push` ignores it. Delete it afterwards.
- **`.claude/delegation-off`** lets the main session edit and build.
- **`.claude/liveness-off`** switches off the tool-call budget of agents (`cct-guards`).

## Hooks

One row per hook. The comment at the top of each script has the details; the scripts are in `hooks/`, or in the `hooks/` folder of the plugin named.

### Before a tool call

| On | Hook | What it does | What it refuses |
|---|---|---|---|
| every tool | plugin-off guard, inline in the project's `settings.json` | Checks that `cct` is loaded in this session | every call without the plugin |
| shell; MCP tools that write files on GitHub | `no-push-main` | Protects `main`, `master` or the branches in `**Protected branches**` | a push or write to them, also when the branch cannot be told |
| `Read`, Bash | `deny-secret-reads` | Protects secret files | reading `.env` and `.env.*`; examples such as `.env.example` pass |
| shell; MCP merge tools | `gate-before-merge` | Asks for a passed `**Gate**` on this commit or the same content. A pass holds 60 minutes, or a day when content and tools are unchanged | a merge without it, and every merge started on a protected branch. Without a `**Gate**` line it does nothing |
| shell; `mcp__MCP_DOCKER__create_pull_request`; any server's `merge_pull_request` and the auto-merge tools | `backlog-item-check` | Asks for a backlog item, and for a changed document or a reason; for a merge also for the user's consent, a review and the newest trunk | a pull request without an item or a docs answer; a merge that lacks one of them; every merge through `gh` |
| shell | `pre-commit-test` | Runs `**Test**` before a commit | a commit with red tests, or over the time limit (540 s, `**Test timeout**`) |
| Bash | `deny-hang-shapes` | Prevents commands that stall a session | a heredoc into a file, a polling loop, a leading `cd` before two or more commands |
| editing tools, Bash | `enforce-delegation` | Keeps the main session planning; agents pass | code edits, builds and test runs by the main session |
| editing tools | `deny-claude-md-writes` | Protects the `CLAUDE.md` that the template owns | an edit to it; names the file to use instead |
| `Agent` | `model-floor` | Makes every agent start name a model | a start without one, when the agent type has none either |
| `Agent` | `jev-route` (`cct-jev`) | Picks a model and an effort, when Jev is on | nothing |
| `Read` | `read-size-gate` (`cct-guards`) | Cuts a long read to 500 lines and names the next offset | nothing |
| every tool, agents only | `agent-budget-warn` (`cct-guards`) | Counts an agent's calls, messages excepted, and warns at 60 | call 120, 180, 240 and so on, one call each time |

"Shell" means Bash and PowerShell. The guards run in this order:

- **Bash:** `no-push-main`, `deny-secret-reads`, `gate-before-merge`, `backlog-item-check`, `pre-commit-test`, `deny-hang-shapes`, `enforce-delegation`.
- **PowerShell:** `no-push-main`, `gate-before-merge`, `backlog-item-check`, `pre-commit-test`.

Further notes:

- **What counts as a merge or a push** is in the [table of commands](verification.md#merge-and-pull-on-a-protected-branch) and at the top of `gate-before-merge.sh`.
- **What each refusal of a pull request means** is under [Refusals of the item check](verification.md#refusals-of-the-item-check) and [Merge consent](verification.md#merge-consent-v740).
- **What the main session may edit:** `docs/plans/`, `PROJECT_STATE.md`, `PROJECT_CONTEXT.md`, `AGENT_TEAM.md`, `.claude/`, `CLAUDE.local.md`, anything outside the repository, and the paths in `**PO write surface**`.
- `deny-claude-md-writes` covers the editing tools only. A shell command can still write the file; the next sync undoes it.

### After a tool call

| On | Hook | What it does |
|---|---|---|
| `Agent` | `agent-result-notes` | After a failed coder names the next stronger model. Asks to file a reviewer's follow-ups |
| MCP merge tools | `backlog-finish` | Sets the merged open-brain items to done |
| Bash, PowerShell | `bash-output-guard` (`cct-guards`) | Shortens output over 12,000 characters and saves the full text in `$TMPDIR/claude-bash-out-<user id>/`. Nothing deletes these files, and they can hold private output |
| `Edit`, `Write` | `post-edit-build` (`cct-guards`) | Runs `**Post-edit build**` and shows the end of its output |

These refuse nothing.

### Around a session and a prompt

| On | Hook | What it does | What it refuses |
|---|---|---|---|
| session start and end | `cct-session` | Writes and removes the marker that the plugin-off guard looks for | nothing |
| session start | `verify-hooks` | Reports registered hooks that are missing or broken | nothing |
| session start | `backlog-brief` | Shows [one line](verification.md#the-session-line) about goal and backlog | nothing |
| session start | `order-brief` | Shows a line for [leftovers](verification.md#cct-clean-v760) (finished branches or worktrees, old untracked files), and one for [data](verification.md#cct-data-v770) without a row or past its date | nothing |
| session start after a compaction | `now-brief` | Shows `## Now` from `PROJECT_STATE.md` again | nothing |
| session start, Codex only | `codex-context` | Prints the project's instruction files, which Codex does not read | nothing |
| session start | `retro-brief` (`cct-learning`) | Shows the last ten agent failures | nothing |
| session start | `jev-notice` (`cct-jev`) | Says that Jev is on | nothing |
| session start and end | `cct-jev-session` (`cct-jev`) | Writes and removes a marker, so that `model-floor` knows Jev is there | nothing |
| a typed `/goal` | `goal-note` | Asks the agent to record the goal and sort the backlog by it | nothing |
| a typed `/cct:merges` | `merge-consent` | Turns agent merges on or off, without a model call | `on` outside an attended terminal |
| end of an agent | `enforce-agent-contract` | Tells the main session what comes next; stores a reviewer's verdict | a coder without its report, or a reviewer with neither findings nor the word `clean`; once |
| end of an agent | `retro-ledger` (`cct-learning`) | Records failed tool calls in the project's `retro.md` | nothing |

### Outside the plugin's registrations

| On | Hook | What it does | What it refuses |
|---|---|---|---|
| every `git push` in a clone | `git-pre-push` | The same protected branches for every way to push: terminal, script or editor. Setup installs it | a push to them; `--no-verify` skips it |
| the events of OpenAI Codex | `codex-launch.py` | Runs the plugins' own registrations and translates their answers | what they refuse |

Which hooks work under Codex, and which do not yet, is listed in `scripts/lib/codex-guards.txt`.

## The agent team

```mermaid
flowchart LR
  U(["User"]) --> L["Main session<br/>plans, hands out work"]
  L --> C["Coder<br/>own worktree, gate"]
  C --> R["Reviewer"]
  R -->|"findings"| C
  R -->|"approved"| T["Tester"]
  T --> M["Merge"]
  M --> L
```

The main session acts as product owner. It plans and decides; agents write, test, build and search. The rules are in `AGENT_TEAM.md`.

| Tier | Scope | Agents at most |
|---|---|---|
| T1 trivial | under 10 lines, settings or style | one coder |
| T2 simple | 1 or 2 files, under 50 lines | coder, reviewer |
| T3 standard | several files, under 200 lines | coder, reviewer, tester |
| T4 complex | architecture, over 200 lines | architect, coders, reviewer, tester |

| Agent | Model | Effort |
|---|---|---|
| `Explore` | `haiku` | `low` |
| `coder` and the language coders, `tester`, `ops` | `sonnet` | `medium` |
| `architect`, `code-reviewer` | `opus` | `xhigh` |

- The user picks the model of the main session with `/model`.
- Agent files name aliases, never a full model id.
- An agent start names a model only to go one step up after a failure. For an agent type without its own model it always names one.
- Coders work in their own git worktree.

### Where tasks live

`**Task source**` in `PROJECT_CONTEXT.md` picks one place. The [fields](templates.md#task-source-and-backlog-project) and the rest of the differences are in `AGENT_TEAM.md` under *Mode Behavior Table*.

| Value | Backlog | A pull request names its item by |
|---|---|---|
| `github-issues` | GitHub issues | `Closes #12` |
| `plan-files` | `## Backlog` in `PROJECT_STATE.md` | moving the item to `### Done` |
| `open-brain` | the open-brain task list | a commit line `Item: T-12` |

### How a session starts

1. The hooks above print their lines.
2. Claude takes the role of product owner and reads `PROJECT_CONTEXT.md`.
3. It looks up earlier notes, checks `git status` and the worktrees, and presents where things stand.
4. It acts on reported agent failures first.
5. It writes a task brief and starts an agent. Only now does it read `AGENT_TEAM.md`.

## MCP servers

The project settings allow the known MCP servers, except `python-tools`. A permission for a server that is not there has no effect. The git writes of `git-tools` (commit, push, rebase, reset, revert) are denied, because they would pass by the git guards.

### MCP Layering

A server is registered where it is needed, so that a session does not carry tools it never uses.

| Where | Servers | Loaded in |
|---|---|---|
| `~/.claude.json`, top-level `mcpServers` | `MCP_DOCKER`, `template-sync-tools`, `searxng`, `open-brain` | every session |
| `<project>/.mcp.json` | `windows-mcp`, `sqlite`, `godot-tools` | this project |
| a plugin of this marketplace | `git-tools`, `github-tools`, `ollama-tools`, `dotnet-tools`, `python-tools`, `rust-tools` | where the plugin is enabled, for the user or one clone |

- Claude Code reads no other place for a server you register yourself: not `~/.claude/.mcp.json`, not `<project>/.claude/.mcp.json`, and no `mcpServers` in a `settings.json`.
- Projects set up before 2026-07-29 have the file in the wrong place: `git mv .claude/.mcp.json .mcp.json`.
- Setup writes the project file: `windows-mcp` for `dotnet-maui` and `rust-tauri`, `sqlite` with `--sqlite-db-path`.
- Details per server: [`mcp-servers/HOWTO.md`](../mcp-servers/HOWTO.md).

## Context Budget

Every byte that loads into each session costs room for the work. So the always-loaded files are small, and everything else loads when it is needed:

- **On demand:** `AGENT_TEAM.md` and skills load when their moment comes, language rules when a matching file is touched.
- **Hooks instead of prose:** a rule that a hook enforces needs no long text.
- **Declared once:** a project's facts are keys in `PROJECT_CONTEXT.md`, and hooks read them there.
- **Capped:** consistency check 35 fails when a file outgrows its limit. Limits only go down.

### What loads

General variant, in bytes. The newest column is bold.

| | v7.4.0 | v7.5.0 | v7.6.0 | **v7.7.0** | Loaded |
|---|---:|---:|---:|---:|---|
| `CLAUDE.md` | 6,058 | 6,058 | 6,058 | **6,058** | every session |
| user-level `CLAUDE.md` | 7,852 | 7,852 | 7,852 | **7,852** | every session |
| report style `pm-report` | 2,681 | 2,681 | 2,681 | **2,829** | every session, when selected |
| `.claude/rules/project.md` | 742 | 742 | 742 | **742** | every session |
| `.claude/project-instructions.md`, as shipped | 844 | 844 | 844 | **844** | every session |
| **harness-injected at session start** | 18,177 | 18,177 | 18,177 | **18,325** | always |
| `PROJECT_CONTEXT.md` | 5,372 | 5,331 | 5,331 | **5,331** | Claude reads it at the start |
| **at the end of bootstrap** | 23,549 | 23,508 | 23,508 | **23,656** | |
| `AGENT_TEAM.md` | 20,218 | 20,477 | 20,434 | **20,460** | on demand |
| `VERIFICATION_PLAYBOOK.md` | 2,519 | 2,519 | 2,519 | **2,519** | on demand |
| skills in `cct` (with all optional plugins) | 4 (10) | 4 (10) | 4 (10) | **4 (10)** | on demand |
| agents in `cct` (with the language plugins) | 6 (10) | 6 (10) | 6 (10) | **6 (10)** | when started, in their own context |

The other variants at v7.7.0:

| | dotnet | dotnet-maui | java | python | rust-tauri |
|---|---:|---:|---:|---:|---:|
| harness-injected at session start | 18,368 | 18,367 | 18,361 | 18,367 | 18,367 |
| at the end of bootstrap | 23,878 | 24,229 | 23,859 | 23,831 | 24,048 |

What moved:

- **v7.7.0:** the report style has a length limit (+148); `AGENT_TEAM.md` says where data goes that is not for the repository.
- **v7.6.0:** only `AGENT_TEAM.md`: the docs answer and `cct-clean` came in, four explanations went out.
- **v7.5.0:** `PROJECT_CONTEXT.md` is 41 bytes smaller; `AGENT_TEAM.md` grew with the backlog rules.
- **v7.4.0:** `CLAUDE.md` names the Merge Protocol (-27); `PROJECT_CONTEXT.md` has a line for paths that always need the user (+96); one new skill, `merges`.

### How it is measured

- `wc -c` on the shipped files, at the commit of the release. A number is measured each time, never carried forward or calculated from the last one.
- **Harness-injected at session start** is what Claude Code loads by itself: the five files above that line.
- **At the end of bootstrap** adds `PROJECT_CONTEXT.md`. Claude reads it because it is told to, so it may be missing after `/clear`.
- What a project adds to its own files is not counted, nor is the output of hooks.
- Every release adds a column. The table keeps four; the oldest one goes to [`history.md`](history.md#from-docsarchitecturemd), where all older ones are. The replaced figures of the other variants and the oldest line under "What moved" go there too.

### Under Codex

Codex does not read `CLAUDE.md` and has no report style, so it loads other files. General variant at v7.5.0; check 35 does not cap these:

| What | Bytes | Loaded |
|---|---:|---|
| `AGENTS.md` in the Codex home: the user-level `CLAUDE.md` and the report rules, made by `scripts/codex-setup.py` | 10,273 | every session |
| the project's instruction files, sent by `codex-context` | 7,644 | every session |
| **both together** | **17,917** | |
| ten agent files | 64,343 | one per started agent |

## Repository Structure

| Path | What is there |
|---|---|
| `agents/`, `skills/`, `hooks/`, `output-styles/`, `bin/` | the plugin `cct`; `bin/cct-gate` runs a project's gate, `bin/cct-clean` removes finished branches and worktrees, `bin/cct-data` looks after the data folder |
| `.claude-plugin/` | the plugin's name and version, and the list of all plugins |
| `plugins/` | the optional plugins |
| `templates/<variant>/` | the six variants; `templates/ownership.json` says who owns which file |
| `setup-project.sh`, `setup-project.ps1` | set up a project |
| `server/` | the MCP server `template-sync-tools` behind `/cct:sync-template` |
| `scripts/` | consistency check, tests, installer, self-review counter |
| `tools/` | a script that measures how sessions fill their context |
| `user-level-reference/` | the source for `~/.claude` |
| `mcp-servers/HOWTO.md` | how to install MCP servers |
| `docs/` | this documentation; `docs/plans/` holds the [plans](plans/README.md) |

| Document | Answers |
|---|---|
| [`getting-started.md`](getting-started.md), [`setup.md`](setup.md) | What do I need, how do I set it up? |
| [`templates.md`](templates.md) | Which variant, which fields? |
| [`template-sync.md`](template-sync.md) | How do updates reach my project? |
| [`verification.md`](verification.md) | Does it work, and what does this refusal mean? |
| [`design-rationale.md`](design-rationale.md) | Why do the template files say this? |
| [`hook-enforcement-ideas.md`](hook-enforcement-ideas.md), [`workflow-audit.md`](workflow-audit.md) | What can no hook check, and which gaps are open? |
| [`self-review/`](self-review/README.md) | What did the sessions teach us? |
