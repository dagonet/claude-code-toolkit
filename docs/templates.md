# Template Variants

[Back to README](../README.md)

Which variant fits my project, what does it put there, and what do the fields mean? How to run the setup is in [`setup.md`](setup.md).

## Pick a variant

| Your project | Variant | Coder, if its plugin is installed |
|---|---|---|
| anything else | `general` | `cct:coder` |
| C# and .NET | `dotnet` | `dotnet-tools:dotnet-coder` |
| .NET MAUI desktop | `dotnet-maui` | `dotnet-tools:dotnet-coder` |
| Rust and TypeScript with Tauri v2 | `rust-tauri` | `rust-tools:rust-coder` |
| Java, Maven or Gradle | `java` | `java-tools:java-coder` |
| Python | `python` | `python-tools:python-coder` |

Without the language plugin `cct:coder` does the work. Workflow, agents, permissions and guards are the same in all variants.

### What differs

| | `general` | `dotnet` | `dotnet-maui` | `rust-tauri` | `java` | `python` |
|---|---|---|---|---|---|---|
| Rules in `.claude/rules/` | none | `csharp.md` | `csharp.md`, `xaml.md` | `rust.md`, `frontend.md` | `java.md` | `python.md` |
| Code style | none | `.editorconfig` | `.editorconfig` | `rustfmt.toml`, `.prettierrc` | `.editorconfig` | `.editorconfig` |
| Build after an edit | none | `dotnet build` | `dotnet build` | none | none | none |
| Gate from setup | none, use `--gate-cmd` | format, build, test | format, build, test | `cargo fmt`, `cargo test` | Spotless, build, tests | ruff, pytest |
| MCP server from setup | none | none | `windows-mcp` | `windows-mcp` | none | none |

- **The build after an edit** needs the plugin `cct-guards`. Setup writes the command into `**Post-edit build**`.
- **The gate of `rust-tauri`** covers the Rust side only. Add the frontend with `--gate-cmd`.
- **The backlog** starts in the project file (`plan-files`) in every variant.
- **Java and Python** have no MCP tools for their coders: these use `mvn`, `gradle`, `pytest` and `ruff` directly.

### When a rule file loads

A rule file with `paths:` in its head loads when Claude touches a matching file:

| File | Loads for |
|---|---|
| `csharp.md` | `**/*.cs`, `**/*.csproj`, `**/*.props`, `**/*.targets`, `.editorconfig` |
| `xaml.md` | `**/*.xaml`, `**/*.xaml.cs` |
| `rust.md` | `**/*.rs`, `rustfmt.toml`, `Cargo.toml` |
| `frontend.md` | `src/**/*.ts`, `src/**/*.tsx`, `**/*.css`, `.prettierrc` |
| `java.md` | `**/*.java`, `pom.xml`, `**/build.gradle*`, `src/main/resources/application.*`, `.editorconfig` |
| `python.md` | `**/*.py`, `pyproject.toml`, `requirements*.txt`, `.editorconfig` |

A rule file without `paths:` loads in every session, as `project.md` does.

## What is in a template

