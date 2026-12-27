# Order in the project (B-45, v7.6.0): build plan

Design, approved by the user on 2026-12-27: `docs/plans/2026-12-26-order-design.md`. Tasks 1 to 3 run at the same time, each on its own branch from `feat/order`; Task 4 follows.

## Rules for every task
- KISS. A reading hook is advisory: silent when it cannot answer. A clean-up that is not sure lists and does not remove.
- Test first, rows on both sides, throwaway repositories, `gh` as a stand-in on PATH.
- Texts in the user's style: short sentences, one idea per bullet, no paragraph or cell over 400 characters, nothing said twice.

## Task 1: leftovers
- `hooks/lib/leftovers.sh`: one function finds finished branches and worktrees, used by the line and the command. Local git only.
- **A branch without a worktree is finished** when its last commit is in the trunk, or its pull request was merged with exactly this commit. In the trunk, without such a pull request, but its name still on origin (a long-lived `develop`): yours to decide.
- **One trunk reference**: `origin/<trunk>`; the local trunk only when there is none. An unpushed local main proves nothing.
- **A branch with a worktree is finished** only when it was pushed and its remote branch is gone, or its pull request was merged with exactly this last commit; and the worktree is clean (nothing changed, nothing untracked), not locked, and not the main checkout or the current one. A new branch without own commits in a worktree is work about to start, never a leftover.
- **A worktree stays** also when it holds hidden edits (`skip-worktree`, `assume-unchanged`), ignored files other than known caches and build output, another `.git`, or the current directory of a running program. All of it is read again directly before the removal.
- `bin/cct-clean`, on PATH like `cct-gate`: fetches, asks `gh` for merged pull requests (squash merges), lists what is left over and why: safe to remove, and yours to decide. No network or no `gh`: it says what it could not check and treats that as yours.
- **The list changes only origin's tracking references.** No tag is fetched or pruned. A mirror clone is refused with exit 2.
- **`--do`** removes the safe group and prints one line for each, with the full commit id. A worktree is never removed with force; a branch goes with `git branch -D` directly after a fresh check. When git refuses, its own first line is shown.
- **Long lists**: ten old untracked files and a count.
- `hooks/order-brief.sh`, SessionStart, project class, open polarity: one line only when something is left over, for example `order: 2 branches already in main, 1 finished worktree, 4 untracked files not changed for more than 7 days (cct-clean shows them)`. No network, no deep checks, under 200 ms in a repository with 50 branches.

## Task 2: the docs answer, and unused code
- `hooks/backlog-item-check.sh`, creation of a pull request: when its diff changes no document (`README*`, `docs/`, any `*.md` except `PROJECT_STATE.md`), its text needs a line `Docs: none, <reason>` with a reason of at least two words. Grooming that touches only `PROJECT_STATE.md` is exempt. The refusal names the line to add.
- The gh form reads its body file for this in every mode.
- `agents/code-reviewer.md`: judge whether the docs answer is true; list code that nothing refers to after the change as a warning, never code that is only rarely used.
- `AGENT_TEAM.md`: Merge Protocol runs `cct-clean --do` after a merge, and names the docs line. The size cap stays.
- The sync skill's pull request text carries `Docs: none, template sync`.

## Task 3: this project's documents
- `docs/architecture.md`: readable, with diagrams (mermaid) for the layers, the plugins and the way of one tool call through the hooks. Per-hook detail moves into tables with short cells. The Context Budget table keeps the last four releases; older columns and their paragraphs move to `docs/history.md`. The root `CLAUDE.md` invariant says the same.
- Old plans: every file in `docs/plans/` that nothing outside that folder refers to is removed, except the plans of v7.4.0 and later. `docs/plans/README.md` says in a few lines what is there and how to read a removed plan from git (tag `v7.5.0`).
- `docs/template-sync-migration-contract.md`, `docs/hook-enforcement-ideas.md`, `docs/workflow-audit.md`, `docs/2026-07-19-sync-template-dotnet-findings.md`: removed when nothing refers to them, else shortened to what is still true. `docs/design-rationale.md`: what is still true, short.
- The untracked notes in the main checkout are not touched.

## Task 4: release
- README, verification, templates.md, CHANGELOG, version 7.6.0, backlog; full tests in three configurations, whole-feature review; `cct-clean` run for real in this repository (list first).
