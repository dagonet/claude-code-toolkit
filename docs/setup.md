# Set up a project

[Back to README](../README.md)

How to run `setup-project` for a project. First: [what you need](getting-started.md) and [which variant fits](templates.md#pick-a-variant).

```mermaid
flowchart LR
  C["Clone the toolkit"] --> D["Run setup<br/>with --dry-run"]
  D --> R["Run it for real"]
  R --> F["Fill what is<br/>still open"]
  F --> V["Check:<br/>cct-gate"]
```

## Run it

Go to your project folder, or name it with `--target-path`. The scripts for Bash and PowerShell do the same.

**Bash (Linux, macOS, Git Bash):**

```bash
~/repos/claude-code-toolkit/setup-project.sh --variant python \
  --project-name "MyApp" \
  --repo-url "https://github.com/user/myapp" \
  --package-manager poetry --python-version 3.12 \
  --dry-run
```

**PowerShell (Windows):**

```powershell
C:\repos\claude-code-toolkit\setup-project.ps1 -Variant python `
  -ProjectName "MyApp" `
  -RepoUrl "https://github.com/user/myapp" `
  -PackageManager poetry -PythonVersion 3.12 `
  -DryRun
```

Look at the preview, then run it without `--dry-run`. If Bash says "permission denied": `chmod +x setup-project.sh`.

### What to add per variant

| Variant | Flags | Without them |
|---|---|---|
| `general` | `--build-cmd`, `--test-cmd`, `--format-cmd`, `--lint-cmd`, `--gate-cmd` | the commands stay open |
| `dotnet` | `--solution-file MyApi.sln` | the commands stay open |
| `dotnet-maui` | `--solution-file MyApp.sln`, with a database `--db-path <folder>` and `--db-filename <file>` | the same |
| `rust-tauri` | none needed | |
| `java` | `--build-tool gradle`, `--java-version 21` | Maven, 21 |
| `python` | `--package-manager poetry` or `uv`, `--python-version 3.12` | pip, 3.12 |

### What it does

1. It copies the files of the variant and puts your values in.
2. It creates `.gitignore`, or merges it into yours.
3. It installs the `pre-push` hook, switches on `dotnet-tools` or `rust-tools` for this clone if you have them, and, where the variant needs one, writes `.mcp.json`.
4. It writes `.claude/template-manifest.json`.
5. It names what you still have to fill in.

Files that already exist stay as they are, unless you say `--force`.

## Flags

PowerShell writes the same names as `-PascalCase`: `--dry-run` is `-DryRun`.

| Flag | Purpose |
|---|---|
| `--dry-run` | shows what would be copied and what would stay open. Writes nothing |
| `--target-path <folder>` | the project, when you are not in it |
| `--build-cmd`, `--test-cmd`, `--format-cmd`, `--lint-cmd`, `--gate-cmd` | set a command, for every variant. They win over what the variant derives |
| `--default-branch <name>` | the trunk. Without it: the default branch of `origin`, else the current branch, else `main` |
| `--wrap-existing-claude-md` | moves your `CLAUDE.md` into `.claude/project-instructions.md` and writes the one of the template. Not together with `--force` |
| `--force` | overwrites existing files |
| `--sqlite-db-path <path>` | adds an MCP server for this database |
| `--tech-stack`, `--log-path`, `--worktree-base`, `--maui-project`, `--test-project` | fill the [placeholder](templates.md#placeholder-reference) of that name |

**Careful with `--wrap-existing-claude-md`:** if `.claude/project-instructions.md` exists already, nothing is moved and your old `CLAUDE.md` is overwritten. Save it first.

## Notes per platform

- **Windows:** PowerShell 5.1 or 7. Paths of MCP servers usually have backslashes, all others may have forward slashes.
- **Linux and macOS:** the `windows-mcp` entry of `dotnet-maui` and `rust-tauri` does not start there and does no harm. For tests in a browser use the Playwright plugin.
- **.NET MAUI** builds desktop apps for Windows. On Linux or macOS the variant helps with structure and logic, not with tests of the interface.

## By hand?

Not supported. Most hooks do nothing without `.claude/template-manifest.json`, and only the setup script and `/cct:sync-template` write it.

## Next

[Check the new project](verification.md#check-a-new-project).
