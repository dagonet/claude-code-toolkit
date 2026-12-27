[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/dagonet/claude-code-toolkit)

# Claude Code Toolkit

**Install one plugin and [Claude Code](https://docs.anthropic.com/en/docs/claude-code) gets a team of specialist agents, safety guard rails and handy commands.**

The `cct` plugin is for people who run Claude Code on real projects. You want it to work in a team and stay inside the lines, without building the setup by hand.
Optional project templates then put a working setup into your repo. Windows, macOS and Linux; any language, with ready-made setups for .NET, Java, Python and Rust.

## What you get

### A team of agents

Claude hands work to specialists instead of doing everything itself. Call them as `cct:<name>`. Each one has its own model and effort, so search is cheap and review is thorough.

| Agent | What it does |
|---|---|
| `cct:coder` | Implements a change in its own git worktree, so your working copy stays clean |
| `dotnet-tools:dotnet-coder`, `java-tools:java-coder`, `python-tools:python-coder`, `rust-tools:rust-coder` | The same, with the habits of that language. Each comes with its language plugin, if that plugin is installed |
| `cct:tester` | Checks a feature against its acceptance criteria with tests and logs |
| `cct:code-reviewer` | Reviews code and posts sorted findings. Never edits |
| `cct:architect` | Reviews design and keeps the architecture notes. Never writes application code |
| `cct:ops` | Setup, installs, one-off tool runs, diagnostics and log collection |
| `cct:Explore` | Read-only search. Returns file and line pointers, never whole files |

### Guard rails

Hooks are small scripts that Claude Code runs around its actions. The plugin ships them.
In every repo, once the plugin is installed, they:

- refuse a push straight to `main` (work goes through a branch and a PR);
- refuse reads of secret files such as `.env`;
- stop shell habits that stall a session.

In a project set up from the templates, they also:

- hold a merge until the project's Gate command (run it with `cct-gate`) has passed on that commit;
- refuse every agent merge until you allow it ([Let agents merge](#let-agents-merge));
- stop a commit while the tests are red;
- keep the lead session delegating: it plans and reviews, the agents edit code and run builds;
- if `cct-guards` is installed: cap oversized file reads and stop runaway agents.

### A plain report style

`cct:pm-report` makes Claude report like a status update for a product manager: what changed and why, not a wall of technical detail.
Select it with `"outputStyle": "cct:pm-report"` in `~/.claude/settings.json`. `/output-style default` switches back.

### Skills

| Skill | What it does |
|---|---|
| `/cct-helpers:commit` | If `cct-helpers` is installed: shows you exactly what will be committed, then commits |
| `/cct:sprint` | Runs a backlog as parallel agent workstreams, with a rebase and the gate before each merge |
| `/cct:challenge` | Questions a plan in two passes (is it needed, is it right) before you run it |
| `/cct:sync-template` | Pulls template updates into your project and keeps your own edits |
| `/cct:merges` | Lets agents merge in this project, or stops them ([below](#let-agents-merge)) |
| `/cct-helpers:contribute-upstream` | If `cct-helpers` is installed: sends an improvement from your project back to the toolkit templates |
| `/cct-learning:retro-review` | If `cct-learning` is installed: reviews agent failures, config drift and which projects are behind |
| `/cct-jev:jev` | If `cct-jev` is installed: switches the optional model routing on or off (below) |

If `cct-helpers` is installed, two more start by themselves when they fit: `cct-helpers:mcp-usage` (steps for large inputs and MCP servers) and `cct-helpers:karpathy-guidelines` (habits that avoid common coding mistakes).

### Let agents merge

In a project set up from the templates, agents do not merge until you say so. You type this in the project, once per project and machine:

| You type | What happens | Where |
|---|---|---|
| `/cct:merges on` | agents may merge | a terminal session you are sitting at |
| `/cct:merges off` | you merge again | everywhere |
| `/cct:merges status` | shows the state | everywhere |

```mermaid
flowchart LR
  U["You type /cct:merges on"] --> M{"Agent wants to merge"}
  M --> K{"Consent and all checks?"}
  K -->|"yes"| L["Merged"]
  K -->|"no"| X["Refused: you merge"]
```

**Checked before each agent merge:**

- the gate passed on exactly this commit. A project without a `**Gate**` command in `PROJECT_CONTEXT.md` has nothing to pass: you merge until there is one;
- the branch contains the newest trunk, and the pull request targets the trunk;
- `cct:code-reviewer` wrote `Approved: <commit>` for this change;
- the backlog item check passes.

**What stays yours:**

- Pull requests that change Claude settings, `.mcp.json`, hooks, `.claude-plugin`, `.github`, `PROJECT_CONTEXT.md`, `VERSION` or a path in `**Always ask paths**`.
- Releases, irreversible deletion, spending money, going live. These are rules, not hooks.

Agents merge only with the GitHub MCP tool `merge_pull_request`. Every `gh` merge and every auto-merge is refused, also with `.claude/git-guard-off`. The check needs the `gh` CLI signed in. Codex has no such command, so agents there never merge. If a merge is refused, see [`docs/verification.md`](docs/verification.md#merge-consent-v740).

### A backlog that follows your goal

Type `/goal` and what you want, in a project set up from the templates:

```
/goal Ship the pit stop planner before the season starts
```

The agent records the goal, adds the items it needs and sorts the open ones by priority.

```mermaid
flowchart LR
  G["You type /goal"] --> S["Agent records it,<br/>sorts the items"]
  S --> N["Next item:<br/>highest priority"]
  N --> D["Work, merge,<br/>done with evidence"]
  D --> Q{"Goal reached?"}
  Q -->|"no"| N
  Q -->|"yes"| R["Report, then stop"]
```

**Three places.** You choose one per project with `**Task source**` in `PROJECT_CONTEXT.md`:

| Value | The backlog is | Good for |
|---|---|---|
| `plan-files` (default) | `PROJECT_STATE.md` | small projects; it is right only after a merge |
| `github-issues` | the repository's issues | work others should see |
| `open-brain` | your open-brain tasks | people who already run open-brain |

**One line at every session start** says where you are:

```
goal: Ship the pit stop planner | 12 open, 2 in progress, 1 waiting | next: B-12 [p1] Pit stop rule | check: 3 without priority
```

[Each part explained](docs/verification.md#the-session-line). [The fields](docs/templates.md#task-source-and-backlog-project). The `/goal` note does not run in Codex yet.

### A project that stays in order

**At session start,** only when something is left over:

```
order: 2 branches already in main, 1 finished worktree (cct-clean shows them)
data: 1 entry not in INDEX.md (cct-data shows them)
```

**`cct-clean`** cleans up. The main session runs it after a merge; you can ask for it any time.

| Command | What happens |
|---|---|
| `cct-clean` | lists what is left over and why |
| `cct-clean --do` | removes what is finished: the branch is in the trunk or its pull request is merged, and nothing in the worktree would be lost |

Everything else stays and is listed for you: unmerged work, changed or untracked files, ignored files such as `.env`, stashes. [Each reason explained](docs/verification.md#cct-clean-v760).

**Documents stay current.** A pull request changes a document, or says why not: `Docs: none, tests only`. The reviewer judges whether that is true.

### One place for data

Data that you need again but that is not for the repository (exports, databases, recordings) gets one folder per project:

```
~/cct-data/my-project/
  INDEX.md      what lies here, why, and until when
  tmp/          may go 14 days after the last change
```

| Command | What happens |
|---|---|
| `cct-data` | size, free space, largest entries, what is missing in the index, what is past its date |
| `cct-data --init` | creates the folder |
| `cct-data --clean` | removes old entries in `tmp/`, nothing else |
| `cct-data --inventory` | sizes and ages of what grows on this machine: session records, caches, old plugin versions. Removes nothing |
| `cct-data --archive-to <folder>` | names the archive of this machine: a folder on a NAS or a second drive |
| `cct-data --archive <entry>` | copies it there, compares every file, and only then removes it here |
| `cct-data --fetch <entry>` | brings it back the same way |

- **The drive gets full?** In a project with a data folder, a line at session start says so for that folder's drive. Nothing moves by itself, and an agent asks you first.
- **An archive is not a backup:** after the move it holds the only copy.

Another folder: `**Data folder**` in `PROJECT_CONTEXT.md`. [What stays, and why](docs/verification.md#cct-data-v770).

### Short texts

- **Answers** in the report style `pm-report`: about 150 words and one table, unless you ask for more.
- **Pull requests:** at most 200 words. Over 300 the agent gets a note.
- **Never cut:** a failed or skipped check, a risk, a decision or a command that waits for you.

### Project templates

Six variants give a project its instructions, workflow, tool permissions and build gate: `general`, `dotnet`, `dotnet-maui`, `rust-tauri`, `java`, `python`.
Compared in [`docs/templates.md`](docs/templates.md).

### Optional: model routing with Jev

Off by default, and it ships in the optional `cct-jev` plugin (`claude plugin install cct-jev@dagonet`). With the plugin installed, `/cct-jev:jev on` lets the Jev service pick the model and effort for each agent launch.
It is switched on per clone and needs a TypeSafe API key; the `cct-jev:jev` skill explains what is sent. The core model floor steps aside only while the plugin is loaded in the session.

## Install

First, `git`, Claude Code and a JSON reader for the hooks: `node`, `python3` or `jq`.
Without any of the three, every shell command and file read is refused, in every repo.
Without `node`, six hooks do nothing: delegation, read-size capping and the Bash-output guard (if `cct-guards` is installed), the agent-report check, the RETRO ledger and brief (if `cct-learning` is installed; see [`docs/getting-started.md`](docs/getting-started.md)).

In Claude Code, once per machine (the same on Windows, macOS and Linux), then restart the session:

```
/plugin marketplace add dagonet/claude-code-toolkit#v7.8.0
/plugin install cct@dagonet
```

Optional: copy [`user-level-reference/CLAUDE.md`](user-level-reference/CLAUDE.md) to `~/.claude/CLAUDE.md` for the user-level rules.
Its Platform section assumes Windows with Git Bash, so adapt it on macOS and Linux (the Linux installer below does).
Its `settings.json` needs merging, not copying: see [`user-level-reference/README.md`](user-level-reference/README.md).

- **Linux:** `bash scripts/install-user-level-linux.sh` from a checkout sets up the user-level files and migrates a v4.x setup. Add `--with cct-guards,cct-learning,cct-helpers` to install optional plugins (below) in the same run, and `--codex` to set up OpenAI Codex too (see [Optional: OpenAI Codex](#optional-openai-codex)).
- **Upgrading from v4.x on a Windows PC?** See [`docs/plugin-migration-windows.md`](docs/plugin-migration-windows.md).
- **Cloud sessions** (claude.ai/code, routines) load no local plugins. Add this to the environment's setup script:
  `claude plugin marketplace add dagonet/claude-code-toolkit#v7.8.0 && claude plugin install cct@dagonet`
  To add MCP server plugins (next section), install `uv` first and append `&& claude plugin install <name>@dagonet` for each. `uv` is present in cloud sessions, and PyPI and GitHub are reachable from them.
- **Moving to a new release:** a pinned install does not advance by itself: `claude plugin marketplace update` and `claude plugin update cct@dagonet` leave it where it is.
  Note every `@dagonet` plugin in `claude plugin list`, run `claude plugin marketplace remove dagonet` (this uninstalls `cct` and every other `@dagonet` plugin), add the new `#tag` the same way, run `claude plugin install cct@dagonet`, then reinstall each noted plugin by name (details: [`docs/plugin-migration-windows.md`](docs/plugin-migration-windows.md), *Later releases*)
  (on Linux: pull the checkout, then run the installer). Pull your toolkit checkout to the same tag, then restart every session before the next `/cct:sync-template`.
  A session that syncs after the pull but before its restart is refused; restart it.
- A project set up from the templates refuses every tool call while the plugin is off in the session. Only the `/plugin` commands still work.

The CHANGELOG has the migration notes for every release, on Linux and Windows alike.

## Optional plugins

Since v7.0.0 the `cct` plugin is the core. The parts that not every machine needs are separate plugins in the same marketplace, and nothing optional is installed by default:

| Install | What it adds |
|---|---|
| `claude plugin install cct-guards@dagonet` | Caps oversized file reads and long command output, warns on runaway agents, runs the project's post-edit build |
| `claude plugin install cct-learning@dagonet` | Records agent failures and shows them at session start; the `/cct-learning:retro-review` skill |
| `claude plugin install cct-helpers@dagonet` | The `/cct-helpers:commit` and `/cct-helpers:contribute-upstream` skills, plus `karpathy-guidelines` and `mcp-usage` |
| `claude plugin install cct-jev@dagonet` | Jev model routing (above); sends spawn text to an outside service |
| `claude plugin install <dotnet\|python\|rust\|java>-tools@dagonet` | The coder agent for that language (the first three also start their MCP server, below) |

A plain `claude plugin update cct@dagonet` does not install any of them, and v7.0.0 took these parts out of `cct`: install each one you use by name. The old-to-new name map is in the CHANGELOG's v7.0.0 section.

## Optional: OpenAI Codex

Since v7.3.0 the same guard rails run in [OpenAI Codex](https://github.com/openai/codex). Codex trusts hooks only from a machine-level file, so there is one root step per machine, which the setup prints and never runs itself. Details and the named gaps are in the CHANGELOG's v7.3.0 section.

- **Linux:** `bash scripts/install-user-level-linux.sh --codex`, then the `sudo install ...` line it prints. Repos outside `~/git`: run `python3 scripts/codex-setup.py --git-root DIR` once first; it is remembered (the installer passes no `--git-root`).
- **Windows PC:** from Git Bash, `python scripts/codex-setup.py --git-root <your repos folder>` (remembered, so later runs and `--check` need no flag), then `python scripts/codex-setup.py --print-root-steps` and run the elevated PowerShell `Copy-Item` line it prints. A Codex home or Git folder with an apostrophe in its path is refused (a Windows hook command cannot pass one to bash).
- Never approve the cct/dagonet plugins' own hooks in Codex's `/hooks` and never start Codex with `--dangerously-bypass-hook-trust`: on Windows every tool call is then blocked (with or without the root file), on Linux, with the root file installed, each rule runs twice. Without the root file no Codex rule runs; the drift probe reports it.
- To remove Codex support, delete the machine-level `hooks.json` first (`/etc/codex/hooks.json`, on Windows `%ProgramData%\OpenAI\Codex\hooks.json`): while it is there and the plugins are gone, Codex refuses every tool call.
- `bash scripts/verify-user-level-drift.sh` gains a Codex section on a machine that has `codex`: the setup check, the four Codex plugins at the release version and the machine-level `hooks.json`.

## MCP server plugins

Since v6.1 the [mcp-dev-servers](https://github.com/dagonet/mcp-dev-servers) ship in the same marketplace as six separate plugins.
Each is optional and works alone, without `cct`. Nothing is installed or enabled by default.
You need [`uv`](https://docs.astral.sh/uv/) on your PATH (the servers start with `uvx`) and the CLI the server drives:

| Install | Needs |
|---|---|
| `claude plugin install git-tools@dagonet` | `git` |
| `claude plugin install github-tools@dagonet` | `gh`, installed and logged in |
| `claude plugin install dotnet-tools@dagonet` | the .NET SDK |
| `claude plugin install ollama-tools@dagonet` | a running [Ollama](https://ollama.com) (URL and models have defaults; set them with `claude plugin configure ollama-tools@dagonet` or `--config KEY=VALUE` at install) |
| `claude plugin install rust-tools@dagonet` | `cargo` (rustup) |
| `claude plugin install python-tools@dagonet` | `uv`, `pytest`, `ruff`, `coverage` in the project environment; Python 3.11+ |

Once, after installing, warm the `uvx` cache so the first session does not wait on the download (a cold start on Windows took about 10 s, close to the MCP connect timeout):
`uvx --from "mcp-dev-servers @ git+https://github.com/dagonet/mcp-dev-servers@0a20b97dd42733c629e369e16f4e79af81f93d47" mcp-git-tools </dev/null`

**Where a server is on.** `claude plugin install` enables it in every project. To have it in some projects only:

1. `claude plugin disable <name>@dagonet`
2. In each clone that needs it: `claude plugin enable <name>@dagonet --scope local`. This writes the gitignored `.claude/settings.local.json`, so it stays personal.

For the `dotnet` and `rust-tauri` templates `setup-project` does step 2, when the plugin is installed.

**Cost.** An enabled server starts with every session and holds about 15-27 MB of memory.

**Platforms.** Linux and Windows are measured. macOS: expected to work, untested.
Upgrading from a manual install (`claude mcp add`, or a `.mcp.json` entry): see [`mcp-servers/HOWTO.md`](mcp-servers/HOWTO.md), or the server runs twice.

## Start a project

```bash
git clone https://github.com/dagonet/claude-code-toolkit && cd claude-code-toolkit
bash setup-project.sh --variant python --project-name MyApp --target-path ../my-app
# Windows: .\setup-project.ps1 -Variant python -ProjectName MyApp -TargetPath ..\my-app
```

Add `--dry-run` to preview. Open the new project in Claude Code and ask Claude to run `cct-gate` (it is on the PATH inside Claude Code only).
Prefer a guided walk-through? Ask Claude, Cursor or Copilot to follow [`AGENTS.md`](AGENTS.md).

**Keep it current:** run `/cct:sync-template` in the project. It brings in newer template files and leaves the files you own alone.
It needs the template-sync-tools MCP server from your toolkit checkout, registered once in `~/.claude.json` (see [`docs/template-sync.md`](docs/template-sync.md)); setup prints the snippet but does not write it.

## Learn more

- [`docs/getting-started.md`](docs/getting-started.md) and [`docs/setup.md`](docs/setup.md): prerequisites, adoption tiers, setup flags
- [`docs/templates.md`](docs/templates.md): the six variants, placeholders and the manifest
- [`docs/architecture.md`](docs/architecture.md): how the layers, hooks, model policy and context budget fit together
- [`docs/template-sync.md`](docs/template-sync.md): how template updates reach your project
- [`docs/verification.md`](docs/verification.md) and [`mcp-servers/HOWTO.md`](mcp-servers/HOWTO.md): check your setup; optional MCP servers
- [`docs/self-review/README.md`](docs/self-review/README.md): the `/self-review` report, which turns your session records into proposed toolkit changes
- [`docs/history.md`](docs/history.md) and [`CHANGELOG.md`](CHANGELOG.md): how it got here and what changed in each release

Related: [**mcp-dev-servers**](https://github.com/dagonet/mcp-dev-servers) (MCP servers for git, GitHub, .NET, Rust, Ollama, Python)
and [**open-brain**](https://github.com/dagonet/open-brain) (memory across sessions).

## Contributing and license

See [`CONTRIBUTING.md`](CONTRIBUTING.md), [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) and [`SECURITY.md`](SECURITY.md). MIT licensed, see [`LICENSE`](LICENSE).
