# MCP Server Installation Guide

[Back to README](../README.md)

How to install each MCP server, what it needs and what it offers. None is required. Which place a server belongs into, and why: [MCP layering](../docs/architecture.md#mcp-layering).

| Server | How to install | Needs |
|---|---|---|
| [git, github, dotnet, ollama, rust, python tools](#mcp-server-plugins-mcp-dev-servers) | plugin | `uv` and the program it drives |
| [Official GitHub plugin](#official-github-plugin) | plugin | a token |
| [Template Sync Tools](#template-sync-tools) | script in this repository | Python 3.11, Git |
| [SearXNG](#searxng), [Open Brain](#open-brain) | `claude mcp add` | Node 18, your own instance |
| [Context7](#context7) | plugin | |
| [Windows-MCP](#windows-mcp), [SQLite](#sqlite) | setup writes them into the project | `uvx` |
| [Godot Tools](#godot-tools) | by hand | Node, Godot 4 |

The templates already hold the permissions, except for `python-tools` and the official GitHub plugin: approve their tools when Claude asks.

## MCP server plugins (mcp-dev-servers)

Six servers from [mcp-dev-servers](https://github.com/dagonet/mcp-dev-servers). Each one is a plugin of this marketplace and works alone.

1. Install [uv](https://docs.astral.sh/uv/), so that `uvx` is on PATH.
2. Add the marketplace, if you have not: see the [README](../README.md#install).
3. Install what you want: `claude plugin install <name>@dagonet`.
4. Fill the download cache once. Otherwise the first session may give up waiting:
   ```bash
   uvx --from "mcp-dev-servers @ git+https://github.com/dagonet/mcp-dev-servers@0a20b97dd42733c629e369e16f4e79af81f93d47" mcp-git-tools </dev/null
   ```

| Plugin | Tools | Offers | Needs |
|---|---:|---|---|
| `git-tools` | 34 | git with structured answers. **It bypasses the git guards,** and the toolkit does not need it | `git` |
| `github-tools` | 17 | releases, workflow runs, checks, labels, auto-merge | `gh`, signed in |
| `dotnet-tools` | 19 | build errors, test results, NuGet, EF migrations, code measures | .NET SDK 8 |
| `ollama-tools` | 6 | shortens and extracts with a local model | Ollama, running |
| `rust-tools` | 4 | cargo build, test and clippy | rustup |
| `python-tools` | 7 | wheel and sdist, pytest, ruff, build, coverage | `uv`, `pytest`, `ruff`, `coverage` |

All tools with their parameters are in the README of that repository, or in `/mcp` of a running session.

### Only in some projects

An installed plugin is on in every project. To turn it on only where you need it:

```bash
claude plugin disable <name>@dagonet                    # off everywhere
claude plugin enable <name>@dagonet --scope local       # on in this clone
```

`setup-project` does the second step for `dotnet-tools` and `rust-tools` in projects of their kind. An active server takes 15 to 27 MB per session.

### Options of ollama-tools

| Option | Default |
|---|---|
| Ollama URL | `http://127.0.0.1:11434` |
| First-pass model | `mistral:7b-instruct-q4_K_M` |
| JSON extraction model | `qwen2.5:7b-instruct-q4_K_M` |

- **Change one:** `claude plugin configure ollama-tools@dagonet`, or `--config KEY=VALUE` when you install it.
- **`claude plugin marketplace remove dagonet` deletes them.** The Linux installer restores them; on Windows enter them again.

### Names of the tools

A plugin's tool is called `mcp__plugin_<name>_<name>__<tool>`, one of a server you registered yourself `mcp__<name>__<tool>`. The toolkit's permissions and guards know both.

**You registered one of these servers by hand before?** Remove it, or it runs twice: `claude mcp remove --scope user <name>`, and its entry in a project's `.mcp.json`.

## Official GitHub Plugin

GitHub's own server, for issues, pull requests, releases and code search.

1. `claude plugins install github@claude-plugins-official`
2. Create a fine-grained token at <https://github.com/settings/personal-access-tokens>.
3. Set it as `GITHUB_PERSONAL_ACCESS_TOKEN`:
   - Windows: `[System.Environment]::SetEnvironmentVariable('GITHUB_PERSONAL_ACCESS_TOKEN', '<token>', 'User')`
   - Linux, macOS: `export GITHUB_PERSONAL_ACCESS_TOKEN="<token>"` in the profile of your shell
4. Restart Claude Code.

- **No tools and no error?** The token is missing or wrong.
- **Agents and guards of the toolkit** use the name `mcp__MCP_DOCKER__*`. That is the entry `MCP_DOCKER` in `user-level-reference/.mcp.json.template`, which starts Docker's MCP gateway. The tools of the official plugin have other names, so agents do not use them. Without `MCP_DOCKER`, agents lack their GitHub tools and cannot merge.

## Template Sync Tools

The server behind `/cct:sync-template`. It is part of this repository, in `server/`, and has 10 tools. What they answer is in [`docs/template-sync.md`](../docs/template-sync.md) and, for migrations, in [the migration contract](../docs/template-sync-migration-contract.md).

1. **Install,** in the toolkit checkout: `bash server/install.sh`, on Windows `server\install.ps1`. It prints the path of the program.
2. **Register** that path once per machine:
   ```bash
   claude mcp add --scope user --transport stdio template-sync-tools -- <the printed path>
   ```
   Setup only prints an entry for `~/.claude.json`; it does not write it.
3. **Restart** the session.

- **After a toolkit update** a restart is enough, unless `server/pyproject.toml` changed: [after a release](../docs/template-sync.md#after-a-toolkit-release).
- **Do not reinstall while the server runs.** On Windows its program is locked, and the installation breaks.
- **An old entry that points into `mcp-dev-servers`** must be replaced: that package no longer has this server.

## SearXNG

Web search through [your own SearXNG instance](https://docs.searxng.org/admin/installation.html).

```bash
claude mcp add --scope user --transport stdio searxng \
  -e SEARXNG_URL=http://localhost:8888 \
  -- npx -y searxng-mcp-server
```

## Open Brain

Memory across sessions, in your own database. Installation, keys and tools: [open-brain `docs/mcp.md`](https://github.com/dagonet/open-brain/blob/main/docs/mcp.md). It is built from a clone and started with `node`, not with `npx`.

A project can have its own entry in `.mcp.json`. It replaces the one for all projects, so it needs the keys too. Name them as variables, never by value, because the file is usually committed:

```json
{
  "mcpServers": {
    "open-brain": {
      "command": "node",
      "args": ["/absolute/path/to/open-brain/mcp-server/dist/index.js"],
      "env": {
        "SUPABASE_URL": "${SUPABASE_URL}",
        "SUPABASE_SERVICE_ROLE_KEY": "${SUPABASE_SERVICE_ROLE_KEY}",
        "OPENAI_API_KEY": "${OPENAI_API_KEY}",
        "OPEN_BRAIN_DEFAULT_PROJECT": "my-repo-name"
      }
    }
  }
}
```

- **`OPEN_BRAIN_DEFAULT_PROJECT`** limits searches to this project, unless a call names another.
- **`OPEN_BRAIN_TOOLS_DISABLED`** hides groups of tools: `wiki`, `contradictions`, `tasks`, `entities`, separated by commas.

## Context7

Current documentation of libraries: `claude plugins install context7@claude-plugins-official`.

## Windows-MCP

Clicks, types and takes screenshots on Windows, for tests of desktop apps. Setup writes it for `dotnet-maui` and `rust-tauri`, on every system; outside Windows it does not start and does no harm.

```json
{ "mcpServers": { "windows-mcp": { "command": "uvx", "args": ["windows-mcp"] } } }
```

## SQLite

Looks into a database. Setup writes it with `--sqlite-db-path <path>`, for any variant:

```json
{ "mcpServers": { "sqlite": { "command": "uvx", "args": ["mcp-server-sqlite", "--db-path", "<path>"] } } }
```

This server can also write. If it must only read, start it in Docker with the folder mounted read-only:

```json
{
  "mcpServers": {
    "sqlite": {
      "command": "docker",
      "args": ["run", "-i", "--rm", "-v", "/home/user/data:/data:ro",
               "mcp/sqlite-mcp-server", "--db-path", "/data/your-database.db"]
    }
  }
}
```

## Godot Tools

For the Godot editor. No variant uses it; add it to the project's `.mcp.json` yourself:

```json
{ "mcpServers": { "godot-tools": { "command": "node", "args": ["<your-path>/godot-mcp/build/index.js"] } } }
```

## Context Mode: not recommended

A plugin of a third party that moves tool output into a sandbox. Measured over six weeks:

- **Its guidance arrives three times per turn,** and once more in `CLAUDE.md`.
- **Its main tool failed in 28.6 % of the calls.** Another 164 calls came from agents that do not have the tools at all.
- **It adds 63 lines to the project's `CLAUDE.md`** at every start of its server, unless the word `context-mode` is already there. That is why all templates hold this word.
- **It blocks `WebFetch`, `curl` and `wget`.**
- **Its sandbox uses folders that `git -C` cannot see.**

To remove it: `claude plugins uninstall context-mode@context-mode`, then restart the session.

## Troubleshooting

`claude mcp list` shows all servers and whether they start. `claude mcp remove <name>` removes one that you registered; for a project, edit its `.mcp.json`.

| Problem | Do this |
|---|---|
| a plugin server does not start | is `uv` on PATH? Run the [download command](#mcp-server-plugins-mcp-dev-servers) once and read its error |
| `template-sync-tools` does not start | is the registered path still there? Run the install script again |
| Ollama tools run into a timeout | is Ollama running at the address in the options? |
| `github-tools` fail | `gh auth status` |
| the official GitHub plugin has no tools | set the token, restart |
| `dotnet-tools` report errors | `dotnet --version` must show 8 or later |
| `uvx: command not found` | install [uv](https://docs.astral.sh/uv/) |
