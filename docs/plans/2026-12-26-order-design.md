# Order in the project: design (B-45, v7.6.0)

Status: approved by the user on 2026-12-27, including the removal of the old plans. Part 3 of `docs/plans/2026-12-26-order-and-goal-plan.md`.

**Why.** Finished branches, forgotten worktrees and outdated documents pile up quietly. The project should say so by itself, and clean up what is safe to remove.

```mermaid
flowchart LR
  M["Pull request merged"] --> C["cct-clean removes<br/>branch and worktree"]
  P["Pull request opened"] --> D{"Docs changed,<br/>or a reason given?"}
  D -->|"no"| X["Refused, says what is missing"]
  D -->|"yes"| R["Reviewer checks the answer"]
  S["Session start"] --> L["One line, only when<br/>something is left over"]
```

## 1. The line at session start
- Shown only when something is wrong, for example:
  `order: 2 merged branches, 1 finished worktree, 4 untracked files older than 7 days (cct-clean shows them)`
- Local git only: no network, no delay.

## 2. `cct-clean`
- Without an option it lists what is left over, and why. With `--do` it removes the safe part.
- **Safe:** a branch whose last commit is in the trunk, or that belongs to a merged pull request with exactly this commit (needed for squash merges); its worktree, when nothing in it is changed or untracked; local references to remote branches that are gone.
- **Never removed, only listed:** everything else, above all unmerged commits, changed or untracked files, stashes.
- Agents run it after every merge. The user can run it any time.

## 3. Documents with every pull request
- A pull request changes a document, or its text has a line `Docs: none, <reason>`.
- The check sits in the existing pull request check and costs no extra call. Documents are `README*`, `docs/`, `*.md`, except the backlog file.
- The reviewer judges whether the answer is true. A check cannot.

## 4. Code nobody uses
- The reviewer lists code that nothing refers to after the change, as a warning.
- "Rarely used" is not "unused": nothing is removed because it is used little.

## 5. This project goes first
- `docs/architecture.md` (102 KB, 42 walls of text) becomes a readable document with diagrams; details move next to the code.
- Plans that nothing refers to leave the main branch: 81 of 92 on 2026-12-26. Git keeps them, and a short list says how to find them.
- Four outdated documents are updated or removed.
- Ten untracked notes from October in the server's checkout: the user decides per file.

## Consequences
- Each pull request without a change to the documents needs one more line.
- Consumer projects get the line and `cct-clean` with the sync. Nothing is removed there until somebody runs it.

## Considered and dropped
- **Cleaning by itself at session start:** a surprise removal is worse than a leftover.
- **Documents forced into every pull request:** that breeds filler text.

## Done when
- This project shows no `order:` line, and a pull request without a docs answer is refused.
