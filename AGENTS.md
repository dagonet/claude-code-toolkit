# AGENTS.md: set up a project with an agent

For an AI coding agent (Claude Code, Codex, Cursor, Copilot) that sets up a new project from this repository for a user.

**Your part:** ask, then call `setup-project.sh` or `setup-project.ps1`. The script does the rest. Never work out build or test commands yourself, and never edit the copied files by hand.

```mermaid
flowchart LR
  P["1. Check<br/>the tools"] --> Q["2. Ask<br/>the user"] --> D["3. Dry run"]
  D --> O{"User<br/>agrees?"}
  O -->|"no"| Q
  O -->|"yes"| R["4. Real run"] --> V["5. Check"]
```

## 1. Check the tools

- `git` is on PATH.
- One shell: Bash 4 or later **with `node` on PATH** for `./setup-project.sh`, or PowerShell 5.1 or later for `.\setup-project.ps1`. If the user is in Git Bash, take `bash`.
- The target folder exists or can be created.
- The plugin `cct` is installed on the machine that will open the project ([README, Install](README.md#install)). Setup works without it, but the project then refuses every tool call.

If something is missing, say what to install and stop. Do not install tools, languages or [optional plugins](README.md#optional-plugins) yourself; the project works with `cct` alone.

## 2. Ask the user

### Variant

If the user is not sure, show this table. Do not guess.

| Variant | For |
|---|---|
| `general` | anything not listed here |
| `dotnet` | .NET 8 or later: backend, console, ASP.NET Core |
| `dotnet-maui` | .NET MAUI |
| `rust-tauri` | Rust with a Tauri desktop app |
| `java` | Java with Maven or Gradle; Spring Boot assumed |
| `python` | Python 3.11 or later with pip, Poetry or uv |

### Always

| Question | Flag |
|---|---|
| Name of the project | `--project-name` |
| Folder of the project. **Always pass it:** without it the script takes the folder it runs in, and it refuses this toolkit | `--target-path` |
| Address of the repository, can come later | `--repo-url` |
| Is there a `CLAUDE.md` to keep? | `--wrap-existing-claude-md` moves it into `.claude/project-instructions.md`. Without the flag it stays and the template's file is skipped |

### Per variant

| Variant | Question | Flag |
|---|---|---|
| `general` | the commands to build, test, format and lint, and one that does all of it for the gate | `--build-cmd`, `--test-cmd`, `--format-cmd`, `--lint-cmd`, `--gate-cmd` |
| `dotnet`, `dotnet-maui` | solution file | `--solution-file` |
| `dotnet-maui` | app project, test project | `--maui-project`, `--test-project` |
| `dotnet-maui` | database folder and file, if there is one | `--db-path`, `--db-filename` |
| `java` | `maven` (default) or `gradle`; Java version (21) | `--build-tool`, `--java-version` |
| `python` | `pip` (default), `poetry` or `uv`; Python version (3.12) | `--package-manager`, `--python-version` |
| `rust-tauri` | nothing | |

- `general` derives nothing. A command without an answer stays as `{{...}}` in the files.
- The five command flags work for every variant and win over the derived command.

### Only if the user brings it up

`--worktree-base`, `--log-path`, `--tech-stack`, `--default-branch`, `--sqlite-db-path`. All flags are in [`docs/setup.md`](docs/setup.md#flags); do not invent others.

## 3. Dry run

Run the command **from the root of this repository**, with `--dry-run`:

```bash
./setup-project.sh --variant java --project-name MyService --target-path ../my-service \
  --build-tool gradle --java-version 21 --dry-run
```

```powershell
.\setup-project.ps1 -Variant python -ProjectName MyApp -TargetPath ..\my-app `
  -PackageManager poetry -DryRun
```

Show the user:

- the files, marked `CREATE`, `OVERWRITE`, `APPEND`, `WRAP` or `SKIP`;
- the list **"Remaining placeholders to fill manually"**. Each one is an answer that is still missing: offer the flag for it.

Then ask whether to go on. If not, change the answers and repeat.

## 4. Real run

The same command without `--dry-run`. If the exit code is not 0, stop and show the message as it is.

## 5. Check

1. `<project>/.claude/` holds `settings.json`, `project-instructions.md`, `template-manifest.json` and `rules/`.
2. `<project>/hooks/` holds `git-pre-push.sh`, `lib/git-cmd.sh` and `lib/json.sh`.
3. `grep -r '{{' <project>` finds nothing in `.claude/`, `CLAUDE.md`, `AGENT_TEAM.md`, `PROJECT_CONTEXT.md` and `PROJECT_STATE.md`.
4. Show the user the `autoMode.environment` lines that the script printed. They belong into the user's own `~/.claude/settings.json`, as the top-level key `autoMode`, never into the project.
5. Suggest that the user runs the build once. Do not run it unasked.

If a check fails, report it as it is. The remedy is the setup script with `--force`, which overwrites files and cannot be combined with `--wrap-existing-claude-md`; offer it.

**No agents, skills or commands in the project?** That is right. They come from the plugin: [what is in a template](docs/templates.md#what-is-in-a-template).

## Do not

- replace placeholders, or edit `.gitignore` or `.mcp.json` by hand: the script does it;
- write `autoMode` into the project;
- install languages or build tools.
