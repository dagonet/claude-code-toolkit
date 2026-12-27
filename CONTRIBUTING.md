# Contributing to Claude Code Toolkit

Thanks for your interest! This page says how to change something here.

## Prerequisites

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) and Git
- Bash; on Windows Git Bash
- Python 3.11 or later for the tests of the sync server: run `bash server/install.sh` once per checkout

## Make a change

1. Fork and clone the repository. Read [the architecture](docs/architecture.md): it says [where things are](docs/architecture.md#repository-structure).
2. Create a branch from `main`. Nobody pushes to `main` directly.
3. Make the change, with a test for changed behavior.
4. Run the checks:

   ```bash
   bash scripts/verify-template-consistency.sh
   bash scripts/test-hooks.sh
   bash scripts/test-server.sh
   ```
5. After a change of the setup script or a template, try it:

   ```bash
   ./setup-project.sh --variant general --project-name TestProject --target-path /tmp/test --dry-run
   ```
6. Commit with a message that says why, and open a pull request.

| You want to change | Where |
|---|---|
| an agent, a skill, a hook | `agents/`, `skills/<name>/SKILL.md`, `hooks/`; for optional plugins the same folders in `plugins/<name>/` |
| a template | `templates/<variant>/`. `AGENT_TEAM.md` and `.claude/settings.json` are the same file in all six: change `general` and copy it |
| the setup | `setup-project.sh` and `setup-project.ps1`, both |
| the documentation | `docs/`. No paragraph, bullet or table row over 400 characters; the consistency check counts |

## Pull requests

- One concern per pull request. Say what changed and why.
- It must work on Windows, Linux and macOS: LF line ends; hooks run on Bash 3.2, `setup-project.sh` needs Bash 4.
- **A change of behavior needs a CHANGELOG entry** with a part "Downstream migration": what changes for a project at the next sync, and what its user must do.

## Versioning

`VERSION` holds the number, and on its second line one sentence about the release. The same number is in:

- `.claude-plugin/plugin.json` and every `plugins/*/.claude-plugin/plugin.json`
- `server/src/template_sync/VERSION`
- the version marker in `skills/sync-template/SKILL.md`
- the install lines `#v<version>` in the documentation

| Change | New number |
|---|---|
| breaks `/cct:sync-template` for existing projects | MAJOR |
| changes the way of working, hooks, agents or templates | MINOR |
| repairs only | PATCH |

The number is raised in the pull request. After the merge, the merge commit gets the annotated tag `v<version>` with a summary; the CHANGELOG has the details.

## Reporting Issues

- Use [GitHub Issues](https://github.com/dagonet/claude-code-toolkit/issues) for bug reports and feature requests
- Include your OS, Claude Code version, and template variant in bug reports
- Check existing issues before opening a new one
