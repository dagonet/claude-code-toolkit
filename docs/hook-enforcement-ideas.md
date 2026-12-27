# What a hook can enforce, and what it cannot

[Back to README](../README.md)

Written in April 2026 as a list of proposals, shortened in v7.6.0 to what still holds. All hooks of today are in [the hook table](architecture.md#hooks). The original text: `git show v7.5.0:docs/hook-enforcement-ideas.md`.

## The limit

A hook sees one tool call: its name, its arguments and the files on disk.

- **It can** refuse a command, a branch, a path, or a commit whose check is red.
- **It cannot** see the conversation, or know what another agent is doing.

A hook that greps a file for a word proves only that the word is there. This is why the plan check was removed in v2.1.

## Not enforced, by nature

| Rule | Why no hook can check it |
|---|---|
| At most three fix rounds per task | nobody counts rounds across agents |
| The team that the tier asks for | a hook sees each spawn alone |
| A plan was really questioned | that happens in the conversation |
| Every acceptance criterion was tested | criteria differ per task |

These stay instructions in `AGENT_TEAM.md`.

## The proposals of April 2026

| Proposal | Today |
|---|---|
| No push to `main` | `no-push-main.sh`, `git-pre-push.sh` |
| Tests before a commit | first rejected; `pre-commit-test.sh` does it, with the project's **Test** command |
| Tests before a merge | first rejected; `gate-before-merge.sh` asks for a pass on this commit |
| Format check before a commit | only when the project puts it into **Test** or **Gate** |
| No force push | refused for protected branches, like every push there; free elsewhere |
| No git or `gh` in the shell | dropped: it blocked 1,240 turns in six weeks and made nothing safer |
| A plan before the first edit | dropped: plans are optional |
| Plan check before a coder starts | built, then removed in v2.1; the task brief replaced it |
