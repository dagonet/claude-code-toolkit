# Merge consent per project: design (B-43, v7.4.0)

Status: approved by the user on 2026-12-26. Part 1 of `docs/plans/2026-12-26-order-and-goal-plan.md`.

**Why.** Agents should land small pull requests without the user waiting for each one. The user gives that consent once per project, and an agent cannot give it to itself.

```mermaid
flowchart LR
  U["User types /cct:merges on"] --> C["Consent, stored outside the project"]
  C --> M{"Agent wants to merge"}
  M -->|"no consent"| X["Refused: the user merges"]
  M -->|"consent"| K{"Tested, reviewed,<br/>newest main, item named?"}
  K -->|"no"| Y["Refused, with the reason"]
  K -->|"yes"| P{"Touches an always-ask path?"}
  P -->|"yes"| X
  P -->|"no"| L["Merged, branch removed,<br/>one line to the user"]
```

## 1. The switch
- `/cct:merges on`, `off` or `status`, typed by the user in a terminal session in the project. Off by default.
- A hook on `UserPromptExpansion` stores the consent and answers itself, with no model call. Measured on 2026-12-26: the event carries the typed command and its argument, and a block shows the hook's text to the user.
- An agent could start a headless or background Claude and pass the command there. The hook therefore accepts `on` in one state only: `CLAUDE_CODE_ENTRYPOINT` is `cli` and `CLAUDE_CODE_SESSION_ATTENDED` is `1`. Neither is enough alone: a background session reports `cli` too, and a headless one inherits the marker. The marker is undocumented; without it the hook refuses.
- `off` and `status` work in every session, since they give nothing. A sub-agent is refused for all three.
- The desktop app and VS Code cannot switch consent on. The user types the command once in a terminal session.
- Stored in the user's home, keyed by the repository address: once per project **and machine**. A shared copy would have to live in the project, where agents can edit it.
- The guards refuse agent writes to that file, and shell commands that name its folder, type the command with `on` or start the hook. This is a guard rail, not a wall: a determined bypass is not the threat model.

## 2. What a merge needs
The existing merge check gets four more conditions. All must hold:
- consent for this project
- the tests passed on exactly this commit (exists today) and the branch contains the newest main, so what was tested is what lands
- a review record for this change (section 3)
- the pull request names its backlog item (exists today)

The tests need a `**Gate**` command, on the main branch and in the checkout. A project without one gets a refusal that says so, and the user merges until there is one. The switch file `.claude/git-guard-off` never opens a pull request merge.

The pull request must target the main branch and stand at exactly this commit; the check asks GitHub for both through the `gh` command, and refuses when it cannot.

Agents merge through the GitHub MCP tool `merge_pull_request`, of whichever GitHub server; every such tool is checked. Every `gh pr merge` is refused: auto mode refused it twice in the last weeks and the tool never, and one way is simpler to guard than two.

Known limits: a change of the pull request's target between the check and the merge lands unseen (a push does not: the call names the judged commit, and GitHub refuses another one), and so does a merge through a tool of another kind (`gh api`, a script, the web page), or a direct write to the main branch with the MCP tools `push_files` and `create_or_update_file`.

## 3. The review record
- The code reviewer states its verdict on one line: `Approved: <commit>` after it read the whole change and has no critical finding and no warning, `Not approved: <commit>` when it has one, even after a partial review. A partial review without such a finding states neither.
- A hook stores the record next to the test result on `Approved`, and removes it on `Not approved` or when an approval also lists a critical finding or a warning. It never guesses the verdict from the prose: no line, several or an unreadable one changes nothing.
- The record belongs to the change, not the commit number: it survives a rebase that changes nothing in the diff, and is void after any new change. Line numbers and the unchanged lines around a change are part of the diff, so a rebase that moves a changed block or changes a line next to it needs a new review.
- `PROJECT_STATE.md` is left out of the record when other files change too: in a plan-files project every pull request edits it, and a conflict there would void an honest approval.

## 4. What always stays with the user
- Pull requests that touch an always-ask path: Claude settings, `.mcp.json`, hooks (`hooks/`, `.claude/hooks/`, `plugins/*/hooks/`), `.claude-plugin/`, `plugins/*/.claude-plugin/`, `.github/`, `PROJECT_CONTEXT.md`, and the version file (a release). Ordinary code such as `src/hooks/` does not ask.
- A project can add files and folders with `**Always ask paths**` in `PROJECT_CONTEXT.md`. An empty field, or an entry that is not a plain relative path, refuses every merge until it is corrected.
- Pull requests that target another branch than the main one.
- By rule, not by hook: publishing a release, irreversible deletion, spending money, going live.

## 5. Consequences
- Projects whose agents merge today are refused until the user types the command there once. The machine needs `gh`, signed in.
- In this toolkit most fixes touch hooks, so many pull requests stay with the user. Docs, tests, skills and scripts do not.
- Codex sessions have no such command: agents there never merge. Known gap.

## Considered and dropped
- **Consent in a project file:** an agent could change it, and auto mode ignores permissions in project files.
- **GitHub's own protection and auto-merge:** not available for private repositories on the current plan.

## Done when
- In this toolkit an agent merges a small docs pull request alone.
- Each missing condition refuses, with one test row each, and so does a headless session that tries to switch consent on.
