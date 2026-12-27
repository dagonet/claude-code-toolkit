# User-Level Claude Code Configuration

[Back to README](../README.md)

The source of what belongs into `~/.claude/` on every machine. Agents, skills, the report style and the hooks are not here: they come from the plugin `cct@dagonet`.

| File | What for |
|---|---|
| `CLAUDE.md` | rules for all projects: platform, agents, search |
| `settings.json` | permissions, auto mode, plugins, report style; explained in [`settings-reference.md`](settings-reference.md) |
| `.mcp.json.template` | the MCP servers for all projects |
| `routines/` | prompts for scheduled sessions in the cloud |

## New Machine Setup

### Linux

Install Claude Code, then run this from a checkout of the repository:

```bash
bash scripts/install-user-level-linux.sh
bash scripts/verify-user-level-drift.sh     # must report 0 drift
```

It installs the plugins, then `CLAUDE.md` with a Linux section, then `settings.json` without the Windows entries. Files it replaces are backed up, and remains of v4.x go to `~/.claude/v4-leftovers.bak-<time>/`.

- `--with cct-guards,cct-learning` also installs [optional plugins](../README.md#optional-plugins).
- It never touches `~/.claude.json`: register [MCP servers](#mcp-servers) yourself.

### Windows and macOS

**Coming from v4.x on Windows?** Follow [the migration page](../docs/plugin-migration-windows.md) instead.

1. **Claude Code:** `npm install -g @anthropic-ai/claude-code`
2. **Rules:** copy `CLAUDE.md` to `~/.claude/CLAUDE.md`. On macOS adapt its section "Platform".
3. **Plugin:** type this in Claude Code, with the tag of the release:
   ```
   /plugin marketplace add dagonet/claude-code-toolkit#v<VERSION>
   /plugin install cct@dagonet
   ```
4. **Settings:** copy `settings.json`, or [merge it](#merge-settingsjson) if you have one. In both cases decide [these settings](#settings-you-decide) before the restart.
5. **MCP servers:** [below](#mcp-servers).
6. **Restart** all sessions.

Delete an old `~/.claude/commands/`: a command there hides the skill of the same name.

## Merge settings.json

Your own file may hold a status line, model settings or hooks. Overwriting it loses them.

1. Back it up.
2. Take over the entries of `permissions.deny`.
3. Take what you want of the rest.

### Settings you decide

| Setting | Question |
|---|---|
| `autoMode.environment` | Do the sentences describe your machine? Rewrite them |
| `permissions.allow` | It leaves out `Bash(*)` and `WebFetch(*)` [on purpose](settings-reference.md#permissions). Widen it only with a reason |
| `env.CLAUDE_CODE_SHELL` | Windows only. Remove it elsewhere |

## MCP servers

`.mcp.json.template` is a snippet, not a file to copy. Claude Code reads servers for all projects from one place only: `mcpServers` in **`~/.claude.json`**, beside the folder `~/.claude/`.

- Take the servers you want, fill in the values and merge them there. Or use `claude mcp add --scope user`, which writes to the same place.
- How each server is installed: [`mcp-servers/HOWTO.md`](../mcp-servers/HOWTO.md). For git, GitHub, Ollama and Python there are [plugins](../README.md#mcp-server-plugins), which need no entry.

### MCP Config Template

| Placeholder | Value |
|---|---|
| `{{PYTHON_VENV_PATH}}` | the folder with the programs of a virtual environment: `.venv\Scripts` on Windows, `.venv/bin` elsewhere |
| `{{OLLAMA_MODEL_FIRST_PASS}}`, `{{OLLAMA_MODEL_EXTRACT_JSON}}` | names of Ollama models |
| `{{OPEN_BRAIN_COMMAND}}`, `{{OPEN_BRAIN_ARGS}}` | how Open Brain starts |
| `{{SEARXNG_COMMAND}}`, `{{SEARXNG_ARGS}}`, `{{SEARXNG_INSTANCE_URL}}` | how the search server starts, and the address of your instance |

- **`template-sync-tools`** has its own virtual environment, `server/.venv` in the toolkit checkout. `server/install.sh` prints the path.
- **Open Brain in one project without wiki and contradictions:** set `"OPEN_BRAIN_TOOLS_DISABLED": "wiki,contradictions"` in the `env` of its entry in that project's `.mcp.json`.
- **GitHub token:** the official plugin reads the environment variable `GITHUB_PERSONAL_ACCESS_TOKEN`.

## What the plugin brings

- **Agents** (`cct:<name>`) and **hooks:** [`docs/architecture.md`](../docs/architecture.md#the-plugins).
- **Report style:** `cct:pm-report`, set by `outputStyle`.
- **Skills:** here with the way they start.

| Skill | Starts | Purpose |
|---|---|---|
| `/cct:challenge` | typed, or before a T3 or T4 plan | questions a plan: is it needed, is it right |
| `/cct:sprint` | typed | works on a backlog with several agents side by side |
| `/cct:sync-template` | typed | brings template updates into the project |
| `/cct:merges` | typed | lets agents merge in this project, or stops them |
| `/cct-helpers:commit` | typed | shows the changes, then commits |
| `/cct-helpers:contribute-upstream` | typed | sends an improvement back to the template |
| `cct-helpers:karpathy-guidelines` | by itself, when code is written | habits against common mistakes |
| `cct-helpers:mcp-usage` | by itself | steps for large inputs and MCP servers |
| `/cct-learning:retro-review` | typed | failed agents, drift, projects behind the release |
| `/cct-jev:jev` | typed | model choice by an outside service |

All but the first four need their optional plugin.

### Where old commands went

| Was | Now |
|---|---|
| `/build`, `/test` | `cct-gate` |
| `/skill-eval`, `/skill-improve` | the plugin `skill-creator` |
| `fix-errors` | `superpowers:systematic-debugging` |
| `code-review`, `security-audit` | `/code-review` |
| `arch-analyze`, `impact-analysis`, `explaining-code`, `orient` | the agent `cct:Explore`, `superpowers:brainstorming` |
| `refactor` | `cct-helpers:karpathy-guidelines`, `superpowers:test-driven-development` |

All others were removed without a successor; the agents do that work.

## Routines

A routine is a scheduled session in the cloud (`/schedule`). It sees a fresh clone of the repository, never your `~/.claude` or uncommitted files. Copy the prompt into the routine when you create it.

- [`toolkit-nightly-check.md`](routines/toolkit-nightly-check.md) checks this repository every day and opens an issue when something fails.
