# Getting Started

[Back to README](../README.md)

What you need, and how much of it you want. After this page: [set up a project](setup.md).

The toolkit has two parts, and you can start with the first alone:

```mermaid
flowchart LR
  A["Plugin cct<br/>once per machine"] --> B["Project template<br/>once per project"]
  B --> C["Extras:<br/>language plugin, optional plugins,<br/>MCP servers"]
```

- **The plugin `cct`** gives every session agents, skills, guards and a report style.
- **The template** gives a project its instructions, its build gate and the guards that need them.

## Three steps up

### 1. Minimum

1. Install Claude Code, Git and [a JSON reader for the hooks](#what-you-need).
2. In Claude Code, type this and restart the session:
   ```
   /plugin marketplace add dagonet/claude-code-toolkit#v7.7.0
   /plugin install cct@dagonet
   ```
3. Clone this repository and [run the setup script](setup.md) for your project.

You have the whole agent team, the workflow and the gate. A permission for an MCP server that you do not have does no harm.

### 2. Recommended

4. Install the GitHub CLI and sign in: `gh auth login`.
5. Turn on the official **github** plugin and set `GITHUB_PERSONAL_ACCESS_TOKEN`. The toolkit's own agents need Docker's gateway for their GitHub tools ([why](../mcp-servers/HOWTO.md#official-github-plugin)).
6. Install the plugin of your language, for example `/plugin install dotnet-tools@dagonet`. It brings a coder agent.
7. Install the `superpowers` plugin. The rules name its skills, for example for debugging and for writing tests first.

### 3. Everything

8. Install `template-sync-tools`, so that `/cct:sync-template` can [update the project](template-sync.md) later.
9. Take the [optional plugins](../README.md#optional-plugins) you want: `cct-guards`, `cct-learning`, `cct-helpers`, `cct-jev`.
10. Add [MCP servers](#mcp-servers) you have a use for.
11. Set up your own `~/.claude`: [`user-level-reference/README.md`](../user-level-reference/README.md). If you have a `settings.json`, merge it, do not overwrite it.

## What you need

| | Version | Why |
|---|---|---|
| Claude Code | latest | `npm install -g @anthropic-ai/claude-code` |
| Git | recent | |
| `node` 18, `python3` 3.8 or `jq` 1.6, or later | one of them | the hooks read their input with it |
| GitHub CLI `gh` | latest | pull requests and issues |
| Bash 4 with `node`, or PowerShell 5.1 | | the setup script. macOS ships Bash 3.2: install a newer one |

- **Without any JSON reader** every shell command and file read is refused, in every repository.
- **Without `node`** these hooks do nothing: `enforce-delegation`, `enforce-agent-contract`, and in optional plugins `read-size-gate`, `bash-output-guard`, `retro-ledger` and `retro-brief`. A native installation of Claude Code does not bring `node`.
- **A toolkit project refuses every tool call** while the plugin is not active.

### Per variant

| Variant | In addition |
|---|---|
| `general` | nothing |
| `dotnet` | .NET SDK 8 or later |
| `dotnet-maui` | the same with the MAUI workload |
| `rust-tauri` | Rust with cargo, rustfmt and clippy; the Tauri CLI; Node |
| `java` | JDK 17 or 21; Maven 3.9 or Gradle 8 |
| `python` | Python 3.11 or later; pip, Poetry or uv |

## MCP servers

All of them are optional. Builds, tests, `git` and `gh` run in the shell, and the gate needs no MCP server.

| Server | For | How to get it |
|---|---|---|
| GitHub, official | pull requests, issues | the official plugin; needs a token |
| `template-sync-tools` | `/cct:sync-template` | `bash server/install.sh` or `server\install.ps1` in this repository, then an entry in `~/.claude.json` |
| `github-tools`, `ollama-tools` | releases and workflows; local models | [plugins](../README.md#mcp-server-plugins), need `uv` |
| `dotnet-tools`, `rust-tools`, `python-tools` | build and test results in short form | plugins; setup turns the first two on for the project |
| `git-tools` | git as MCP tools | plugin. It bypasses the git guards, so leave it out if in doubt |
| `windows-mcp` | tests of desktop apps | setup writes it for `dotnet-maui` and `rust-tauri`; needs `uvx` |
| `sqlite` | looking into a database | setup writes it with `--sqlite-db-path` |
| Context7, Playwright | documentation of libraries; a browser | plugins of Claude Code |
| SearXNG, Open Brain | own search; memory across sessions | your own installation |

- **Installation in detail:** [`mcp-servers/HOWTO.md`](../mcp-servers/HOWTO.md).
- **Where a server is registered:** [MCP layering](architecture.md#mcp-layering). A wrong place is ignored without a word.
