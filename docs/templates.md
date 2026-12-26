# Template Variants

[Back to README](../README.md)

## Comparison Table

| Feature | General | .NET | .NET MAUI | Rust/Tauri | Java | Python |
|---------|---------|------|-----------|------------|------|--------|
| Language/Framework | Any | C#/.NET | .NET MAUI Desktop | Rust + TypeScript (Tauri v2) | Java (Spring Boot) | Python |
| Default Task Source | `plan-files` | `plan-files` | `plan-files` | `plan-files` | `plan-files` | `plan-files` |
| User-level MCP (universal) | git, github, ollama, template-sync, searxng, open-brain (+ plugins) | same | same | same | same | same |
| Project-level MCP (auto-generated) | none (unless `--sqlite-db-path`) | none (unless `--sqlite-db-path`) | `windows-mcp` | `windows-mcp` | none (unless `--sqlite-db-path`) | none (unless `--sqlite-db-path`) |
| Agents (the six core agents from the cct plugin in every variant, the language coders from their plugins if installed; the variant's `CLAUDE.md` names its coder) | `cct:coder` | `cct:coder`, prefer `dotnet-tools:dotnet-coder` if installed | same | `cct:coder`, prefer `rust-tools:rust-coder` if installed | `cct:coder`, prefer `java-tools:java-coder` if installed | `cct:coder`, prefer `python-tools:python-coder` if installed |
| Code Style | No | .editorconfig | .editorconfig | rustfmt.toml + .prettierrc | .editorconfig | .editorconfig |
| Build/Test Integration | Generic | dotnet build/test | dotnet build/test | cargo + npm | Maven or Gradle | pytest + ruff |
| Post-Edit Build (`**Post-edit build**`, set by setup) | `none` | `dotnet build --no-restore -v q` on Edit/Write | `dotnet build --no-restore -v q` on Edit/Write | `none` | `none` | `none` |
| Format check in the derived `**Gate**` | — (`--gate-cmd`) | `dotnet format --verify-no-changes` | `dotnet format --verify-no-changes` | — (`--gate-cmd`) | `spotless:check` / `spotlessCheck` | `ruff format --check` + `ruff check` |
| Git enforcement | git/`gh` CLI allowed and **gated** — the hooks parse the command | same | same | same | same | same |
| Workflow Enforcement | No push to main + gated merge | No push to main + gated merge | No push to main + gated merge | No push to main + gated merge | No push to main + gated merge | No push to main + gated merge |
| Pipeline Hook | SubagentStop nudge | SubagentStop nudge | SubagentStop nudge | SubagentStop nudge | SubagentStop nudge | SubagentStop nudge |
| Delegation Enforcement | PO cannot edit code or run builds | PO cannot edit code or run builds | PO cannot edit code or run builds | PO cannot edit code or run builds | PO cannot edit code or run builds | PO cannot edit code or run builds |
| Agent Liveness | Escalating tool-call budget, if `cct-guards` is installed | same | same | same | same | same |
| CLAUDE.md Behavior | Session Bootstrap, Debugging, Task Brief — identical across variants; language conventions live in `.claude/rules/` | same | same | same | same | same |
| Path-scoped rules (`.claude/rules/`) | none | `csharp.md` | `csharp.md`, `xaml.md` | `rust.md`, `frontend.md` | `java.md` | `python.md` |
| Database Tools | No | No | SQLite MCP (optional) | No | No | SQLite MCP (optional) |
| Desktop Automation | No | No | Windows-MCP | Windows-MCP | No | No |

## What Is in a Template

Each template variant provides the following files:

| File | Purpose |
|------|---------|
| `CLAUDE.md` | Session bootstrap, workflow TL;DR, verification/debugging/commit rules. **Facts only** — anything that applies to a subset of files belongs in `.claude/rules/` |
| `.claude/rules/` | Path-scoped language conventions. Each `*.md` carries a `paths:` frontmatter glob list and loads **only** when Claude reads or edits a matching file. A **scoped** rule (`paths:` present) is absent from context at spawn, subagents included, and arrives only attached to a matching tool call. An **unscoped** rule (no `paths:` key) is the opposite, not a third state: it loads at **every session start**, at `CLAUDE.md` priority. `project.md`, a project-owned `once` file seeded by setup, ships unscoped ON PURPOSE for exactly that reason: it is where a consumer's own always-on conventions belong, and its own header says so; add a `paths:` key only to scope it down. `general` ships none (no language of its own); `dotnet` → `csharp.md`, `dotnet-maui` → `csharp.md` + `xaml.md`, `rust-tauri` → `rust.md` + `frontend.md`, `java` → `java.md`, `python` → `python.md` |
| `CLAUDE.local.md` | Not shipped. A project that already has one keeps it, and a sync never touches it |
| `.claude/rules/project.md` | Class `once`: seeded by `setup-project` and never overwritten by a sync. It ships unscoped, so it loads at every session start; its header says how to scope it with `paths:` and that always-on project rules belong in `.claude/project-instructions.md` instead |
| `.claude/project-instructions.md` | Class `once`: imported by `CLAUDE.md`'s last line; where the project's own rules live |
| `AGENT_TEAM.md` | v2.0 dual-mode workflow (identical across all variants) |
| `PROJECT_CONTEXT.md` | Per-project config: tech stack, build/test commands, task source mode |
| `PROJECT_STATE.md` | Sprint state tracking |
| `.claude/settings.json` | MCP permissions, plugin enablement and the plugin-off guard; the workflow hooks come from the cct plugin (`hooks/hooks.json`) |
| `.claude/agents/` | Not shipped since v5.0: the six core agents (incl. the custom `Explore`) come from the cct plugin as `cct:<name>`, and the domain coders from the language plugins as `<lang>-tools:<lang>-coder`. A project may add its own agent there; it sits beside `cct:<name>` (namespaced) and never replaces it |
| `hooks/` | Not a variant directory. Since v5.0 a project receives only `hooks/git-pre-push.sh` (a NATIVE git hook, installed per clone by `bash hooks/git-pre-push.sh --install`, registered in no `settings.json`) and the two libraries it sources, `hooks/lib/git-cmd.sh` and `hooks/lib/json.sh`, all three tracked once at the toolkit ROOT. Every other enforcement hook (`no-push-main`, `pre-commit-test`, `gate-before-merge`, `enforce-agent-contract`, `enforce-delegation`, `deny-secret-reads`, `deny-claude-md-writes`, `deny-hang-shapes`, `model-floor`, `verify-hooks` and `now-brief`) runs from the cct plugin (the Jev pair runs from the optional `cct-jev` plugin), registered by its `hooks/hooks.json` through `hooks/run-hook.sh`, except the Bash and PowerShell guards (`no-push-main`, `deny-secret-reads`, `gate-before-merge`, `pre-commit-test`, `deny-hang-shapes`, `enforce-delegation`), which run inside the two `hooks/dispatch.sh` registrations (v6.0; tables in `docs/architecture.md`); `read-size-gate`, `bash-output-guard`, `agent-budget-warn` and `post-edit-build` run from the optional `cct-guards` plugin, if installed, and `retro-ledger` + `retro-brief` from the optional `cct-learning` plugin, if installed, each through its own `hooks/run-hook.sh`; the gate runner `hooks/run-gate.sh` is called as `cct-gate` |
| `gitignore` | Template for .gitignore (copied or merged by the setup script) |
| `.editorconfig` | Code style for dotnet, dotnet-maui, java, and python variants |
| `rustfmt.toml` + `.prettierrc` | Code style for rust-tauri variant only |

### Branch protection: three layers

1. `hooks/no-push-main.sh` (Claude Code, PreToolUse, registered by the cct plugin): refuses a push Claude types, with advice. Script scanning is best-effort.
2. `hooks/git-pre-push.sh` (git, per clone): refuses every create, update or delete of a protected branch, however the push started, on every remote. Installed by setup and by `bash hooks/git-pre-push.sh --install`; with `core.hooksPath` or an existing `pre-push`, add the chain line the installer prints. `git push --no-verify` is the one deliberate escape.
3. Server-side (recommended): a GitHub ruleset on the default branch with **Require a pull request before merging** and **Block force pushes**. It is the only layer a client cannot skip.

### Always ask paths

Optional line in `PROJECT_CONTEXT.md`. It adds paths that an agent never merges ([Let agents merge](../README.md#let-agents-merge)).

```
- **Always ask paths**: infra/ db/migrations/
```

- Prefixes, separated by blanks or commas. `infra/` covers everything below it.
- It is read from the trunk, so a pull request cannot shorten the list it is checked against.
- A sync never overwrites `PROJECT_CONTEXT.md`. Existing projects add the line by hand.

### Task source and backlog project

Two fields in `PROJECT_CONTEXT.md` say where the backlog lives.

```
- **Task source**: `plan-files`
- **Backlog project**: pit-planner
```

| `**Task source**` | Place | An item is named |
|---|---|---|
| `plan-files` | `## Backlog` in `PROJECT_STATE.md` | `B-12` |
| `github-issues` | the repository's issues | `#12` |
| `open-brain` | open-brain tasks | the full id (`T-12` once open-brain has short numbers) |

- Any other value, or none: agents cannot open or merge a pull request.
- `**Backlog project**` is optional and only `open-brain` reads it. Unset, it is the last part of the origin address.
- The rules for all three places are in `AGENT_TEAM.md`, *Backlog*.
- A sync never overwrites `PROJECT_CONTEXT.md`.

## Variant Details

### General

The simplest starting point, suitable for any language or framework. Its `CLAUDE.md` routes all development work to `cct:coder` (the plugin's six generic agents: Explore, architect, code-reviewer, coder, ops, tester). No post-edit build or code style files; the cct plugin supplies the three git gates on `Bash|PowerShell` (tests before a commit, no push to main, no ungated merge), the SubagentStop pipeline hook, delegation enforcement and a post-compaction `## Now` brief; if `cct-guards` is installed it adds the `Read` cap and the agent tool-call budget, and if `cct-learning` is installed the retro ledger and brief. No language-specific conventions in CLAUDE.md. Use this when your project does not match one of the specialized variants.

### Dotnet

Extends the general template for C#/.NET projects. Its `CLAUDE.md` routes .NET work to `cct:coder`, preferring `dotnet-tools:dotnet-coder` if installed; it adds an `.editorconfig` for code style, and .NET conventions in `.claude/rules/csharp.md` (implicit usings, DI patterns, null-coalescing, `dotnet format` compliance) scoped to `**/*.cs`, `**/*.csproj`, `**/*.props`, `**/*.targets`, and `.editorconfig`. Setup declares `**Post-edit build**: dotnet build --no-restore -v q`, which the `cct-guards` plugin's PostToolUse hook runs, if installed, after every Edit or Write, catching compilation errors immediately. The derived `**Gate**` starts with `dotnet format --verify-no-changes`, so the merge gate fails on format violations.

### Dotnet-MAUI

Extends the dotnet template for .NET MAUI desktop applications. Adds MAUI-specific conventions in `.claude/rules/xaml.md` (CommunityToolkit.Maui references, XAML namespace checks), scoped to `**/*.xaml` and `**/*.xaml.cs`, alongside the shared `csharp.md`. Setup generates a project-level `windows-mcp` entry. SQLite MCP support is optional and configured through `PROJECT_CONTEXT.md` placeholders. Database-related fields (`{{DB_DIRECTORY}}`, `{{DB_FILENAME}}`, `{{DB_PATH}}`) can be left empty if the project does not use SQLite.

### Java

Its `CLAUDE.md` routes Java work to `cct:coder`, preferring `java-tools:java-coder` if installed (Maven/Gradle build discipline). Ships a Java-focused `.editorconfig` for whitespace and indent rules (the project formatter — Spotless, Checkstyle, or google-java-format — is authoritative for Java style). `.claude/rules/java.md` carries the "Code Style (MANDATORY)" block plus Java/Spring conventions (constructor injection, `Optional` for nullable returns, `@ComponentScan` verification), scoped to `**/*.java`, `pom.xml`, `**/build.gradle*`, and `src/main/resources/application.*`. The `java-tools:java-coder` agent uses Bash `mvn`/`gradle` commands directly — no Java-specific MCP tools exist yet. The derived `**Gate**` (`mvn spotless:check clean verify` or `./gradlew spotlessCheck build`) fails the merge gate on a Spotless violation. The setup script accepts `--build-tool` (maven or gradle, default: maven) and `--java-version` (default: 21) to auto-derive build, test, format, and lint commands.

### Python

Its `CLAUDE.md` routes Python work to `cct:coder`, preferring `python-tools:python-coder` if installed (pytest/ruff discipline). Ships a Python-focused `.editorconfig` for whitespace and indent rules. `.claude/rules/python.md` carries the "Code Style (MANDATORY)" block plus Python conventions (type hints, `pathlib`, `logging` over `print`), scoped to `**/*.py`, `pyproject.toml`, `requirements*.txt`, and `ruff.toml`. The `python-tools:python-coder` agent uses Bash `pytest` / `ruff` commands directly; it is not granted the `python-tools` MCP server's tools. Setup writes `**Post-edit build**: none`; the derived `**Gate**` runs `ruff format --check`, `ruff check` and pytest, so the merge gate fails unless all pass. The setup script accepts `--package-manager` (pip, poetry, or uv, default: pip) and `--python-version` (default: 3.12) to auto-derive build, test, format, and lint commands. SQLite MCP support is optional.

### Rust-Tauri

Its `CLAUDE.md` routes Rust/Tauri work to `cct:coder`, preferring `rust-tools:rust-coder` if installed (cargo/clippy/fmt discipline). Ships `rustfmt.toml` and `.prettierrc` for Rust and TypeScript formatting. `.claude/rules/rust.md` (scoped to `**/*.rs`, `rustfmt.toml`, `Cargo.toml`) and `.claude/rules/frontend.md` (scoped to `src/**/*.ts`, `src/**/*.tsx`, `**/*.css`, `.prettierrc`) carry the "Code Style (MANDATORY)" blocks plus the backend/frontend conventions. Setup generates a project-level `windows-mcp` entry for desktop UI testing. Setup derives `**Test**` (`cargo test --manifest-path src-tauri/Cargo.toml`) and writes `**Post-edit build**: none`; the `**Gate**` is yours to set with `--gate-cmd` (e.g. `cargo fmt --check` + `npm run format --check` + the tests).

## Project-Level MCP Matrix

The setup script generates `<project-root>/.mcp.json` per variant at setup time, based on the variant and optional CLI flags. Language/framework MCP servers are **not** registered at user level — they only load in repos that explicitly need them.

| Variant | Always generated | Optional (via flag) | Required flag |
|---|---|---|---|
| general | *(none — file omitted unless flags set)* | `sqlite` | `--sqlite-db-path` |
| dotnet | *(none — file omitted unless flags set)* | `sqlite` | `--sqlite-db-path` |
| dotnet-maui | `windows-mcp` | `sqlite` | - |
| rust-tauri | `windows-mcp` | `sqlite` | - |
| java | *(none — file omitted unless flags set)* | `sqlite` | `--sqlite-db-path` |
| python | *(none — file omitted unless flags set)* | `sqlite` | `--sqlite-db-path` |

**Flag notes:**

- `--mcp-dev-servers-path <path>` — accepted and ignored since v6.1 (setup warns); `dotnet-tools` / `rust-tools` are plugins, enabled per clone by setup when installed.
- `--sqlite-db-path <path>` — optional for any variant. Accepts absolute or relative (resolved against caller CWD).
- `windows-mcp` is hard-coded to `uvx windows-mcp` — assumes `uvx` is on PATH.
- If no entries would be written for a variant, `.mcp.json` is not created.

See `docs/architecture.md` → *MCP Layering* and `mcp-servers/HOWTO.md` → *Project-Level Servers* for rationale and per-server details.

## Placeholder Reference

| Placeholder | Description | Example |
|-------------|-------------|---------|
| `{{PROJECT_NAME}}` | Project name | MyProject |
| `{{PROJECT_NAME_LOWER}}` | Lowercase project name | myproject |
| `{{REPO_URL}}` | GitHub repository URL | https://github.com/user/myproject |
| `{{SOLUTION_FILE}}` | Main build file path (.NET) | MyProject.sln |
| `{{BUILD_COMMAND}}` | Build command | dotnet build MyProject.sln |
| `{{RUN_COMMAND}}` | Run command — **not used by any current template** (0 occurrences under `templates/`; kept for a reintroduced placeholder) | dotnet run --project src/MyProject |
| `{{TEST_COMMAND}}` | Test command | dotnet test |
| `{{FORMAT_COMMAND}}` | Format command | dotnet format |
| `{{LINT_COMMAND}}` | Lint command | dotnet format --verify-no-changes |
| `{{GATE_COMMAND}}` | Gate command (`cct-gate`, the plugin's `hooks/run-gate.sh`, runs it). Chaining is supported — `bash preflight.sh && <real gate>` — and a chained preflight can declare a **terminal** failure (one re-running cannot fix) by printing its remedy to stderr, touching `$RUN_GATE_TERMINAL` and exiting 78. Worked example: [`verification.md`](verification.md#terminal-conditions-in-a-gate-command) | dotnet format --verify-no-changes && dotnet test |
| `{{DEFAULT_BRANCH}}` | **No template file uses it** — nothing fills it on a sync, so a permanent unresolved-placeholder warning was the only thing it earned. Both setup scripts still substitute it and record it in the manifest, so a reintroduced placeholder resolves for a bootstrapped repo. `--default-branch` itself is live: it rewrites `**Protected branches**:`. | main |
| `{{DB_DIRECTORY}}` | Database directory (MAUI) | c:\Users\...\Data |
| `{{DB_FILENAME}}` | Database filename (MAUI) — **not used by any current template**; `setup-project.ps1` still accepts `-DbFilename` and warns when it is absent, which can be ignored | myproject.db |
| `{{DB_PATH}}` | Full database path (MAUI) | c:\Users\...\Data\myproject.db |
| `{{JAVA_VERSION}}` | Java version (Java) | 21 |
| `{{PYTHON_VERSION}}` | Python version (Python) | 3.12 |
| `{{LOG_PATH}}` | Log file location | c:\Users\...\Logs\ |
| `{{WORKTREE_BASE}}` | Git worktree base (defaults to `../.worktrees/<project name>`, resolved against the repo root; convention only — EnterWorktree ignores it; every variant gitignore still covers `.claude/worktrees/`, EnterWorktree's fixed location). Note: `.claude/worktrees/` in `.gitignore` does not stop a flat-config `eslint .` from linting the worktree copies — flat config does not read `.gitignore`; add the path to the config's `ignores` as well (yutraffic). | g:/git/.worktrees |
| `{{TECH_STACK}}` | Technology stack description | .NET 10, MAUI, SQLite |
| `{{MAUI_PROJECT}}` | MAUI project path (MAUI) | src/MyApp.MAUI |
| `{{TEST_PROJECT}}` | Test project path | tests/MyApp.Tests |
| `{{GATE_CHECKED_BRANCHES}}` | Fills `**Gate-checked branches**:` in `PROJECT_CONTEXT.md` — glob list of branches whose merges the gate checks in addition to the protected set. Setup writes `none` (= no branch is gate-checked); edit the key afterwards to opt in | none |
| `{{POST_EDIT_BUILD}}` | Fills `**Post-edit build**:` in `PROJECT_CONTEXT.md`, the command `post-edit-build` (if `cct-guards` is installed) runs after every edit. Derived: `dotnet build --no-restore -v q` for the dotnet variants, `none` (= no post-edit build) for the others | dotnet build --no-restore -v q |

## Template Manifest (v4)

The setup script generates `.claude/template-manifest.json` in each target project (`manifest_version: 4`; older v2 and v3 manifests are migrated by `template_migrate_manifest`). It records:

- **`manifest_version`**: schema version (`4`)
- **`variant`**: which template was applied (general, dotnet, dotnet-maui, rust-tauri, java, python)
- **`templateRepo`**: absolute path to the claude-code-toolkit repo on disk
- **`template_version`** / **`template_commit`**: the toolkit tag and commit the tracked tree matches at setup/sync
- **`requires_server`**: the template-sync server floor (`>=4.1.0`), enforced on every later sync
- **`instructions_file`**: the fixed path `.claude/project-instructions.md` (v4 declaration key). **`agent_grants`** (`.claude/agent-grants.json`) is still written by the v3→v4 migration for older servers, but it is accepted, never required and read by nothing
- **`placeholders`**: the concrete values used during setup (for reverse-mapping by `/cct-helpers:contribute-upstream`, if `cct-helpers` is installed)
- **`files`**: one entry per tracked path — `{"ownership": "template", "hash": "sha256:<hex>"}` for files the template owns (the hash is of the rendered content the server wrote, so a later diff is measurable), `{"ownership": "once"}` for files seeded once and then yours; files the ownership table does not name are yours and have no entry

The full field reference, key order and the historical v2 shape are in [`template-sync.md`](template-sync.md#manifest-v3--v4-claudetemplate-manifestjson).

The manifest is consumed by the **template-sync-tools** MCP server, which powers the `/cct:sync-template` and (if `cct-helpers` is installed) `/cct-helpers:contribute-upstream` skills. See [`template-sync.md`](template-sync.md) for the full workflow.

## Next Steps

- [Setup walkthrough (Windows + Linux/macOS)](setup.md)