The files, their purpose and who owns them are listed in [Files in a project](architecture.md#files-in-a-project). In addition:

| File | Note |
|---|---|
| `.gitignore` | created, or merged into yours |
| `.gitattributes` | keeps line ends as LF. Your own lines go between its markers |
| the code style files | yours after setup; no sync changes them |

Not in a template: agents, skills and hooks. They come from the plugin. An agent of your own goes into `.claude/agents/` and stands beside `cct:<name>`.

### Branch protection: three layers

| Layer | Stops | Way around it |
|---|---|---|
| 1. `hooks/no-push-main.sh`, a hook of the plugin | a push that Claude types | a script can hide one |
| 2. `hooks/git-pre-push.sh`, a git hook in the clone | every push that creates, changes or deletes a protected branch | `git push --no-verify` |
| 3. a GitHub ruleset on the default branch | everything, on the server | none for a client |

- **Layer 2** is installed by setup, or with `bash hooks/git-pre-push.sh --install`. If you already have a `pre-push` hook or `core.hooksPath`, add the line that the installer prints.
- **Layer 3** is yours to switch on: **Require a pull request before merging** and **Block force pushes**.

## Fields in PROJECT_CONTEXT.md

A sync never overwrites this file. Existing projects add a new field by hand. What an absent field or `none` means is in the [key audit](template-sync.md#key-audit-keys-in-project_contextmd).

### Always ask paths

Optional. It adds paths that an agent never merges ([Let agents merge](../README.md#let-agents-merge)).

```
- **Always ask paths**: infra/ db/migrations/
```

- Prefixes, separated by blanks or commas. `infra/` covers everything below it.
- It is read from the trunk, so a pull request cannot shorten the list it is checked against.

### Task source and backlog project

Two fields say where the backlog lives.

```
- **Task source**: `plan-files`
- **Backlog project**: pit-planner
```

| `**Task source**` | Place | An item is named |
|---|---|---|
| `plan-files` | `## Backlog` in `PROJECT_STATE.md` | `B-12` |
| `github-issues` | the repository's issues | `#12` |
| `open-brain` | open-brain tasks | `T-12` |

- Any other value, or none: agents cannot open or merge a pull request.
- `**Backlog project**` is optional and only `open-brain` reads it. Unset, it is the last part of the origin address.
- The rules for all three places are in `AGENT_TEAM.md` → *Backlog*.

### Data folder

```
- **Data folder**: ~/data/pit-planner
```

Optional. Where data goes that is not for the repository; unset, it is `~/cct-data/<project>`. It must lie outside every repository. The archive is set per machine, not here: `cct-data --archive-to`. [What `cct-data` does](../README.md#one-place-for-data).

## Project-level MCP matrix

Setup writes `<project>/.mcp.json` only when there is an entry for it:

| Server | Variants | Needs |
|---|---|---|
| `windows-mcp` | `dotnet-maui`, `rust-tauri`: always | `uvx` on PATH; works on Windows only |
| `sqlite` | any, with `--sqlite-db-path <path>` | a path, absolute or from the folder you call setup in |

The servers for .NET, Rust and Python are [plugins](../README.md#mcp-server-plugins). Where servers belong: [MCP layering](architecture.md#mcp-layering). Each server in detail: [`mcp-servers/HOWTO.md`](../mcp-servers/HOWTO.md).

## Placeholder reference

Setup replaces these in the copied files. Most have a flag of the same name, see [`setup.md`](setup.md#flags).

| Placeholder | Filled with | Example |
|---|---|---|
| `{{PROJECT_NAME}}`, `{{PROJECT_NAME_LOWER}}` | the name | MyProject, myproject |
| `{{REPO_URL}}` | the address on GitHub | https://github.com/user/myproject |
| `{{TECH_STACK}}` | a short description | .NET 10, MAUI, SQLite |
| `{{SOLUTION_FILE}}` | .NET: the solution | MyProject.sln |
| `{{BUILD_COMMAND}}`, `{{TEST_COMMAND}}` | the commands | dotnet build MyProject.sln, dotnet test |
| `{{FORMAT_COMMAND}}`, `{{LINT_COMMAND}}` | the commands | ruff format ., ruff check . |
| `{{GATE_COMMAND}}` | what must pass before a merge, run by `cct-gate`. [A check in front](verification.md#terminal-conditions-in-a-gate-command) is possible | cargo fmt --check && cargo test |
| `{{POST_EDIT_BUILD}}` | the build after an edit, or `none` | dotnet build --no-restore -v q |
| `{{GATE_CHECKED_BRANCHES}}` | more branches whose merges need a passed gate. Setup writes `none` | release/* |
| `{{WORKTREE_BASE}}` | where worktrees go; defaults to `../.worktrees/<project name>` | g:/git/.worktrees |
| `{{LOG_PATH}}` | the log folder, or `none` | logs/ |
| `{{JAVA_VERSION}}`, `{{PYTHON_VERSION}}` | the version | 21, 3.12 |
| `{{MAUI_PROJECT}}`, `{{TEST_PROJECT}}` | MAUI: paths of the projects | src/MyApp.MAUI, tests/MyApp.Tests |
| `{{DB_DIRECTORY}}`, `{{DB_PATH}}` | MAUI with a database: from `--db-path` and `--db-filename`; the second needs both | c:/Data, c:/Data/myproject.db |

- **`--default-branch`** fills no placeholder. It changes the line `**Protected branches**`.
- **Worktrees and Claude Code:** its own `EnterWorktree` always uses `.claude/worktrees/`. The `.gitignore` covers that folder, but ESLint with a flat config does not read `.gitignore`: add the folder to `ignores`.

## The manifest

Setup writes `.claude/template-manifest.json`. It records the variant, the release, your values and a hash for each file that the template owns, so that `/cct:sync-template` can update the project later. It also marks the project as a toolkit project; without it most hooks do nothing. All fields are in [`template-sync.md`](template-sync.md#the-manifest).
