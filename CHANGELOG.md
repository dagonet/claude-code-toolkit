# Changelog

## v7.8.0 — 2026-12-27

Minor. Large data can move to a NAS or a second drive and come back. Backlog item: B-55. [Design](docs/plans/2026-12-27-archive-design.md) and [plan](docs/plans/2026-12-27-archive-plan.md).

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. Of the template files only `AGENT_TEAM.md` changed; no manifest, ownership or server rule did. The sync server needs no reinstall.

### Added
- **`cct-data --archive-to <folder>`:** the archive of this machine, one for all projects, on another drive. A marker file in it tells a connected NAS from an empty mount point.
- **`cct-data --archive <entry>` and `--fetch <entry>`:** copy, compare every file by SHA-256, note the new place in the index, and only then remove the original. [What it says, and what to do](docs/verification.md#the-archive-of-cct-data-v780).
- **`INDEX.md`** knows a column `where`. Archived entries are listed, and not called missing while the archive is not connected. Old indexes stay valid.
- **`cct-data`** shows the free space and the five largest entries.
- **At session start,** in a project with a data folder, the line `data:` says when less than a tenth of that folder's drive is free, at most 100 GB.

### Changed
- **A set `**Data folder**` that is not there, or is empty,** makes `cct-data` ask for its drive. Before, it offered a new folder.
- **`AGENT_TEAM.md`:** moving data to the archive or back needs the user's yes for each entry.

### Known gaps
- An archive is not a backup: after the move it holds the only copy.
- The comparison may read a file from this machine's memory instead of the NAS's disk.
- What is written into an entry in the last moment, between the final check and the removal of the original, is lost.
- After a hard kill the lock may have to be removed by hand; on macOS and Windows always. The message names it.
- Two cloned machines with the same name and the same machine id are not told apart.
- Links, special files and repositories are refused. Hard links become separate files, extended attributes are not kept.
- A running program that uses an entry is seen on Linux only.
- A NAS that changes times later, or adds files of its own to the copy, stops every move. Nothing is lost, but the archive cannot be used there.
- Not tried on a real NAS yet, nor on Windows or macOS.

### Downstream migration
1. Note your `@dagonet` plugins. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v7.8.0`.
   Install `cct@dagonet` and each noted plugin again, then restart every session. On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run.
2. Run `/cct:sync-template` in each project.
3. Only if you want an archive: `cct-data --archive-to <folder on another drive>`, once per machine.

### Measured
On 592bad7, on the Linux server; the commit after it changes only documents and lowers one number of check 91.
- **`scripts/test-hooks-parser-matrix.sh`, 1172 s:** node 9160, 0, 6; python3 8576, 0, 530; jq 8291, 0, 813 (passed, failed, skipped).
- **`scripts/test-server.sh`:** 664 passed, 9 skipped. **`scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED.
- **Safety review of the moving code:** sent back twice, each time for a way to lose an original. `Approved` in the third round: about 9,500 kills, interrupts and injected faults without a loss.
- **For real:** 1,510 files, 442 MB, from the disk to `/dev/shm` and back: identical in SHA-256, size, time and rights. Also with the archive not connected, with a 200 MB drive that ran full, and killed while copying.
- **Not run:** a real NAS, Windows, macOS.

## v7.7.0 — 2026-12-27

Minor. Data gets one place per project, and texts get a length limit. Backlog items: B-46, B-52, B-53. [Design](docs/plans/2026-12-27-data-design.md) and [plan](docs/plans/2026-12-27-data-plan.md).

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. Of the template files only `AGENT_TEAM.md` changed; no manifest, ownership or server rule did. The sync server needs no reinstall.

### Added
- **`cct-data`:** one [data folder per project](README.md#one-place-for-data), outside the repository, with an index. `--clean` removes only entries in its `tmp/` that did not change for 14 days and that nothing uses.
- **`cct-data --inventory`:** sizes and ages of what grows on this machine. It removes nothing.
- **Consistency check 91:** no paragraph, bullet or table row over 400 bytes in the documents. Older exceptions are counted, and their number may only go down.
- **Consistency check 92:** every project hook of the plugin is registered in this repository or left out with a reason.

### Changed
- **Answers** in the report style `pm-report` have at most about 150 words and one table, unless you ask for more.
- **Pull requests:** at most 200 words. The check gives a note over 300, never a refusal.
- **`AGENT_TEAM.md`:** data that is needed again but is not for the repository goes into the data folder, with a row in its index.
- **At session start** a second line, `data:`, names data without a row and data past its date.
- **Thirteen documents** are written anew, 108 KB instead of 256. About two dozen statements that were no longer true are corrected.

### Fixed
- **Setup** refuses when its target is the toolkit itself. The Bash script also refuses at the start without `node`; before, it stopped half-way.
- **The place of `autoMode`:** setup and the drift check named `permissions.autoMode.environment`; the key is `autoMode.environment`.
- **`/cct-helpers:commit` and `/cct-helpers:contribute-upstream`** know the status names of manifest v3 and v4. Before, they found nothing. The second one no longer makes a call that the server refuses.
- **`enforce-agent-contract`** removes its own markers in the temporary folder after two days.
- **`enforce-agent-contract` accepts concerns below the word `Concerns:`** (B-53). The agent files ask for one line each, and a third of the coder reports has them there. Where the check runs, such a report was sent back once. A bold `**Concerns:**` with nothing behind or below it no longer passes.
- **This repository runs `enforce-agent-contract` and `goal-note`** (B-52). Without a template manifest the plugin's project hooks are silent here. So no approving review was recorded, an agent merge would have been refused, and a typed `/goal` was not carried into the backlog. Other projects were not affected.

### Known gaps
- `cct-data` sees running programs only on Linux, and only your own. It does not see that a Python environment is in use.
- `skills/sync-template/SKILL.md` still has its long paragraphs (B-49).
- No check judges whether a text is good, only whether it is long.
- Data that is moved to another drive shows as missing in the index, there is no warning when a drive gets full, and a data folder on a drive that is not connected reads as "no data folder" (B-55).
- A data folder on a disk that does not answer delays the start of a session, by at most 10 seconds.
- The PowerShell script's new refusal is not tested yet: there is no PowerShell on the server.

### Downstream migration
**Nothing existing is moved or deleted.**
1. Note your `@dagonet` plugins. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v7.7.0`.
   Install `cct@dagonet` and each noted plugin again, then restart every session. On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run.
2. Run `/cct:sync-template` in each project.
3. When a project has data: `cct-data --init`, move it there, and add its rows.

### Measured
On 4c92a10, on the Linux server; the commit after it changes only documents.
- **`scripts/test-hooks-parser-matrix.sh`, 778 s:** node 8857, 0, 6; python3 8273, 0, 530; jq 7988, 0, 813 (passed, failed, skipped).
- **`scripts/test-server.sh`:** 664 passed, 9 skipped. **`scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED.
- **Reviews:** the command, the documents (two reviewers), the whole, then B-52 and B-53. Each was sent back at least once; the last verdicts on the whole and on the two fixes are `Approved`.
- **For real:** `cct-data` and `cct-data --inventory` on the server. The changed contract check with four agents on Claude Code 2.1.358: 0 of 4 reports sent back, 4 of 4 with v7.5.0. `--clean` and `--init` ran only with a throwaway home folder.
- **Not run:** Windows, macOS.
- **Self-review:** one [report](docs/self-review/2026-12-27.md) for v7.4.0 to v7.7.0. Its items 1 and 2 are fixed here, the others wait for a decision.

## v7.6.0 — 2026-12-27

Minor. The project stays in order by itself: finished branches and worktrees are cleaned up, and every pull request answers for its documents. Backlog item: B-45. [Design](docs/plans/2026-12-26-order-design.md) and [plan](docs/plans/2026-12-27-order-plan.md).

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. Of the template files only `AGENT_TEAM.md` changed; no manifest, ownership or server rule did. The sync server needs no reinstall.

### Added
- **`cct-clean`** lists finished branches and worktrees; `cct-clean --do` removes them. What could lose work stays and is [listed with its reason](docs/verification.md#cct-clean-v760).
- **`hooks/order-brief.sh`:** one line at session start, only when something is left over. Local, under 0.1 s with 50 branches.
- **The docs answer.** A pull request that changes no document needs a line `Docs: none, <reason>`. Pull requests that only sort the backlog are exempt.

### Changed
- **The reviewer** judges the docs answer, and lists code that a change adds or leaves without a caller.
- **`AGENT_TEAM.md`:** the main session runs `cct-clean --do` after a merge, and pull requests name the docs line.
- **`docs/architecture.md`** is written anew: 21 KB instead of 104, with diagrams. About a dozen statements that were no longer true are corrected.
- **The Context Budget table** keeps the newest four releases; older columns are in `docs/history.md`.

### Removed
- **42 old plans** that nothing outside `docs/plans/` refers to, except perhaps this file. [How to read one](docs/plans/README.md).

### Fixed
- **`docs/verification.md`** said that `git merge --ff-only` is allowed on a protected branch. It has been refused since v3.0.2; `git pull --ff-only` is the way to catch up.

### Known gaps
- `cct-clean` sees a running program only where the system shows its folder (`/proc`). Elsewhere it says that it could not check.
- It does not delete branches on GitHub, and does not mention a merged one that is still there. GitHub can do it: repository settings, "Automatically delete head branches".
- The templates do not pre-approve `cct-clean`, so Claude may ask before it runs.
- The docs check cannot tell whether the changed document is the right one. The reviewer judges that.

### Downstream migration
1. Note your `@dagonet` plugins. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v7.6.0`.
   Install `cct@dagonet` and each noted plugin again, then restart every session. On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run.
2. Run `/cct:sync-template` in each project.
3. Look at `cct-clean` once in each project before the first `cct-clean --do`.

### Measured
On de7f000, on the Linux server; the commit after it changes only documents.
- **`scripts/test-hooks-parser-matrix.sh`, 761 s:** node 8698, 0, 6; python3 8128, 0, 517; jq 7843, 0, 800 (passed, failed, skipped).
- **`scripts/test-server.sh`:** 664 passed, 9 skipped. **`scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED.
- **Reviews:** three parts, then the whole. Each was sent back at least once; the last verdict is `Approved`.
- **`cct-clean` for real:** the plain list in this repository. `--do` ran only in throwaway repositories.
- **Not run:** Windows, macOS.
- **Self-review:** one report for v7.4.0 to v7.7.0, with v7.7.0.

## v7.5.0 — 2026-12-26

Minor. The backlog follows your goal: type `/goal`, and the next task is the one that brings it closer. Backlog item: B-44. [Design](docs/plans/2026-12-26-backlog-goal-design.md) and [plan](docs/plans/2026-12-26-backlog-goal-plan.md).

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. Template files changed, but no manifest, ownership or server rule did. The sync server needs no reinstall.

### Added
- **A third place for the backlog: `open-brain`,** beside GitHub issues and the project file. One set of rules: five states, priorities 1 to 5.
- **The goal.** A typed `/goal <text>` tells the agent to record it, derive the items and sort them. [How it works](README.md#a-backlog-that-follows-your-goal).
- **`hooks/backlog-finish.sh`:** after a merge by an agent, open-brain items are set to `done`. You merged on the website? Tell the agent, and it finishes the item.
- **`hooks/lib/backlog.sh`:** one reader for all three places.
- **`**Backlog project**`,** an optional field in `PROJECT_CONTEXT.md` ([docs](docs/templates.md#task-source-and-backlog-project)).

### Changed
- **The session line** is the same for all three places: goal, items per state, next item, what is wrong. It replaces the untriaged counts ([fields](docs/verification.md#the-session-line)).
- **The item check** knows open-brain: a trailer `Item: <id>`, for an existing, unfinished item.
- **GitHub merges** are checked too: the merge must close an open issue, or the body say `Item: none`, and it must not close the goal ([refusals](docs/verification.md#refusals-of-the-item-check)).
- `AGENT_TEAM.md`: new *Backlog* rules and mode table. `skills/sprint` follows them.
- The follow-ups note asks for priority 4, unless an item brings the goal closer or is urgent.
- The self-review counter counts the new refusals.

### Fixed
- **The GitHub MCP tools that write to a branch are guarded** (B-47): `push_files`, `create_or_update_file` and `delete_file`, from any server, are refused on a protected branch, like a push, and when they name no branch. This closes the v7.4.0 known gap for these tools; `gh api` stays unguarded.

### Known gaps
- The guard for the GitHub write tools does not see `update_pull_request_branch`, nor the trunk of another repository that is not called main or master.
- A project that still registers `no-push-main` itself (templates before v5) keeps its old matcher: sync it.
- The project file is right only after a merge. It suits small projects.
- An issue's author can still change the title of a labelled issue. It may then appear as the next item.
- A typed `/goal` in Codex is not measured, so the goal note does not run there. `backlog-finish` does not run there either.
- The time limit on `gh` and `brain` (`timeout`) cannot stop a child process that ignores it.
- open-brain needs its version with short numbers (`T-12`, dagonet/open-brain#139). With an older one an item is named by its full id.

### Downstream migration
**Nothing moves by itself. Your items stay where they are.**
1. Note your `@dagonet` plugins. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v7.5.0`.
   Install `cct@dagonet` and each noted plugin again, then restart every session. On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run.
2. Run `/cct:sync-template` in each project.
3. GitHub projects: the labels are `goal`, `in progress`, `waiting`, and `priority:1`, `priority:2`, `priority:3`, `priority:4`, `priority:5`.
   Agents create a missing label when an item first needs it. Until you label them, open issues count as without priority.

**To change a project's place,** in three steps:
1. Set `**Task source**` in `PROJECT_CONTEXT.md` (and `**Backlog project**` for open-brain, if the name differs).
2. Move the open items by hand.
3. Delete them in the old place.

### Measured
On c5f4e50, on the Linux server; the commit after it changes only documents.
- **`scripts/test-hooks-parser-matrix.sh`, 688 s:** node 8444, 0, 6; python3 7874, 0, 517; jq 7589, 0, 800 (passed, failed, skipped).
- **`scripts/test-server.sh`:** 664 passed, 9 skipped. **`scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED.
- **Reviews:** three parts, then the whole. Each part was sent back once; the last verdict is `Approved`.
- **Not run:** Windows, and a live session with `/goal`. Both follow after the installation.
- **Self-review:** one report for v7.4.0 to v7.7.0, with v7.7.0.

## v7.4.0 — 2026-12-26

Minor. Agents can now merge a pull request without you, in projects where you allow it. Backlog items: B-43, B-41. [Design](docs/plans/2026-12-26-merge-consent-design.md) and [plan](docs/plans/2026-12-26-merge-consent-plan.md).

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. Template files changed, but no manifest, ownership or server rule did. The sync server needs no reinstall.

### Added
- **`/cct:merges on`, `off`, `status`.** You type it, once per project and machine. `on` works only in a terminal session you are sitting at. [How it works](README.md#let-agents-merge).
- **The merge check.** An agent merge needs consent, a gate pass on exactly this commit, the newest trunk, the trunk as target, a review approval and the backlog item.
- **The review record.** `cct:code-reviewer` states `Approved: <commit>` or `Not approved: <commit>`. A rebase keeps the approval as long as the changed lines, their position and the lines next to them stay the same. Edits to `PROJECT_STATE.md` do not count when other files change too.
- **`**Always ask paths**`**, an optional line in `PROJECT_CONTEXT.md` ([docs](docs/templates.md#always-ask-paths)). This repository sets `user-level-reference/ templates/ agents/ plugins/`.
- **Deny rule** `Edit(~/.claude/cct/**)` in the six template settings and the user-level reference.

### Changed
- Agents merge only with the GitHub MCP tool `merge_pull_request`. The call names the commit (`expectedHeadSha`), so a push in the last second cannot slip in. Every `gh` merge, every auto-merge and `--admin` are refused.
- `.claude/git-guard-off` no longer opens a pull request merge. It still opens commits, local merges, pushes and new pull requests.
- `AGENT_TEAM.md` and `CLAUDE.md`: the merge protocol says who merges. A merge by an agent needs a review, also for T1.
- The report check reads hand-backs: a report sent with `SubagentHandback` is judged like a text report. Coders and reviewers may be prompted differently than before.
- The self-review counter counts the new refusals.
- `scripts/test-hooks.sh` runs in ten parts side by side with `TEST_HOOKS_JOBS=10`, and by default under the gate. Here: about 5 minutes instead of 29. Windows stays serial.

### Fixed
- **B-41:** the rule that protects the root `CLAUDE.md` compared path text only. A write through a symlinked folder or file passed. It now asks the filesystem. `AGENTS.md` stays editable under Codex when `CLAUDE.md` links to it.

### Known gaps
- Codex has no `/cct:merges`: agents there never merge.
- The desktop app and VS Code cannot switch consent on.
- The switch relies on an undocumented variable, `CLAUDE_CODE_SESSION_ATTENDED`. If Claude Code drops it, `on` is refused everywhere.
- This is a guard rail, not a wall. A determined bypass is not covered.
- No guard sees `gh api`, or the GitHub MCP tools `push_files` and `create_or_update_file`, which can write to the trunk directly (B-47).
- The merge check runs only in projects set up from the templates.
- Releases, irreversible deletion, spending and going live stay with you by rule, not by hook.
- In this repository most fixes touch hooks, so many pull requests stay with you.
- B-41 still does not see a hard link under another name, a link to a `CLAUDE.md` that does not exist yet, some relative links, or `..` after a linked folder under Codex.

### Downstream migration
**Agents that merge today stop until you type `/cct:merges on` once. `gh` merges by agents end for good.**
1. Note your `@dagonet` plugins. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v7.4.0`.
   Install `cct@dagonet` and each noted plugin again, then restart every session. On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run.
2. Run `/cct:sync-template` in each project: `AGENT_TEAM.md`, `CLAUDE.md` and `.claude/settings.json` changed. You merge that sync pull request yourself.
3. Add `Edit(~/.claude/cct/**)` to `permissions.deny` in `~/.claude/settings.json`, as in the reference.
4. Sign in to `gh` (`gh auth status`). If `origin/HEAD` is missing, run `git remote set-head origin -a`.
5. Check that `PROJECT_CONTEXT.md` has a `**Gate**` command, on the trunk too. Without one agents cannot merge, and you merge until there is one.
6. In a terminal session in the project, type `/cct:merges on`.
7. Optional: add `**Always ask paths**` to the project's `PROJECT_CONTEXT.md`. A sync does not add it.

### Measured
On a7cb5a4, on the Linux server; the commit after it changes only documents.
- **`scripts/test-hooks-parser-matrix.sh`, 629 s:** node 8100 passed, 0 failed, 6 skipped; python3 7691, 0, 356; jq 7406, 0, 639.
- **`scripts/test-server.sh`:** 664 passed, 9 skipped. **`scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED.
- **`hooks/run-gate.sh`:** green in 338 s, with the suite in parts.
- **Reviews:** each part, then the whole feature. The first versions of all three parts were sent back; the last verdict is `Approved`.
- **Not run:** Windows. A live merge by an agent follows after the installation.
- **Self-review:** one report for v7.4.0 to v7.7.0, with v7.7.0 (the user's decision of 2026-12-26).

## v7.3.0 — 2026-12-23

Minor. The toolkit's guard rails now also run in OpenAI Codex, on Linux and on a Windows PC. One setup script prepares the Codex home, a launcher runs the plugins' own hooks under Codex from one machine-level `hooks.json`, and the drift probe checks it. Nothing changes for a Claude Code session. No backlog item: this is a feature release. Design, plan and the Codex measurements (M1-M17): `docs/plans/2026-12-19-codex-sessions-design.md`, `docs/plans/2026-12-19-codex-sessions-plan.md` and `docs/plans/2026-12-19-codex-measurements.md`.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. No template changed and no server source changed (only the mirrored `server/src/template_sync/VERSION`), so the sync server needs no reinstall. The sync-template `SKILL.md` marker and `server/src/template_sync/VERSION` move to v7.3.0 because consistency checks 21c-2g and 44 require them to equal `VERSION`.

### Added
- **`scripts/codex-setup.py`, the one Codex-side install step** (Python 3.11+, standard library only; never prints environment values). It writes, in the Codex home (`--codex-home`, else `$CODEX_HOME`, else `~/.codex`): one `agents/<name>.toml` per toolkit agent type (the model per rung comes from `scripts/lib/codex-models.json`: haiku `gpt-6-luna`, sonnet `gpt-6.2-sol`, opus `gpt-6.3-astra` at medium effort, fable `gpt-6.3-astra` at high); `AGENTS.md`, the user-level `CLAUDE.md` as the Linux installer renders it (on Windows, the reference as is) plus the `pm-report` rules (Codex has no output styles); two toolkit-owned tables in `config.toml` (the `git-tools` server's `disabled_tools`, which hides `git_push`, `git_commit`, `git_reset`, `git_rebase`, `git_revert`, and `[sandbox_workspace_write]` `writable_roots`: each clone's `.git`, the `.worktrees` folder and the hook marker folder `/tmp/cct-<uid>`; every other byte of the file is kept and a backup is made first); and the hook launcher shim `cct/launch.sh`. With the `codex` CLI on PATH it also adds the `dagonet` marketplace and installs `cct`, `cct-guards`, `git-tools` and `github-tools`. `--git-root DIR` says where the repos and the `.worktrees` folder live (default `~/git`) and is remembered in `<home>/cct/git-root` on every OS: a later run or `--check` without `--git-root` uses it, so pass it again to change it. `--check` changes nothing and prints one `drift:` line per difference. `--print-root-steps` prints the one root command (below). `CCT_MARKETPLACE` replaces the marketplace source for trials.
- **`bash scripts/install-user-level-linux.sh --codex`** runs that script after the Claude steps, then prints the sudo line for the root step when `/etc/codex/hooks.json` is absent or differs, and stops: sudo needs a real terminal and the installer never runs it. Without `--codex` nothing about Codex is touched.
- **The launcher, `hooks/codex-launch.py`.** Codex trusts only a machine-level hooks file, so that file calls the launcher once per event (SessionStart, PreToolUse, PostToolUse, SubagentStop, SessionEnd). The launcher reads the newest cached version of every enabled `dagonet` plugin, runs each registration of that event whose matcher matches and merges the answers by Claude's contract; a refused tool call leaves as exit 2 with the reason on stderr; on other events a JSON block is passed on as JSON with exit 0, and a registration's own exit 2 passes through as exit 2. The plugins' `hooks.json` files stay the only registration source, so the root file never changes after the one-time step and a plugin update needs no new trust.
- **`hooks/codex-context.sh`** (SessionStart, only under Codex): sends `CLAUDE.md`, `.claude/project-instructions.md` and the unscoped `.claude/rules/*.md` of the project as session context, because Codex reads none of them. Codex cuts the middle out of a long hook text (M16), so above 8,000 bytes the text opens with a line that names the files, with their sizes, and says to read them in full. A project's own `AGENTS.md` is still read by Codex as usual; no file is written into a project.
- **Codex-aware guards.** The shell, merge, spawn and path guards decide on Codex's payload shapes as they do on Claude's, including every file of an `apply_patch` patch and the `collaborationspawn_agent` spawn tool; `model-floor` refuses a Codex spawn that names no model and no agent file of its own; `enforce-agent-contract` checks Codex sub-agents. `scripts/lib/codex-guards.txt` lists every registered hook script as `applies` or `n/a` with a reason, and consistency check 90 keeps that list and the `codex:` rows of `scripts/test-hooks.sh` in step.
- **User-only skills stay user-only in Codex.** `sprint`, `sync-template`, `commit`, `contribute-upstream`, `jev` and `retro-review` get `agents/openai.yaml` with `allow_implicit_invocation: false`; Codex users start them with `$name`. Consistency check 89 requires that file for every user-only skill.
- **Drift probe:** `scripts/verify-user-level-drift.sh` gains a Codex section, run only on a machine with `codex`: `codex-setup.py --check`, the four Codex plugins installed and enabled at `VERSION`, and the machine-level `hooks.json` equal to what `--print-root-steps` installs. An absent or different file is drift, because then no Codex rule runs at all.
- **Windows PC.** The same `codex-setup.py` runs from Git Bash. The hook commands call Git's `<Git>\bin\bash.exe` (found from `git` on PATH) in PowerShell syntax, the shell Codex runs hook commands with there, and end in `; exit $LASTEXITCODE` so a refusal keeps exit code 2 (PowerShell turns it into 1 otherwise; measured, M14).

### One-time root step on each machine
Codex trusts hooks only from a machine-level file, and no policy key trusts a plugin's hooks (M6). Run `--print-root-steps` (the Linux installer prints the same line) and run the line it prints:
- **Linux:** `sudo install -D -m 644 <temp file> /etc/codex/hooks.json`.
- **Windows:** in an elevated PowerShell, `Copy-Item '<temp file>' ...` to `%ProgramData%\OpenAI\Codex\hooks.json`.

The temp file is kept for that line; delete it afterwards. Without this step no Codex rule runs; the drift probe reports it.

To remove Codex support, delete the machine-level hooks.json first (`/etc/codex/hooks.json`, `%ProgramData%\OpenAI\Codex\hooks.json`); while it is there and the plugins are gone, Codex refuses every tool call. On Windows the step above also created the folder `%ProgramData%\OpenAI\Codex`; delete it too if it is empty.

**Never approve the cct/dagonet plugins' own hooks in Codex's `/hooks`, and never use `--dangerously-bypass-hook-trust`.** On Windows every tool call is then blocked, with or without the root file (the plugins' bash commands fail under PowerShell); on Linux, with the root file installed, each rule runs twice, because the launcher already runs those hooks. The early Windows trials ran with the bypass flag and showed exactly this.

### Known gaps
Not enforced in Codex yet (each is a `not enforced in Codex yet` line in `scripts/lib/codex-guards.txt`):
- `agent-result-notes`: keys on the tool name `Agent`; Codex sends `collaborationspawn_agent` and its `tool_response` shape is unmeasured.
- `bash-output-guard`: reads the PostToolUse `tool_response`, whose Codex shape is unmeasured.
- `now-brief`: Codex's SessionStart source after a compaction is unmeasured (only `startup` was seen).
- `retro-ledger`: reads the sub-agent transcript in Claude's format; Codex writes its own `rollout-*.jsonl`.
- `read-size-gate` is `n/a` (Codex has no Read tool; `deny-secret-reads` covers the shell), and the three `cct-jev` hooks are `n/a` (Jev is a Claude-only decision layer).

Not carried over from Claude:
- Ancestor `CLAUDE.md` files (a parent folder's) are not loaded under Codex; only the project's own files reach the session through `codex-context`.
- A project's own `.claude/agents/*.md` get no Codex agent file, so they are unenforced under Codex; there is no project `.codex/agents`.
- The plugin-off guard that a template's `.claude/settings.json` registers inline (refuse every tool when the plugin is not active) is not read by Codex. With the root file installed, the shim and the launcher do the same: every tool call is refused when no cct plugin is in the plugin cache, or when `cct` is disabled or its cached `hooks.json` is missing, also while another `dagonet` plugin stays enabled.
- Claude's `permissions` and `autoMode` do not apply; the hard rules are the hooks and the `disabled_tools` list. The approval mode stays yours.

Limits of the hooks under Codex:
- The launcher maps Codex's tool names to Claude's with a fixed list (`ALIASES` in `hooks/codex-launch.py`). A Codex release that renames its edit or spawn tool drops the rules for that tool until the list is updated.
- Text typed into an already open shell (`write_stdin`) is not checked.
- Project instructions over about 10,000 characters do not reach the model whole at session start (M16). It is told to read the files, but nothing enforces that: in the trial a small model read the first half and searched the rest. Keep `CLAUDE.md`, `.claude/project-instructions.md` and the unscoped rules together under 8,000 bytes where you can.

What `codex-setup.py` does not do:
- It replaces an existing `writable_roots` list (a backup is kept), cannot be used with a config that needs other `[sandbox_workspace_write]` keys such as `network_access`, and sets no `sandbox_mode`.
- The root `hooks.json` names one user's `<codex home>/cct/launch.sh`, so the setup serves one Codex user per machine (one machine-level hooks.json).
- The root file's per-event timeout is fixed at 14,400 s; the registered PreToolUse timeouts add up to 12,125 s against it (Task 8), so a new slow guard needs that number checked.
- `--check` does not cover plugin install state (the drift probe does); a removed agent's TOML is not deleted.
- The `dagonet` marketplace is added without a version pin: whether `codex plugin marketplace add` accepts a `#v7.3.0` pin is not measured. The drift probe reports a plugin that is not at `VERSION`.

Windows:
- An allowed command has not been seen running to its end in a session without the bypass flag (M17). The hooks let it through, but Codex did not run it: the session was read-only although it was started with `--sandbox workspace-write`. The cause is not established. After installing, run `git status` in a first session; if Codex rejects it, check the sandbox mode in the session header.
- A Codex home or Git path that holds an apostrophe (`'` or U+2018 to U+201B) is refused with exit 2 (it makes a hook command that does not run). That also stops `apply` and `--check`.
- The SessionEnd hook's timeout is clamped by Codex to 3 s (measured on the PC).
- A typographic quote in the temp path through a cp1252 pipe fails loudly with exit 2.
- The command sets exit code 2 first (`$LASTEXITCODE = 2; & ... ; exit $LASTEXITCODE`), so a missing `bash.exe` blocks. The whole command with that prefix is measured on Windows PowerShell 5.1.26100 and PowerShell 7.7.1 (M15): an allowed command is exit 0, a push to main is exit 2 with the reason unchanged, a missing `bash.exe` is exit 2.
- PowerShell `Get-Content .env` is not covered by `deny-secret-reads`.
- There is no Windows installer for the Codex side (the design planned a PowerShell `--codex` part): on the PC run `codex-setup.py` directly. The `codex-setup` rows of the hook suite skip on the PC: they need Python 3.11+ and no `codex` in `/usr/bin:/bin`.

### Downstream migration
1. Update the plugin and restart every session: `claude plugin marketplace remove dagonet`, `claude plugin marketplace add dagonet/claude-code-toolkit#v7.3.0`, `claude plugin install cct@dagonet` and each other `@dagonet` plugin you noted by name (the remove uninstalls them all). On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run. Update your toolkit checkout to the same tag.
2. Nothing to sync: no template file changed. No behaviour change in Claude sessions.
3. To use Codex (optional): on Linux run `bash scripts/install-user-level-linux.sh --codex`, then the printed `sudo install ...` line. On the PC, from Git Bash: `python scripts/codex-setup.py --git-root <your repos folder>`, then `python scripts/codex-setup.py --print-root-steps`, then the printed elevated PowerShell `Copy-Item` line. Check with `bash scripts/verify-user-level-drift.sh`, which must report 0 drift.
4. No sync server reinstall and no user-level `CLAUDE.md` change.

### Measured
On 9a81aa4; the commit after it changes only this section. 9a81aa4 itself is test-only: hooks and setup scripts are unchanged since 2bdac4f.
- **`bash scripts/test-hooks.sh`:** 7558 passed, 0 failed, 6 skipped on agent-host-1.
- **`bash scripts/test-server.sh`:** 664 passed, 9 skipped. **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED. The checks ran side by side, not through `run-gate.sh`, so there is no gate artifact for this commit.
- **Windows (the PC, Git Bash):** the full `bash scripts/test-hooks.sh` at d18e92f: 7252 passed, 9 failed, 282 skipped. Eight failures were mistakes in the tests, corrected since; the ninth is `S4 -C: 16 KB quoted path is protected in under 2 s` (2536 ms, a slow machine). At 2bdac4f the corrected sections alone: 293 passed, 0 failed, 2 skipped. The full suite was not repeated there.
- **Live Codex sessions, without the bypass flag:** four on Linux (M16) and one on Windows (M17). A push to `main` was refused with the toolkit's reason on both.
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`, its three configurations side by side):** node 7558 passed, 0 failed, 6 skipped; python3 7221 passed, 0 failed, 279 skipped; jq 6937 passed, 0 failed, 561 skipped. The first run (ef193eb) failed 81 rows with jq only: they start the Codex launcher, a python3 program, and now skip where python3 is missing. The expected skip counts in the script were updated (derived there).

## v7.2.1 — 2026-12-19

Patch. The self-review counter counts each sub-agent record once per project (B-34) and prints the rows the last three reports asked for (B-35). Counting only: no hook, rule, template or agent file changed; one hook-suite row gets a test-only fix. Backlog items: B-34, B-35. Design and plan: `docs/plans/2026-12-13-v7.2.1-design.md` and `docs/plans/2026-12-13-v7.2.1-plan.md`. The report of 2026-12-11 (`docs/self-review/2026-12-11.md`) carries a dated correction block (2026-12-13) that names the Linux figures that were about twice too high.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. No template changed and no server source changed (only the mirrored `server/src/template_sync/VERSION`), so the sync server needs no reinstall. The sync-template `SKILL.md` marker and `server/src/template_sync/VERSION` move to v7.2.1 because consistency checks 21c-2g and 44 require them to equal `VERSION`.

### Fixed
- **The counter counted a sub-agent record once per session folder (B-34).** When a session is resumed, Claude Code puts hard links to the earlier session's `subagents/agent-*.jsonl` and `.meta.json` files into the new session's folder, and `scripts/self-review-count.py` read every folder. A record now counts once per project: `agent-<id>.jsonl` under any session folder of one project is one agent, and the largest file of that name is read (a tie: the first in sorted order). Measured on agent-host-1 for the window 2026-11-28 to 2026-12-11:

  | | counted | once per record | ratio |
  |---|---:|---:|---:|
  | sub-agent record files | 7,237 | 4,235 | 1.71 |
  | agent starts in the window | 1,655 | 870 | 1.90 |
  | sub-agent tokens | 13,815,845,408 | 7,101,746,465 | 1.95 |
  | main-session tokens | 4,971,724,752 | 4,927,781,406 (once per message id per project) | 1.01 |
  | Agent calls | 879 | 873 distinct call ids | 1.01 |
  | `deny-hang-shapes` refusals | 1,376 | 730 | 1.88 |
  | `other` hook refusals | 3,316 | 1,777 | 1.87 |

  870 starts stand against 873 Agent calls: item 2 of the 2026-12-11 report ("half of all agent starts are launched by something the agent rows cannot see") was this counting error. The report carries a correction block under its header.

### Added
Rows of the merged table (README: `docs/self-review/README.md`); the shared JSON keeps `schema` 1 and only gains keys, so a file from the v7.2.0 counter still merges (its new rows read 0, which means "not counted").
- `starts_above <type> <own>-><started>`: a start on a ladder model above the agent type's own (the `model:` line of the toolkit agent file, `sonnet` for `general-purpose`).
- `start_models project-local <name> <model>`: an unprefixed agent type that has the name of a toolkit agent; `web-fetch` joins the built-in types. The same key appears in the `step_ups` and `tokens_by_agent` rows.
- `tokens <model> cache_write` and `cache_write` in `token_share`; `sub_share` now includes cache writes.
- `tokens_by_agent <type> <field>`: sub-agent tokens by the type `start_models` uses.
- `counter_version` in the shared JSON and the `counter versions:` line above the merged table, so a table mixed from two counter versions is visible. The Agent-call rows are labelled `agent_calls <name>` (they were `agent <name>`).
- `hang_shapes <heredoc|poll|cd|other>`: the `deny-hang-shapes` refusals by the fixed reason text; `hook_blocks deny-hang-shapes` stays as their sum.
- `hook_blocks machine-load`: refusals whose text holds `System under resource pressure`, in a hook refusal that names no hook path and carries no `BLOCKED:` text.
- `typed_user_rows`: typed, non-meta user rows of main transcripts in the window, the base `correction_candidates` is read against.
- `backlog_refusals <mode>/<reason>` gains the reasons `title`, `command-shape`, `payload` and `missing-lib`, so `other/other` holds only texts that neither `hooks/backlog-item-check.sh` nor the shared directory rule prints under its name.

### Tests
- `python3 scripts/self-review-count.py --self-test` (run by the consistency script) gains two-sided fixtures: a copy of an agent record in a second session folder and a longer copy (one start, the tokens of the longest file), and one fixture per new row, including a start at the type's own model, a refusal that only quotes the machine-load words, and a usage row without the cache-write field.
- `scripts/test-hooks.sh`, row `v5.2.1 session end: only rm on PATH -> marker removed`: its stub `rm` is now built from the first `rm` on PATH outside Claude Code's own rm wrapper (`.../rm-guard/<id>/rm`, first on PATH since Claude Code 2.1.347). Built from that wrapper, the stub and the wrapper exec each other forever, because the wrapper runs the next `rm` on a PATH that holds only the stub; the suite hung there for 14 hours on 2026-12-18. The row's call now runs under `timeout 10` where `timeout` exists, so a loop of that kind fails the row instead of hanging the suite. Measured both ways: the row passes in under a second, and with the stub forced back to the wrapper it fails with rc 124 after 10 s. Test-only: `hooks/cct-session.sh` is unchanged, and in a real session it finds the real `rm` behind the wrapper.

### Known gaps
- Main-session rows still repeat by about 1 % (a resumed transcript replays a few rows of its parent); not fixed here.
- `starts_above` counts a first start that names a higher model on purpose too; it is the count "by rule", not a count of mistakes.
- The machine-load text belongs to another tool's hook; if it changes, those refusals fall back to `other`.
- Review follow-ups, backlog item B-36: `measures()` copies the keys of `hook_blocks`, `jev`, `toolkit_use` and `notes` from a hand-made shared file into row labels unchecked (the new keys are checked for shape: a name, never a path or free text; a single word still passes); `num()` lets a negative count through; the quoting refusal of the shared git library names no hook, so in the numbered record form it counts under `other`; refusal-call forms in the hooks that the self-test's patterns do not read; `file_model()` does not handle a byte-order mark or a model written as `opus[1m]`.
- A single-word name from a hand-made shared file still passes into the `start_models`, `starts_above`, `step_ups` and `tokens_by_agent` type labels and into the `counter versions:` line (backlog item B-36).

### Downstream migration
1. Update the plugin and restart every session: `claude plugin marketplace remove dagonet`, `claude plugin marketplace add dagonet/claude-code-toolkit#v7.2.1`, `claude plugin install cct@dagonet` and each other `@dagonet` plugin you noted by name (the remove uninstalls them all). On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run. Update your toolkit checkout to the same tag.
2. Nothing to sync: no template file changed. No behaviour change in sessions; only `/self-review` output differs.
3. A shared JSON from the v7.2.0 counter still merges; its new rows read 0. Recount on each machine with this counter before comparing machines.
4. No sync server reinstall and no user-level `CLAUDE.md` change.

### Measured
Taken from the full gate at 9c07a69 on agent-host-1 (`GATE PASS`), the last commit that changes code or versions. A later commit fixes the stub of one hook-suite row (Tests above) and changes no hook; the gate at the head of the release branch is reported in the pull request.
- **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED, with the counter's `--self-test` inside it (`SELF-TEST PASS: sub_share 0.6428, 7 spawn types; control fires`).
- **`bash scripts/test-hooks.sh`:** 7179 passed, 0 failed, 6 skipped (7185 assertions) at 9c07a69, equal to v7.2.0: no hook changed.
- **`bash scripts/test-server.sh`:** 664 passed, 9 skipped, equal to v7.2.0: nothing under `server/` changed but the mirrored version.
- **Parser matrix:** not run for this release. Nothing under `hooks/` changed, and the one fixed suite row runs the same way in all three configurations (it needs no JSON parser), so the v7.2.0 run stands.
- **Windows (Git Bash on the PC, a separate worktree at 9c07a69):** `--self-test` passed with the same last line; the fixture merge is byte-equal to `scripts/fixtures/self-review/expected-merge.md`; one count of the PC's own records ran without an error. A census there found 3,267 agent record files with 3,267 distinct names per project: the double count did not exist on Windows, as the correction block says. The hook suite was not run on Windows for this release.
- **On real records, with the fixed counter (window 2026-12-11 to 2026-12-18):** on the Linux machine the Agent calls and the agents that started agree for every toolkit type (reviewer 117 calls and 116 starts, coder 18 and 18, ops 6 and 6, Python coder 9 and 9); with the v7.2.0 counter the starts were about twice the calls.
- **Review:** `cct:code-reviewer` on every task and on the whole branch. Task 1 passed with three minor test gaps, closed in 02b963f. Task 2 (e33ff10) let a row label from a hand-made shared file reach the table and lacked tests for the plugin agents' own models, fixed in c8a609a and reviewed again. Task 3 (f4e2fc3) counted typed rows the correction filter cannot match and missed the refusal texts the shared directory rule prints, fixed in 17ca6a1 and 0766678 and reviewed again. The whole-branch review found a token field of a hand-made file that reached the table and release notes that claimed more than the code checks, fixed in 9c07a69 and reviewed again in scope. First versions were written on Sonnet, the last two fix rounds on Opus.
- **Self-review:** `docs/self-review/2026-12-18.md`, 8 days on both machines, the first report counted with this counter. Nothing in it is applied.

## v7.2.0 — 2026-12-13

Minor. The model floor refuses a model-less spawn instead of rewriting it, because auto mode refuses a rewritten call; the coder files and the team template put the gate after the last commit and shrink the worktree wording to what Claude Code 2.1.345 still refuses; the sync-template skill names the closing steps a sync with no changed file still owes and probes the hook copy that runs. Backlog items: B-28, B-26, B-27, B-24, B-22, B-25. Design and plan: `docs/plans/2026-12-11-v7.2.0-design.md` and `docs/plans/2026-12-11-v7.2.0-plan.md`. The self-review report of 2026-12-11 (`docs/self-review/2026-12-11.md`, both machines) is part of this release; its items 3, 4 and 6 are what B-26, B-27 and B-28 implement.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. The only template change is wording in `AGENT_TEAM.md` (template-class text that an older skill applies as it is). No server source changed (`git diff --stat` over `server/` between v7.1.0 and this release shows only the mirrored `VERSION` file), so the sync server needs no reinstall. The sync-template `SKILL.md` marker and `server/src/template_sync/VERSION` move to v7.2.0 because consistency checks 21c-2g and 44 require them to equal `VERSION`.

### Changed
- **Model floor refuses instead of rewriting (B-28).** Auto mode's server-side check reviews a tool call before hooks change it, so a `PreToolUse` hook that returns `updatedInput` with no `permissionDecision` gets the changed call refused once ("a hook changed this call's input after auto mode reviewed it"). Measured on the Linux machine's session records: 210 such refusals on Agent calls between 2026-11-03 and 2026-11-25 (Claude Code 2.1.316 to 2.1.329), 43 of them with no repeat of the call soon after; reproduced on Claude Code 2.1.345 on 2026-12-11 (one refusal, the repeat ran). `hooks/model-floor.sh` now refuses a model-less spawn of a type without its own model with exit 2 and one stderr line that names the project default, in every permission mode. It never returned and still never returns a `permissionDecision`. A payload it cannot read, or whose `tool_input` is not an object, stays silent. The frozen v4.3.0 copy of the hook is unchanged; the J-DIFF section of the suite compares decisions instead of bytes. The wording that described the old rewrite is updated in `hooks/lib/agent-model.sh` (and its `cct-jev` copy), the `cct-jev` Jev skill and `jev_ctl.py`, `AGENT_TEAM.md` and `docs/architecture.md`.
- **Gate after the last commit (B-26).** The coder files say "commit first, then run `cct-gate` on that commit"; a coder that does not merge runs it after its final commit or tells the merger to. The team template's brief workflow line and Merge Protocol step 4 got the same order. Source: consumer feedback of 2026-12-05 (coders ran the gate before their last commit three times in one day).
- **Worktree wording (B-27).** A probe on Claude Code 2.1.345 (a worktree-isolated coder, 16 read-only commands, 2026-12-11) ran shell variables, brace expansion, loops, `source`, relative and absolute paths and branch names; only git aimed at the shared checkout was refused. The worktree bullet in the six agent files (`coder`, `ops`, and the four language coders) and the team template's paragraph shrink to that; the wording holds from Claude Code 2.1.345 (2.1.337 and 2.1.345 carried the fixes). The team template tells lead sessions where a harness-isolated coder's worktree lives (`<repo>/.claude/worktrees/agent-<id>`, holding the branch until removed); `cct:tester` left the list of worktree-isolated agents (it never was one).
- **sync-template skill, "Already in sync" (B-24, B-22).** The passage names the steps a sync with no changed file skips and the ones it still owes (the step-3 smoke test once, 6b, 7, 8, 9, 9b), with the end of step 9 when the manifest is unchanged. Source: a consumer's v7.1.0 sync of 2026-11-30 skipped closing checks on its own judgment.
- **sync-template skill, hook probe (B-25).** The probe takes the plugin copy the skill was loaded from (`${CLAUDE_SKILL_DIR}/../../hooks`), the newest cached copy only as a fallback, and the `Gates:` report line names the copy probed.

### Tests
- `scripts/test-hooks.sh`: the model-floor rows prove the refusal contract (exit 2, empty stdout, one stderr line naming the model), and the unreadable-payload and non-object `tool_input` cases stay silent. Section counts (executed assertions, measured by section runs, not by the full suite): C1 442 before, 194 now (the rows that only proved the three deleted JSON emitters are gone); J-DIFF 117 before, 129 now.
- `scripts/test-hooks-parser-matrix.sh`: the expectations move to `EXP_PY_SKIP=277` and `EXP_JQ_SKIP=368`, derived by arithmetic and confirmed by the matrix run (Measured).

### Known gaps
- The Jev router (optional `cct-jev` plugin) still rewrites and is refused the same way in auto mode: backlog item B-31, not in this release.
- Unknown whether the `PreToolUse` hook on `Agent` fires for agents a workflow or a skill starts; if it does, such a start that names no `model` for a type without one is refused with nobody to send it again. None occurred in the 14 days the self-review of 2026-12-11 counted.
- Left as it is on purpose: the `**Subagent default model**` comment in `templates/*/PROJECT_CONTEXT.md` and the sentence "otherwise it inherits the orchestrator's" in the user-level `CLAUDE.md` still describe the old behaviour (B-30 and B-32).

### Downstream migration
1. Update the plugin and restart every session: `claude plugin marketplace remove dagonet`, `claude plugin marketplace add dagonet/claude-code-toolkit#v7.2.0`, `claude plugin install cct@dagonet` and each other `@dagonet` plugin you noted by name (the remove uninstalls them all). On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run. Update your toolkit checkout to the same tag.
2. Consumers pick up the changed `AGENT_TEAM.md` with their next `/sync-template` (typed in each consumer session).
3. Behaviour change: an Agent spawn that names no `model`, of a type without one of its own (general-purpose, the built-ins, and any agent file of your own with no `model:` or with `model: inherit`), is refused once and told which model to name. Name `model` on every such spawn, or add `model:` to those agent files.
4. On Claude Code older than 2.1.345 a worktree-isolated agent can still be refused commands with shell variables or brace expansion, so update Claude Code.
5. No sync server reinstall is needed: nothing under `server/` changed except the mirrored version. No user-level `CLAUDE.md` change.

### Measured
Taken from the full gate at 3e26376 on agent-host-1 (`GATE PASS`), the last commit that changes code, tests or versions; the commit after it changes only this section, one line of the Tests section, the release date and the backlog.
- **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED (check 50 prints as a PASS line while skipping: no system `python`, only `python3`).
- **`bash scripts/test-hooks.sh`:** 7179 passed, 0 failed, 6 skipped (7185 assertions). v7.1.0 had 7415 passed of 7421: 236 fewer, which is the C1 section's 248 fewer and the J-DIFF section's 12 more (Tests above).
- **`bash scripts/test-server.sh`:** 664 passed, 9 skipped, equal to v7.1.0: nothing under `server/` changed but the mirrored version.
- **Bootstrap fixtures** (`scripts/test-setup-project.sh`, run inside the consistency script, with the server venv present): 66 passed, 0 failed, 62 skipped (128 assertions).
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`), at 3e26376 on agent-host-1 (60 min):** PARSER MATRIX PASSED, 0 failed in all three configurations: node 7179/0/6, python3-only 6879/0/277, jq-only 6787/0/368. Both skip counts equal the expectations derived by arithmetic (band +/-20).
- **Windows (Git Bash on the PC, a separate worktree at 3e26376):** by hand, `hooks/model-floor.sh` gave exit 2, an empty stdout and the refusal line for a floored payload, and exit 0 with no output for a `null` `tool_input` and for an explicit `model`; `<plugin cache>/cct/7.1.0/skills/sync-template/../../hooks/no-push-main.sh` is readable there. The full `bash scripts/test-hooks.sh` (about 3 h): 7012 passed, 1 failed, 171 skipped (7184 assertions; 171 skips as in the v7.0.0 Windows run). The one failure is `S4 -C: 16 KB quoted path is protected in under 2 s` (3175 ms); the row beside it that checks the result passed. The row and `hooks/lib/git-cmd.sh` are unchanged since v7.1.0; five more timings on the idle PC gave 1214 to 2985 ms, so the 2 s cutoff is too tight for the process starts inside that call on Windows and the row fails by chance (backlog item B-33). The consistency script and the server suite were not run on Windows for this release.
- **Review:** `cct:code-reviewer` on every task and on the whole branch. Task 1 (112eafa) failed on non-object `tool_input` payloads and on the matrix expectations, fixed in 6113c6c and reviewed again. Task 3 (eac0f2a) failed on a commit step with nothing to commit and on a hand-filled placeholder, fixed in 3d7ab2f and reviewed again. Task 2 passed on its wording but the same "gate, then commit" order stood in two more places of the team template, fixed within f6ccfaa and reviewed again; one sentence of 1639fff was wrong and is corrected in 13a329b with the reviewer's wording. The whole-branch review found release notes that claimed more than the files showed and leftover wording, fixed in 3e26376 and not reviewed again. First versions were written on Sonnet, fix rounds on Opus.
- **Self-review:** `docs/self-review/2026-12-11.md`, 14 days on both machines. Its items 3, 4 and 6 are in this release; nothing else in it is applied.

## v7.1.0 — 2026-11-28

Minor. A sync now offers the `PROJECT_CONTEXT.md` lines the template changed and the project still holds in their old form, and three cleanup items land with it. Backlog items: B-18, B-7, B-12, B-10. Design and plan: `docs/plans/2026-11-28-once-line-offers-design.md` and `docs/plans/2026-11-28-v7.1.0-plan.md`.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. No file under `templates/` changed, so a consumer needs no template sync for this release. The server gained one status field pair, one manifest key and one capability (below); an older skill body ignores them, and the v7.1.0 skill runs its new step only when the server lists the capability, so neither floor moves. The sync-template `SKILL.md` marker and `server/src/template_sync/VERSION` move to v7.1.0 because consistency checks 21c-2g and 44 require them to equal `VERSION`.

### Added
- **Line offers for once-class files (B-18).** A project's `PROJECT_CONTEXT.md` is never overwritten by a sync, so a line the template changed stayed in its old form for good: v4.0.1 changed the `**Ollama**` line and six projects still held the old one in November 2026. The existing note mechanism could not see it (`notes_hunks` drops `**Key**:` lines, and the key audit records a changed default for required keys only).
  - **Server:** for a once-class file with `"audit": "keys"`, `template_compute_status` reports `key_audit.line_offers`, a list of `{"old", "new"}` line pairs, and `key_audit.line_offer_bases`, the refs they were measured from. Pairing is strict: in a template diff hunk, a removed and an added `**Key**:` line with the same key name, or a hunk of exactly one removed and one added line of which neither is a key line. A pair is an offer only when the old line is not blank, the new line holds no `{{...}}` token, the old line stands in the project's file as a whole line exactly once, and its text occurs nowhere else in that file. Customized lines are never offered.
  - **Manifest:** `template_finalize_sync` writes `pending_once_lines` (`[{"file", "from_commit"}]`), one entry per base that still yields an offer (a file can appear more than once), and returns it. The status measures offers from every such base and from the manifest's own. A skipped line is therefore offered again at the next sync, also beside newer changes; an adopted or hand-edited line drops out. The key is absent when nothing is open.
  - **Skill:** new step 2d in `skills/sync-template/SKILL.md`. It shows the pairs, asks once which to adopt, and replaces exactly the adopted lines. This is the only edit a sync makes to a once-class file the project already holds, and only on the user's answer. The step runs when the server lists the new capability `line_offers`, and the "Already in sync" shortcut waits for it.
  - Limits: the feature sees template changes from the first sync run with a v7.1.0 server on; it cannot find leftovers from earlier releases. Pure additions and deletions in the template are not offered (new keys and new comments are reported as before).

### Fixed
- **Self-review counter: a question no longer hides a later correction (B-7).** The `asked` flag was reset only by the next assistant text, so "question, `yes`, tool-only rows, `no, wrong file`" dropped a real correction. It is now reset after every typed user row that is not `isMeta`; a tool-result row keeps the exemption. The self-test gains two-sided rows for it and pinning rows for `MIN_PREFIX`, the `BLOCKED:` text position and `command_name`.
- **Sync server: a damaged `pending_once_notes` value no longer fails the sync.** A manifest whose `pending_once_notes` was not a list (a hand edit) made `template_finalize_sync` raise. Such a value, and an entry of the wrong shape, now counts as absent; the new `pending_once_lines` is read the same way.
- **`notes_hunks`: a changed template line that starts with `--` or `++` is no longer dropped from its hunk**, and template text is split on newlines only. Found while building the line offers, which share the hunk loop. The text and shape of the `once_notes_changed` line are unchanged.
### Changed
- **`user-level-reference/CLAUDE.md`, the model ladder (B-12):** the step-up sentence now ends "and say so in your report. At `fable`, stop and tell the user." Re-copy the file (Downstream migration).
- **`plugins/cct-jev/skills/jev/SKILL.md`:** one clause says that Jev's `sonnet` floor for review and architect types is lower than the ladder's `opus` floor for reviews, and how to keep that floor.

### Tests
- **Consistency check 88 (B-10):** only real class-table lines (`<hook names>) cls=...; pol=... ;;`) are left out of the plugin-copy comparison; a `*)` arm that merely ends the same way is compared, with a control. The required-file list is de-duplicated.
- **Consistency check 76 (B-10):** the vacuity guard covers every plugin that has skills, not only `cct-helpers`, with a control.

### Docs
- `docs/architecture.md`: the Context Budget table gains a `wc -c` column for v7.1.0 (the user-level `CLAUDE.md` grew by 24 bytes).
- `README.md`, `docs/getting-started.md` and `docs/plugin-migration-windows.md`: the install lines and the pinned tag move to v7.1.0.

### Downstream migration
1. Note every `@dagonet` plugin in `claude plugin list`. `claude plugin marketplace remove dagonet` (this uninstalls `cct` and every other `@dagonet` plugin), then `claude plugin marketplace add dagonet/claude-code-toolkit#v7.1.0`, then `claude plugin install cct@dagonet` and each noted plugin by name. On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run. Update your toolkit checkout to the same tag.
2. Re-copy the user-level `CLAUDE.md`: `user-level-reference/CLAUDE.md` changed, and `scripts/verify-user-level-drift.sh` reports drift until the live `~/.claude/CLAUDE.md` matches. The Linux installer rewrites it.
3. Reinstall the sync server (`bash server/install.sh`, on Windows `server/install.ps1` with every session closed) and restart every session: the line offers need the v7.1.0 server.
4. No `/cct:sync-template` is needed. The line offers show at a project's next sync that brings a changed `PROJECT_CONTEXT.md` line.

### Measured
Taken from the full gate at 03ee2a6 on agent-host-1 (`GATE PASS`), the last commit that changes code, tests or versions; the commits after it change only this section and add the self-review report.
- **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED (check 50 prints as a PASS line while skipping: no system `python`, only `python3`).
- **`bash scripts/test-hooks.sh`:** 7415 passed, 0 failed, 6 skipped (7421 assertions), equal to v7.0.1: no hook and no suite row changed.
- **`bash scripts/test-server.sh`:** 664 passed, 9 skipped. v7.0.1 had 628 passed: 36 new tests for the line offers, the pending bases and the damaged-manifest guards.
- **Bootstrap fixtures** (`scripts/test-setup-project.sh`, run inside the consistency script, with the server venv present): 66 passed, 0 failed, 62 skipped (128 assertions).
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`), at 03ee2a6 on agent-host-1 (about 74 min):** PARSER MATRIX PASSED, 0 failed in all three configurations: node 7415/0/6, python3-only 7099/0/293 (in band, ~293 +/-20), jq-only 6990/0/401 (in band, ~401 +/-20).
- **Windows (Git Bash on the PC, a separate worktree at 03ee2a6 with its own server venv):** `bash scripts/test-server.sh` 672 passed, 1 skipped (the same 673 tests as Linux; eight that skip on Linux run there); `python scripts/self-review-count.py --self-test` passed; `bash scripts/verify-template-consistency.sh` ALL CHECKS PASSED (390 PASS lines, 0 FAIL). The hook suite was not run on Windows: `scripts/test-hooks.sh` and every hook are unchanged since v7.0.1.
- **Review:** `cct:code-reviewer` three times: Task 1 alone (two rule breaks and a design gap, fixed in f81207b), the whole branch (one crash on a damaged manifest value, one skipped step, eleven small points, fixed in dc66d8e and 26b4c3b), and the fix wave (every earlier finding closed; six one-line points, fixed in e2e2556 with the reviewer's inputs as tests and not reviewed again).
- **Self-review:** `docs/self-review/2026-11-28.md`, a short report for the two days since the last one, on both machines, counted with this release's counter. Nothing in it is applied.

## v7.0.1 — 2026-11-27

Patch. A leftover quoting hole in `deny-hang-shapes`, two clearer refusals in `backlog-item-check`, and fixes to the `sync-template` skill text. Backlog items: B-6, B-15, B-16, B-11, B-19.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. No file under `templates/` and no server source changed, so a consumer needs no template sync for this release. The sync-template `SKILL.md` marker moves to v7.0.1 only because consistency check 21c-2g requires it to equal `VERSION`.

### Fixed
- **`deny-hang-shapes`: a `sed -n` range rewrite inside a quoted string.** Inside the read-only `cd` chain, `grep 'a sed -n '$p' b' f` left `$p` unquoted and got through; it is now refused, and so is a literal `SEDN` word. Side effect, in the strict direction: a quoted argument that holds the text `sed -n 5p` is refused in a `cd` chain too.

### Changed
- **`backlog-item-check`: the refusal for a PR title word that starts with `-` names the common case.** It now says to write "to" instead of "->". The check itself is unchanged; an arrow in a title was and is refused.
- **`backlog-item-check`: the refusal for a base without the three backlog subsections says where the trailer must sit.** It ends with "The trailer must sit in the last paragraph of the commit message.", as the no-item refusal already did. A project hit the same refusal twice because its `Item: none` line stood in a paragraph of its own above the trailer block (B-19).

### Docs
- **`skills/sync-template/SKILL.md`:**
  - The PR title for a sync reads `vX to vY`.
  - When PR creation fails with a GitHub 5xx after the push: retry later, the branch is pushed; look for an already-created PR first.
  - The `Gates:` sample lines carry no hook count (it depends on the installed plugins). The node-only hooks are listed by plugin (measured): `enforce-delegation` and `enforce-agent-contract` in `cct`; `read-size-gate` and `bash-output-guard` in `cct-guards`; `retro-brief` and `retro-ledger` in `cct-learning`.
  - The old-names paragraph lists every scanned kind.
- `docs/architecture.md`: the Context Budget table gains a `wc -c` column for v7.0.1.
- `README.md`, `docs/getting-started.md` and `docs/plugin-migration-windows.md`: the install lines and the pinned tag move to v7.0.1.

### Downstream migration
1. Note every `@dagonet` plugin in `claude plugin list`. `claude plugin marketplace remove dagonet` (this uninstalls `cct` and every other `@dagonet` plugin), then `claude plugin marketplace add dagonet/claude-code-toolkit#v7.0.1`, then `claude plugin install cct@dagonet` and each noted plugin by name. On Linux, `bash scripts/install-user-level-linux.sh --with <your plugins>` does it in one run. Update your toolkit checkout to the same tag, and restart every session.
2. No `/cct:sync-template` is needed.

### Measured
Taken from the full gate at e40ba4a on agent-host-1 (`GATE PASS`), the last code commit (the B-19 refusal text and its row); the commit after it changes only this section.
- **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED (check 50 prints as a PASS line while skipping: no system `python`, only `python3`).
- **`bash scripts/test-hooks.sh`:** 7415 passed, 0 failed, 6 skipped (7421 assertions). Against v7.0.0 (7407/0/6) the suite gained four rows, each run directly and through the dispatcher: the quoted `sed -n` rewrite, the literal `SEDN` word, the arrow title's refusal text, and the base-shape refusal's last-paragraph sentence.
- **`bash scripts/test-server.sh`:** 628 passed, 9 skipped.
- **Bootstrap fixtures** (`scripts/test-setup-project.sh`, run inside the consistency script, with the server venv present): 66 passed, 0 failed, 62 skipped (128 assertions).
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`), at d4a1a21 on agent-host-1 (about 77 min):** 0 failed in all three configurations: node 7413/0/6, python3-only 7097/0/293 (in band, ~293 +/-20), jq-only 6988/0/401 (in band, ~401 +/-20). The restricted skip counts equal v7.0.0's: the new rows need no particular parser. The matrix was not repeated for e40ba4a, which adds one refusal sentence and one row to that tree (the row passed in the gate above).
- **Windows (Git Bash on the PC, section re-runs, not the full suite):** at e60c3e5 the suite setup plus the deny-hang-shapes B1 section and the backlog-item-check section: 814 passed, 0 failed, 0 skipped, with all 68 `b1c` rows passing directly and through the dispatcher; `python scripts/self-review-count.py --self-test` passed. At e40ba4a the backlog-item-check section again: 440 passed, 0 failed, 0 skipped, equal to Linux.
- **Self-review:** `docs/self-review/2026-11-26.md`, a short report for the six days since the first one, on one machine. Nothing in it is applied.

## v7.0.0 — 2026-11-25

Major. The core `cct` plugin gets slim: the cost and context guards, the learning loop, the small helper skills, Jev and the language coders move into optional plugins of the `dagonet` marketplace, and a machine installs the ones it wants. Four finished plans land together:
- **Slim core, part 2: the plugin split** (breaking renames, below). Design and plan: `docs/plans/2026-11-22-slim-core-plugin-split-design.md` and `docs/plans/2026-11-22-slim-core-plugin-split-plan.md`.
- **Slim core, part 1: backlog discipline.** Every PR names a backlog item or says `Item: none`; `hooks/backlog-item-check.sh` refuses one that does neither, `hooks/backlog-brief.sh` shows backlog debt at session start, and reviewer and tester follow-ups prompt a backlog entry. Design and plan: `docs/plans/2026-11-22-backlog-discipline-design.md` and `docs/plans/2026-11-22-backlog-discipline-plan.md`.
- **The cheap-first model ladder.** `user-level-reference/CLAUDE.md` replaces the Jev exception with a ladder (cheap tier first, a step up on failure), a step-up note is added when a pipeline helper fails, and the counter records which model each helper started on. Design and plan: `docs/plans/2026-11-22-model-ladder-design.md` and `docs/plans/2026-11-22-model-ladder-plan.md`.
- **The first self-review report's items** (`docs/self-review/2026-11-20.md`; plan `docs/plans/2026-11-20-v6.3-self-review-items-plan.md`). Statuses are below.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. The server source did not change (`server/src/template_sync/VERSION` and its tests only), and `templates/ownership.json` changed only in two description strings. The templates did change, but every change reaches a project as plain template-class text or JSON that a v5.0-v6.2 skill already applies: the `## Backlog` subsections and the `Item:` line in `PROJECT_STATE.md` and `AGENT_TEAM.md`, the renamed agent types, and `"onFailure": "block"` on the inline plugin-off guard (a wholesale apply and a three-way merge both deliver the key, pinned by a new assertion in `server/tests/test_template_sync_settings_hooks.py`). What an older skill body lacks is the new step-wise behaviour in `skills/sync-template/SKILL.md` (the `old-names.sh` warning, and `Item: none` in the sync commit and PR body): the old-names warning only informs, and a sync PR without `Item: none` is refused by the backlog check, the safe direction (see Downstream migration). Beyond that, `template_load_manifest` refuses a skill body older than the checkout's own marker (`load_skill_refusal` in `server/src/template_sync/v3.py`), and this release moves the marker to v7.0.0, so a checkout of this release is never synced by an older skill. The sync-template `SKILL.md` marker and `server/src/template_sync/VERSION` move to v7.0.0 because consistency checks 21c-2g and 44 require them to equal `VERSION`; the skill's own `Requires` floor stays at server >= 5.2.0, because the server did not change.

### Self-review items (`docs/self-review/2026-11-20.md`)
- **Shipped:**
  - **1:** `deny-hang-shapes` lets a read-only `cd` chain inside the session's cwd through (a character whitelist; heredocs and quoted or expanded option words stay refused).
  - **2:** the fail-closed handlers carry `"onFailure": "block"` (needs Claude Code 2.1.295 or later, see Downstream migration; check 83), in the plugin `hooks/hooks.json` and the template's inline guard.
  - **4 (counter side):** the counter counts backlog refusals, `Item: none` and follow-ups, and maps the toolkit's refusal texts; the project-side change is the backlog discipline above.
  - **5:** made optional through the plugin split (the user's rule: low use on our machines never justifies removing a part). The rarely used skills, commands and agents are installable plugins; nothing is deleted.
  - **6:** counter fixes: slash-command starts count, a plain "no" is not a correction, plugin skills and agents count as `<plugin>:<name>`.
  - **7:** the model ladder (above).
  - **9:** a `/status` step after a live update, in `docs/verification.md`.
- **Closed by measurement:** **3** (the "safety checks could not run" refusals stopped after 2026-11-06, with none since, so nothing is left to change) and **8** (the router already sets the Agent tool's own `effort` field, and effort is left to the agent files: the model is the one dial the ladder turns).
- **Deferred:** **10** (path-scoped rules).
- **Counter rename:** the counter's `spawns` rows are now `start_models` rows (same data, new name; `spawns` is kept in the counts file for one release), so the next report compares like with like.

### Downstream migration
- **The first PR after the update adds the backlog shape and carries `Item: none`.** `hooks/backlog-item-check.sh` refuses a PR that names no backlog item. In file mode (`Task source: plan-files`) a base whose `PROJECT_STATE.md` lacks `## Backlog` with `### Untriaged`, `### Ranked` and `### Done` has nowhere to move an item, so the first PR adds the three subsections. In issue mode (`Task source: github-issues`) create the `priority:1..3` labels; the hook does not check them, `backlog-brief` reads them. That first PR carries the commit trailer `Item: none` in the last trailer block (file mode) or a line exactly `Item: none` in the PR body (issue mode).
- **Sync PRs carry `Item: none`.** The PR that lands a `/cct:sync-template` run changes template files, not a backlog item; put the commit trailer `Item: none` in the last trailer block (file mode) and a line exactly `Item: none` in the PR body (issue mode).
- **Grooming PRs are exempt.** A PR whose diff touches only `PROJECT_STATE.md` passes without a trailer (file mode).
- **`gh pr create` takes its body only from `--body-file <plain path>`, in both modes.** `--body`, `-b`, `--fill`, `--fill-first`, `--fill-verbose`, `--template`, `--editor`, `--web` and no body file at all are refused, and so is a body-file path holding a `$`, a backtick, a glob character or a leading `~` (so `"${TMPDIR:-/tmp}/body.md"` is refused). Write the body with the Write tool and pass its literal absolute path. The command must be one plain `gh pr create|merge ...` segment (one leading `cd <dir> &&` is allowed): a chain or a wrapper (`env`, `bash -c`) is refused.
- **File mode: create and merge run from the PR's own checkout, on its branch, pushed.** A checkout on another branch or on a detached HEAD is refused ("run from the PR's own checkout"), and so is a HEAD that differs from `origin/<head>` ("push first"). An MCP merge and `gh pr merge <n>` are judged on the checkout's branch, not on the PR number, so a merge run from `main` or from a sibling worktree (which `gate-before-merge` accepts) is now refused: merge from the PR's own pushed checkout.
- **File mode: the base must be named or known, and fetched.** The base is `--base` (MCP: the `base` argument), else `refs/remotes/origin/HEAD`; with neither the PR is refused, so pass `--base` or run `git remote set-head origin -a` once per clone. `origin/<base>` must exist locally (`git fetch origin <base>`); the check uses no network.
- **`Task source` in `PROJECT_CONTEXT.md` must be exactly `plan-files` or `github-issues`.** Any other value, or none, refuses every PR creation and merge.
- **`.claude/git-guard-off` now switches off this check too**, not only the git gates. Remove it after the one fix, as before.
- **Re-copy the user-level `CLAUDE.md`.** `user-level-reference/CLAUDE.md` changed (the cheap-first model ladder replaces the Jev exception), and `verify-user-level-drift.sh` reports drift until the live `~/.claude/CLAUDE.md` matches. On Linux, `bash scripts/install-user-level-linux.sh` rewrites it with its platform section.
- **`"onFailure": "block"` needs Claude Code 2.1.295 or later.** The fail-closed guards in the plugin `hooks/hooks.json` and the template's inline plugin-off guard in `.claude/settings.json` now carry it, so a guard that crashes, cannot start or times out refuses the call instead of letting it through (Code Mode included). Update Claude Code first; older versions were not measured with the key.
- **A plain `claude plugin update cct` (or the marketplace remove-and-add that replaces it for a pinned install) does NOT install the new optional plugins, and `cct` no longer carries their parts.** The commit, learning, guard and Jev parts disappear from the machine until each plugin is installed by name. Read this before updating and install what you use, once per machine, then restart every session:
  - `claude plugin install cct-guards@dagonet` (read-size-gate, bash-output-guard, agent-budget-warn, post-edit-build);
  - `claude plugin install cct-learning@dagonet` (retro-ledger, retro-brief, `/cct-learning:retro-review`);
  - `claude plugin install cct-helpers@dagonet` (`/cct-helpers:commit`, `/cct-helpers:contribute-upstream`, `cct-helpers:karpathy-guidelines`, `cct-helpers:mcp-usage`);
  - `claude plugin install cct-jev@dagonet` (`/cct-jev:jev`, jev-route, jev-notice); only where Jev routing is wanted;
  - `claude plugin install dotnet-tools@dagonet`, `python-tools@dagonet`, `rust-tools@dagonet` or `java-tools@dagonet`, for each language you use (the coder agent; `java-tools` is new and has no MCP server).
  The user's choice for the server and the PC: `cct-guards`, `cct-learning` and `cct-helpers`; not `cct-jev`; a language plugin only where that language is used. On Linux the installer does it in one run: `bash scripts/install-user-level-linux.sh --with cct-guards,cct-learning,cct-helpers`.
- **Machine's choice = its `enabledPlugins`.** `scripts/verify-user-level-drift.sh` now prints one `OPTIONAL PLUGINS` line and reports `OPTIONAL PLUGIN MISSING` only for a dagonet plugin that `settings.json` enables but that is not installed. Installed but not enabled, disabled, or absent is not drift. A plugin installed at another version is still drift when `settings.json` has it disabled (the sub-plugin check, unchanged), and any install record counts as installed, so a project-scope-only install reads as installed. After the update, 0 drift needs the plugins you enabled to be installed.
- **Projects: `/cct:sync-template` warns about old names in files you keep.** The rename below breaks a project agent, a `PROJECT-CUSTOM` region or a README that still uses an old name. The sync's report step prints each hit with its new name and edits nothing.

### Renamed: old name to new name (breaking)
| Old | New |
|---|---|
| `cct:dotnet-coder` | `dotnet-tools:dotnet-coder` |
| `cct:python-coder` | `python-tools:python-coder` |
| `cct:rust-coder` | `rust-tools:rust-coder` |
| `cct:java-coder` | `java-tools:java-coder` (a new plugin, no MCP server) |
| `/cct:retro-review` | `/cct-learning:retro-review` |
| `/cct:commit` | `/cct-helpers:commit` |
| `/cct:contribute-upstream` | `/cct-helpers:contribute-upstream` |
| `cct:karpathy-guidelines` | `cct-helpers:karpathy-guidelines` |
| `cct:mcp-usage` | `cct-helpers:mcp-usage` |
| `/cct:jev` | `/cct-jev:jev` (reinstall hint: `cct-jev@dagonet`) |

The hooks keep their names; only where they come from changed: `read-size-gate`, `bash-output-guard`, `agent-budget-warn` and `post-edit-build` from `cct-guards`, `retro-ledger` and `retro-brief` from `cct-learning`, `jev-route` and `jev-notice` from `cct-jev`. `cct:coder` and the other five core agents are unchanged. A spawn that names an old type no longer resolves; point it at the new name (the plugin installed), or at `cct:coder`.

### Added: optional plugins and their delivery (spec `docs/plans/2026-11-22-slim-core-plugin-split-design.md`, section 10)
- **`--with <plugin,...>` on `scripts/install-user-level-linux.sh`.** Names are those in `.claude-plugin/marketplace.json` minus `cct`, with or without `@dagonet`; the flag may repeat or be written `--with=<list>`. The list is checked before anything is removed, so an unknown name, an empty list or an unknown argument exits non-zero with the machine unchanged. Each named plugin is installed after `cct` and the restored sub-plugins and ends up enabled, even if you had switched it off. No flag installs none.
- **Drift reads `enabledPlugins`** (above). New rows pin both directions (enabled and missing, disabled and missing, installed and not enabled, none installed, another version, CRLF python3).
- **`skills/sync-template/old-names.sh`** is the table of old names behind the sync warning. It prints `<file>:<line>: <old> -> <new>` for the project files a sync keeps, writes nothing and always exits 0. Check 76 exempts that one path (its job is to name old parts); every other file, `SKILL.md` included, stays scanned, and the check's controls pin both arms.
- **`scripts/plugin-smoke.sh` row 11 (release only):** `claude -p --plugin-dir` with `cct` alone and no optional plugin; no registered command names a script that moved. It reads at least five registrations from `hooks/hooks.json` first, so an empty read cannot pass.

### Docs
- `docs/architecture.md`: the Context Budget table gains a `wc -c` column for v7.0.0. The variant `CLAUDE.md` files, the user-level `CLAUDE.md`, the `project-instructions.md` seed, every `PROJECT_CONTEXT.md` and `AGENT_TEAM.md` moved, and the core plugin now ships 3 skills and 6 agents (9 and 10 with every optional plugin). Every figure was re-measured, none carried forward.
- `README.md`, `docs/getting-started.md` and `docs/plugin-migration-windows.md`: the install lines and the pinned tag move to v7.0.0.
- `docs/self-review/2026-11-20.md`: items 3 and 8 are marked closed and item 5 shipped through the plugin split; a line notes that the counter's `spawns` rows are now `start_models` rows. Nothing else in the report is applied.

### Fixed

- **Bootstrap and Linux installer: an installed plugin could read as missing.** Both scripts run under `pipefail` and piped `claude plugin list` (and `marketplace list`) into `grep -q`, which stops reading at the first match; when the CLI still had lines to write it died of SIGPIPE and the check failed. The bootstrap then printed the install tip instead of enabling `dotnet-tools` or `rust-tools` for the clone, and the installer re-added the marketplace. Both now capture the list first and match it in the shell. Seen once as a flaky bootstrap fixture on a loaded host; the fixture's `claude` stub now writes its list line by line with a pause, so the old shape fails reliably (it escaped only if `grep -q` took longer than the pause to exit).

### Measured
Taken from the full gate at 649be6d on agent-host-1 (`GATE PASS`), the last code commit (the fix in Fixed above), and repeated with the same counts at c21c639 (the Windows fixture fix below, test-only); the commits after them change only this CHANGELOG section. `bash scripts/test-server.sh` needed `bash server/install.sh` once in the checkout after the `VERSION` bump (`test_hatch_reads_the_same_version_file`). The bootstrap fixtures were also run directly at that commit, with the same result.
- **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED (check 50 prints as a PASS line while skipping: no system `python`, only `python3`).
- **`bash scripts/test-hooks.sh`:** 7407 passed, 0 failed, 6 skipped (7413 assertions).
- **`bash scripts/test-server.sh`:** 628 passed, 9 skipped.
- **Bootstrap fixtures** (`scripts/test-setup-project.sh`, run inside the consistency script): 66 passed, 0 failed, 62 skipped (128 assertions).
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`), at 7dc124c on agent-host-1 (about 60 min):** 0 failed in all three configurations: node 7407/0/6, python3-only 7091/0/293, jq-only 6982/0/401. The restricted skip counts rose from the v6.2.0 tree's 276 and 378 by rows this release added: 17 that need node (read-size-gate 2, bash-output-guard 2, retro 6, the agent type table in the contract hook 7) and, for jq, 6 more that need python3 (the drift script's optional-plugin CRLF arm 2, the Jev registration fixtures 4). That run failed the band check for jq (401 against 368 +/-20), so `EXP_PY_SKIP` and `EXP_JQ_SKIP` are set to the measured 293 and 401. Re-run at 506457f (about 64 min): PARSER MATRIX PASSED, the same three counts. The later fix (Fixed above) touches no hook and no parser path.
- **Windows (the PC, Git Bash):** at 280f0d5, the consistency script ALL CHECKS PASSED and the bootstrap fixtures 163 passed, 0 failed, 5 skipped (the PowerShell rows ran). The full `bash scripts/test-hooks.sh` (about 2 h 55 min): 7234 passed, 7 failed, 171 skipped (7412 assertions). All 7 failures were backlog-brief fixtures that run the hook on a private PATH. Their tool directories were filled with `ln -sf`, which copies the exe on Git Bash, and an MSYS exe outside `/usr/bin` cannot load `msys-2.0.dll`, so `grep`, `sed` and `awk` never started and the hook exited silently (its "silent" rows passed for the same wrong reason). c21c639 makes each tool there a wrapper that execs the real one by absolute path, the shape the suite already used for `rm`. The backlog-brief section re-run on the PC at c21c639: 39 passed, 0 failed, 0 skipped. The Windows total is one assertion short of Linux's 7413, so one skip count differs on Git Bash; that is not yet traced.

## v6.2.0 — 2026-11-12

Minor. A project can keep its own hook handlers in the template-owned `.claude/settings.json` and still sync clean; the same review closed one older loophole in how PROJECT-CUSTOM regions are checked; the Windows drift probe stops reporting false drift. Design and plan: `docs/plans/2026-11-11-project-hooks-in-settings-design.md` and `docs/plans/2026-11-11-project-hooks-in-settings-plan.md`.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. No template file changed. A v5.0-v6.1 skill against this server sees one more INFO line (`LINES = 30`; its own note already says to read `LINES` from the response) and does not know to leave project handlers out of the model-bump hook-list comparison, so the pause fires on them: the safe direction.

### Added: project-owned hook handlers in `settings.json` (backlog #30)
- **The case.** Motorsport-Manager-AI-Agent registers its own PreToolUse guard (`hooks/seal-grep-guard.sh`) in `.claude/settings.json`. That file is template-owned and JSON, so it has no PROJECT-CUSTOM region: status read LOCAL_EDITED and `template_verify` failed `status_clean` on every sync, and accepting the template would have dropped the guard.
- **The rule** (`server/src/template_sync/project_hooks.py`). A handler counts as the project's only when all of these hold: it is not the template's (current or base, compared type-strict); its `type` is `command` with no `args`; its `command` is exactly `bash hooks/<name>.sh`, `bash "$CLAUDE_PROJECT_DIR/hooks/<name>.sh"` or `"$CLAUDE_PROJECT_DIR"/hooks/<name>.sh` (`<name>` = `[A-Za-z0-9._-]+`); the script is a regular, non-symlink file inside the project; and the name is not one of the toolkit's own `hooks/*.sh`. With those handlers removed, the file must equal the current template (or the base, while the template has moved past the manifest hash). Anything else stays LOCAL_EDITED, exactly as before. Any error leaves the verdict alone (fail closed).
- **Status** gives the template's own status (IDENTICAL or TEMPLATE_UPDATED) plus `project_hooks: ["<event> <matcher> <command>", ...]`. **Apply** writes the new template and re-adds each project handler after the template's (same event and matcher, else a new group). **Verify** gains the INFO line `project_hooks`, directly before `tree_clean`: `LINES` is now 30.
- **The skill** (`skills/sync-template/SKILL.md`) leaves listed project handlers out of the model-bump hook-list comparison, explains the INFO line, and its healthy-line baselines move to 30 lines.
- **Loopholes closed during review**, each with a test: `1e400` overflowing to infinity, NaN, `1` vs `true` (type-loose equality), a symlinked `hooks/` directory, deep nesting, a file behind the template matching only the base, and a handler the template has since dropped.
- **Limit:** the grammar limits where a project hook's script lives, not what it decides. A project hook can still approve tool calls; the INFO line is the signal that one is registered.

### Fixed
- **A PROJECT-CUSTOM region file behind the template read IDENTICAL (backlog #31).** `region_status` accepted a file whose text outside the region matched only the base template (the one held at sync) even when the manifest already held the current template's hash. Such a file lacks what the current template added, and no sync offered the update. A base-only match now counts only while the template has moved past the manifest hash (TEMPLATE_UPDATED); otherwise the file stays LOCAL_EDITED. Status and apply share the function. Tests: `test_file_behind_the_template_is_not_green_via_the_base` (red before the fix) and `test_current_template_plus_region_with_current_hash_is_identical`.
- **The drift probe reported false drift on Windows (#217).** Windows python3 writes CRLF; `scripts/verify-user-level-drift.sh` kept the CR, so it reported false sub-plugin and cct plugin drift, and its "registered twice" check failed open. The four parser reads now strip CR. Tests: four DL14 rows in `scripts/test-hooks.sh` with a CR-appending python3 shim.

### Docs
- `docs/template-sync.md`: the `project_hooks` row and the 30-line count.
- `docs/architecture.md`: the Context Budget table gains a `wc -c` column for v6.2.0. Every figure equals v6.1.0's: the release changes no always-loaded file.

### Downstream migration
A plugin update; no template file changed, so a sync is only needed for a project with its own hook handlers.
1. The v6.1.0 recipe with `#v6.2.0`: `claude plugin marketplace remove dagonet`, `claude plugin marketplace add dagonet/claude-code-toolkit#v6.2.0`, `claude plugin install cct@dagonet` (on Linux, `bash scripts/install-user-level-linux.sh` after updating the checkout; on Windows, `docs/plugin-migration-windows.md`, reinstalling the other dagonet plugins by hand).
2. Update your toolkit checkout to the same tag (the sync server runs from it), and restart every session.
3. **A project with its own hook handler in `.claude/settings.json`:** write its `command` in one of the three shapes above, then run `/cct:sync-template`. A handler in any other shape keeps the file LOCAL_EDITED.

### Measured
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`), at 2beec5c on agent-host-1 (3714 s):** 0 failed in all three configurations.
  - node: 6561/0/6.
  - python3-only: 6266/0/276, in band (~274 +/-20).
  - jq-only: 6162/0/378, in band (~368 +/-20).
  - Against v6.1.0 (6557/0/6, 6262/0/276, 6162/0/374), the suite gained the four DL14 rows: they pass under node and python3 and skip under jq-only (their shim needs python3).
- **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED (check 42 arm 2 ran against v6.1.0; check 50 has no system `python` on this host).
- **`bash scripts/test-server.sh`:** 628 passed, 9 skipped.

## v6.1.0 — 2026-11-09

Minor. The six mcp-dev-servers install as opt-in plugins from the `dagonet` marketplace, and four hook security fixes land with them (S1-S4), plus the guard rules the plugin rename would have broken (S5). Design and plan: `docs/plans/2026-11-09-v6.1-mcp-plugins-and-security-design.md` and `docs/plans/2026-11-09-v6.1-implementation-plan.md`.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. The six template `settings.json` files gain the plugin-form tool names (S5), so a synced project takes them at its next `/cct:sync-template`; until then its rules name only the old forms, which still cover a manual install.

### Added: six MCP server plugins
- **`git-tools`, `github-tools`, `dotnet-tools`, `ollama-tools`, `rust-tools`, `python-tools`** (`plugins/<name>/`, listed in `.claude-plugin/marketplace.json`). Each is `claude plugin install <name>@dagonet`, works alone and without `cct`, and starts its server with `uvx` from one pinned commit of `dagonet/mcp-dev-servers`: tag `v0.4.0`, `0a20b97dd42733c629e369e16f4e79af81f93d47`. No clone, no venv, no `claude mcp add`. The one prerequisite is `uv`, plus the CLI the server drives (git, gh, the .NET SDK, cargo, Ollama).
- **Nothing is on by default.** Not the marketplace, not cct, not the installer. `claude plugin install` enables a plugin at user scope; for one project only, disable it at user scope and run `claude plugin enable <name>@dagonet --scope local` in the clone (gitignored `.claude/settings.local.json`). Each enabled server costs about 15-27 MB per session.
- **`ollama-tools` has three options** (Ollama URL, first-pass model, JSON extraction model) in the plugin's `userConfig`, each with the server's own default. Set them with `claude plugin configure ollama-tools@dagonet` or `claude plugin install ... --config KEY=VALUE`. No host or model name is baked in.
- **Tool names change.** A plugin server's tools are `mcp__plugin_<name>_<name>__<tool>`. See S5 below for what that did to the guards.
- **Warm-up.** A cold first start of `uvx` took about 10 s on Windows, near the MCP connect timeout. Run `uvx --from "mcp-dev-servers @ git+https://github.com/dagonet/mcp-dev-servers@0a20b97dd42733c629e369e16f4e79af81f93d47" mcp-git-tools </dev/null` once after installing (README, HOWTO).
- **Cloud sessions work**: `uv` is present there, and PyPI and GitHub are reachable.
- **Platforms:** Linux and Windows measured; macOS expected to work, untested.
- **Installer and drift probe.** `scripts/install-user-level-linux.sh` records the installed dagonet plugins and whether each is enabled before the `marketplace remove` (which uninstalls all of them), reinstalls each after the pinned `marketplace add`, restores its enabled state, and never installs one that was not there. `scripts/verify-user-level-drift.sh` requires each installed dagonet plugin at `VERSION` (a plugin that is not installed is not drift) and counts a user-scope `claude mcp` entry that shadows an installed plugin as drift (two copies of a server would run).
- **`setup-project.sh` / `.ps1`** no longer write dotnet-tools or rust-tools into a per-clone `.mcp.json`. For the dotnet, dotnet-maui and rust-tauri variants they enable the plugin at local scope when it is installed, and otherwise print one line naming it. `--mcp-dev-servers-path` is accepted for one release and ignored, with a warning. The bootstrap fixtures (check 27) follow.

### Fixed: security (each with its tests in `scripts/test-hooks.sh`)
- **S1, a lone surrogate emptied the command on python3-only hosts.** The python3 JSON reader died on a lone surrogate escape (`\udcff`) and returned rc 0 with an empty `tool_input.command`. `deny-secret-reads` takes its empty-command fast exit on that and **allowed** the call: a real fail-open on a host with python3 and no node. The git gates already refused an unreadable command, so for them S1 fixed a wrong refusal, not a bypass. Both python3 encode sites in `hooks/lib/json.sh` now use `.encode("utf-8", "replace")`, so the command keeps its text. Python writes `?` for the surrogate and node writes U+FFFD; the guards judge the rest of the command the same either way. Tests: `S1 lone surrogate: readers keep the command`, `S1 lone surrogate: the dispatcher refuses`, and the node, python3 and jq rows.
- **S2, `gc_protect_c_paths` returned empty when its tool failed.** If the text tool failed, the `-C` path protection returned an empty string and the git gates saw an empty command. They refuse an empty command, so this was a wrong refusal of every `git -C ...` call on such a host, not a bypass. It now returns the input unchanged ("never allow-all, never empty"). Test: `S2 gc_protect_c_paths: failing awk returns the input` (the stub moved from sed to awk with S4).
- **S3, the plugin registrations resolved `bash` from PATH.** Under a raw `usr\bin\bash.exe` launcher with a PowerShell PATH, `bash` could be WSL's, which exits 127: a non-blocking hook error, so the guards did not run. The registrations in `hooks/hooks.json` now run `exec "${BASH:-bash}"`, the bash that is already running the hook. Test: `S3: the plugin registrations start the running bash` (reads the registration), and check 79 below.
- **S4, a pathological command could hold the guards for up to about 56 minutes.** The dispatcher's registration carries the 3360 s timeout pre-commit-test needs, and the closed guards run under it. The cause, measured: `gc_protect_c_paths` was quadratic (one `sed` spawn per blank inside a quoted `-C` path; 8 KB took 10 s, 16 KB 37 s), and each `git push` segment cost about 70 ms. The fix has three parts: (1) `gc_protect_c_paths` is one linear `awk` pass with the same output (a failing tool still returns the raw text, S2); (2) the dispatcher refuses a command with more than 128 git/gh calls: `too many git/gh calls in one command for the safety checks: split it into several commands`; (3) it refuses a payload over 262144 bytes: `command too large for the safety checks: put it in a script file and run bash <path>`. Both refusals are exit 2 and fail closed. A host without `awk` keeps working: the call count uses `grep`. Tests: `S4 -C: awk output equals the old sed loop on ...`, `S4 -C: 16 KB quoted path is protected correctly` and `... in under 2 s`, `S4 cap: 262144 bytes routes` / `262145 bytes refuses`, `S4 git calls: 128 routes` / `129 refuses`, `S4 no awk: ls passes` / `129 git calls refuse`.
- **S5, the plugin rename must not open the guards.** Moving a server into a plugin renames its tools, and every rule that named the old form would have stopped matching with no error: auto-merge through github-tools would have left the merge gate, the five git-tools write tools would have left the deny list, and agents would have lost the GitHub and .NET tools. Every old-form name `mcp__<name>-tools__X` now has its plugin-form twin `mcp__plugin_<name>_<name>__X` in the same rule: the merge matcher in `hooks/hooks.json`, the allow and deny lists of the six templates (still byte-identical) and of `user-level-reference/settings.json`, the repo's own `.claude/settings.json`, and the agents' `tools:` lists. The old names stay, for machines that have not migrated. The git-tools write tools remain blocked under both names in cct projects. Test: `S5: the plugin-form name is gated through the hooks.json registration it ...` (the plugin-form `github_pr_auto_merge` is refused without a gate pass and allowed with one), and check 81.

### Added: consistency checks
- **Check 79** (S3): no `hooks.json` registration starts a bare `exec bash`. Two-sided: a copy with one bare `exec bash` is flagged, the real file is not.
- **Check 80:** every `plugins/*/.mcp.json` pins the one `v0.4.0` commit, runs it with `uvx`, names its own script, is listed in the marketplace at `./plugins/<dir>`, and its `plugin.json` description names `uv`. Two-sided: a wrong SHA, a wrong script name and a description without `uv` are each flagged.
- **Check 81** (S5): every old-form tool name in a guard-bearing file has its plugin-form twin in the same rule or list, and the reverse. Two-sided: an allow-only twin, a deny-only twin, and a matcher and a `tools:` line without the twin are each flagged.
- **Check 72 widened:** `plugin.json` `version` must equal `VERSION` line 1 in the cct manifest **and** the six `plugins/*/.claude-plugin/plugin.json`.

### Docs
- `README.md`: a new "MCP server plugins" section (install lines, `uv`, per-plugin CLI, the two enable patterns, memory, macOS, warm-up); the cloud recipe gains the plugin lines and `uv`.
- `mcp-servers/HOWTO.md`: the Ollama, Git, GitHub, Python, .NET and Rust sections are now the plugin install (with the ollama-tools options); the venv setup and the pre-packaging migration shrink to one upgrade note.
- `docs/architecture.md`: the Context Budget table gains a `wc -c` column for v6.1.0. Every figure equals v6.0.0's: the release changes no always-loaded file.

### Downstream migration
A plugin update plus, for a project that wants the twins, a sync. The recipe is v6.0.0's, run from outside your project folders:
1. `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v6.1.0`, then `claude plugin install cct@dagonet`. **The remove also uninstalls every other dagonet plugin.** On Linux, update the checkout first and run `bash scripts/install-user-level-linux.sh`, which reinstalls the ones you had and restores their enabled state. **On Windows (the recipe in `docs/plugin-migration-windows.md`):** run `claude plugin list --json` first, note which dagonet plugins are installed and enabled, and after the pinned add reinstall each and re-enable it by hand.
2. Update your toolkit checkout to the same tag, and restart every session.
3. **Moving an existing manual install to a plugin:** after the plugin works, remove the old registration (`claude mcp remove --scope user <name>`) and any per-clone `.mcp.json` entry for that server, or it runs twice; `verify-user-level-drift.sh` reports the user-scope entry. The old mcp-dev-servers venv is no longer used.
4. **`setup-project` no longer writes dotnet-tools and rust-tools into `.mcp.json`.** Existing `.mcp.json` entries keep working; remove them once the plugin is enabled for that clone.
5. **Cloud sessions:** append `&& claude plugin install <name>@dagonet` per server to the setup script (after `uv` is available; it is in cloud sessions).
6. Run `/cct:sync-template` in each project to take the plugin-form names in `.claude/settings.json`.

### Measured
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`), at 012e8ec on agent-host-1 (3405 s):** 0 failed in all three configurations.
  - node: 6557/0/6.
  - python3-only: 6262/0/276, in band (~274 +/-20).
  - jq-only: 6162/0/374, in band (~368 +/-20).
  - Against v6.0.0 (6515/0/6, 6222/0/274, 6124/0/370), the suite gained 42 rows, and the restricted skip counts rose by 2 and 4 (new rows that need node).
- **`bash scripts/verify-template-consistency.sh`:** ALL CHECKS PASSED (1 skipped: check 42 arm 2 needs the previous tag fetched).
- **The S4 measurements** behind the caps are in `docs/plans/measurements/v6.1-size-cap.md`; the S3 hook-shell measurements are in `docs/plans/measurements/v6.1-hook-shell.md`.

## v6.0.0 — 2026-11-02

Major. A Bash or PowerShell call used to start one hook process per guard, each with its own `bash`, `dirname`, `cat` and `node`. It now starts one dispatcher per tool that runs the guards in one process. Measured on `ls` in penumbra: the sequential sum of the hooks of one Bash call falls from 1767 to 494 ms on Windows (Git Bash) and from 697 to 123 ms on Linux (figures below). Design and plan: `docs/plans/2026-11-01-v6.0-hook-dispatcher-design.md` and `docs/plans/2026-11-01-v6.0-hook-dispatcher-plan.md`.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. This release changes no template and no server code (`user-level-reference/settings-reference.md` gets new wording only). Two changed files, `hooks/lib/json.sh` and `hooks/lib/git-cmd.sh`, are also delivered to every project by sync, for the native pre-push hook. The next `/cct:sync-template` in a project shows them as template updates; that is expected, not drift. The sync-template `SKILL.md` marker and `server/src/template_sync/VERSION` move to v6.0.0 only because consistency checks 21c-2g and 44 require them to equal `VERSION`; the skill's own `Requires` floor stays at server >= 5.2.0, because the server did not change.

### Changed
- **One dispatcher per tool (`hooks/hooks.json`, new `hooks/dispatch.sh`, new `hooks/lib/hook-class.sh`).**
  - **Registrations:** matcher `Bash` runs `hooks/dispatch.sh bash`, and matcher `PowerShell` runs `hooks/dispatch.sh powershell`. Both go through the closed plugin-missing preamble (the call is refused when the plugin files are gone) and carry `"timeout": 3360`, pre-commit-test's. The `Bash|PowerShell` group and the `Bash` group are gone, and `Read|Bash` is now `Read`.
  - **Tables, in this order:** `bash` runs no-push-main, deny-secret-reads, gate-before-merge, pre-commit-test, deny-hang-shapes, enforce-delegation. `powershell` runs no-push-main, gate-before-merge, pre-commit-test. All closed guards come first, with pre-commit-test last among them, so a hang or crash in an open or warn guard can never keep a closed guard from running.
  - **How a guard runs:** `out=$( set --; . guard.sh </dev/null )`, one subshell fork with no exec. The class, polarity and step-aside decision is the function `run-hook.sh` used, moved into `hooks/lib/hook-class.sh` and sourced by both, so there is one copy. A guard run directly (`bash hooks/x.sh`, the repo's own registrations, the native pre-push hook) behaves exactly as before.
  - **Exit codes:** rc 2 stops the run. Any other non-zero rc continues with the next guard, as Claude Code treats it today. Stdout comes out only on a final exit 0; two guards writing stdout give exit 2. Only enforce-delegation writes stdout today (its main-thread deny, with rc 0), and it is last in the `bash` table.
  - **Parse once (`hooks/lib/json.sh`):** `json_fields` remembers the parsed values of a payload for a later call with a subset of the same fields. The first call still runs the canary and the node, python3, jq fallback, so the parser matrix means what it meant.
  - **The guard edits:** the six guards and `gc_read_stdin` take the lib path from `${BASH_SOURCE[0]%/*}` instead of `$(dirname "$0")`, and read the payload from index 1 of the array `CCTD_MEMO` when the dispatcher filled it, and from stdin otherwise. Bash cannot import an array from the environment, so an injected variable can never replace the real payload of a guard run directly. Test rows check both reads from both sides.
- **Fast exits that change no verdict (the "E1" and "E2" rounds, `hooks/lib/git-cmd.sh`, `hooks/enforce-delegation.sh`).** The first PC measurement missed the approved targets, so two exits that skip work were added.
  - **E1:** `gc_read_stdin` skips its two text rewrites when they cannot change the text: the continuation join runs only when the command contains a backslash, and the `-C` path protection only when it contains `-C`. `GC_CMD` stays byte-identical for every input; trailing newlines are stripped by a builtin loop when the rewrites are skipped. All three git guards gain, in the dispatcher and standalone.
  - **E2:** inside the dispatcher, enforce-delegation passes early on a `Bash` or `PowerShell` command that has no backslash and none of `npm`, `npx`, `pytest`, `cargo`, `dotnet`, `mvn`, `gradle`, `run-gate`, `cct-gate` or `test`. It is a strict superset of what its node check would let through. The node-missing note now fires on the first command that does not take this exit, not on the first command overall.
- **`hooks/run-hook.sh`, `hooks/verify-hooks.sh`:** `run-hook.sh` sources the class lib; `verify-hooks.sh` reads the new registration shape.

### Behaviour changes
All of them, as the design lists them (§5), plus the notes found in review:
1. The guards run one after another, not in parallel. After a deny, the later guards do not run, and their side effects do not happen either (log lines, the **Test** run).
2. A deny message carries the denying guard's text, plus any warnings from guards that ran before it.
3. Every guard on Bash and PowerShell now has pre-commit-test's 3360 s timeout, the closed guards (no-push-main, deny-secret-reads, gate-before-merge) included; before, all of them except pre-commit-test had the harness default of 600 s. A guard that hangs now holds the call for up to 56 minutes instead of 10, and the guards after it in its table do not run meanwhile.
4. When the plugin files are missing, the open guards fail closed too. On Bash this already held through the closed registrations.
5. pre-commit-test's hook-wide ceiling now counts from the dispatcher's start: `cctd_prepare` resets `SECONDS`, and pre-commit-test resets it only when it runs standalone.
6. An empty dispatcher table is refused (rc 2).
7. On a host without `sed`, a command without `-C` now keeps its text for the git gates. Before, it became empty and was allowed.
8. A guard that still reads stdin inside the dispatcher sees an empty payload (`/dev/null`); a closed guard then refuses.
9. A payload holding a NUL byte is refused (rc 2). Before, `$(cat)` dropped the NUL and the guards parsed the rest.
10. A guard that crashes (rc 1, or 127) no longer shows as a non-blocking hook error: the dispatcher continues with the next guard and ends with exit 0. The verdict is the same as before; only that notice is gone.
11. A payload starting with a UTF-8 byte-order mark reaches enforce-delegation with the mark removed, so its check now judges such a payload; before, the parse failed and the call went through.

### Added
- **Consistency checks** (`scripts/verify-template-consistency.sh`):
  - Check 71 compares the registrations per tool against the fixture `server/tests/fixtures/hook-registrations-v4.4.0.json` plus the plugin-only allowlist (the set 5.2.1 was held to), with each dispatcher registration expanded to the guards in its table. It refuses a PreToolUse registration of its own for `Bash` or `PowerShell` in the plugin's `hooks.json`: only the two dispatchers may be there, because such a guard would run in a second process and could run twice.
  - Check 74 reads the guard names from the dispatcher's tables, requires `bash` and `powershell` tables, and pins their order (a two-guard swap in a copy must turn it red).
  - Check 64 requires the dispatcher registrations to carry pre-commit-test's 3360 s timeout.
- **Tests** (`scripts/test-hooks.sh`): every `check`, `check_msg` and `check_nomsg` row for one of the six guards is also run through the dispatcher's runner, and each must give the same exit code and deny text; about 2100 of the rows are those replays. The rows that call a guard directly are not replayed: enforce-delegation's stdout rows (its dispatcher path is covered by rows (s) and (E2)) and 23 rows of pre-commit-test, no-push-main and gate-before-merge. New rows cover the payload array from both sides, a crash not skipping a later guard, a syntax error denying, rc 2 stopping the run, stdout only on a final exit 0, the EXIT trap, a missing guard following its polarity, step-aside per guard, stdin as `/dev/null`, empty positional parameters, the ceiling and the empty table.

### Docs
- `docs/architecture.md`: the hook-wiring paragraph, the hook table rows and the delegation section describe the dispatcher; *Context Budget* gains the measured v6.0.0 column (see below).
- `docs/templates.md` and `user-level-reference/settings-reference.md`: wording for the new registration shape (the `CLAUDE_CODE_USE_POWERSHELL_TOOL` row, and the merge-gate, no-push-main and delegation paragraphs).
- The pins `claude-code-toolkit#v6.0.0` in `README.md`, `docs/getting-started.md` and `docs/plugin-migration-windows.md` (check 77), and the 6.0.0 installed-version and drift-probe lines there.
- `docs/architecture.md` *Context Budget*: every always-loaded figure equals v5.2.1's, re-measured with `wc -c` at the release tree (general 18,204 injected, 23,448 at the end of bootstrap). Hooks are not part of that table: their bytes never reach the model; the saving is process starts and wall time.

### Deliberately not changed
- **`agent-budget-warn`** stays its own registration with no matcher: a matcher cannot exclude Bash, and it counts every call, including calls another guard denies.
- **Read and Edit** do not go through the dispatcher in this release; that is a separate decision after these figures.
- **The template's inline "is the plugin active" guard** runs on every tool call and starts six programs; moving it to bash builtins is v6.1, after the shell Claude Code runs hook strings with has been measured.
- **No guard's decision logic changed.** Every guard still sees every Bash call; there is no prefilter that skips one.

### Downstream migration
A plugin update only; no `/cct:sync-template` is needed, because the guards run from the plugin's own files. The project copies of `hooks/lib/json.sh` and `hooks/lib/git-cmd.sh` serve only the native pre-push hook and take the update at the next regular sync. The same recipe as v5.2.1, run from outside your project folders:
1. `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v6.0.0`, then `claude plugin install cct@dagonet`. On Linux, update the checkout first and run `bash scripts/install-user-level-linux.sh` instead.
2. Update your toolkit checkout to the same tag, and restart every session. A running session keeps the hook registrations it loaded; one that is still on the 5.2.1 registrations runs the old per-guard processes.

### Measured
Hook cost per Bash call (an `ls` call in penumbra, harness `hookwall.sh`, N=10). Wall is the median with the hooks running concurrently, as Claude Code runs them; sum is the same hooks run one after another.

| | Wall median | Sequential sum |
|---|---|---|
| **PC (Windows, Git Bash, penumbra), v6 at 284ed01, 2026-11-02 15:19 after a reboot** | **347 ms** | **494 ms** |
| the installed 5.2.1, same sitting | 498 ms | 1767 ms |
| the approved targets | at most 452 ms | at most 792 ms |
| before the two fast exits (2026-11-01 18:51): v6 | 731 ms | 903 ms |
| before the two fast exits (2026-11-01 18:51): v5 | 683 ms | 1865 ms |
| **Linux (agent-host-1, penumbra, load about 1.5), v6 at 284ed01** | **111 ms** | **123 ms** |
| the installed 5.2.1, same host | 204 ms | 697 ms |

- **Process starts for an `ls` call (Linux, strace):** 4 execs and 29 forks under v6, against 41 execs and 113 forks for the v5 registration shape (six separate guard registrations) measured on this branch after the guards had dropped `dirname`; the installed 5.2.1 starts more.
- **`bash scripts/test-hooks.sh`:** 6515 passed, 0 failed, 6 skipped, at 6a5fded (v5.2.1 measured 4231/0/6). About 2100 of the rows are the guard rows replayed through the dispatcher's runner. **The suite now takes about 23 minutes on Linux instead of about 13, so every gate and the parser matrix get longer.**
- **Consistency script (`scripts/verify-template-consistency.sh`):** ALL CHECKS PASSED, 350 PASS lines (v5.2.0 measured 343) and one skipped check, check 50, which prints as a PASS line while skipping (no system `python`, only `python3`). The bootstrap-fixture block inside it ran 35 passed, 0 failed, 37 skipped (72 assertions). Measured on agent-host-1 at the release commit's tree.
- **Parser matrix (`scripts/test-hooks-parser-matrix.sh`), at b17d800 on agent-host-1:** 0 failed in all three configurations: node 6515/0/6, python3-only 6222/0/274, jq-only 6124/0/370. Both restricted skip counts rose by exactly 33 from v5.2.1 (241 and 337): the new v6 rows that need node (enforce-delegation) skip without it. That run failed the band check for jq (370 against the old 335 +/-20), so `EXP_JQ_SKIP` rose by those 33 to 368, and `EXP_PY_SKIP` is set to the measured 274 (adding 33 to the old 255 gave 288, off-centre, because 255 was already 14 above what v5.2.1 skipped). Re-run at e1eec9f (with 288): PARSER MATRIX PASSED, the same three counts.

## v5.2.1 — 2026-10-28

Patch. The merge gate can reuse a passing commit-time **Test** run when **Test** has several commands. Reported by mm-linux (Motorsport-Manager-AI-Agent). Also, the plugin's SessionEnd step no longer gets cancelled on a busy machine, which showed as `Hook cancelled` on exit (reported by the user).

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. Nothing a sync reads changed. The sync-template `SKILL.md` marker moves to v5.2.1 only because consistency check 21c-2g requires it to equal `VERSION`; its `Requires` floor stays at server >= 5.2.0, because the server did not change.

### Fixed
- **`**Gate extra**` reuse with a multi-command `**Test**` (`hooks/run-gate.sh`).**
  - **The bug:** run-gate checked the whole **Test** text as one leg with the state-free allow-list. `&` is outside that allow-list, so any **Test** of the form `a && b` was refused. The run printed `WARN **Test** or a **Gate extra** leg is not an allow-listed state-free simple command` and ran the full **Gate**, so the reuse never engaged.
  - **The fix:** **Test** is now split on `&&` exactly like the **Gate extra** legs, and every part is checked. A leading or trailing `&&` on **Test** refuses, like on **Gate extra**; an empty middle part already did.
  - **Still refused:** a part that changes shell state (`cd sub && bash t.sh` as **Test**), because that state would carry into the extra legs in the full Gate.
  - **Workaround for older versions:** a single-command **Test** (a script).
  - **Tests:** new rows in `scripts/test-hooks.sh` (`v5.2.1 ...`): a two-command Test reuses and records its leg; a Test with a `cd` part, and a Test with a leading, trailing or doubled `&&`, all refuse.
- **`SessionEnd hook [bash "${CLAUDE_PLUGIN_ROOT}/hooks/cct-session.sh" end] failed: Hook cancelled` on exit (`hooks/hooks.json`, `hooks/cct-session.sh`).**
  - **The cause:** Claude Code gives all SessionEnd hooks together 1.5 s, unless one of them declares a `timeout`; then the budget is the largest declared one, capped at 60 s (read from Claude Code 2.1.312; `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` overrides it). The marker removal declared none and started seven programs (`bash`, `cat`, `grep`, `head`, `sed`, `id`, `rm`): about 11 ms on an idle host, but a loaded host slows every process start to seconds, and the step was cancelled.
  - **The effect:** this session's marker file stayed behind. It matters only to a `--resume` of the same session without the plugin; markers older than 30 days are deleted anyway.
  - **The fix:** the registration declares `"timeout": 5`, and the script reads its input with bash builtins, so the end path starts only `bash` and `rm` (5 ms against 13 ms, measured on agent-host-1). Check 74 now also requires that `timeout` to be between 2 and 60 s.
  - **Tests:** new rows in `scripts/test-hooks.sh` (`v5.2.1 session end ...`): with only `rm` on `PATH` the marker is still removed; the first `session_id` in the input wins.

### Downstream migration
The same measured recipe as v5.2.0. Run it from outside your project folders:
1. `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v5.2.1`, then `claude plugin install cct@dagonet`. On Linux, update the checkout first and run `bash scripts/install-user-level-linux.sh` instead.
2. Update your toolkit checkout to the same tag, and restart every session.
No `/cct:sync-template` is needed: `run-gate.sh`, `cct-session.sh` and `hooks.json` all ship in the plugin.

### Measured at the release tree (host agent-host-1)
- `bash scripts/test-server.sh`: 553 passed, 0 failed, 9 skipped (unchanged from v5.2.0; the server did not change).
- Consistency script (`scripts/verify-template-consistency.sh`): ALL CHECKS PASSED, 343 PASS lines (as v5.2.0) and one skipped check. The skipped check is check 50, which prints as a PASS line while skipping (no `python`, only `python3`). The bootstrap-fixture block inside it ran 38 passed, 0 failed, 34 skipped (the PowerShell cases).
- `bash scripts/test-hooks.sh`: 4231 passed, 0 failed, 6 skipped (4237 assertions; v5.2.0 measured 4215/0/6, +16 for the new `v5.2.1` rows). Measured by the parser matrix's node configuration on the fix commit; the release tree differs from it only in this CHANGELOG section and in how one new test row builds its stand-in `rm` (a wrapper script instead of a link, so it also runs under Git Bash). The merge gate's run on the release tree is recorded in the pull request. The matrix passed: python3-only 3973/0/241, jq-only 3877/0/337, both skip counts in band.

## v5.2.0 — 2026-10-17

Minor. Removes the agent friction open-brain measured on 2026-10-17: `.env.<name>.example` templates are readable, `cct-gate` can gate a work tree it is not standing in, and `.gitattributes` gets a project section. Adds the plugin-scope upgrade note to the migration docs.

**Floor reviewed: unchanged at >=v5.0.0.** `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. The server and the templates ship from the same checkout, and `template_load_manifest` refuses a sync-template skill body older than the checkout's marker (`load_skill_refusal` in `server/src/template_sync/v3.py`), so a template that needs the new skill cannot be synced by an older one. The sync-template `SKILL.md` marker moves to v5.2.0 because consistency check 21c-2g requires it to equal `VERSION`, and the skill's own `Requires` floor rises from server 5.1.2 to 5.2.0 (see Changed).

### Added
- **`hooks/deny-secret-reads.sh` allows `.env.<name>.example` templates.** A basename that is exactly `.env.example`, or matches `^\.env\.[A-Za-z0-9_-]+\.example$` (compared lowercased), is no longer a secret read. The test is per path word, so `cat .env.local.example .env` is still refused. For a Bash or PowerShell command the new exemption is withheld for a word containing `$`, a backtick, `\`, `{`, `}`, `*`, `?`, `[` or `,`, so `cat .env$IFS/.env.local.example` is refused; the Read tool's `file_path` never gets that guard. Still refused: `.env.example.bak`, `.env.local`, `.env.examples`, `.env.local.example.txt`. `.env..example` was never secret-shaped (the suffix must start with `[A-Za-z0-9_-]`) and stays allowed; a row pins that. The stale header sentence that named consistency check 22b as the guard now names the pattern and the `(DSR)` rows in `scripts/test-hooks.sh`.
- **`cct-gate [<work tree directory>]`.** The gate runs against the given directory instead of the current one, so a worktree agent needs no wrapper script. It fails closed, exit 2 with `cct-gate: refused: ...`: more than one argument, an empty argument, and a path that is missing, a file or not inside a git work tree. It resolves the work tree's toplevel with `git -C` and changes into that absolute path (an exported `CDPATH` cannot redirect a relative argument), and it never falls back to the current directory. With no argument the flow, exit codes and artifact are as before. `--help` documents the argument; the five coder agents, `AGENT_TEAM.md` (six variants) and `docs/verification.md` say so.
- **`.gitattributes` carries a PROJECT-CUSTOM region.** All six variant files end with `# <!-- PROJECT-CUSTOM:BEGIN -->` and `# <!-- PROJECT-CUSTOM:END -->` (`#` lines, which git ignores), byte-identical; a project's own attribute lines go between them. New consistency check 78 pins the pair and the byte-identity. A consumer whose local `.gitattributes` lines sit outside any region keeps seeing `LOCAL_EDITED` on that file until it moves them between the markers once; the sync skill says so.
- **Agent wording.** The `AGENT_TEAM.md` Git Worktrees block and the five coder agents (`coder`, `dotnet-coder`, `java-coder`, `python-coder`, `rust-coder`) give a worktree agent three rules: use literal absolute paths, with no shell variables or brace expansion in git, sed, find and npm commands, and put longer sequences in a script file; never point `git -C` at the shared checkout (the harness refuses it); and create a worktree from your own worktree with `git worktree add <absolute path>`. `ops` carries the first two. `AGENT_TEAM.md` Task Brief Upfront also states the agent budget (about 120 tool calls) and to split large docs restructures into tasks of at most about 80 calls, one file group per task. Wording only; no hook changed for it.

### Changed
- **The template-sync server splits a `.gitattributes` region at the start of the BEGIN line** when only `#` characters and blanks precede the marker, so the `# ` travels with the region and a three-way merge re-attaches a valid `# <!-- PROJECT-CUSTOM:BEGIN -->` line. Column-0 markers (`AGENT_TEAM.md`, `CLAUDE.md`) split as before. `skills/sync-template/region.sh` (3.0.2) treats an empty `#` region as EMPTY: `is_empty` ignores a line that is only `#` and whitespace, and `--body` drops a `#`-only prefix on the END line.
- **A `three_way` merge puts the project's region back in front of the text that followed it,** instead of appending it after (only for a clean merge at a line boundary; after a conflict hunk the region is still appended on its own line), so `auto_merged` no longer carries an extra blank line above the BEGIN marker (it kept a file `LOCAL_EDITED` after the project line had been moved into the region and finalized; fixed for `AGENT_TEAM.md` and `.gitattributes` alike, with a test that runs the whole sequence).
- **The sync-template skill now needs server >= 5.2.0** (`Requires` line and `docs/template-sync.md`; 5.1.2 before). The `.gitattributes` region merge needs the line-start split above, and step 1 stops below the floor. Two skill prose fixes ride along: the stale claim about `.claude/agents/*.md` regions, and a blockquote paragraph that ran into the next one.
- **`audit_keys` reports an optional key held only under its deprecated spelling in `deprecated_keys` only.** This replaces the v4.5.0 behaviour, which described such a key as "still honoured" and also listed it in `optional_absent`: a `Test` key held only as `Test Command` now appears only in `deprecated_keys`. A required key under a deprecated spelling is unchanged (`missing_declared_keys` with the `deprecated_spelling` reason), and an optional key held under both spellings is in neither `missing_declared_keys` nor `optional_absent`.
- **Three stale v4 wordings in server output** now name the plugin: the Post-edit build `effect_when_absent` and `none_meaning` in `templates/ownership.json` ("the plugin's post-edit-build hook") and the matching `docs/template-sync.md` row, the Test and Gate-checked branches `none_meaning` text, and a `mcp.py` docstring that says `cct-gate`.

### Docs
- `docs/plugin-migration-windows.md` gains a "Project-scope records" paragraph (see Downstream migration).
- The pins `claude-code-toolkit#v5.2.0` in `README.md`, `docs/getting-started.md` and `docs/plugin-migration-windows.md` (check 77), and the 5.2.0 installed-version and drift-probe lines there.
- `docs/architecture.md` *Context Budget* gains the measured v5.2.0 column: only the on-demand `AGENT_TEAM.md` moved (17,941 → 18,960 B); every always-loaded figure equals v5.1.2's.

### Deliberately not changed
- **The agent-budget hook (`hooks/agent-budget-warn.sh`).** The "hook error" lines open-brain saw were the designed 120-call and 180-call ceilings ("BUDGET: this spawn has made 120 tool calls ... Stop expanding and land what you have"): 15 lines from 7 spawns. Claude Code labels every exit-2 PreToolUse block "PreToolUse:<tool> hook error". There was no missing-file error and the registration guard never fired. The budget wording above is the only change.
- **Pre-existing `deny-secret-reads` expansion bypasses** (`cat .env$x`, backticks, brace expansion, escapes, backslash paths, `cp` or `ln` to an example name) are not fixed here; they stay on the backlog.

### Downstream migration
The same measured recipe as v5.1.2 (`claude plugin marketplace update` and `claude plugin update` do not move a tag-pinned install, and `claude plugin marketplace remove` also uninstalls `cct`).
1. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v5.2.0`, then `claude plugin install cct@dagonet`, back to back.
   On Linux, pull the checkout first and run `bash scripts/install-user-level-linux.sh` instead; it installs the checkout's own tag and runs the same `marketplace remove`, so the next note covers it too.
   The remove-and-reinstall drops a project-scope `cct@dagonet` record, can delete `"cct@dagonet": true` from that project's tracked `.claude/settings.json`, and recreates only the user-scope record (measured, claude 2.1.301). Run it from outside your project folders; afterwards run `git status` in each project that had a project-scope install (run `claude plugin list --json` before the remove to see them) and restore the file with `git checkout -- .claude/settings.json` if it changed. If a project session offers to install `cct@dagonet` again, answer "user scope".
2. Pull your toolkit checkout (the one that runs the template-sync server) to the same tag, and restart every session before the next `/cct:sync-template`. The skill now needs server >= 5.2.0: a session still on the 5.1.2 server is stopped at step 1.
3. Projects pick up the `.gitattributes` region and the `AGENT_TEAM.md` wording at their next `/cct:sync-template`. A project whose own attribute lines sit outside any region sees `LOCAL_EDITED` on `.gitattributes` until it moves them between the two marker lines once. This is not urgent.

### Measured at the release tree (host agent-host-1)
- `bash scripts/test-server.sh`: 553 passed, 0 failed, 9 skipped (v5.1.2 measured 539 passed, 9 skipped), after the `VERSION` bump and `bash server/install.sh` in the worktree.
- Consistency script (`scripts/verify-template-consistency.sh`): ALL CHECKS PASSED, 343 PASS lines (v5.1.2 measured 341) and one skipped check; the bootstrap-fixture block inside it ran 38 passed, 0 failed, 34 skipped (72 assertions, the 34 skips are the PowerShell cases). The skipped check is check 50, which prints as a PASS line while skipping (no `python`, only `python3`), as in v5.1.2. Check 42 arm 2 ran this time, because the tag `v5.1.2` exists.
- `bash scripts/test-hooks.sh`: 4215 passed, 0 failed, 6 skipped (4221 assertions; v5.1.2 measured 4167/0/6), measured by the merge gate on the release tree.

## v5.1.2 — 2026-10-17

Patch. The sync agent no longer has to copy a sha256 per file into the finalize call, and a placeholder left unresolved in a written file is reported instead of passing silently. Closes #210.

**Floor reviewed: unchanged at >=v5.0.0.** Older skill bodies pass full apply results to `template_finalize_sync`, and the server still accepts those unchanged, so `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. The sync-template `SKILL.md` marker moves to v5.1.2 only because consistency check 21c-2g requires it to equal `VERSION`.

### Added
- **`template_finalize_sync` derives an applied file's manifest entry itself (#210).** An `applied_files` item may now be a bare path string or a `{"file_path", "action"}` object. The server takes the ownership from the stored manifest entry, else from the ownership rules, and the hash from the rendered template, which is what `template_apply_file` records for a template unchanged since the apply. A path-only item for a file applied with `source="provided"` (a keep-mine splice) therefore records the template's hash, not the spliced content's. An item the server cannot derive (the template file is gone, a `project`-class path, `CLAUDE.md` still inside the v3 migration window, a `..` path) refuses the whole finalize and writes nothing. Full apply results are accepted exactly as before.
- **`template_apply_file` reports `unresolved_placeholders` (#210).** A written result lists, sorted and without braces, the `{{NAME}}` placeholders still present in the content that landed, which happens when the manifest has no value for a key the template uses. With every key present the list is empty.
- **The sync skill uses both.** Step 7 passes paths and actions to finalize, with no hashes, and the report's Warnings line lists the unresolved placeholders per file. The post-apply placeholder sweep stays: it covers files this sync did not apply.
- **The sync skill now needs server >= 5.1.2.** Step 7 sends path-only applied items with no fallback, and only a 5.1.2 server derives them. The stated floor in the skill's `Requires` line and in `docs/template-sync.md` moves from 5.0.0 to 5.1.2; step 1 compares `server_version` with that floor and stops below it, which is the guard when the plugin is at v5.1.2 but the checkout and server are still at 5.1.1 (the stale-server check passes there). A server older than the pulled checkout is also refused by `template_load_manifest`'s stale-server check. `requires_skill` is a different floor (the skill version the server accepts) and is unchanged.
- **A v2 manifest refuses a path-only applied item.** The v2 finalize validation now says `path-only applied items need manifest v3 or later: migrate first` and writes nothing, instead of skipping the item while still writing the manifest.
- **Issue triage.** #173, #174 and #175 were closed on 2026-10-17. The items still live in them became #210, which this release closes.

### Downstream migration
The same measured recipe as v5.1.1 (`claude plugin marketplace update` and `claude plugin update` do not move a tag-pinned install, and `claude plugin marketplace remove` also uninstalls `cct`).
1. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v5.1.2`, then `claude plugin install cct@dagonet`, back to back.
   On Linux, pull the checkout first and run `bash scripts/install-user-level-linux.sh` instead; it installs the checkout's own tag.
2. Pull your toolkit checkout (the one that runs the template-sync server) to the same tag, and restart every session before the next `/cct:sync-template`.

### Measured at the release tree (host agent-host-1)
- `bash scripts/test-server.sh`: 539 passed, 0 failed, 9 skipped (v5.1.1 measured 522 passed, 9 skipped). The suite needs `bash server/install.sh` once after the `VERSION` bump, because `test_hatch_reads_the_same_version_file` compares the installed metadata with `VERSION`.
- Consistency script (`scripts/verify-template-consistency.sh`): ALL CHECKS PASSED, 341 PASS lines and 1 skipped check; the bootstrap-fixture block inside it ran 38 passed, 0 failed, 34 skipped (72 assertions, the 34 skips are the PowerShell cases). The one skipped check is check 42 arm 2 (the non-decreasing `Floor reviewed` comparison with the previous release tag): the tag `v5.1.1` did not exist locally when this tree was measured, because v5.1.1 was still unmerged. That is why the count is 341 and not v5.1.1's 342; once v5.1.1 is tagged the arm runs again. Check 50 prints as a PASS line while skipping (no `python`, only `python3`), as in v5.1.1.
- `bash scripts/test-hooks.sh`: 4167 passed, 0 failed, 6 skipped (the release touches no hook; measured by the merge gate on the release tree).

## v5.1.1 — 2026-10-16

Patch. Fixes from the v5.1.0 rollout to the first projects, template and sync-skill wording, and a README rewritten as a plugin-era product page.

**Floor reviewed: unchanged at >=v5.0.0.** The templates changed only wording and the sync skill needs no new server behaviour, so `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. The sync-template `SKILL.md` marker moves to v5.1.1 because consistency check 21c-2g requires it to equal `VERSION`.

### Fixed
- **`scripts/verify-user-level-drift.sh` was refused by the toolkit's own pre-commit-test when typed as `bash …/verify-user-level-drift.sh`.** Cause: a `$'\r'` added in v5.0, plus git words, inside the first 16 KB the gate scans. Every consumer sync reported "User-level: drift not checked". The script now builds the CR with `printf`. New `scripts/test-hooks.sh` rows pin that the user-typed scripts pass and that a dollar-quote plus a git word is still refused. (e3a30e1)
- **`hooks/enforce-delegation.sh` deny text** (the Edit/Write branch and the Bash branch) names `cct:coder`, `cct:ops` and `cct:tester`, and the Edit/Write branch names "the deny-claude-md-writes hook", in place of the bare v4 names. (c65d9e7, plus the final review)
- **`/cct:jev status` and `/cct:jev on` say why routing is off in a clone still on the v4 layout:** "this checkout still runs its own v4 hooks/lib/agent-model.sh; Jev routes here once the project is synced to v5 (/cct:sync-template)". (1a2be66)
- **`scripts/test-setup-project.sh`: four stale bootstrap rows.** They compared `.claude/agent-grants.json` with `templates/general/.claude/agent-grants.json`, which v5.0 removed, so consistency check 27 has failed on every host with PowerShell since v5.0 (found on the PC at 343df64). The rows are removed; the v5 layout rows already assert the file is absent. Linux never ran them: they sit inside the PowerShell-present block.

### Changed
- **The six template `CLAUDE.md` files:** the RETRO line no longer names `hooks/retro-brief.sh`, a file a v5 project does not have; two superpowers 7.0.0 lines: specs and plans go in `docs/plans/`, and writing-plans takes Subagent-driven, not Native. +176 B in every variant.
- **The sync-template skill:**
  - the step-3 probe tests the hook that really runs;
  - step 2c lists mentions of deleted hooks in kept agents, `project-instructions.md` and the `AGENT_TEAM.md` region;
  - placeholders are rendered before the diffs are shown;
  - one confirmation covers the model-bump pause;
  - the auto-mode classifier may refuse the agent's merge of the sync PR, so the user merges it;
  - a transient `HOOK SCRIPT MISSING` right after the post-merge pull is explained;
  - snippets use absolute paths;
  - "0 referenced" is named as the expected reading after a v5 sync (steps 6b and 1c);
  - a comment-only once-note clears on the next finalize on its own, so adopting it is optional;
  - the agent-grants backup scope: for `.claude/agent-grants.json` the directory is `.claude/`, and untracked runtime files there (for example `liveness.log`) are backed up and never deleted;
  - the first-sync paragraph adds that the same build-environment setup applies after any dependency-bump PR merged since the last install;
  - "gates are live immediately" holds for the checkout the session runs from, so a sync done in a separate worktree takes effect there.
- **The template-sync refusal messages** (`server/src/template_sync/v3.py`) give the measured remedy for a tag-pinned plugin (remove, add, install, restart) in place of `claude plugin update cct@dagonet`, which does not move a pinned install. Message text only; no server logic changed.
- **`docs/plugin-migration-windows.md`:** step 3 moves only the toolkit's listed files and deletes `hooks/` only if it is empty; step 4 says Jev routes in a v4 clone only after its v5 sync. Its "Later releases" paragraph was rewritten to the same measured upgrade story (remove, add, install; pull the checkout to the same tag; restart before the next sync). (d0ca3a3, 1457737)

### Docs
- **The README is rewritten as a plugin-era product page** (what the plugin gives you, install, start a project, upgrade). `AGENTS.md` now points to the README's Install section instead of carrying its own unpinned command.
- **`docs/history.md` is new.** The README's release history moved there verbatim (relative links adjusted), and the README's per-release measured table is frozen there at v5.1.0. The live per-release column is now `docs/architecture.md` *Context Budget* only; the root `CLAUDE.md` invariant says so.
- **The `docs/architecture.md` model/effort and principles tables moved in from the README,** and its *Context Budget* gains the v5.1.1 measured column.
- Stale instructions fixed in `docs/getting-started.md`, `docs/setup.md` (names the MCP config `~/.claude.json` and uses the `cct:` names and `cct-gate`), `docs/templates.md`, `docs/verification.md`, `docs/design-rationale.md` and `docs/template-sync-migration-contract.md`. `docs/template-sync.md` gives the same upgrade story as the README. (1feb27c, b223141, dd3a109)
- **Correction to the v5.0 notes:** v5.0's migration step 4 said the plugin's project-only hooks act "from the next session on". Measured on 2026-10-16, they act at once, on settings hot-reload, mid-sync. Harmless.

### Downstream migration
Measured on 2026-10-16 in a temp HOME with claude 2.1.301: `claude plugin marketplace update` and `claude plugin update` do NOT move a tag-pinned install, and `claude plugin marketplace remove` also uninstalls `cct`.
1. Run `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#v5.1.1`, then `claude plugin install cct@dagonet`, back to back.
   On Linux, pull the checkout first and run `bash scripts/install-user-level-linux.sh` instead; it installs the checkout's own tag.
2. Pull your toolkit checkout (the one that runs the template-sync server) to the same tag, and restart every session before the next `/cct:sync-template`. A session that syncs after the pull but before its restart is refused: the v5.1.1 server will not sync a session still running the v5.1.0 skill body, because the `SKILL.md` marker moves to v5.1.1. Restart it.
3. Projects pick up the template `CLAUDE.md` lines at their next `/cct:sync-template`. This is not urgent.

### Measured at the final code commit (host agent-host-1)
- Consistency script (`scripts/verify-template-consistency.sh`): ALL CHECKS PASSED, 342 PASS lines at the release tree, and the bootstrap-fixture block inside it ran 38 passed, 0 failed, 34 skipped (72 assertions). The 34 skips are the PowerShell cases (no PowerShell on this host). An earlier run of this tree showed 37 skips: the extra 3 were cases needing `server/.venv`, which the worktree did not have at that time; the venv now exists. Check 50 always skips on this host (no `python`, only `python3`) and prints as a PASS line; it skipped the same way at v5.1.0, so it is not new.
- `bash scripts/test-hooks.sh`: 4167 passed, 0 failed, 6 skipped (4173 assertions; the final-review round added the Bash-branch deny-text fixture). The J-PY pin `JPY_WANT` rose from 140 to 145: the five tests added in `skills/jev/tests/test_ctl.py` for the v4-clone message had not been counted, and the first full run of this tree failed on it. (v5.1.0 measured 4160 passed, 6 skipped.) `bash scripts/test-server.sh`: 522 passed, 9 skipped (the final-review round changed refusal-message text in `server/src/template_sync/v3.py` and the one test that pins it; no server logic changed).
- Windows (the PC, Python 3.14.2, Git Bash):
  - At 1a2be66: the Jev unit suite ran 145, OK; the typed `bash scripts/verify-user-level-drift.sh v5.1.0` was not refused and reported 0 drift; `bash -n` was clean on the drift script and `hooks/enforce-delegation.sh`.
  - At 764f60a: the Jev unit suite ran 145, OK (30 s); `bash -n` was clean on `scripts/verify-user-level-drift.sh`, `hooks/enforce-delegation.sh` and `scripts/test-hooks.sh`.
  - At 343df64: an excerpt of `scripts/test-hooks.sh` (the delegation deny-text rows and the typed-script rows) ran 9 passed, 0 failed. `bash scripts/verify-template-consistency.sh` failed only check 27 (bootstrap fixtures 107 passed, 4 failed, 5 skipped: the four stale rows in Fixed).
  - At 775faa9 (the fix above): `bash scripts/test-setup-project.sh` ran 107 passed, 0 failed, 5 skipped (112 assertions), rc 0. The other consistency checks were green at 343df64, and nothing outside that file and this CHANGELOG changed since.
  - Not run on Windows for this release: the full hook suite. This is a patch release whose code changes were proven above, so the 3-6 h Windows run was skipped by decision.

## v5.1.0 — 2026-10-15

Minor. The optional Jev spawn router becomes a one-week trial: it may pick any model, applies a confident effort, runs at threshold 0.65, no longer trips the egress filter on the Claude-Session URL, and a new script tallies the trial across machines. v5.1 builds on v5.0.0 (the `cct` plugin).

**Floor reviewed: unchanged at >=v5.0.0.** No template changed, so `requires_skill` in `templates/ownership.json` stays `>=v5.0.0`. The sync-template `SKILL.md` marker moves to v5.1.0 because consistency check 21c-2g requires it to equal `VERSION`.

**Baseline** (measured 2026-10-14 on both machines, before v5.1): 582 Jev events, 4 applied (0.7%); not applied: low-confidence 40%, egress-refused 33%, kept 26%.

### Added
- **`claude_session` masking pattern** in `skills/jev/redact.py`: `claude.ai/code/session_<id>` is masked before a spawn brief leaves the machine, with a `(?![\w-])` guard so a secret glued to the id is not cut. It caused 106 of 109 egress refusals in MM (measured); a replay over 121 refused events clears 115.
- **`scripts/jev-tally.py [--since YYYY-MM-DD] [--threshold T] [ROOT ...]`**: reads every `<repo>/.git/jev/events/*.json` under each ROOT (default `~/git`; the PC passes `G:/git`) and prints events, applied, up/down model moves, not-applied reasons, effort applied, latency, per-repo and per-day counts and confidence buckets. Unreadable or non-event files are skipped and counted.
- Event fields `effort_emitted`, `effort_reason` and `threshold`; `/cct:jev report` gains an "effort applied" line.

### Changed
- **Jev may emit any model** (`skills/jev/jev_route.py`). A review or architect type never gets a model below sonnet.
- **A confident effort is applied**: confidence at or above the threshold, different from the agent file's `effort:`, and no explicit `effort` in the call.
- **Reviewers and architects never get a LOWER effort** (user decision). A role type whose agent effort is unset or unknown (for example `max`) gets none.
- **Threshold 0.65**: `THRESHOLD_DEFAULT` and the config written by `/cct:jev on` (`jev_ctl.py`) both use 0.65.
- `out-of-bounds` leaves `REASONS` (nothing produced it); a floor model of "" never emits `"model": ""`; the router's stderr line prints `unchanged` instead of `None`.
- The sync-template skill marker is v5.1.0.
- `skills/jev/tests/test_tally.py`: the bucket test also asserts the buckets at threshold 0.8, and the non-event test includes a `{"ts": null}` file.

### Trial
The 0.65 threshold is a ONE-WEEK trial. The week starts on the day v5.1 reaches each machine. Before it starts, run `/cct:jev status` in each clone and confirm `threshold 0.65`: a clone that got the plugin update but not `/cct:jev on` still runs at 0.8. Use the last re-arm date as `--since`. After the week:

    python3 scripts/jev-tally.py --since <date>            # agent-host-1 (~/git)
    python3 scripts/jev-tally.py --since <date> G:/git     # PC

The tally prints the threshold mix (events carry a `threshold` field: the one used, or None when no API call was made) and a count of `effort_reason` values. Compare the result against the baseline above (applied rate, effort applied, egress-refused share). Expect a higher cost: nearly every disagreement is an upgrade.

### Known limits
- **`CLAUDE_CODE_EFFORT_LEVEL` set**: Claude Code then drops `effort` from the Agent schema and strips the router's effort. The spawn still runs, but `effort_emitted` over-counts.
- **Agents with no `effort:` in their file** (built-ins, `general-purpose`) get Jev's effort whenever it is confident, so expect a cost increase. The trial measures it.
- **The tally's confidence buckets use `--threshold`**, not each clone's `config.json` (`/cct:jev report` does read the clone's threshold, and counts "effort applied" only over events that carry `effort_emitted`).

### Downstream migration
1. Update the plugin with the v5.0.0 recipe: `claude plugin marketplace remove dagonet`, `claude plugin marketplace add dagonet/claude-code-toolkit#v5.1.0`, `claude plugin install cct@dagonet`.
2. Restart the session.
3. Re-run `/cct:jev on` in every clone where Jev is on. Until then that clone's `config.json` keeps threshold 0.8.

### Measured at the final code commit (host agent-host-1)
- Consistency script (`scripts/verify-template-consistency.sh`): ALL CHECKS PASSED, 342 PASS lines, 0 skipped, at 16752be (main with the v5.0.0 tag merged in; check 42 arm 2 now compares against v5.0.0).
- `bash scripts/test-hooks.sh`: 4160 passed, 0 failed, 6 skipped (4166 assertions).
- `bash scripts/test-server.sh`: 522 passed, 9 skipped.
- J-PY (Jev Python tests inside the hook suite): 140 tests, `JPY_WANT=140` (134 before the final-review round; +6 for the threshold field, report buckets and effort-reason count, and the empty-floor-model case). The hook suite and server counts above were re-measured by the gate after main (v5.0.0) was merged in.
- Parser matrix (`bash scripts/test-hooks-parser-matrix.sh`, agent-host-1, at 7e89d97): PARSER MATRIX PASSED. node 4160 / 0 / 6 (4166); python3-only 3905 / 0 / 241 (4146, in band ~255 ±20); jq-only 3809 / 0 / 337 (4146, in band ~335 ±20). The closing commit after it moves one line in `skills/jev/jev_route.py`: the `threshold` field is set only once a call is made, not on a `deadline` event. No parser path is touched.
- Windows (the PC, Python 3.14.2, Git Bash) at ae9a35e: the Jev unit tests ran 140, OK. v5.1 changes no hook script, so the full Windows hook suite was not re-run; v5.0's Windows rows stand.

## v5.0.0 — 2026-10-14

Major. The user level ships as the Claude Code plugin `cct@dagonet`.

**Floor reviewed: raised to >=v5.0.0.** `requires_skill` in `templates/ownership.json` rises from `>=v4.1.0` to `>=v5.0.0` (spec §4 step 1), so a v4.x sync skill refuses to sync a project to v5.0 and cannot add the plugin-off guard to a machine without the plugin. The skill's own server minimum rises to 5.0.0 (`template_load_manifest` takes `skill_version` only from v5.0). The manifest `requires_server` floor stays `>=4.1.0`.

**Every toolkit release now needs the plugin moved to it (and a session restart) before `/cct:sync-template`**, because the server refuses a skill marker below the template floor and below the checkout's own marker. For a `#tag`-pinned marketplace (the install line in the README) that is `claude plugin marketplace remove dagonet`, then `claude plugin marketplace add dagonet/claude-code-toolkit#<new tag>`, then `claude plugin install cct@dagonet` (the remove also uninstalls the plugin). Measured with `claude` 2.1.299 against a local two-tag marketplace: `claude plugin update cct@dagonet` and `claude plugin marketplace update` both answer "already at the latest version" and never advance a pinned install, and `marketplace add` over the existing entry is refused. `scripts/install-user-level-linux.sh` runs this sequence itself, after checking the tag is reachable (a die after the remove prints the recovery commands). The unpinned form (`claude plugin marketplace add dagonet/claude-code-toolkit`, the one the plugin-off guard prints) tracks the default branch, and `claude plugin update cct@dagonet` advances it; the pinned form needs the remove/add/install recipe above.

### Added
- **The `cct` plugin.** `.claude-plugin/plugin.json` (name `cct`, version == `VERSION` line 1) and `.claude-plugin/marketplace.json` (marketplace `dagonet`, source `./`). Install id `cct@dagonet`.
- **`hooks/hooks.json`**: every toolkit hook, run in parallel, registered in the form `bash "${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.sh" <name>` (no dispatcher). The five closed-class hooks (`pre-commit-test`, `no-push-main`, `gate-before-merge`, `deny-secret-reads`, `deny-claude-md-writes`) carry v4's inline existence check in front of the `exec bash`: if the plugin directory vanished under a running session (the installer's marketplace remove orphans, then deletes, the old version dir), they exit 2 with `BLOCKED: cct plugin files are missing ... restart this session` instead of bash's non-blocking 127. Open and warn entries stay bare and fail open. Two hooks have two registrations: `enforce-delegation` (Edit/Write/NotebookEdit and Bash) and `gate-before-merge` (Bash/PowerShell and the two merge MCP tools). `cct-session.sh` is registered directly, for SessionStart and SessionEnd, without `run-hook.sh`.
- **`hooks/run-hook.sh`**: the one wrapper. It classes each hook `machine` or `project` (a project-class hook exits 0 unless `$CLAUDE_PROJECT_DIR/.claude/template-manifest.json` exists), steps aside when the project's `.claude/settings.json` or `~/.claude/settings.json` still registers the same `hooks/<name>.sh`, applies the v4.6.1 polarity on a missing script, then execs the hook.
- **`hooks/cct-session.sh`**: SessionStart writes the marker `${TMPDIR:-/tmp}/cct-<uid>/<session_id>`; SessionEnd removes it; markers older than 30 days are swept.
- **The plugin-off guard**: an inline PreToolUse entry with an empty matcher in every template `.claude/settings.json`. It refuses every tool call (exit 2) unless the session's marker exists: `BLOCKED: the cct plugin is not active in this session. Install it with /plugin marketplace add dagonet/claude-code-toolkit and /plugin install cct@dagonet, then restart the session.` It does not honour `.claude/git-guard-off`.
- **`bin/cct-gate`**: runs the plugin's `hooks/run-gate.sh` for the project in the cwd; projects allow `Bash(cct-gate*)`. Block messages name `cct-gate` under the plugin (`gc_gate_cmd`). The toolkit repo itself keeps `bash hooks/run-gate.sh`.
- **`agents/`** (10 agents, named `cct:<name>`), **`skills/`** (9, `/cct:<skill>`) and **`output-styles/pm-report.md`** (`cct:pm-report`) at the plugin root.
- **Jev in the plugin**: `hooks/jev-route.sh` and `hooks/jev-notice.sh`, registered by the plugin and gated on `<git common dir>/jev/config.json`.
- **`scripts/lib/v4-user-leftovers.txt`**: the one list of v4.x user-level files, read by the Linux installer, the drift probe and the Windows doc.
- **`docs/plugin-migration-windows.md`**: the PC's documented steps.
- Consistency checks 72–77 (`plugin.json` version == `VERSION`; `marketplace.json`; `hooks.json` and `run-hook.sh` agree; no plugin agent carries `hooks:`; every `cct:<agent>` the docs name exists; every `claude-code-toolkit#v` pin literal in the user-facing docs equals `v` + `VERSION`); server test `test_release_floor_is_v5_and_refuses_every_v4_skill`.

### Changed
- **Templates ship no `.claude/agents/` and no hook registrations.** A template's `settings.json` carries the permissions, `enabledPlugins` (`cct@dagonet`) and the plugin-off guard only. Every variant's `CLAUDE.md` and `AGENT_TEAM.md` name the `cct:` agents, and `CLAUDE.md`, `AGENT_TEAM.md` and `PROJECT_CONTEXT.md` name `cct-gate`.
- **The PO is denied `cct-gate`** like `hooks/run-gate.sh` (`hooks/enforce-delegation.sh`, command position only, with or without a path prefix); a subagent runs it. The plugin agents and `/cct:sprint` name `cct-gate`, not `bash hooks/run-gate.sh`, which consumers do not have. `scripts/check-activation.sh` drops the v4 binding and hook-script rows and reports whether `.claude/template-manifest.json` exists. `docs/setup.md` no longer offers manual setup: it never wrote the manifest, so every project-class hook would have been inert.
- **Setup copies only `hooks/git-pre-push.sh`, `hooks/lib/git-cmd.sh` and `hooks/lib/json.sh`** (the sync server's `ROOT_TRACKED_FILES`). A v4.x consumer's other hook and agent files resolve `TEMPLATE_DELETED`.
- **sync-template skill** (marker v5.0.0): step 2c, the one-time v5 migration (delete the project's agent and hook files except the pre-push set, remove the hook registrations, add the guard and `Bash(cct-gate*)`). `template_load_manifest` takes `skill_version` and refuses one below `requires_skill` or below the checkout's marker.
- **`hooks/lib/agent-model.sh`, `enforce-agent-contract.sh`, `model-floor.sh`**: a `cct:<name>` spawn resolves to the plugin's `agents/<name>.md`. **`verify-hooks.sh`** also reads the plugin's `hooks/hooks.json`.
- **User level shrinks to `CLAUDE.md` + `settings.json`.** `scripts/install-user-level-linux.sh` installs the plugin first (pinned to `dagonet/claude-code-toolkit#v<VERSION>`, overridable with `$CCT_MARKETPLACE`), then writes `CLAUDE.md`, merges `settings.json` (drops the v4.x toolkit hook entries) and moves the leftovers to `~/.claude/v4-leftovers.bak-<UTC>/`; a failed install restores `settings.json`. `scripts/verify-user-level-drift.sh`: 0 drift = `CLAUDE.md` matches, `cct@dagonet` installed and enabled at `VERSION`, no leftover, no stale registration.
- **Docs**: one whole-document audit against the tree of `README.md` (new *Install* section), `AGENTS.md`, `CONTRIBUTING.md`, `docs/architecture.md`, `docs/templates.md`, `docs/template-sync.md`, `docs/verification.md`, `docs/getting-started.md`, `user-level-reference/README.md`, `user-level-reference/settings-reference.md` and `AGENT_TEAM.md`. Among the corrections: a project's own agent sits beside `cct:<name>` and never overrides it; projects get 3 hook files, not every script; no agent file carries the merge gate inline; the dotnet-maui Click/Type hook and FlaUI tester no longer ship; `agent_grants` is not required; the verify line count is 29. The spec's §3.5 sentence now says `run-hook.sh` execs the hook (it never sourced it).

### Removed
- `templates/*/.claude/agents/` and `templates/*/.claude/agent-grants.json`; the agent-grants splice and the three `agent_grants_*` verify lines (the manifest key is accepted, never required).
- `user-level-reference/agents/`, `hooks/`, `skills/`, `output-styles/` (now at the plugin root) and the six v4.x exec-form user-level hook registrations.
- Frontmatter `hooks:` in every agent (check 75): the plugin registers `gate-before-merge` (twice: Bash/PowerShell and the merge MCP tools) for every caller.

### Known limits
- **A nested `claude` inherits the session id** (Review Focus 4): a child `claude -p` without the plugin passes the guard on its parent's marker. Every test that asserts "refused without the plugin" runs with a private `TMPDIR`.
- **A crash without SessionEnd leaves a stale marker.** It is swept after 30 days. Safe direction: the marker only says the plugin was loaded for that id.
- **Two live processes sharing a session id**: any nested `claude` that inherits `CLAUDE_CODE_SESSION_ID` (a `claude -p` run from a Bash tool call, or resuming a session that is still running). When that process ends, its SessionEnd removes the other's marker, and the survivor's next tool call in a synced project is refused. Remedy: start the nested run with `env -u CLAUDE_CODE_SESSION_ID` (the recipes in `skills/mcp-usage` and `skills/retro-review` do); recovery is a restart of the refused session.
- **A teammate's session id is unmeasured** (C-4). A subagent's tool calls carry the parent's session id (smoke row 5). An in-process teammate's are unmeasured; if they do not carry it, the guard refuses the teammate's tool calls in a synced project. A teammate running as its own `claude` process may inherit the lead's session id, and its exit then removes the lead's marker (the nested-claude limit above). The toolkit's own dispatch passes no `name:` to the Agent tool (`skills/sprint/SKILL.md` says there are no named teammates; `AGENT_TEAM.md` and `agents/` name none), so it spawns no teammates.
- **A spawn whose cwd is a different clone gets no model emitter** (Task 7 I3), only when Jev is ON in the clone of the payload cwd and OFF in the clone of `CLAUDE_PROJECT_DIR`. `model-floor` gates on the payload cwd (`am_jev_routing "$AM_ROOT"`, so it steps aside for Jev) and `jev-route` gates on `CLAUDE_PROJECT_DIR` (`hooks/jev-route.sh:6`), so neither emits a model and the spawn runs on the orchestrator's model. When Jev is on only in the project's clone, both emit. Pre-existing in v4; not a safety bypass.
- **The project pre-push copy and the plugin can differ in version** (spec §3.4). Both read the protected set through `gc_protected_branches`; only a change to that function's meaning could make them disagree, and such a change must be called out under a release's downstream migration.
- **`cct-gate` from the PowerShell tool on Windows is untested**; run it from the Bash tool.

### Downstream migration
0. The skill body, the server's `VERSION` and every hook moved: a FULL session restart is needed after each step below.
1. **Release v5.0.** `requires_skill` in `templates/ownership.json` rises to `>=v5.0.0`, so a v4.x sync skill refuses to sync a project to v5.0. Otherwise a v4.x skill could add the guard to a machine without the plugin.
2. **Install the plugin on the machine.** Projects that are not synced yet still register their own hooks, so the plugin steps aside there (§3.2). The old user-level copies also make the plugin step aside, so nothing fires twice.
3. **Remove the old user-level copies:**
   - Linux: the shrunk installer;
   - PC: the documented list.
   - From now on the plugin's machine-wide hooks act.
4. **Sync each project with `/cct:sync-template`.** That skill exists only when the plugin is loaded, so a project can only reach v5.0 from a session that has the plugin. The sync:
   - deletes the project's agent and hook files, except §3.4's set;
   - removes the hook registrations from `.claude/settings.json`;
   - adds the guard (§3.3) and `Bash(cct-gate*)`.
   - From the next session on, the plugin's project-only hooks act there.
5. **Other machines with the same project:** after a `git pull`, the guard refuses until that machine has the plugin. That is the intended fail-closed path, and its message says what to do.

Rollout order:
1. agent-host-1 (Linux), first on a scratch project, then on this repo;
2. one consumer: penumbra, the smallest;
3. the PC (its checks for this release are under Counts below);
4. the remaining consumers.

**Rollback:** revert the project's sync commit. The project's own registrations come back and the plugin steps aside again. Uninstalling the plugin is not a rollback; it leaves the guard refusing, by design.

**Reinstall remedy** (a hook's `HOOK SCRIPT MISSING` / `WARN: ... missing`): `claude plugin uninstall cct@dagonet`, then `claude plugin install cct@dagonet`. Measured: `install` alone on an installed plugin does not restore a deleted file.

**Jev:** after the plugin is installed, run `/cct:jev off` then `/cct:jev on` once per checkout where Jev is on, to drop the old `settings.local.json` entry. Until then the plugin steps aside and the old entry keeps routing, as long as the old user-level skill copy exists. The leftover removal (step 3) removes that copy, so do this after it, as `docs/plugin-migration-windows.md` step 4 says. On Linux the installer does both in one run, so the order is not yours to choose there. While the v4.6.x user-level `model-floor` is still registered, Jev-on spawns get two emitters (safe; the floor may override Jev's pick) until the installer removes it.

**Cloud environments** (claude.ai/code, routines) load neither a repo's `enabledPlugins` nor your local plugins. Each cloud environment used with a synced project needs this in its setup script:

```bash
claude plugin marketplace add dagonet/claude-code-toolkit#v5.0.0 && claude plugin install cct@dagonet
```

Counts, never carried forward:
- **Consistency:** **342** PASS lines, ALL CHECKS PASSED, from one full `bash scripts/verify-template-consistency.sh` run at fca6d68 (the last code commit; the commits after it change only this file), measured on agent-host-1, which has no system `python`: check 50 prints `PASS ... SKIP` there and counts as 1 SKIP in the 342, so a host with `python` reports 0 SKIP (v4.6.2: 439; v5.0 retired the checks over template agents, template hook registrations, user-level mirrors and grants, and added checks 72–77).
- **Hook suite:** 4160 passed, 0 failed, 6 skipped (4166 assertions), ALL HOOK FIXTURES PASSED, on Linux (agent-host-1) at fca6d68 (v4.6.2: 4179 / 0 / 6; the user-level mirror, agent-frontmatter and template-registration fixtures went with their subjects; +`cct-gate` delegation fixtures and the plugin-gone / inline-guard fixtures).
  - Windows (the PC) at 6a47753: 4058 passed, 4 failed, 103 skipped (4165 assertions) in 1 h 31 min. The 4 FAILs were fixtures that assumed Linux behaviour on Git Bash; the hooks under test behaved correctly. A plain `ln -s` copies there (2 FAILs), Git for Windows keeps no `git` in `/usr/bin` (1), and Windows `python3` prints CRLF (1). fca6d68 fixes the fixtures (test-only). The two v5 blocks that hold them (`cct-gate` and Jev, 34 assertions) were re-run on the PC at fca6d68: 34 passed, 0 failed, 0 skipped; the symlink case made a real link. All 103 skips are `[host]`. 4165 against Linux's 4166 is the usual one-assertion host difference.
- **Parser matrix:** PARSER MATRIX PASSED at 959b687 on agent-host-1 (`bash scripts/test-hooks-parser-matrix.sh`): node 4160 / 0 / 6 (4166 assertions); python3-only 3905 / 0 / 241 (4146, in band ~255 ±20); jq-only 3809 / 0 / 337 (4146, in band ~335 ±20). `hooks/lib/json.sh` was not touched. The run before it, at ceb4253, was RED in both restricted configurations: two of the final round's new fixtures used `node` inside the test harness, so with node hidden they set up nothing. 959b687 made those fixtures parser-free (test-only; the hooks they test never needed a parser).
- **Server suite:** 522 passed, 9 skipped on Linux (agent-host-1) at 9717674 (v4.6.2: 555 / 10; the grants tests went with the mechanism; +1 `test_release_floor_is_v5_and_refuses_every_v4_skill`). No server code changed in the fix round. 9717674 repaired `test_real_toolkit_hooks_not_deleted`. It had read a hard-coded PC checkout path and skipped everywhere else, so it was red only on the PC (the first Windows run of this release). It now reads the checkout under test, so it runs on every host, which accounts for one fewer skip. It asserts the v5 root-tracked set resolves and that a non-root-tracked hook maps to the variant path.
  - Windows (the PC) at 46545c6: 530 passed, 1 skipped.
- **Plugin smoke** (`scripts/plugin-smoke.sh`, rows 1–10): SMOKE PASS at 6a47753 on Linux (agent-host-1) and on Windows (the PC); on Windows no project directories were left behind.
- **Windows guard (C-1)**, on the PC (PowerShell 7.6.6, Claude Code 2.1.300) at 46545c6: with the plugin loaded, Bash and Read are allowed and `git commit` passes; with `cct@dagonet` disabled, the guard refuses with its message. A direct probe of the guarded entry exits 0 with a Windows-form `CLAUDE_PLUGIN_ROOT` and 2 with a missing one, so the closed-hook guard's `[ -r "$f" ]` does not falsely report the plugin missing on Windows.
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 18,028, end of bootstrap 23,272 (v4.6.2: 17,808 / 23,066). Per-variant figures are in `docs/architecture.md`.

## v4.6.2 — 2026-10-13

Patch. Three small items left over from v4.6.1.

**Floor reviewed: unchanged.** The skill's server minimum stays 4.3.1. `requires_skill` and the `requires_server` floors are not touched: no change here alters what a server must be able to read or splice.

### Fixed
- **`run-gate.sh` run from another checkout gated that other checkout, silently.** It gates the repository of the current directory, so `bash <worktree>/hooks/run-gate.sh` from a different checkout gates the checkout you are standing in, which is easy to read as having gated the worktree.
  - **Now:** one stderr line, `WARN: run-gate.sh from <A> is gating <B> (the current directory's repository); to gate <A>, run it from inside <A>.`, when the script's own directory is inside a git work tree whose toplevel (<A>) differs from the current directory's (<B>). It states the facts and gives no instruction, because on the `pre-commit-test.sh` path the hook did gate the intended repository. Warning only: the exit status and everything else are unchanged.
  - **The script's own toplevel is computed with `GIT_DIR` and `GIT_WORK_TREE` unset** for that one call (found in review). With an exported `GIT_DIR`, `git -C <script dir>` resolves the script directory itself as the toplevel, which warned spuriously about the same repository.
  - **Silent** when the two are the same repository, and when the script's directory is not inside a git work tree (the user-level copy in `~/.claude/hooks`, a plugin cache copy).
  - `user-level-reference/hooks/run-gate.sh` is the byte-identical mirror.
  - **Tests:** block `v4.6.2 run-gate cwd warning` at the end of `scripts/test-hooks.sh`: mismatch warns once and names both checkouts; the same repo is silent, also with `GIT_DIR` exported; a copy of the script in a non-git directory, run from a repo, is silent. The mismatch cases failed against v4.6.1's `run-gate.sh`, and the `GIT_DIR` case failed before the unset. The expected paths come from `git rev-parse --show-toplevel`, so the check holds on Git Bash (`C:/...`) and macOS (`/private/...`).
- **`verify-user-level-drift.sh` called any reference "released tree".** An untagged pre-release sha printed `REFERENCE: <sha> (...) — released tree`. It now says `released tree` only when the reference is a tag (`refs/tags/<ref>` resolves), and `tree at <ref>, not a release tag` otherwise. Two-sided fixtures follow the run-gate block; the untagged-sha cases failed against v4.6.1's script.

### Removed
- **`hooks/require-skills-block.sh`**, the no-op stub v4.5.0 kept for one release. It is out of `HOOKS_NO_MIRROR` in the consistency script and its test-hooks block (A5) is gone, since its subject is gone. Check 68 still asserts that no workflow file names it, and `RETIRED_RULE_NAMES` in `verify.py` keeps the name (history).
- The root `CLAUDE.md`, `docs/template-sync.md`, `docs/templates.md`, `docs/architecture.md` and `user-level-reference/README.md` now say six unmirrored project-level hooks (and 19 scripts in `hooks/`), not seven (and 20).

### Changed (wording)
- **sync-template skill** (marker v4.6.2), step 6b.1c: only `hooks/git-pre-push.sh` is an expected unreferenced hook now. A consumer's old `hooks/require-skills-block.sh` arrives as `TEMPLATE_DELETED` and is deleted with the normal flow.
- **`gc_gate_env` comment** (`hooks/lib/git-cmd.sh`, `hooks/run-gate.sh` and both mirrors). It said the `dist` hash is "exactly as before (existing artifacts stay valid)". That is wrong on Debian/Ubuntu, where the old run hashed empty output, so those artifacts void once, as the v4.6.1 entry already says (open-brain). The comment now says so. Comment only; no behaviour change.

### Downstream migration
0. The skill body and the server's VERSION changed: a FULL session restart is needed. Dependencies are unchanged.
1. User level: re-copy `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/` and `user-level-reference/hooks/run-gate.sh` to `~/.claude/hooks/`, and `user-level-reference/hooks/lib/git-cmd.sh` (comment only) to `~/.claude/hooks/lib/`. On Linux, re-run `bash scripts/install-user-level-linux.sh` instead.
2. Consumers get `hooks/require-skills-block.sh` as `TEMPLATE_DELETED` on their next `/sync-template`. A `settings.json` that still registered it (the v4.4 form) would now fail closed through its 127 wrapper; v4.5.0 already unregistered it, and a consumer that kept the old registration (LOCAL_EDITED) should remove that entry before accepting the deletion; otherwise every Agent spawn is refused with HOOK SCRIPT MISSING. /sync-template reports such a hook as still referenced and does not delete it unattended.

Counts, never carried forward:
- **Consistency:** **439** PASS lines from one full `bash scripts/verify-template-consistency.sh` run inside the gate at the pre-commit tree, ALL CHECKS PASSED (v4.6.1: 441; the two fewer are the per-hook `parses` and `reverse-mirror ... on HOOKS_NO_MIRROR` assertions for the deleted file; no check was added or removed).
- **Hook suite:** 4179 passed, 0 failed, 6 skipped (4185 assertions) on agent-host-1, non-root, `GATE PASS` at 7057f9d (v4.6.1: 4179 / 0 / 6). Unchanged from v4.6.1: the 8 assertions of the deleted A5 block are replaced by 8 new ones (run-gate warning 5, drift reference 3; counted from the gate log).
  - Windows (the PC) at 7057f9d: 4161 passed, 0 failed, 23 skipped (4184 assertions), ALL HOOK FIXTURES PASSED, in 1 h 58 min. The +1 pass against v4.6.1's 4160 is the fixed no-PATH-python fixture. All 23 skips are `[host]`, on the same four SKIP lines as v4.6.1. Both new blocks passed on Git Bash; the drift block ran raw there. 4184 against Linux's 4185 is the usual one-assertion host difference.
  - Parser matrix at 57cb918 (7057f9d changes only CHANGELOG.md and docs/architecture.md): node 4179 / 0 / 6, python3-only 3912 / 0 / 260, jq-only 3832 / 0 / 340, PARSER MATRIX PASSED (v4.6.1: the same).
- **Server suite:** 555 passed, 10 skipped on Linux; 564 passed, 1 skipped on Windows at 7057f9d (v4.6.1: the same; no server code changed).
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 17,808, end of bootstrap 23,066 (both equal v4.6.1's; no always-loaded file moved). Per-variant figures are in `docs/architecture.md`.

## v4.6.1 — 2026-10-13

Patch. Fixes reported by the first syncs to v4.6.0, on the PC and on the Linux agent host. Five consumers reported them: open-brain, WebSiteVerifier, Yutraffic-Challenge, panoscribe and penumbra.

**Floor reviewed: unchanged.** The skill's server minimum stays 4.3.1. `requires_skill` and the `requires_server` floors are not touched: no change here alters what a server must be able to read or splice.

### Fixed
- **The gate environment fingerprint ignored a repo-root `.venv`.** `gc_gate_env` looked for a venv only at `server/.venv`. It lives in `hooks/lib/git-cmd.sh` and, identically, in `hooks/run-gate.sh`, plus their `user-level-reference/` mirrors.
  - **The effect:** a consumer that runs its gate with `uv run` keeps its venv at `<repo>/.venv`, so the fingerprint described the global PATH interpreter (`pyvenv=sys:<hash>`), not the interpreter the gate runs. The 24 h tree+env TTL extension was then keyed on the wrong environment (penumbra).
  - **Now:** the function tries `server/.venv`, then `<repo>/.venv`. The first with a `pyvenv.cfg` wins and is used exactly as `server/.venv` was: its `pyvenv.cfg` hash and its own python for `dist`/`py`, with a present-but-broken venv still `dist=absent|py=absent`. With neither, the PATH-python `sys:` fallback is unchanged.
  - **The PATH interpreter is fingerprinted too (found in review).** A root `.venv` is taken on `pyvenv.cfg` alone, so it may be a stale one that the Gate does not use. Fingerprinting only that venv would have hidden a change to the PATH python the Gate really runs, and an old artifact would have been accepted. So when the root `.venv` is the chosen venv, an extra `pathpy=` line also fingerprints the PATH python3/python: its `sys.prefix`, `sys.version` and `*.dist-info` names, or `absent` when none runs, which voids the extension. A change in either interpreter now voids it.
  - **Downstream: existing gate artifacts of repos with a root `.venv` void once**, because their fingerprint changes. The first merge after the update re-runs the gate.
- **The fingerprint's `dist` line never moved on Debian/Ubuntu system Python (older than this release; found in review).** `site.getsitepackages()` names a directory that does not exist there (e.g. `/usr/lib/python3.14/dist-packages`), so `os.listdir` failed. The empty output was then hashed to `e3b0c442…`, the hash of nothing, instead of reading `absent`. So for repos without a venv on these hosts, a package change never voided the 24 h extension.
  - Directories that do not exist are now skipped, and a failing interpreter run gives `dist=absent`.
  - **Downstream: artifacts of no-venv repos on Debian/Ubuntu hosts void once.**
- **Tests for both:** the v4.6.1 venv block at the end of `scripts/test-hooks.sh` has 22 assertions. The new ones failed on the code before their fix:
  - the root `.venv` cases;
  - a PATH-python version change, a PATH-python package change, and no PATH python, which must give `pathpy=absent`;
  - no venv giving the hash of nothing, and a failing interpreter giving `dist=absent`.
  - Two more check that `dist` comes from the venv's own python: it must equal the hash of what the fake interpreter prints, and it must move when that output changes.
  - A `.venv` directory without `pyvenv.cfg` must count as no venv.
  - The `pyvenv`, `py` and `node` lines of a no-venv repo are compared byte-for-byte with v4.6.0's function.
- **`verify-user-level-drift.sh` could never report 0 drift on a Linux host.** `scripts/install-user-level-linux.sh` rewrites two things on purpose: the CLAUDE.md `Platform` section, and `G:/git` to `~/git` in `permissions.autoMode.environment`. The drift script compared the live files byte for byte against the raw reference, so a correct Linux install always showed those two as drift. That made the release rule "a release is not done until 0 drift" unreachable on Linux.
  - **One shared source:** both rewrites now live in one sourced file, `scripts/linux/linux-render.sh`. The installer uses it, and its output is byte-identical to before (checked with `cmp`, both ways). The drift script uses it too.
  - **On Linux:** when `uname -s` is Linux, the drift script expects the Linux rendering. It reads the helper and `scripts/linux/CLAUDE-platform-linux.md` at the same reference as everything else, and prints one `LINUX RENDERING:` line saying so.
  - **Older refs:** a reference without them (an older tag such as v4.6.0) falls back to the raw comparison and says so. **So the first 0-drift result on Linux comes from the v4.6.1 tag onward.**
  - Any other difference is still drift. On every other host the script behaves as before.
  - **Found in review, also fixed:**
    - The helper read from the reference is sourced in a subshell, so it cannot overwrite the drift script's own variables. A fixture proves this; it failed before the change.
    - The installer's two post-checks (Linux heading present, no Windows text left) are now one shared function, `linux_check_rendered`. The drift script runs it on its own expectation and reports `LINUX RENDERING SELF-CHECK FAILED` as drift, so a render bug can no longer be installed and expected identically.
    - The "verbatim install" comment and printed line now name CLAUDE.md as the one processed file on Linux.
  - **Tests:** fixtures `DL1`–`DL9` at the end of `scripts/test-hooks.sh`, 18 assertions:
    - the clean case, with an independent heading check;
    - three red cases: a changed Linux block, an unrewritten path, and a raw Windows `CLAUDE.md`;
    - the ref mode at `HEAD`, and the fallback at `v4.6.0`;
    - the shared post-check;
    - the subshell isolation.
    The DL1–DL4 cases fail against v4.6.0's drift script, and DL7–DL9 failed before their fix. Off Linux they skip `[host]`.

### Fixed (tests)
- **`V461 root .venv, no PATH python: pathpy=absent` failed on Windows (the PC's run at ad62a14, the suite's only FAIL; `got` was empty).** The fixture's PATH held only links to `sha256sum` and `awk`. On Git Bash those programs cannot load `msys-2.0.dll` and its siblings from outside `/usr/bin`, so `sha256sum` exits 127 (a DLL load failure, with no "command not found"). `gc_gate_env` then took its designed fail-closed exit before reaching the `pathpy` branch the case targets. With `/usr/bin` on PATH, the product path gives `pathpy=absent` on Windows (probed on the PC). On MSYS the case now uses `/usr/bin` itself as its PATH, the same as C2b (e), and skips `[host]` if a python sits there. The hook is unchanged.

### Changed (wording)
- **sync-template skill** (marker v4.6.1):
  - **Step 2b CR guard.** It now builds the CR with `printf`, not `$'\r'`, which the shipped git gates refuse in a script that also contains a git command (open-brain).
  - **Step 2b NUL list.** Every path is NUL-terminated, the last one too: an unterminated last path is dropped by a bash `read -d ''` loop, and both cross-check methods could then miss it together (open-brain; measured both ways).
  - **Step 6b.** It names `hooks/require-skills-block.sh` (the v4.5.0 stub) as the second expected unreferenced hook, next to `hooks/git-pre-push.sh`.
  - **`template_repo_note`.** It is now stated as expected whenever the manifest was written on another machine and its `templateRepo` path does not exist on this one.
  - **Model-bump surfacing.** It is stated as a hard pause; with no user in the loop, the sync stops after the report.
  - **Step 9, a new paragraph.** On a new machine or a fresh clone, set up the project's build environment before the first commit, in every directory with its own lockfile. A missing package is an environment problem, not a fault in the sync.
  - **Step 9, Gate-only repos.** They skip the extra `run-gate.sh` run when the commit already minted `last-pass.tree-<HEAD^{tree}>.json` with status pass (penumbra).
- **Linux user-level platform block.** Sessions on the agent host have no Grep or Glob tool; the block now says to use `grep -n`/`find` in Bash, or an Explore subagent (WebSiteVerifier).
- **`template_verify` `retired_rule_names` (INFO).** The remedy now says a mention in a dated history record can stay. It used to say "hand-edit the named once-class file(s)", which told two consumers to rewrite their sync history (panoscribe, penumbra). The test pins the new text and fails on v4.6.0's.

### Downstream migration
0. The skill body and server code changed: a FULL session restart is needed. Dependencies are unchanged.
1. User level: re-copy `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/`. On Linux, re-run `bash scripts/install-user-level-linux.sh` instead; it also rewrites the platform block.
2. **Correction to v4.5.0's step 2**, which said to add the `## Now` block to `PROJECT_STATE.md` "after its title". It belongs as the **first `##` section, after the title and any preamble paragraph**. `now-brief.sh` prints from `## Now` to the next heading, so a block placed above a preamble prints the preamble too (penumbra, measured). Move it if yours sits above a preamble.

Counts, never carried forward:
- **Consistency:** **441** PASS lines from one full `bash scripts/verify-template-consistency.sh` run at 1e24350, ALL CHECKS PASSED (v4.6.0: 441; no new check this release).
- **Hook suite:** 4179 passed, 0 failed, 6 skipped (4185 assertions) on agent-host-1, non-root, with `GATE PASS` at 1e24350 (v4.6.0: 4139 / 0 / 6). The +40 are the two new v4.6.1 blocks: venv 22, drift 18 (counted from the gate log).
  - The first gate run, at 27dce9c before the review fixes, failed in the server suite on stale install metadata. That was the editable install built before the VERSION bump: `test_hatch_reads_the_same_version_file` asked for `bash server/install.sh` to be run again, and the re-run gate was green. It was not a code fault.
  - Windows (the PC) at ad62a14: 4160 passed, 1 failed, 23 skipped (4184 assertions) in 1 h 32 min. The one FAIL is the fixture in `Fixed (tests)` above. All 23 skipped assertions are tagged `[host]`, on four SKIP lines: v4.6.0's three (5) plus DL1–9 (18, not a Linux host). The 4184 against Linux's 4185 is the same one-assertion host difference as v4.6.0 (4144 against 4145).
  - Parser matrix at 1e24350: node 4179 / 0 / 6, python3-only 3912 / 0 / 260, jq-only 3832 / 0 / 340, PARSER MATRIX PASSED (v4.6.0: 4139 / 0 / 6, 3872 / 0 / 260, 3792 / 0 / 340).
- **Server suite:** 555 passed, 10 skipped on Linux (v4.6.0: the same; the new remedy assertion sits inside an existing test). Windows at ad62a14: 564 passed, 1 skipped (v4.6.0: the same).
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 17,808, end of bootstrap 23,066 (both equal v4.6.0's; no always-loaded file moved). Per-variant figures are in `docs/architecture.md`.

## v4.6.0 — 2026-10-11

Minor. `template_load_manifest` gains a new refusal: it stops a sync when the running template-sync server is older than the toolkit checkout it reads, which is what a `git pull` without a session restart produces. The sync-template skill now states its real server minimum (4.3.1, from an audit) and checks it at step 1. Origin: consumer MM-Agent, 2026-10-05, where a 4.3.0 server served a v4.3.1 checkout without any warning.

**Floor reviewed: unchanged — the skill's own stated server minimum rose (4.1.0 → 4.3.1, which every live consumer already exceeds), but neither `requires_skill` (`>=v4.1.0` in `templates/ownership.json`) nor the `requires_server` floors the server writes into manifests (`MIN_SERVER_FOR_V3` 0.3.2, `MIN_SERVER_FOR_V4` 4.1.0) need to rise: those floors name the oldest server that can read or splice a manifest safely, which is unchanged, a skill at either version still works against either server, and the skill's 4.3.1 minimum is enforced by its own new step-1 check against `server_version`, not by a manifest field; raising `MIN_SERVER_FOR_V4` would only affect manifests written from now on while buying nothing the step-1 check does not already give.**

### Added
- **Stale-server refusal at `template_load_manifest` (`server/src/template_sync/mcp.py`, `_version_skew`).** When the server's `__version__` (read at import) is OLDER than the first line of the effective template repo's `VERSION` (read as utf-8-sig), the load returns `valid: false` with an error through the same path as an unmet `requires_server`, for v1 to v4 manifests. The message names both versions and the checkout path; the remedy is to reconnect (`/mcp`) or restart, and if it persists the registered server is a different checkout: run `bash server/install.sh` there, point `template-sync-tools` in `~/.claude.json` at the exe it prints, reconnect. A NEWER server only adds `version_skew_note` to the response. A missing or unparseable `VERSION`, or an empty `templateRepo`, is no finding. This warns and refuses on the version mismatch; it does not change how the template version label is derived. **One-release lag:** the protection works only once the running server already carries this code (v4.6.0+), so the pull that first brings it is itself unguarded.
- **`server/tests/test_version_skew.py`.** Older server refused (a v2 manifest too), newer server noted, equal silent, a BOM in `VERSION` still read, the `templateRepo` fallback checkout is the one compared, missing and unparseable `VERSION` no finding, an unmet `requires_server` still refuses.

### Changed
- **sync-template skill: stated server minimum 4.3.1 (was 4.1.0).** Audit of the features the skill uses without a fallback: the untracked-file write guard (`overwrite_existing` / `present_on_disk`), `files_created` and `pending_once_notes`, all first in v4.3.1; an older server silently overwrites an untracked file the guard would have refused. Step 1 compares `server_version` numerically against it and stops if lower (re-registration steps when `server_in_template_repo` is false). The obsolete 0.3.2 / 0.1.0 server-version paragraphs are removed. Skill marker v4.6.0.
- **`verify` `server_skew` FAIL remedy** now reads the same as the load refusal (reconnect or restart; re-register from that checkout if it persists).
- `docs/template-sync.md` documents the refusal.
- **Linux user-level platform block (`scripts/linux/CLAUDE-platform-linux.md`)** no longer claims the agent host has no Docker and no MCP_DOCKER or searxng: both servers are registered there now. It names only what is really absent (no browser, no Ollama: chrome-devtools, ollama-tools) and keeps `claude mcp list` as the source of truth. Reported by the linux-server-setup session, 2026-10-11.

### Fixed (tests)
- **`guard: symlinked output dir passes through` failed on Windows (v4.5.2's hook suite on the PC, the suite's only FAIL).** The fixture made its link with a bare `ln -s`, which Git Bash turns into a COPY unless native symlinks are requested, so the guard rightly treated a real directory it owns as its own and logged into it. The fixture now uses the suite's `tln` helper (a native link on Windows) and checks `[ -L ]` first; a host that cannot make a symlink skips the one assertion `[host]`, the same as the V1 and C1 (j) symlink fixtures. The guard itself is unchanged.
- **J-PY `test_hook_hang_falls_back_to_floor_in_time` failed on Windows (5.14 s against a 5.0 s bound, same v4.5.2 run).** The fallback itself worked (the floor model was emitted); the wall clock around the subprocess also counted the interpreter's start-up, which is host load (per-spawn latency on the PC rose from 40 ms to 634 ms during the run). The hang and slow-drip tests now check `reason == "timeout"` first and then bound the hook's own `latency_s` from its event, still against 5.0 s. Probed both ways on Linux: green as shipped, red (6.03 s) with the HTTP budget raised to 6 s. `jev_route.py` is unchanged: in production its 3.5 s deadline runs from the script's start, which leaves 1.5 s of the 5 s registration timeout for start-up.

### Downstream migration
0. Server code and the sync-template skill body changed: a FULL session restart is needed (skills load at session start; `/mcp` reconnect alone is not enough). No dependency changed, so no reinstall.
1. User level: re-copy `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/` — or re-run the installer (`bash scripts/install-user-level-linux.sh` on Linux, which also rewrites the platform block in `~/.claude/CLAUDE.md`).
2. From now on, a toolkit pull without a restart makes `/sync-template` stop at `template_load_manifest` with the restart message. That is expected, not a fault: reconnect or restart, then run it again.

Counts, never carried forward:
- **Consistency:** **441** PASS lines, one full `bash scripts/verify-template-consistency.sh` run on the final tree with this section in place, result ALL CHECKS PASSED (v4.5.2: 441; no new check this release).
- **Hook suite:** 4139 passed, 0 failed, 6 skipped (4145 assertions) on agent-host-1, non-root, `GATE PASS` at 83c6ba4 and again at 8c4cfe2 after the J-PY test fix (v4.5.2: 4139 passed, 0 failed, 6 skipped; unchanged because the fixed symlink fixture still runs on Linux). Windows (the PC): v4.5.2's run at 18ab050 gave 4137 / 2 / 5, the two FAILs being the two `Fixed (tests)` entries above; the v4.6.0 run at addb3a2 gave 4139 passed, 0 failed, 5 skipped (4144 assertions), ALL HOOK FIXTURES PASSED, in 2 h 00 min, with both of those FAILs gone; all five skipped assertions are tagged `[host]`, on three SKIP lines (the noacl `chmod 700` read-back 2, V1's unreadable file 2, C1 (i) mode 600 1). Parser matrix, re-run at 83c6ba4 for the suite change (8c4cfe2 changes only a Jev test file, which runs the same in every configuration): node 4139 / 0 / 6, python3-only 3872 / 0 / 260, jq-only 3792 / 0 / 340, PARSER MATRIX PASSED (v4.5.2: the same).
- **Server suite:** 555 passed, 10 skipped on Linux; 564 passed, 1 skipped on Windows at 83c6ba4 (server code is the same at the tip) (v4.5.2: Linux 544 / 10, Windows 553 / 1).
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 17,808, end of bootstrap 23,066 (both equal v4.5.2's; no always-loaded file moved). Per-variant figures are in `docs/architecture.md`.

## v4.5.2 — 2026-10-11

Patch. The template-sync server's `template_check_cross_variant` and `template_propagate_to_variants` now follow the same `templateRepo` fallback as the rest of the server and refuse input they used to act on (propagate wrote a junk relative `G:/...` tree on Linux). `bash-output-guard.sh` stops sharing one world-readable log directory between local users. The parser matrix can no longer print PASSED when a whole configuration was skipped. The sync-template and contribute-upstream skills get wording fixes, and the user decision that the sync commit stays sync-only is recorded.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are untouched (its body changes in its version marker, v4.5.2, which the consistency script ties to `VERSION`, in wording — a non-protected session branch that carries the region is fine, scratch files go under the session scratchpad, the sync commit is sync-only — and in the `LINES = 32` / INFO baselines, which state both the new and the older server's counts), so `requires_skill` (`>=v4.1.0`) and every sync and migration step are as v4.5.1 shipped them; the server changes are additive refusals and a fallback for two tools plus one INFO line, which a consumer gets by restarting the server, and a skill at either version works against either server (only the INFO count in its quoted baseline differs by one), so neither the skill floor nor a manifest `requires_server` needs to rise.**

### Added
- **`retired_rule_names` verify INFO line (`server/src/template_sync/verify.py`).** Reports `require-skills-block`, `Spawn-Prompt Binding Table` and `Required Skills` found in once-class files (the names v4.5.0 retired), so a consumer's own copy that still carries them is visible. `LINES` goes 31 → 32 and every INFO count in the sync-template skill's baselines goes up by one.
- **Guard fixtures (`scripts/test-hooks.sh`)**: a read-only output directory is repaired, a symlinked directory passes the output through untruncated, the directory is mode 700, the log is mode 600.

### Fixed
- **`template_check_cross_variant` and `template_propagate_to_variants` ignored the `templateRepo` fallback (`mcp.py`).** Both now resolve the repo through `_effective_template_repo` and surface `template_repo_note` like the other tools. Both refuse a repo with no `templates/`; propagate used to `mkdir` a relative `G:/...` tree under the working directory on Linux. Propagate also refuses a variant outside `KNOWN_VARIANTS` and an absolute, `..` or drive-letter `file_path` before any write; check_cross_variant refuses an unsafe `file_path`.
- **`bash-output-guard.sh` and its user-level mirror shared one world-readable log directory.** The directory was `${TMPDIR:-/tmp}/claude-bash-out` (mode 775, logs 664, readable by every local user), and a directory owned by another user silently disabled truncation. It is now `${TMPDIR:-/tmp}/claude-bash-out-$UID`; it must be a real directory (not a symlink) owned by the caller, it is chmod 700, and logs are written 0600. Otherwise truncation degrades, with a one-time WARN that says so.
- **`scripts/test-hooks.sh` depended on the caller's `/tmp`.** It now exports a private `TMPDIR` (`$TMPROOT/tmp`), so a foreign-owned directory in the caller's `/tmp` cannot change a result.
- **`scripts/test-hooks-parser-matrix.sh` could pass on a skipped configuration.** A restricted configuration whose parser shares a directory with the hidden ones now gets a private shadow directory; `python` is hidden in the jq configuration; a whole-configuration skip fails the verdict (it used to print PARSER MATRIX PASSED).
- **C1 (b) failed in both restricted matrix configurations on a host whose node lives in `/usr/bin` (`scripts/test-hooks.sh`).** The exec-form registration prepends `/usr/bin:/bin`, so under a node-less PATH the old shell form saw no node (the guard passed output through) and the exec form did (it truncated). The guard's stdout comparison is now `skip_host`-ed when node is hidden but present in `/usr/bin` or `/bin`; the exit-code comparison still runs. Pre-existing, and masked until now because the matrix skipped both configurations on such a host.
- **Skills.** sync-template: a non-protected session branch that already carries the region is a valid sync branch; scratch and probe files go under the session scratchpad; the sync commit is sync-only (the project's own docs, such as `PROJECT_STATE.md` and plans, are committed separately) — a user decision. contribute-upstream reports the effective write location (`template_repo_note`) instead of the declared `templateRepo`.

### Downstream migration
0. Server code changed: restart sessions so the server restarts; no dependency changed, so no reinstall. Two skill bodies also changed (sync-template, marker v4.5.2; contribute-upstream), and skills load at session start, so a FULL session restart is needed; `/mcp` reconnect alone is not enough.
1. User level: re-copy `user-level-reference/hooks/bash-output-guard.sh` to `~/.claude/hooks/`, and `user-level-reference/skills/sync-template/SKILL.md` and `user-level-reference/skills/contribute-upstream/SKILL.md` to `~/.claude/skills/<name>/` — or re-run the installer (`bash scripts/install-user-level-linux.sh` on Linux).
2. Remove the old shared log directory, which may hold logs other local users can read: `rm -rf "${TMPDIR:-/tmp}/claude-bash-out"` (a directory owned by another user can only be removed by that user or root; the new hook never reads it).
3. Project-level consumers: the project copy of `hooks/bash-output-guard.sh` reaches a consumer through the normal `/sync-template` path.

Counts, never carried forward:
- **Consistency:** **441** PASS lines, one full `bash scripts/verify-template-consistency.sh` run on the final tree with this section in place, result ALL CHECKS PASSED (v4.5.1: 441).
- **Hook suite:** 4139 passed, 0 failed, 6 skipped (4145 assertions) on agent-host-1, non-root, `GATE PASS` at cd34744 (v4.5.1: 4135 passed, 0 failed, 6 skipped). Parser matrix on agent-host-1, where node, python3 and jq all live in `/usr/bin` (the first run there that executes both restricted configurations instead of skipping them): node 4139 / 0 / 6, untagged 0; python3-only 3872 / 0 / 260 (4132); jq-only 3792 / 0 / 340 (4132); `EXP_PY_SKIP` / `EXP_JQ_SKIP` stay 255 / 335 (in band; this host adds the C1 (b) host skips and the four new guard assertions' node skips).
- **Server suite:** 544 passed, 10 skipped on Linux (v4.5.1: 522 passed, 10 skipped).
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 17,808, end of bootstrap 23,066 (both equal v4.5.1's; no always-loaded file moved). Per-variant figures are in `docs/architecture.md`.

## v4.5.1 — 2026-10-11

Patch. The hook suite no longer fails on a Linux host for reasons that are the host's, not the hooks': a locale-dependent sort in the A6.11 census and a fixture that needs root. The template-sync server stops failing on a manifest whose `templateRepo` is another machine's path (server tools and, since the second pass, the sync-template skill, which reads the new `effective_template_repo` for its git commands). The restart wording is corrected. A Linux user-level install script, from PR #201, is added.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are untouched (its body changes only in its version marker, v4.5.1, which the consistency script ties to `VERSION`, one sentence on restart versus `/mcp`, and a paragraph defining `<templateRepo>` as the load response's `effective_template_repo` with a handful of wording changes that point direct toolkit reads at it), so `requires_skill` (`>=v4.1.0`) and every sync and migration step are as v4.5.0 shipped them; the `templateRepo` fallback is an additive server behaviour (a manifest whose `templateRepo` exists resolves exactly as before, no new tool or parameter), which a consumer gets by restarting the server; the skill reads the new `effective_template_repo` key and falls back to the declared `templateRepo` when an old server omits it, so it works against either server and neither the skill floor nor a manifest `requires_server` needs to rise.**

### Added
- **`scripts/install-user-level-linux.sh` (PR #201).** Installs the user-level setup (`~/.claude`) on a Linux host from this checkout: the reference `CLAUDE.md` with its Windows platform section replaced, agents, skills, hooks, output styles and a merged `settings.json`; every overwritten file is backed up first and a re-run is safe. A stopgap until the v5.0 plugin release.
- **`server/tests/test_template_sync_repo_fallback.py`**: cases for the `templateRepo` fallback and the `effective_template_repo` key (declared repo used unchanged; missing repo with the server inside a toolkit checkout falls back with the note; missing repo with the server outside one keeps today's error; every resolution site uses the helper; the manifest file is byte- and mtime-identical afterwards; the toolkit-root derivation; `effective_template_repo` verbatim when the declared repo exists, as POSIX root on fallback, declared when no root, on invalid-manifest returns and on a v3 manifest; `server_in_template_repo` True on fallback; a directory with only one of `user-level-reference/` or `templates/` is not a root; the scan, `compute_status_v3` and `verify` agent-grants sites use the fallback).

### Fixed
- **A6.11 census sort was locale-dependent (`scripts/test-hooks.sh`).** `sort -u` collates by the host locale, so under `LANG=en_US.UTF-8` the same six git shapes sorted differently and `[ "$A6FORMS" = "$A6ALLOW" ]` failed with no NEW or GONE line. The pipeline is now `LC_ALL=C sort -u`. Measured: with `LOCPATH` pointing at a generated `en_US.UTF-8`, the old extraction put `git -C "$a6pc_repo" config --get` second instead of last (DIFFERENT); the new one equals the allowlist (EQUAL). The same fix is applied to the two other `sort` calls in `test-hooks.sh` whose output is compared with a literal (the C2a R-2 EXIT-trap hook list and the `set -u` hook list), and to the one in `verify-template-consistency.sh` that is compared with a literal (`json_at_hits`).
- **The retro POSIX-HOME fixture needed root (`scripts/test-hooks.sh`).** It writes under `/c/tmp/...`, which a non-root POSIX user cannot create. When `mkdir -p` of the fixture directory fails, the one assertion is now `skip_host`-ed ("cannot create /c here (non-root POSIX host)"); otherwise it runs unchanged. The assertion count is unchanged (a skip counts). Measured as user `t`: before, the assertion FAILed; after, it SKIPs.
- **template-sync: a committed `templateRepo` from another machine broke every manifest-based call on Linux (`G:/git/claude-code-toolkit`).** One helper, `_effective_template_repo` in `mcp.py`, now resolves it for every site that read `manifest["templateRepo"]` directly (`_template_repo_resolved`, `_get_template_dir`, `_template_file_path`, the new-file scan, `v3.load_ownership`, `compute_status_v3`, and `verify.py`'s census): the declared directory when it exists, else the toolkit checkout the server itself runs from (found by walking up from the package, accepted only with `user-level-reference/` and `templates/`), else today's error. When the fallback is used the tool output carries `template_repo_note`: `templateRepo <x> not found on this machine; using the server's own checkout <y>`. The fallback is never written back into the manifest. The load response also carries `effective_template_repo` (the declared `templateRepo` verbatim when it exists, else the fallback root as a POSIX path; `null` with no manifest), and `server_in_template_repo` now resolves through the same helper, so it is `True` on a fallback host (it was `False`) and the sync-template skill, which reads `effective_template_repo` for every git command on the toolkit checkout (an old server omits the key and the skill uses the declared path), no longer tells that user to re-register a server they already run correctly.
- **template-sync: the git helper crashed on Windows for a missing template checkout (`_run_git`, `server/src/template_sync/mcp.py`).** It now treats any spawn failure (`OSError`) as a failed git call, so on Windows a missing checkout yields `template_commit: "unknown"` instead of a `NotADirectoryError` (WinError 267) crash. Pre-existing; exposed by the new fallback test.
- **Restart wording.** v4.5.0's downstream step 0 said "restart sessions or `/mcp` reconnect". Skills load at session start, so when the sync-template skill body changed a full session restart is needed (`/mcp` reconnect does not reload it); `/mcp` reconnect suffices only for a server-code-only change. Corrected in `docs/template-sync.md` and in the steps below; the older entries are left as written.

### Downstream migration
0. Server code changed (the `templateRepo` fallback): restart sessions so the server restarts; no dependency changed, so no reinstall. The sync-template skill body also changed (version marker v4.5.1, the restart sentence and the `<templateRepo>` paragraph), and skills load at session start, so a full session restart (not `/mcp`) is needed to pick it up; `/mcp` reconnect suffices only for a server-code-only change.
1. Linux hosts: after a pull, run `bash scripts/install-user-level-linux.sh`.
2. User level: re-copy `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/` (marker v4.5.1); nothing else changes.

Counts, never carried forward:
- **Consistency:** **441** PASS lines, one full `bash scripts/verify-template-consistency.sh` run on the final tree with this section in place, result ALL CHECKS PASSED (v4.5.0: 440). Measured on Linux: the bootstrap fixtures run 25 assertions and skip 24 (host-tagged), and check 50 skips (no `MCP_DEV_SERVERS_DIR`).
- **Hook suite:** 4135 passed, 0 failed, 6 skipped (4141 assertions; Linux, node parser, run as root, so the POSIX-HOME fixture ran; as a non-root user that one assertion is a `[host]` skip and the total is unchanged). Parser matrix (Linux, at ce35584; no hook file changed after it): python3-only 3873 passed, 0 failed, 255 skipped (EXP 255); jq-only 3793 passed, 0 failed, 335 skipped (EXP 335), run through a shadow PATH because the matrix's own jq configuration printed MATRIX SKIP on that container. As a non-root user with LANG=en_US.UTF-8 (the agent-host-1 conditions, private TMPDIR): 4136 passed, 0 failed, 5 skipped. On agent-host-1 itself (non-root): GATE PASS at ce35584, 4135 passed, 0 failed, 6 skipped.
- **Server suite:** 532 tests: 522 passed, 0 failed, 10 skipped (Linux; v4.5.0: 505 passed, 10 skipped; the new `templateRepo` fallback and `effective_template_repo` cases account for the difference). Windows (release machine) at da94e2a: 531 passed, 0 failed, 1 skipped; at ce35584 it was 529 passed, 1 failed, which is the `_run_git` fix above.
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 17,808, end of bootstrap 23,066 (both equal v4.5.0's; no always-loaded file moved). Per-variant figures are in `docs/architecture.md`.

## v4.5.0 — 2026-10-10

Less bureaucracy. Process had grown to a large share of what a subagent spends: skill text was 84% of a coder spawn (BL §1), the coder's report was half gate output, and a blocking hook demanded a skills block in every spawn prompt. Skills now open on demand from a short table in each agent (an override line makes it win over the `CLAUDE.md` triggers), the coder's report is short and never pastes gate output, `AGENT_TEAM.md` drops the copy-paste snippets and the binding table (20,462 → 17,741 B), `require-skills-block.sh` is unregistered and shrinks to a no-op stub for one release, a new `now-brief.sh` re-shows the `## Now` goal after compaction, every always-loaded file is byte-capped by check 35, and `scripts/measure-process.py` measures process against progress from transcripts. The sync-feedback server fixes (below, Fixed) are the only server-code change. This branch merges into `main` only on the user's go.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are unchanged; its body adds a finalize HEAD re-check, the docs-only exclude in the case-2 superset check and two more healthy verify shapes, and bumps its version marker (v4.5.0), none of which needs a newer floor; the agent files, settings, hooks, AGENT_TEAM.md, CLAUDE.md and the PROJECT_STATE.md seed reach a consumer through the existing sync path, and the one-release stub keeps a stale require-skills-block registration from failing closed.**

### Added
- **`hooks/now-brief.sh` and its registration (E).** `SessionStart`, matcher `compact`, `"timeout": 10`: after a compaction it prints the `## Now` section of `PROJECT_STATE.md` (capped at 1,024 bytes, cut at a line end, never mid-character), or a hint to add one. It replaces the `PreCompact` block, which never reached the model.
- **The `## Now` seed (E3)** in `PROJECT_STATE.md`: `- **Goal:**`, `- **Current step:**`, `- **Next step:**`.
- **`scripts/measure-process.py` (F; R-1, R-11).** Reads Claude Code transcripts and splits subagent effort into process (skills, gate runs, reports, hand-offs) and progress; a `Skill` call is sized as its `tool_result` plus the `isMeta` row that carries the skill text (R-1); a text-only turn is `neutral:orient` and `SubagentHandback` is `process:report` (R-11). Output is LF. Its `--self-test` runs inside the gate.
- **Consistency checks 66 (the script's self-test), 67 (the coder's `## Working rules`, `## Skills` and `## Report (HARD REQUIREMENT)` are byte-identical across the 12 coder files) and 68 (no workflow file carries `## Required Skills`, `require-skills-block` or `.gate/last-pass`).**
- **The per-release process-share row** under both context tables (`README.md`, `docs/architecture.md`).

### Changed
- **Skills on demand (A1; R-14).** Every agent file carries `## Skills (open one only when its trigger fires)` and the override line `Inside this agent this table replaces the skill triggers in \`CLAUDE.md\`. No trigger fired: open no skill.`; the `skills:` preload lines are gone. The tester's and architect's sections sit before `## Verification Tiers` and `## Output Style` respectively, with the coder's heading and override line.
- **The karpathy digest (A2; R-6).** The long karpathy guidance in the coder files becomes a short digest; the root-cause bullet that exists in the seven `coder.md` copies only is folded into it.
- **The short report (B1) and the stop-gate's two forms (B2; R-9).** `## Report (HARD REQUIREMENT)` replaces `## Deliverable Contract`; `enforce-agent-contract.sh` accepts the short form and still accepts the legacy `## Gate Results` + `## Spec Compliance` form. Its key patterns tolerate a leading list marker (`- `, `* `).
- **`AGENT_TEAM.md` (D, E4; R-5, R-7): 20,462 → 17,741 B per variant.** The copy-paste snippets and the binding table are gone; the TDD example is written `superpowers:test-driven-development` (check 2 reads `superpowers:`); the skills paragraph drops its v3.0.0 absorption note (already in the v3.0.0 entry).
- **`CLAUDE.md` lines (A6):** the skills mandate and the six binding-table pointers go from every variant's `CLAUDE.md`; `general` 6,114 → 5,977 B (−137 B). The other docs that described the mandate as live (R-15: `README.md`, `docs/templates.md`, `docs/template-sync.md`, `docs/design-rationale.md`) and `user-level-reference/settings-reference.md`'s SubagentStop, PreCompact and SessionStart rows are corrected, and its optional require-skills-block install section is deleted (A6); `docs/architecture.md` drops ">= 80% coverage" from its tiers.
- **Check 35 caps every always-loaded template file (C).** Was: `CLAUDE.md` 6,144 and `AGENT_TEAM.md` 20,480. Now each file's size at this release + 128 B (under 2 KB) or 256 B, rounded up to 16: `CLAUDE.md` 6,144 (min of that rule's 6,240 and the 6,144 ceiling), `AGENT_TEAM.md` 20,480 (unchanged), `.claude/rules/project.md` 880 (742 B), `.claude/project-instructions.md` 960 (823 B), user-level `CLAUDE.md` 7,856 (7,585 B), `pm-report.md` 2,944 (2,681 B), and `PROJECT_CONTEXT.md` per variant: general 5,392 (5,258 B), dotnet 5,568 (5,437 B), dotnet-maui 5,920 (5,789 B), rust-tauri 5,744 (5,608 B), java 5,552 (5,425 B), python 5,520 (5,391 B); the `PROJECT_CONTEXT.md` caps were set from the v4.3.1 sizes, before v4.4.0 added 130 B to each, so they leave about 130 B of headroom (127 to 136 B) instead of the formula's 256 B. 32 files (five per variant times six, plus the two user-level files); one info line gives the injected ceiling, 18,784 B (6,144 + 880 + 960 + 7,856 + 2,944). Caps bind the template seeds only: `PROJECT_CONTEXT.md` and `rules/project.md` are once-class, so a consumer's own copy is never measured. Why: v4.0.3 → v4.3.0 grew the bootstrap surface by 6,847 B, all in files no budget covered.
- **`pm-report` rule 9 is generic: a status board, if one is set up.** The rule reads "Status board. If a status board or dashboard is set up for this project or machine (its address or helper and how to use it are named in this project's memory or instructions), update it on every state change. If it does not answer, carry on and report in chat only." It names no helper, path or protocol; a machine that has a board names it in its own memory or instructions. The `backlog-board` skill stays retired (Removed, below).
- **Checks 11, 18, 20, 29 and 30.** Check 11 asserts `## Report (HARD REQUIREMENT)` in the 11 template coders (R-4). Check 18 (was "karpathy-guidelines preloaded in 12 coders") now asserts that no agent file preloads a skill via `skills:`. Check 20's `CLAUDE.md` pointer now looks for `Working rules`. Check 29 shrinks to the one assertion that still matters: `pipeline: true` is exactly the coder family plus `code-reviewer`, the eligibility `enforce-agent-contract.sh` depends on (R-2). Check 30's citation floor goes 40 → 30 (R-3: 45 citations at v4.3.0, 8 removed). Check 71's floor on F/UF (fail-closed) hooks goes 6 → 5, because the retired `require-skills-block.sh` was one of them.
- **The parity canary (R-8):** the heredoc-into-file pair becomes a multi-line leading `cd` with two more commands (exit 2) and a heredoc look-alike with `cat > notes.txt` on line 2 (exit 0); joined onto one line the exits swap, which is what makes it a canary for newline handling.
- **Parser matrix (R-10):** `EXP_PY_SKIP` and `EXP_JQ_SKIP` measured 255 / 335 (see Counts; the B2 block needs node).

### Fixed (from the v4.4.2 sync feedback, merged from `feat/sync-feedback`)
- **`template_load_manifest`:** `server_in_template_repo` is `null` (not `false`) when no manifest is loaded, so a non-consumer is no longer told to reinstall.
- **`pending_once_notes` survive finalize:** an unadopted note carries forward until the consumer adopts the key it introduced or the template no longer offers that key.
- **`key_audit`:** `Test` held under the deprecated `**Test Command**` is described as still honoured, not "falls back to the Gate".
- **verify `legacy_gate_dir`:** an empty `.gate/` is reported as empty and safe to remove.
- **sync-template skill:** the third healthy v4 verify shape (`23 PASS, 0 FAIL, 0 SKIP, 8 INFO`, with the `server_skew` INFO) and a fourth `post_commit` reading (`23/0/1/7`, `server_skew` PASS, the one SKIP `agent_grants_resolvable`) are named in 9b; the case-2 superset check ignores `user-level-reference/*.md`; the toolkit HEAD is re-checked at finalize.
- **`render-user-hooks.sh`:** a live hook group with no toolkit-owned hook stays its own group, appended after the reference groups; another installer's separate group no longer reads as user-level drift forever, and `--write` no longer regroups it.
- **`verify-user-level-drift.sh`:** the summary line separates file drift from `settings.json`-check drift.

### Fixed (tests)
- **test-hooks P1 (v4.4.1) on Windows:** the PATH-less run also hid the JSON parsers, which Git Bash keeps outside `/usr/bin`, so three P1 assertions failed on Windows only; the run now keeps one-line parser shims on PATH. Test-only; no hook changed.

### Removed
- **The `backlog-board` skill** (`user-level-reference/skills/backlog-board/`) and **consistency check 61**, which compared its board page with rule 5 of `pm-report`.
- **The `require-skills-block.sh` registration.** The script stays for this release as a no-op stub that always exits 0, so a consumer whose `settings.json` still registers it (through the fail-closed 127 wrapper) is not blocked. It is deleted next release.
- **The `PreCompact` block** (never reached the model; `now-brief.sh` replaces it).
- **Checks 4, 5, 8, 9, 10 and the check-23 tail**, which asserted the retired mandate; the copy-paste snippets and the binding table; "Coverage >= 80%" from the tiers.

### Measured (S1–S13)
Skill sizes re-measured on the release machine on 2026-10-10 (superpowers 6.4.1, `wc -c` on each `SKILL.md`): `test-driven-development` 9,578 B, `systematic-debugging` 9,465 B, `writing-plans` 9,092 B, `brainstorming` 17,548 B, `verification-before-completion` 3,646 B; the first four equal the spec's 2026-10-03 figures, the last is 4 B under the spec's derived 3,650 B (8,780 − 5,130). Every toolkit-file size is `wc -c` on this release's tree. Agent files: coder 5,211 B, code-reviewer 6,620 B, tester 5,761 B, architect 4,211 B (`templates/general`).

| | Spec prediction | Measured |
|---|---|---|
| S1 coder spawn (before 29,075 B) | ≈5,130 B no trigger; ≤ 8,780 B with one verification load; ≥ 20 KB less | **5,211 B** no trigger (−23,864 B); **8,857 B** with `verification-before-completion` (−20,218 B). The one-load figure is 77 B over the spec's bound; the saving is still over 20 KB |
| S2 coder + code-reviewer (before 35,695 B) | 11,750 B; 21,328 B with TDD | **11,831 B**; **21,409 B** with TDD |
| S3 + tester (before 63,879 B) | ≈27,000 B; ≈36,500 B if the tester opens systematic-debugging | **27,170 B** (coder + reviewer + tester + TDD; 17,592 B without TDD); **36,635 B** with systematic-debugging |
| S4 + architect (before 94,375 B) | ≈40,300 B; ≈67,300 B worst case | **40,473 B** (S3's three agents + architect + TDD + writing-plans); **67,486 B** worst case (+ brainstorming + systematic-debugging) |
| S5 realised skill bytes per T1/T2 coder spawn | mean < 5 KB | before: pending (local baseline, `docs/plans/measurements/process-v4.3.0.md`) · after: pending: `docs/plans/measurements/process-v4.5.md`. Spec BL §1 for reference: 57% of 333 coder spawns invoked any skill |
| S6 coder final report | median ≤ 1,200 B, 0 B pasted gate output | before: pending (local baseline, `docs/plans/measurements/process-v4.3.0.md`); spec BL §5 (v4.3.0): mean 3,822 B, median 3,792 B · after: pending: `docs/plans/measurements/process-v4.5.md` |
| S7 coder runs prodded by the contract hook | ≤ 25% | before: pending (local baseline, `docs/plans/measurements/process-v4.3.0.md`); spec BL §5 (v4.3.0): 168 of 333 (51%) · after: pending: `docs/plans/measurements/process-v4.5.md` |
| S8 `AGENT_TEAM.md` | ≤ 17,800 B, cap stays 20,480 | **17,741 B** in every variant |
| S9 always-loaded, `general` | v4.5's own delta ≈ −280 B | harness-injected **17,808** (v4.4.2: 18,000, −192 B); end of bootstrap **23,066** (v4.4.2: 23,258, −192 B). The `CLAUDE.md` trim is −137 B, not ≈ −280 B, and the generic `pm-report` rule 9 adds the other −55 B (2,736 → 2,681): the spec's ≈ −280 counted the removed 281 B line without its ≈150 B replacement; A6's text as specified nets −137 B (not an implementation shortfall). Per-variant figures are in `docs/architecture.md` |
| S10 hook registrations in template settings | 18 on the v4.3.0 base | **19** `"type": "command"` entries in `templates/general/.claude/settings.json` (v4.4.0 additions included; the `require-skills-block` and `PreCompact` entries are gone, the `compact` `now-brief` entry is new) |
| S11 blocking hooks on an `Agent` spawn | 0 | **0** (the only `Agent` matcher is `model-floor`, which rewrites and never blocks) |
| S12 hook scripts under `hooks/*.sh` | 18 during v4.5; 17 after the stub's deletion | **20** on the v4.4.2 base (19 after the stub's deletion) |
| S13 process share of subagent effort | 25% lower relative by context load; wall-clock does not rise | before: pending (local baseline, `docs/plans/measurements/process-v4.3.0.md`) · after: pending: `docs/plans/measurements/process-v4.5.md` |

### Known limits
1. The legacy report form passes through v4.x and ends at v5.0.
2. The hook checks the report's shape, not that it covers every brief item.
3. The `require-skills-block.sh` stub ships for one release.
4. `## Now` reaches existing consumers only by hand (`PROJECT_STATE.md` is once-class, with no notes channel) or through the hint after their first compaction.
5. `now-brief.sh` cuts at the first `#`-line, so a `###` inside `## Now` ends it.
6. An unreadable `SessionStart` stdin leaves the decision to the matcher.
7. `measure-process.py` heuristics: the gate pattern also matches a commit message naming `pytest`; a commit over 10 s counts its wall-clock as gate time; worktree slugs fold by name prefix (a repo whose name prefixes another's is over-included); `--until` is by a transcript's first timestamp.
8. S1 holds only if the override line wins over the `CLAUDE.md` triggers (R2); Task 8 measures it.
9. The S1–S4 skill sizes are the release machine's superpowers 6.4.1; another plugin version changes them.
10. S5, S6, S7 and S13 "after" values and the "before" baseline are pending: they come from the local transcripts, not from this tree.

Counts, never carried forward:
- **Consistency:** **440** PASS lines, one full `bash scripts/verify-template-consistency.sh` run on the final tree with this section in place, result ALL CHECKS PASSED (v4.4.0: 447). Measured on Linux: the bootstrap fixtures run 25 assertions and skip 24 (host-tagged), and check 50 skips (no `MCP_DEV_SERVERS_DIR`).
- **Hook suite:** 4135 passed, 0 failed, 6 skipped (4141 assertions; Linux, node parser). **Server suite:** 505 passed, 0 failed, 10 skipped (Linux).
- **Parser matrix:** node 4135 passed, 0 failed, 6 skipped (all `[host]`-tagged); python3-only 3873 passed, 0 failed, 255 skipped; jq-only 3793 passed, 0 failed, 335 skipped (Linux; the jq run used a shadow PATH of symlinks, because `scripts/test-hooks-parser-matrix.sh` hides `/usr/bin` with python3 and so also jq on this host). `EXP_PY_SKIP` / `EXP_JQ_SKIP` are 255 / 335 (band +/-20 unchanged), replacing the 247 / 319 that v4.4.2's 230 / 302 + 17 gave.
- **Hooks:** 20 scripts under `hooks/` (19 after the stub's deletion), 13 mirrored (unchanged from v4.4.2).
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 17,808, end of bootstrap 23,066. Per-variant figures are in `docs/architecture.md`.
- **Windows (release machine):** at 0d5d4c9, consistency ALL CHECKS PASSED and the hook suite 4134 passed, 3 failed, 3 skipped (4140 assertions); the 3 failures were the P1 flaw under Fixed (tests). After the fix (953d371): the P1 block alone 26 passed, 0 failed (the same harness reproduced the 3 failures at 0d5d4c9); server suite 514 passed, 0 failed, 1 skipped. The full hook suite and the python3-only and jq-only configurations were not re-run on Windows.

### Downstream migration
0. Restart sessions after the sync (agent definitions are cached at session start). Server code changed in this release: reinstall the template-sync server (`bash server/install.sh`), then restart sessions or `/mcp` reconnect, and re-copy the sync-template skill (`user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/`).
1. `/sync-template`: brings the agent files, `AGENT_TEAM.md`, `CLAUDE.md`, `settings.json` (no `require-skills-block` registration, no `PreCompact`, the `compact` `SessionStart` group), `hooks/now-brief.sh`, the stub and `enforce-agent-contract.sh`.
2. **By hand:** add to `PROJECT_STATE.md`, after its title, the `## Now` block with `- **Goal:**`, `- **Current step:**`, `- **Next step:**` (the sync never writes this once-class file; `now-brief` prints a hint until you do).
3. Stop pasting `## Required Skills` into spawn prompts; edit any `PROJECT-CUSTOM` region or own agent that says to.
4. Your own `pipeline: true` agents (e.g. `mm-runner`) keep the legacy report until v5.0.
5. A `LOCAL_EDITED` or keep-mine `settings.json`: remove the `require-skills-block` registration before the next release deletes the stub — `grep -n require-skills-block .claude/settings.json` must print nothing — or every Agent spawn fails closed.
6. User level: copy `user-level-reference/agents/{coder,tester,architect}.md` to `~/.claude/agents/` and `user-level-reference/skills/karpathy-guidelines/SKILL.md` to `~/.claude/skills/karpathy-guidelines/`; delete `~/.claude/skills/backlog-board/` and copy `user-level-reference/output-styles/pm-report.md` to `~/.claude/output-styles/` (rule 9 is now generic: if your live copy carries a machine-specific dashboard protocol, name that board, its helper and its use in your own memory or instructions first, since the copy replaces it); `bash scripts/verify-user-level-drift.sh` → 0 drift. No user-level hook or settings entry changes.

## v4.4.2 — 2026-10-10

Patch. The documented one-time pre-push install was refused by the toolkit's own gates on a protected `main`. `hooks/git-pre-push.sh` changes in message text, and its installer now treats `core.hooksPath` equal to the default hooks dir as unset; the gates are unchanged. The sync-template skill gains seven clarifications.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are unchanged; its body changes by seven clarifications and its version marker (v4.4.2); no `template_*` call, manifest field or server behavior changed, so the `>= 4.1.0` server floor stands.**

### Fixed

- **Incident (2026-10-10).** Consumer penumbra merged its v4.4.1 sync, then ran the documented one-time install, `bash hooks/git-pre-push.sh --install`, on `main`. `gate-before-merge.sh` BLOCKED it ("refuses this operation on a protected branch"); `no-push-main.sh` refused the same command.
- **Cause.** `gc_script_body` (`hooks/lib/git-cmd.sh`) reads a script named by `bash <file>` and feeds its code lines (whole-line comments excluded) to the same verb matcher as the typed command. The installer's own refusal messages, at lines 38, 92 and 117, contained the text `git push --no-verify`, which the matcher read as a push. The matched segment was the installer's own `echo "BLOCKED: pre-push: ..."` line.
- **Fix, text only.** Those three `echo` lines in `hooks/git-pre-push.sh` now say "the --no-verify flag (git then skips this hook)" instead of `git push --no-verify`. The escape stays discoverable in each refusal. No gate was changed and no exemption added. The comment at line 21 still says `git push --no-verify`; it is a whole-line comment, which the scan strips.
- **`--install` refused on a default `core.hooksPath` (incident: yutraffic).** `--install` refused with "core.hooksPath is set" although the value pointed at the default `<git common dir>/hooks` (absolute Windows `G:\git\X\.git\hooks` or MSYS `/g/git/X/.git/hooks` spelling, a trailing slash, or relative `.git/hooks`, which git resolves against the worktree top). `gpp_install` now computes the common dir first and compares both sides via `cd` + `pwd -P` (`gpp_real`: backslashes to `/`, trailing slashes stripped, relative values against the top-level); equal means treated as unset and the shim is installed. A different directory, or one that cannot be resolved, still refuses with the same message and chain line.

### Skill

Seven edits to `user-level-reference/skills/sync-template/SKILL.md`; the version marker is now v4.4.2.

1. Step 1, self-check: if the shell is refused under resource pressure, Read the first lines of the installed `SKILL.md` instead of grepping it.
2. Step 1, "Which branch": the sync branch is created before the FIRST write (step 1c-iii's migration if it runs, else step 3), cut from the branch carrying the PROJECT-CUSTOM region; never apply onto the trunk.
3. Step 1, after `template_load_manifest`: an absent `.claude/template-manifest.json` means not a toolkit project; bootstrap via `AGENTS.md` / setup-project, not sync.
4. Invariant I2 and the step 6b.1 collector: when they run before the settings write, the `hooks/` paths to verify are those referenced by the incoming (template) `settings.json`, not the on-disk one (`templates/<variant>/.claude/settings.json` in the toolkit checkout; the 6b.1 command takes that path).
5. Step 2b, set (b): reported as `N new, M on disk`, and never collapses to the empty-list wording when new files exist.
6. Step 5 case 2: a new file that the incoming `settings.json` or hooks depend on (v4.4.0: `hooks/verify-hooks.sh` for I2, `hooks/lib/agent-model.sh` for model-floor) is not optional, and the skill does not offer to skip it.
7. Step 6b.1c: `hooks/git-pre-push.sh` is a git hook, never in `settings.json`, so it is the expected unreferenced file.

### Tests

- New block `v4.4.2 V1b` in `scripts/test-hooks.sh` (6 assertions): in a fixture on a protected `main` with a `**Gate**` line, the real `gate-before-merge.sh` and `no-push-main.sh` both allow `bash hooks/git-pre-push.sh --install` (exit 0) and both refuse `git push origin main` (exit 2). Control: the v4.4.1 installer (`git show v4.4.1:hooks/git-pre-push.sh`) in a second fixture is refused by both (exit 2); the control skips (2 assertions) when the tag is unavailable.
- 11 new assertions in the `V1` installer-refusal rows (`scripts/test-hooks.sh`, after the `core.hooksPath set` rows): hooksPath = the default dir as an absolute path, as relative `.git/hooks`, and with a trailing slash each exit 0 with the shim present (6); hooksPath = another absolute dir exits 1, writes nothing and prints the chain line (3); hooksPath = `L/../.git/hooks` with `L` a symlink elsewhere (git looks in the other directory) exits 1 and writes nothing (2, the review fix: the comparison uses `cd -P`). Verified red before the fix, green after.
- `V1: refusal names branch, remote and escape` now looks for `the --no-verify flag`.
- **Suites at the release tip (Linux container):** `verify-template-consistency.sh` ALL CHECKS PASSED (466 PASS lines, 0 FAIL); `test-hooks.sh` 4109 passed, 0 failed, 6 skipped (4115 assertions; all skips host-tagged); `test-server.sh` 492 passed, 0 failed, 10 skipped. The parser matrix was not run (no `hooks/lib/json.sh` change).

### Downstream step

Consumers run `/sync-template`; `hooks/git-pre-push.sh` arrives as an ordinary auto-update. The user-level skill is re-copied from `user-level-reference/skills/sync-template/`, then `bash scripts/verify-user-level-drift.sh` must report 0 drift. A session already running a v4.4.1 skill body keeps that body until restarted.

The FIRST route for the one-time install is a plain terminal at the repo root: `bash hooks/git-pre-push.sh --install`. A `!` prefix in a Claude session only works in the terminal client, not from mobile or desktop. Consumers that already installed the hook need nothing.

### Context budget

Unchanged, and measured. No variant `CLAUDE.md`, unscoped `.claude/rules/project.md`, user-level `CLAUDE.md` or `PROJECT_CONTEXT.md` changed. A v4.4.2 column was added to the context tables in `README.md` and `docs/architecture.md`, re-measured with `wc -c` (general: 18,000 B harness-injected, 23,258 B at the end of bootstrap).

## v4.4.1 — 2026-10-09

Hotfix. The v4.4.0 user-level exec-form hook registrations locked a Windows machine out when Claude Code was started from PowerShell. Every user-level registration string now begins with `export PATH=/usr/bin:/bin:$PATH; `. No hook script changed, and no verdict changed.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are unchanged; its body changes only its version marker (v4.4.1); the user-level registration strings are not synced to consumers (they are rendered per machine by `scripts/render-user-hooks.sh`), and no project template, hook, rule or server code changes.**

### Fixed

- **Incident (2026-10-09, Windows).** After the v4.4.0 live install, `scripts/render-user-hooks.sh --write` put the user-level hooks into `~/.claude/settings.json` in exec form: `command` = `C:/Program Files/Git/usr/bin/bash.exe`, `args` = `-c <string> <hook path>`. In a Claude Code session whose `claude.exe` was started from PowerShell, PATH is the Windows PATH and does not contain Git's `usr/bin`. Inside the hook, `dirname` and `sed` were "command not found". `deny-secret-reads.sh` (`lib="$(dirname "$0")/lib/json.sh"`) resolved its lib to `/lib/json.sh` and failed closed with `BLOCKED: /lib/json.sh missing`; `no-push-main.sh` did the same. Every Bash, PowerShell and Read call was refused: a fail-closed lockout of the machine. The old shell-form registrations (`bash ~/.claude/hooks/x.sh`) ran under the Git bash that Claude Code itself spawns, which sets PATH, so they never showed it.
- **Cause.** Exec form runs bash with the PATH of the parent process and no login setup. v4.4.0 assumed the coreutils were on it. The suites ran on hosts with `/usr/bin` on PATH, so they could not see it.
- **Fix.** The six exec-form `-c` strings in `user-level-reference/settings.json` (and the five mirrored in `user-level-reference/settings-reference.md`) start with `export PATH=/usr/bin:/bin:$PATH; ` before anything else, e.g. `export PATH=/usr/bin:/bin:$PATH; p=${CLAUDE_PROJECT_DIR:-.}; if [ -f ...`. On Git Bash `/usr/bin` is the Git usr/bin; on Linux and macOS `/usr/bin` and `/bin` exist and hold the system coreutils, so the prefix only moves them to the front. `export` makes the assignment reach children even when the parent passed no PATH at all (a bare assignment would stay unexported then). The step-aside test, the fail-closed and fail-open tails and the hook scripts are untouched, so no hook changes its verdict and nothing newly fails open. The frozen registration table (`server/tests/fixtures/hook-registrations-v4.4.0.json`, check 71) records script and form, not string text, so it is unchanged and still correct; the classifier in check 71 matches the string tails, which did not move.
- **Version marker.** `VERSION` and `server/src/template_sync/VERSION` -> 4.4.1; the sync-template skill's `SYNC-TEMPLATE-SKILL-VERSION` -> v4.4.1 (the marker check ties it to `VERSION`).

### Tests

- New block `v4.4.1 P1` at the end of `scripts/test-hooks.sh` (26 assertions, none skipped). It renders the registrations into a temp HOME and runs each of the six exec entries as `env -i HOME=... PATH=/nonexistent <absolute bash> -c <string> <hook path>` with a benign payload. Per entry it asserts: the string starts with the PATH assignment; exit 0; no `command not found` on stderr. For `no-push-main`, `deny-secret-reads` and `deny-hang-shapes` it also asserts the deny payload still exits 2 with a verdict and no `command not found`. Control: the same strings with the PATH assignment removed (= the v4.4.0 strings) are run the same way, and at least five of the six must fail (exit 2 or `command not found`). On Linux with this fix reverted, 17 of the 26 assertions fail (measured), `deny-hang-shapes` fails open on its deny payload, and the control passes; with the fix all 26 pass.
- `C1 (g)` (exact-string census) and `C2b` (exact `verify-hooks` string) expect the new prefix.

### Downstream step

On every machine that rendered v4.4.0 hooks: update the checkout, run `bash scripts/render-user-hooks.sh --write` again (it backs `settings.json` up first), then `bash scripts/verify-user-level-drift.sh` and require 0 drift. A machine that is already locked out can restore the `settings.json.bak-<UTC>` the v4.4.0 `--write` left, or edit the six `-c` strings by hand, and start a new session.

### Context budget

Unchanged, and measured. No variant `CLAUDE.md`, unscoped `.claude/rules/project.md`, user-level `CLAUDE.md` or `PROJECT_CONTEXT.md` changed. A v4.4.1 column was added to the context tables in `README.md` (*The trim pass, measured*) and `docs/architecture.md` (*Context Budget*), re-measured with `wc -c` rather than carried forward; it is identical to v4.4.0's (general: 18,000 B injected, 23,258 B at the end of bootstrap), as v4.1.1's was to v4.1.0's.

### Known limits

1. **The prefix puts `/usr/bin:/bin` first for user-level hooks.** On macOS Apple's `/usr/bin` tools therefore precede Homebrew's, and `verify-hooks.sh`'s `bash -n` runs under `/bin/bash` 3.2 (no bash-4-only syntax was found in the hooks).
2. **Restricted-parser test configurations are re-widened for user-level exec hooks.** `scripts/test-hooks-parser-matrix.sh`'s `path_without` and `scripts/hook-equivalence.sh`'s shim PATH restrict which parsers (node, python3, jq) a hook can find by narrowing PATH; the prefix puts `/usr/bin:/bin` back in front inside user-level exec hooks, so those configurations no longer restrict parsers for user-level fixtures. The parser matrix was NOT re-run for this hotfix (about 90 minutes) and must be run before the next full release.
3. The GitHub v4.4.0 release notes told Windows users to run `bash scripts/render-user-hooks.sh --write`. On v4.4.0 that locks every session started from PowerShell (a session started from Git Bash has the Git PATH and was unaffected). v4.4.1 is the correction; the v4.4.0 notes were not rewritten.

## v4.4.0 — 2026-10-08

v4.4.0 bundles five parts: Jev spawn routing (Phase 1a), Linux test fixes (test-only), the push-hook and faster-checks work begun as v4.3.2 (merged at b24a5ca, never tagged on its own), ANSI-C quoting and macOS portability in the git gates (merged at c45abf7), and hook slimming Phase C (merged at dd6fd60), plus the empty-tree gate-artifact fix.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are unchanged; its body gains its version marker (v4.4.0) and one report-only step from the push-hook part (report `pre-push hook missing` with the install command, never install), which a v4.3.1 body simply does not run, so it misreports nothing; the new `hooks/lib/agent-model.sh`, the refactored `hooks/model-floor.sh` and the new `hooks/git-pre-push.sh` reach a consumer through the existing `hooks/**` sync path, and the Jev skill is user-level only.** Re-reviewed after the Phase C merge (dd6fd60): Phase C changes no skill file and no server code (server tests and fixtures only); its new registration forms and `hooks/verify-hooks.sh` reach a consumer through the existing `.claude/settings.json` replace and `hooks/**` sync paths, so the floor stays unchanged.

### Jev spawn routing (Phase 1a)

Optional Jev spawn routing, Phase 1a. A new user-level `/jev` skill can switch on, per clone, a router that asks TypeSafe's Jev which model a sub-agent spawn should run on. It only routes spawns that pass no `model`, it moves at most one step from the agent's default, and on any failure the spawn gets the project floor. Off is the default, and with Jev off the release changes nothing a consumer can observe: `hooks/model-floor.sh` now sources its resolution from the new `hooks/lib/agent-model.sh` (shared with the router), and fixture block J-DIFF proves it answers byte for byte like the v4.3.0 copy. Phase 1b (`on legs`, effort routing) is out of scope (R-9). This branch merges into `main` only on the user's go.

#### Added
- **`user-level-reference/skills/jev/` — the `/jev on|off|status|report` skill (`disable-model-invocation: true`, so only the user can switch egress on).** `jev_ctl.py` writes `{"model": "jev-1.13.0", "threshold": 0.8, "route": true, "legs": false}` to `<git common dir>/jev/config.json` and, in this checkout's `.claude/settings.local.json`, one `PreToolUse` entry (matcher `Agent`, `"timeout": 5`) running `jev_route.py` and one `SessionStart` entry whose output tells the new session that routing is on and to omit `model` (U-1). It adds `.claude/settings.local.json` to the clone's git exclude. `off` turns the switch off first, so model-floor floors again at once, then removes both entries; when nobody edited the settings file since `on`, it is restored byte for byte. `on` changes nothing and refuses when `~/.claude/skills/jev/jev_route.py` is not installed, when no `hooks/lib/agent-model.sh` is found (project, then `~/.claude/hooks/lib/`), or when the active `model-floor.sh` predates v4.4.0 (R-8). `report` summarises the events (choices, confidence bands) and joins them to retro-ledger failure rows within 60 min of a routed spawn of the same type (R-6).
- **`jev_route.py` — the router.** For a spawn with no `model`, it runs `bash hooks/lib/agent-model.sh <type> <cwd>` for the default (the agent's own model, the project floor, or `CLAUDE_CODE_SUBAGENT_MODEL` where that applies), sends `agent_type` + `description` + `prompt`, redacted and trimmed to 4,000 characters, to `POST https://api.typesafe.ai/v1/systemone` (`Authorization: Bearer`, key from `TYPESAFE_API_KEY`, else `HKCU\Environment`), and applies the choice only when confidence ≥ the threshold, the choice is at most one step from the default on haiku < sonnet < opus < fable, and a `review`/`architect` type stays at sonnet or above. The client timeout is 2 s inside a 3.5 s overall deadline (the registration's timeout is 5 s). Output is `updatedInput` with the whole `tool_input` plus `model`, never a `permissionDecision`. On every failure (no key, timeout, HTTP error, bad response, low confidence, out of bounds) a floor-kind spawn still gets the project floor. Each decision is logged to `<git common dir>/jev/events/<utc-ts>-<pid>.json` (type, default, choice, confidence, probabilities, effort choice, applied, reason, latency), never the spawn text or the key. Effort is logged only.
- **`redact.py`** masks secrets, emails, the username and home paths before anything leaves the machine, and a residual check refuses to send a state that still holds a secret-shaped token (`egress-refused`; the spawn gets the floor or keeps its own model).
- **92 Python tests** (stdlib `unittest`, `python3 -B`) for the router, the controller, the redactor and an end-to-end run against a loopback stub. They never reach the real API: they inject the transport and the registry, or run with `JEV_TEST_MODE=1`, where the registry is never read and only a `http://127.0.0.1` endpoint override is honoured.
- **`hooks/lib/agent-model.sh`** (mirrored at `user-level-reference/hooks/lib/`): v4.3.0 model-floor's resolution moved unchanged, plus `am_jev_routing`. Sourced by model-floor; run as `bash agent-model.sh <type> <cwd>` by the router, it prints one line, `<kind> <model|-> <jev 0|1> <effort|-> <git common dir|->`.
- **Consistency check 65 (with control 65c):** no template, root or user-level settings file registers `jev_route.py`; the `jev` skill carries `disable-model-invocation: true`; `jev_ctl.py`'s `REG_COMMAND` is the spec literal and contains agent-model.sh's `AM_JEV_MARKER`; the U-1 exception in the user-level `CLAUDE.md` and the `SESSION_COMMAND` notice both exist. 65c plants a registration in a scratch settings copy and requires it to be flagged, while the real template is not. (v4.3.1 owns check 64.)
- **Fixture blocks**, after all v4.3.1 blocks in `scripts/test-hooks.sh`: J-DIFF (with Jev off, or `"route": false`, model-floor gives the same exit code, stdout and stderr as the frozen v4.3.0 copy in `scripts/fixtures/model-floor-golden/model-floor.sh` for every payload class C1 exercises), J-LIB (the lib's resolver), J-MF (the step-aside conditions), J-PY (runs the 92 Python tests inside **Gate** and asserts exactly 92 ran, none skipped, no `__pycache__` left in the reference).
- **Parser matrix:** `EXP_JQ_SKIP` + 4 (225), because J-PY skips its 4 assertions by name when python3 is hidden; node and python3 expectations are unchanged.
- **Parser matrix recalibrated:** `EXP_PY_SKIP` 178 -> 230 and `EXP_JQ_SKIP` 225 -> 302 (band +/-20 unchanged). Base is the Windows v4.3.1 matrix (182 / 225); delta is the measured per-config skip difference v4.3.1 -> a40f9c6 (+48 python3, +77 jq): the C1(f)/C3/C4/C5(c) node-only rows, the C3 python3 rows and J-PY (jq), V1 chmod rows. The old 178 was already below the Windows v4.3.1 measurement of 182.
- **Host-fact skips no longer fail the matrix's node band.** `skip_host` in `scripts/test-hooks.sh` tags a skip whose reason is a property of the host (root/`chmod`, filesystem case or mode, locale, platform-only, symlink, `mkfifo`, `fsutil`, Git Bash, `touch -d`, a path git cannot open, bash older than 4.2, a parser sitting in `/usr/bin`) with a fixed ` [host]` suffix at the end of its SKIP line (a label may never contain `[host]`; `skip` fails it); a skip caused by a missing node/python3/jq stays untagged. The summary line is unchanged (tagged skips still count). The node configuration requires 0 UNTAGGED skips and prints the tagged ones as an info line; python3 and jq bands are unchanged. The matrix self-checks both sides (tagged tolerated, untagged counted). Windows run at 878afc8 had failed node on V1 (unreadable file) and C1 (i) (`chmod 600`); J-PY pin moved 91 -> 92 for the test added at 878afc8.

#### Changed
- **`hooks/model-floor.sh` sources `hooks/lib/agent-model.sh`** (agent identity, the `CLAUDE_CODE_SUBAGENT_MODEL` step-aside, the built-in list, the project default). No behaviour change with Jev off (J-DIFF). Without its lib next to it the hook exits 0 and floors nothing.
- **model-floor steps aside only when the router will run in this checkout (R-2).** v4.3.0 stepped aside on `"route": true` alone. Now all four must hold: the clone's config says `"route": true`, `~/.claude/skills/jev/jev_route.py` exists, `python3` runs, and this checkout's `.claude/settings.local.json` names the router. Any one missing and model-floor floors, so a spawn never has neither emitter (a sibling worktree without its own `/jev on` keeps the floor). C1's step-aside row is amended to match.
- **The `GC_KEY_PRE` definition census (check 21c-2) covers three files:** `GC_KEY_PRE` is now repeated in `hooks/lib/agent-model.sh` as well as `git-cmd.sh` and `run-gate.sh`. Check 63's comment now names `lib/agent-model.sh` as the `**Subagent default model**` reader. At v4.3.0 it said the definition census pinned model-floor.sh's copy of `GC_KEY_PRE`, which was false (the census covered only `git-cmd.sh` and `run-gate.sh`); the census now really covers agent-model.sh. The merge keeps v4.3.1's fourth key, `**Test timeout**`.
- **User-level `CLAUDE.md` (reference):** "Every Agent spawn names its `model` explicitly" gains the U-1 exception: while Jev routing is on in this repo, omit `model` and Jev picks one per launch (7,448 → 7,585 B, +137 B). The skill counts in `README.md`, `AGENTS.md`, `docs/architecture.md` and `user-level-reference/README.md` go 9 → 10.
- **Hardening found in review:** the API key never reaches a subprocess's environment (the resolver call and every `jev_ctl.py` subprocess get an environment without `TYPESAFE_API_KEY`) and is never in argv or a log; the router refuses to follow an HTTP redirect, so the Bearer header cannot leave the endpoint; the router keeps only finite 0..1 probabilities; non-ASCII is escaped so a lone surrogate still yields the floor; the redactor masks quoted keys and values, examines a URL's last segment, sees sentence-final tokens, names keys up to 64 characters, uses linear-time patterns with a single-pass residual classifier that no longer flags .NET paths, and its timing test cap is 0.5 s.
- **Offline replay (Task 12), before shipping:** 74 past tasks replayed against `jev-1.13.0` (run outside this repository; figures from that run's report, not reproducible from this tree). It gave no usable tier signal (sonnet for 73 of 74), and its review-depth flags lost to a free brief-size baseline. NO-GO for both tier and review-depth routing: Jev stays model routing only.

#### Known limits
1. **Jev routes only spawns that pass no `model`.** Under U-1 the orchestrator omits it while on, but that depends on the orchestrator obeying the rule's exception and the session-start notice; a spawn that still names `model` is logged `explicit` and left alone. Whether Jev's per-call `model` outranks `CLAUDE_CODE_SUBAGENT_MODEL`: not verified live (needs the user's Jev/TypeSafe key; the routing is covered by the fixtures); under `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` the harness may override it (unverified, R-4).
2. **Cost per routed spawn:** python startup, one bash resolver run and the API call (~0.3 s). Under a machine-wide stall the 5 s hook timeout can kill the router, and then the spawn inherits, since model-floor has stepped aside.
3. **Redaction refusals:** a spawn whose redacted text still holds a secret-shaped token is never sent; it gets the floor or keeps its own model. Its rate on real traffic is not measured in this release.
4. No event rotation: `<git common dir>/jev/events/` grows by one file per routed spawn.
5. Registration is detected by substring: anything in `.claude/settings.local.json` naming `skills/jev/jev_route.py` (a permission rule, for example) counts.
6. `/jev report`'s outcome join is retro-ledger failure rows, not report status (R-6).
7. Effort is logged only, never applied.
8. A consumer whose hooks predate v4.4.0 cannot be switched on: `on` refuses (R-8).
9. A session started in a subdirectory with its own `.claude/` is not modelled.
10. If the resolver call times out (2 s) while model-floor has stepped aside, the router stays silent and the spawn inherits.
11. A consumer who accepts the new `hooks/model-floor.sh` but not `hooks/lib/agent-model.sh` in a partial sync silently loses the floor, because model-floor exits 0 without its lib.
12. The `jev` skill is user-invoked only; whether it adds bytes to the skill listing is not measured.
13. **`jev_ctl.py`'s `REG_COMMAND` is a shell-form registration** (an advisory hook, pinned by check 65); exec form is planned with Phase B.

### Linux test fixes (test-only)

No hook, gate-script or server-source change; only `scripts/test-hooks.sh` and two server test files. The aim: the full hook and server suites run green on Linux, not only on Windows (macOS is not measured).
- **`scripts/test-hooks.sh`, four red rows made host-portable:** `FIXCWD` falls back from Git-Bash-only `pwd -W` to `pwd`; the A13 continuity block gains a named precondition row that fails closed (`tag v4.1.1 missing - run git fetch --tags`) instead of reading empty on both sides; the `#1 claude.md` row probes case folding via `$DCMREPO/.GIT` and asserts deny on a folding filesystem, allow on a case-sensitive one; `fr2_repo` makes `sub/x.sh` executable so the hash-indirect row really runs it. No new `skip()` call, so the parser-matrix skip expectations do not move.
- **Server tests:** `test_server_in_template_repo_true_across_path_namespaces` and the six MSYS-guard tests that need a real `nt` host (the guard is Windows-only by design) are skipped on POSIX; a new POSIX twin, `test_server_in_template_repo_true_for_an_existing_posix_path`, asserts `True` on a real `tmp_path` repo. The existing `*_on_posix` twins keep running everywhere.

### Push hook + faster checks

Begun as v4.3.2 (design `docs/plans/2026-10-04-v4.3.2-design.md`, plan `docs/plans/2026-10-04-v4.3.2-implementation.md`) and merged here at b24a5ca. Two items: (P) a native git `pre-push` hook that refuses pushes to the protected branches however the push was started, and (F) faster gate hooks for git-shaped commands; plus the fail-opens its reviews found (Task 6b).

#### Added
- **`hooks/git-pre-push.sh` — a native git `pre-push` hook.** Git runs it for every `git push`, typed by Claude, run by a script, from a terminal, an IDE or a GUI client, and hands it the refs it will really update. A remote ref `refs/heads/<b>` with `<b>` in the protected set is refused: create, update, force-update and delete (local sha `0{40}`). Tags (a tag named `main` included), notes and look-alike branches (`mainline`, `feature/main`) are allowed. One refused line aborts the whole push (git's semantics). The protected set comes from `gc_protected_branches`, the function `no-push-main.sh` uses, so the two cannot drift (no field, an empty value or a placeholder: `main master` plus the remote's trunk). Fails closed (every push refused, cause named) when `hooks/lib/git-cmd.sh` is missing or corrupt, when no top-level is found, or when `PROJECT_CONTEXT.md` exists but cannot be read. It does not honour `.claude/git-guard-off`; `git push --no-verify` is the one deliberate escape, printed in every refusal. Unmirrored: it joins `HOOKS_NO_MIRROR` (a git hook installed per clone, not a Claude hook).
- **The installer, `bash hooks/git-pre-push.sh --install [<dir>]`.** It writes an 8-line marked shim at `<git common dir>/hooks/pre-push` (LF, executable, temp file + `mv`; one shim serves every linked worktree) that execs the tracked hook from the top-level, and refuses every push when the tracked file is missing (a branch older than this release). It never sets `core.hooksPath` and never clobbers: with `core.hooksPath` set, or a foreign `pre-push` without the marker, it writes nothing, prints the chain line for the user's own hook and exits 1; outside a repository it exits 1 with the install hint. Re-running is idempotent.
- **`setup-project.sh` / `.ps1` install the shim** after copying `hooks/` (`.ps1` through git's own shell, `git -c alias.cct-pre-push='!bash hooks/git-pre-push.sh --install .'`, so WSL's `System32\bash.exe` is never picked). A failed install never fails the bootstrap: WARN plus a *Next step* line (setup into a fresh directory before `git init` cannot install).
- **sync-template reports a missing shim and never installs it** (step 8, `pre-push hook missing` plus the one install command); the server writes tracked files only.
- **Consistency check 69 (with control):** `hooks/git-pre-push.sh` calls `gc_protected_branches` and names **Protected branches** only in comments, and both setup scripts call the installer.
- **Fixture blocks**, after the J blocks in `scripts/test-hooks.sh`: V1 (the hook as git calls it, real pushes to a bare remote after `--install`, the installer's refusals; every git call runs with an empty `GIT_CONFIG_GLOBAL` and `GIT_CONFIG_NOSYSTEM=1`), V2 (the word-matched fast-path triggers, spawn-count pins for the no-op record, a differential row against the v4.3.1 hook), V3 (`bash.exe`/`sh.exe` runners, backslashes in gated verbs, refspecs and `gh pr merge` words). Bootstrap fixtures cover the install at setup.
- **Docs:** `docs/templates.md` gains *Branch protection: three layers* (no-push-main, the native hook, a server-side ruleset requiring a pull request and blocking force pushes, the only layer a client cannot skip); `docs/architecture.md` gains the native-hook row. `scripts/time-hook.sh` gains the `git status --short` and `echo "done. ok"` arms.

#### Changed
- **F1 — `pre-commit-test.sh` fast-path triggers are words.** `sh` fires only as a word (`/bin/sh`, `sh.exe`, `C:\Git\bin\sh.exe`; not `--short`, `publish`, `x.sh`), `.` only as a lone token or a token ending in `/.` (not prose dots, `./x`, `..`), and glob characters `[ ? *` always walk. `bash`, `pwsh`, `powershell` are explicit substrings; the stems `commit`, `merge`, `pull`, `push`, `source` stay substrings. The walk can refuse only through words these triggers still fire on, so the fast path stays a superset (V2's differential row: identical exit codes to v4.3.1).
- **F2 — a cheaper no-op record.** `pct_note_noop` writes the same record with one `git rev-parse --path-format=absolute --show-toplevel --git-common-dir`, the bash builtin clock (`printf '%(…)T'`, `date` below bash 4.2), `${#GC_CMD}` bytes instead of `wc -c`, and no prune on that path (its file name never accumulates). About 12 programs became 3.
- **Measured on Linux (relative only; `scripts/time-hook.sh`, `RUNS=10`, medians, v4.3.1 hooks at 6b9b9d9 → this branch):** `pre-commit-test.sh` `ls -la` 98 → 86 ms, `git status --short` 151 → 85 ms (the walk became the fast path), `echo "done. ok"` 135 → 81 ms, `git merge` 151 → 154 ms; the other two gates got slower on every arm, because the combined hooks also run the ANSI-C scan (one `awk`) on every call: `no-push-main.sh` `ls -la` 107 → 135 ms, `git status --short` 126 → 142 ms; `gate-before-merge.sh` `ls -la` 106 → 136 ms, `git status --short` 138 → 148 ms. Control arm (unchanged `retro-brief.sh`) 91-105 ms across the six runs, measured at 63b42d0 with the differential paused. Windows (the target, idle Git Bash, 10-run medians): Git Bash on Windows 11, `RUNS=10`, `WARMUP=3`, two runs each, medians in ms, v4.3.1 (6b9b9d9) → v4.4.0 (6269d72); the control arm (`retro-brief.sh`) read 409-418 ms in the final run against 352-355 in the earlier one, so the machine was about 15 % busier. `no-push-main.sh` `git status --short` 1533 / 1425 → 1375 / 1344, `ls -la` 1356 / 1251 → 394 / 214; `deny-secret-reads.sh` `git status --short` 690 / 665 → 200 / 215, `ls -la` 721 / 819 → 276 / 212; `deny-hang-shapes.sh` `git status --short` 680 / 593 → 211 / 236, `ls -la` 613 / 572 → 207 / 184; `bash-output-guard.sh` `git status --short` 755 / 381 → 152 / 137, `ls -la` 387 / 421 → 122 / 94; `gate-before-merge.sh` (old figures from an earlier, quieter run at control 352 ms) `git status --short` 1400 → 1587 / 1546, `ls -la` 918 → 353 / 211, merge payload 3407 → 4386 / 4133, prose 816 → 1185 / 1142. `pre-commit-test.sh` has no per-call arm in `time-hook.sh`: not measured on Windows.
- **Git-shaped calls no longer pay for the ANSI-C scan** (`hooks/lib/git-cmd.sh`; verdict-neutral, every check kept). Three costs are gone from `git status --short`: the `awk` that scans for `$'`/`$"` ran on every call, and now runs only when the text holds `$'` or `$"` (the awk can exit 0 only at such a pair; same guard per script body); `gc_seg_is_ps` forked a `tr` per leading token to lowercase it, now a builtin `case` with ASCII bracket classes, with the backslash-stripped second pass only for tokens that hold a backslash (and its no-op `tr -d` quote strip dropped); the lib's own `dirname` is now parameter expansion. Linux, forks / execs per call on `git status --short`, counted per `strace -f` (a fork is a clone without `CLONE_THREAD`, the root excluded), v4.3.1 6b9b9d9 → ed18b34 → this commit: `gate-before-merge.sh` 99/44 → 115/49 → 84/38; `no-push-main.sh` 87/39 → 103/44 → 72/33; `pre-commit-test.sh` 100/44 → 30/13 → 26/11. `time-hook.sh` (`RUNS=10`, two runs each, same machine): `gate-before-merge.sh` `git status --short` median 142 and 138 ms at ed18b34 → 116 and 120 ms here; control arm 89-92 ms in all four runs. Windows, ms per call on `git status --short`: `no-push-main.sh` 1323 / 1265 ms before this fix (ed18b34, control 352 ms) → 1375 / 1344 now (control about 15 % busier); `gate-before-merge.sh` 1742 / 1642 ms before the fix → 1587 / 1546 now, against 1400 at v4.3.1. The fix brought `gate-before-merge.sh` back to about the v4.3.1 level once the busier machine is accounted for; `no-push-main.sh` did not move.
- **Fail-opens closed (Task 6b and its three review rounds; all pre-existing in v4.3.1):**
  - `gc_script_body` and `gc_seg_is_ps` accept `bash`, `bash.exe`, `sh`, `sh.exe` (and `pwsh`/`powershell`) in any case after a `/` or `\` prefix, and with backslashes removed (`b\ash c.sh`, `s\h c.sh`, `pw\sh`); the runner walk goes on past an operand that is not a file (`sudo -u s\h bash c.sh`).
  - A backslash inside a gated verb is removed before matching (`git com\mit`, `git pu\sh`), and inside a push refspec (`git push origin ma\in`); a token still starting with `-` keeps its raw form.
  - `gh pr merge` is matched as typed, with quotes removed, and with quotes and backslashes removed (`gh pr mer\ge`, `g\h pr merge`, `gh pr "merge"`) at all four sites.
  - An escaped redirection word in a push (`\>`, `2\>`) is refused; `--all`/`--mirror` are read with backslashes removed (`-\-all`); a leading `+` is a protected target (`git push origin +main`, `+refs/heads/main`).
  - gate-before-merge's `gh pr merge` arm keeps walking, so a later `merge`/`pull`/`push` clause reaches its own arm (two gated clauses in different checkouts are refused), stops after an earlier checkout, and lets only the plain-spelled `gh pr merge 1; git checkout main; git pull --ff-only` flow keep the refspec-free `--ff-only` exemption. At the v4.4.0 combine that plain-spelling test was anchored to the start of the clause (`sh -c '<gh pr me\rge 1>' gh pr merge; git checkout main; git pull --ff-only` was allowed; 8 V3 rows).

#### Known limits
1. **The pre-push hook is per clone.** A fresh clone, a new machine, a cloud session or a setup into a directory that is not yet a repository has no shim until `bash hooks/git-pre-push.sh --install` runs; `no-push-main.sh` still covers Claude-typed pushes there.
2. **`--no-verify` skips it** by git's design; the server-side ruleset is the backstop.
3. **`core.hooksPath` or a foreign `pre-push`** is never installed over; the installer prints the chain line and exits 1.
4. **A checkout without `hooks/git-pre-push.sh`** (a branch older than this release) refuses every push from that worktree until the trunk is merged in, or a deliberate `--no-verify`.
5. **Every remote is protected** by exact names (no patterns), a personal fork's `main` included; a refused ref aborts the whole push.
6. **The shim runs the checkout's own copy** of the hook, so a branch that edits it changes its own guard (the same trust as every tracked hook).
7. **F1:** the stems still trigger the walk as substrings (`pushd`, `git log --grep=commit`): slower, never less safe. `no-push-main.sh` and `gate-before-merge.sh` still walk every command with a `git` word.
8. **F2:** git < 2.31 and bash < 4.2 keep the old forks; outside a repository the record is not written.
9. **Spellings the gates do not model:** uppercase and NBSP verbs (git rejects them); a quoted `>` or `<` word in a push (`git push origin '>' main` from a feature branch) is read as a redirection, so the push is allowed, and a redirection glued to a refspec (`git push origin main>x`) is not split off (both pre-existing; the native hook refuses them).
10. **`git -\C commit`, `git -\C commit -m x` and `git -\c commit -m x`** (6 rows: these 3 commands on a protected-main and a feature fixture, measured in node, python3-only and jq-only) are allowed by pre-commit-test where v4.3.1 refused them: the backslash is removed before the verb is read, so `-C`/`-c` consumes `commit` as its argument, as the shell and git do. git itself refuses each one (exit 129), so nothing is committed.
10a. **One other new allow in the combined differential** (4,355 commands, v4.3.1 hooks at 6b9b9d9 against the combined hooks, three gates, protected-main and feature fixtures, node/python3-only/jq-only; every new deny was the intended `$'` refusal or a v4.3.2 closure, none unexpected): `git checkout feat/x && git st\atus --short || true&&git -C . push origin feat/x` on a protected `main` is allowed by gate-before-merge, which v4.3.1 refused. v4.3.1 read `st\atus` as an unknown verb that counted as a mutation, which made the later feature push look like it followed a change on `main`; the backslash is now removed, so the clause is `git status` and the verdict equals the plain spelling (`git status; git -C . push origin feat/x`, allowed by v4.3.1 too). Nothing protected moves. The part-2 differential (4,088 commands, v4.3.1 hooks against the final hooks at f6defb9; node on all of them, python3-only and jq-only on a 429-command subset; 29,676 rows) found the same rows plus two neighbours of the same class, each now equal to its plain spelling, which v4.3.1 also allowed: `git checkout main && git st\atus --short || true&&git -C . push origin feat/x` on a protected `main` (gate-before-merge), and `git -\c commit -m x` (pre-commit-test; like the accepted `git -\C commit` rows, git takes `commit` as the option's argument and never commits). Accepted by the release owner (2026-10-05): `git -\c commit -m x` and `git checkout main && git st\atus --short || true&&git -C . push origin feat/x` now get the same verdict as their plain spellings, which v4.3.1 also allows; nothing protected moves (the push targets a feature branch; `git -c commit -m x` never commits). New denies: 1,935 rows, all classified (ANSI-C 1,174, v4.3.2 backslash 265, runner 263, `+main` 213, gh mutation 12, escaped `--all`/`--mirror` 8), none unexpected.
11. **Rows 25 and 30 of the ANSI-C design** (`git push origin m\ain`, `git co\mmit -m x`), allowed in v4.3.1, are refused on the combined hooks by their owning gates (no-push-main and gate-before-merge; pre-commit-test) on a protected-main and a feature fixture in node, python3-only and jq-only.
12. **The plain-spelling test for the `--ff-only` exemption** skips only leading `NAME=value` assignments with a plain value: `env GH_TOKEN=x gh pr merge 1; git checkout main; git pull --ff-only` or a `timeout 60` prefix is refused (closed direction; v4.3.1 allowed it).
13. **`git checkout main; git pull --ff-only --no-ff`** is allowed (the refspec-free `--ff-only` exemption), but git applies the last flag and may create a merge commit on `main`. Pre-existing (v4.3.1).
14. **The user-level step-aside is a substring check:** a project that registers its own copy of a hook under a narrower matcher silences the global copy for the other tools.

### ANSI-C quoting and macOS portability

From a read-only spike on 6b9b9d9 (design `docs/plans/2026-10-04-ansi-mac-design.md`; the user approved option C and both macOS fail-opens for this release); merged here at c45abf7.

#### Changed
- **The git gates refuse any real `$'...'` or `$"..."` word.** v4.3.1 did not decode ANSI-C quoting, so `git $'\x63ommit' -m x`, `git push origin $'ma\x69n'`, `gh pr $'merge' 5`, `bash $'c.sh'` (17 ANSI-C rows of the spike's verdict table) were allowed by the gate that owns the verb (measured). `gc_dollar_quote`, a quote-aware POSIX awk scan (skips `'...'`, `"..."` except inside `$(...)`, `${...}` and backticks, backslash escapes and `#` comments), runs once at the end of `gc_read_stdin`, so all three gates refuse before any fast exit, with the remedy: `use plain quotes, and printf for escapes` (or `.claude/git-guard-off`, which still wins). It runs again per script body in `gc_dir_rule`, refusing only a body that also holds a git or `gh` word. Decoding was rejected: the hook's bash and the Bash tool's shell differ on `\u` and `\c`.
- **False positives by design:** `IFS=$'\n'; …` and `git log --format=$'%h\t%s'` are refused. In the spike's corpus that was 1 of 6,105 agent-shaped commands.
- **macOS (BSD sed) fail-opens closed:** the `&&` split used `sed 's/&&/\n/g'`, which BSD sed writes as a literal `n`, so `git checkout feature/x && git push origin main` and `true&&git commit -m x` were one segment and allowed (emulated on Linux): one helper, `gc_split_ops` (`tr` + `awk gsub`), at all four sites, and the same awk split for `run-gate.sh`'s **Gate extra** legs. The `.ps1` BOM strip used `\xEF\xBB\xBF`, which BSD sed lacks, so `pwsh ./b.ps1` was allowed: it now reuses `$GC_BOM`.
- **Portability, closed direction:** `a6_args` and no-push-main's checkout/switch parse use `sed -nE` with ERE alternation (GNU-only BRE `\|`; BSD refused `git pull --ff-only origin main`); the 16 KB script-body pipeline runs under `LC_ALL=C` with `grep -a`, so an invalid UTF-8 tail or a NUL byte no longer turns the body into "Binary file matches".
- **Portability, no verdict change:** `gate-before-merge.sh`'s `gh pr merge` segment match no longer uses GNU `\b`; it spells the word boundary as `(^|[^[:alnum:]_])` … `([^[:alnum:]_]|$)`, which matches exactly where `\b` did (checked on the suite's 97 lines naming the verb plus 13 edge forms: 0 differences). The narrower `[^[:alnum:]_-]` class was not used: it would stop matching `x-gh pr merge`, a verdict change.
- **Tests:** fixture block V4 (the design's verdict rows 2–55 on both fixtures and all three gates, plus rows 60–68 pinning the refusal next to the v4.3.2 backslash forms and fast paths), green with GNU sed and under a BSD-sed emulation shim (measured at the combine: the shim makes the v4.3.1 hooks allow `true&&git push origin main`, the combined hooks refuse it). Differential before the combine (the ansi-mac branch against v4.3.1, 2,175 commands, run on that branch and not committed): 0 new allows.

#### Known limits
1. **Measured on Linux only**, with BSD sed emulated by a PATH shim and BWK awk standing in for macOS awk; no real-Mac run.
2. **`gc_dollar_quote` residuals:** a heredoc body with an odd number of apostrophes can hide a later `$'`; a `case` label's `)` inside `"$(...)"` closes the `$(` early; a script body that encodes the git word itself passes the body check; `$$'x'` and a backtick inside `"..."` err closed.

### Hook slimming Phase C

Every Bash call used to pay for two shells per hook, up to six parser runs per hook, and the full text analysis of every protection whatever the command. Phase C removes the avoidable part without removing a protection: ZERO new allows is the acceptance rule, and the equivalence harness (`scripts/hook-equivalence.sh`, 125-row corpus, old tree against new tree, every scenario, missing-script mode included) is the proof. The always-loaded context is unchanged (see Counts).

- **C1: hooks start one bash instead of two.** User level (`~/.claude/settings.json`): exec form (`command` = absolute bash, `args` = script), rendered by the new `scripts/render-user-hooks.sh` with absolute paths (commits aeea121, 47aa8db). Projects: shell form kept (ruling D1(a), machine-independent: a WSL `bash` on PATH could otherwise fail open) but ending in `exec bash "$f"`, so the check and the hook share one bash: `f="${CLAUDE_PROJECT_DIR:-.}/hooks/x.sh"; [ -r "$f" ] || { echo ... >&2; exit 2; }; exec bash "$f"` (9acaac2). Fail-closed hooks (`F`/`UF`) exit 2 when the script is missing; fail-open hooks (`W` warns, `O` silent) and the unwrapped ones (`U`, including the SubagentStop stop gate) keep today's polarity. No hook that can emit an allow is ever registered fail-closed. Sync replaces a consumer's hook strings wholesale and never duplicates or drops a matcher (d959b44, five server tests, no server source change).
- **C2: a missing protection script still blocks (exit 2).** The old wrapper's 127 to 2 now lives in the hook (50e1534, trap in the six fail-closed hooks; return audit pinned). New SessionStart `hooks/verify-hooks.sh` reports missing or broken scripts, and, ruling D2, any exec-form `command` program that is missing or not executable (`MISSING PROGRAM`; that failure is fail-open by the harness's rules, so it is announced loudly, not blocked). Doctor check 70 does the same for the repository; check 71 pins the registration forms (frozen 43-row table in `server/tests/fixtures/hook-registrations-v4.4.0.json`, polarity rules, return and trap audit) (e334ae7, c2f2418, 9acaac2). The drift script covers the live copy.
- **C3: `json_fields`, one parser run per hook** (7c7e46e, 7964da7, 8e0fa2f): `deny-secret-reads` 4 to 1, `deny-hang-shapes` 4 to 1, `require-skills-block` 4 to 1, `deny-claude-md-writes` 5 to 1, `model-floor` 6 to 1 interpreter runs (`bash-output-guard` is node-only; its saving is C4). Fail-open hooks keep their old invalid-payload verdict (R-T4a: on an invalid payload they fall back to the old reader); the fail-closed ones are never looser (R-T4b).
- **C4: builtin early exits, before any process is spawned** (766d424, 676c133, d347f6e, 915c558, 69a01dc, 1cc4ee2):
  - `deny-hang-shapes`: exits when the command (any case) holds none of `<<`, `sleep`, `cd` or a backslash.
  - `bash-output-guard`: exits when the whole payload is no longer than the 12,000-unit threshold in bytes (a payload that small cannot hold an over-threshold output), so a small payload no longer starts node.
  - `deny-secret-reads` (Bash and PowerShell): after its one parse, exits when the quote-stripped command holds neither `.e` (any case) nor a backslash, so the token walk is skipped.
  - `no-push-main` and `gate-before-merge`: exit before sourcing `git-cmd.sh` when no git, gh or script word can occur. The predicate runs on the quote-stripped command and continues, never exits, when it holds any of `git`, `gh`, `sh`, `source` or `ps1` as a substring (explicit `[Gg][Ii][Tt]`-style case classes, not `nocasematch`), `$`, a backtick, a backslash, a glob character (`*?[`), `(` (extglob via `BASHOPTS`), or a `.` token (a `.` followed by whitespace or the end); locale-proof character classes; the pre-parsed payload is handed over explicitly (`gc_read_stdin --preparsed`), and an exported `GC_PREPARSED`, `GC_PRE_JSON` or `JP_*` is not trusted.
- **C5: each check runs once in toolkit projects (ruling D3).** The user-level copy steps aside only when the project REGISTERS its own copy in `.claude/settings.json` (v4.3.1 keyed on the file only). Step-aside and the `UF` tail require a regular, readable file: a FIFO or a directory at the path no longer hangs or fails open (Task 8 hardening of `<SA_X>`; a directory at a `UF` hook path now exits 2, stricter).

Equivalence results (final runs at fa3a950, controller, frozen worktree, 125 rows x 8 scenario-modes, old tree against new tree): full parsers 0 decision changes, NEW-ALLOWS 0, NEW-DENIES 0 (222 s); python3-only 0 / 0 / 0 (185 s); jq-only 0 decision changes (8 accepted stricter), NEW-ALLOWS 0, NEW-DENIES 8 (164 s). The 8 are accepted as stricter (R-T4c, `accepted.tsv`): the two-document payloads `mf03` and `mf05` in S1 to S4 now join the deny set for `deny-secret-reads` (`deny-hang-shapes` keeps its old verdict under R-T4a); the old jq path read only the first document. No decision loosened anywhere; the harness accepts a listed difference only when strictly stricter, and a deliberately loosened control still fails it.

Measured on Linux (strace, one simulated Bash call through every registration, Pre + Post; processes / execs / node execs, old to new; `scripts/count-hook-procs.sh`, edf9f69):

| Scenario, command | Old | New | Ratio |
|---|---|---|---|
| S1 (plain project), `git status` | 151 / 70 / 11 | 97 / 47 / 3 | 64 % |
| S1, `ls -la` | 136 / 59 / 11 | 23 / 14 / 3 | 17 % |
| S2 (toolkit project, user hooks too), `git status` | 440 / 210 / 22 | 262 / 135 / 7 | 60 % |
| S2, `ls -la` | 385 / 173 / 22 | 104 / 65 / 7 | 27 % |

Median ms per hook, 20 runs, `git status` / `ls -la`, old to new (control arm, an unrelated hook: 75 ms): `no-push-main` 97 to 102 / 91 to 40; `deny-secret-reads` 135 to 39 / 137 to 40; `deny-hang-shapes` 135 to 40 / 135 to 40; `bash-output-guard` 68 to 8 / 70 to 8. Gate arms: non-git 39 ms, merge 216 ms. The slowest new hook on Linux is `no-push-main` on `git status` at about 102 ms.

Against the plan's criteria, honestly:
- **Criteria 1 and 2 (new at most 50 % of old processes): MISSED on Linux for `git status`** (64 % in S1, 60 % in S2), met for `ls -la` (17 % and 27 %). Cause: a git-shaped command still gets the git gates' full analysis (`no-push-main` about 81 processes, `gate-before-merge` about 90, `pre-commit-test` about 44 on `git status`). Narrowing the early exit to the gated verbs is unsafe: an alias (`git p` with `alias.p=push` in `~/.gitconfig`, or `-c alias.p=push`) hides the verb from the command text, so the predicate continues on any git word. The lever is the gate hooks' own analysis (the v4.3.2 "faster gate hooks" work), not another predicate. The shortfall is reported, not waived. Windows process counts: not measured - `scripts/count-hook-procs.sh` needs Linux `strace`, Git Bash `strace` segfaults when following children, counting by `Win32_Process` snapshots would undercount short-lived processes, and a real count needs an elevated ETW or Sysmon run. The Linux numbers stand.
- **Criterion 3 (slowest hook at most 400 ms): Windows target, not measured here.** On Linux the slowest hook is about 102 ms. On Windows, criterion 3 is MISSED for git-shaped calls: the slowest hook, `no-push-main.sh` on `git status --short`, takes 1375 / 1344 ms (about 3.4x the target); it is MET for `ls -la` (`no-push-main.sh` 394 / 214 ms). A git-shaped call still pays about 1.3-1.6 s in the slowest git gate on Windows, roughly the v4.3.1 cost; Phase B (one dispatcher per event) is the lever.
- **Criterion 4 (equivalence, zero new allows): met** (all three parser configurations, above).
- **Criterion 5 (a missing protection blocks): met on Linux** (exit 2 in the fixtures, the harness's missing mode, and check 71). **Met on Windows** too: a scratch copy of a project without `hooks/no-push-main.sh` exits 2 with stderr `HOOK SCRIPT MISSING: <proj>/hooks/no-push-main.sh -- enforcement offline. Check that hooks/ exists at the project root.`; the control with the script present exits 0; the SessionStart check (`hooks/verify-hooks.sh`) prints `HOOK CHECK FAILED -- 1 registered hook script(s) missing or broken:` plus `MISSING: <path>`

#### Changed
- Exec-form hooks are per-machine: `~/.claude/settings.json` holds absolute paths, so `user-level-reference/settings-reference.md` documents the `@BASH@` and `@HOOKS@` placeholders and `render-user-hooks.sh` is the only supported way to write them. The renderer keeps foreign entries (agent-dashboard's `pressure-gate.sh`), replaces placeholders copied from the reference, keeps the file's mode and symlinks, and writes a timestamped backup first.
- `docs/architecture.md`: the hook table's registration wording follows the new forms.
- The context tables in `README.md` and `docs/architecture.md` are NOT updated by this section: Phase C changes no always-loaded byte (`git diff --stat a56ca34 -- templates/*/CLAUDE.md templates/*/.claude/rules/project.md user-level-reference/CLAUDE.md templates/*/PROJECT_CONTEXT.md` is empty). The release owner still adds the release's measured column.

#### Known limits
- (a) A project copy older than the global one now runs alone (C5).
- (b) On Windows, `exec` in the project form may not save the process slot (D1(a)): the shell form still starts one shell per project hook. Verified on Windows: 2 `bash.exe` during one project hook with or without `exec` (3 and 3 via Git's `bin\bash.exe` launcher stub), so `exec` saves no process slot; D1(a) is confirmed
- (c) A hook whose path holds a `"` or a newline is not supported by the render script.
- (d) `disableAllHooks` in a project's local settings is not inspected by the step-aside.
- (e) A `W` hook whose own last command is not found (or with no `bash` on PATH) now shows a non-blocking hook error instead of its WARN line. The decision is the same: the call proceeds.
- (f) `bash-output-guard` no longer prints its once-per-TMPDIR no-node WARN for outputs under the threshold.
- (g) A missing exec-form PROGRAM (bad absolute path in `~/.claude/settings.json`) cannot block, because the harness treats it as a non-blocking error; `verify-hooks.sh` and check 70 announce it at session start, and a protection that matters is only as good as that message being read.
- (h) Windows-only items, unmeasured here: the Windows column of the table above; the exec-form entries running with no shell parent (measured on Windows: with `command` set to `C:/Program Files/Git/usr/bin/bash.exe` as `render-user-hooks.sh` renders it, the hook runs as the root `bash.exe` with no shell parent, 1 `bash.exe`; 2 if `command` were Git's `bin\bash.exe` launcher); the `cygpath` branch of the renderer and the `setup-project.ps1` line (not run on Linux).
- (i) The jq-only configuration refuses a two-document payload that the old reader let through (accepted stricter, above).
- (j) Pre-existing gaps found while checking equivalence, identical before and after, NOT fixed here: `curl -F f=@.env` and PowerShell `Get-Content .env` are not read by `deny-secret-reads`, nor are `.\env`, `$'.env'`, `$(printf ...)`; under `LC_ALL=tr_TR.UTF-8` the gates' `awk tolower` lets `GIT push origin main` through (a push-to-main bypass on a Turkish-locale host); `SHELLOPTS=pipefail` in the hook environment lets a push through both gates (suggested: `set +o pipefail +e +u` at the top of every gate hook); `& ./push.ps1` is not gated.

#### Counts, never carried forward
- **Hook suite, Linux, one full `test-hooks.sh` run at cb2314b:** 3207 passed, 8 failed, 4 skipped (3219); base a56ca34 on the same host: 2593 passed, 8 failed, 4 skipped (2605). The two failure sets are identical and Linux-only: six `enforce-agent-contract` eligibility rows (the fixture uses `pwd -W`, Git Bash only), `#1 claude.md on a case-INSENSITIVE fs` (Linux is case-sensitive), and `FR2 bypass (hash-indirect)` (the fixture lacks `chmod +x`). +614 assertions on the branch, 0 new failures. Not run on Windows.
- **Parser matrix: run on Windows 11 / Git Bash, run 3 at 4549f7e (2026-10-07, 16:34-21:44).** node **4065 passed, 0 failed, 3 skipped**: all three are host-tagged (V1 unreadable `PROJECT_CONTEXT.md` x2, because Windows ignores `chmod 000`; C1 (i), because `chmod 600` has no effect), so the untagged skip count is 0, which is exact. python3-only **3824 / 0 / 231**, in band (about 230, +/-20). jq-only **3674 / 13 / 293**: all 13 failures are `render-user-hooks.sh --write`, because native `jq.exe` writes CRLF in text mode; fixed in f7d8b45 and b622145 with a probed `jq -b` (see *Fixed (jq.exe CRLF)*). the jq-only Windows re-check at b622145 is recorded under *Counts and downstream migration*. Jev Python suite 3/3 OK (92 tests each, about 22 s on a quiet machine). The matrix's expected-skip constants were recalibrated in 4549f7e (python3 230, jq 302; see *Parser matrix recalibrated* above).
- **Server suite, Linux:** 491 passed, 9 failed, 1 skipped; the 9 are the Windows-path tests that fail identically at a56ca34. Windows (at ed18b34, no server change since): 501 passed, 0 failed, 1 skipped
- **Consistency:** 455 PASS lines, one full run on Linux at this section's commit on the Phase C branch, ALL CHECKS PASSED (v4.3.1 section: 439). The whole-release figure is under *Counts and downstream migration* below.
- **Always-loaded context:** Phase C itself changes none of the measured files; the whole-release column is under *Counts and downstream migration* below.

#### Downstream migration
1. Pull or sync the toolkit.
2. `bash scripts/render-user-hooks.sh --print` and review it, then `--write`. A backup `~/.claude/settings.json.bak-<ts>` is written first (restoring it backs the change out); foreign hooks (for example agent-dashboard's) are kept as they are, and placeholders copied from the reference are replaced with absolute paths.
3. Copy `user-level-reference/hooks/` (including the new `verify-hooks.sh` and `lib/`) to `~/.claude/hooks/`, as each release does.
4. In every toolkit project, run `/sync-template`. `.claude/settings.json` is replaced; a LOCAL_EDITED one is backed up first, so re-apply local lines from the backup.
5. **Restart every running Claude Code session.** Settings hooks load at session start; a running session keeps the old strings.
6. Run `bash scripts/verify-user-level-drift.sh` and confirm 0 drift.
7. agent-dashboard: its installer should switch the `pressure-gate.sh` registration to exec form (the agent-supervisor's step); `render-user-hooks.sh --write` leaves that foreign entry untouched.

#### Release gate (checklist for the release owner; each step needs the user's go-ahead)
- [ ] The full gate: `bash hooks/run-gate.sh`.
- [ ] The parser matrix: `bash scripts/test-hooks-parser-matrix.sh` (about 90 minutes; required because Phase C touches `hooks/lib/json.sh` and node-embedding hooks). A configuration reporting zero skips is a failure, never an improvement.
- [ ] The equivalence run on the final tip, all three configurations (`NEW-ALLOWS 0`).
- [ ] `bash scripts/verify-user-level-drift.sh` reports 0.
- [ ] Measure on Windows (idle Git Bash, 10-run medians, v4.3.1 protocol) and fill the markers above: (a) the spec section 6 timing harness and the dashboard process counter on one `git status` call, plain and toolkit project, old against new; (b) D1: does `exec bash` inside the Git Bash shell form save a Windows process; (c) the exec-form user entries run with no shell parent; (d) a deliberately missing `no-push-main.sh` blocks a Bash call. Targets: criteria 1-2 at most 50 % of today's processes, criterion 3 slowest hook at most 400 ms. A miss is reported with its number, not waived.

Already done in this run (Linux only): the full `test-hooks.sh` at cb2314b (3207/8/4, failures identical to a56ca34, above); the equivalence runs (above); the Linux measurement (above). Not done: the parser matrix (awaiting the user's go-ahead), anything on Windows.

### Empty-tree gate artifact

#### Fixed
- A gate artifact whose index snapshot failed recorded git's empty tree; it now records no tree and warns, and the merge gate never matches the empty tree (one contrived false allow closed; reported by open-brain). The snapshot `cp` in `run-gate.sh` and `pre-commit-test.sh` no longer hides its error. Rows: block ET in `scripts/test-hooks.sh`.

#### Fixed (jq.exe CRLF)
- **`render-user-hooks.sh` and `verify-hooks.sh` pass `-b` to jq when it accepts it.** Native Windows `jq.exe` writes text-mode CRLF, leaving a CR on the last TSV field (`[ -f "$_a3" ]` failed: 13 false `MISSING script` rows in the matrix jq configuration). `-b` is probed once (`jq -b -n 1`) because older jq rejects it. New two-sided fixture C1 (n2): a fake CRLF jq (control) and a `--write` that must report no MISSING. The fake consumes `-b` itself rather than passing it on, so the fixture does not go red on a host whose jq is 1.6, and its one-line outputs carry their CR too.

#### Fixed (Windows release gate)
- **`json_fields` strips a trailing CR as well as LF** (dd89b83): `jq.exe` writes text-mode CRLF, so a value ending in a newline kept a stray CR the old `json_get` path lost (C3 parity row). Interior CRs are unchanged; the user-level `json.sh` stays byte-identical.
- **`jev_ctl._routing_live` and the test helper resolve `bash` with `shutil.which`** (dd89b83): a bare `bash` started the WSL launcher from System32, so `/jev status` reported "routing spawns: no" while routing was on. `scripts/time-hook.sh` likewise passes the invoking bash to its embedded python (9cea115), so the per-call arms no longer skip on Windows.
- **Windows fixture assumptions** (dd89b83, fb29d7d, a40f9c6): `.exe` and native-symlink spellings, `chmod`-dependent rows skip with a reason, `PATH=/usr/bin` rows on MSYS; host-fact skips are tagged so the node band tolerates them. J-PY pinned at 92 tests.
- **Test-only `JEV_TEST_SLACK`** (878afc8): 0-30 s, honoured only with `JEV_TEST_MODE=1`, added to the resolver timeout and the router deadline so the e2e sandbox survives a loaded host. Production values (`RESOLVER_TIMEOUT` 2.0, `DEADLINE` 3.5) are unchanged.
- **Repo's own `**Test timeout**` 1200** in the root `PROJECT_CONTEXT.md` (dd89b83): the 540 s default refused commits on the Windows host, where the consistency Test measured 755-1648 s.
- **Windows measurements** (840d2da): time-hook, criteria 3 and 5, D1, user-level tree, server and consistency; recorded in the Phase C measurement bullets above.

#### Known limits
- With native `jq.exe` and the jq-only backend, a JSON string value that contains an interior newline gains a CR before it. Only trailing CRs are stripped: `json_fields` since dd89b83, and `jq -b` where the installed jq accepts it since f7d8b45. No CRLF fixture covers `verify-hooks.sh`'s jq path.

### Docs (consumer-sync findings)

From the v4.3.1 syncs of penumbra, yutraffic, open-brain, panoscribe and MM-Agent:

- **`**Test timeout**` also bounds the Gate fallback:** with no `**Test**`, `hooks/pre-commit-test.sh` runs `run-gate.sh` under the same budget (540 s unset), so a slow Gate-only repo has its commit refused. Said in the commented example in all six `PROJECT_CONTEXT.md`, in the `**Test**` `effect_when_absent` text in `templates/ownership.json` (the server's `key_audit` detail), and in the README and `docs/architecture.md` mentions.
- **sync-template skill:** a Bash refusal between the hook writes and the `settings.json` write or the post-settings probe is a safe half-state (resume at I2 or the probe); the `/mcp` reconnect alone delivers new server parameters, with no session restart; `region.sh` is shown by its installed path; the cwd-relative snippets say to run via `bash <script>` or `git -C <dir>` (deny-hang-shapes); `pending_once_notes` also persists in the manifest until the next finalize replaces it.

### Counts and downstream migration (whole release)

Counts, never carried forward:
- **At the combined tip (f6defb9, Linux):** consistency **465** PASS lines, ALL CHECKS PASSED, bootstrap fixtures 22 passed, 0 failed, 27 skipped. Full `scripts/test-hooks.sh` in three parser configurations (a PATH of symlinks with node, or python3, or both hidden; not the matrix script): node **4061 passed, 0 failed, 6 skipped** (4067); python3-only 3752 / 0 / 302 (4054); jq-only 3744 / 0 / 310 (4054). The restricted totals are 13 assertions short of the node total: a `skip` count somewhere does not match its block's size (not located; the matrix's expected-skip band will show it). Server suite **492 passed, 0 failed, 10 skipped**. Phase C equivalence at the tip (125 rows x 8 scenario-modes, v4.3.1 at 6b9b9d9 against the tip): full and python3-only 0 decision changes, NEW-ALLOWS 0, NEW-DENIES 0; jq-only NEW-ALLOWS 0, NEW-DENIES 8, all the accepted-stricter mf03/mf05 rows. Process counts (`scripts/count-hook-procs.sh --base 6b9b9d9`, processes / execs / node execs): S1 `git status` 151 / 70 / 11 → 108 / 50 / 3 (**72 %**), S1 `ls -la` 136 → 23 (17 %), S2 `git status` 440 / 210 / 22 → 271 / 134 / 7 (**62 %**), S2 `ls -la` 385 → 90 (23 %); criteria 1-2 still MISSED for `git status` (Phase C alone: 64 % / 60 %; the combined gates also run the ANSI-C scan). Windows: not measured (see criteria 1-2 above: `strace` is Linux-only, and the Windows alternatives undercount).
- **Consistency, earlier:** **451** PASS lines, one full `bash scripts/verify-template-consistency.sh` run on Linux at the combined tree (d6e2746), result ALL CHECKS PASSED; bootstrap fixtures 25 passed, 0 failed, 24 skipped. This release adds check 65 and control 65c (Jev) and check 69 with its control (push hook). Earlier, at the Jev skeleton: **447** PASS lines (v4.3.1: 439, measured without any release tag present, so the figures are not directly comparable). Measured on Linux, where the v4.3.1 tag does not exist yet, so check 42 arm 2 skips; re-measured after merging v4.3.1's final fill and the Linux test fixes (merge 690677f, this skeleton in the working tree): again **447** PASS lines, ALL CHECKS PASSED, and the bootstrap fixtures report 18 passed, 0 failed, 24 skipped. Final Windows run: Windows run at ed18b34: **475** PASS lines, ALL CHECKS PASSED, bootstrap fixtures 88 passed, 0 failed, 5 skipped (the final release gate re-runs it on the final head).
- **Hook suite** via the parser matrix on Windows at 4549f7e (run 3): node **4065 passed, 0 failed, 3 skipped**, python3 **3824 / 0 / 231**, jq **3674 / 13 / 293** (the 13 are the jq.exe CRLF defect fixed in f7d8b45 + b622145; jq-only Windows re-check at b622145, 2026-10-08: **3755 passed, 3 failed, 302 skipped**. All 13 render-user-hooks rows now pass with the real jq.exe. The 3 failures were the new C1 (n2) fixture's own: its fake jq passed the host jq's output through on the `-b` path and assumed LF, but jq.exe emits CRLF. The fake now normalises the host's line endings first. C1 (n2) run alone on Windows after that fix, in full PATH and jq-only: 5/5 each, and still red against the 4549f7e renderer). Server suite on the same run: **501 passed, 0 failed, 1 skipped**. The v4.3.1 G/S blocks plus C1 and the four J blocks, run alone on Linux at ff22e0f (the merge of v4.3.1 into Jev Phase 1): 1,093 assertions in both node (1,092 passed, 1 skipped) and python3-only (1,047 passed, 46 skipped). J-PY: **92** tests. Full `scripts/test-hooks.sh` on Linux at 690677f (default parsers): **2753 passed, 0 failed, 4 skipped** (2757 assertions); the 4 skips are host-only rows (Windows case-insensitive `claude.md`, `fsutil` case-sensitive arm, `de_DE.UTF-8` locale, Git Bash `winpid`). Combined tree (d6e2746, V1-V4 added): **3435 passed, 0 failed, 6 skipped** (3441 assertions); the 2 new skips are V1's unreadable-file rows (root ignores `chmod 000`). Blocks V1 V2 V3 V4 S6 S6b G1 G2 G3 G3c G3d G6 SCAN run alone on Linux at 0b60a80: node 1,233 passed, 0 failed, 3 skipped; python3-only and jq-only 1,232 passed, 0 failed, 4 skipped (1,236 assertions each).
- **Server suite** (no server-code change): Linux at 690677f, with the test fixes, **487 passed, 0 failed, 10 skipped**, the same on the combined tree (d6e2746) (before the fixes: 486 passed, 9 failed — the known Windows-path tests, ruling L-1 — 1 skipped); Windows 501 passed, 0 failed, 1 skipped (at ed18b34).
- **Hooks:** 19 scripts under `hooks/` (+2: `git-pre-push.sh`, on `HOOKS_NO_MIRROR`, and `verify-hooks.sh`, mirrored), 13 mirrored; `hooks/lib/` gains `agent-model.sh` (mirrored).
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 18,000 B (v4.3.1: 17,863), end of bootstrap 23,258 B (v4.3.1: 22,991); +137 B (both subtotals) is the U-1 sentence in the user-level `CLAUDE.md`, and +130 B (bootstrap only) is the Gate-fallback clause in every variant's `PROJECT_CONTEXT.md`. Per-variant figures are in `docs/architecture.md`.

#### Downstream migration
0. No server-code change; restart the template-sync MCP server (or reconnect, `/mcp`) only so it reports the new `VERSION`.
1. This repo's live install: copy `user-level-reference/hooks/lib/agent-model.sh` to `~/.claude/hooks/lib/` and `user-level-reference/hooks/model-floor.sh` to `~/.claude/hooks/` (together: model-floor exits without its lib), `user-level-reference/skills/jev/` to `~/.claude/skills/jev/` (no `__pycache__`), `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/` (marker), and `user-level-reference/CLAUDE.md` to `~/.claude/CLAUDE.md` (the U-1 sentence; the reference leads). No user-level settings entry changes.
   Also copy the changed git gates (push-hook and ANSI-C parts): `user-level-reference/hooks/{pre-commit-test.sh,no-push-main.sh,gate-before-merge.sh,run-gate.sh}` to `~/.claude/hooks/` and `user-level-reference/hooks/lib/git-cmd.sh` to `~/.claude/hooks/lib/`.
2. Run `bash scripts/verify-user-level-drift.sh` and confirm 0 drift.
3. Consumers get the lib and the new model-floor via `/sync-template`; apply both files together. The same sync brings `hooks/git-pre-push.sh` and the changed git gates.
3a. **Once per clone** (not per worktree), in each consumer and in this toolkit's own clones: `bash hooks/git-pre-push.sh --install`. If it reports `core.hooksPath` or an existing `pre-push`, add the printed chain line to that hook by hand. Fresh clones need the same step; `/sync-template` reports `pre-push hook missing` until it is done.
3b. GitHub: add a ruleset on the default branch requiring a pull request and blocking force pushes (the server-side layer; `--no-verify` skips the local hook). It needs a public repository, or GitHub Pro/Team for a private one (the API answers 403 otherwise); without it the local hooks plus the v4.4.0 native git pre-push hook are the protection (reported by penumbra).
3c. A command that uses `$'...'` or `$"..."` quoting is now refused by the git gates; rewrite it with plain quotes and `printf` for escapes.
4. Jev stays off until someone runs `/jev on` in a clone; that needs python3 ≥ 3.8 and `TYPESAFE_API_KEY`. Each worktree of a clone needs its own `/jev on`. While on, the redacted, trimmed spawn text leaves the machine for every routed spawn.
5. `/sync-template` will list `PROJECT_CONTEXT.md` in `pending_once_notes` (the `**Test timeout**` example now says it also bounds the Gate fallback); adopt by hand if you copied the v4.3.1 line.

## v4.3.1 — 2026-10-04

Gate fail-open fixes and sync-server fixes. A commit whose Test runs too long is now refused instead of slipping through (G1). `git.exe`, quoted `git` and path-qualified `git` are git to every gate (G2). A `cd` can no longer hide a gated verb: a typed command with a gated action may change directory only with one leading `cd <absolute dir> &&` (G3). Parallel PRs from one parent no longer overwrite each other's gate artifact (G4). A commit from a subdirectory runs the repository top-level's Test (G6). On the sync side, opt-in notes survive finalize (S1), unknown parameters are refused (S2), `files_created` is reported (S3), `template_get_diff` reads the right base (S7), and a sync can no longer overwrite an untracked file that already exists on disk (S-8, issue #173). The gates are faster per Bash call (S6): `pre-commit-test.sh` skips its walk for a command with no gated word, and all three gates read the payload with one parser call.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are unchanged; its body changes wording (VERSION-only reconnect, per-repo probe payloads, the region.sh footer, worktree-held merges, pending_once_notes and files_created reporting, reading has_changes: null, the tree-named artifact, and files that exist on disk and need the user's decision) and its version marker (v4.3.1); a v4.3.0 body against v4.3.1 misreports nothing that damages a consumer — it does not mention pending_once_notes, which template_verify reports anyway; a has_changes: null it reads as falsy is the same misreading the old has_changes: false already caused; and the new server refusal of an untracked file that exists on disk stops an old body's overwrite rather than causing one.**

### Fixed

Gates:
- **G1: the per-commit Test has a time budget (`hooks/pre-commit-test.sh`).** New optional key `**Test timeout**` in `PROJECT_CONTEXT.md`: default 540 s, accepted range 30–3300, anything else gives a WARN and the default. The hook runs the Test as a child in its own process group. Over budget it kills the whole tree (on Git Bash: `taskkill //F //T` on every process in the group, then `kill -KILL -- -<pgid>`), writes the pass record with `"rc":"timeout"`, and exits 2 with: `Test exceeded its N s budget -- commit refused. Shorten the per-commit Test (fast subset) and move the full suite to **Gate** / **Gate extra**, or raise **Test timeout** (max 3300).` The budget also wraps the Gate fallback. A hook-wide ceiling (3,315 s) stops the hook before the harness kills it. Seven registrations (six templates plus the root settings) carry `"timeout": 3360`. Consistency check 64 pins that value to the hook's own maximum plus 60; check 63 also covers `**Test timeout**`.
- **G2: `git.exe`, `GIT`, `/usr/bin/git.exe`, `"git"` and `'git'` are git to every gate.** The six recognisers (`is_git`, `gc_push_args`, `gc_dash_c_list`, `gc_global_options`, and the two pre-filters in `no-push-main.sh` and `gate-before-merge.sh`) now agree, and the pre-filters read the de-quoted command. A word is an assignment only if the text before `=` is a shell identifier (an optional `+` is allowed, so `GIT_DIR+=` still refuses). Wrapper words (`command`, `env`, `exec`, `nohup`, `time`) already refused and are now pinned by fixtures.
- **G3: a `cd` can no longer hide a gated verb. One simple rule in all three gates (`hooks/lib/git-cmd.sh`, `pre-commit-test.sh`, `no-push-main.sh`, `gate-before-merge.sh`).** A typed command containing a gated action (`git commit`, `push`, `merge`, `pull`, `gh pr merge`) may change directory only with ONE leading `cd <absolute existing dir> &&`; every other directory-change word refuses. The refusal is: ``BLOCKED: <gate>: a directory change in a command with <verb> cannot be checked -- use `git -C <dir> <verb>`, or a single leading `cd <absolute dir> && ...`.`` (for `gh pr merge` only the leading-`cd` advice, since `git -C` does not apply). A script's commit, push and merge verbs are still found and judged, in the payload cwd or the leading-`cd` target; a script that changes directory elsewhere is not refused. `pull` is gated. Values of `-m`, `-am`, `--message`, `--body` and `--title` are skipped, except when a shell `-c` payload flag is present. `source` is matched anywhere and `.` in command position. `GIT_DIR` and `GIT_WORK_TREE` are matched case-insensitively. Posture: typed text fails closed, script scanning is best-effort. This replaced the cwd tracker of the first Task 3 design, which never ships. One shared detector in `hooks/lib/git-cmd.sh` serves all three gates.
- **G4: commit-time gate artifacts no longer overwrite each other (`hooks/run-gate.sh`, `hooks/gate-before-merge.sh`).** When the gated tree differs from `HEAD^{tree}`, the artifact is named `last-pass.tree-<tree>.json`; otherwise `last-pass.<sha>.json` as before. `gate-before-merge.sh` looks the `tree-` name up exactly (tier 1b) before the mtime scan. Pruning covers both names. A red or moved gate run removes both names.
- **G6: a commit from a subdirectory no longer skips its Test (`hooks/pre-commit-test.sh`).** The hook resolves the repository top-level (`git -C <cwd> rev-parse --show-toplevel`) before it reads `PROJECT_CONTEXT.md`. If the top-level cannot be found, the commit is refused. A nested repository resolves to its own top-level. Commits in more than one repository in one command are refused (one commit per call).

Sync server and skill:
- **S1: opt-in notes no longer vanish at finalize.** `template_finalize_sync` records `pending_once_notes: [{file, from_commit, to_commit}]` in the manifest for each once-class file whose template notes changed, and returns it. `template_verify` reports each entry inside the existing `once_notes_changed` INFO line (`new optional template notes in <file> since <from>: review and adopt by hand`). The next finalize replaces the list.
- **S2: unknown parameters are refused.** Every tool in the server rejects an unknown keyword argument with an error naming the accepted parameters (`nothing was run`). `template_verify` also refuses an invalid `mode` value.
- **S3: `files_created`.** `template_finalize_sync` reports `files_created` (applied entries with action `created_from_template` or `created_from_provided`). `files_updated` excludes them. `files_added` keeps its meaning (`new_files` registrations).
- **S7: `template_get_diff(diff_type="template_changes")` no longer says "no changes" on a changed file.** The base is read at the manifest's `template_commit` (as `compute_status` does), not from the v2 key `lastSynced`. If the base cannot be recovered, `template_changes` and `local_changes` return `has_changes: null` with a `base_unavailable_reason`, never `false`. `full` is unchanged.
- **S-8 (issue #173, data loss): a sync no longer overwrites an untracked file that exists on disk.** `compute_status` adds `present_on_disk` to each `new_template_files_detail` entry. `template_apply_file` refuses to write a new-template file that already exists on disk unless the call passes `overwrite_existing: true`. The sync-template skill lists such files as needing the user's decision (keep mine, adopt the template, or merge) and never writes them silently; keep mine registers the file and writes zero bytes.

### Changed
- Skill wording (S4, S-9, S-10): a VERSION-only `server/` diff still needs the `/mcp` reconnect; probe payloads are named per repo or live in the scratchpad, and each probe asserts the payload `cwd`; the `region.sh --scan` count excludes the footer line; a merge with the branch held by a harness worktree omits `--delete-branch`; finalize is called with `applied_files_path` (a JSON file written with the Write tool) in both `sync-template` and `contribute-upstream`; the skill body stays under its byte budget.
- `AGENT_TEAM.md` (all six variants, byte-identical): stale `.gate/last-pass.json` references replaced by the artifact wording; bytes 20,476 -> 20,462 (wc -c), under the 20,480 cap. Same fix in `docs/template-sync.md` and `user-level-reference/settings-reference.md`, which also document the tree-named artifact.
- The six variants' `PROJECT_CONTEXT.md` carry one commented `**Test timeout**` example (+419 B each, measured).
- Errata for historical entries (S5): v4.1.2 item 4 ("chained add && commit no longer a hazard") is contradicted by the sync-template skill's step 9; v4.2.0 step 4 "no /sync-template needed" holds only from v4.1.2; `docs/template-sync.md` now says when to reconnect (`/mcp`) and when to reinstall (`bash server/install.sh`, dependencies changed); `.claude/worktrees/` in `.gitignore` does not stop flat-config `eslint .` (`docs/templates.md`).
- S6: faster gates on every Bash call (`hooks/pre-commit-test.sh`, `hooks/lib/json.sh`, `hooks/lib/git-cmd.sh`). Round 1: `pre-commit-test.sh` gets a fast path. A command with no gated word (a substring match on `commit`, `merge`, `pull`, `push`, `sh` or `source`, or on a dot, meaning any `.` followed by whitespace or at the end of the text, after removing quotes and backslashes, case ignored) skips the walk and writes the same no-op record. Round 2: all three gates read the payload with ONE parser call (`json_payload`, in the order node -> python3 -> jq) instead of five (probe, validity check, three field reads). Fail-closed is preserved: no working parser or a payload that does not parse still exits 2. Round 2 also closes three pre-existing gaps: the jq-only path accepted concatenated payloads and `null {}` / `false {}`, and a node that prints `ok` for everything passed the probe.
  Measured on the Windows target (Git Bash, idle, 10-run medians, v4.3.0 -> v4.3.1): `pre-commit-test.sh` no-op `ls -la` 1690 -> 776 ms, empty command 1379 -> 986 ms; `no-push-main.sh` and `gate-before-merge.sh` empty command ~550 -> ~260 ms. Linux medians (relative only): ~230 -> ~90 ms per gate.

### Known limits
Gates:
- **A project that removes the `"timeout"` field** from its registration falls back to the harness default (600 s). With `**Test timeout**` at 540 or less the hook still fires first.
- **A process that leaves the Test's process group** (`setsid`, a daemon, a `start /b`-detached native process, a Windows process started through a broker) is not killed (T1-3).
- **An uncatchable kill of the hook itself** (SIGKILL, TerminateProcess) leaves the Test's group running; a catchable one (TERM, INT, HUP) takes it down first. A `run-gate.sh` killed by the budget leaves its temp dir, because its EXIT trap never runs (C-2).
- **G3, residual fail-opens (script scanning is best-effort):** a script that cds to another repository and runs a bare push or commit is judged against the launch repository; a relative script that cannot be found is not scanned; scripts called by scripts, and scripts run directly as `./x.sh`, are not followed; `FOO=1 . x`, `pwsh -Command`, the case-arm dot-source and crafted quoting are not caught. A verb built from a variable, an alias, and an inherited `GIT_DIR` are also not covered.
- **G3, known false refusals:** a grep, echo or heredoc that mentions a directory word next to a gated verb (for example a heredoc commit message naming `GIT_DIR`); `grep -c .`; a lowercase `-...c...` flag cluster plus a message naming a directory word. `git -C <dir>` avoids them.
- **Typing `bash scripts/test-hooks.sh` is still refused** by the v3.0.3 rule "cannot DETERMINE the -C target", because the script body holds `git -C $d commit`. Pre-existing since v3.0.3 and v4.3.0 (finding F-L2). Workaround: `bash hooks/run-gate.sh`, or a wrapper script.
- **G3 portability:** `gc_segments` splits on `&&` with `sed 's/&&/\n/g'`; older BSD sed leaves `&&` chains unsplit, a possible pre-existing macOS fail-open that needs a macOS probe (T3-7, backlog).
- **G2:** `gate-before-merge.sh` still treats `git.exe status` (and any non-literal `git` spelling) as a mover, so a merge after it can be refused. This is stricter, not a fail-open (R-5).
- **G1 fixtures:** one timing row is load-sensitive by design.
- **User-level step-asides key on the project FILE, not its REGISTRATION** (moved here from the v4.3.0 notes, S-44): between a sync landing `hooks/deny-hang-shapes.sh` or `model-floor.sh` and the settings apply, the user-level copy steps aside although the project copy is not registered yet.
- **G6:** a monorepo that relied on a subdirectory's own `PROJECT_CONTEXT.md` (without that subdirectory being its own repository) now runs the top-level's Test.
- **S6:** a command that contains a git word (for example `git status --short`) still takes about 1.2-1.7 s per Bash call on Windows: the fast-path trigger `*sh*` matches words like `--short`, and the no-op record still forks git. Planned for v4.3.2.
- **`pre-commit-test.sh`** judges only the first commit segment of a command that holds several in the same repository.
- **Linux:** 10 `test-hooks.sh` assertions and 9 server tests fail on Linux on BOTH v4.3.0 and v4.3.1. They are pre-existing portability gaps (ruling L-1), on the backlog; the release gate is the local Windows run.

Sync:
- **S1:** a second finalize in the same sync replaces the list; an older server reports `pending_once_notes` as an unknown key.
- **S-8 (S8-3, parked):** a template file identical to the untracked on-disk file is still refused rather than registered; `files_created` is never non-zero under manifest v2; the tag-fallback warning is untested.

Counts, never carried forward:
- **Consistency:** **439** PASS lines, one full `bash scripts/verify-template-consistency.sh` run on the branch tree with this section in place, result ALL CHECKS PASSED (v4.3.0: 450). Measured on Linux, where the v4.3.0 tag is not present locally, so check 38 and check 42 arm 2 skip, and the bootstrap fixtures skip 21 assertions. Final Windows run at 5d3d789: **451** PASS lines, ALL CHECKS PASSED; bootstrap fixtures (check 27) 86 passed, 0 failed, 0 skipped.
- **Hook suite** via the parser matrix at 5d3d789 (Windows, PASSED, 20,186 s): node 2606/0/0 (2606 assertions, skip 0 exact), python3 2411/0/182 (2593, band ~178 ±20), jq 2368/0/225 (2593, band ~221 ±20). Gate timings: `hooks/run-gate.sh` exit 0 in 5,652 s (94 min), `test-hooks.sh` 2606 passed, 0 failed, 0 skipped.
- **Server suite** at 5d3d789 on Windows: 496 passed, 0 failed (153.57 s).
- **Live G1 check** on a scratch consumer (`**Test**` = `sleep 720`, `**Test timeout**` = 660): refused after 671 s by the hook's own record (673 s wall clock, Windows 11), exit 2, `"rc":"timeout"` present, no `sleep 720` survivor.
- **Hooks:** 17 scripts under `hooks/` (unchanged), 12 mirrored.
- **Context tables** (`wc -c` at this release's tip, general): harness-injected 17,863 B (unchanged), end of bootstrap 22,991 B (v4.3.0: 22,572); per-variant figures are in `docs/architecture.md`.

### Downstream migration
0. Reconnect `template-sync-tools` (`/mcp`) so the server code change loads, then restart the session, because the new `overwrite_existing` parameter and the stricter argument checks live in the server. No dependency changed (`server/pyproject.toml` is untouched), so no reinstall is needed.
1. Run `/sync-template`. It brings the changed hooks, `hooks/lib/json.sh`, `hooks/lib/git-cmd.sh` and the `"timeout": 3360` registration. Apply the two lib files together: the new `git-cmd.sh` calls `json_payload` from the new `json.sh`, and without it every gated Bash call is refused. `**Test timeout**` is opt-in and reaches a consumer only as a commented example; `PROJECT_CONTEXT.md` is once-class, so finalize lists it in `pending_once_notes` and you adopt it by hand. A consumer whose per-commit Test or Gate-only run exceeds 540 s is now refused at commit time: shorten the Test, move the suite to Gate / Gate extra, or set `**Test timeout**` (max 3300).
2. Copy the changed mirrors to `~/.claude/hooks/` (`pre-commit-test.sh`, `run-gate.sh`, `gate-before-merge.sh`, `no-push-main.sh`, `lib/git-cmd.sh`, `lib/json.sh`), `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/`, and `user-level-reference/skills/contribute-upstream/SKILL.md` to `~/.claude/skills/contribute-upstream/`. No user-level settings entry changes.
3. Run `bash scripts/verify-user-level-drift.sh` and confirm 0 drift.
4. Restart sessions so the new skill body loads.
5. Habits that now refuse: `cd X; git commit`, `cd X && cmd1; git commit`, `cd $VAR && git commit`, and any gated command with a directory change that is not one leading `cd <absolute dir> &&`. Use `git -C <dir> commit`, or a single leading `cd <absolute dir> &&`. Helper scripts typed inline with a leading `cd … ||` and more commands also trip `deny-hang-shapes` (yutraffic); put them in a script file.
6. The sync-template skill now stops on a new-template file that already exists on disk and asks you to keep it, adopt the template, or merge. `template_apply_file` takes a new `overwrite_existing` parameter (default false); pass `true` only after the user chose to adopt the template version or merge.
7. model-floor check: probe with a model-less `Plan` spawn, which is environment-independent. With `CLAUDE_CODE_SUBAGENT_MODEL` set, a general-purpose probe correctly shows no floor (penumbra, yutraffic).
8. GitHub repositories: add a ruleset that requires a pull request into main (this toolkit repo now has one). A native git pre-push hook is planned for v4.3.2.

## v4.3.0 — 2026-10-01

Agent time sinks: a release that removes three measured kinds of wasted agent time without adding a rule an agent has to remember. A commit whose changes cannot affect the tests can skip the test run (`**Test paths**`); the merge gate can reuse the commit hook's passing test run for the same content instead of repeating it (`**Gate extra**`); an agent at its tool-call budget can still save its work with a commit; two new advisory hooks refuse the command shapes that hang or stall an agent (`deny-hang-shapes`) and give a spawn that names no model the project's default instead of the orchestrator's (`model-floor`). Every new key is opt-in and every new refusal is advisory and fails open. The hooks count goes from 15 to 17.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are unchanged; its body changes only its version marker (v4.3.0); the hooks, settings entries and `PROJECT_CONTEXT.md` lines this release ships reach a consumer through the existing sync path.**

### Added
- **`**Test paths**` in `PROJECT_CONTEXT.md`, read by `hooks/pre-commit-test.sh` (opt-in).** A space-separated list of git pathspecs naming the code a test could exercise. When nothing staged, unstaged or untracked matches any of them, that commit's test run is skipped and no pass record the gate can reuse is written (a diagnostic `test-paths-skip` record is, without the test-command hash and environment fingerprint that reuse requires); the merge gate still runs in full. Two cases refuse to skip and run the tests with a WARN instead: a word starting with `:` (pathspec magic is not honoured, S-4), and a word that matches no tracked file (a typo would otherwise skip every commit, S-5). The skip applies only to a lone `git commit` (S-28): the tree the hook inspects is the tree before the command runs, so a command that chains anything (`&&`, `;`, `|`, `||`, a newline outside quotes), uses `-a`/`--all`/`-i`/`--include`/`-o`/`--only`, names a pathspec (after `--` or bare), or carries anything the hook cannot prove inert (`$`, a backtick, a redirect, a glob, an unknown option, an unterminated quote) runs the tests, with a one-line note. One message form is accepted as inert (S-33): Claude Code's standard `-m "$(cat <<'EOF'` ... `EOF` `)"` at the very end of the command, with a QUOTED delimiter (`'EOF'` or `"EOF"`, so the body is literal text), the terminator on a line of its own followed by `)"` and nothing but whitespace, and flags before `-m` that obey the rule above. Any other `$(...)` or backtick, an unquoted delimiter (its body is expanded), `<<-`, text after the closing `)"` and a second command still run the tests. Bash ends such a body at a line that merely STARTS with the delimiter followed by `)` and runs the rest of that line, so any body line that starts with the delimiter but is not exactly it also runs the tests (S-34). The templates carry a commented example only, so an unset key changes nothing.
- **`**Gate extra**` in `PROJECT_CONTEXT.md`, read by `hooks/run-gate.sh` (opt-in).** When `**Gate**` equals `**Test**` && `**Gate extra**` after normalisation (R-A), the gate reuses the commit hook's tree-keyed pass record and runs only the extra legs. Reuse needs all of: the same tree, the same test-command sha256, the same environment fingerprint, a passing `test` path in the record, and an age of at most 24 hours. Results are recorded per leg in the gate artifact (`reused_test`, `legs`). The extra legs must be stateless, and are checked before anything runs: a character allow-list (S-10), no assignments (S-11), and a first word taken from an allow-list of program names or a relative script path (S-12); legs run with stdin held on a separate descriptor (S-13). Anything else, including a `**Gate**` that does not equal `**Test**` && `**Gate extra**`, prints a WARN and the full Gate runs. This repository's root `PROJECT_CONTEXT.md` now declares `**Gate extra**`, so its own merge gate reuses the commit-time consistency run.
- **`hooks/agent-budget-warn.sh` lets a commit through at the budget threshold.** At a threshold crossing a `git commit` call passes with a warning and does not count against the budget, so an agent can save its work before it is stopped. Push, merge and every other call are still blocked at the threshold.
- **`hooks/deny-hang-shapes.sh` — new advisory PreToolUse Bash hook, fail-open, mirrored to user level.** It refuses, each with one line of advice, a heredoc written into a file; a sleep/until/while polling loop (including inside a `bash -c` or `sh -c` body, S-18; a `timeout`-bounded poll is still refused, S-17); and a leading `cd` followed by two or more commands (R-B). `cd <dir> && <one command>` stays allowed, and one pipeline or one compound command counts as one command (S-16). For the heredoc and polling-loop shapes, quoted text is not scanned, except the body of a shell `-c`; for the leading-`cd` shape, any quoted string counts as one word and a `-c` body is never opened. The refusal advice for a wait loop is: do not poll; run the command in the foreground (Bash timeout up to 600000 ms), or start it with `run_in_background` and wait for its completion notice, or use the Monitor tool to watch a condition — it never advises ending the turn, because a subagent that ends its turn to wait may not be re-invoked (S-29). The advice for a leading `cd` is: use absolute paths or `git -C <dir>`, or put the steps in a script file and run `bash <path>`; `env -C` is not advised, since the git gates judge the cwd repository, not the `-C` target (S-26). Registered in every template's `.claude/settings.json`, in this repository's `.claude/settings.json`, and in the user-level reference settings behind a file-exists guard and a project-copy step-aside (S-42), so a project that ships its own copy refuses once, not twice.
- **`hooks/model-floor.sh` — new advisory PreToolUse Agent hook, mirrored to user level.** A spawn with no explicit `model`, whose agent type has no model of its own, gets the project default through `updatedInput` — `**Subagent default model**` in `PROJECT_CONTEXT.md`, default `sonnet` — and never through a permission decision (S-19). Agents are resolved by their frontmatter `name:`, searched recursively, project then home (S-22). Unknown types without a file, `statusline-setup`, `claude-code-guide` and `fork` are left alone (S-20). The hook steps aside when `CLAUDE_CODE_SUBAGENT_MODEL` holds a real model (`haiku`, `sonnet`, `opus`, `fable` or a full `claude-*` id; `inherit`, empty or anything else counts as unset), but only where that variable applies (S-23, S-30): with `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` for every spawn, otherwise only for `general-purpose` and an untyped spawn — Plan, Explore, `claude` and a `model: inherit` agent keep the floor, because the variable does not reach them. It also steps aside while Jev routing is on (`<git common dir>/jev/config.json` with `"route": true`). The user-level registration steps aside when the project ships its own copy of the hook, so there is one emitter per spawn (S-24). The templates carry a commented example only, like the other two keys (S-27), so an unset key changes nothing and a consumer's own line is the first one the hook reads.
- **Consistency check 63 (with control 63c).** In each of the six variants' `PROJECT_CONTEXT.md`, no line may match the readers' own key pattern (S-35): `^(BOM)?[-*[:space:]]*\*\*<key>\*\*:` for `**Test paths**`, `**Gate extra**` (plus run-gate's own optional ` Command` suffix, `( Command)?`, so `- **Gate extra Command**: x` is flagged too, S-37) and `**Subagent default model**`, the same `GC_KEY_PRE` text that pre-commit-test.sh, run-gate.sh and model-floor.sh use; and each key must occur at least once (a documented, unset example). The readers ignore HTML comments, so a key line inside a multi-line `<!-- ... -->` block is live to them and fails the check; a one-line `<!-- - **Key**: ... -->` example does not match (`<!--` breaks the anchor) and stays allowed. Control 63c plants, in scratch copies (never in a real template), a plain key line for each key, a key line inside a multi-line comment for each key, and one inside an unclosed comment, and requires each to be flagged, while one-line commented examples (and text after a same-line `-->`) and the real template must not be.

### Changed
- **`AGENT_TEAM.md` (all six variants, byte-identical), model ownership line (C2).** The Model & Effort Policy no longer says "Never pass `model` in the Agent call — each agent file owns its own": typed agents own their `model`, and a type without one (general-purpose, built-ins) gets the project default from `hooks/model-floor.sh` unless the call passes one. The aliases-only line is shortened. The file goes 20,442 → 20,476 B, 4 B under the 20,480 B cap of check 35.
- **`templates/dotnet` and `templates/dotnet-maui` `csharp.md`:** one line cautioning that `dotnet format` given a forward-slash absolute path checks 0 files and exits 0 — a vacuous pass — so pass a relative path or none.
- **User-level `CLAUDE.md` (reference):** the script-file note now says to write the script with the Write tool, never a heredoc (which `deny-hang-shapes` refuses), and a new `## Sub-Agent Model Choice` section records the rule that every Agent spawn names its `model`, with the per-task choice (haiku, sonnet, opus, fable).
- **Consistency check 41's reader predicate** now anchors on the exact `**Gate**` / `**Test**` key (bare, or with the ` Command` tolerance), so the new `**Test paths**:` and `**Gate extra**:` readers are no longer swept in as false positives; the four known readers still match.
- **The script-body scan (`gc_script_body` in `hooks/lib/git-cmd.sh`, read by `pre-commit-test.sh`, `no-push-main.sh` and `gate-before-merge.sh`) — PowerShell `.ps1` scripts are now scanned; shell-script comment handling is unchanged (S-40, S-41).** A script named by `bash|sh|source|. <file>` keeps exactly the v4.1.2 handling: only whole-line `#` comments are stripped before the verb scan, nothing else (no change; a trailing `# git commit` and a quoted-heredoc body are still read, because a text strip inside a gate scan fails open). New: when any segment of a command runs `powershell` or `pwsh` (optionally `.exe`, any case), EVERY word of the whole command that ends in `.ps1` (any case) is treated as a script: bare words, quoted strings (a run of spaces inside a quoted path is preserved), and the pieces of a `-Command` string split on `;`, `&` and `|`, each cleaned of a leading `&` call operator, a `. ` dot-source or a `-File:` prefix. Each candidate that is an existing file (at most 16) has its first 16 KB scanned after stripping a UTF-8 BOM and whole-line `#` comments (`<# #>` blocks are kept, the conservative side). The shell backslash-continuation join is NOT applied to `.ps1` text (PowerShell continues on a backtick, and text after a trailing `\` is a separate line). That closes a fail-open: a `.ps1` that really ran `git commit`, `git push` or `git merge` skipped the Test, the push guard and the merge gate. A missing or unreadable `.ps1` adds no text, exactly as for a shell script. Known limits: a `.ps1` named only through a variable or an expression (`& $script`, `& (Join-Path ...)`) is not found; a quoted path that contains `;`, `&` or `|` is split; `git.exe push` and `"git" push` are not recognised as git verbs (true of typed commands and shell scripts since v4.1.2, unchanged). S-38 (fc8ed02) briefly stripped trailing comments and quoted-heredoc bodies; an opus review proved that fail-open (a verb after a multi-line quoted string containing `#`, a `cat > run.sh <<'EOF'` script later run, a `<<'` inside a quoted word), so S-40 removed it.

### Known limits
- **`**Gate extra**`:** the gate's command hash table and cached lookups are not part of the reuse key; an environment carrying `BASH_FUNC_*` functions or `BASH_ENV` can change a leg's behaviour without changing the fingerprint; with the test run reused, bytes piped into `run-gate.sh` reach the first extra leg; a closed stdin makes the leg runner's `exec 3<&0` fail, which fails closed (the full Gate runs); and a caller's own file descriptor 3 is shadowed by the runner.
- **Budget brake:** the counter is not locked, so two parallel calls can mis-count by one; a command that merely contains the text `git commit` (for example `echo git commit`) is treated as a commit.
- **`deny-hang-shapes`:** an unquoted `$(a && b)` after `cd` can be mis-counted (`( echo $(date); b )` is refused); a `#` comment containing `;` or `&&` is counted; some hang shapes are not detected — false negatives, by design for an advisory hook; a heredoc written into a file inside a multi-line `bash -c '...'` body is not detected; with no JSON parser available it allows silently.
- **Refused chain still costs a Test run:** a Bash call that `deny-hang-shapes` refuses, such as `cd <wt> && git add x && git commit`, still costs one Test run, because the two hooks run in parallel and the commit gate cannot know whether the other hook is registered.
- **`model-floor`:** node reorders integer-like keys in the rewritten input; the first `**Subagent default model**` line in `PROJECT_CONTEXT.md` wins; a `"route":` split across lines in the Jev config is not seen; the hook costs about 0.7 s per spawn; a nonexistent `cwd` falls back to it, so typed agents are not found there and built-ins get the floor; with duplicate `name:` values the first match wins; and `updatedInput` without a permission decision is verified against the documentation. Verified live on 2026-10-01: two headless `claude -p --model opus` sessions each spawned a model-less `Plan` agent. With model-floor registered (the v4.3.0 worktree), modelUsage showed `claude-opus-5-5` and `claude-sonnet-5-5`. Without it (the v4.2.0 checkout), it showed `claude-opus-5-5` only.

Counts, never carried forward: consistency **450** PASS lines, one full `bash scripts/verify-template-consistency.sh` run on the branch tree at the final-review fix that adds check 63 (S-27), result ALL CHECKS PASSED (+12 over v4.2.0's 438; this release adds check 63 with its control 63c, plus the check 41 predicate change above); hook suite, measured by the parser matrix (`scripts/test-hooks-parser-matrix.sh`) at commit 0efeb19: node `test-hooks.sh: 2116 passed, 0 failed, 0 skipped`, python3 `1925 passed, 0 failed, 178 skipped`, jq `1882 passed, 0 failed, 221 skipped`; server suite (`scripts/test-server.sh`) at 0efeb19: `475 passed, 0 failed`. The final commit adds fixture rows (S-42), so its count differs from these; the release gate re-ran the suite on the final commit, and that count is in the PR and the release notes. Hook scripts under `hooks/`: **17** (15 at v4.2.0), of which 12 are mirrored under `user-level-reference/hooks/` (10 at v4.2.0).

### Downstream migration
0. Restart the template-sync MCP server so it picks up `server/src/template_sync/VERSION` — a live process holds `4.2.0` in memory until then. There is no server-code change.
1. Run `/sync-template`. It brings the two new hooks, the changed `pre-commit-test.sh`, `run-gate.sh` and `agent-budget-warn.sh`, and the new `settings.json` registrations to a consumer. The three new `PROJECT_CONTEXT.md` keys are opt-in: the sync never rewrites an existing project's `PROJECT_CONTEXT.md`, so a consumer adds `**Test paths**`, `**Gate extra**` or `**Subagent default model**` by hand, from the commented examples in the templates, when it wants them. Until it does, `pre-commit-test.sh` and `run-gate.sh` behave as before, and `model-floor` applies its `sonnet` default.
2. Copy `user-level-reference/hooks/deny-hang-shapes.sh` and `model-floor.sh` to `~/.claude/hooks/`, and the changed mirrors `pre-commit-test.sh` and `run-gate.sh` alongside them. Copy `user-level-reference/CLAUDE.md` to `~/.claude/CLAUDE.md` and `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/SKILL.md` (its version marker moved). Add the two new `PreToolUse` entries (`Bash` for `deny-hang-shapes`, `Agent` for `model-floor`) to `~/.claude/settings.json` by copying each one's `command` VERBATIM from `user-level-reference/settings.json`, never retyping it — diff the live file against the reference first, since the live file carries machine-specific entries the reference does not. The verbatim text matters for `model-floor`: its command opens with the project-copy step-aside, `[ -f "${CLAUDE_PROJECT_DIR:-.}/hooks/model-floor.sh" ] && exit 0`, before it runs the user-level copy, and a bare `bash ~/.claude/hooks/model-floor.sh` in its place would emit `updatedInput` twice in every project that ships its own copy (S-24); the `deny-hang-shapes` command carries the same project-copy step-aside (S-42) plus its file-exists guard.
3. Run `bash scripts/verify-user-level-drift.sh` and confirm 0 drift. The drift probe excludes `settings.json` by design, so verify the two entries by hand: `grep -F 'deny-hang-shapes.sh' ~/.claude/settings.json` and `grep -F 'model-floor.sh' ~/.claude/settings.json` must each print a line, and `grep -F 'CLAUDE_PROJECT_DIR:-.}/hooks/model-floor.sh' ~/.claude/settings.json` must print the step-aside wrapper.
4. Restart the session so the new user-level `CLAUDE.md` and agent definitions load; then check `model-floor` by spawning a model-less `Plan` agent and checking which model it ran on (it should be the project default, `sonnet` unless `**Subagent default model**` says otherwise). The mechanism was verified live on 2026-10-01 (see the `model-floor` known limits above).
5. Sessions used to `cd <repo> && cmd1; cmd2` will get one refusal per such call until they switch to `git -C <dir>` or a script file; the refusal message names the fix.

## v4.2.0 — 2026-09-28

PM-level reporting lands with no template, hook or server-code change: a switchable, default-on `pm-report` output style reports to the user the way a product manager reads — plain language, a timestamp, state-change-only updates, an optional backlog board — while the technical style stays one `/output-style default` away; an inline `UserPromptSubmit` hook (no script file) supplies the wall-clock time the style depends on; and a `backlog-board` skill gives a project an optional, version-pinned, database-backed board page. None of the six project templates change, so this release needs no `/sync-template` from any consumer.

**Floor reviewed: unchanged — the sync-template skill's sync and migration steps are unchanged; its body changes only its version marker (v4.2.0); v4.2.0 ships no template, hook or server-code change.**

### Added
- **Output style `pm-report`** (`user-level-reference/output-styles/pm-report.md`, 2,736 B) — plain-language, state-change reporting for a product-manager reader: a `[HH:MM]` timestamp on every reply to the user, no commit ids/paths/test counts/agent names unless asked, a post only on state change (Done · In progress · Testing live · Needs rework · Open · Waiting on you · Blocked), a goal-level backlog table once 2–3 items have changed state or on request, and a pointer back to the technical style via `/output-style default`. Frontmatter keeps `keep-coding-instructions: true` — its loss would silently drop Claude Code's built-in engineering instructions, so check 59 pins the exact line.
- **Inline `UserPromptSubmit` time hook** — `user-level-reference/settings.json` gains `"outputStyle": "pm-report"` and a `UserPromptSubmit` entry running `LC_ALL=C date '+Current local time: %H:%M (%Y-%m-%d %a)'` on every user message. Inline by design: no hook file means nothing to go missing, and consistency check 21 (which fails any `user-level-reference/hooks/` file lacking a root `hooks/` original) is not involved. `LC_ALL=C` keeps `%a` in English regardless of the machine's locale, confirmed by a hook-suite fixture that runs the command under both `LANG=C` and `LANG=de_DE.UTF-8` (3 assertions: the command is present in the reference settings, then one well-formed line and exit 0 under each of the two locales).
- **Skill `backlog-board`** (`user-level-reference/skills/backlog-board/SKILL.md` + `board.html`) — a generic, theme-aware board page (no external libraries beyond Google Fonts) backed by the artifact `db` capability: collection `backlog` (`{order, title, state, note}`), document `meta/latest` (`{headline, updated}`), the same seven state keys as the style. Created once per project that has a backlog, on the user's yes; updated by reading the current rows then one batched, version-pinned (`if_version`) write of the changed rows plus `meta/latest` — the page is never republished for a state change, since republishing does not touch the data and only churns versions.
- **Four new consistency checks (59–62; 61 has arms 61a/61b/61c) and one drift extension.** Check 59: `pm-report.md`'s frontmatter keeps `keep-coding-instructions: true`. Check 60: the reference `outputStyle` names a style file that exists under `user-level-reference/output-styles/`, matched by exact name once that file exists — the check builds its search pattern from the `outputStyle` *setting* and looks for it in the *file's* `name:` line, so a regex read (`grep -qx`) would let a typo'd setting like `pm.report` (the dot as a wildcard) satisfy a `name:` line spelled differently (e.g. `pm-report`, dash for dot) whenever a file happened to exist at that exact typo'd path; `grep -Fqx` treats the dot literally and closes that (confirmed both ways: the same typo with no matching file fails one arm earlier, on the file-exists check, never reaching the name comparison at all). Check 61: 61a asserts the seven state labels are the identical set in `pm-report.md` and `board.html` (kept whole as multi-word labels, not split on internal spaces); 61b asserts `SKILL.md` states the row-`order` / version-pinned-update / never-republish rules; 61c asserts `SKILL.md`'s `## States` table's key->label pairs equal `board.html`'s `STATES` object's key->label pairs, exactly seven on each side -- a key typo in either file would otherwise pass 61a (which reads labels only) while silently breaking the pairing. Check 62: the reference `settings.json`'s `UserPromptSubmit` array — extracted on its own, from the `"UserPromptSubmit"` key line to that array's own closing `]` or `],` at the key's own indentation, never the whole file — contains the exact command this release ships; reaching a sibling key at that same indentation before either terminator shape fails the check closed rather than reading past it. Four review rounds shaped this check (Task 5, R-10 and two fix rounds after it): the first cut checked for the key and the command literal independently over the whole file, which read a false PASS when the exact command sat under an unrelated hook (e.g. `PreToolUse`) while `UserPromptSubmit` held something else. The second closed a narrower gap: checking only for an *empty* extract cannot catch a missing terminator, since the key's own line is always printed — the extractor fails on its own exit code when no terminator is found, instead of silently grepping whatever followed to end-of-file. The third recognised that a `hooks.*` array closes with a bare `]` only when it is the LAST key under `hooks` — every other array (`PreToolUse`, `PostToolUse` in this same file) closes with a trailing comma, `],` — so a `UserPromptSubmit` array that is not last would overrun into the NEXT sibling array and stop at ITS bracket, reading that sibling's command as its own; both terminator shapes are now accepted. The fourth closed the residual case that survived the third: a MISINDENTED `UserPromptSubmit` terminator (matching neither shape at the expected indentation) could still be followed by a same-indentation sibling key line — the walk would pass right over the broken terminator and read the sibling's command anyway. The extractor now also stops, failing closed, the moment it sees any line at `UserPromptSubmit`'s own indentation that opens a new key, terminator or not — reproduced on two scratch fixtures (one per gap) before each fix, and confirmed still fail-closed on a genuinely missing terminator with no following sibling (the shape the reference file itself has today, `UserPromptSubmit` being its last key). `scripts/verify-user-level-drift.sh` now compares `output-styles/**` alongside `CLAUDE.md`, `hooks/**`, `skills/**` and `agents/**`. The sync-template skill's own `SYNC-TEMPLATE-SKILL-VERSION` marker moves to `v4.2.0` in this same commit, per v4.1.0's R-I ruling that the marker tracks `VERSION` at the release commit regardless of whether the skill's sync and migration logic itself changed — it did not this release; only the marker line moved, which is what the signed floor line above states. `server/src/template_sync/VERSION` (check 44: byte-identical to the root `VERSION`) moves to `4.2.0` in the same commit — a running template-sync MCP server process holds the old string in memory until restarted (step 0 of the migration below). An outside review of PR #171 hardened two of these checks further: check 59 now also requires exactly one `keep-coding-instructions:` line in the extracted frontmatter (a second, conflicting line would otherwise sit unnoticed beside the true one); check 62 now also counts `"command":` lines inside the extracted `UserPromptSubmit` block and refuses unless exactly one is present, so a second hook command placed beside the exact one no longer reads as a pass.
- **Context budget.** The style is injected into every session's system prompt at session start, so it counts as harness-injected: `README.md` (*The trim pass, measured*) and `docs/architecture.md` (*Context Budget*) gain a **v4.2.0** column and a new `user-level output style \`pm-report\`` row (2,736 B; `—` in every older column, since the file did not exist before this release), with the harness-injected and end-of-bootstrap subtotals recomputed as sums including it. No template file's own bytes moved this release — every `templates/*/CLAUDE.md`, `PROJECT_CONTEXT.md`, `.claude/rules/project.md` and `.claude/project-instructions.md` figure is identical to v4.1.2's, re-measured with `wc -c`, not carried forward.

### Fixed
- **`setup-project.ps1` wrote manifest entries in a per-process key order.** Every per-file entry was a plain PowerShell hashtable (`@{ ownership = …; hash = … }`), and PowerShell 7's randomized string hashing serialises such a table's keys in an order that can differ between two processes (measured: 1 flip in 8 fresh `pwsh` processes). A plain re-run could therefore rewrite byte-identical entries with `hash` and `ownership` swapped: harmless to a JSON reader, but churn in a consumer's committed manifest, and an intermittent red in the bootstrap fixture "ps1 rerun: every entry is unchanged" (check 27), which compares entries as JSON text — it passed this release's gate and failed the next two commits. All seven entry constructions, including the one that carries a previous manifest's entries forward on a re-run, are now `[ordered]`, `ownership` first; six consecutive `pwsh` runs against one target now write byte-identical manifests. Pre-existing, not introduced by v4.2.0.

Counts, never carried forward: consistency **438** PASS lines (full run at `0a98109`; +6 over v4.1.2's 432: checks 59, 60, 61a, 61b, 61c, 62); hook suite **1253** passed / 0 failed / 0 skipped and server suite **475**, measured by the release gate on `c474804`; the final gate on the merge tip is recorded on PR #171.

### Downstream migration
0. Restart the template-sync MCP server so it picks up `server/src/template_sync/VERSION` — a live process holds `4.1.2` in memory until then.
1. Copy `user-level-reference/output-styles/pm-report.md` to `~/.claude/output-styles/`, `user-level-reference/skills/backlog-board/` to `~/.claude/skills/backlog-board/`, and — because its version marker moved this release — `user-level-reference/skills/sync-template/SKILL.md` to `~/.claude/skills/sync-template/SKILL.md` (skipping it is exactly what `scripts/verify-user-level-drift.sh` would flag).
2. Add `"outputStyle": "pm-report"` and the `UserPromptSubmit` entry to `~/.claude/settings.json` — diff the live file against the reference first, since the live file carries machine-specific entries the reference does not.
3. The default applies to NEW sessions only; `/output-style default` switches a session back to the technical style at any time.
4. No `/sync-template` needed — no template changed this release.
   **Erratum (v4.3.1):** true only for a consumer already synced to v4.1.2 or later; a consumer on an earlier toolkit must run `/sync-template`.
5. Run `bash scripts/verify-user-level-drift.sh` and confirm 0 drift. The drift probe excludes `settings.json` by design, so verify the two new settings by hand: `grep -F '"outputStyle": "pm-report"' ~/.claude/settings.json` and `grep -F "LC_ALL=C date '+Current local time: %H:%M (%Y-%m-%d %a)'" ~/.claude/settings.json` must both print a line.

## v4.1.2 — 2026-09-24

**Corrected 2026-09-26 (post-release):** the process note, one fixture sentence and the known-issues line below originally misstated five facts, and the published `v4.1.2` annotated tag message separately overstated that the five task PRs (#161–#165) and the unplanned Task 7 PR (#168) were "gated before merge" — only the integration PR (#166) and the release PR (#167) carried a gate; the tag object is not moved. Corrected here against the branch history — see PR #170.

**Process note: branch `v4/1.2`; Tasks 1–5 dispatched from the spec tip `c450ac6` (Task 4 in PARALLEL with Task 1 from that same spec tip, on disjoint hunks of the files they share, with the integration census checking hunk disjointness via `git merge-tree`); no task carried a per-task gate — Tasks 1–5's confirmed tips were merged locally into `v4/1.2-int` and the FIRST gate of the release was the integration gate on `3001b17`; Task 7 (unplanned, added after the parser matrix's first run went red) dispatched from the merged tip `6f43dbd` and merged into this branch as `2c6db72`; Task 6 this release commit.** Task 1's own run was lost mid-flight: its red run at 01:18 read 1214 passed / 23 failed / 1237 assertions (the 23 are the new fixtures, red as designed), then the implementer neither committed nor reported for five hours — the controller committed the worktree's contents as-is (`9acb559`, "UNVERIFIED, preserved before the 07:30 reboot") so the work was not lost, and a fresh pass (`90881d5`) verified it against the brief, finding the production code correct in all seven apply-sites and all five mirrors byte-identical, but four verification-only defects (a trailing-newline byte the case-substitution idiom mis-tracked when its own pattern went empty; two fixtures that could not tell the fix from its absence; one stale-artifact read) that a code-plus-totals review would not have caught on its own — all four fixed in the same commit. `61cf487` closed a second platform gap the reviewer measured directly: GNU awk on Windows reads stdin in text mode and silently drops every carriage return before the join script ever sees a line, `-v BINMODE=3` fixes it, and mawk/BSD awk ignore the unknown variable so the change is a no-op elsewhere. The suite ran roughly three hours per full pass overnight with four implementers sharing one box; this release missed its first deadline and shipped at the second. Test counts, measured, never carried forward: consistency 423 → **432** (checks 57 and 58, the reshaped check 26b's new arms, and the new `PROJECT_CONTEXT.md` worktree-clause arm — the design doc's own 425–426 estimate undercounted); hook suite 1213 → **1250** assertions (Task 1's own fixtures plus the fix round, Task 4's `a13` rows including the continuity-shape assertion); server 468 → **475** (Task 2's new discriminator cases). Verify `LINES` stays 31, `INFO` stays 7 (§2 changes an arm's key, not the line set — check 58 reads `LINES = 31` and it is still true). Bootstrap fixtures 85 → **86 assertions** (measured at this tip: 81 passed, 0 failed, 5 skipped — the same 5 pre-existing gate-only skips as before). The parser matrix (`scripts/test-hooks-parser-matrix.sh`) ran twice. The first pass, on the integration tip before this release commit existed, came back RED: both restricted configurations failed the same six gate-extension fixtures, because `gate-before-merge.sh`'s tree+env TTL extension voids outright the instant any fingerprint contributor reads `absent` (by design, since v4.1.1 #15) and a host with no `node` on `PATH` reads `node=absent` unconditionally — the fixtures had been written assuming those six rows would see a grant, which no node-absent host can ever produce. Task 7 (`413dd38`) fixed the fixtures, not the hook: four of the six rows now assert the documented void (an exit naming `node=absent`) under a node-absent host instead of expecting a grant, and the two `pyvenv`/`dist` label sub-assertions skip by name instead (the restricted skip counts rise by exactly 2 apiece: python3-only 135 → **137**, jq-only 151 → **153**, per `matrix-6f43dbd.log`/`matrix-2c6db72.log` in the release ledger) — merged into this branch as `2c6db72`. Re-run after that fix, all three configurations PASSED: node — 1250 passed / 0 failed / 0 skipped (1250 assertions, matching the hook-suite figure above exactly, since every parser is present and nothing is guarded out); python3-only — 1100 / 0 / 137 (1237 assertions, the skip count in the range this repo's own gate treats as evidence the restriction actually applied); jq-only — 1084 / 0 / 153 (1237 assertions, likewise in band). A zero-skip restricted run would have been the red flag; these were not that.

**Floor reviewed: unchanged — the v4.1.0/v4.1.1 skill body's sync and migration steps remain correct against v4.1.2 templates (this release's changes are hooks-, check- and bootstrap-side, not manifest- or apply-shape-side).** The closest call, considered and named here: this release's OWN skill body ships a `cmd_len` prediction recipe that sources the CURRENT PROJECT's `hooks/lib/json.sh` and calls `cmd_join_continuations` — a function that exists only from this release's hooks onward. The skill body and a project's hooks update on independent cadences (the skill by propagation into `~/.claude`, the hooks by that project's own `/sync-template`), so a session running the v4.1.2 skill against a project still synced to v4.1.1 hooks sources a `json.sh` with no such function; unguarded, that reads as `command not found` folded into an empty capture and a silently misleading `pred=0`, not a loud failure. By the v4.1.1 criterion — the floor guards against a body that DAMAGES a consumer, not one that misreports a diagnostic — this is a misreport (the recipe is advisory, run by a person reading its output, never a gate), so it does not force a raise; `>=v4.1.0` survives. It is closed anyway, in this same commit, with a loud `command -v cmd_join_continuations` guard in the recipe itself, because a silent wrong number defeats the point of the recipe even where it does not defeat the gate. A second, narrower candidate considered: an *old* (v4.1.1-era) skill body's `cmd_len` recipe run against v4.1.2 hooks mis-predicts in both directions, not just one — over, by the lines this release's whole-line comment strip (`gc_script_body`) now drops before the hook ever sees them (the usual case: the old recipe still counts the shebang and comment lines the hook no longer appends, so it reads high on an ordinary probe script); under, by the extra bytes a non-ASCII line costs when the harness carries a UTF-8 locale and the old recipe is still counting characters rather than the new byte-vs-character ruler. Either direction is a misreport of a diagnostic figure a person reads, not a write path, so it does not change the judgement either.

### Fixed
- **One backslash-continuation join, applied once at the command origin, closes three measured fail-opens (#7 and its fail-closed twin).** `cmd_join_continuations` (new, `hooks/lib/json.sh`) deletes every backslash-newline pair whose run of preceding backslashes is odd — exactly what POSIX `sh` does before tokenising — with an optional CR before the LF and a raw-text fallback whenever the join fails or returns empty (an empty result must never be read as "nothing to join"; the untouched original text is always the floor, never allow-all). It runs on `GC_CMD` at the point the git-gate library first reads `tool_input.command` out of the payload — before `gc_protect_c_paths`, before `gc_augmented_cmd`'s walk, before either guard's fast-exit grep — so every downstream reader inherits joined text automatically instead of each caller having to remember to join. The same call is wired into `deny-secret-reads.sh` and into `enforce-delegation.sh`'s JS path (the node-parser branch gets its own join, not a second shell definition). Three measured fail-opens close: a `git add …` wrapped across a continuation line falsely denied by `run-gate.sh`'s own detector; `gh pr \<LF>merge` fast-exiting the merge gate's git-token pre-filter before the walk that would have caught it ever ran; `cat .e\<LF>nv` slipping past the secrets guard. On Windows, GNU awk opens stdin in text mode and translates CRLF to LF before the join script's `/\r$/` branch ever sees it, silently stripping CR from every line, not just continuation lines — `-v BINMODE=3` (`61cf487`) makes gawk read raw bytes so the existing branch works as documented; mawk and BSD awk never did the translation, so the flag is a no-op there. `awk` was chosen because it already sits in the minimum tool set every hook that sources `json.sh` requires — a dedicated file, or routing this hook through `git-cmd.sh` instead, would have added a new dependency to the one hook (`deny-secret-reads.sh`) that is user-level, machine-wide and fail-closed, where a single missed mirror blocks or silently disarms every Bash call on the machine; `cmd_join_continuations` lives in `hooks/lib/json.sh` for that reason and no other. A PowerShell-typed continuation is a separate, unmeasured question — PowerShell 5.1 folds a mid-token backtick continuation into one token before this code ever runs, so the backslash-only join is the floor that matters today; pwsh 7 is not measured.
- **Whole-line comments are stripped from a script's body before the verb scan, and the strip runs BEFORE the continuation join, not after (#8).** `gc_script_body` now drops any line whose first non-blank character is `#` (never "everything after a `#`" — `git push origin "${BR#refs/heads/}"` on a code line keeps its `#` and stays gated) before the 16 KB body reader hands the text on. The order is load-bearing: `sh` never continues a line inside a comment, so joining first and stripping second would merge `# note \<LF>git push origin main` into the comment and delete the push entirely; strip-then-join is the only order that cannot do that. The skill's own hook-probe rule gets a matching sentence: probing a hook by typing `bash hooks/<x>.sh < payload.json` directly in a session is refused by the git gates, which read the hook's own SOURCE (its comments name checkout/push verbs) as if it were the command — measured on two consumers' own hooks — so a probe belongs inside a script file with a clean leading run, and a repo's own tracked hook and suite scripts (`hooks/*.sh`, `scripts/test-hooks.sh`) get a named, auditable allowance in `gc_script_body`: their bodies are read for invocations, never for comments.
- **The filesystem case-fold in `deny-claude-md-writes.sh` now probes the filesystem directly instead of enumerating an OS name (#1).** The old branch matched `uname` against `MINGW*|MSYS*|CYGWIN*`, which folds case on Windows and never on macOS — wrong for APFS's default case-insensitive volume. The replacement probes `.git` at the resolved working-tree root (always present there — a directory in a main checkout, a file in a worktree, so there is no missing-target case to handle) and folds when `.GIT` also resolves; the same one mechanism now answers correctly on Windows, case-insensitive macOS/APFS and a case-insensitive Linux mount alike, with the `uname` branch deleted outright.
- **`cmd_len` is now recorded in bytes, not shell characters, and the skill's own prediction recipe calls the hook's real pipeline instead of re-deriving it (#3/#11 skill items).** `pre-commit-test.sh`'s diagnostic record now measures `$GC_CMD` with `wc -c` rather than `${#GC_CMD}`, so the figure no longer depends on the locale the harness happens to carry — under a UTF-8 locale the old character count read two bytes short per non-ASCII character such as `ö`. The skill's cmd_len recipe is rewritten to source `hooks/lib/json.sh` and `hooks/lib/git-cmd.sh` and call `cmd_join_continuations` then `gc_augmented_cmd` directly, byte-measuring the result with `wc -c` — never re-deriving the 16 KB cap, the comment strip or the continuation join by hand, three transforms that have each already moved once and would drift again on a copy.
- **The seed's harm-keyed arm (`project_md_seed_current`) now fires on the guidance SENTENCE, not the bare `PROJECT-CUSTOM` token anywhere in the file (#9).** The old substring test tripped on a consumer's own historical note about the retired region ("this used to live in … PROJECT-CUSTOM region") even after the live guidance line had already been repointed at `.claude/project-instructions.md` — a remedy with nothing left to fix, measured on a real consumer (panoscribe). `_guidance_line_names_region` now reads only the line beginning "Always-on project rules belong in" and fires solely on that line naming `PROJECT-CUSTOM`. A first cut checked only the FIRST such line and regressed on a consumer who half-applied the repair by pasting the new recommended wording as a note ABOVE a still-broken live guidance line below it — the note's clean first line silently cleared an arm that should have fired on the real line underneath. The fix checks ANY stem-bearing line, closing that gap while still leaving prose that never starts a line with the stem untouched.
- **The gate's environment fingerprint stops voiding every no-venv repo unconditionally.** `gc_gate_env`'s `pyvenv` contributor used to read `absent` whenever `server/.venv` was missing, so a repo running a system interpreter could never earn the tree+env 24-hour gate extension regardless of what else was true (measured on a real repo with system Python). `pyvenv` is now interpreter-PREFIX identity: unchanged `sha256(pyvenv.cfg)` when a venv exists (every already-issued venv-repo artifact stays valid, confirmed against the v4.1.1 tag's own aggregate), else `sys:<sha256 of the resolved interpreter's sys.prefix>` when one resolves, else `absent` only when no interpreter resolves at all. The void rule itself is unchanged — a present-but-broken venv still voids through `dist`/`py`, and the `absent` claim stays one-directional (`pyvenv=absent` implies `dist`/`py` also read `absent`; the reverse is never assumed). A fix round corrected the new `sys:` shape to hash `sys.prefix`'s bytes exactly: the first cut piped `print(sys.prefix)` into the hash, so the hashed string carried a trailing newline the spec's own wording never described, caught by a reviewer who computed the fixture's expectation independently and got a different hash; switched to `sys.stdout.write(sys.prefix)`, with capture and hashing now separate so an interpreter that resolves but prints nothing correctly falls back to `absent` instead of silently hashing an empty string. The continuity fixture that compares the old and new aggregates was itself found to be able to pass vacuously — on a host with no `sha256` backend, `gc_sha256` fails closed in both the old and the new library, both aggregates collapse to the same empty string, and an equality check over two empty strings is not a continuity check at all — so the fixture now asserts both sides match `^[0-9a-f]{64}$` before comparing them, failing by name when either side is empty or malformed.

### Added
- **The bootstrap worktree default moves outside the repository, anchored to the resolved toplevel (#13).** `setup-project.sh`/`.ps1` now compose `WORKTREE_BASE` as `<toplevel>/../.worktrees/<project name>` — `WORKTREE_BASE_PARENT="../.worktrees"` is the one authoritative literal, resolved against the target directory's own parent (`cd "$TARGET_DIR/.." && pwd -P`, guarded against an empty read) and normalised through `cygpath -m` on a Windows host, since a raw MSYS path (`/g/...`) is useless to a native consumer — Explorer, the `.ps1` bootstrapper, an agent's own tools — and `setup-project.ps1`'s own `[System.IO.Path]::GetFullPath` composition already produces the Win32 form natively; the `_wt_top` variable carries the resolved, normalised parent through the composition. Behaviour change, stated plainly: an explicit `--worktree-base ""` used to leave `{{WORKTREE_BASE}}` unresolved in the rendered file as an escape hatch; that hatch is gone — an empty override now composes the same default as no override at all, in both bootstrappers, because the fill-if-empty block runs first. Consistency check 26b is reshaped to match: the parent literal is checked against the `.ps1` and `docs/templates.md` after one named backslash-to-forward-slash normalisation, every variant gitignore must still ignore `.claude/worktrees/` unconditionally (the built-in `EnterWorktree` tool's fixed, unconfigurable location, independent of this default), and the "is the default itself ignored" arm is now keyed on where the COMPOSED, RESOLVED default actually lands relative to the repo, not on whether its literal happens to start with `../` — a repo nested such that `../<own-repo>/.wt` resolves back inside itself would have made the old lexical form lie in both directions. Every variant's `PROJECT_CONTEXT.md` gains one byte-identical clause on the worktree-base key: "convention only — read by nothing mechanical; Claude Code's own EnterWorktree always uses `<repo>/.claude/worktrees/` and cannot be redirected" — a new check 26b arm asserts it verbatim in all six.
- **Two new consistency checks close gaps the release itself would otherwise have reopened.** Check 57 asserts `CHANGELOG.md` sorts newest-first by comparing its first two `## v` headings — check 42's second arm already reads heading 2 as "the previous release" and check 56 already reads heading 1 as "this release" without either stating the ordering premise out loud; a silent reorder would have broken both readings at once, so this makes it one loud, named failure instead, with an empty-heading read failing by name rather than comparing two absent values as equal. Check 58 asserts the sync-template skill's documented `LINES = <n>` equals the count `verify.py`'s own `LINES` tuple actually holds — the doc was true when written and would otherwise drift silently the next time an entry is added or removed; a fix round hardened the counting awk itself to self-check its own one-entry-per-line assumption, flagging (rather than silently under-counting) a line that hand-collapses two tuple entries onto one.
- **The sync-template skill and `AGENT_TEAM.md` (all six variants, byte-identical) gain several small, independently-fixtured items from Task 5.** The hook-probe rule and the `gc_script_body` comment-allowance above get their matching skill sentence. `rc=$?` must now be captured on its own line before being printed — any `$(...)` inside the same `echo` runs during that argument's expansion and silently overwrites `$?` first, producing the exact `0 0 0` "enforcement is gone" reading from a hook that actually returned 2; two consumers hit this independently by reformatting the shipped snippet, which was immune only because it used a plain `[$PAYLOAD]`. The step-2b platform note is split into two sentences for two different mechanisms with two different symptoms, rather than folding the quieter one under the louder one's label: an unset shell variable under bash/MSYS resolves under the MSYS root and fails LOUDLY with a permission error (which can make `region.sh --scan` merely LOOK non-zero); a `/`-rooted path handed to a native Windows program resolves against the current drive and writes there SILENTLY — the more dangerous of the two, kept as its own sentence rather than implied by the first. A repair note is added for a defect every v4.1.1 sync of a real consumer hit at least once: `classes_and_hashes` can PASS with a hand-restored annotation on a once-class entry, and the repair does not trade one red state for another. `AGENT_TEAM.md` gains one paragraph on background-job liveness — a cleanup belongs in the spawning agent's own final turn or is handed to a NAMED successor explicitly; a successor that finds a resource already released says so rather than claiming the release; the agent that notices an orphaned process may itself be denied the kill, so detection and reporting (the pid, the command line) are load-bearing on their own, never an assumption that a stop signal ended anything. Landing this paragraph alongside the rest pushed `AGENT_TEAM.md` over its byte ratchet; a later commit brought it back under budget by cutting prose that restated a rule another section of the same file already states (Task Brief Upfront, the Tiered Sprint Model, Model & Effort Policy, Worktree Rules, Merge Protocol, Escalation Protocol — roughly a dozen sentence-level cuts, pointers left in their place) rather than raising the ratchet, which stays a release-owned decision. A separate, later fix restored three CRITICAL-section headings this same trim pass had over-tightened and instead cut one genuine duplicate (the Merge Protocol intro's restatement of a fact the CRITICAL section already states) — the two passes are different fixes, not one, and land at 20,442 bytes per variant, 38 bytes under the 20,480 cap. The reference user-level `CLAUDE.md` gains its own "Git Worktrees — declared location" section, naming the fixed, unconfigurable `EnterWorktree` location as the one documented exception.
- **A hardening item raised after this release's own skill body was reviewed against the release it ships in, closed in this same commit.** The `cmd_len` recipe above sources the CURRENT PROJECT's `hooks/lib/`, which updates only on that project's own `/sync-template`, independently of when the skill body itself propagates — so a session running this release's skill against a project still on v4.1.1 hooks would silently mis-measure. The recipe now refuses loudly (`command -v cmd_join_continuations` before use) instead of measuring wrong; see the signed floor line above for why this did not itself move the floor.

### Downstream migration
0. Install after the machine's next reboot, once every session is closed (the live `bash server/install.sh` venv launcher lock is why the deadline exists); restart the MCP server.
1. Run `/sync-template`. The hooks, the consistency-script checks and the skill changes above arrive at a consumer with the sync (project-scope hooks reach a consumer at its next `settings.json` apply, same as every prior release) — until then, the continuation join, the comment strip, the case-fold probe and the fingerprint widening are inert for that consumer, exactly as if this release had not shipped.
2. **No manifest migration this release** — `manifest_migration` is unchanged, and nothing here touches `template_migrate_manifest` or the manifest-v4 shape.
3. **`--worktree-base` behaviour change is bootstrap-only** — it affects a fresh `setup-project.sh`/`.ps1` run, never an existing project's `PROJECT_CONTEXT.md`, which the sync never rewrites.
4. The one-line `git add <path>` then `git commit` rule from prior releases is no longer strictly needed once this release's hooks land (a chained `git add … && git commit` is no longer the specific hazard it once was for a NEW file, since the gate hashes the working tree the same way either order), but following it stays harmless and is not being retracted here.
   **Erratum (v4.3.1):** wrong for a commit that adds NEW files — the gate hashes tracked files only, so a chained `git add <new file> && git commit` commits a tree the gate never hashed (#19, measured). Follow the sync-template skill, step 9: `git add` is its own tool call, before `git commit`, always.
5. No once-class seed changed this release (§ below) — no consumer's `.claude/rules/project.md` or `.claude/project-instructions.md` needs a repoint on this release's account alone.

**Nothing this release retires.** Every once-class seed (`templates/*/.claude/rules/project.md`, `templates/*/.claude/project-instructions.md`, `templates/*/.claude/agent-grants.json`) is byte-identical to its v4.1.1 copy, and `git diff --diff-filter=DR` between v4.1.1 and this tip shows no file deleted or renamed — a harm-keyed arm needs a release-task step to ask what the release itself retires, not a detector, and the answer for this release is nothing.

**Known issues, open, carried to v4.1.3:** the `.sh`/`.ps1` worktree-parent resolution still uses two different primitives (`pwd -P` vs `[System.IO.Path]::GetFullPath`) that are not asserted byte-for-byte equal beyond the fixture cases exercised here; the reference `user-level-reference/CLAUDE.md` needs review before any public release of this repository: its Windows-platform lines (e.g. "This machine runs Windows 11 with Git Bash as the shell") pre-date this release; the only lines this release actually added are the new "Git Worktrees — declared location" section, and that section is what carries the literal drive letter (`G:/git/.worktrees`); check 38's own previous-tag lookup, like check 42 arm 2's, still depends on an earlier `v*` tag carrying a `VERSION` file being fetched locally, and SKIPs rather than fails when it is not; and #18's "Merge Without Review" refusal discriminator remains unclaimed (still 1 observed / 3 not reproduced, wording unchanged from v4.1.1). Backlog `#21` (a canonical form for the region byte counts, v4.2), `#5` (`.ps1 -DbFilename` accept-and-warn) and `#6` (`region.sh --scan` not gitignore-aware) stay parked, as before.

## v4.1.1 — 2026-09-22

**Process note: branch `v4/1.1` (cut from `main` at `038f247`, the v4.1.0 tag); Tasks 1, 3 and 4 ran in parallel on disjoint files (server / consistency script / hooks), Task 2 followed Task 1 on the server, Task 5 (skill + docs) followed Task 2, Task 6 is this release commit.** Hook suite 1182 → 1213 assertions (Task 4; the implementer's own GREEN run was lost to a controller duplicate-run kill mid-task, so the confirming GREEN — 1213 passed / 0 failed — was measured by the controller directly from the implementer's worktree at `13e9052`, labelled as such). Server suite 441 → 457 (Task 1, across an initial pass plus a fix round) → 468 (Task 2, ten new test functions plus one new parametrize case). Consistency 420 → 422 (Task 3: check 55 plus check 42 arm 2's own counted PASS/FAIL/SKIP line — the design doc's own arithmetic was one short for missing the second of those) → **423** (this commit's check 56; the design doc's §9 total is corrected here to say so, with the reason). Verify `LINES` 30 → 31 (Task 2, `project_md_seed_differs`). Bootstrap fixtures unchanged at 85 assertions — no task touched `scripts/test-setup-project.sh` or its fixtures this release.

**Floor reviewed: unchanged — the v4.1.0 body's sync and migration steps remain correct against v4.1.1 templates (its changes are server- and check-side). Its known defects produce misread results, not damage: a probe that self-blocks (#1), a noop record read as the verdict (#7), a false "stale server" from `git rev-parse <tag>` (#16). The closest call is #19: the body's "a chained `git add && git commit` is fine" is false when the commit introduces new files, so a consumer following it can commit a tree its gate artifact never hashed — a gate-integrity misreport, not tree corruption; the floor guards against bodies that damage a consumer, not bodies that misreport, so it stays.**

### Fixed
- **`migrate_v3_to_v4` derives every carried-forward entry instead of reconstructing it — this release's silent enforcement-layer warning (#17 ×3 symptoms, #20).** The old loop held each v3 manifest entry and discarded it: (a) it re-rendered every template-owned entry from the checkout's CURRENT template and stored that hash for files it never wrote, so a v4.0.3-held consumer migrating against a v4.1.0+ checkout got `LOCAL_EDITED`/`template_changed: false` on exactly the files the release itself changed, with step 2's model-bump rule staying silent on the one release that changes the enforcement layer; (b) when the template no longer shipped a `deletedAcknowledged` file, the recompute resolved to nothing and stored `"hash": ""`, which `classes_and_hashes` then correctly FAILed with a remedy that could not fix it (measured on MM-Agent); (c) it rebuilt every `once` entry as a bare `{"ownership": "once"}`, silently dropping `reason` and any other consumer annotation, reported in no field (panoscribe). **The release's first principle, stated plainly: a migration transforms entries, it does not rebuild them.** Fix: for every entry the migration does not write, `entry["hash"]` now carries forward unchanged and annotations merge through the existing `carry_unknown_file_keys`; `CLAUDE.md` stays special-cased, since it IS written fresh. Grant agents are the only entries that need a new hash (the v3-stored hash is un-spliced; disk holds held-template + the tools edit): the fix renders the HELD template and splices the grants on it — and **this release's second principle, cannot-determine refuses**: if the held base is unavailable, the migration REFUSES for that grant agent (loud, recoverable, nothing written) rather than store an un-spliced baseline that would read as a silent, permanent `TEMPLATE_UPDATED` forever. The dry-run now asserts its own invariant beside the fix: for every entry it will not write, previewed hash must equal stored hash — measured FALSE on three real consumers before the fix (yutraffic's preview: `66f45cfd`/`048a7245`/`b0f03feb` diverging from its v4.0.3 disk), true by construction after, and a tripwire against any future baseline rewrite, on the consumer's own machine, before a write. A second review round closed two narrower gaps in the same fix: the `CLAUDE.md` branch had returned a bare `{"hash", "ownership"}` while every other branch merged annotations, silently dropping a consumer's `reason` on that one path — it now carries annotations the same as every other branch, only the hash is recomputed. And the two `once`-class SEED entries (`.claude/project-instructions.md`, `.claude/agent-grants.json`) get their own dedicated helper that carries any annotation forward but unconditionally PINS `"ownership": "once"` and drops any `hash` — a plain `setdefault` would have left a pre-existing entry that already read `"ownership": "template"` untouched, shipping a v4 manifest that treats one of those seed paths as template-owned with a stale hash, so the *next* sync would silently overwrite the consumer's own instructions or grants file: a lost ownership guarantee, strictly worse than the annotation-clobber bug the round was closing. Measured: server suite 441 → 452 (initial fix) → 457 (second round, five new tests, two of them the discriminators for the corrected seed-entry fix).
- **The grants detector now routes through the region split (#31).** It classified a whole agent diff as `mixed` whenever an agent carried a `tools:` addition together with region content, so `grants_plan` stayed empty and `.claude/agent-grants.json` was written `{}` — MM-Agent's 16 (Explore) + 22 (architect) project tool grants got no durable home, the exact risk grants exist to close. The detector now runs `_split_custom_region` on both sides first (the same split `region_status` already uses) and tests only the remaining, non-region diff for tools-only shape; the region split, not a second stripper. Fixture: MM-Agent's hand-derived grant plan reproduces exactly, and after writing the grants and re-applying `source="template"`, the agent reads IDENTICAL.
- **`project_md_seed_current` gains a harm-keyed third arm; the v4.1.0 CHANGELOG's own claim about it was false as shipped (#22).** The line keyed on two v4.0.1/v4.0.2 sentences only and never on the R-G reword, so it reported "seed is current" on every consumer whose once-class, unscoped, CLAUDE.md-priority `.claude/rules/project.md` still pointed every session at `PROJECT-CUSTOM`, a region this toolkit deleted from a file `deny-claude-md-writes.sh` now refuses to let anyone edit around — measured on four consumers; last release's "reads INFO older" line was wrong the day it shipped. Fix, and the release's fourth principle stated exactly: **mine differs and mine is harmful never share one line.** The harm-keyed question gets its own arm — header still names `PROJECT-CUSTOM` by name → INFO with a remedy to repoint the sentence at `.claude/project-instructions.md`; the differs-keyed question gets its own new line, `project_md_seed_differs` — reports whether the header still byte-matches the shipped seed as a FACT with NO remedy in three of its four shapes (not present; shipped seed unreadable; prefix holds, own rules appended after it) and a pointer-only remedy in the fourth (prefix fails, the consumer edited the seed text itself) — a consumer who deliberately edited a file they own is never told to discard the edit. `LINES` 30 → 31.
- **The command-prefix gap closes (#11) — the first non-hotfix item, and the silent one.** `gc_script_body` anchored on `$1` after `gc_segments`' quote-strip-and-split, so `command bash x.sh`, `env X=1 bash x.sh`, `exec bash x.sh` and `nohup bash x.sh` never reached the 16 KB body reader that scans a script for a gated verb, while the git-command detector's own token scan already caught the identical wrapper shapes ahead of a bare `git` invocation — the hole needed both a gated verb inside a script AND a wrapped invocation. Fix: the leading run of the segment is now SCANNED instead of anchored — skip `VAR=value`/bare-word tokens, stop at the first `bash|sh|source|.` token, stop at the first token that looks like an operand — deliberately not a `KNOWN_WRAPPERS` enumeration, which would miss `time`, `timeout`, `stdbuf`, `xargs -I{} bash` and whatever arrives next. **The reader moves in both directions, and both are named here, on the record.** Stronger: `/usr/bin/env bash`, `env -i bash`, `nice -n 10 bash`, `timeout -s KILL 5 bash`, and `command`/`env`/`exec`/`nohup` wrappers now resolve to the wrapped script and its body is read. Narrower: `"bash" probe.sh` (a quoted interpreter head) was read at v4.1.0 — under the old `$1`-anchor, `gc_segments` had already stripped its quotes before that check ran — and is NOT read at v4.1.1, since the new scan sees the opening quote on the very first token and stops before ever comparing it; an accepted regression, decided here, not inherited from a fixture label. Two pre-existing residuals, unchanged by this fix, documented rather than assumed closed: `find … -exec bash {} \;` / `xargs -I{} bash {}` reach the real `bash` token but resolve the path placeholder `{}` to a literal, nonexistent file (RESIDUAL, not a new hole); `bash "my script.sh"` (a quoted path containing a space) is RESIDUAL for a separate, pre-existing reason — `gc_segments` deletes quotes before word-splitting, so the extracted path is `my`, not `my script.sh`, unrelated to the quote-stop rule above.
- **`deny-claude-md-writes.sh` gains one path normaliser (#23) and a basename pre-filter (#24).** Measured bypasses, all exiting 0 with the write landing: the MSYS `/x/...` form (never folded to the drive-letter `x:/` root the payload's own `cwd` resolves to), `./CLAUDE.md`, `docs/../CLAUDE.md`, and `claude.md` on a case-insensitive filesystem; a relative path also resolved against the repo root rather than the payload's `cwd`, so `cwd=<root>/docs` + `CLAUDE.md` wrongly denied `docs/CLAUDE.md`, out of the hook's own stated scope. `dcm_norm` now resolves a relative path against `cwd`, folds an MSYS `/…` prefix via `cygpath -m` when available (confirmed to work on a nonexistent path — a pure lexical mount-table rewrite, so the normaliser still never needs the path to exist), falls back to a single-drive-letter fold on a `cygpath`-less host, and case-folds on Windows, applied to both sides of the comparison. A fix round corrected two measured defects in the first cut: an EMPTY read (no `file_path` key at all, or unparseable stdin) fell through the old case statement into an implicit allow — the exact "cannot-determine" case this hook exists to refuse — so an empty read now skips the pre-filter's shortcut and falls straight through to the full parser path, which fails closed exactly as before the pre-filter existed; and the `#23` fixtures' own `cwd` (built under system `mktemp -d`, resolving under Git Bash's own `/tmp` mount — a three-character segment the single-drive-letter fold never matched) went unfolded, so `cygpath -m` is now applied to any input starting with `/`, restricted to that shape so a RELATIVE input is never handed to `cygpath` before being joined against the payload's own `cwd` (`cygpath` on a relative path resolves against the hook PROCESS's own `cwd` — a different, wrong bug). `#24`: measured ~1256 ms per editing call before this change (four interpreter spawns ahead of the old path-mismatch exit, on every Edit/Write/MultiEdit/NotebookEdit); a basename pre-filter (`grep`+`sed`+`tr` only — a plain case-insensitive `*claude.md` suffix check, not a four-shape separator enumeration, which would have left a case-insensitive backslash form, `C:\proj\claude.md`, unmatched) now exits before any parser runs for a non-`CLAUDE.md` payload, measured ~368 ms after — about 3.4× faster on the same machine; `dirname`, needed unconditionally by the hook's own first line to locate `lib/json.sh`, joins the documented minimum PATH tool set beside `sh git sed grep head tr`. `#32` (notes, no code change): the hook is version-gated, so a consumer probing it before migrating to manifest v4 reads exit 0 as inert, not disabled; and the harness validates an Edit's `old_string` before `PreToolUse` runs, so an Edit whose `old_string` does not occur returns "String to replace not found" with no hook error at all — only an edit that would otherwise succeed exercises the hook.
- **The gate's environment fingerprint widens `dist` (#15).** `gc_gate_env` derived `pyvenv`/`dist`/`py` only from `<repo>/server/.venv`, so a consumer with system Python and no in-repo venv read all three `absent` and the fingerprint fell back to the node version alone (penumbra measured `pyvenv=absent|dist=absent|py=absent|node=v24.12.0` on a gate that ran 881 pytest assertions) — item 13's 24 h tree-plus-environment acceptance could not see a python-side dependency change on exactly the repos whose gate IS python. `dist` — the only contributor that actually moves on a dependency change — now widens to the site-packages of whatever interpreter the gate runs, never `py` alone (a bare version string would grant the extension while `dist` stayed `absent`, a regression wearing a fix). **Cannot-determine refuses, a second time this release: the check's own comment states the polarity so nobody "corrects" it — ANY contributor reading `absent` VOIDS the extension** (a sha-exact artifact only); a node-only consumer earns the extension back by adding contributors that do not read `absent`, never by `py` alone reading present.

### Added
- **`manifest_migration` replaces the frozen, v2-only `migration_required` as the honest migration signal (#14, #16).** `migration_required` answered ONLY the v2→v3 question, hard-coded `False` on the v3+ path — measured on both stale and current servers reading `false` beside `template_verify`'s own `status_clean FAIL MIGRATION_REQUIRED` in the same call (panoscribe's is the decisive pair, of five data points); `registered_tools` naming `template_migrate_manifest` is necessary but not sufficient, since v4.0.x servers already registered it. **Read `manifest_migration` — `{"from", "to", "required"}`, computed against the CURRENT template's manifest version — and ignore `migration_required`, which is frozen at its old v2→v3-only value for this one release so existing readers keep working, and is removed in v4.2; the two fields will show different answers on a v3-or-later manifest, and that is by design, not a bug.** Step 0's currency check is restated as the only one that matters: `server_commit` must equal the toolkit checkout's own `git rev-parse HEAD`, never `git rev-parse <tag>` — an annotated tag resolves to the TAG OBJECT, not the commit it points at; use `<tag>^{commit}`.
- **Case 2 now compares this consumer's own tracked paths, not the whole `ownership.json` universe (#9).** `derive_template_version`'s three callers passed `rules.tracked_paths`, which includes paths (`user-level-reference/**`) no consumer manifest actually holds, so a docs-only commit to one of them (#145) flipped every consumer to case 3 (`template_version` null, `untagged_template_tree`) until the next tag. The callers now pass a new `consumer_template_paths(manifest, rules)` — the template-side paths of THIS manifest's template-owned entries, resolved to repo-root git paths (a bare template-relative path would compare the toolkit repo's own root `CLAUDE.md` instead of `templates/<variant>/CLAUDE.md` — confirmed by the first, wrong implementation failing its own fixture) — so a commit touching only paths this consumer does not track keeps case 2 and the tag's version, while a consumer whose manifest DOES hold that path still reads case 3. Consequence, stated once and plainly: `template_version` is written at finalize time as a function of the consumer's own file set at that moment, so two consumers at the same template commit can legitimately record different values, and **a fleet roll-up that compares `template_version` across consumers is comparing values drawn from different universes, not one fact.**
- **Check 37 globs instead of enumerating, and new check 55 pins the declaration it enumerates from (#29).** Check 37 hard-coded the six `templates/<v>/CLAUDE.md` paths inline while check 26 iterated the declared `$VARIANTS`; an undeclared `templates/go/` escaped both while both reported green, and under manifest v4 every consumer bootstrapped on it would get the context-mode plugin's routing block re-appended forever (the sync discards it, the deny hook plus `claude_md_identical` forbid a consumer sentinel). Check 37 now globs `templates/*/CLAUDE.md CLAUDE.md`; new check 55 asserts the declared `$VARIANTS` list equals the set of `templates/*/` directories on disk, compared as SETS — the declaration at line 17 stays as a statement of intent this check verifies reality against, never reordered to satisfy the comparator. **#28 (a dedicated consumer-side context-mode verify line) is closed as unnecessary, not built, now that this lands:** `claude_md_identical` plus a sentinel check that can no longer miss an undeclared variant already give full coverage — a `CLAUDE.md` that diverges from the template, the plugin's routing block included, reads `LOCAL_EDITED`/`CONFLICT` before a dedicated line would add anything.
- **Check 42 gains a non-decreasing floor arm; the newest CHANGELOG section must sign its own judgement (#13).** Check 42 failed only when `requires_skill` read ABOVE this toolkit's own `VERSION`; a floor that stayed stale — too LOW — was invisible to it (measured at v4.1.0: everything but the floor moved, still 420 PASS / 0 FAIL). Arm 2 asserts `requires_skill` is non-decreasing since the previous release: the previous release's NAME comes from the CHANGELOG's own second `## v` heading (the gated commit's own statement, never `git describe --tags --abbrev=0`, which answers "nearest reachable tag" and moves with reachability); the comparand commit is `git rev-parse "v${version}^{commit}"`; the previous floor is read from THAT commit's own `templates/ownership.json`, never from its `Floor reviewed:` line, which is presence-checked and never parsed as data. An absent local tag SKIPs by name (fetch tags to enable the check) rather than failing closed — arm 2 is a DETECTION, and failing closed on a merely-unfetched tag would block the gate for no safety gain, the opposite polarity from #15's extension above, which is a PERMISSION and must fail closed on absent data; the release task's own step names `git fetch --tags` as its own call before the gate, so this SKIP never shows at the moment it matters. A declared-floor-equality arm (arm 3) was considered and NOT built — both releases' floors staying stale together is exactly the green case it would have been built to catch. Instead, **new check 56 asserts that the newest `## v` heading names THIS release's own `VERSION` (heading version equals `VERSION` line 1) and that section carries a signed `Floor reviewed:` line, in one counted PASS/FAIL line** — either extraction (VERSION, the heading) being empty fails outright, checked before the comparison, and the `ko` message names exactly which of the three conditions fired; the judgement itself is a compatibility call a person signs, this release above, not a value a check can derive. (The tie to `VERSION` was added in a fix round after the outside reviewer's read at `0e20e34` enumerated every `## v` heading read in the script — exactly three, none of which compared a heading to `VERSION` — and found that a release bumping `VERSION` without adding its own section would otherwise pass on the section still sitting from the release before it.)
- **The fifth principle this release states: a harm-keyed arm needs a release-task step, not a detector, to ask what the release itself retires.** Answered directly for this release (Task 6 report, step 2): diffing every seed file (`templates/*/.claude/rules/project.md`, `templates/*/.claude/project-instructions.md`) against v4.1.0 finds nothing retired — this release adds a harm-keyed arm and a fact line to `project_md_seed_current`/`project_md_seed_differs` but changes no seed byte.
- **The sync-template skill (marker → v4.1.1) closes five items PR #150's own body claimed but never shipped — the release's third principle, on the record, three separate times:** a claim about what a check does is written from the check, not the ruling that motivated it (the seed-check correction above — R-G's "reads INFO older" line was written from the ruling, not from `verify.py`, and was false as shipped); a PR body is a claim about a diff, written from `git show`, never from a brief or a report (#150's own body claimed the step-3 probe rewrite while that rewrite was still pending, unmerged); a review verdict carries a scope line (an unscoped `CONFIRMED` on Task 4 gated a merge without naming what it covered — corrected by the outside reviewer, who set the convention on themselves for every verdict after). The skill items: #1's step-3 probe rule now teaches the DATA-FILE shape explicitly — payload strings live in data files written with the file tool outside the repo, the script only pipes them and carries no gate verb, and assembling the verb from string fragments is named as evasion, not a loophole (measured `2 0 0` on two real consumers). #3's `cmd_len` check is corrected to `len(invocation) + 1 (gc_augmented_cmd's own separator newline) + len(body)`, with `body` read via `head -c 16384` rather than `wc -c` — `wc -c` counts a script's own trailing newline, which command substitution always strips before `gc_script_body` appends it, over-predicting `cmd_len` by exactly one on any newline-terminated script (measured directly against two probe-file shapes, one newline-terminated, one not — only the fixed recipe matches on both). #7's freshness check now filters to the `last-pass.*.json` glob explicitly, never "newest file in the gate dir" (a stale `last-precommit-noop.*.json` read newest 24 s after a real commit, on one consumer). #19 deletes "a chained `git add && git commit` is fine" — the gate hashes the working tree's TRACKED files via a temp index, so a commit introducing NEW files mismatches its own artifact (panoscribe measured three distinct trees across parent/artifact/commit) — `git add` in its own call, then commit, always. #25 generalises the `shutil.which` warning: a probe that execs by bare name measures whatever PATH resolved, and a UNIFORM result across arms that should differ is the tell that nothing really executed (WSL `bash` gave uniform false allows). §8a/9b baselines are restated as `23/0/1/7` and `24/0/0/7` (v4, two shapes) and `20/0/4/7` / `19/1/4/7` (v3 legacy / v3 window) — one INFO higher than the design doc's own `23/0/1/6`/`24/0/0/6`, written before `project_md_seed_differs` existed; the baselines hold from the server tip that carries it onward. `docs/template-sync.md:309`'s "same two reasons as" → "same two v3 reasons as" (#12), the one-word fix that inoculates the sentence against a reader assuming it covers the v4 reasons too.

### Changed
- **The backlog this release ships was mislabelled "v4.0.4 candidates" in v4.1.0's CHANGELOG.** It is corrected here: the next patch after v4.1.0 sits on 4.1, not 4.0, and shipped as v4.1.1, never as a post-tag commit on `main` (spec and plan lived on branch `v4/1.1` throughout).

### Downstream migration
0. Install after the machine's next reboot, once every session is closed (the live `bash server/install.sh` venv launcher lock is why the deadline exists); restart the MCP server and confirm `template_load_manifest` reports `server_commit` equal to `git -C <templateRepo> rev-parse HEAD` and `manifest_migration` in its response.
1. Run `/sync-template`. The hook, consistency-script and skill changes above arrive with the sync (project-scope hooks reach a consumer at its next `settings.json` apply, same as every prior release); the deny hook's normaliser and pre-filter, and the widened gate fingerprint, are inert until then.
2. **Already migrated under v4.1.0, before this fix? Repair, do not re-migrate** — `template_migrate_manifest` on an already-v4 manifest is an idempotent no-op and will not undo the old bug retroactively. Check `classes_and_hashes` for any `deletedAcknowledged` entry whose hash reads BLANKED (the old `""`-on-missing-template bug) and restore it by hand from `<backup_dir>/template-manifest.json.pre-migration`, the pre-migration copy the migration itself wrote (MM-Agent's own remediation); separately, check every carried-forward entry against that same pre-migration manifest for a dropped `reason` key and re-add any that vanished, by hand.
3. **The once-class seed needs a separate, manual repoint regardless of when you migrated** — this fix does not touch it, because it is `once`-class and no sync ever writes it: check `.claude/rules/project.md`'s header for either drift arm (the pre-v4.0.2 wording, or the newer wording that still names the retired `PROJECT-CUSTOM` marker) and hand-edit whichever is present.
4. A `"Merge Without Review"`-shaped refusal on the MCP merge tool has been observed in exactly one session and not reproduced in two others (tally 1/3) — no discriminator for when it fires is claimed here. If you hit it, the legitimate routes are the user's explicit approval, a `code-reviewer` pass first (prefer this one), or the user adding a permission rule themselves — never route around it via `gh`, which is gated by the identical mechanism (the session cwd's HEAD and the gate artifact, never a parsed command segment) and will not merge unreviewed work either.
5. The whole-region import delivers large content without loss through the ordinary sync path: MM-Agent's post-migration `.claude/project-instructions.md` measured 69,639 B — its region content plus the seed header, delivered whole via the file's own last-line `@` import, no truncation.
6. `docs/template-sync.md:309`'s corrected sentence and the context-surface tables' new v4.1.1 column (unchanged from v4.1.0 — no task this release touched a `CLAUDE.md`, `project.md`, `project-instructions.md` seed, the user-level `CLAUDE.md`, or a `PROJECT_CONTEXT.md`) need no consumer action.

**Known issues, open:** #5 `.ps1 -DbFilename` accept-and-warn; #6 `region.sh --scan` not gitignore-aware; #21 a canonical form for the three region byte counts (v4.2 — the delta is signed and content-dependent, a canonical form on both sides is a byte-semantics change out of proportion for a patch); #11's second half, a named auditable allowance for `bash scripts/test-hooks.sh` under this repo's own hooks (the prefix gap above closes the silent half only).

## v4.1.0 — 2026-09-20

**Process note: spec/plan PR #144 (amended by #146 from an open-brain consumer review), four task PRs (#147 Task 2, #148 Task 1, #149 Task 3, #150 Task 4), Task 5 the release commit.** Hook suite 1162 → 1182 assertions (Task 2); server suite 353 → 441 (Task 1, across the original six commits and two controller-directed fix rounds); consistency 411 → 420 (Task 3); bootstrap fixtures 85 assertions, 80 passed / 5 skipped (`scripts/test-setup-project.sh`, the 5 pre-existing gate-only rows). Rulings R-A through R-S in the plan's ledger; two corrected mid-implementation — R-K (`import_line_present`'s FAIL case, dropped then restored, reviewer Q1) and R-I (amended R-S: the skill marker and floor move with `VERSION` in the release commit, not with the skill body, Task 4).

### Added
- **Option B lands: `CLAUDE.md` becomes template-owned and byte-identical per variant; `.claude/project-instructions.md` (once-class, imported via the file's own last line, `@.claude/project-instructions.md`) carries what used to live in the PROJECT-CUSTOM region.** Five files, one ownership table (spec §1): `CLAUDE.md` (template — overwritten every sync; any consumer diff outside the import line is CONFLICT and the sync refuses to apply, never "keep mine"), `.claude/project-instructions.md` (once — project-owned, seeded empty at bootstrap), `.claude/agent-grants.json` (once — project-owned, seeded `{"schema":1,"grants":{}}`), `.claude/agents/*.md` (template — stored hash is now the SPLICED content, template + grants), `.claude/rules/project.md` (once, unchanged). The region stays live in the other 47 regioned files (6 `AGENT_TEAM.md` + 41 agents, v2.1.2) — retiring those is a v4.2 decision (R-H).
- The template tail (all six variants, `wc -c` measured): out = 192 B region block + 151 B lines 3–4 blockquote + 1 B blank line + 124 B old line-123 comment = 468 B; in = 320 B tail block + 132 B rewritten line 123 (keeps the `context-mode` sentinel check 37 pins, R-F) = 452 B; net **−16 B**. Task 3 additionally dropped `, `CLAUDE.md`` from the template's own Write-surface enumeration (line 32, one of R-L's deferred sites) for **−13 B** more, so every variant's measured net is **−29 B**: general 6143→6114, dotnet 6140→6111, dotnet-maui 6139→6110, rust-tauri 6141→6112, java 6135→6106, python 6139→6110 — 30–38 B headroom against `BUDGET_CLAUDE_MD` 6144.
- **Agent tool grants** (`.claude/agent-grants.json`, spliced by the server into the shipped agent's own `tools:` line — `template_content()` is now the ONE producer of spliced content, all ten call sites converge on it): a grant naming a token in `UNGRANTABLE_TOOLS` (a hand-written POLICY set, not a derived one, R-Q — every registered `template_*` sync tool, the four merge/PR tokens, and `Agent`; 15 members), or naming an agent with no `tools:` line to extend, is refused by name (`GrantRefused`/`GrantsError` → `{"error": ...}`, nothing written). R-Q also dropped a vacuous test that compared `UNGRANTABLE_TOOLS` against a second, independent hand-written copy of itself — it could only ever catch a typo in one of the two copies. R-E confirmed, measured 2026-09-19: every shipped agent ships exactly one one-line `tools:` allowlist, so the refusal is a real gate against a future regression, not dead code today.
- **`hooks/deny-claude-md-writes.sh`** (project scope only — registered in all six variants' `settings.json`, never mirrored to `user-level-reference/hooks/`, `HOOKS_NO_MIRROR`): denies `Edit`/`Write`/`MultiEdit`/`NotebookEdit` on a manifest-v4 consumer's `CLAUDE.md`; cannot-determine refuses (unparsable stdin, an unreadable manifest — exit 2); allows on v3, no-manifest, or any other path; survives `bypassPermissions`. **Non-goal, stated plainly:** the matcher covers editing tools only — a Bash write (`sed -i`, `>>`, a heredoc) bypasses it; this is a guardrail, not a boundary, and the next sync's `claude_md_identical` FAIL plus overwrite is the actual backstop.
- **Manifest v4** (`instructions_file`, `agent_grants` declaration keys; `requires_server ">=4.1.0"`) and the **v3 window**: detected against the CURRENT toolkit checkout's template, never the consumer's held commit (R-J) — a v4.0.x-era ("v3 legacy") consumer whose held template still carries the region reads exactly as it does today; a v4.1+-era ("v3 window") consumer whose template has lost the region gets exactly ONE fact, ONE FAIL: `CLAUDE.md` reports `MIGRATION_REQUIRED`, owned alone by `status_clean` with the migrate-first remedy (R-K) — the extra FAILs a naive per-line reading would produce are deliberately not emitted, since hand-editing around them (adding the `@` line by hand, hand-creating `project-instructions.md`) would corrupt the migration.
- **Six new `template_verify` lines** after `region_markers` (`LINES` 24 → 30): `manifest_version_supported` (**renamed** from `manifest_version_3`, R-A — a line that PASSED on 4 while still named "3" would lie; `measured` names the version found, `expected` "3 or 4"), `claude_md_identical`, `import_line_present` (v4-only — catches the case where the TEMPLATE loses the `@` line and a consumer syncing from a branch, fork or unreleased checkout matches it, so `claude_md_identical` alone would PASS while the import silently vanished; restored after an earlier ruling dropped it, R-K amended, reviewer Q1), `instructions_file_present`, `agent_grants_resolvable`, `agent_grants_names_known`, `agent_grants_extendable`. Three exact per-situation SKIP/FAIL/INFO sets (v4 / v3 legacy / v3 window) are in the skill's new §8a. `agent_grants_resolvable` has **three** SKIP reason shapes, not two: `"alias X: no census route"` (including its parenthesised variants — no registration, source dir missing, `templateRepo` unknown), `"alias X: census budget exhausted before it was reached"` (a per-call **30s total** census budget, `AGENT_GRANTS_CENSUS_BUDGET_S`, so one hanging/broken server cannot blind the rest of the line — the rest SKIP, never PASS), and — the only actionable one — the alias's own census route existing but FAILING (a broken venv, say), whose failure text replaces `"no census route"` in place. `region_markers` itself is **unchanged** for the 47 files that keep their region (R-H).
- Two bootstrap bugs, found and fixed by Task 3 while landing the template edits: **`--wrap-existing-claude-md`/`-WrapExistingClaudeMd` silently discarded a consumer's existing `CLAUDE.md` content** — it spliced into a `PROJECT-CUSTOM:BEGIN` marker that no longer exists in the rendered template, found nothing, and returned the template unchanged. Now overwrites `CLAUDE.md` with the plain rendered template and moves the pre-existing file's full content into the freshly-seeded `.claude/project-instructions.md` (guarded so a second wrap never re-migrates). **The sh-side generic write path's trailing-newline restoration only ever restored one newline**, silently collapsing the new seed's spec-required trailing blank line to one — fixed with a `trailing_newline_count()` helper that restores exactly as many newlines as the source has.

### Fixed
- `verify.py`'s `run()` was not defended against `compute_status_v3` returning `{"error": ...}` on a malformed `.claude/agent-grants.json` — every `status[...]` read site (eight, one per emitted line) now goes through a single `status_error` guard; a malformed grants file FAILs gracefully (naming "not valid JSON") instead of raising `KeyError` inside `template_verify`.
- The grant-token shape regex rejected every `mcp__MCP_DOCKER__...`-family token outright (`^mcp__[a-z0-9_-]+__[a-z0-9_]+$` never matches an uppercase alias) — widened to `^mcp__[A-Za-z0-9_-]+__[a-z0-9_]+$` (matching check 50's own `TOKEN_RE`), so the `UNGRANTABLE_TOOLS` refusal now fires by TOKEN membership for those three entries rather than by the shape check refusing first.

### Changed
- **R-S (amended R-I): the SKILL.md marker, `templates/ownership.json`'s `requires_skill` floor, and this toolkit's own `VERSION` can only move together, in the release commit.** The consistency script checks the marker and the floor against root `VERSION` (the marker check, check 42, check 44's server/root `VERSION` byte-identity, check 38's new-release-summary-line check), so a partial move leaves the tree unable to verify itself — measured: marker + floor moved alone → **418 PASS / 2 FAIL** (the marker check; check 42); both `VERSION` files moved alone, without the marker or floor (root line 1 bumped, line 2 left as the old summary, the server copy left untouched) → **417 PASS / 3 FAIL** (the marker check fires from this side too; check 38; check 44); the full move together → **420 PASS / 0 FAIL**. **The floor is guarded one way only.** `check 42` fails only when `requires_skill` is ABOVE this toolkit's `VERSION`; a floor that stayed stale (too LOW) is invisible to it — measured directly, with `VERSION` (both files) and the marker all moved to `4.1.0`/`v4.1.0` but `requires_skill` deliberately left at the old `>=v3.1.3`: still **420 PASS / 0 FAIL**, `check 42`'s own line reading `requires_skill '>=v3.1.3' is tag-shaped and <= v4.1.0`. Moving the floor with the marker and `VERSION` is a release-commit discipline, not something a check enforces both ways; a stronger check — non-decreasing since the previous release tag, and equal to the floor this release declares elsewhere — is v4.0.4 candidate #13, open.
- Test counts, measured: hooks 1162 → 1182 assertions; server 353 → 441; consistency 411 → 420 (four new checks: 51 tail block + last line, 52 no `PROJECT-CUSTOM` marker survives in any variant `CLAUDE.md`, 53 agent `tools:` shape [census + 4 flips], 54 seeds byte-identical across variants); bootstrap fixtures 85 assertions, 80 passed / 5 skipped.
- The plan file's ruling R-I and its Task 4 text (`docs/plans/2026-09-19-v4.1-implementation.md`) are corrected in this commit to say what actually happened: marker + floor + `VERSION` move together in the release commit, not with the skill body.
- **The context-surface tables in `README.md` and `docs/architecture.md` gain their v4.1.0 column** (root `CLAUDE.md` Invariants rule) — measured `wc -c` at this release, both subtotals, per-variant figures, each column's file set named beside it. **What moved, and why the totals GROW for the first time:** the `CLAUDE.md` tail block (Task 3's −29 B trim: −16 B swapping the region/blockquote for the tail block, −13 B dropping `CLAUDE.md` from the template's own Write-surface line) and `.claude/rules/project.md`'s R-G reword (+35 B, byte-identical across all six variants) are both smaller than the new always-imported `.claude/project-instructions.md` seed (823 B, a new row in the injected set — the byte count is the SEED's, a consumer's own content is added at bootstrap/migration and is theirs, never counted here). Net: general's harness-injected subtotal goes 12,303 → 13,132 B and its end-of-bootstrap subtotal 15,725 → 16,554 B, **+829 B either way**. `PROJECT_CONTEXT.md` is unchanged this release (3,422 B, general). The historical "Baseline" and "v3.1" column labels are now "Baseline (v1.3)" and "v3.1 (v3.1.0)" (v4.0.4 item #8).

### Downstream migration
0. Restart the MCP server; `template_load_manifest` must report `server_commit` equal to `git -C <templateRepo> rev-parse HEAD`, and `registered_tools` must include `template_migrate_manifest`. **User-level enforcement moves at release** (the skill floor and marker, once `user-level-reference/` is propagated to `~/.claude/`); **project hooks move at your sync** (`deny-claude-md-writes.sh` is project-scope only — it reaches a consumer's repo the next time `/sync-template` applies `settings.json`, not before).
1. A v2 consumer migrates TWICE: v2→v3, then v3→v4 (both dry-run first, the second following the existing v2→v3 pattern). The v3→v4 dry-run's `template_migrate_manifest` lists (a) the region body that moves into `.claude/project-instructions.md` (an EMPTY region, via `is_empty()`, migrates to a header-only seed), (b) LOCAL_EDITED agents whose diff is confined to `tools:` additions — these become a grants entry (only agents that ship a `tools:` line to begin with, R-D), (c) every other `CLAUDE.md` diff — REFUSED with the diff, nothing written; move the text into the region BEFORE migrating. `backup_dir` is required for a real run; the report lands under it, never in-repo.
2. While the manifest is v3, the server refuses to apply `CLAUDE.md` — sync everything else, migrate, then `CLAUDE.md` applies under v4.
3. Restart the session (session-start delivery) before trusting the new `.claude/project-instructions.md` content.
4. Fixture roles, for anyone reproducing this locally (measured 2026-09-19): open-brain is the EMPTY-region path (a 72 B seed body, header-only after migration, byte-identical `CLAUDE.md` afterwards); MM-Agent is the real-content proof (43,707 B of region content moved without loss). Both syncs are their own users' triggers, not automatic.
5. Expected `template_verify` lines, `post_commit` (30 lines total): v4 skips `{server_skew}` alone; v3 legacy and v3 window both skip `{server_skew, claude_md_identical, import_line_present, instructions_file_present}`, distinguished only by their reason strings and by whether `status_clean` FAILs (window: yes, alone; legacy: no). `pre_commit` adds `tree_clean` to every row's skips.
6. A consumer syncing from a `main` that carries docs-only commits past the release tag reads a case with an honest **null** `template_version` — expected, not a defect (v4.0.4 candidate #9, open); said here so nobody chases it as a bug.

**Known issues carried forward, not shipped in v4.1.0 (v4.0.4 candidates, open):** #5 `.ps1 -DbFilename` accept-and-warn; #6 `region.sh --scan` not gitignore-aware; #7 the #8-fixture's newer-noop file; #9 case-2 on tracked paths (see step 6 above); #11 the canonical `bash scripts/test-hooks.sh` refused under this repo's own hooks (ruling: the refusal stays — it is a real, reproducible self-reference gap — the prefix gap closes first, a named allowance later); #12 `docs/template-sync.md:309`'s one-word inoculation (`import_line_present`'s "same two reasons as `claude_md_identical`" → "same two **v3** reasons"), not applied this release since the file was not otherwise touched in Task 5; #13 the `requires_skill` floor check described above.

## v4.0.3 — 2026-09-19

**Process note: spec/plan PR #137, three task PRs (#138 Task 2, #139 Task 1, #140 Task 3), every commit reviewed by an outside session at its exact sha in a detached worktree, a full gate at every head.** Hook suite 1116 → 1162 assertions; server suite 349 → 353. Rulings R1–R5 in the ledger. Two login expiries interrupted the hooks implementer mid-task; it reconciled its worktree against a pre-commit snapshot each time and the reviewer verified every mirror byte-identical afterwards. Harness fact recorded for future briefs: the Bash tool backgrounds any call at 600 s, so a full hook-suite run always backgrounds — implementers poll the log with bounded loops instead of idling.

### Fixed
- **item 12** — `bash|sh|source|. <script>` arguments are read by the three guard hooks (first 16 KB, regular files only, depth 1; nested scripts and TOCTOU are documented residuals). `bash s.sh` with a `git commit` inside was ungated while `bash -c` was gated, and the user-level `CLAUDE.md` rule steered people into that shape; that sentence now says the hooks read the script. Rows in all three parsers.
- **item 13** — an expired gate artifact (past the 3600 s TTL) is accepted within the 24 h prune window when the tree AND an environment fingerprint match: `run-gate.sh` records `env` (sha256 over `pyvenv.cfg`, the sorted `*.dist-info` listing, the venv `python --version`, `node --version`) and `env_detail` (the labelled lines the hash is computed from — one computation, two renderings); `gate-before-merge.sh` names the differing contributor when it blocks. A review-gated sync no longer re-gates for an unchanged tree in an unchanged environment. Tree-only, env-less and over-window artifacts still block.
- **item 8** — `gc_gate_dir` refuses an unresolved target: first-line empty guard (an empty target succeeded for the wrong reason — `git -C ""` is the cwd); `--show-toplevel` is resolved FIRST and the git-version fallback runs only on a resolved top, so the literal `/.gate` at the MSYS root, the false "git < 2.31" warning and the leaked `fatal:` are gone — ordering, not a probe, is what fixes it. Callers skip their writes when the directory is unresolved; records carry `gate_dir`. The reappearing legacy no-op record itself traced to v4.0.1 F6 (the pre-sync hook on `main` between checkout and merge); the v4.0.2 migration wording stands.
- **item 10** — `template_verify`'s `classes_and_hashes` asserts entry shape plus a CLOSED status partition (`TEMPLATE_CLASS_STATUSES`; an unenumerated status fails the line by name); drift belongs to `status_clean` alone, so one accepted deviation no longer produces two FAIL lines. The redundant sum arm was dropped (it was camouflage for a `sorted()` crash on a `None` status, now fixed and pinned two-sided).
- **items 9/11** — both `project_md_seed_current` remedies say the consumer hand-edits the once-class file, name the sentence that changed, and tell a pre-v4.0.1 migrated consumer to move hunks out first.

### Added
- `pre-commit-test.sh` prunes its own records (`last-precommit.*`, `last-precommit-noop.*`) older than the derived 24 h window `GC_GATE_PRUNE_S` — one expression shared with `run-gate.sh`'s prune and item 13's window (item 4).
- Sync skill: an empty backup set (a) is the expected steady state for a v4.0.1+ consumer (item 7); the empty-string sha256 `e3b0c442…` is the tell that a path resolved to nothing (item 5); expected verify lines stated per mode.
- The consistency script's copy census covers `gc_gate_dir`, `GC_GATE_PRUNE_S`, `gc_sha256`, `gc_gate_env` (two standalone copies asserted equal).

### Changed
- CHANGELOG v4.0.2 step 5 names the enforcing-vs-inert pair for `require-skills-block.sh` (item 6); `CLAUDE.md`/docs record that four project-level hooks are deliberately unmirrored (item 2).
- **Moved to v4.1:** v4.0.2 item 3 (the region MCP seed line) — option B removes the region from the template `CLAUDE.md`; the guidance goes into the `.claude/project-instructions.md` seed (R1).

### Downstream migration
0. Restart the MCP server; `template_load_manifest` must report `server_commit` equal to `git -C <templateRepo> rev-parse HEAD`, and `registered_tools` must be present.
1. Run `/sync-template` with no arguments. Expect `template_updated` = `hooks/pre-commit-test.sh`, `hooks/gate-before-merge.sh`, `hooks/no-push-main.sh`, `hooks/run-gate.sh`, `hooks/lib/git-cmd.sh` and nothing else.
2. After applying, run the two consumer checks: (a) the enforcing-vs-inert pair for `require-skills-block.sh` — a `coder` spawn WITHOUT a `## Required Skills` block exits 2, WITH one exits 0; (b) the script-file row — `bash s.sh` where `s.sh` contains `git commit` runs your Test; a script without a git verb does not.
3. `project_md_seed_current`'s remedy now says what to hand-edit; act on it or scope the file with `paths:`.
4. A review-gated sync no longer re-gates when the tree and the environment are unchanged within 24 h; when it blocks, the message names the changed contributor (`pyvenv`, `dist`, `py`, `node`).
5. Expected `template_verify` lines: pre_commit `N PASS, 0 FAIL, 1 SKIP (tree_clean), M INFO` (`server_skew` may SKIP too); post_commit `N+1 PASS, 0 FAIL, 0 SKIP, M INFO`.

## v4.0.2 — 2026-09-18

**Process note: five task PRs (#130 Task 1, #131 Task 2, #132 Task 3, #133 Task 5, #134 Task 4) plus the spec/plan PR #129, every commit reviewed by an outside session at its exact sha in a detached worktree, a full gate run at every stacked head.** Hook suite 1107 → 1116 assertions (Task 4); server suite 318 → 349. Rulings R1–R11 in the ledger. One implementer stalled (Task 4) and one addendum implementer stalled the same way; both implementers' work was verified, the pre-fix defect reproduced RED by reversion, and the work committed by the controller with the disclosure named in the commit message.

### Fixed
- `template_verify` FAILed a correct sync for any consumer who acknowledged a kept `TEMPLATE_DELETED` file by hand, per `SKILL.md` step 6 — the server never implemented the `deletedAcknowledged` contract the skill promised (`grep deletedAcknowledged server/src` was empty). `deletedAcknowledged` (`list[str]`, sorted, deduplicated, LF-written) joins `KNOWN_TOP_LEVEL_V3`; `compute_status_v3` now reports a path whose template file is gone AND which is listed there under its own status, **`ACKNOWLEDGED_KEPT`** (summary counter `acknowledged_kept`, both template- and once-class; excluded from `deleted`); `template_finalize_sync` gains `acknowledged_deleted: list[str] = []`, merged into the key (union, sorted) and refusing BY NAME a path that is not currently `TEMPLATE_DELETED`/`ACKNOWLEDGED_KEPT`, or that also appears in `deleted_files`. `unknown_keys_empty` no longer names `deletedAcknowledged`; `classes_and_hashes`'s denominator now excludes acknowledged-kept entries (`identical + acknowledged_kept == template_class_count`), so the line PASSes on a correctly acknowledged sync instead of staying permanently red. The three tests that used `deletedAcknowledged` itself as the preserved-unknown-key exemplar now use the reserved **`x-consumer-note`** shape instead — a plausible feature name getting promoted to known cost this rewrite twice (`lastSynced*` in v4.0.1, `deletedAcknowledged` here), so the new exemplar is a shape reserved never to be promoted (item 15).
- A server process started before a release captured `SERVER_COMMIT`/`__version__` and its ten-tool registry at import, while `v3` and `verify` — and therefore `CAPABILITIES` — were imported LAZILY inside each tool body, so a pre-release server could advertise a capability (`template_verify`) its own registry never gained a matching tool for (v4.0.1 rollout, R29). `mcp.py` now imports `v3` and `verify` eagerly at the BOTTOM of the module — both do `from . import mcp as core` at module level, so a top-of-file placement would create an import cycle that only resolves today by accident — and the TEN lazy import sites inside tool bodies (eight `v3`-facing, two `verify`-facing, one of the ten inside `_cli_verify`) are deleted. New `v3.TOOL_CAPABILITIES = ("template_verify",)` names the dispatch-checkable subset of `CAPABILITIES`; `mcp._registered_tool_names()` reads the live FastMCP registry (`mcp._tool_manager.list_tools()` — the public `list_tools()` is a coroutine, unusable from this sync accessor called inside dict literals with no running-loop-safe `asyncio.run` available there; the choice is documented in the accessor's own docstring) and is now exposed as `registered_tools` on all FOUR `template_load_manifest` response shapes (manifest-None, errors, v3, legacy v2). A fresh-interpreter import witness (a bare `python -c` in a subprocess) pins that both modules are loaded and the registry holds ten names at that same moment; clause 2 of the capability test (`(CAPABILITIES − TOOL_CAPABILITIES) ∩ registered_tool_names == ∅`) fails red the moment a tool-shaped capability is added without a matching `TOOL_CAPABILITIES` entry (item 5).
- `hooks/post-edit-build.sh` matched `case "$raw" in ""|none)` without lowercasing first, so `**Post-edit build**: None` EXECUTED the literal command `None` instead of being treated as unset (`pre-commit-test.sh` already lowercased the equivalent field). The value is now lowercased before the `case`, mirrored in `user-level-reference/hooks/post-edit-build.sh` (item 2).
- `hooks/require-skills-block.sh` read `tool_input.subagent_type`; a payload in another shape yielded an empty value that fell through the `case` as "not a bound type", so a hook-contract change would have silently unbound every coder (fails open). The hook now guards on `tool_name` (only `Agent`/`Task`; anything else, including an agent-adjacent tool like `SendMessage`, exits 0 untouched) and treats `tool_input.prompt` — present on every real Agent call — as the shape witness: absent or empty exits 2, fail closed, naming the payload's keys at EVERY depth (labelled **"Keys present (any depth):"**, not "Top-level keys:", since the list comes from a whole-payload grep and the old label misdescribed it — review finding F1). The pre-v3.0.0 top-level `subagent_type` fallback, dead code once the shape witness exists, is deleted; the FLAT `mkspawn` rows (a shape this toolkit's own hook wrongly read before v3.0.0, never a real client payload) flip from exit 0 to exit 2, with the provenance recorded in the fixture (item 14).
- Four sync-skill contract corrections, each a live defect a consumer hit. Step 1b's worked example promised `template_commit`/`template_version` land as the TAG commit — since v4.0 finalize records `template_commit` as the checkout HEAD you synced from and `template_version` as the nearest tag whose tracked tree is identical, and the example now says so (item 6). Step 2b's two-method backup cross-check compared RESULTS only; one method died on an MSYS path handed to python, returned an empty set, and "both methods agree" printed on a crash — each method now asserts it RAN (exit code, non-empty input) before the comparison (item 9). Step 1 named no branch to sync on; a long-lived session branch carrying the current `CLAUDE.md` region now gets a paragraph saying to sync there, since "sync from clean main" inverts the intent on such a branch (item 18). Step 6b's open question on "keep mine" for a differing untracked hook is resolved: RENAME the project's version to a non-template name, repoint `settings.json`, then apply the template's file — hooks have no PROJECT-CUSTOM region and are template-owned under their template name, so there is no other way to keep one; the route is stated as CONSUMER-side only (item 1).
- `template_finalize_sync(new_files=…)` only ADDS; an already-tracked path updated outside `template_apply_file` kept its stale stored hash and read `LOCAL_EDITED` with an EMPTY `local_diff` — indistinguishable from a real local edit without reading the diff. `status_clean`'s FAIL detail now names each such path with its own remedy ("stale stored hash — pass it in `template_finalize_sync(applied_files=…)`"), and the finalize docstring plus `SKILL.md` step 7 each state the distinction in one sentence: `new_files` registers, `applied_files` refreshes (item 16).
- `tree_clean`'s remedy could not tell a consumer whether the named paths were the uncommitted sync itself or unrelated in-flight work; it now says to commit the sync (step 9) first, or commit/stash unrelated paths separately (item 17).
- The two RUN-GATE self-gate test rows snapshotted the WHOLE shared gate directory (`<common git dir>/gate/`, shared by every worktree since v4.0.1 item 17) and asserted it unchanged across a block of throwaway-repo rows — any concurrent worktree writing into that same directory (a peer's commit, another hook's noop probe) fired the assertion on a healthy run, measured 2/1107 within two days of shipping item 17. Replaced with two NAMED-file mtime+size stamps for the only two files a row could write if it wrongly resolved `REPO_TOP` to `$ROOT` — `last-pass.<HEAD-sha>.json` and `last-precommit.<HEAD^{tree}>.json` — so a real resolution bug still moves a stamp while a concurrent worktree's differently-named artifact cannot (R6).

### Added
- New read-only `template_verify` INFO lines: `legacy_gate_dir` (shape-independent — reads only `pp/".gate"`, no manifest/rules/status — and now runs at every early-return site in `verify.run`, not just the full success path; absent → "no legacy `.gate/` directory"; present → names which of the three known artifact files are still there, with a count of other entries left alone, since a `**Log location**` may legitimately point there) and `once_notes_changed` (one `"; "`-joined line even when more than one once-class file's template guidance comments changed, so `len(lines) == len(verify.LINES)` always holds; null case: "no once-class file has changed template notes").
- `project_md_scoped_consistent`: a scoped `.claude/rules/project.md` (a `paths:` frontmatter key) is exempt from `project_md_seed_current`'s sentence checks — the seed sentences are ABOUT being unscoped — but this new line catches the contradiction of a scoped file that still carries one of those sentences verbatim, naming it for deletion. `project_md_seed_current` itself gains the v4.0.2 "predates v4.0.2" arm: a header carrying neither the v4.0.1 stale sentence nor the new v4.0.2 "picked up at the next session start" sentence, and no `paths:` frontmatter, reads INFO with a replace-header remedy instead of falling through as current.
- `PROJECT_MD_SEED_BODY` (`v3.py`) and `templates/*/.claude/rules/project.md` ×6 gain one new sentence: a rules file created or edited mid-session is picked up at the NEXT session start, not the current one (measured at the subagent boundary — a rules file that only shows in a git-status snapshot is not delivered to a subagent spawned later in the same session). A new consistency check pins `.claude/rules/project.md` byte-identical across all six variants, matching the existing `AGENT_TEAM.md`/`settings.json`/`ops.md` checks.
- `setup-project.sh`/`.ps1`: `LOG_PATH` now defaults to `none` at bootstrap instead of leaving the literal `{{LOG_PATH}}` token; `templates/ownership.json`'s `optional_keys` gains a `none_meaning` ("no log directory declared") for BOTH spellings the six variants use — `Log location` and, on python/java, `Log Path` — no template key rename.
- The reserved `x-*` unknown-key shape: any top-level manifest key starting `x-` is consumer-owned, documented beside `KNOWN_TOP_LEVEL_V3` — never known, never dropped, never reported beyond `unknown_keys`; `unknown_keys_empty`'s remedy for a genuinely unknown key now reads "remove or rename the key (a key starting `x-` is consumer-owned and is never promoted; every other unknown key is preserved but read by nothing)".
- `scripts/test-hooks.sh` gains the item-8 parent-sha artifact row pair: on a Gate-only repo the commit-minted artifact is keyed on the PARENT sha, so `gate-before-merge.sh`'s tier-1 lookup never hits and its tier-2 newest-first tree scan is load-bearing — pinned positive (parent-sha artifact, HEAD's tree → merge allowed) and negative (parent-sha artifact, a foreign tree → blocked).
- New capabilities `deleted_acknowledged` and `registered_tools`, each with a behavioural witness in `test_template_sync_capabilities.py`'s `WITNESSES`; `EXPECTED` is the v4.0.1 set plus these two names.

### Changed
- `scripts/verify-consumers.sh` and `docs/template-sync.md`'s fleet section now document that any future "no stale sync branches" check must key on the REMOTE (`git ls-remote --heads`) or squash-tolerant semantics (`git cherry`, tree equality): after a squash merge, `git branch -d` refuses the local sync branch while the remote delete succeeds (item 10).
- `docs/template-sync.md`'s `template_verify` section documents that a consumer-side audit should assert `HEAD == manifest.template_commit` and `manifest.template_version == git describe --tags --abbrev=0 <template_commit>` (with item 6's identical-tree rule), never a hard-coded release literal — one consumer's audit hard-coded `v4.0.0` and went red on its first correct v4.0.1 sync (item 13).
- This CHANGELOG's own v4.0.1 downstream migration step 6 (delete the three legacy gate artifact files) now says to delete them AFTER `git pull --ff-only`, since the pre-sync hook re-writes `.gate/last-precommit-noop.json` once more between `git checkout main` and the pull (item 11).
- **Deferred:** item 3 (the PROJECT-CUSTOM region seed's new-project MCP-server comment line) → v4.0.3 — budget headroom 1–9 bytes and the single-placeholder region classifier: `BUDGET_CLAUDE_MD` headroom across the six variants is 1–9 bytes, too little for the ~190-byte line without a budget decision or a diet, and `region.sh`'s `is_empty()` plus the server's own classifier each recognise exactly one placeholder-comment shape as empty, so a second comment line would reclassify the shipped region as CONTENT.

### Downstream migration
0. Restart the MCP server, then confirm `template_load_manifest` reports `server_commit` equal to `git -C <templateRepo> rev-parse HEAD`; a 4.0.2 server also reports `registered_tools` — that list, not `capabilities`, says whether `template_verify` is callable.
1. Run `/sync-template` with no arguments.
2. If you acknowledged kept files by hand (`deletedAcknowledged`), `unknown_keys_empty` now PASSes and `classes_and_hashes` counts them as `acknowledged_kept`; new acknowledgements go through `template_finalize_sync(acknowledged_deleted=[...])`.
3. If `project_md_seed_current` says "predates v4.0.2", replace the header of `.claude/rules/project.md` with the v4.0.2 seed (or scope the file with `paths:`); a scoped file that still carries the unscoped seed sentences shows on `project_md_scoped_consistent`.
4. `legacy_gate_dir` names any of the three legacy artifact files still under `.gate/` — delete those by name after `git pull --ff-only`; leave everything else there.
5. Hooks: `require-skills-block.sh` now refuses an Agent payload with no `tool_input.prompt` (fail closed) and ignores non-Agent tools; `post-edit-build.sh` treats `None` like `none`. Apply both via the sync. After applying, run the enforcing-vs-inert pair: a `coder` spawn WITHOUT a `## Required Skills` block must exit 2 and WITH one exit 0 — probing only the new shape-witness arms yields 2s and proves nothing about the hook's purpose.
6. `scripts/verify-consumers.sh` is unchanged in interface.

## v4.0.1 — 2026-09-17

**Process note: nine task PRs, every fix re-reviewed by an outside session at its new sha, a fresh gate run at every stacked head and again at the integration tip.** Twelve review rounds (two on the spec/plan PR, ten across the nine task PRs) raised 39 individually numbered findings; rulings from those rounds are numbered continuously, R1 through R26. Item 24 (a version-floor check against `mcp-dev-servers`) was approved, then DROPPED after measurement: an editable install's dist-info freezes its reported version at install time, so a `>=0.4.0` floor reads UNSATISFIED on a correct machine, and 0.4.0 is in any case the release that REMOVED template-sync, making it the wrong floor in kind — check 50 (item 23) answers the real question, "do the tool names my agents declare exist?", without a version number at all.

### Fixed
- Four `$0`/`$1`/`$2`-style positional tokens in the sync skill's shell snippets (`:404-406`'s `probe()` function, three `region.sh` invocations, one quoted example) are textually substituted by the Skill tool whenever the skill is invoked with an argument, corrupting the snippets. Replaced with named variables (`HOOK_NAME`, `CMD`) and path-relative invocations; a "this skill takes no arguments" line added under the version marker. New consistency check 47 greps every skill body for `$[0-9]`/`${N}` (banned unconditionally — no skill has a legitimate reason to write one) and, separately, for `$ARGUMENTS` in a skill that does NOT declare `argument-hint` in its frontmatter (skills that do — `challenge`, `retro-review`, `sprint` — use `$ARGUMENTS` as designed, in prose, and are not flagged); two-sided via a planted-`$1` control (item 1).
- A key the consumer's own variant declares that is absent, held only under a deprecated spelling, or left as an unfilled `{{...}}` was not surfaced as one actionable list — `key_audit.missing_declared_keys` (`[{key, reason: absent|deprecated_spelling|unfilled, template_default}]`, capability `missing_declared_keys`) now collapses all three; `template_default` is always the consumer's own variant's value. An optional key that is simply absent is never duplicated here — it stays in `optional_absent` only (item 2).
- `template_get_diff(".gitignore")` errored with "Template file not found" — the template copy is named `gitignore` (dotless) and only `template_apply_file` resolved the mapping. `_template_file_path`/`_template_git_path` now share one `template_path_for()` mapping, used by `get_diff`, `apply` and the v2 status path alike; both `compute_status_v3` (the dispatch target for v3-manifest consumers) and the v2 status path now also report the new, additive `new_template_files_detail` (capability `new_template_files_detail`) alongside the unchanged `new_template_files` string list (item 3).
- Step 5 of the sync skill offered `template_apply_file(source="skip")` as the default for a present new file, which manifest v3 refuses outright for `once`-class files ("there is no keep-mine class") — the one action step 5 recommended was the one action that could not succeed. Step 5 now branches on ownership class: a present `once`-class file is registered directly via `template_finalize_sync(new_files=[...])` (zero bytes written, never `skip`), and an absent one is applied then registered the same way `template`-class files always were (item 4).
- `apply_file_v3` refuses `source="skip"` for EVERY ownership class under manifest v3, not just `once`-class — but the sync skill's **step 4 (Resolve Conflicts)** still offered "Keep mine" via `source="skip"` for an ordinary `template`-class conflict, and step 5's case-1 branch and step 6b's present-but-untracked-hook rule did the same. Step 4 and step 5 now offer only accept-template or splice (`source="provided"`) for a template-class file, with "keep mine" expressed as moving the content into the file's PROJECT-CUSTOM region (or hand-merging it); the server's refusal message is quoted once so a reader recognises it. Step 6b's rule is left annotated, not fixed — no known-working replacement call exists yet for a present-but-untracked hook under v3 (item 4 follow-up, step 3b).
- The two setup-DERIVED `PROJECT_CONTEXT.md` placeholders (`{{GATE_CHECKED_BRANCHES}}`, `{{POST_EDIT_BUILD}}`) had no answer for a manual bootstrap that skips `setup-project.{sh,ps1}` — both template lines now ship the literal `none` (with an HTML comment naming the placeholder) instead of an unfilled token; `setup-project.sh`'s `add_derived`/`.ps1`'s `Add-Derived` still override it (a dotnet bootstrap still gets the real `dotnet build` command on Post-edit build) via a new line-level rewrite (`set_derived_defaults` / `Set-DerivedDefaults`), since a plain token substitution has nothing left to match once the shipped default is not a `{{...}}` token (item 5).
- `region_bytes` disagreed with `region.sh --body | wc -c` and with the server's own prior `_region_body`-based count — three instruments, three numbers, none of them the raw span. There is now ONE definition (`region_bytes_raw`, capability `region_bytes_raw`): every byte from the BEGIN marker's closing `-->` up to the first byte of the LINE carrying the END marker, no stripping. `region.sh --bytes <path>` prints the same integer, including when the END marker is indented; on the shipped `templates/general/CLAUDE.md` seed both report `74` (item 6).
- `region.sh` was invoked via `bash "$(dirname "$0")/region.sh"`, which never worked in a skill body (`$0` there is the shell, not the file) — every consumer rewrote it by hand. Now invoked as `bash ~/.claude/skills/sync-template/region.sh` everywhere. The `--scan` rule is now outcome-shaped: an empty result reads as "no regions" ONLY when the command exits 0; any non-zero exit (127 missing, 126 not executable, or anything else) is a hard error naming the script and stops the sync, never a silent "no regions" (item 7).
- The v2-era `lastSynced`/`lastSyncedVersion`/`lastSyncedVersionOf` keys duplicated the server-written `template_version`/`template_commit` under manifest v3, so a client-derived copy could only drift. `template_migrate_manifest` and `template_finalize_sync` now drop all three unconditionally (`v3.SUPERSEDED_KEYS`, capability `superseded_keys`) and report what they dropped in `superseded_keys_dropped`; the sync skill's step 7b, which re-wrote the pair on every sync after finalize, is deleted (item 8, R32/R33).
- The sync skill did not warn that a path handed to a `template_*` write tool must be Win32 or repo-relative — an MSYS path (`/g/…`, as this session's own shell shows the project root) is taken literally and the server writes a stray `G:\g\…` tree instead of the real files. A clause now says so in steps 2b and 3; the server-side rejection of a leading `/<letter>/` on write is Task 5 (item 9).
- `template_apply_file`, `template_finalize_sync` and `template_migrate_manifest` resolved `project_path`/`backup_dir` with plain `pathlib.Path(...).resolve()`, which on Windows treats a leading `/` as rooted at the CURRENT drive rather than converting MSYS's drive-letter segment — an MSYS path (`/g/git/proj`) silently created a stray `<drive>:\<letter>\...` tree instead of refusing. All three now call `_reject_msys_path` first and write nothing when the path is MSYS-shaped (item 9, server half; the sync-skill clause is item 9 from Task 4).
- `gc_matches_subcommand` matched a bare `commit` VALUE after another verb (`git log --grep commit`) and ran the target repo's Test on a read-only command. `commit` is now matched only at git's subcommand position; the `merge`/`push` bare-operand posture is unchanged and pinned (item 10). Compound segments, quoted wrappers and backslash paths are pinned in test-hooks.sh.
- Check 46 no longer moves `server/.venv` to prove the no-venv arm: `scripts/test-server.sh` takes `TS_VENV_DIR`, and the check points it at an empty temp directory. A live MCP server holding the venv made every per-commit Test red on the live checkout (item 11).
- `template_finalize_sync` and `template_migrate_manifest` wrote `template-manifest.json` with no trailing newline; a prettier-checked consumer went red on every clean sync. Both writers now append exactly one `\n` (item 12).
- `setup-project.ps1`'s manifest writer (`ConvertTo-Json` under PowerShell 5.1) wrote `template-manifest.json` with CRLF line endings internally and NO trailing newline at all — `setup-project.sh`'s own writer was already correct; only the `.ps1` side carried the defect. Normalized to LF-only with exactly one trailing LF, matching the server's own finalize/migrate writers (item 12) and what `template_verify`'s `manifest_bytes` line (item 22) checks. Content is unchanged; only line endings and the trailing byte are affected (Task 9 pre-review round, item 12 class).
- `hooks/run-gate.sh`'s tree-hash comment (re-measured for this item) already documented the index-based (`add -u` on a copied temp index) guarantee correctly as of the v3.1 release — the "describes it in terms of `add -A` vs `-u`" defect this item named does not exist on this branch. No change made; recorded here rather than silently dropped (item 13′).
- Migration dumped out-of-region `CLAUDE.md` hunks into `.claude/rules/project.md`, an unscoped file this repo's own `zz-load-probe.md` shows loads at EVERY session start, not "delivered to nobody" as the shipped seed claimed. The hunks now go to `<backup_dir>/CLAUDE.md.out-of-region.diff` (reported as `project_md_record`), beside the existing `.pre-migration` copies; `project.md` is seeded with a header-only body that states the delivery fact correctly and points always-on rules at `CLAUDE.md`'s PROJECT-CUSTOM region instead (item 14).
- Documented, in the sync skill and `docs/template-sync.md`, that TWO gate artifacts exist with different shapes (`last-precommit.json`: `tree` only; `last-pass.json`: `sha` + `tree`) and that `tree` is the matching key while `sha` is advisory — when `last-pass.json` is minted by the Gate fallback during a commit, its `sha` is HEAD at hook time, i.e. the commit's PARENT, not the commit itself. `gate-before-merge.sh`'s success path now echoes which arm matched (`matched: tree` / `matched: sha`). Documented `gate_unverified` (verified in `v3.py`'s `collect_gate_refs` before writing anything): constant `true` on any Gate-declaring repo, for every call; nothing in the tool clears it, because the tool never runs the gate it is naming — not commit state, no clearing condition exists (item 15).
- The gate artifact was per-invoking-checkout (`<repo toplevel>/.gate/last-pass.json`), so a gate run in a linked worktree (a template sync's `hooks/run-gate.sh` invocation, or a worktree coder's own gate) was invisible to a merge attempted from a different checkout of the same repo — `gate-before-merge.sh` reported "No gate artifact found" against a genuinely green gate. `run-gate.sh` now writes `<common git dir>/gate/last-pass.<sha>.json` (`gc_gate_dir`, `hooks/lib/git-cmd.sh`; git ≥ 2.31, `--path-format=absolute --git-common-dir` — the SAME directory whether resolved from the main checkout or a linked worktree, falling back to the pre-4.0.1 per-worktree `.gate` on older git); the filename is sha-keyed, not fixed, since the directory is now shared and two worktrees gating concurrently must not clobber each other's artifact. `gate-before-merge.sh` looks up the exact sha first, then scans `last-pass.*.json` newest-first for a `tree` match (a pinned decision: a commit whose own sha was never gated is still blessed when another commit — a different worktree, a cherry-pick, a message-only rebase — gated the identical tree), then falls back to the legacy path with a deprecation `NOTE:` on stderr; the success echo now names which file matched. `run-gate.sh` writes atomically (`.tmp` + `mv`) and prunes artifacts older than 24h on every successful run. `pre-commit-test.sh`'s `last-precommit.json`/`last-precommit-noop.json` move the same way, keyed on the gated tree. `AGENT_TEAM.md` (×6) now scopes "developers own the merge" to feature work and states that a template sync is PO-performed end to end (sync, commit, gate, merge), since the `template_*` tools are in no subagent's `tools:` list and a worktree coder cannot `git -C` into the main checkout to reach the uncommitted sync changes (item 17).
- `key_audit.optional_absent` named which optional keys were absent but not what absence, or a literal `none`, actually does for each — `key_audit.optional_absent_detail` (`[{key, template_default, effect_when_absent, none_meaning}]`, capability `optional_absent_detail`, source: `templates/ownership.json`'s new `optional_keys` map) now states both per key; `docs/template-sync.md` documents the per-key table and the design rule that a new optional key states this deliberately when it is added. Measuring the CURRENT hook behaviour per key (not assumed) found `**Gate-checked branches**: none` and `**Post-edit build**: none` already read as "absent" (no change), and `**Test**: none` already falls through to the Gate — fixed in `hooks/pre-commit-test.sh` since **v3.0.3** (Task 8½), not by this release. Two `templates/*/PROJECT_CONTEXT.md` comment blocks ×6 that still claimed a literal `none` on `**Test**` "blocks every commit" were stale since v3.0.3 and are corrected (item 18).
- The sync skill's step 9 did not say the Gate-fallback-minted artifact expires (`gate-before-merge.sh`'s existing 60-minute/3600s TTL) or that the MCP merge tool has no `--delete-branch` — step 9 now names the TTL with its remedy (re-run `bash hooks/run-gate.sh`) and shows `git push origin --delete <branch>` as its own, separate tool call, quoting the git-guard's chained-form refusal verbatim (items 19, 20).
- `templates/general/PROJECT_CONTEXT.md`'s Branch-strategy sentence spelled the literal key string `` **Protected branches**: `` mid-sentence, ahead of the real key line — safe only as long as every reader stayed line-anchored. Reworded (×6 variants) to name the section without the bold key token; new consistency check 49 asserts no declared key string appears anywhere but at a line's own start, with a 49c control planted in the real defect's shape (a valid key line ALSO naming a second key mid-line) proving the check is not vacuous — the first, obvious version of check 49 was vacuous, measured against the unmodified tree (item 21).

### Added
- `template_verify(project_path, template_repo="", mode="post_commit"|"pre_commit")` — a new, read-only consumer consistency check (capability `template_verify`) that reports 21 lines (`{id, status: PASS|FAIL|SKIP|INFO, measured, expected, remedy}`) plus a `summary` ("N PASS, M FAIL, K SKIP, J INFO") and an overall `ok`. It verifies END STATE — it would have caught the superseded-keys pair, the missing manifest keys, the missing trailing newline and the `.gitignore` new-file residue, as they would have looked the moment a sync finished — and cannot catch a process defect that leaves no trace once the sync completes correctly (item 22). New CLI entry point: `mcp-template-sync-tools --verify <dir> [--template-repo <dir>] [--mode pre_commit|post_commit]`, exit 0 iff `ok`. New fleet script `scripts/verify-consumers.sh <dir>…` runs it (`mode=post_commit`) against a list of consumer checkouts and prints one summary line each; `unknown_keys_empty` FAILs, by design, on every consumer not yet synced on toolkit ≥ 4.0.1, and the remedy text says so. Wired into the sync skill (step 8, `mode="pre_commit"`, before the commit; step 9b, `mode="post_commit"`, right after it — any FAIL means the sync is not complete) and into `setup-project.sh`/`.ps1` as the last bootstrap step (a FAIL is reported, never fatal to the bootstrap). See `docs/template-sync.md`'s new `template_verify` section for the full line table.
- New consistency check 50 asserts every explicit `mcp__<alias>__<tool>` token — named in a `templates/**/agents/*.md` or `user-level-reference/agents/*.md` `tools:` line, OR in `templates/*/.claude/settings.json` / `user-level-reference/settings.json` (`permissions.allow`, a hook `matcher`, or `permissions.deny`; a wildcard grant like `mcp__<alias>__*` has no name to go stale, so it is not a token) — names a tool the alias's OWN mcp-dev-servers module actually exports, via two independent censuses run by new `scripts/lib/list-mcp-tools.py` (system `python`, never `server/.venv`): a static scan of the source tree and, for a registered alias, an import census (`asyncio.run(mcp.list_tools())`) in mcp-dev-servers' own venv. An `allow`/`matcher`/`tools:` entry naming a nonexistent tool is a dead grant or a disarmed gate hook — red, same as disagreement between the two censuses. A `deny` entry naming a nonexistent tool is ALSO red (unless the name is listed in `C50_SPECULATIVE_DENY`, an exception for a deliberately forward-looking deny — empty today): a stale deny fails OPEN, not closed — an upstream rename of the denied tool would silently make a deliberately blocked operation reachable again while a report-only treatment stayed green. **Check 50's first run found two stale git-tools deny entries** (`git_merge`, `git_push_tags` — never tools in mcp-dev-servers; `git_push` already covers tag pushes via its own `tags: bool` parameter) **and they are removed** from the deny list in all six `templates/*/.claude/settings.json` and in `user-level-reference/settings.json`; a stale deny is inert, not protective. Check 22 (v2.1.1, the pre-existing git-tools-deny-list assertion) is updated to the same 5-name list — its own prior comment ("denying a tool the server does not expose is a harmless no-op") is corrected for the same reason; a new header line pins that check 22's list is deliberately hard-coded (the specification of intent) while check 50 verifies the names are real, so the two are never merged into one derived check. An unregistered family alias (`git-tools`, `github-tools`, `dotnet-tools`, `ollama-tools`, `rust-tools`, `python-tools`) is an in-band SKIP for its import census (static census only), and the whole check is a single SKIP naming `MCP_DEV_SERVERS_DIR` when no mcp-dev-servers checkout can be found (env override or derived from a registered family alias's venv path in `~/.claude.json` — never a hardcoded path). Two-sided via 50c (arm A: a scratch copy of one server module with one ALLOW-side tool function renamed is flagged by the same static scanner and comparison the real check uses; arm B: the same for a renamed DENY-side target) and 50d (a scratch settings.json fixture asserts the allow/deny/matcher split, and the wildcard exclusion, are real) (item 23; item 24, a version-floor alternative, was dropped as measured-unworkable — see the Process note above and the design spec).

### Removed
- `CLAUDE.local.md` is retired from all six template variants (item 16): no variant ships it any more (new consistency check 48, two-sided via 48c), `setup-project.{sh,ps1}` no longer copy it, and check 35's byte budget drops it (18/18 rows → 12/12, derived from the loop rather than hard-coded).

### Downstream migration
0. **Restart your MCP server first**, then confirm `template_load_manifest` reports `server_commit` equal to `git -C <templateRepo> rev-parse HEAD` (`6043ff7` for v4.0.1). A server started before the release captured its identity (`server_version`, `server_commit`) at import while loading the newer modules lazily from the current tree — it advertises v4.0.1 capabilities under a `4.0.0` / `3ed8a16` identity. Compare `server_commit`, never `server_version`, and never the capability list either. Three things answer three different questions: `server_commit` says what this server IS (pinned at import); the registered TOOL LIST says what it can DISPATCH (also fixed at import — a pre-release server advertises `template_verify` in `capabilities` while its registry holds nine tools without it, so a call fails at dispatch, not at the check); `capabilities` says what the lazily LOADED modules support (they follow the current tree and overstate both). A capability is not a promise of dispatch. A restart alone does not make a server current, it pins whatever the checkout held at that instant, so the comparison is the half that decides. Cheap probe: `template_load_manifest` on any directory without a manifest returns `valid: false` and still reports `server_version`, `server_commit`, `server_source` and `capabilities`. This is the sync skill's own step-1 skew condition and its remedy.
1. Run `/sync-template` once with **no arguments** — the Skill tool substitutes `$0`-`$9`/`$ARGUMENTS` textually across the whole body, and any argument corrupts the skill's shell snippets.
2. Expect `superseded_keys_dropped` in the sync's output (the legacy `lastSynced`/`lastSyncedVersion`/`lastSyncedVersionOf` keys are dropped) and a `template-manifest.json` that now ends with exactly one trailing newline.
3. If your project was bootstrapped with `setup-project.ps1` before this release, `template_verify`'s `manifest_bytes` line FAILs once on your first v4.0.1 verify (the old `.ps1` writer left the manifest CRLF and with no trailing newline) — the same `/sync-template` run self-heals it, since `template_finalize_sync` rewrites the manifest LF-only with one trailing newline.
4. Replace the header of `.claude/rules/project.md` with the v4.0.1 seed (or simply add a `paths:` block) — the old seed's "delivered to nobody" claim is false (this repo's own `zz-load-probe.md` shows an unscoped rules file loads at every session start); `template_verify` reports the stale sentence as an INFO line with this remedy until you do.
5. `CLAUDE.local.md` is no longer offered by the template; your existing copy stays and is never touched by a sync. A project bootstrapped fresh under v4.0.1 or later never receives the always-on MCP/session-start guidance that used to ship inline in `CLAUDE.local.md` (registered-server list, git/GitHub MCP-only requirement, Open Brain session-start mandate, trust/verification, failure handling) — `CLAUDE.md`'s PROJECT-CUSTOM region is the place for that content now.
6. Gate artifacts now live at `<common git dir>/gate/last-pass.<sha>.json` (shared by every worktree, inside `.git`) instead of `<repo toplevel>/.gate/last-pass.json`. Remove only the three old artifact FILES by name — `.gate/last-pass.json`, `.gate/last-precommit.json`, `.gate/last-precommit-noop.json` — **never the `.gate/` directory itself**: `setup-project.sh` leaves `**Log Path**` without a default, and a project that pointed it at `.gate/` keeps untracked, unrecoverable logs there (measured on one consumer: 585 KB). Update `hooks/run-gate.sh` and `hooks/gate-before-merge.sh` TOGETHER: a **partial** hook update (only one of the pair synced) blocks merges until both are applied, because an old `gate-before-merge.sh` never looks in the new shared location and a new `run-gate.sh` no longer writes the old one (the legacy path is still read as a one-release fallback, which is what makes the reverse combination — new `gate-before-merge.sh`, old `run-gate.sh` — keep working). Delete the three files AFTER `git pull --ff-only`: between `git checkout main` and the pull the pre-sync hook runs once more and writes `.gate/last-precommit-noop.json` again (safe to delete by name).
7. The sync also removes two stale `git-tools` deny entries (`git_merge`, `git_push_tags` — names that never existed in mcp-dev-servers; `git_push` already covers tag pushes via its own `tags:` parameter) from your `.claude/settings.json`; a stale deny is inert, not protective, so this is a cleanup, not a behaviour change.
8. The sync skill's old step 7b (re-stamping `lastSyncedVersion`/`lastSyncedVersionOf` after every sync) is removed outright; version labels are server-authoritative under v3 now, and the client no longer writes them.
9. Run `bash scripts/verify-consumers.sh <dir>…` across your consumer checkouts to see the fleet's status at a glance. Expect two known pending-sync FAIL lines on any checkout not yet synced on toolkit ≥ 4.0.1: `unknown_keys_empty` (the superseded keys are still present) and, for a `.ps1`-bootstrapped checkout only, `manifest_bytes` (point 3 above) — both self-heal on the next `/sync-template` run and are the release's own "who still needs to sync" signal, not defects. After syncing, `template_verify` is expected to read all-green (`unknown_keys_empty` PASS, `superseded_absent` PASS).

Also: **nothing about hook BEHAVIOUR changes in this release.** `**Test**: none` already meant "not declared, Gate fallback" as of v3.0.3 (before that: run as a shell command, blocking every commit) — this release only corrects two stale `PROJECT_CONTEXT.md` comment blocks that still described the pre-v3.0.3 behaviour, and adds `optional_absent_detail`/`missing_declared_keys` so the skill can report the (unchanged) per-key semantics without re-deriving them. A consumer syncing v4.0.1 sees new manifest/status fields, not a functional change to any hook. Separately: a `template_*` write tool now refuses an MSYS path (`/g/...`) outright rather than silently mis-resolving it — pass a Windows path (`G:\...`) or a repo-relative path instead.

## v4.0.0 — 2026-09-14

**The template-sync MCP server ships from this repo.** `server/` is a new top-level package, `template_sync`, hatchling-built, holding the two modules and 17 test files (235 tests) lifted verbatim from `mcp-dev-servers` at tag `v0.3.8` with imports rewritten and nothing else changed. Console script name (`mcp-template-sync-tools`), MCP server name (`template-sync-tools`), and tool prefix (`mcp__template-sync-tools__*`) are all unchanged — only the command path moves. One `VERSION` now drives templates, the skill marker, and the server: this release is `4.0.0` in all three places, in one commit.

**Three consumer steps, and only three.** (1) `bash server/install.sh` (or `server\install.ps1`) in the toolkit checkout — creates `server/.venv`, an **editable** install, and prints the console-script exe path. (2) Point `template-sync-tools` in `~/.claude.json` at that printed path, replacing any prior `mcp-dev-servers` entry — `setup-project.{sh,ps1}` does this automatically for new projects. (3) Restart the MCP server (a session restart also does it). **Never reinstall to fix skew** — the editable install means a later `git pull` advances the server at the next restart with no reinstall needed; reinstalling into a running venv is the one measured way to break it (locked launcher executables, no shim mid-flight). A project synced under either server (the old `mcp-dev-servers` copy or this one) loads on the other — both registrations keep working through the cutover window.

**The splice floor is not raised.** `MIN_SERVER_FOR_V3` stays `"0.3.2"`; new bootstraps still stamp `requires_server: ">=0.3.2"`; `requires_skill` stays `">=v3.1.3"`. Nothing about the manifest contract changed, so raising the floor would be a lie, and a costly one: `raise_floor` is monotonic and automatic on first finalize, so stamping `">=4.0.0"` would make every existing project unable to load on any 0.3.x server after its first sync, before the consumer decided anything. Not raising it keeps the cutover reversible per project.

**`server_version` is the bare `X.Y.Z` from `VERSION` line 1** — never the tag, never a pre-release suffix; `template_version` stamps `v` + the same line. A consistency check enforces the shape (`^[0-9]+\.[0-9]+\.[0-9]+$`), because a version string in the wrong shape makes `requires_server_satisfied` return `False` for every floored consumer at the one call the whole sync is gated on.

**Two new load-response fields close the two ways "one tag" hides real state.** `server_in_template_repo: bool` — computed server-side (never compare `templateRepo`, which is MSYS-style, against `server_source`, which is Windows-style, as strings: that comparison reports "not re-registered" to a consumer who correctly did) — tells the skill whether this response came from the in-repo server or the old `mcp-dev-servers` copy; the skill reads it with `.get(...)`, never `[...]`, because on a pre-4.0 server the key is absent and absent → falsy → "not re-registered" is the correct reading by construction, not a `KeyError`. `server_commit` — the toolkit commit this server process imported at spawn, also `.get`-read, `null`-safe (a non-checkout install genuinely cannot tell, and that is not "differs") — makes visible that templates read from disk advance the moment you `git pull` while the server is frozen at spawn; the skill warns only when the field is present, non-null, and differs from `git -C <templateRepo> rev-parse HEAD`.

**`scripts/test-server.sh` is the third gate command.** The moved suite — 235 tests, now **249** in the server package including the version and consistency tests this release adds — runs from `hooks/run-gate.sh` at merge time, not on the per-commit `**Test**` path. A missing venv fails it loudly (exit 2); it never skips. Gate time is **environment-dependent — state the spread, never one figure**: measured 32 s idle, 73 s with a concurrent gate running, 364 s on a loaded machine, and multiple hours under a saturated box. Checks 43–46 in `verify-template-consistency.sh` cover this release: 43 (`VERSION` shape, bare `X.Y.Z`), with a **43c** delete-the-guard control alongside it — feeding the shape test a tagged string (`v9.9.9`) and asserting it fails, so a shape check that has gone inert reports red instead of green; 44 (package `VERSION` byte-identical to root); 45 (`MIN_SERVER_FOR_V3` stays a `0.3.x` string, not the current version — the same guard-against-a-good-intention shape as check 42); 46 (the gate line names three commands). The hooks suite (`scripts/test-hooks.sh`) stands at **1076 assertions**; the bootstrap fixture (`scripts/test-setup-project.sh`, invoked as check 27) at **60 rows** — 55 exercised on every commit, plus 5 gate-only rows that run only under `RUN_GATE_ACTIVE=1` (2 installer-parity, 3 hostile-path).

**The existing `--mcp-dev-servers-path` flag stays.** `setup-project.sh:539,542` still use it to gate the `dotnet-tools` and `rust-tools` registrations, which stay in `mcp-dev-servers`. The toolkit's own server needs no flag: it is in the same checkout as `setup-project`, so its path is `$SCRIPT_DIR/server/.venv/…`.

**`mcp[cli]>=1.2,<2` is pinned, and here is why.** A fresh venv resolved `mcp` 2.x, which ships `mcp/server/fastmcp.py` as a tombstone raising `ModuleNotFoundError` — every moved module failed collection. `mcp-dev-servers` 0.3.8 carries the same latent hazard (their PR #43 fixes it in 0.3.9).

**Removal sequencing, and the rollback correction (R30).** `mcp-dev-servers` 0.4.0 removes `template_sync_mcp.py` + `template_sync_v3.py` and their 17 test files only after this release is out and at least two consumers have re-registered and synced green on throwaway clones — never a real project, so verification cannot itself close a door. **The rollback target is `mcp-dev-servers` 0.3.9, not 0.3.8.** The spec's item 11 said "0.3.8 stays installable" when written; that was false: 0.3.8 is not fresh-installable from a clean environment — it resolves `mcp` 2.x and fails the same tombstone import above — while 0.3.9 carries the `mcp<2` pin and installs cleanly. Every sentence in this repo claiming 0.3.8 as a working rollback has been corrected to 0.3.9 (`docs/plans/2026-09-12-v4.0-server-move.md` item 11, its implementation plan's Task 13 wording, and `mcp-servers/HOWTO.md`); sentences that only narrate the move's history ("moved from v0.3.8", "tag v0.3.8 = a9d74c4") are left as the historical record they are.

**Reviewer-terms amendment.** Inspect a v4.0 PR via a **detached worktree**, never a branch checkout in the shared `G:/git/claude-code-toolkit` — the outside-review property ("the checker is not the writer") depends on the reviewer never holding a ref the author could also move.

**Process note: fourteen outside reviews across this cutover, every fix re-reviewed at its new sha** — never a green claim taken on the fixer's word. Two rules came out of that round, worth keeping generally: **re-run the original failing case from scratch after a fix, not the probe that found it** — a probe can pass for a reason unrelated to whether the underlying case now works; and **after correcting a figure, grep the tree for the claim, not the reviewer's list of rows** — a claim about installability can be written without its version number attached, so a grep keyed on the reviewer's specific hits misses restatements they never saw.

### Downstream migration

1. **`bash server/install.sh`** (or `server\install.ps1`) in the toolkit checkout — once per checkout, creates `server/.venv`.
2. **Point `template-sync-tools` in `~/.claude.json` at the printed exe path** — `setup-project.{sh,ps1}` does this for new projects automatically.
3. **Restart the MCP server.** Never reinstall for skew — the editable install already picks up a later `git pull` at the next restart.
4. **The editable install's package metadata goes stale on this VERSION bump, and it is not a hypothetical:** measured directly on this release — with `server/.venv` still built against `3.1.6`, `template_sync.__version__` reads the bumped `4.0.0` from the package `VERSION` file (read at import, no fallback) while `importlib.metadata.version("claude-code-toolkit-template-sync")` still reports `3.1.6` (hatch computes that metadata at install time, not at import time) — one test failed, three passed. After `bash server/install.sh` reinstalls, all four pass and the two agree. **After pulling 4.0.0, run `bash server/install.sh` once so the console-script metadata matches** — until you do, `scripts/test-server.sh` is red on this checkout.
5. A project synced under either server (old `mcp-dev-servers` copy or this one) loads on the other; nothing about a sync's outcome changes.
6. **Rollback**, if the in-repo server regresses: `pip install mcp-dev-servers==0.3.9` (not 0.3.8 — see above) and re-register the old exe path.

## v3.1.6 — 2026-09-12

**The sync skill described the `requires_skill` guard as planned rather than as shipped. This release describes the artifact.** No template file moved, no manifest field changed, server floor unchanged.

**mcp-dev-servers 0.3.7 enforces `requires_skill`** — the first server release that can refuse a consumer. The toolkit's floor at v3.1.5, `">=v3.1.3"`, was read from the tag before the guard was implemented, and any server process spawned from now on enforces it: a write-mode `template_migrate_manifest` from a session whose loaded skill body predates v3.1.3 is refused, because that body has no instruction to identify itself and passes nothing. The refusal texts are this skill's, verbatim — including *"then RESTART this session"* and the sentence saying a re-copy alone changes nothing for a running session, which is now load-bearing rather than advisory.

**What v3.1.5's step 1c got wrong, and it was ours.** It said *"servers from 0.3.5 read `requires_skill` … and refuse."* Written as a forward-looking claim when item 6 was expected in 0.3.5; it shipped in 0.3.7, and the sentence was false for two released servers. A consumer on 0.3.5 or 0.3.6 reading it would expect a refusal that never comes and infer protection they do not have. The mirror of the defect their 0.3.6 fixed — we shipped a skill describing a server that did not exist yet. Describe the artifact, not the plan.

**The fix keys on a capability, not a version, and a measurement makes that the only possible choice.** The server session measured, in-process against the live tool, that the MCP layer accepts an undeclared argument and **drops it silently** on 0.3.4 through 0.3.6. So passing `skill_version` to a non-enforcing server is safe, as we had both been asserting without testing — and a successful migration response looks *identical* whether the server checked the field or threw it away. Nothing in the result distinguishes those states. Only **`"skill_version_floor" in capabilities`** from the load response does. "Gate on the capability, not the version" reads as a style preference until you notice there is no other signal.

**And within the hour a consumer produced the case where the version is not merely a weaker signal but a wrong one.** Their running server reported `server_version: "0.3.5"` — a release whose source contains `skill_version_floor` zero times — while listing that capability and refusing their stale session. An editable install had imported a working tree part-way between two tags; the process matched no released version, and "which version is running" had no correct answer for it. Anyone gating on the version would have concluded the guard was absent while it was actively refusing them. Capability agreed with behaviour; version did not. That case exists by accident rather than construction, and it is now cited in step 1c. They also verified the refusal is a true no-op — manifest untouched, no `project.md`, no backup directory, `git status` empty — so a refused session has nothing to clean up.

**Non-skill callers now have their instruction.** A harness calling the library in-process, or a human driving the tool by hand, passes `skill_version="not-a-skill"` exactly — case-sensitive, every near-miss refuses by design, `skill_version_bypassed` emitted presence-keyed when used. Without this line, every migration rehearsal rig on this machine would have read 0.3.7's refusal as a regression. `dry_run` is never refused and now reports the refusal a write would have produced, so step 1c's preview-first order surfaces a stale session before it writes anything.

### Downstream migration

1. **Re-copy `user-level-reference/skills/sync-template/SKILL.md` into `~/.claude/skills/`, then start a fresh session.** With 0.3.7 the second half is enforced, not advised: a session running an older body is refused in write mode, and there is no in-session remedy.
2. **If you drive `template_migrate_manifest` outside the skill**, pass `skill_version="not-a-skill"` exactly.
3. **Check enforcement by capability**: `"skill_version_floor" in capabilities` from `template_load_manifest`. A version number tells you nothing here, and the migration response tells you less.
4. Nothing else changed.

## v3.1.5 — 2026-09-12

**The context-mode plugin is no longer recommended, and the one file the toolkit had left undefended against it is now defended.** No template file moved; no manifest field changed; the server floor is unchanged.

**Why the stance changed — measured, not preferred.** The plugin's routing guidance reaches the model **three times per turn** through its own `SessionStart` and `UserPromptSubmit` hooks, plus a `PreToolUse` tip on every tool call; the block it appends to `CLAUDE.md` is a fourth copy. `ctx_batch_execute`, which that guidance names PRIMARY, failed **28.6 %** of calls across six weeks of transcripts, and **164 dead `ctx_execute` calls** came from subagents that received the guidance but not the tools. It blocks `WebFetch`, `curl` and `wget` to create the need one of its own tools fills. Its sandbox's `/tmp` paths are invisible to `git -C`, so the sync skill already forbade it for this repo's main job. And in an 11-hour session that shipped five releases, it was invoked zero times while being recommended on every call; the one time its post-compaction "session guide" fired, it named the wrong plan file and the wrong mode. v2.0 demoted it to optional on the transcript data; everything since has been defence. `mcp-servers/HOWTO.md` now says so, with the numbers, and says how to remove it. The user-level `CLAUDE.md` and `settings-reference.md` carry the same stance in one line each.

**What stays, deliberately.** Consumers may still run it, and the toolkit cannot control that. So the six template sentinels stay, the `permissions.allow` prefix stays as a no-op, and the sync skill's three defensive paragraphs stay. Nothing shipped ever called a `ctx_*` tool, so nothing had to be removed.

**Step 1c reads two mcp-dev-servers 0.3.5 fields when they are present, and stays correct without them.** 0.3.5 shipped items 1–5 of the agreed split: on that server each `dropped_resolutions` row now carries `ownership` directly, so the step reads `row["ownership"]` and warns only on `template` — on 0.3.4, where the key is absent, it joins against the returned manifest exactly as before, and both paths give the same verdict. And **`dropped_file_keys`** now reports consumer annotations on entries the migration *drops* — the gap this skill named in v3.1.3 as "vanishes with no report anywhere" — partitioning with `unknown_file_keys`; on 0.3.4 its absence is the version signal, not "none", and the 1c-i census remains the only view. `requires_skill` is **still not read** by 0.3.5; the server's own CHANGELOG and its new contract doc (`docs/template-sync-migration-contract.md`) say so in those words. Item 6 stays 0.3.6, gated on the sentinel and arms A/B/C plus the file-absent case.

**Reading that contract doc against step 1c found one error on each side.** Theirs: §2 restates the "two tests, never one — `in` answers the version question" rule the server session had already retracted; reported. Ours: step 1c said `project.md` is "a ~136-byte header and nothing more," generalising a fixture that had `hunk_count: 0`. The contract — and the implementation — write a header **plus the out-of-region hunks fenced as `diff`** when there are any; only the region is never copied. A consumer with real out-of-region edits would have been told their hunks were not written. Corrected, and the sentence saying the docstring "still claims" the region is written verbatim is retired: 0.3.5 fixed that docstring and pinned it against the artifact with a test.

**The injection mechanism, precisely, because "the plugin edits CLAUDE.md" was the question.** The plugin has **two** writers with the same guard: the MCP server bundle's `writeRoutingInstructions()`, and the launcher `start.mjs`, which runs on **every server spawn** — session start and every `/mcp` reconnect. Each appends the 63-line block to `<project>/CLAUDE.md` unless the file already contains the substring `context-mode`, and creates the file if it is absent. That substring is the plugin's only idempotency guard; none of its fifteen `CONTEXT_MODE_*` environment variables disables the write. It is also why `G:\git\CLAUDE.md` appeared on a machine that never wrote one: a session opened with that directory as its project spawned the server there.

**The root `CLAUDE.md` was the undefended file.** Check 37 (v3.1) asserted the sentinel in all six variants and re-measured the guard in the installed bundle — and the toolkit's own root, being "not a seventh variant", was skipped. But the root *is* a project `CLAUDE.md` that Claude Code opens, so it was re-injected on every spawn while every consumer was fine. It now carries the sentinel as an Invariants bullet that explains itself, and **check 37 asserts all seven files** and re-measures **both** writers wherever the plugin is installed, so a change to either goes red rather than silent. With the plugin uninstalled, the predicate arm reports a NOTE and the seven sentinels are still asserted — the check never passes vacuously.

### Downstream migration

1. **Re-copy `user-level-reference/CLAUDE.md` and `user-level-reference/skills/sync-template/SKILL.md` into `~/.claude/`** — one paragraph in the first, two 0.3.5-aware paragraphs in the second. `scripts/verify-user-level-drift.sh` reports 0 when both have landed. **Restart the session** afterwards.
2. **If you run context-mode, nothing breaks.** Your template `CLAUDE.md` already carries the sentinel. If you want to remove the plugin: `claude plugins uninstall context-mode@context-mode`, then restart — a running session keeps the hooks it loaded.
3. Nothing else changed. No template file, no manifest field, no floor.

## v3.1.4 — 2026-09-12

**Three defects, each of which would have punished someone for doing the right thing. All three were found by peers reading v3.1.3's shipped artifact against their own.**

**Step 1c named two different markers as the value to pass, and the wrong one was easier to reach for.** It said to take `skill_version` from "the marker in the body you are executing — the one you already read and stated in step 1". But step 1 puts **two** markers in front of the reader: the `grep` of `~/.claude/skills/sync-template/SKILL.md`, which reports the **disk**, and the marker in the loaded body. The back-reference named both. The `grep` result is the one that arrives as command output rather than self-inspection, so it is the one a reader reaches for.

The failure is a **false refusal of a compliant caller**, and it is the same shape as the bug v3.1.3 fixed, arriving from the other side. Disk *older* than the running body — someone restored an old file, or a copy failed halfway — and a disk-sourced value is below the floor, so a caller who re-copied and restarted is refused and told to re-copy and restart. Meanwhile the case the guard exists for is untouched, because a stale body passes nothing regardless of what it reads. The step now names the wrong source beside the right one, and spells out that the two disagree in **both** directions with a different failure in each.

**The floor was deliberately NOT raised to `">=v3.1.4"`.** A v3.1.3 body that passes its own correct marker is compliant, and raising the floor would refuse it — committing the exact error this release is fixing. The wording defect makes a wrong value *possible*; it does not make v3.1.3 unacceptable. `requires_skill` stays `">=v3.1.3"`.

**Check 41 — check 40's own exposure, found by the consumer with the most to lose from it.** v3.1.3 normalised the templates to `**Gate**` / `**Test**`, which is right for new adoptions and means **no template exercises the old spelling any more**. But `PROJECT_CONTEXT.md` is a `once` file: every consumer seeded with `**Gate Command**` keeps it forever, and the normalised template never reaches them. The `( Command)?` tolerance in the hook readers is now the only thing standing between such a consumer and a command that resolves to the empty string — **and an empty `GATE_CMD` is not an error, it is a no-op that exits 0.** Removing the tolerance would present to those consumers as *"the gate passes"*, silently, in the direction of less enforcement. Nothing else in this repo would have gone red if someone deleted it as dead code, because after check 40 it has no template-side user. Check 41 is that user, pinning all four reader sites.

**Two restarts, not one.** Restarting the MCP server fixes the server half; only a **fresh Claude session** fixes the skill half, and that one has no in-session remedy — a session running an older body has no instruction in it to identify itself, so it passes nothing and is refused. Two consumer sessions were measured in that state simultaneously, one executing a body three releases behind its own disk and one five. The second restart is the one people skip, because the first felt like the fix.

### A note on the check that caught itself

Check 41's first implementation reported all four sites missing while the tolerance was present in every one: the reader lines carry the pattern as `\*\*Gate( Command)?\*\*:`, backslashes and all, so a regex written to *look like* the pattern does not match the source that *contains* it. It now matches a literal substring. Worth recording because the check was red for a reason that had nothing to do with what it was checking — and because the delete-the-guard probe that verifies it also failed on its first run, for a third unrelated reason: the pattern occurs twice on one line and a `sed` without `/g` left the second copy in place. A probe that cannot produce its red is worth exactly as much as a check that cannot fail.

### Downstream migration

1. **Re-copy `user-level-reference/skills/sync-template/SKILL.md` into `~/.claude/skills/`**, then **restart the session**. Both. See above.
2. Nothing else changed. No template file moved, no manifest field changed, and the server floor is unchanged at `>=0.3.2`.

## v3.1.3 — 2026-09-11

**The sync skill gated a migration it never described. This release writes that step — and the peer round that reviewed it changed the design twice before it shipped.**

**`template_migrate_manifest` appeared nowhere in `SKILL.md`.** Step 1 said STOP below `server_version` 0.3.2 when `migration_required` is true, and then said nothing about what to do once you clear that gate. Four of five live consumer sessions have a pending first migration, so every one of them was going to improvise at the moment their `PROJECT-CUSTOM` region was at stake. New **step 1c** describes the operation end to end, entirely from measurement: a consumer's full rehearsal against a real v2 manifest, cross-checked against the source by the sync server's own session.

**Three facts from that pairing that the skill had no way to know:**

- **Nothing performs the migration for you.** `template_load_manifest` only *reports* `migration_required` and returns. The v1→v2 upgrade is not the same shape — that happens in memory inside load — so assuming symmetry was wrong.
- **Skipping it is silent and permanent.** `template_finalize_sync` dispatches on `is_v3`; handed a v2 manifest it takes the v2 path and writes v2 back out. No error, nothing lost, `migration_required: true` forever. The migration is not something the flow falls into.
- **`migration_required: true` is not an instruction.** It reports that the *template checkout* ships `ownership.json` — true for everyone. It does not say this project needs migrating, nor that migration can succeed: a `gate_self_reference` hit refuses in write mode, and a missing `backup_dir` is a hard error.

**The design was corrected twice by review, and both corrections made it narrower.**

*First:* the step was going to warn whenever `dropped_resolutions` was non-empty. **Two consumer sessions, measuring their own real manifests independently, showed that over-reports.** A dropped `keep-mine` is a loss only when the class replacing it is *weaker*; `once` is **stronger** than `keep-mine` was, and an untracked path is never written at all. One tree yields four dropped resolutions and **zero** real hazards; another yields three of which two move to the stronger class. So the step now **joins each dropped path against `manifest.files[path].ownership` in the returned manifest** and warns only on `template`. Four false alarms on the first consumer to run it would have taught them to skim the step — and then the one real case gets skimmed too.

*Second:* the "two tests, never one" rule this release was scoped around turned out to be **incomplete**, retracted by the session that gave it. `template_migrate_manifest` has **four response shapes**, and the key is absent from two of them. Key presence answers a version question only when absence has exactly one cause; here it has three (server predates 0.3.4, no migration ran, the call errored) — and a `null` value passes `in` while failing truthiness, landing a consumer in "nothing was dropped", confidently, from a null. The step now orders four tests: `error`, then `migrated: false`, then **`server_version` from the load response** for the version question, then key-present-**and-a-list** for content.

**An empty list is unfalsifiable on its own** — it looks identical whether the tool looked and found nothing or never looked. So step 1c opens with a census the consumer takes *before* migrating (`grep '"resolution"\|"reason"'` over the v2 manifest), which needs no field, works on every server version, and is the only thing that helps the population the reporting field cannot reach. The reported list is reconciled against it.

**Also documented, because each is a change the consumer did not ask for:** `backup_dir` is required unless `dry_run` (and is the *only* backup covering this set — step 2b backs up the gitignored files, and one consumer measured all three of their deviating paths as non-gitignored); migrate and apply are **one unit**, because migrate never touches `CLAUDE.md` and leaves the manifest recording a template hash for a file that still holds project content; `migration_base` is **never null** — it is the truthy string `"unavailable"` plus a warning, so test the warning, not falsiness; `region_was_seed` is **tri-state**; `region_bytes` counts the region *body* where the block with its markers is larger; and `dropped_entries` silently stops tracking files.

**The tool's own docstring is wrong and the step says so.** It promises migration writes `.claude/rules/project.md` with the region verbatim and the out-of-region hunks fenced. It does not: the file is a ~136-byte header and the region stays in `CLAUDE.md` with `region_left_in_place: true`. Measured by a consumer, then confirmed in the implementation — which is deliberate, because under the v3.1 reversal copying the region would duplicate it into a file delivered to nobody. The step documents the artifact.

**`once` protects a file and, by the same mechanism, means template-side ADDITIONS never arrive.** Step 1c now names the declared `PROJECT_CONTEXT.md` keys a `once` file will silently never receive — `**Gate-checked branches**`, `**PO write surface**`, `**Post-edit build**`. One consumer traced an earlier probe of theirs being *vacuous* to exactly this: the key was absent, the hook path never iterated, and nothing in any sync would ever have told them.

### `requires_skill` declared now so it can be enforced later

`templates/ownership.json` gains **`"requires_skill": ">=v3.1.3"`**. Nothing reads it today — it is **inert on server 0.3.4 and harmless**, because `load_ownership` ignores unknown top-level keys. It is here now so that it *can* be enforced the moment a server does read it, rather than shipping after the guard that needs it.

The guard it prepares for closes an asymmetry a consumer session found: **the checking is one-directional.** The skill checks the server — that is what v3.1.1's floor bought — and **the server never checks the skill**, so *old-skill + new-server* is gated by nothing at all: no migration step, no dropped-resolutions reporting, the migration proceeding on a region that is at stake. It is also the *more probable* direction, for two mechanical reasons out of this repo's own documentation: a server running from a working-tree checkout advances on any `git pull` with no release involved, while the skill requires a deliberate re-copy into `~/.claude/skills/` — and a running session keeps the body it read at startup, which `SKILL.md` step 1 already says cannot be self-detected from inside.

Declaring the floor **here** rather than hardcoding it in the server is the point: raising it becomes an edit to this file instead of a server release, so the gate can never again ship later than the thing it must gate. Exactly symmetric with the manifest's `requires_server`, in the opposite direction.

**A floor and the thing that satisfies it are ONE change, never two.** Declaring `requires_skill` without teaching the skill to identify itself would have produced a guard that rejects its own intended-compliant client: refusal-on-absence would refuse a v3.1.3 body — the one version the floor names as acceptable — while the stale bodies it was aimed at sail past on a different path. A guard whose first victim is the caller who did everything right is worse than no guard. Generalised: **any guard keyed on absence must ship with whatever teaches callers to be present.** Same failure as a fixture asserting the emitter's own constant, arriving from the opposite direction.

**Step 1c therefore passes `skill_version` on every `template_migrate_manifest` call, taken from the marker in the body being executed.** Without that the floor would be self-defeating: a server refusing on absence would refuse a v3.1.3 body — the very version the floor names as acceptable — because that body never identified itself. Older servers ignore the argument, so passing it is always safe.

Two design notes belong with it, because both are easy to "improve" into something broken later. **The load-bearing test is refusal on ABSENCE, not the version comparison** — a stale skill body does not pass a low version, it passes nothing at all, because the instruction to identify itself does not exist in the body it is executing. And **the value must come from the caller even though the caller is what is being checked**: reading `~/.claude/skills/sync-template/SKILL.md` from the server would report the *disk* state, and the failure being gated is a session executing a body it read at startup — a disk read hands back a confident green in precisely the stale case. It works because the threat is staleness, not deceit.

### Check 40, and two variants that were born deprecated

`templates/ownership.json` audits `PROJECT_CONTEXT.md` with `deprecated_keys` mapping `Gate Command → Gate` and `Test Command → Test` — while **`templates/java` and `templates/python` shipped exactly those two deprecated spellings.** A fresh adoption of either variant was born deprecated against the toolkit's own table. Found by a consumer resolving their paths against the shipped table rather than the design doc. Both variants normalised, and **check 40** now joins the audit config to the artifacts it describes, two-sided with a control arm.

**And rust-tauri resolved no `**Test**` key at all.** It shipped `**Test (backend)**` and `**Test (frontend)**`; the reader in `pre-commit-test.sh` matches `\*\*Test( Command)?\*\*:`, which neither parenthesised spelling satisfies — so the pre-commit gate had nothing to run. rust-tauri now ships a plain `**Test**` and `setup-project.sh` gains the `{{TEST_COMMAND}}` derivation it never had (backend-only by deliberate choice: it is the fast half, `--test-cmd` overrides, and the parenthesised lines stay for a human). All six variants now resolve both declared keys.

### Downstream migration

1. **Re-copy `user-level-reference/skills/sync-template/SKILL.md` into `~/.claude/skills/`** — check first, compare bytes rather than the marker line. **Restart before syncing**: a session that loaded an older body still runs it, and this file's own step 1 halts on the marker mismatch rather than proceeding.
2. **If you have not migrated yet, read step 1c before you do** — particularly the census in 1c-i, which is the only protection available on a server below 0.3.4.
3. **java and python adopters:** your `PROJECT_CONTEXT.md` is a `once` file, so this release does not rewrite it. If yours carries `**Gate Command**` or `**Test Command**`, rename them to `**Gate**` and `**Test**` by hand.
4. **rust-tauri adopters:** add a plain `- **Test**:` line. Without it the pre-commit gate resolves no test command.

## v3.1.2 — 2026-09-11

**Two stale constants, both found by consumer sessions measuring the released artifact rather than reading the diff. One misled a tool; one misled a reader.**

> *This heading originally read 2026-09-09 — the date the entry was written, two days before the merge landed. Corrected to the date the tag and the release actually shipped. The discrepancy was disclosed in the v3.1.2 release notes rather than fixed by retagging.*

**`template_version` was a hardcoded literal and it went stale at the last release.** `setup-project.sh` and `setup-project.ps1` each emitted `"template_version": "v3.1.0"` as a string. So a project bootstrapped from a v3.1.1 checkout was stamped `v3.1.0` while its `template_commit` pinned `267c2892` — **the manifest named one release and pinned a commit belonging to another**, and anything resolving `template_version` as a git ref in the window between bootstrap and first sync resolved the wrong tag. The first sync silently corrected it, because the server recomputes the field as the nearest reachable tag whose tracked tree matches, which is exactly why nobody noticed. Both writers now derive it from `VERSION` line 1 — read from the file rather than `git describe`, so an export or a tagless shallow clone still stamps the truth.

**The fixture could not have caught it, and that is the more general lesson.** `scripts/test-setup-project.sh` asserted `template_version === "v3.1.0"` — the emitter's own literal, repeated. Emitter and assertion went stale together and the gate stayed green. The assertion now compares against `VERSION`, so it fails if *either* writer stops tracking it. This is the second time a version literal in these emitters has drifted; the first was the unprefixed `template_version` that broke as a git ref before Phase 3. A literal that no release step updates will drift again — deriving it costs one file read.

**And the fallback was in a third namespace.** When no version can be determined, both writers used to stamp the string `"unknown"`. The v3 contract names `null` for that field — "the nearest reachable tag whose tracked tree is identical, null when none" — and the sync server emits `null` from the same condition. A sentinel string is **truthy**, so a consumer written against the contract (`if manifest.template_version is None`) sails past the check and then fails resolving `"unknown"` as a ref: the same defect as a missing `v` prefix, one layer down, in the branch nobody exercises. Both writers now emit JSON `null`. `template_commit` keeps `"unknown"`, deliberately — that *is* its contract, and the fixture asserts it.

Two new fixture rows cover that branch, and they are asserted as a JSON **type** rather than by string compare, because `"null"` and `null` are precisely what the rows exist to tell apart. The no-`.git` arm was already a rig for this without anyone intending it: its source copy takes the scripts, templates and reference trees but not `VERSION`, so both writers take the fallback. Verified two-sided — reinstating `"unknown"` in the bash writer turns the sh row red (`want null, got string:"unknown"`) and leaves the ps1 row green, so the two are independently sensitive rather than one check reported twice.

**The sync skill's header contradicted its own gate.** `SKILL.md` opened with `**Requires:** ... version >= 0.2.0` while step 1 halts the sync below 0.3.2. A skimmer who read the header and stopped got a number three minor versions below the one that protects them, inside the file whose entire job this release series is to make protective. `>= 0.2.0` holds only for a consumer whose checkout predates `templates/ownership.json` — and there is no such consumer, since that file's presence is what makes `migration_required` true.

**One clause added to the same file, from a near-miss worth more than a finding.** The `server_version` rule warned that four sources disagree. It now also warns that **the same source disagrees with itself across a restart**: a session measured `0.3.2`, its user reconnected the server, and the field then read `0.3.3`. The earlier reading was not wrong when taken, it was wrong to still believe, and nothing in between looks stale. Read the field in the run that will perform the sync; never carry a number forward.

### Also settled this release, without a code change

**`migration_required` is tree-driven, and "stay on 0.3.0" was unsafe advice.** Earlier guidance held that a consumer on 0.3.0 reporting `migration_required: false` was in the safer state. That rested on two readings taken hours apart — 0.3.0 reporting false, 0.3.1 reporting true — with *this repo's* release of `templates/ownership.json` landing in between. Two variables moved and the effect was attributed to the version. The server source settles it: at both `v0.3.0` and `v0.3.1`, `template_sync_mcp.py:756` is the byte-identical line `migration_required = v3.load_ownership(manifest["templateRepo"]) is not None`, and 0.3.0 ships a test pinning false-without / true-with. The three mechanisms that landed in one window, separated: **arming** came from this repo shipping the ownership table, **the region splice** came from server 0.3.2, and **the floor a migration stamps** came from 0.3.3. The correction was already published in the v3.1.0 note; it now rests on the artifact rather than on consumer readings.

### Downstream migration

1. **Re-copy `user-level-reference/skills/sync-template/SKILL.md` into `~/.claude/skills/`** — but check first: on four machines it was already current. Compare bytes, not the marker line; a marker can read one version in a file whose body is another. `scripts/verify-user-level-drift.sh` reports 0 when it has landed.
2. **A correct file on disk is not a correct file in a running session.** A session that loaded the old body still executes the old body. This file guards itself — step 1 compares the installed marker against the body as loaded and halts on a mismatch — so a stale session stops rather than proceeding. Restart before syncing.
3. **If you bootstrapped a project under v3.1.0 or v3.1.1, its `template_version` may name a tag its `template_commit` contradicts.** Harmless in practice: your first sync recomputes the field. Nothing to do unless you have tooling that resolves `template_version` as a ref before the first sync.

## v3.1.1 — 2026-09-09

**A version floor raised to where the safety actually lives, a migration gate that reads the running server rather than the installed one, and four documentation corrections where this repo asserted things measurement contradicts.**

**The floor, and why one guard was not enough.** v3.1.0 emitted `requires_server: ">=0.3.0"`. That is too low: 0.3.0 and 0.3.1 read a v3 manifest happily but lack the region splice, so applying `CLAUDE.md` under either **overwrites a populated `PROJECT-CUSTOM` region with the template's empty seed**. Four consumer sessions were measured in that armed state on 2026-09-09 without having installed anything — `migration_required` turned true when *this* repo shipped `templates/ownership.json`, not when their servers changed. `setup-project.{sh,ps1}` now emit `">=0.3.2"`, which `template_load_manifest` enforces on every sync **after** the first, including a downgrade or the same repo opened on a machine whose server process is older. It cannot protect the *first* migration, because a v2 manifest carries no floor at all — so the sync skill covers that moment directly: if `migration_required` is true and `server_version` is below 0.3.2, stop. The skill reads that field from the `template_load_manifest` response and says explicitly not to substitute `pip show`, the dist-info, the tag, or the source checkout — on one real machine all four disagree, and only the load response describes the process that would perform the sync. A running server executes whatever it imported at spawn, so upgrading on disk changes nothing until a restart. The bootstrap fixture's assertion moves with the emitter, so changing one without the other is a red gate rather than a silent mismatch. Agreed with the mcp-dev-servers session, which raised `MIN_SERVER_FOR_V3` to match in 0.3.3.

**Consistency check 39 — the `PROJECT-CUSTOM` markers are load-bearing for DATA, not just delivery.** All six variants must keep both markers and the pointer line. The rationale was previously written as a delivery argument (this is the only always-on channel); the operative reason is worse than that. The markers are how the sync server *finds* a consumer's region: remove them from a variant and the next sync has nothing to splice into, so it discards every consumer's instructions on that variant silently. A check whose stated reason is weaker than its real one invites someone to weigh it wrongly.

**Documentation corrected where it was wrong, not merely stale.** `README.md`, `docs/architecture.md` and `docs/templates.md` each claimed an unscoped `.claude/rules/*.md` "loads at launch at CLAUDE.md cost". It does not — **it is delivered to nobody**, no rules content of any kind is in a subagent's context at spawn even when scoped, and a missing `paths:` key means "matches nothing". The toolkit ships scoped rules only, but for the opposite reason to the one given. Every figure the README asserts was re-measured rather than carried forward, duplicated assertion counts now point at this file so there is one place for them to drift out of, `docs/templates.md` describes the hooks and files v3.1 actually ships, and one field recording a harness's own call was removed from a section where it read as evidence about the library. `docs/verification.md` gains the timing sentence and the `EXP_*_SKIP` derivation.

### Downstream migration

1. **If your server is 0.3.0 or 0.3.1, do not run `/sync-template` — upgrade and restart first.** The skill will now halt a first v2→v3 migration on those versions rather than let it overwrite your `PROJECT-CUSTOM` region. Check what the sync would actually use: `server_version` from the `template_load_manifest` response, not `pip show` and not the source checkout.
2. **A project bootstrapped or re-bootstrapped from this version declares `">=0.3.2"`.** Every sync after the first refuses on an older server, by design. If you keep an older server deliberately, you are choosing a version that cannot preserve your region.
3. **Re-copy `user-level-reference/skills/sync-template/SKILL.md` into `~/.claude/skills/`** — the migration gate does nothing sitting in this repo. `scripts/verify-user-level-drift.sh` reports 0 when it has landed.
4. Nothing in the template tree changed shape; no re-sync is required for this release beyond (3).

## v3.1.0 — 2026-09-09

**Declared keys instead of prose, ownership per file instead of guesswork, and four enforcement fail-opens closed — three of them found by review rather than by the suite. One spec commitment was reversed on measurement and is described here as it shipped, not as it was planned.**

**Phase 0 — template diet.** `CLAUDE.md` ≤ 6 KB and `AGENT_TEAM.md` ≤ 20 KB per variant, enforced by consistency **check 35** as a ratchet: the budget is a measurement of what the files are now, so a file cannot grow back without the check going red and someone deciding it should.

**Phase 1 — ownership foundation.** `templates/ownership.json` (15 rules, first match wins) gives every template file one of three classes — `template` (the toolkit's, overwritten on sync), `once` (seeded then yours forever), and project-by-absence (a file the table does not name is yours, which is why an incomplete manifest is dangerous — see the rerun fix below). `scripts/lib/ownership-classify.mjs` emits `<rel>\t<class>\t<target>\t<rule-index>`; the rule index is exported deliberately so a second implementation can be compared against this one on *precedence*, not merely on verdicts. mcp-dev-servers did exactly that across all 43 template-tree paths and found 0 mismatches including the two cases most likely to diverge (`hooks/lib/git-cmd.sh` matching a `hooks/**` pattern across a slash, and `gitignore` → `.gitignore` at rule 11, the only rename). New **checks 36/37/38**: ownership coverage with both arms (a file with no class is red, and a rule matching nothing is red); the context-mode sentinel; and VERSION's two-line convention, because v3.0.4's first squash bumped line 1 and left v3.0.3's summary on line 2. `setup-project.ps1` writes UTF-8 **without** a BOM; open-brain measured the fix two-sided (31/31 files BOM'd before, 0/31 after, with a red control) and corrected our own claim about it: the `.gitignore` self-heal fires only on the append path, so a BOM'd complete `.gitignore` survives even `-Force`. That is stated with its condition everywhere it appears rather than as a blanket claim.

**Phase 2 — hooks bundle (ENFORCEMENT-CHANGING).** Three new declared `PROJECT_CONTEXT.md` keys read by hooks rather than by agents remembering: `**Post-edit build**` (a per-project PostToolUse build, never blocking), `**PO write surface**` (extends where the PO may write, root-anchored and normalised — `src/docs/x.md` is not under `docs/`, and neither is `docs/../src/x.py`), and `**Gate-checked branches**` (a long-lived session branch may require a fresh gate artifact on merge without being protected). SubagentStop eligibility now comes from `pipeline: true|notify` in the project's own agent files rather than a `settings.json` matcher — `true` means echo plus contract, `notify` means echo only, which exists because one boolean would have put a blocking contract on an agent with no Bash and stalled it permanently. Both gate hashers stage tracked files only, so an untracked file present at gate time no longer enters the artifact tree; the migration consequence is the sentence penumbra's measurement produced: **a `git add` and the `git commit` that follows must be separate tool calls, because the commit hook mints from the index as it stands when the call is submitted.** Refusals now name the clause that decided — the pipe stage, or the earlier checkout that has not run yet — and fd duplications (`2>&1`) are inert while file redirections still classify as movers.

**Four enforcement defects, found by review and consumer measurement rather than by the suite:**

1. **A gate-checked branch glob was word-split unquoted**, so a declared `*` or `m*-*` was pathname-expanded against the *invoking process's* working directory and became filenames — an eligible branch went ungated depending on a directory unrelated to the repository. Measured two-sided: a populated cwd gave exit 0, an empty one exit 2. Two consumers reproduced it on independently built rigs, one of which shares no code with ours.
2. **A merge landing on a gate-checked branch via a compound `checkout && merge` was allowed**, because the move verdict only distinguishes a move onto a *protected* branch, so the check ran against the pre-checkout branch. Routed to the cannot-determine verdict — deliberately not to the gate-checked one, which would have compared the artifact against the wrong branch's HEAD and, with a fresh artifact there, returned a green receipt for a merge it never examined. The suite carries the row that discriminates those two outcomes.
3. **Every git gate returned 0 on a lib that was present but corrupt.** A *missing* `hooks/lib/git-cmd.sh` was already fail-closed via the 127 wrapper; an empty or syntax-broken one was fail-open and silent, and three mechanisms in this project's history produce exactly that state. All four hooks now check that a long-standing lib function is defined and refuse when it is not (`post-edit-build.sh` still exits 0 — PostToolUse must never block — but reports it), all naming the same diagnostic so one grep finds them.
4. **A failing post-edit build was indistinguishable from a passing one** — non-zero exit, hook rc 0, no output at all. Still never blocks; now says so.

**Phase 3 — ownership cutover, partial and honestly so.** `setup-project.{sh,ps1}` write **manifest v3**: `manifest_version: 3`, `variant`, `templateRepo`, `placeholders`, a v-prefixed `template_version`, `requires_server: ">=0.3.0"`, and per-file `ownership` with a `sha256:` hash on the `template` class and none on `once`. The three "extra" fields are load-bearing rather than ceremony: without `placeholders` every template hash reads as `LOCAL_EDITED`, because hashes are computed after placeholder replacement. **A rerun of `setup-project` over an existing project used to replace a complete manifest with a near-empty one**, and under v3 that is data loss with teeth — a file absent from the manifest is project-owned by definition, so a rerun silently stopped syncing every template file it did not happen to rewrite. A rerun now updates the existing manifest instead of rebuilding it. Writing the parity rows also surfaced a pre-existing divergence between the two writers: bash's `$(…)` strips a trailing newline and PowerShell's `Get-Content -Raw` does not, so the two hashed different bytes for the same file.

**The reversal, stated plainly.** The plan and its spec had `CLAUDE.md` become fully template-owned, with project instructions moving to `.claude/rules/project.md`. **That is not what shipped, because it was measured unsafe.** A consumer session established, with the staleness confound controlled, that an unscoped rules file is delivered to nobody; that no rules content of any kind — scoped or not — is in a subagent's context at spawn; that a scoped file arrives only attached to a matching tool call; and that a missing `paths:` key means "matches nothing", not "matches everything". A `project.md` holding a consumer's instructions would therefore have reached no one, and the cutover would have deleted those instructions rather than relocating them. So **the PROJECT-CUSTOM region stays**, `CLAUDE.md` remains the only always-on channel, and `.claude/rules/project.md` is seeded as a `once` file whose own header states its limits: `paths:`-scoped conventions only, never safety rules, prohibitions, or which-tool-to-reach-for guidance. What the release still buys is real but narrower than advertised: every *other* template file gets a hash and a class, and is never three-way merged again.

### Deferred, named rather than silent

- **`CLAUDE.local.md` retirement → v3.2.** It is loaded at session start, which makes it a working always-on channel; replacing it with `paths:`-scoped files would remove one and substitute a mechanism measured not to deliver at spawn. Check 36's carve-out and the six-variant delete move together, since separating them turns the check red in between.
- **Check 37's bundle arm** asserts that a literal appears somewhere in a 436 KB file, where the literal occurs 19 times and at most 6 are the writer guard it names. It is live (stripping all 19 turns it red) but would not notice the guard changing shape.
- **Two sibling unquoted splits** in the lib remain unguarded. Inert today — both compare with `=`, and a value bearing glob metacharacters is not a legal refname — recorded so the glob fix is not read as closing the class.
- **`**Exclusive resource lock**:` and `**Worktree seed files**:`**, proposed by a consumer whose gate deploys into a live game install and corrupts running sessions when run at the wrong moment. A hook reading a declared lock path refuses mechanically where prose has to be remembered.

### Downstream migration

1. **`git add` and `git commit` must be separate tool calls.** The commit hook mints the gate artifact from the index as it stands when the call is submitted, so `git add newfile && git commit -m x` in one call mints a tree without the file and the merge gate then refuses. Staging before `run-gate.sh` is not required.
2. **Compound `checkout && merge` onto a gate-checked branch now refuses** and tells you to run the two as separate calls. This is the same rule as (1), for the same reason: these are PreToolUse hooks, so they see the state before your call runs.
3. **A glob in `**Gate-checked branches**` now matches branch names as written.** If you declared one and saw no gating, that was the bug; merges onto matching branches will start requiring a fresh artifact.
4. **SubagentStop eligibility moved into your agent files.** Add `pipeline: true` (echo + contract) or `pipeline: notify` (echo only) to the frontmatter of agents that should participate; an agent without Bash wants `notify`.
5. **`.claude/rules/*.md` needs a `paths:` key to be delivered at all**, and even then arrives only when a matching file is touched. Anything that must be true before work begins belongs in `CLAUDE.md`.
6. Re-running `setup-project` over an existing project is now safe for your manifest; if you ran it under v3.0.x and lost manifest rows, re-sync to restore them.

## v3.0.4 — 2026-09-05

**A patch of consumer-measured items against v3.0.3; the v3.1 deferrals are named, not silent: misplacement-aware merge, `lastSyncedVersion` ownership, tracked-only tree hashing, finding-59 provenance, profiling, class-3 refusal on read-only verbs, and `setup-project.ps1`'s unguarded `git rev-parse` terminating before the manifest is written on a no-`.git` (ZIP) checkout (open-brain).**

**Six items from three consumers (yutraffic, open-brain, panoscribe) reporting against v3.0.3, plus Coder B's skill-side items in the same release.**

**A1 (yutraffic + open-brain).** `hooks/deny-secret-reads.sh`'s DENY text now names the matched token AND where it matched (`matched: "<token>" in argument <n>` for the Bash arm, `in the file path argument` for Read) instead of leaving a consumer to `grep -c 'Read(\.env' .claude/settings.json` for an explanation — two consumers were blocked within minutes of the hook shipping with no way to see why. A first draft pointed the false-positive remedy at "a script file, where the hook sees only `bash <path>`" and was rejected during review: that sentence is itself an evasion recipe against this exact guard (the hook scans the Bash COMMAND STRING; a script file's *contents* are not that string, so `bash audit.sh` containing `cat .env` would not be caught). The shipped remedy instead points at reading a config file with the Read tool, and a permanent suite row asserts the rejected phrasing never reappears. A SECOND draft's own added TEXT clause — "a literal secrets filename in any argument is enough, even when the command reads something else" — was caught at integration as FALSE against the hook's own source: the Bash arm is VERB-KEYED (`echo .env`, `ls -la .env` and `stat .env` are all 0, asserted), so any argument match is not enough. A deny message that misstates its own rule is worse than one that says nothing, because it is the artefact users reason from; the clause was removed. The replacement was then MEASURED rather than guessed: a consumer reproduced `echo 'Read(.env*) deny rules' && grep -c x settings.json` denying (2) while `echo .env` alone, `grep -c x settings.json` alone, `cat settings.json && echo hello`, and `ls -la && echo .env` all allow (0) — confirming both the reader-verb check and the secret-shape check scan the WHOLE tokenized command with no per-clause split, so a verb in one clause and a secrets-shaped token in another still fire together and a wrapper cannot hide the pairing across `&&`/`;`/`|`. Confirmed against the source before shipping, the deny text now states this shape explicitly (cross-clause matching is deliberate), and two permanent suite rows pin it: the cross-clause deny and a negative control where a reader clause carries no secret token.

**A2 (open-brain + panoscribe).** `hooks/run-gate.sh`'s `**Gate**:` extractor gets eight permanent marker-fixture rows (a real gate script that both writes a marker AND exits 1, so "ran and failed" is never confused with "never ran"). Five are CONTROLS that must never flip (an honest failing gate, a value with trailing `**Field**:` text, a bare-bash truncation shape, a double-star mid-value, and a `; true` tail — the last is deliberately an over-correction tripwire: it is the one row that goes RED if a future fix tightens the `**Gate**:` read into refusing any value containing `;`). Three rows exercise the actual regression: a trailing marker, with or without a `#`, in either field-name style (`**Gate**:` / `**Gate Command**:`), is part of the command once the read is anchored — restoring the pre-v3.0.3 greedy strip on a scratch copy flips exactly those three from (marker=1, artifact=0) to (marker=0, artifact=1: MINTED ON AN UNRUN SUITE) and leaves the five controls untouched.

**A3 (panoscribe).** `hooks/pre-commit-test.sh`'s `GATE_CMD_RAW` fallback extractor (the fifth site sharing the same anchored-grammar fix as v3.0.3's defect 3b) is now observable through its EFFECT rather than a new artifact field: a `**Gate**:` value that writes a marker file only if the WHOLE value runs, with the truncated tail (`true` alone) both exiting 0 and never writing it — the exact "looks fine, ran nothing" shape that hid this extractor's own defect. Zero hook change; the row does not depend on the thing it tests.

**A4 (panoscribe).** `hooks/run-gate.sh`'s header now documents that the TREE arm of `gate-before-merge`'s freshness check — the arm covering a rebase or amend that preserves content, which the SHA arm cannot — is defeated by any untracked file, because `tree` is computed via `git add -A` into a temporary index. Documented, not fixed: tracked-only hashing changes what the gate hashes and is a v3.1 design item.

**A5 (panoscribe).** All six `templates/*/PROJECT_CONTEXT.md` plus the root `PROJECT_CONTEXT.md` gain a one-line note next to the Gate field: join Gate command steps with `&&`, never `;` — `;` discards an earlier step's failure status, so `<real gate> ; <anything>` exits 0 and mints a pass artifact on a failing suite. No shipped default used `;` (verified before this change); this documents the trap rather than fixing a live default.

**A6 (open-brain).** `scripts/verify-template-consistency.sh` check 21 gains a reverse walk: every `hooks/**` file must have a same-named mirror in `user-level-reference/hooks/`, except an explicit `HOOKS_NO_MIRROR` allowlist (four entries: `enforce-delegation.sh`, `enforce-agent-contract.sh`, `agent-budget-warn.sh`, `require-skills-block.sh` — all project-team-model hooks with no meaning in a bare `~/.claude`). The new direction asserts NAME-PRESENCE only, not byte identity — this script is distributed to consumer repos via the sync-template skill, and a consumer's own project-owned "keep-mine" `run-gate.sh` may legitimately differ from the user-level copy on purpose; byte-comparing this direction would make every such consumer permanently red. A related finding: `retro-brief.sh` was previously unmirrored although it is machine-scoped exactly like the already-mirrored `retro-ledger.sh` (both key off cwd → project slug under the user's own `~/.claude/projects/`) — mirrored in this release rather than allowlisted, and a companion census (21c-2g) now asserts the two hooks' base-dir helper text stays byte-identical, since a divergence would make the brief silently read an empty ledger.

A verification note on how A2 itself was caught: a delete-the-guard verification grep with a backslash mismatch made both mutation checks silently SKIP while the suite reported all-passed; caught by reading the skip count on the first full run (945 with 2 skips), fixed and re-verified at 963/0/0 — the false-green shape these checks exist to prevent, found in the checks themselves. The durable rule: a suite's verdict is `passed == expected_total AND skipped == 0`, never `failed == 0`. A skip is a non-measurement wearing a green costume, exactly as an exit 127 is; asserting the EXPECTED TOTAL costs one integer and catches every silent-skip variant at once, including the ones not yet invented. `963/0/0` is a verdict; `all passed` is not, and neither is `0 failed`. The parser matrix already enforces this at release time (the node configuration asserts skip count 0 exact, the restricted configurations assert an in-band non-zero count), but Coder A's catch happened on a pre-matrix run — the rule applies to EVERY suite run, not only the matrix. No mechanical expected-total assertion is added to the gate in this release (scope freeze); it is a v3.1 item. Removing the offending string is a fix; excluding it is a standing exception that accumulates — the fix for a guard that fires is never to weaken the guard (panoscribe).

### Sync-template skill hardening — eight items from measured v3.0.3 consumer syncs

A new pre-step (§1b) refuses to sync from an untagged toolkit checkout, and when the drift is a docs-only descendant of a release tag with a byte-identical tracked template tree, records the TAG commit as `lastSynced` so the manifest label answers "which release am I on" rather than "which checkout sha did the server see" — the `describe` suffix is kept only when the template tree actually differs from the nearest tag (MM-Agent caught the sync about to record a docs-branch HEAD; penumbra's user rejected the resulting `v3.0.3-2-g5ce2d14` label on a sync that applied exactly v3.0.3). The step-2b planted-ignored-path control now appends with a leading newline and asserts the last pre-existing `.gitignore` rule is unchanged after restore — a `.gitignore` without a trailing newline made the old `>>` concatenate the control onto the last real rule, so the control reported "planted path not ignored" (the reassuring direction) while silently corrupting a rule for the check's duration (panoscribe). Step 4 defines merge correctness as placement AND presence: an added block must land under the same heading it sits under in the template — a `has_conflicts:false, dropped_lines:[]` merge placed the new Gate/Test comment 30 lines from the `**Gate**:` line it annotates, under `## Signal Plans` instead of `## Commands`, and every existing check passed; heading anchoring is used because the field line itself differs between template (`{{GATE_COMMAND}}`) and project, so an exact-match anchor finds nothing (yutraffic; the real three-way fixture ships under `scripts/fixtures/b3-placement/`, red on the misplaced merge, green on the correct splice). Step 6b compares tracked-ness against the manifest PLUS this sync's applied set, because a file applied in the same sync reads PRESENT-BUT-UNTRACKED until finalize writes the manifest (yutraffic). The `/tmp`-is-invisible-to-Windows-`python3` warning is generalised from step 2b to every bash→python handoff (panoscribe). Step 7b's version-label stamp is confirmed LOAD-BEARING against the server source — `template_finalize_sync` mutates only `lastSynced`, `version` and `files` and never writes `lastSyncedVersion`; a manifest that already shows the fields was stamped by a previous 7b (open-brain, panoscribe). A migration note states that verifying the retirement of the `Read(.env*)` deny rules trips the hook that replaced them — `deny-secret-reads.sh` judges the command TEXT, so `grep -c 'Read(\.env' settings.json` is blocked — and that the remedy for inspecting a non-secret config file is the Read tool, NOT a script file, which would be the exact bypass the hook exists to prevent (open-brain, yutraffic). And hook-file writes during `/sync-template` are documented as unrunnable while a live process polls Bash/PowerShell: the broad-matcher `gate-before-merge.sh` stays lock-held and the atomic rename fails `WinError 5` (MM-Agent, three times running) — the discriminating fact is that only the hook wired to the broad `Bash|PowerShell` matcher is lock-held near-continuously, so a consumer seeing four hook writes succeed and one fail should not read the failure as transient (MM-Agent). A fixture pushed without `-u` has no upstream set, so a bare `pull --ff-only` refuses for a reason unrelated to the rule under test and reads as a false regression — push `-u` on a fixture's first push, now the fourth named trap in the presync verification section (penumbra).

## v3.0.3 — 2026-09-04

**Twenty-five items from the v3.0.2 verification round, five consumer sessions reporting.** The through-line: *every gate in this repository was keyed on a FORM, and each finding is one more way a form fails to determine an effect.* This release closes the argv channel completely, replaces one blocklist with a classification, replaces a deny RULE with a hook, and — the item nobody predicted — fixes a gate that had been skipping its own suite since v3.0.0.

### 1. The argv prefix, complete over its channel

A gated git command is `[ENV…] git <globals> <subcommand> …`, and every global before the subcommand is now classified by ONE question: does it change what the command RESOLVES to? `-c` / `--config-env` (config), `--git-dir` / `--work-tree` (repo), `--namespace` (ref namespace — reads like a display option, moves the refs the merge decision is made from), `--exec-path` (which binaries run), `--no-replace-objects` (object resolution). Six inert globals are allowed by name (`--no-pager`, `-P`, `--paginate`, `--no-optional-locks`, `--literal-pathspecs`, `--no-lazy-fetch`); `-C` is allowed because the lib resolves it. **An unknown global is REFUSED** — a future flag cannot silently join the allow side. Environment assignments before `git` (`GIT_CONFIG=…`, `env GIT_CONFIG_COUNT=1 git …`) are refused for the same reason. This is complete over the config channel because `-c` is git-global-only: `git pull -c x=y`, `git merge -c`, `git push -c` all die with *unknown switch* (git 2.55.0, measured by a consumer), so there is no after-the-subcommand position to have a gap in.

### 2. The preceding-clause rule became a classification, not a blocklist

v3.0.2's list of mutating clauses was known-incomplete and said so. Clauses are now classed `inert` / `tracked` / `mover`; the gated arms simply do not run on an inert clause. The substitution, redirection and pipe exclusions are what keep that from opening anything — **no clause is inert in a command containing a pipe**, because `echo 'git merge …' | bash` executes.

### 3. The invariant, and a canary that can see a display read becoming a branch

The A6 arms carry a stated invariant, a declared consumer list, and a four-ancestry-state canary (behind / equal / ahead / diverged, with the starting state asserted). The census is an allowlist of git invocation shapes plus `grep -c '\.git/' == 0`, filtered to non-comment lines with a non-empty guard so an over-tight filter cannot pass vacuously. Run against v3.0.1's hook it goes **red**, which is what makes it a working control rather than a decoration.

### 4. FINDING 62 — both git gates were blind to the globals they did not list, and the commit gate was SKIPPING ITS OWN SUITE

`git -P merge feature/y` on a protected branch was **ALLOWED** on installed v3.0.2, on both gates, on four hosts. Root cause in `hooks/lib/git-cmd.sh`: `GC_GIT_PRE` tolerated only `-C` and `-c` between `git` and the subcommand, so any other global made the clause **not match as a merge/pull/push at all** and it fell through ungated — a fail-OPEN blind spot, not a refusal.

The third caller made it worse in a way no exit code can show: `git -P commit -m x` matched no commit segment, so `hooks/pre-commit-test.sh` **ran no tests and exited 0 in ~0 s**, indistinguishable from a green run. On a green suite both the skipped and the run case exit 0, and the `passed. (` marker is absent in the broken state AND in the fixed one, so neither channel discriminates. The channel that does is `.gate/last-precommit.json`'s `path` field: `no-commit-segment` before the fix, `test` after.

**One fix, in the lib** — `GC_GIT_PRE` widened to accept any unordered, repeatable sequence of globals, and the classifier moved in as `gc_global_options` so all three gates share it instead of carrying three copies. Consequence, stated because it is a real cost: `scripts/test-hooks-parser-matrix.sh` (~90 min) is MANDATORY before the tag, not background confirmation.

Two corrections found while building it, both kept: **`-P` is not refused** — it is inert, and refusing a flag IDEs pass unprompted is the shape that gets a guard switched off; and **repeated `-C` is cumulative and RELATIVE** — `git -C a -C b` resolves `b` from inside `a`, so "refuse more than one `-C`" would have failed the amendment's own want-0 row. Both have fixtures with siblings-versus-nested layouts.

### 5. The Test path's contract, and the artifact that outlives the hook

`.gate/last-precommit.json` records which path the hook took, its rc, and the working-tree hash it gated (computed exactly as `run-gate.sh` computes `tree`). A PreToolUse hook finishes before the tool runs and the harness drops non-blocking stderr, so nothing the hook PRINTS can place it relative to the command it gated. **Read it immediately after the commit, before any other tool call** — it is rewritten on every Bash call this hook sees in any git repository, which is inherent and not a defect.

Both gates now name their blind spot on the BLOCKED path: the commit gate says it ran your suite against the working tree as it stood a moment ago, not the tree the commit will contain; `no-push-main.sh` says it cannot see `remote.<name>.push` or `push.default`.

### 6. `**Test**: none` BLOCKED EVERY COMMIT

Measured on the shipped hook: `PRE-COMMIT: Running 'none'...`, 127 from the shell, refused. The field value that reads as *"I have no Test command"* was the one value that hard-blocked — and the release plan itself advised writing it. `none` is now the opt-out it looks like (case-insensitive, trimmed, backticks stripped), treated as an ABSENT field so precedence still falls through to the Gate path.

### 7. The Test/Gate trade-off, at the field

Every `templates/*/PROJECT_CONTEXT.md` carries the break-even inline: declaring BOTH means the Test runs on commit and the Gate does not, so no artifact is minted and every merge needs a separate `bash hooks/run-gate.sh`. Worth it only above roughly `gate_seconds / (gate_seconds − test_seconds)` commits per PR. Measure yours.

### 8. THE ACTUAL PROMPT SOURCE — six deny RULES, replaced by a hook

Six `Read(.env…)` entries shipped in `permissions.deny` of every consumer's project settings. Claude Code evaluates deny rules **before** the classifier, and a read-only command whose path is RELATIVE after a `cd` cannot be statically proven not to hit one — so the harness prompts (*"only you can approve running it anyway"*) and auto mode cannot approve it. Subagents in worktrees run `cd <worktree> && grep …` on nearly every read. **Every "auto mode is prompting" report this cycle was this**; the `autoMode.environment` and pause findings were real but secondary.

`hooks/deny-secret-reads.sh` replaces them on PreToolUse `Read|Bash`. A hook deny answers per call and does not trigger the static path check. `.env.example` stays readable. **Stated blind spot, with fixtures asserting it:** the hook sees a command's ARGUMENTS, not what an interpreter opens — `python -c "open('.env')"` and `git show HEAD:.env` are judged by the classifier's own credential rules, not here.

**Two root causes, told apart by their symptom.** (a) The six deny rules above — the prompt says *"a `Read()` deny rule is configured; only you can approve running it anyway"* and offers no "switch to auto" option. Consumers whose `settings.json` is PROJECT-CUSTOM must delete the six lines by hand; the sync skill will not do it for them. (b) `autoMode.environment` is **user scope** and applies to every project, so a repo-specific "Trusted repo" line there makes the classifier deny ordinary commands in every OTHER repo — symptom: a classifier denial in the transcript, and the pause after 3 consecutive / 20 total. `setup-project.{sh,ps1}` now print the generic snippet and `verify-user-level-drift.sh` compares `autoMode.environment` against the reference.

### 8b. The four verbs that read `.env` from inside the hook's own scope

A consumer measured `rev .env`, `dd if=.env`, `cp .env /dev/stdout` and `cat .e*v` all returning 0 against the new hook. The proposed remedy — deny any argv token naming a secrets file, regardless of verb — is the rule the hook's own header had already considered and **rejected**, because it denies `cp .env.example .env`, `git add .env` and `rm .env`, none of which are reads, and *a missed read is a gap; a denied write is a guard people switch off*. It stays rejected. The holes are closed inside the verb model: `rev` added to the reader list; operands read out of INPUT-shaped `key=value` keys (`if`, `*file`, `*input`, `*in`) so `dd if=.env` is seen while `grep --exclude=.env` stays allowed; a copy class (`cp`, `install`, `rsync`) denied **only** into `/dev/stdout`, `/dev/fd/1` or `/dev/stderr`; a transmit class (`curl -T`/`--data-binary @`, `scp`, `wget --post-file=`) because sending the contents off-machine is a read by another name; a case-insensitive match; and a stated **heuristic** for globs — under a listed verb, a `.e`-prefixed token containing `*`, `?` or `[`. Writes and exclusions have want-0 fixture rows so the rejected rule is asserted, not just argued.

### 8c. `git -C` resolution: a global option before `-C` made the repo invisible

**Since v3.0.1** (`hooks/lib/git-cmd.sh` is byte-identical across v3.0.1 and v3.0.2). A global option before `-C` — `git -c a=b -C <repo> merge`, `git --no-pager -C <repo> push` — made the shared lib return no path, so `gate-before-merge`, `no-push-main` and `pre-commit-test` judged the **payload cwd** instead of the named repo: exit 0 from an unprotected cwd, and 2 from a protected one by luck rather than by judgement. This is **separate from finding 62** above and has the same cause shape: that defect stopped the clause MATCHING as git; this one stopped the repo RESOLVING.

`hooks/lib/git-cmd.sh` now consumes every leading global until the first non-option token and folds every `-C` in argv order — absolute overrides, relative composes, measured against git 2.55.0 — and stops at the subcommand so `git commit -C <commit>` is never read as a directory change. The local `a6_repo_for` fold in `gate-before-merge.sh` is **deleted**: it fixed one of three callers and could not fix the order rule at all, which lived in the lib. The rule in precedence order: when the final folded path resolves it is judged **as git would resolve it** (relative composes, absolute overrides) — so `git -C <protected> -C <unprotected>` is allowed, because that is where git lands; the **strictest resolved candidate** is judged ONLY when the final path does not resolve; refusal only when **no** candidate resolves, naming the operand (`hook could not resolve -C <operand>`). A single `-C` into a missing directory keeps its documented exit 0. `--attr-source` joins the explicitly refused globals — it changes which tree gitattributes resolve from — instead of being caught by the unknown-global default.

**And a path containing `-C` inside a word made the local fold return empty** — the third defect in the same function, found only because one consumer's fixture reproduced while two others' did not, on the same machine. The deleted `a6_repo_for` extracted its operands with `sed 's/.*-C[[:space:]]*//'`, whose leading `.*` is greedy, so it cut at the LAST `-C` anywhere in the string. A scratchpad under `…/G--git-Yutraffic-Challenge/…` gave `hallenge/…/w` — a relative path that does not exist — `gc_resolve` fell back to the base, and the hook judged the payload cwd on **every** cell. The token walk that replaces it is insensitive to path content, and there are fixture rows on all three hooks using operands that carry `-C` inside a word (`Sub-Challenge`), `git` as a path component and inside a hyphenated name, and a directory named `merge`.

`scripts/test-hooks.sh` carries a labelled REGRESSION block for the multi-`-C` shapes that already passed via the local fold, order rows from **both** cwds on all three hooks, a two-globals row, the `git commit -C HEAD` control, and the strictest-wins / refuse pair. Reported by yutraffic, panoscribe and open-brain against 0d7806e.

`hooks/lib/` changed, so `scripts/test-hooks-parser-matrix.sh` is mandatory before the tag.

### 9. Sources, skill and setup

The `{{…}}` sweep, the `--scan` walker (0.37 s agent-classified versus 238 s / 2,003 files on the pre-fix walker), the form-3 whitelist, the unattended step-6 default, the auto-mode snippet in `setup-project.sh`, and a drift probe that compares `autoMode.environment` against the reference. A 0-file enumeration now WARNS rather than reading as clean — the no-op-indistinguishable-from-pass class, caught in the file being fixed.

### 10. Performance: the gates exit before doing any work on payloads that cannot be gated

A payload with no `git` token and no `gh pr merge` exits 0 before the lib is sourced. On the measuring host, gate-before-merge costs ~700 ms and no-push-main ~350 ms more per invocation than v3.0.2 (paired interleaved sampling, rotated order, 31 rounds, p<0.001 for both; magnitudes approximate, see IQRs in the verification record) — the security fixes in this release cost more than the 33c909e interim measured; no-push-main roughly doubled its delta. Not a release gate for v3.0.3; profiling both hooks is a v3.0.4 item. A raw-payload pre-parse grep was rejected as unsound (a JSON-escaped newline puts `n` immediately before `git`); the exit reads `GC_CMD` after the parse and before the first git subprocess.

### 11. The reported bracket-path bypass was a fixture artifact — bracket paths are gated like any other, asserted

A `-C` operand whose path contains `[`/`]` was reported to bypass all three git hooks. Re-measured with a valid fixture: the earlier repo was built via `git clone` INTO a bracket-named destination, which git-for-windows creates under an MSYS-converted name the shell's own literal string cannot address, so the fixture repo was never reachable by the path the test asserted against — the same "repo without commits (reachable at that path)" trap as other findings this release. Built instead with `mkdir` + `cd` into the directory + `git init` with no path operand, `w[1]`-style paths are gated identically to a non-bracket control on all three hooks, single and double `-C`, both fold orders, with the unprotected-target mirror at 0 — rows added to `scripts/test-hooks.sh` under `(A6.bracket)`. `hooks/lib/git-cmd.sh` is unchanged.

### 12. FINDING 63 (round 2) — `gc_push_args`'s greedy fallback discarded the refspec it was reading

The primary `sed` in `gc_push_args` permitted at most one `-C`; a double `-C` failed it, and the fallback (`sed -n 's/.*\bpush\b//p'`) stripped GREEDILY through the LAST word-bounded `push` in the segment — which any trailing token merely CONTAINING "push" as a whole word carries (`--push-option=ci-skip`, `--receive-pack=/x/push`, `-o push-me`, or a refspec branch literally named `feature/push-fix:main`). Measured: from an unprotected cwd, with the target repo on a FEATURE branch (main protected), `git -C /tmp/other -C <P> push origin other:main --push-option=ci-skip` returned rc=0 through `no-push-main.sh` — a real push landing on protected `main`. With the target checked out to `main` the row already returned 2 (the current-branch fallback caught it by luck, not by reading the refspec), which is why the fixture needs the target OFF `main` to fail at all — proved by re-running the same row with the target on `main`: still 2, both before and after this fix. `gc_push_args` is rewritten to walk the token stream POSITIONALLY (the same global shapes `gc_dash_c_list`/`gc_global_options` recognise), returning everything after the FIRST token that IS EXACTLY `push`; the greedy fallback is deleted, not repaired. An unrecognised bare word is SKIPPED rather than aborting the scan — this keeps covering the quoted-path-with-space shape (`git -C "C:/a b" push …` word-splits into `-C`, `C:/a`, `b`, `push`, …) the deleted fallback used to catch, now proven by a regression row rather than by construction alone.

### 13. FINDING 64 — the `-C` resolver was a strict SUPERSET of git's unresolvable set: a silent bypass pre-existing since v3.0.0, and a false refusal new in this release

The hook receives the command PRE shell-expansion. `gc_resolve`'s absolute arm (`/*|[A-Za-z]:[/\\]*`) never matched `~/…` or `$VAR`, so those took the relative arm, `[ -d "$base/~/repo" ]` was false, and the operand fell back to `<base>` — while the REAL shell expands `~`/`$VAR` before git ever sees them and git resolves the true target. **This half is PRE-EXISTING, not new to this release: `gc_resolve` is byte-identical back through v3.0.0.** `git -C ~/protected push`, judged against the wrong (payload-cwd) repo, has landed silently in the real protected repo since v3.0.0, with no message at all — the single-`-C` case was never even reached by the multi-`-C` refusal check (`gc_dash_c_unresolved`'s old `>= 2` guard), so nothing in that machinery could have caught it either.

The **other** half is new to THIS release: v3.0.2 had no `gc_dash_c_list`/`gc_dash_c_unresolved` at all — that machinery was added earlier in v3.0.3 (item 8c/finding 63) to fold repeated `-C`. Once it existed, a double-`-C` `~`/`$HOME` command that git executes fine (`git -C ~/a -C ~/b commit`) was refused outright, because neither operand matched the old absolute-path test — a FALSE refusal this release itself introduced.

**The fix is a three-class operand classifier** (`gc_classify_c`, applied to BOTH `gc_resolve` and `gc_dash_c_unresolved`, single- and multi-`-C` alike — the old `>= 2` guard on the refusal check is gone, replaced with "no `-C` at all → no refusal", the correctness condition its removal now depends on):

```
#   1. When the FINAL folded path resolves, it is judged AS GIT WOULD RESOLVE
#      IT — relative composes, absolute overrides. `git -C <protected>
#      -C <unprotected>` is therefore judged as the UNPROTECTED repo and
#      allowed, because that is where git lands. There is a want-0 fixture row
#      for exactly that, labelled "git semantics, not strictest".
#   2. Only when the final path does NOT resolve is the strictest RESOLVED
#      candidate judged: gc_resolve keeps the last resolved partial, so
#      `git -C <protected> -C nope` is judged as the protected repo. Git will
#      fail on its own anyway, so nothing lands either way.
#   3. Refusal only when NO candidate resolves at all. That is the
#      cannot-determine case, and a fail-closed gate refuses it, naming the
#      operand.
```

Class 1 (literal path, existent or not) keeps the documented `[ -d ]` test and the pre-existing exit-0 fallback on a single `-C`. Class 2 is resolvable by STRING SUBSTITUTION ALONE — no eval, no unquoted `~`, no `$(...)`, no `sh -c`: `~` / `~/…` substitutes this hook process's own `$HOME`; `$HOME`/`${HOME}`/`$USERPROFILE`/`${USERPROFILE}` substitute the matching value from the hook's own environment (a user property, identical across the hook and the payload's shell); `$PWD`/`${PWD}` substitute the PAYLOAD's cwd (`<base>`, already passed to every caller) and are NEVER read from the hook's own `$PWD` — the hook runs where the harness started it, not where the command runs, and reading the hook's own `$PWD` would reintroduce the exact bypass this fix closes while looking like a resolved answer instead of a visible fallback. Class 3 (cannot-determine) is anything else carrying `$`, `` ` ``, `$(`, `<(` or `>(`, PLUS `~user/…` — and **keys on the PRESENCE of the metacharacter, not on whether it would actually expand**: the hook payload does not carry which shell ran the command, so "would this resolve" is unanswerable from here, but "does this look like something only a shell could resolve" is. Under bash `~` expands (the bypass this closes) and refusing an unresolvable one is correct; under PowerShell `~` is literal and git fails on its own, so refusing it there is harmless — refusing something that would have failed anyway. `%VAR%` (cmd.exe style) is deliberately left OUT of class 3: neither bash nor PowerShell expands it, git fails to chdir into the literal string, and that is the documented class-1/single-`-C` fallback, not a new case.

The class-2 fix removes BOTH halves at once, and a partial upgrade is a real, if narrow, regression worth naming: a v3.0.2 consumer upgrading to a v3.0.3 WITHOUT the class-2 fix would trade a silent bypass for a noisy false refusal on ordinary `~`/`$HOME` multi-`-C` commands — strictly safer, and visibly worse for daily use, tolerable only because the deny text says "if git can, pass an absolute path." With the class-2 fix, neither.

**Known limitation:** the segment splitter strips quote characters before classification, so a single-quoted `'~/path'` `-C` operand is classified like a bare `~/path` — it resolves and gates a command git itself would reject as a literal. An over-block in the safe direction, not a bypass; observed independently by three consumers.

### 14. `pre-commit-test.sh` called `gc_repo_for` with no preceding unresolved-`-C` check, and four `**Field**:` extractors were greedy

(a) Unlike `no-push-main.sh` and `gate-before-merge.sh`, `pre-commit-test.sh` resolved the commit's repo via `gc_repo_for` with nothing checking whether the `-C` fold was even resolvable first — a fold this hook could not resolve fell back to the payload cwd and ran the WRONG repository's Test command instead of refusing. `gc_dash_c_unresolved` (now class-aware per item 13) is wired in at the same position the other two gates use, immediately before `gc_repo_for`; a refusal records `"path":"unresolved-c"` in `.gate/last-precommit.json` and prints the cannot-determine text when the reason is class 3, the existing "could not resolve" text otherwise.

(b) Four `**Field**:` extractors (`hooks/lib/git-cmd.sh`'s `gc_protected_branches`, `gate-before-merge.sh`'s `**Gate**` read, `pre-commit-test.sh`'s `**Test**` and `**Gate**` reads) stripped the field label with a leading `.*` in their `sed`, which is GREEDY: a value that itself quotes the field's own label a second time (`- **Gate**: echo "the value quotes **Gate**: again here"`) had everything up to and including the SECOND occurrence stripped, silently truncating the extracted command to `again here"`. All four are now anchored at `GC_KEY_PRE` — the same tolerant line-start prefix (optional BOM, optional list marker) their paired `grep` already uses to FIND the line — so the finder and the extractor agree on one grammar and only the true leading marker is ever consumed.

(c) A fifth `**Gate**:` read site, `hooks/run-gate.sh:101`, kept the greedy `.*` that 3b removed from the other four — the gate ORCHESTRATOR, so a PR-editable Gate value containing the marker twice truncated the command the gate runs; a value ending `&& echo **Gate**: true` would have minted `.gate/last-pass.json` on an unrun suite. Found by a consumer, then the whole repo was enumerated by two independent methods (marker+paired-sed search, and greedy-strip-shape search, plus non-sed and PowerShell-reader checks across hooks/, scripts/, user-level-reference/, templates/ and the root setup scripts): this was the only surviving greedy read; the setup scripts only write the field. `run-gate.sh` now joins the pinned hash set in every verification. **This was live on shipped v3.0.2** — `run-gate.sh` at v3.0.2 (60e4b0d) is the same greedy read (sha256 `2e3db0da…`, measured by a consumer against their installed copy), so consumers on ≤v3.0.2 carried this gate-skip alongside the push-argument and `-C`-resolver bypasses: four live defects, not three. The defect is specifically that a Gate value could DISPLAY one command and EXECUTE another — a value shaped `bash real-gate.sh # **Gate**: true` reads as an honest gate command in review, but the greedy sed stripped through the trailing marker and ran `true`; the anchored read closes that gap. A Gate value that honestly reads `bash real-gate.sh ; true` still mints a pass artifact after the real gate ran and failed — that is the field being an executable shell command by design, visible in the diff, and unchanged by this fix, not a residual instance of the same defect.

### Deferred, named — finding 59: the Test path has no terminal arm, and that is deliberate

The plan asked for one. Three shipped guards forbid it, and they are not oversights: census **21c-2h** in `verify-template-consistency.sh` (which reads THIS repo's own `**Test**`, so it blocks the fixing commit) and fixtures **R5f** arms 1–2 + **R5g**, which assert the retryable wording and `check_nomsg "cannot succeed as configured"` on exactly this rc. Their reason, in their own text: a 78 from an arbitrary consumer command is a child's number with no provenance. The plan's cited line range was the run-gate FALLBACK branch, which has had the arm since v2.2.5; the real Test path is the `eval "$TEST_CMD"` boundary. The corrected contract, as shipped:

| path | rc | v3.0.3 behaviour | why |
|---|---|---|---|
| Test (`eval "$TEST_CMD"`) | 0 | commit allowed | — |
| Test | 1 | BLOCKED, *"re-run it and fix"* | an ordinary failure is retryable |
| Test | 78 | BLOCKED, *"re-run it and fix"* — **not** terminal | 78 from an arbitrary consumer command has no provenance; R5f/R5g assert this wording |
| Gate (`run-gate.sh`) | 78 | BLOCKED, *"cannot succeed as configured"* | the 78 came from the toolkit's own program |

**v3.0.4 carries the principled fix:** export a `RUN_GATE_TERMINAL` marker across the Test eval and clamp on `rc == 78 && [ -f "$marker" ]`. R5f/R5g stay green under it (their `exits78.sh` never touches the marker), which is strong evidence it is the intended shape. Keying on the marker alone was rejected as *doing the forbidden thing while evading the instrument*.

### Downstream migration

1. **`settings.json` customisers must port the matcher change by hand.** If your project `settings.json` is PROJECT_CUSTOM (a dotnet build hook, for example), the sync will not touch it. Do it in this order: **(a) ADD the hook entry FIRST, (b) THEN delete the six `Read(.env…)` lines.** Deleting first leaves you unprotected until the hook is wired; adding the hook while leaving the rules in place keeps the prompts. The entry to paste, copied from the template:
   ```json
   {
     "matcher": "Read|Bash",
     "hooks": [
       {
         "type": "command",
         "command": "bash \"${CLAUDE_PROJECT_DIR:-.}/hooks/deny-secret-reads.sh\"; c=$?; if [ \"$c\" = \"127\" ]; then echo 'HOOK SCRIPT MISSING: ${CLAUDE_PROJECT_DIR:-.}/hooks/deny-secret-reads.sh -- secrets protection offline. Check that hooks/ exists at the project root.' >&2; exit 2; fi; exit $c"
       }
     ]
   }
   ```
   and the six lines to delete from `permissions.deny`:
   ```json
   "Read(.env)",
   "Read(.env.local)",
   "Read(.env.*.local)",
   "Read(.env.production)",
   "Read(.env.staging)",
   "Read(.env.development)",
   ```
   **Keeping the six rules — and the prompts — until you have installed the hook is a valid choice**, not a migration you are behind on. The rules protect the right files; what they cost is auto mode.

   `deny-secret-reads.sh` is NEW in v3.0.3 — it did not exist in v3.0.2. It is NOT a drop-in replacement for a `Read(.env*)` deny rule you already have: until you sync AND verify the hook is present and wired in `settings.json`, removing your `Read(.env*)` denies leaves a gap, not a redundancy. Order: sync, verify installed and registered, measure it, then consider whether the `Read(.env*)` rules are redundant.
2. **Globals before a gated `pull` / `merge` / `push` are refused** unless they are one of the six inert ones or `-C`. Set them in configuration in a separate call. The DENY text names the option it refused.
3. **Step 9 of the sync skill is now TWO calls.** Edit in one tool call; `git add` + `git commit -F <file OUTSIDE the repo>` in the next. The commit hook is PreToolUse and hashes the working tree BEFORE the call runs, so a mutation batched with the commit is gated in its pre-mutation state and the artifact then describes the parent's tree.
4. **Read `.gate/last-precommit.json` immediately after the commit**, before any other tool call. It is rewritten on every Bash call this hook sees in any git repository.
5. **The Test/Gate break-even is at the field** in `PROJECT_CONTEXT.md`. `**Test**: none` is now an opt-out rather than a command; before v3.0.3 it blocked every commit.
6. **`autoMode.environment` must be generic.** A repo-specific line there makes the classifier deny in every OTHER repo (58 denials across 11 sessions, one repo contributing 50). `scripts/verify-user-level-drift.sh` now compares it against the reference. And the part that reads as a config problem when it is a counter — **verbatim from the docs**: *"if the classifier blocks an action 3 times in a row or 20 times total, auto mode pauses and Claude Code resumes prompting. Approving the prompted action resumes auto mode. These thresholds are not configurable."* A session that hit the bad environment stays paused until one prompt is approved, and re-pauses within three blocks if it still holds the old environment in memory. **Restart the session**; do not re-edit the settings.

### Delete-the-guard

Arm-specific, on the integrated tree. Any arm-specific zero would stop the release; there is none.

| arm deleted | rows that flip | direction |
|---|---|---|
| T1 classifier → `ok` | 26 | all 2 → 0 (22 A6.9 + 4 A6.8) |
| T2 inert category removed | 9 | all 0 → 2 |
| T2 substitution / redirection / pipe exclusions | 11 | all 2 → 0 |
| T3 canary against v3.0.1's hook | RED (`merge:any-target` rc 0 in EQUAL+BEHIND, 2 in AHEAD+DIVERGED) | the census also goes red — a working control |
| finding-62 lib fix (`GC_GIT_PRE` widening reverted alone, `gc_global_options` kept) | **35** | all 2 → 0: A6.8 ×1, A6.9 ×14, A6.13 ×9, A6.13/NP ×3, A6.13/PCT ×6, A6.12 ×1, PCT8 ×1 (`path` reads `no-commit-segment`) |
| Task 4 artifact stubbed | 7 | — |
| Task 4 blind-spot paragraphs removed | 2 | — |
| `hooks/deny-secret-reads.sh` → `exit 0` | **11** | all 2 → 0, entirely within the DSR arm |
| Task 4 terminal branch | **VOID** | not shipped, not fabricated |

The T1/T2 arms were measured before the branches were integrated and are reported as measured; the finding-62 and DSR arms were measured on the final tree. **Shared rows: none.** The T2 inert arm and the T2 exclusion arm have zero overlap — the partition the amendment asked for — and the DSR arm overlaps nothing.

The `-c` DtG behaviour is PER-HOOK, not a shared property: on `gate-before-merge.sh` the `-c` classifier sits inside the `gc_on_main` protected-branch condition, so it flips under a fold stub; on `no-push-main.sh` it precedes resolution, so it does not — "the `-c` rows never flip" is true of `no-push-main.sh` only.

### Field coverage — what this release does NOT exercise

- No PowerShell payload is gated by `deny-secret-reads.sh`: it is registered on `Read|Bash`, as the plan specifies. A PowerShell `cat .env` is judged by the classifier alone.
- The hook reads arguments, never an interpreter's file handles. Interpreter reads and `git show HEAD:<path>` are out of scope by decision, with fixtures pinning the boundary.
- **The Bash arm's reader-verb list is an ALLOWLIST and is therefore known-incomplete**, stated in the hook and pinned by a fixture: an unlisted reader (`perl -ne print .env`) passes. Adding verbs is cheap; the inverse rule ("deny any matching token unless the verb is provably inert") was considered and rejected, because it denies `cp .env.example .env`, `git add .env` and `rm .env`, none of which are reads. A missed read is a gap; a denied write is a guard people switch off.
- `templates/rust-tauri/PROJECT_CONTEXT.md` has no plain `**Test**` field (`**Test (backend)**` / `**Test (frontend)**`), so that variant is always on the Gate path and the `none` opt-out never applies to it.
- The EOL census (check 33) reads BLOBS. In this repository `.gitattributes` (`* text=auto eol=lf`) normalizes on `git add`, so a CRLF blob can only be produced by bypassing the filters — which is how the control was built. Every one of the 208 tracked text blobs is already LF: **the plan's "normalize the six CRLF `PROJECT_CONTEXT.md` files" was a no-op on this tree, and the check is what says so.**

## v3.0.2 — 2026-09-03

**Two measured bypasses of the A6 protected-branch gate, both reproduced end-to-end on a Gate-bearing fixture with controls in the same repo.** Both have the same shape, one premise further out each time: *a gate that keys on the FORM of a command is only as sound as the assumption that the form determines the effect.*

### 1. A6.2's catch-up exemption trusted a ref anyone can write — DELETED

v3.0.1 allowed `git merge --ff-only <this branch's configured upstream>` on a protected branch when HEAD was already an ancestor of it. Measured, two ungated calls:

```
CONTROLS  git merge feature/x    verdict 2      git push origin main   verdict 2
STEP 1    git update-ref refs/remotes/origin/main <sha>   verdict 0   UNGATED
STEP 2    git merge --ff-only origin/main                 verdict 0   ALLOWED
          EXECUTED, landed "rogue: never gated, never reviewed" on main
          branch config UNTOUCHED; main@{upstream} still read origin/main
```

**The exemption resolved the ref by NAME and trusted its VALUE.** Every configuration read came back honest, so the state check that answers item 2 does not answer this one.

**Proving the ref FRESH is not available and was not attempted.** `git update-ref -m 'fetch origin: fast-forward'` forges any reflog message a check could match; the log is a file that can be removed; and **a fresh clone has no `.git/logs/refs/remotes/origin/main` at all**, so a freshness check fails closed on every new clone. So `git merge` on a protected branch is now gated with no exemption but `--abort` / `--continue` / `--quit`, which land nothing and whose refusal is why v3.0.1 exists.

**No capability is lost, and the reason is the contrast measurement:** poison `origin/main`, then `git pull --ff-only`, and the ref is back to `init` with HEAD unmoved — **the pull's own FETCH restored it before merging.** The property cited in v3.0.1 as the reason no pre-fetch check on `pull` could be sound is the property that makes `pull` the safe catch-up route.

### 2. The one ALLOWED pull form targeted an upstream it never read

The hook's own message said refspec-free `git pull --ff-only` *"targets the configured upstream by construction"*. `branch.<cur>.merge` is re-pointable and re-pointing is ungated on both gates:

```
git branch -u origin/rogue main   verdict 0   (also --set-upstream-to, and the raw config route)
git pull --ff-only                verdict 0   -> HEAD MOVED, a whole foreign branch landed on main
```

The pull arm now compares **NAMES** — a local config read, offline, sound before the fetch:

- refspec-free `--ff-only`: allowed only when `branch.<cur>.remote` is set **and** `branch.<cur>.merge` is exactly `refs/heads/<cur>`.
- `--ff-only <remote> <branch>`: allowed when there are exactly two operands, neither carries a `:`, and `<branch>` is the current branch.

The second form was **gated** until now, and a consumer reported it as a false positive: it carries both the fast-forward guarantee and an explicit same-name refspec — **strictly more provably safe than the form that was allowed.** Their report's harmless half turned out to be the sound form; the half they called safe was the bypass.

### 3. No clause — and no inline option — may move what a gated clause resolves to

The name comparison in item 2 reads mutable config, so a same-call re-point defeats it, and **v3.0.1's ordering rule does not reach it: that rule is keyed on checkout TARGETS, and `git branch -u` is not a checkout.** A gated `pull`/`merge`/`push` is now refused when an earlier clause runs `git branch -u|--set-upstream-to`, `git config …branch.*|remote.*`, `git update-ref`, `git fetch` with a destination refspec, or `git remote set-url|remove|add` — **or when the gated invocation itself carries `-c`, `--config-env`, or a `GIT_CONFIG_*` env prefix.**

That last one needs no chaining at all, which is why a rule about *preceding* clauses cannot cover it:

```
git -c remote.evil.url=<other> -c remote.evil.fetch=+refs/heads/*:refs/remotes/evil/* \
    -c branch.main.remote=evil pull --ff-only
  -> rc=0, Fast-forward, "ROGUE never reviewed" on main
     branch.main.merge on disk still read refs/heads/main
```

Item 2's comparison **passes** there: the merge ref is honest and the content came from a different remote. It is written as *any inline config on a gated invocation*, not a list of keys, so a new key cannot silently join it. **The honest cost:** a benign `git -c core.pager=cat` on a gated command is refused, and the DENY message says to re-run without the `-c`.

> **THE BLOCKLIST IS KNOWN-INCOMPLETE AND SAYS SO IN THE CODE.** Four resolution inputs (`branch.*.remote`, `branch.*.merge`, `remote.*.url`, `remote.*.fetch`) times at least four mutation channels — and worse, **the same channel behaves differently per key**: `-c branch.main.merge=…` fails because that key is MULTI-VALUED (git dies with *"Cannot fast-forward to multiple branches"*), while `-c branch.main.remote=…` replaces cleanly and lands foreign content. Item 2's key is protected incidentally, by that key's multi-valuedness, not by the check. **The cell matters, not the row or the column**, so no enumeration of keys and channels is sufficient. The sound shape is the inverse — allow a multi-clause call only when every preceding clause is on a small proven-inert allowlist (`cd`, `echo`, `printf`, `ls`) — and it is deliberately **not** in this release, because it would gate `git checkout feature/z && git merge feature/y`, which v3.0.1 shipped on purpose and a consumer measured working. Queued, not snuck in.

### 4. A `--config-env` clause did not match as a git subcommand at all

Found while writing item 3's fixtures, and it is a separate cause with the same symptom: `hooks/lib/git-cmd.sh`'s `GC_GIT_PRE` allows `-C <path>` and `-c <k>=<v>` between `git` and the subcommand **and nothing else**, so `git --config-env=… pull --ff-only` matched no arm, skipped the entire pull path, and fell through **ungated for a reason unrelated to inline config**. Compensated at the call site (`a6_is_git_sub`), exactly as v3.0.2's redirect strip compensates for `gc_has_refspec`: **the lib is untouched**, because editing it obliges the ~90-minute three-parser matrix run.

### Known gap, deliberately deferred

`git --git-dir=<other>/.git --work-tree=<other> merge feature/x` run from a **non-protected** cwd operates on a repo that is on a protected branch, and the gate reads the cwd's branch. Measured verdict 0, with `git -C <other> merge feature/x` as the paired control at verdict 2 — **`-C` is resolved by `gc_repo_for`; `--git-dir` is not.** The distinction is not "flags that retarget", it is **"flags that retarget AND ARE NOT RESOLVED"**. Pre-existing since v3.0.0, not a regression introduced here, and closing it properly needs a rule outside the protected-branch arm (the arm never runs, because the cwd is not protected) — so it is queued rather than rushed in untested.

### Downstream migration

**`git merge --ff-only origin/main` on a protected branch is now GATED.** If that is how you catch a protected branch up after a PR merge, switch to:

```
git pull --ff-only
```

It is safe where the merge is not, and the difference is mechanical rather than stylistic: **the pull fetches before it merges**, so it re-reads the tracking ref from the remote instead of trusting whatever is in `.git/refs`. `git pull --ff-only origin <current-branch>` is also allowed now, and was not before.

Two smaller behaviour changes to expect:

- `git pull --ff-only` is refused when this branch's upstream config does not name itself. Check with `git rev-parse --abbrev-ref <branch>@{upstream}` — anything other than `origin/<branch>` means that repo had no pull gate on its protected branch before this release.
- A gated command carrying `-c`, `--config-env` or a `GIT_CONFIG_*` prefix is refused, benign settings included. Re-run without it.
- `scripts/probe-a6.sh`'s expectation table changed with the gate: `git pull --ff-only origin <current-branch>` now expects ALLOWED, and the upstream catch-up merge carries a fixed BLOCKED instead of no expectation. **Take the v3.0.2 probe with the v3.0.2 hook** — the v3.0.1 probe run against the v3.0.2 hook reports `<-- DIFFERS` on two rows whose verdicts are correct, and exits 1. That mismatch is what turned the toolkit's own gate red on this release's first run.

Copy `hooks/gate-before-merge.sh` to `~/.claude/hooks/` as usual (`user-level-reference/hooks/` is the copy source and is updated in lockstep).

## v3.0.1 — 2026-09-02

**The follow-up to v3.0.0's own deletions.** Every item here is an *instrument answering a question next to the one asked* — defect class 1 of the three this programme keeps producing — and one of them is the inverse of all the others: it fails toward **refusal**, which reads as the safe answer.

### 1. 6d's form-4 grep SELF-MATCHES — a false positive that blocks a correct deletion

`grep -l <name> .claude/agents/*.md` includes **the file under test**, which matches its own `name:` frontmatter. So **every retired agent reports as "still referenced", every time**, and the deletion the sweep exists to authorise is blocked by the sweep. The form-4 grep now excludes the agent's own file.

**The polarity is the point.** Everything else in the skill fails toward *proceeding*; this one fails toward **refusal**, and refusal reads as the careful answer. A consumer sees the sweep catch something, stops, and concludes it caught something real. It caught the file it was asked about.

> **Uniformity across independent subjects is evidence about the INSTRUMENT, not the subjects.** The consumer's first pass reported **all three** retired agents as still referenced, and they looked twice for exactly that reason — *"too tidy; one would have looked plausible."* Three independent agents with independent reference sets do not agree by coincidence. `reported-by: penumbra / v3.0.0`

**Also in 6d, three things the sweep could not previously say about itself:**

- **The report is now PER FORM, with a probe count from a different source** (`5 -> 0 sites across 5 forms x 3 names (15 probes)`). `0 -> 0` beats `0 hits`, and is still not enough: neither distinguishes *ran and found nothing* from *did not run*. The probe count derives from the INPUTS, so it cannot go quiet when the search does. **Per-form is not close, and the reason is form 3** — a total of 5 proves *a* sweep ran, but forms 1, 4 and 5 account for all five hits by themselves, and form 3 (the keep-mine `CLAUDE.md` routing table) is **the form 6d exists for** and **the only one carrying `--include` flags**, the defect class that has already landed twice. A silent form 3 under a nonzero total is a false clean on the exact failure mode. A **non-zero residual in keep-mine files is the EXPECTED outcome**, not a failed sync, and is reported separately rather than folded into the delta.
- **The five forms are EXHAUSTIVE BY DESIGN — a sixth arm is a regression, not extra safety.** A consumer added a bare-name grep **having just read the 28:1 noise warning three paragraphs above**, and got 9 benign hits. Their framing: *"I was not being careless, I was being thorough."* **Thoroughness is precisely what the shape-keyed design defends against.** A believed sixth binding form is a finding to report, not an arm to add.
- **New invariant I3** — when `TEMPLATE_DELETED` is non-empty, no write in steps 3, 4, 5 or 6b happens until the 6d **baseline** sweep has been captured. A delta needs a *before*, and there is exactly one moment to take it. Written as an invariant rather than a step 2c or a two-phase 6d: **a two-phase 6d cannot work** (a reader reaches 6d after step 3, so its "before" phase executes after the change it baselines), and an ordering rule *"silently degrades the next time a step is inserted or renumbered — which is precisely how this bug arose"*, in I2's own words. Checked at the first write, like I2, and gated on a non-empty deleted set so an ordinary sync pays nothing.

### 2. Step 2b's backup path is UNFINDABLE on Windows — the copy worked, the report lied

`/tmp` is **drive-relative** on Windows. Step 2b runs from Python; with `TMPDIR` unset, `os.path.abspath('/tmp/template-sync-backup-…')` resolves against the **current drive** and yields `G:\tmp\…`, which is not MSYS `/tmp`. **The copy succeeds. Only the reported path is wrong** — and a consumer's own `diff` against that path failed.

Step 2b's entire contract is *"name the backup directory in the sync report so the user can find it without asking"*, on **the one step whose job is protecting unrecoverable files**. A user told `/tmp/...`, who looks there and finds nothing, concludes **the backup did not happen**.

The step now derives the temp root explicitly (`os.environ.get("TMPDIR") or tempfile.gettempdir()`, never a bare `/tmp`) and prints `os.path.realpath(...)` — the path that was actually written, not the expression that produced it. The step-8 report template says so too.

> **Same class as the `\r`-in-`check-ignore` and the `which`-resolved `bash -n`: a shell idiom means something different one layer over.** All three fail without an error; all three are caught by printing what was used rather than what was written.

### 3. The RETRO ledger — the LEDGER IS THE RECORD, the BRIEF IS THE VIEW

Two defects, and **the fix is not the obvious one.**

`hooks/retro-ledger.sh` incremented `errors` **before** the budget/blocks split, so `if (errors === 0) return` never suppressed a budget-only spawn and, worse, the headline field counted a liveness ceiling as a failure. Measured on one consumer: **30 rows, every one a budget warning, zero real failures.** `hooks/retro-brief.sh` then ran `tail -n 10` over **cumulative** rows under a heading promising "the last 10 subagent-failure entries" — one long-running agent held **11 of 30** rows and hid three of the four agents.

**⚠ The ledger does NOT stop emitting the row, and that is deliberate.** Suppression would mean a budget-only agent produces **no row at all**, so a consumer grepping an agent id sees rows *disappear* — and **disappearing rows read as "clean", not as "changed."** A silent negative traded for a noisy one. So the ledger keeps recording everything it observed (`budget=2 | errors=0` is now a real shape, and `errors=` no longer counts ceilings), and the **view** filters.

**⚠ And the filter is keyed on NEITHER `errors=` NOR `budget=` alone.** The measured row `dead=[Bash,Edit] | budget=0 | errors=2` had a **fabricated** errors count and an **exactly true** `dead` list, and it is the field that produced two real defect reports. Either filter would have dropped precisely that row. **`dead=[...]` is surfaced on its own merits: a grant gap is not a failure — the agent completes and silently delivers something weaker.** A row is dropped only when it is budget-only in every field.

The brief also **dedupes by agent id, last row wins, before tailing**, and its heading now says what the view actually is. The true positive that was already working — `blocks=[gate-before-merge.sh] | budget=0 | errors=1` — is unchanged: the field that matters was always correct; only the headline lied.

Fixtures assert the **property**, not the implementation: a budget-only spawn **still produces a ledger row** while **not** appearing in the brief. Two-sided in one run, because `retro-brief.sh` is fail-open — an `awk` error empties its output entirely and a lone absence assertion would pass on that.

### 4. Check 32 — no live doc names a retired agent. This is 6d pointed at the repo that ships 6d

Every stale reference this release found is **6d's own form 3, one tree over**. 6d scopes to a *consumer's* project tree; **nothing scoped to the toolkit's own `docs/`**, and `verify-user-level-drift.sh` cannot help — it compares against the released **tag**, so a user-level file naming a retired agent reports **0 drift, because the tag names it too.** The probe works; it answers a different question. That is also how `SKILL.md`'s step 9 shipped v3.0.0 still listing `test-writer` among the worktree-isolating agent types — **6d form 3, in the file that defines 6d.**

Three v3.0.0 docs were red on arrival and are fixed **per their kind**: `docs/hook-enforcement-ideas.md:102` is a live edge-case table and was corrected outright; `docs/workflow-audit.md:80` and `:82` are numbered findings that were **true when written** and are **annotated, not rewritten**, or the audit stops being a record of what was found.

**It is not a bare-name scan**, for the reason 6d already established: `AGENT_TEAM.md`, the CHANGELOG and the skill name retired agents **legitimately**, to document the retirement, and a bare-name scan flags all of them and reproduces the 28:1 noise. A line passes when it carries a retirement **marker** (`retired`, `absorbed`, `formerly`, or a version string). **The retired set is explicit in the script, never inferred** — an inferred set is a second thing that can silently go empty, and an empty retired set makes every line pass while the check reports green having measured nothing. **Its polarity is stated in the comment: it fails toward FLAGGING.** A false positive costs one look; a false clean ships a document routing someone to a deleted agent. If it gets noisy, add the marker — do not loosen the matcher.

**Scope is `docs/**` AND `user-level-reference/**` (26 docs), because that is where the motivating case lived.** The reference that proved the gap existed was step 9 of `skills/sync-template/SKILL.md`, and a first cut scoped to `docs/` alone **could not see it** — a check blind to its own motivating case is the adjacent-question defect one more time. Broadening required excluding **fenced code blocks**, which is correct on its own merits and not a workaround: a line inside ``` or `~~~` is a sample, a transcript or a **measurement** — never live routing prose. This skill's own noise census (`doc-generator 10 | test-writer 4`) is a recorded measurement; flagging it would demand falsifying a number that was true when measured. Prose one line outside the fence is still flagged. Dated historical records (`docs/plans/**` and `docs/<YYYY-MM-DD>-*.md`) are excluded **by shape**, not by a list that rots.

Six arms, because fence-tracking can fail *silently*. **B** asserts a synthetic *unmarked* line IS flagged; **C** asserts the same name *with* a marker is NOT — positives alone cannot tell a working guard from one that fires on everything. **D** asserts neither input is empty (and it earned its place immediately: it caught a broken pathspec that had silently cut the scan from 26 docs to 2). **E** is the two-sided control on the fence extractor itself — the fenced hit must be invisible *and* the prose hit one line later must not be, because **extracting nothing at all is the clean-looking failure**. **F** asserts fence delimiters are balanced in every scanned file: an odd count leaves the tail of a file permanently "inside a fence", so live prose after it is never scanned and arm A returns clean. That is the one way the exclusion turns into a false negative, and it is now loud.

`user-level-reference/README.md` also named `requirements-engineer` and `test-writer` as a live agent roster; it now names the survivors, with the original roster preserved as an annotation.

### 5. Skill documentation corrections

- **Step 6's user-level twin rule is no longer hooks-only.** It said *"for a deleted **hook**, cross-reference the user-level copy"*. **v3.0.0 deleted AGENTS**, and the reasoning transfers exactly: a retired agent surviving at `~/.claude/agents/<name>.md` stays **spawnable** after the project file is gone — the retirement is undone at user level, silently, for every repo on the machine. A consumer checked `~/.claude/agents/` anyway because they generalised it themselves; the next one should not have to. **The scope is the DELETION, not the artefact type.**
- **Tag type VARIES — always deref with `^{commit}`.** The skill claimed toolkit releases *are* annotated. False: `git tag -a` creates an annotated tag with its own object, while a release cut through the **GitHub API** (including the GitHub MCP release tools this repo's guidance prefers) creates a **lightweight** tag. **v2.3.0 is lightweight for exactly that reason.** The cause now sits next to the rule, because without it the next releaser has no way to know which kind they are about to make. `^{commit}` is a no-op on a lightweight tag and the correction on an annotated one, so deref unconditionally and never branch on the type.
- **`docs/architecture.md`** carried the *"`AGENT_TEAM.md` (~850 lines)"* figure that v3.0.0 already removed from the shipped `CLAUDE.md`, with the rationale written into the shipped file — *"a figure in prose describing another file's shape goes stale the moment that file is edited, and nothing detects it."* Same number, same file described, same release, one doc over. **Removed, not updated to 539** — updating re-arms the defect the rationale describes.
- **`docs/template-sync.md`** now states unambiguously that the quoted `PROJECT-CUSTOM` marker text is the **current and only shipped** form, and says not to hand-roll a matcher against it. An older dated record in `docs/` quotes a superseded wording (*"never edits below this line"*) that no shipped file carries — and v3.0.0 shipped `region.sh` precisely because **two consumers hand-rolled the marker check and both got it wrong.** A doc showing a marker string no file carries is that hazard one layer up.

### Downstream migration

**⚠ TOP LINE — CHECK 30 IS REPO-SCOPED AND CANNOT SEE YOUR KEEP-MINE `CLAUDE.md`, WHICH IS EXACTLY WHERE A STALE CROSS-FILE CLAIM SURVIVES A SHRINK.** v3.0.0's check 30 resolves every cited heading repo-wide *in this repository*. Your `CLAUDE.md` and `CLAUDE.local.md` are **keep-mine**: the sync never touches them, and no repo-scoped check can reach them. So a citation of yours pointing into `AGENT_TEAM.md` — which lost 470 lines in v3.0.0 — is the one place where **doing the careful thing (keep-mine) produces the wrong outcome, silently.** Grep your own keep-mine markdown for headings you cite in template-owned files, and re-resolve them by hand. Nothing else will.

**⚠ A RED GATE DURING THIS SYNC IS MORE LIKELY TO BE PRE-EXISTING ENVIRONMENT DRIFT THAN A REGRESSION — CHECK THE FAILURE IS IN A FILE THIS SYNC TOUCHED.** Two consumers lost most of a release to unrelated environment rot surfacing mid-sync, at the most alarming possible moment: a gate that has not been run in weeks goes red on the first run *after* a sync, and the sync is the obvious suspect and usually not the cause. Read the failing assertion, find the file it names, and check whether that file is in this sync's applied set before assuming anything. If it is not, you have found drift that was already there.

1. **Re-copy the sync skill: `user-level-reference/skills/sync-template/SKILL.md` changed substantially** (6d, step 2b, invariant I3, step 6's twin rule, the tag-type rule, step 9). The body version marker is now `v3.0.1`. **Copying it changes nothing for a session already running** — restart before relying on it.
2. **`hooks/retro-ledger.sh` and `hooks/retro-brief.sh` both changed**, and `user-level-reference/hooks/retro-ledger.sh` mirrors the first byte-identically. `retro-brief.sh` is **root-only by design** and does not mirror. Both are fail-open and hot-reload; no restart needed for them.
3. **Your `retro.md` will look DIFFERENT, not shorter.** Existing rows are untouched — the ledger is append-only and nothing rewrites history. New rows for budget-only spawns now read `budget=<n> | errors=0` where they previously read `errors=<n>`, and the session brief shows **one row per agent** instead of the last 10 raw lines. **If your brief suddenly looks emptier, that is the budget-only filter, not a lost ledger** — grep `retro.md` and the rows are all still there.
4. **`retro-brief.sh` now uses `awk`.** If your environment lacks it the brief prints its heading and nothing else (it stays fail-open and exits 0); the ledger is unaffected.
5. **Check 32 may be red on YOUR docs, and that is the check working.** If your own `docs/` or `user-level-reference/` name `test-writer`, `requirements-engineer` or `doc-generator` outside a code fence and without a retirement marker, it will say so with `path:line`. Fix by naming the survivor (`tester`, `architect`, `coder`), or — if the line is a record of what was true then — **annotate it rather than rewriting it**. Do not loosen the matcher. Arm F may also go red on an **unbalanced code fence** in one of your docs: that is a real markdown defect, and everything after the unmatched delimiter was invisible to the scan.
6. **What did NOT change:** `gate-before-merge.sh`, `run-gate.sh`, `pre-commit-test.sh`, `hooks/lib/json.sh`, `hooks/lib/git-cmd.sh`, every `settings.json` matcher, and all six variant templates. A conflict on any of those is your own deviation, not this release.

**Deferred, with reasons, so nobody looks for them here:** the A6 discriminator in `gate-before-merge.sh` and its probe's precondition (blocked on a measurement of whether the `pull` path can resolve its target — the **present-but-stale ref** row is the one that decides it); the 6d migration capability-table columns (six rows is the fix only if they are the right six); splice-recorded-as-`keep-mine` (needs a design pass, not a patch); and `--dry-run` (a live-only dry-run is a no-op on exactly the releases it exists for).

**Owed, and not done in this release:** `scripts/verify-user-level-drift.sh` will report `skills/sync-template/SKILL.md` and `hooks/retro-ledger.sh` as drift until the live `~/.claude/` tree is re-copied. That propagation is a controller action; the release is not done until the drift probe reports 0.

## v3.0.0 — 2026-09-02

**Phase B: the subtractions. THIS IS THE RELEASE THAT DELETES THINGS**, and it ships one release *behind* the guards that make deleting safe — v2.4.0's `region.sh`, the unreachable-deletion precondition, the touched-directory backup, the five-form name sweep and check 29. **Removals fail CLOSED where additions fail open**, which is why the order was that way round and not a shortfall.

`AGENT_TEAM.md` shrinks from 1026 lines to 556. Three agent names are retired by **absorption** — `test-writer` → `tester`, `requirements-engineer` → `architect`, `doc-generator` → `coder` — removing 21 files. `agent-budget-warn.sh` stops blocking `SendMessage`. Two new standing gate assertions arrive with it, and one of them caught a defect shipped in all six variants on its very first run.

### 1. B1 — check 30: cited headings must resolve, and the report must SELF-DIAGNOSE

**This had to be a STRING check, not a link check.** Two consumers independently censused it and it was verified in source: there is **not one `AGENT_TEAM.md#anchor` fragment link anywhere in this repo**. Zero. Every cross-reference is prose, in several syntaxes, so a link checker finds none of them — which is why nothing detected the defect below for the entire life of the file.

**⚠ It resolves REPO-WIDE before reporting, because "dangling" invites the wrong fix.** Measured, not hypothesised: the consumer who *found* the defect proposed two remedies and **both were wrong** — "add the heading to `CLAUDE.md`" would have duplicated a section already present 916 lines down the same file, and "drop the citation" would have deleted a pointer to real, reachable guidance. Their detection was right; their prescription was not, and **the cause is the check's shape, not their judgement**. A check asking only *"does the cited heading exist in the cited FILE?"* returns a true answer that cannot separate two cases with **opposite** remedies:

```
CITED <file> "<heading>" -> not in <file>; FOUND in <other> : WRONG FILENAME   (one-word edit)
CITED <file> "<heading>" -> not found anywhere              : MISSING SECTION  (write it, or drop it)
```

**It arrived load-bearing rather than theoretical.** Its first run was red on 16 citations, six of them the same shipped defect in all six variants:

```
templates/*/AGENT_TEAM.md:76  CITED CLAUDE.md "Open Brain Context for Agents"
  -> not in CLAUDE.md; FOUND in AGENT_TEAM.md: WRONG FILENAME
```

The section exists at `AGENT_TEAM.md:992`, **916 lines below the line pointing at it**. The citation named the wrong FILE. A PO following the Open-Brain mediation rule was being sent to a nonexistent section for the agent-specific search queries it promises — silently, in every shipped variant. **The failure mode B1 exists to prevent had ALREADY OCCURRED, in the opposite direction, with no shrink involved**, which is why this is a STANDING assertion rather than a shrink-only acceptance criterion.

The other ten were real too: `§Open Brain` cites a heading that does not exist (it is `Open Brain Context for Agents`), and three doc citations trailed off into prose. The bare `-> Heading` shape terminates at punctuation, so an over-capturing citation goes **red as a missing section** rather than quietly passing — fail-closed in the right direction, and the message tells the author to delimit it.

**The collector is where a check like this dies quietly**, so it collects five shapes, and **arm C asserts a FLOOR on the count**: the way this fails is a collector that stops matching and then reports zero unresolved out of zero collected — the `command:`-anchored collector's failure, one noun over. Three citation forms the collector could not see were normalised in the same release so the guard actually covers the anchors it protects (62 → 75 collected), including `require-skills-block.sh:102`, which **prints a heading name to a blocked user at runtime**: a shrink can otherwise leave a live error message pointing at a section that no longer exists, inside the very hook that blocked them.

Out of scope by design: `CHANGELOG.md` (an append-only record that deliberately quotes headings as they were) and any citation whose FILE does not resolve in-repo (`~/.claude/CLAUDE.md` is a reference across the repo boundary that no repo-scoped check can verify).

### 2. B1 — `AGENT_TEAM.md`: 1026 → 556 lines, with every cited anchor proven to survive

**Shrink, not delete.** Deleting the file would destroy consumer content the toolkit itself told them to write into its PROJECT-CUSTOM region. Shrinking captures nearly all the saving at zero migration risk: no `TEMPLATE_DELETED`, no region question, no dangling `architect.md` frontmatter, no setup-script change.

Cut: the role bodies (they duplicate `.claude/agents/*.md`, which is where an agent's contract actually binds), the flow diagrams, Communication Protocol, Permission Batching, Preprocessing, Tech Debt Tracking, the session-summary and retrospective templates, and the implementation-plan appendix.

Kept, and the keeping is the load-bearing half: the tier model, the **Spawn-Prompt Binding Table** — where a HOOK-ENFORCED contract is written, so cutting it would make the enforcement layer's documentation disappear while the hook kept firing — the worktree and merge protocol, the Mode Behavior Table, Task Brief Upfront, Escalation Protocol, Model & Effort Policy, Open Brain Context for Agents, and the `PROJECT_CONTEXT.md` template.

**⚠ The ~150-line target in the plan is arithmetically unreachable and was NOT forced.** The plan's own named cut list totals ~165 lines, leaving ~860. Cutting everything not on its keep list reaches 556. Reaching 150 requires deleting the Merge Protocol steps, the copy-paste snippets and the PROJECT_CONTEXT template — all three named as *keep* by the same plan, and two of them gate-asserted. Recorded rather than resolved by over-cutting.

`templates/*/CLAUDE.md` said *"Do NOT `Read AGENT_TEAM.md` up front (850+ lines)"*. The **advice** was rewritten and the number **removed entirely**: a figure in prose describing another file's shape goes stale the moment that file is edited and nothing detects it — the same defect class as the `:76` citation.

### 3. B1 — check 31: region preservation survives a near-total deletion of the template part

**⚠ Validated against PLANTED content, never found content.** A census across three consumer repos found **zero** real PROJECT-CUSTOM content (11, 10 and 1 region-bearing files, all placeholder-only), so a green run on any of them proves nothing — the guard *cannot fail* there.

Four arms, and the negative ones are why the positive ones mean anything: the three shipped files classify `EMPTY` before planting; all three classify `CONTENT` after; a **968 B planted region survives a 98 % deletion of the template part BYTE-EXACTLY**; and the same shrunk file with only the placeholder still classifies `EMPTY`. 98 % is stricter than the 46 % this release performs, deliberately — the property is supposed to be independent of deletion magnitude, and a fixture pinned to today's figure stops testing that the moment the figure changes.

### 4. B2 — agent consolidation: 13 names → 10. ABSORB, NEVER RENAME

**⚠ "68 files → ~6" is wrong by a factor of ten.** There are **13 distinct names**: 9 generic × 6 variants = 54, plus 5 domain-coder files, plus 9 user-level copies. The 68 is a template-**distribution** artifact — those files are byte-identical across variants *by invariant* — not complexity. Blast radius is counted per NAME: **deleting one generic name removes seven files at once.**

Retired: `test-writer` → `tester`, `requirements-engineer` → `architect`, `doc-generator` → `coder`. Survivors: `coder`, `code-reviewer`, `tester`, `architect`, `ops`, `Explore`, plus the four domain coders.

**⚠ ABSORB, DO NOT RENAME — a hard constraint.** Both the matcher regex `^([a-z0-9]+-)?coder$` and the skills case `coder|*-coder)` already generalise over the variant family, so superset-under-an-existing-name works **only while the survivor keeps its name**. A stale reference to a surviving name fails **loudly at spawn time**, which is recoverable; a new name would make every consumer's keep-mine prose stale at once, silently.

Absorption is a **superset**, so the absorbing agent gained the absorbed skill: `tester` gained `test-driven-development`, `architect` gained `brainstorming`. That deliberately **reverses** the earlier R3 decision — R3 was right while a separate agent owned requirements exploration and is wrong now that the same agent does both. Check 9 is re-pointed rather than deleted, and records the reversal: *an absence whose reason has expired must not outlive it silently.*

**The four domain coders survive, and the reason is evidential.** A domain coder needs a **routing-table** argument to be removed, never a usage argument — low recent usage and unused are different facts. The only measured routing table points the other way: it *mandates* `rust-coder` with an explicit "do NOT substitute `coder`". No rust or java repo is in the measurement corpus, so their zero is a property of the sample.

**All five binding forms swept, one pass per PATTERN LANGUAGE rather than per name** — a shell glob and a regex express the same intent in different syntaxes, and a grep keyed on one will not carry a fix to the other. The `settings.json` matchers were deliberately **untouched**: they name only coder-family, `code-reviewer`, `tester` and `architect`, none of which was retired or renamed. The fifth form is the one a name-grep misses — `enforce-delegation.sh`'s DENY text named `doc-generator`, a live instruction telling a blocked user to spawn something that no longer exists.

**Check 29 arm E, new: existence proves nothing — MATCHING is the property.** A control asserting an agent FILE exists cannot detect the failure this release could cause: a rename breaking the case arm and both matcher regexes *at the same silent moment*, nothing erroring, every file present. Arm E evaluates a fixed set of survivor names against each binding site **in its own language**, both directions.

**⚠ The first version of arm E was broken, and deleting the guard is what found it.** It selected `settings.json` matchers by grepping them for the very names it then tested, so removing `^tester$` made the arm *skip that matcher* and report green — a check keyed on the thing under test, which is the exact trap check 29 exists to enforce against, sprung on check 29 itself for the second time in two releases. Only the cross-variant byte-identity check noticed, and it would **not** have noticed had all six variants been edited together. Matchers are now keyed by **the hook they run**, which they cannot change by changing.

### 5. B3 — `SendMessage` is exempt from the agent budget: the guard was denying its own remedy

`agent-budget-warn.sh` blocked **five agent reports**. It stopped agents **filing their work** — the exact failure the liveness effort exists to prevent. The block message tells the agent to *"report your partial result plus the blocker"*, and the tool that does that is the one it was blocking.

**The ceiling is kept, unchanged** — spawns hit 417, 420 and 480 calls. This narrows *which* calls it applies to, not how hard it applies.

**⚠ Not counted, not merely not blocked**, and that distinction is the design. Every threshold test is `-eq` (a `-ge` would refire on 121, 122, 123 … and the agent could never report at all), so a `SendMessage` that *consumed* call 120 would silently skip the ceiling and defer the next block to 180. Leaving the counter untouched means the next working call still lands on 120 and still blocks: **filing your work does not spend your budget, and does not buy you extra budget either.** Nine new fixtures; until now this hook had **no behavioural fixture at all**.

### 6. Two B3 items reported rather than implemented

**`enforce-agent-contract.sh` — "cap re-blocks": ALREADY SHIPPED, in v2.2.2.** The plan cites "one session looped 28×", but the repo already bounds enforcement to exactly **one** forced continuation per session+agent via a sticky marker, and the v2.2.2 header documents the very defect described. Seven fixtures assert the bound, including that a compliant stop does not re-arm the prod. The plan is describing a pre-v2.2.2 measurement.

**`require-skills-block.sh`, `read-size-gate.sh` — "demote": REFUSED.** The verb is defined nowhere in this repo, and its only coherent reading contradicts a measurement this programme has already paid for: demoting `require-skills-block.sh` from `exit 2` to advisory sends its diagnostic as hook stderr on a zero exit — **the channel measured NOT to reach the lead**, and the exact reason A5's fix had to be a static gate assertion rather than a runtime warning. A warning nobody receives is the same silence with more code, and it reads as fixed. `read-size-gate.sh` already degrades rather than blocks. Both want a stated behaviour to demote *to* before anything moves.

### 7. Two additive tool grants — the description stated a workflow the grant could not execute

`architect` gains `Edit`: its deliverable is a plan file built incrementally, and with `Write` alone, appending means rewriting the whole file from memory each time. It still has no `Bash`. `code-reviewer` gains `Bash`: it could not run `git diff <base>..<head>`, and a consumer's reviewer disclosed its own gap — it read `.git/refs/heads/main` **as a file** and compared trees, so it could not attribute a change to one of two commits. It holds no write tool, so `Bash` leaves it read-only in effect.

The general lesson: **the agent's description stated a workflow its grant could not execute**, and the only signal was RETRO `dead=[...]` rows, which are mostly false positives and so go unread. A consolidation that changes any grant must re-ask whether the survivor can still do what its description claims.

### 8. STOP-SHIP — `require-skills-block.sh` HAD NEVER FIRED

The harness nests spawn fields under `tool_input`; this hook read them at the top level. Measured both ways: a nested payload with a **bound** `subagent_type` and no `## Required Skills` block exited **0**; the same payload flattened exited 2. On the real harness, a bound `architect` spawn with no block **launched**. So `SUBAGENT_TYPE` was always empty, every spawn fell to the `*)` default arm, and **the hook exited 0 on every spawn ever made.**

`hooks/lib/git-cmd.sh` reads `tool_input.command` and `enforce-delegation.sh` reads `j.tool_input` — this was the only top-level reader, and the trail is a stale `# Matcher: Task` header while `settings.json` registers `Agent`.

**⚠ This is why it is a v3.0.0 blocker and not a fast follow.** In the five-binding-form taxonomy this hook's `case` arms are **form 1 — fail open, silent**. v3.0.0 consolidates 13 agent names to 10. *The mechanism meant to catch a mis-bound name after that consolidation is the mechanism that has never run.*

**⚠ And why nobody noticed for its whole life:** on a disciplined repo every spawn carries the block, so the hook's only observable behaviour is **silence** — and silence is exactly what a dead guard produces. Pass and absence are indistinguishable from where a compliant consumer stands. The vacuous-fixture shape, scaled up to an entire enforcement layer. Every existing fixture used `mkspawn`, which builds a **flat** payload the harness does not send; the eight nested-shape fixtures are the control that would have caught it, and the four `without skills block` rows are the assertion — the `WITH block` rows passed throughout the dead period too.

The variable is renamed `TOOL_INPUT` → `HOOK_PAYLOAD`: it held the whole document while being named for a descent never performed, which is why the defect survived review. The descent is a dotted path at the point of use rather than a hoist at `$(cat)`, because `json_get` returns **scalars** — `json_get "$P" tool_input` measures as empty, so hoisting the object would make the fallback fire on every payload and restore the exact defect. `enforce-agent-contract.sh` is deliberately **not** changed: it reads top-level fields because it is a **SubagentStop** hook, where those fields genuinely are top-level.

### 9. STOP-SHIP — `region.sh` matched the marker's NAME, not its SHAPE

v2.4.0 shipped bare substrings while the file's own documented specification anchors on the comment opener, so any file that merely **writes about** the markers matched. Two false classifications, failing in **opposite** directions, both measured on live consumer repos:

```
prose naming BEGIN only    -> UNCLOSED   (want NOMARKERS)   -- DEADLOCK
prose naming BOTH markers  -> EMPTY      (want NOMARKERS)   -- UNLOCKS DELETION
```

**`EMPTY` is what unlocks the delete path.** Step 6a reaches the ordinary deletion flow for `EMPTY`/`NOMARKERS`, so a documentation file naming both markers in one sentence sails through the precondition into the delete prompt. A2's premise is that the consent prompt never *showed* what was being destroyed; **here the guard affirmatively CERTIFIES the file as empty.** `--body` shared the asymmetry, so 6a's post-relocate byte-compare compared two empty bodies, they matched, and the mechanical proof-of-relocation passed for a relocation that never happened.

The `UNCLOSED` half deadlocks instead: 6a offers only relocate-or-defer, a false positive has **no region to relocate**, and A2 is built so no acknowledgement can override it.

**This is A4's own reasoning applied to A1** — key on the reference FORM, not any occurrence of the name. Same failure, same population: *the consumers who document our mechanism most carefully are the ones who trip its detector.* One matcher now, shared by the classifier and `--body` (awk uses `match()` with the same ERE; `index()` is a literal search and would silently ignore the `[[:space:]]*`, which is how the two paths diverged). Six rows asserted by classification string, rows 1, 2 and 6 all `NOMARKERS`, and rows 1 and 5 finally distinguishable — a documentation file and a genuinely broken region used to print the same verdict.

**Residual, stated rather than hidden:** a file quoting the FULL marker comment verbatim is still treated as carrying a marker, and by construction must be. That fails toward **preservation** — which is why no `^` line-anchor was added, since a blockquoted or indented real marker would then be MISSED, and a missed region is the destructive reading.

### 10. STOP-SHIP — `region.sh --scan` was unusable on a real tree

It pruned `.git` and nothing else. Measured: **40,445 files** on a node repo (`src-tauri/target` 31,413, `node_modules` 4,781), killed after two minutes with no output; and **10,246 of 10,524 files in `.venv`** on a python repo — 97 %, gitignored by the rule the python variant itself ships — taking ~15 minutes versus 2.3 seconds scoped to `.claude`.

**The silence is as bad as the duration.** `SKILL.md` documents `--scan` as *the* enumeration and warns against hand-rolling a walker, so a scan that appears hung leaves a consumer with no sanctioned alternative — and the hand-rolled walker is the exact failure `region.sh` exists to prevent. It now prunes vendor/build directories and reports progress on **stderr**, leaving stdout clean.

**⚠ Pruned by directory NAME, never by git's tracked-file list.** `git ls-files` would skip **untracked** files, and the untracked hand-authored agent is precisely what A3 protects — the one nobody can regenerate. (`git check-ignore` would have been acceptable; `ls-files` is not.) `bin`/`obj` are deliberately absent from the list: Rust's `src/bin/` is real source.

Timing is why this was stop-ship rather than a fast follow: **A2 makes `region.sh` a precondition for deletion.** In v2.4.0 that cost nothing because nothing was deleted. In v3.0.0 it is load-bearing on the first real `TEMPLATE_DELETED` — on agent files, all of which carry regions. Unusable one release before it mattered.

### 11. Step 6a's relocation proof: NON-EMPTY **and** equal — `cmp` alone is satisfied by two nothings

Measured on real fixtures, not imagined:

```
two files whose regions are both empty (the relocation never happened)
  --body rc: orig=0  moved=0        bytes: orig=0  moved=0
  cmp: IDENTICAL  ->  the relocation gate PASSES
```

A `cmp`-only check **certifies a relocation that never occurred**, and then unlocks the irreversible step. Step 6a now requires the moved body to be **non-empty AND equal**. Same shape as a control that cannot fail in the environment it runs in: a check whose success state is indistinguishable from its no-op state.

**⚠ A2 and set (c) cover DISJOINT populations**, and this is now written into the skill because it is the section's most likely misreading. A consumer's live run:

```
set (c), disk-scoped : 11 files    manifest-scoped : 10
delta                : .claude/agents/game-tester.md   <- the irreplaceable file
                       verdict: NOMARKERS
```

**A2 protects region-bearing files; the irreplaceable file is not one.** A hand-authored project-owned agent has no region, so it classifies `NOMARKERS`, reaches the ordinary flow, and 6a offers it for deletion withholding nothing. That is *correct* — there is no region to protect — but the natural reading *"A2 protects my customisations"* is **false for exactly the file nobody can regenerate**. Its only defences are set (c)'s disk-scoped backup and step 6's never-delete-a-project-owned-file rule. Two guards, two disjoint populations, and a reader will assume they overlap.

**Reported rather than implemented, with the measurement:** two further refinements were requested and are **already resolved by the marker-shape fix**, so no code changed. Reversed-order prose (END named before BEGIN — from a real `PROJECT_STATE.md`) now classifies `NOMARKERS`, because the shape matcher is order-independent: neither mention carries the `<!--` opener, so neither is a marker at all. A fixture row was added anyway, since a *naive* repair ("find BEGIN, then find END") reads correctly and would fail it. And `EMPTY` is no longer two states — the "`EMPTY` with a 0-byte body means no region at all" case was a symptom of the substring bug. Measured after the fix: prose is `NOMARKERS`, while `EMPTY` with 0 bytes and `EMPTY` with the 73-byte placeholder are both genuine regions holding nothing of the user's — one state, correctly deletable. Splitting the verdict would add a distinction with no consequence.

### Downstream migration

**⚠ THIS IS A MAJOR VERSION. Consumers will meet `TEMPLATE_DELETED` for the first time in this programme — up to 21 files, and `TEMPLATE_DELETED × region-bearing` is the modal case, not an edge case.** Every agent file carries a PROJECT-CUSTOM region and is manifest-tracked. **Sync with v2.4.0's guards in place** (`region.sh` installed alongside `SKILL.md`; step 6's deletion precondition; step 2b's touched-directory backup). A copy that misses `region.sh` leaves check 28 referencing a file that is not installed.

1. **Three `subagent_type`s are retired: `test-writer`, `requirements-engineer`, `doc-generator`.** Spawn one and it fails **at spawn time, loudly** — that is the recoverable direction and it is by design. Use `tester`, `architect` and `coder` respectively; each absorbed the retired agent's skill, so a spawn prompt's `## Required Skills` block must now list the survivor's fuller set. `hooks/require-skills-block.sh` enforces it.
2. **Your keep-mine files will NOT be updated, and this is the one that bites.** `CLAUDE.md` and `CLAUDE.local.md` are keep-mine — a permanent deviation — so the sync never touches them. If either names a retired agent in a routing table or a tool-limitation list (the toolkit's own copies named all three in three separate places), **the sync will complete clean and the next spawn of a consolidated-away agent will fail against instructions your project still carries.** Grep your own keep-mine markdown for the three names before syncing; step 6's reference sweep reports `hooks/` paths, and now agent-name reference SHAPES, but nothing can edit a keep-mine file for you.
3. **`AGENT_TEAM.md` shrinks by 470 lines.** It is template-owned, so the sync replaces it — but a ~46 % deletion of the template part is far outside anything the region machinery had been exercised against before check 31. If you carry real PROJECT-CUSTOM content in it, verify with `bash region.sh --body AGENT_TEAM.md` before and after and byte-compare.
4. **`enforce-delegation.sh`'s DENY message changed text.** If you match on it, update: it now reads `Spawn coder (code and docs), ops (env/files), tester (verification).`
5. **Re-check any earlier "no PROJECT-CUSTOM content here" all-clear** with the shipped `region.sh` — the v2.4.0 corollary still stands, and it reaches backwards.
6. **⚠ RE-RUN ANY `region.sh` CLASSIFICATION YOU TOOK FROM v2.4.0.** Its matcher was a bare substring, so a file that merely *writes about* the markers was reported `UNCLOSED` or — worse — `EMPTY`. If you cleared a deletion on a v2.4.0 `EMPTY` verdict, that verdict may have been describing prose. Re-check with v3.0.0's `region.sh`. This is the v2.4.0 corollary a second time: *the answer may have been describing your extractor, not your repo.*
7. **`require-skills-block.sh` starts enforcing for the first time.** It had never fired — it read spawn fields at the top level while the harness nests them under `tool_input`. After this sync, a spawn of a **bound** `subagent_type` (`coder` and any `<lang>-coder`, `tester`, `architect`) **without** a `## Required Skills` block will be **blocked with exit 2** where it previously launched. That is the hook finally doing its job, not a regression — but if your committed plans or spawn scripts omit the block, they will start failing. Add the block, or add the type to the explicit exempt arm (which is a decision, and check 29 exists to keep it visible).
8. **What did NOT change:** the `settings.json` matcher regexes, the git gates, `run-gate.sh`, `gate-before-merge.sh`, `hooks/lib/json.sh` and `hooks/lib/git-cmd.sh` are all untouched. If your sync reports a conflict on any of those, it is your own deviation, not this release.

**Owed, and not done in this release:** `scripts/verify-user-level-drift.sh` will report the three deleted `user-level-reference/agents/*.md` as drift until the live `~/.claude/` tree is re-copied. That propagation is a controller action; the release is not done until the drift probe reports 0.

## v2.4.0 — 2026-09-02

**Phase A of the subtraction programme. NOTHING IS DELETED IN THIS RELEASE.** Every item is a guard on a destruction path, and they ship a release *ahead* of the deletions they exist to make safe — **removals fail CLOSED where additions fail open**, so the destruction paths are guarded before anything is removed. Phase B (the `AGENT_TEAM.md` shrink, the agent consolidation, the hook demotions) becomes v3.0.0 after its own measurement round. The split is deliberate rather than a shortfall: A's guards are what make B's deletions safe, so they belong in the earlier release regardless of whether B follows.

### 1. A1 — the PROJECT-CUSTOM region extractor is SHIPPED CODE, not a paragraph

`user-level-reference/skills/sync-template/region.sh`. Step 4's accept-template disqualifier and step 6's deletion precondition both turn on one question — *is this file's region empty?* — and **both consumers who implemented it from prose got the REASSURING answer wrongly**:

- `PROJECT-CUSTOM:BEGIN\s*-->` matches **nothing**; the shipped marker carries an em-dash and trailing prose (`<!-- PROJECT-CUSTOM:BEGIN — sync-template preserves everything between these markers -->`);
- `glob('**/*.md', recursive=True)` does **not** descend into dot-directories, so it skips all of `.claude/` — every agent file.

One consumer measured **"zero regions" across a repo with eleven**. Follow step 4 literally, conclude "empty", clear the disqualifier, and accept-template destroys the region. **The defect lives in the unspecified implementation** — the same class as `--include` after paths, the `which`-resolved `bash -n`, and the `command:`-anchored collector — and **the population bitten is the consumers who follow us most literally.**

`region.sh` implements the specification verbatim (DOTALL span, dot-directories included, placeholder-only counts as empty) and documents **exactly one enumeration path**: two documented ways to enumerate is how the naive glob came back. `--body` prints the region byte-exactly, which is what step 6 shows before refusing a deletion and what the post-relocate byte-compare compares. A `BEGIN` with no `END` is reported `UNCLOSED` and treated as content — **the guard fails toward preservation, because the destructive reading is the one that looks reassuring.**

**And the corollary reaches backwards:** *every consumer who has ever reported "no PROJECT-CUSTOM content here" may have been reporting their EXTRACTOR, not their repo.* Re-check with the shipped one, including your own earlier all-clears.

### 2. A2 — deletion of a region-bearing file is UNREACHABLE, not defaulted away from

Step 6 asked exactly one question — *is it still referenced* — and **never inspected the region**. A consumer with custom routing in `coder.md` is told *"preserved and unreferenced — safe to delete"*, accepts, and `git rm` takes it: **the prompt that asked for consent never showed the thing being destroyed.** All nine shipped agent files carry regions and are manifest-tracked, so `TEMPLATE_DELETED × region-bearing` is the **modal** case of a consolidation — up to nine in one sync.

**A second acknowledgement is not enough; a prompt loses to fatigue.** Step 5 was not fixed by making `source="template"` the non-default, it was fixed by making it *unreachable* outside the not-present arm, and new step **6a** has the same shape: a non-empty region ⇒ **deletion is not offered**. The only actions are **relocate** (to a named survivor) and **defer**; after a relocate the moved region is **byte-compared** against the original before deletion becomes reachable. So the user cannot choose *"delete with content"*, only *"empty, then delete"* — and emptying is the act that moves the content somewhere it survives. **The irreversible step becomes reachable only once the content is provably elsewhere, and "provably" is mechanical rather than asserted.**

> *"Unreferenced" answers whether enforcement breaks; it says nothing about whether the user loses work.* Step 2b's backup is a good floor, but **recoverable is not the same as noticed** — a consumer who does not realise they lost something never goes looking in the backup.

### 3. A3 — 2b backs up what the operation TOUCHES, not what the manifest KNOWS

A third backup set: **everything on disk in every directory a destructive operation touches.** A consumer has `.claude/agents/game-tester.md` — project-owned, not manifest-tracked — so it is not `TEMPLATE_DELETED`, not `new_template_files`, and **covered by 2b's manifest-scoped sets on no path**; a consolidation that rewrites `.claude/agents/` wholesale meets it with **no backup anywhere**.

Git settles what that file is: hand-authored through its own PR, extended in a second, still in use three months later, `tools:` listing 18 MCP tools that exist only in that repo's own harness. **Toolkit files matching `*game-tester*` across all branches and all history: zero.** Every other file in that directory can be restored from the template; **that one exists only there.**

> **Manifest membership tracks template PROVENANCE, not importance** — and a consolidation naturally runs on the opposite intuition, that the untracked file is the leftover. It is the inverse. Consumers customise in two styles and only one is visible to a manifest-scoped guard: *editing* a tracked file surfaces as `CONFLICT` and is recoverable from git besides; *adding* an untracked file is invisible to classification **by construction**.

A second consumer measured **zero** orphans across 25 files and a bidirectionally consistent 34-entry manifest. **That is a property of that repo, not of manifests**, and a census of who currently holds orphans measures which style is popular, not how bad the failure is — which here is unrecoverable file loss with no backup, no prompt, in a directory v3.0 rewrites wholesale. On a clean repo the guard copies nothing extra and costs nothing.

### 4. A4 — sweep for agent NAMES by reference SHAPE, across five binding forms

Consolidation deletes agent **files**; it does not touch **references to their names**, and step 6's grep looked for `hooks/` paths only. Measured: a **keep-mine `CLAUDE.md`** carries an agent-selection table naming `python-coder` and `coder` as `subagent_type` values with an explicit *do not substitute* instruction. `AGENT_TEAM.md` and `settings.json` are template-owned so the template updates them; **`CLAUDE.md` is keep-mine and is therefore never updated.** The sync completes clean, step 6 reports the deleted agents unreferenced (*truthfully, for `hooks/` paths*), and the next spawn fails against instructions the project still carries. **That is *removals fail closed* one layer out** — not the hook layer, a project-authored instruction that no longer resolves.

**A bare name grep is 28:1 noise and dies on first use:** 195 name hits in project prose (`coder` alone 74, essentially all prose about the role) against **7** lines actually binding a `subagent_type`. A consumer runs that once and never again. New step **6d** keys on the reference *shape* — **195 → 7 on that repo** — and covers all five binding forms:

| # | Form | Failure when the name retires |
|---|---|---|
| 1 | hook `case` arms | **FAIL OPEN, SILENT** — falls to the default arm, spawn proceeds with no skills requirement |
| 2 | `settings.json` matcher regexes | **FAIL OPEN, SILENT** — the hook is never invoked at all |
| 3 | `CLAUDE.md` routing prose | dangling mandate, permanent in a keep-mine file |
| 4 | agent frontmatter cross-refs | dangling reference |
| 5 | **hook user-facing output strings** | a live instruction telling a blocked user to spawn something that no longer exists |

> **This inverts the comfort premise that a retired name "fails loudly at spawn".** It fails loudly when *spawned* and silently in every hook that *keyed* on it — opposite polarities in the same release, **and the loud one is the one that got measured.** Loudness protects the caller; it does not protect the enforcement layer.

Forms 1 and 2 are the same intent in **two pattern languages** (`coder|*-coder)` and `^([a-z0-9]+-)?coder$`), both generalising over the whole `<lang>-coder` family — **so a fix applied to one is not applied to the other by any grep keyed on a single syntax.** Hence the standing constraint on any later consolidation: **absorb under an existing name, never rename.**

### 5. A5 — "deliberately exempt" is now distinguishable from "silently fell out"

In `hooks/require-skills-block.sh` the exempt arm and `*)` were **byte-identical in effect**: an agent exempted on purpose and an agent whose name silently fell out of the enumeration both produced `exit 0`, with no signal at runtime or afterwards. `ops` and `Explore` are now **named** in the exempt arm, so the intent is written down; `*)` stays as the genuinely-unknown case, because a consumer's own agent must still pass — **a gate that goes red on a consumer's own file is the cries-wolf failure this release exists to reduce.**

**The runtime fix is unavailable and this programme has already paid for the lesson:** hook stderr was measured not to reach the lead, so making `*)` warn is the same silence with more code, and it would read as fixed. **Check 29 is static, in the gate, where output demonstrably reaches someone** — which also means it fires at build time and catches a consolidation's own damage before the release ships.

> **⚠ It evaluates each pattern in its own language and never string-compares arm labels to filenames.** `dotnet-coder`, `java-coder`, `python-coder` and `rust-coder` ship as files and exist as **no literal in any arm** — covered only by the glob. Two defects in the first draft, both found by running it: `case $n in $arm)` treats `|` as **data, not syntax**, so every alternation arm matched nothing and all nine names reported unbound; and the two-language arm was written as set-equality against a matcher that legitimately covers more than the coder family. **That is the trap the check exists to catch, sprung on the check itself**, which is why both are commented in place.

### 6. A6 — the merge gate verified the wrong head, and could not read a pretty artifact

Found live merging PR #75. `hooks/gate-before-merge.sh` asserted `artifact.sha == HEAD`, but **the merge lands the PR branch's tip**. On a controller sitting on `main`, *"re-run the gate on the current head"* gates content **already merged**, writes a green artifact, and then permits a merge of entirely different content. **A correct guard whose own remediation manufactures the false receipt** — item K's shape, third occurrence. Not exploited: the merge was stopped and escalated.

**The fix is a purely local detector, no API and no network.** If the merge is initiated while HEAD is on a **protected branch**, the thing being merged is by construction not HEAD, so the comparison verifies nothing — **say so and refuse**. On a feature branch HEAD *is* the merge content and the comparison stands. Same hook, opposite validity; both helpers were already present. **Deliberately not unconditionally fail-closed:** a bare `gh pr merge` names no target at all, and refusing every unresolvable path would hard-block every PR merge for anyone offline — the hazard from the `GC_CMD` round. The protected-branch detector is what makes *cannot-determine-must-refuse* affordable here.

Two more in the same file:

- **The staleness message had drifted to the weaker half of its own check.** The artifact matches by sha **or** tree, and the tree half is what survives a squash (measured: squash changes the sha, leaves the tree byte-identical). It now prints both keys and **names which head to gate** — *the head that is actually being merged* — because the message is what a consumer acts on at 2am.
- **The reader was hardcoded to `"sha":"`,** the exact bytes our own `printf` emits. A consumer whose project-owned gate writes `{"sha": "…"}` — valid JSON — got an **empty** value and was blocked on every merge with `artifact sha: none`, **on a gate that passed**, and carried a local widening for releases. **Replacing `run-gate.sh` wholesale is a supported configuration:** the contract is the `**Gate**` field plus the artifact **format**, not the script. The `sed` is widened in lockstep with the `grep` — accepting `"sha": "` while stripping only `"sha":"` leaves a leading space, i.e. the same silent mismatch one step later and harder to see.

> The artifact format is a **contract between two files that never states it is one** — `run-gate.sh` writes it, `gate-before-merge.sh` reads it, and nothing asserted they agree. v2.4.0 pins the reader's tolerance with fixtures on both keys in both spellings rather than adding a format assertion; **the standing note is that a consumer-authored writer is in scope, so the reader must never be narrowed back to one spelling.**

And in `run-gate.sh`: **the checkout can move under a running gate.** Observed live and unplanned during v2.3.0's release — two runs overlapped, the second was still going when the checkout moved from detached `c43f51f` to `main`, and it finished green and wrote a sha captured *before* the move. **No harm came of it only because the two trees happened to be byte-identical, which is luck, not a property.** (Both runs also recorded `"branch":"unknown"` because the checkout was detached, so that field cannot be relied on either.) HEAD is now re-read before the artifact is written; a move means **no artifact** and a named reason.

#### ⚠ One brief instruction NOT implemented, and the measurement that overrode it

The brief required the tree comparison be changed to **working-tree-to-working-tree**, on the ground that `artifact.tree == HEAD^{tree}` is false on any checkout with uncommitted changes — which is this repo's normal state. **Measured, that trade is the wrong way round.** The check is `sha == HEAD || tree == HEAD^{tree}`, so the permanently-dirty case already passes **via the sha arm** (confirmed at v2.3.0's release: artifact sha `c43f51f`, HEAD `c43f51f`); the predicted fail-closed never materialises, because the brief was reasoning about a tree-*only* check. Adding a working-tree arm **regresses fixture R4b from 2 to 0**: the gate hashes `a.txt`+`b.txt`, the commit contains only `a.txt`, the working tree is unchanged either side, so the artifact would bless a committed tree that was never gated as a unit. **That is a fail-open, and the brief itself warned that getting this backwards in either direction is worse than the sha check it replaces.** Reported rather than implemented.

### Verification

`bash hooks/run-gate.sh`. The parser matrix was **not** required and was not run: neither `hooks/lib/git-cmd.sh` nor `hooks/lib/json.sh` was touched.

**Every guard ships a control, and every control was verified by deleting its guard and re-running the suite** — a control that still passes with its guard removed is decorative. Measured flips:

| guard removed | result |
|---|---|
| `region.sh` deleted | 311 PASS / 0 FAIL → **301 / 1** |
| `region.sh` walk stops at dot-directories (the measured consumer defect) | → **306 / 5**, including *"0 of 9 shipped agent regions enumerated"* |
| `ops\|Explore` dropped from the explicit exempt arm | → **310 / 1**, naming both |
| A6's protected-branch refusal removed | protected-branch merge with a **fresh, sha-matching** artifact flips **2 → 0** — the live defect itself |

**The region controls run against PLANTED content, never found content.** A census across three consumer repos found **zero** real region content (11, 10 and 1 region-bearing files, all placeholder-only), so a green run on any of them **proves nothing — the guard cannot fail there.** `scripts/fixtures/project-custom-regions/` now commits three regions of real consumer project knowledge (770 B, 968 B, 932 B) handed over when the branch holding them was deleted; it is the only known source of real region content anywhere. Planting is base-agnostic — one exact whole-line replacement against any base tag — so `git checkout v2.2.4` plus `plant.sh` covers the wide-jump migration requirement for free, and **the fixture is a parameter rather than a branch someone has to keep alive.** Two properties are load-bearing and easy to destroy by tidying: **the BEGIN marker is kept verbatim** (its em-dash and trailing prose are precisely what breaks the naive extractor), and **size** — a 40-byte region and a 900-byte region are not equally good at catching a truncating preserve.

### Downstream migration

- Copy `user-level-reference/skills/sync-template/{SKILL.md,region.sh}` to `~/.claude/skills/sync-template/`. **`region.sh` is a NEW SIBLING FILE, not an edit to `SKILL.md`** — a copy that moves only `SKILL.md` leaves every new step pointing at a script that is not there. `scripts/verify-user-level-drift.sh` reports it.
- Copy `user-level-reference/hooks/{gate-before-merge.sh,run-gate.sh}` to `~/.claude/hooks/`.
- `hooks/require-skills-block.sh` is project-scoped and is **not** mirrored to user level; take it through `/sync-template` like any other project hook.
- **Re-check any earlier "no PROJECT-CUSTOM content here" report with `region.sh`** before acting on it. That is not routine advice — it is the corollary of A1, and it applies retroactively to every such report.

## v2.3.0 — 2026-09-01

**Two items, no new mechanism — and the release is this small because a consumer measured the premise of its own headline feature and found it did not exist.** The plan opened with a `hooks/local/pre-gate.sh` extension point, justified by *"two repos maintain merge scripts reassembling `run-gate.sh`"*. Measured: **one repo, one file, one 13-line insertion, zero other edits; the second repo has no splice at all.** An extension point is a permanent surface, and one deviation does not buy one. **It is cancelled**, and nothing replaces it, because nothing needed to.

### 1. The terminal contract for `**Gate**` commands is now public and documented

A chained gate already works today — `**Gate**: bash preflight.sh && <your real gate>` — with exactly one catch, found by the consumer who owns the splice: **spliced INTO `run-gate.sh`, a preflight's `78` is the script's own exit and survives; chained into `**Gate**`, the same `78` is the gate command's rc and the clamp collapses it to 1.** That is item K's own defect, reintroduced by the migration meant to retire the splice, and failing *silently*.

It needs no code: `RUN_GATE_TERMINAL` is **already exported** before the gate command runs. So `docs/verification.md` gains the contract and the worked example, shipped **verbatim** rather than described — a described contract is what produced v2.2.6's two data-loss-adjacent defects:

```sh
# preflight.sh — chained from **Gate**: bash preflight.sh && <your real gate>
if ! <precondition>; then
  echo "GATE ERROR: <what is wrong>" >&2
  echo "run: <the remedy>"           >&2
  [ -n "${RUN_GATE_TERMINAL:-}" ] && : > "$RUN_GATE_TERMINAL"
  exit 78
fi
```

**Only EXISTENCE is contractual; content is ignored.** The clamp tests `-f` and nothing else, so a consumer who writes a reason into the marker instead of touching it still works — and nothing will ever print what they wrote. Said out loud because the failure is quiet and plausible: the terminal branch's deliberate silence is what makes a consumer's remedy land last, and that same silence swallows anything put in the file. Remedies go to stderr; the marker is a flag.

The touch is what earns the 78: a gate exiting 78 *without* it is still clamped to 1, because 78 is `EX_CONFIG` and an unrelated program's 78 must not inherit the terminal remedy. **The marker is a claim of responsibility, not a number** — and that was already true, which is why the terminal branch needed no change to accept a second producer. Its comment did: it claimed the branch was reachable "only" from a nested `run-gate.sh`, and that stopped being true here.

**The cost, named rather than discovered.** This promotes `RUN_GATE_TERMINAL` from an internal detail to a **public contract**; it can no longer be renamed or repurposed freely. Accepted because **it is already exported into every gate command's environment** — consumers can depend on it today whether or not it is written down, and an undocumented dependency is not less of a dependency.

Two guards, each verified by deleting it:

| guard | mutation | flips |
|---|---|---|
| consistency `21c-2f`: the export **precedes** `bash -c "$GATE_CMD"` | move the `export` below the gate line | 1 assertion, red with the line numbers named |
| fixture `R5h` arm 1 (touch + 78 ⇒ terminal, remedy last, retry advice suppressed) | drop `[ ! -f "$RUN_GATE_TERMINAL" ]` from the clamp | 3 of R5h (11 suite-wide: 5 R5b, 3 R5e) |
| fixture `R5h` arm 2 (78 **without** the touch ⇒ clamped to 1, retry advice present) | delete the clamp `if` entirely | 2 of R5h (6 suite-wide: 4 R5c) |
| fixture `R5h` arm 3 (the marker is **absent** when the gate command starts, and the variable names a path) | replace `rm -f "$RUN_GATE_TERMINAL"` with `: > "$RUN_GATE_TERMINAL"` | 4 of R5h, 8 suite-wide |

Arm 3 covers `rm -f "$RUN_GATE_TERMINAL"`, which was pinned by nothing and is as load-bearing as the export: **a marker surviving into the gate makes EVERY 78 pass the clamp** — a fail-open on the clamp itself. Harmless today only because `TMPD` is a fresh `mktemp -d` per run; a reused or fixed `TMPD` is all it would take. It is a **runtime** arm rather than a static one, for the opposite reason `21c-2f` is static: "exported before the gate runs" is an ordering, so a line-number comparison *is* the property, whereas "the file does not exist when the gate starts" is a **state** — a grep for `rm -f` between the two lines would be a proxy that cannot see a `TMPD` which stopped being fresh. The arm observes it from exactly where a consumer preflight stands. **The mutation also demonstrates the hazard rather than asserting it:** with a stale marker surviving, arm 2 flips too — an unrelated gate command's 78 stops being clamped and inherits the terminal remedy, which is the fail-open, measured.

`21c-2f` is positional, and positional is what the property *is*: "exported before the gate runs" is an ordering. Same shape and same justification as `21c-2d`. It duplicates R5h deliberately — this file is the per-commit `**Test**`, `test-hooks.sh` is not. Same property, two cadences.

### 2. `hooks/enforce-delegation.sh` strips heredoc BODIES — and nothing else

A heredoc body is data being written to a file, and it is the only quoting form with an **explicit terminator**, so it can be removed without guessing where it ends. Authoring `cat > plan.md <<EOF … npm test … EOF` was denied as if the PO had run a test suite.

**`hooks/lib/git-cmd.sh` is deliberately untouched.** Its header states the opposite polarity on purpose: the three fail-CLOSED git gates scan the whole command string so `bash -c "git push origin main"` cannot evade them, and a false positive on `echo "git push origin main"` costs one retry. `enforce-delegation.sh` does not source it, and that is the design, not an oversight. **Quoted-literal stripping stays rejected** for the same reason: `bash -c "npm test"` and `echo "npm test"` are the same syntactic shape, and separating them needs a maintained wrapper allowlist (`bash -c`, `sh -lc`, `env`, `xargs`, `sudo`, `find -exec`, `npm run`, …) whose every gap is an evasion channel that is closed today.

**Both accepted false positives are now asserted POSITIVELY**, so the "improvement" that would reopen the channel turns the suite red instead of passing quietly: `echo "git push origin main"` must still block (`no-push-main.sh`), and `echo "npm test"` must still be judged as written (`enforce-delegation.sh`). Verified by mutating `gc_segments` to strip double-quoted spans: **3 of the quoted-command arms flip, 12 suite-wide** — including the pre-existing `bash -c` wrapper pins. That blast radius *is* the argument for keeping the rejection.

The strip's **narrowness** has its own control, because deleting the strip cannot test a boundary: made greedy (no terminator, run to end of string), the "runner AFTER the terminator" and "unterminated heredoc" arms flip. An unterminated heredoc is judged exactly as before — there is no end to trust.

**The narrowness arms found a real bug, which is the point of writing them to fail.** The here-string arm started as `echo hi <<<EOF` — an arm that would have passed either way, since `echo` is not a runner. Reshaped so the mistake shows up as a *wrongly allowed runner* (`cat f.md <<<EOF` ⏎ `pytest -q` ⏎ `EOF`), it went red: the opener pattern matched `<<<EOF` **starting at the second `<`**, so a here-STRING read as a heredoc opener and the real commands after it were swallowed. A fail-OPEN hook, opened further, by the fix meant to narrow it. The pattern now requires the opener not to be preceded by `<`. Reading the regex did not catch this; an arm shaped to fail did.

**One fixture defect found while writing the fixture.** The `<<-` arm first carried a **tab-indented terminator**. A raw tab inside a JSON string is an invalid control character, so the payload did not parse, and this fail-OPEN hook passed it — a green arm testing nothing, in the release whose principle is that a control must be verified by deleting its guard. It is now an unindented terminator (legal for `<<-`), and it flips under the deletion mutation like its siblings. The suite header's "no fixture contains a control character other than newline" was true and briefly stopped being true.

### Verification

`verify-template-consistency.sh` **295 → 296**. `test-hooks.sh` **385 → 400 passed / 0 failed / 0 skipped** (7 for R5h, 7 for the heredoc arms, 1 for the `echo`-of-a-push pin). `bash hooks/run-gate.sh` green end to end, writing `.gate/last-pass.json`.

**`test-hooks-parser-matrix.sh` was NOT run, and here is the argument for that rather than a silence.** §2 edits an embedded node program, which is the trigger the matrix exists for — but `hooks/lib/json.sh` is untouched, the enforce-delegation classifier is **node-only by construction** (`command -v node || exit 0`, with its own degraded-path fixture), so it has no python3 or jq behaviour to differ. Its assertions are already in the matrix's skip set; the skip count moves 20 → 27 in the restricted configurations. §1 adds no parser dependency at all. That is an argument, not a measurement, and the matrix remains the measurement.

### Downstream migration

1. **Re-copy `hooks/run-gate.sh`** wherever you mirror it (`~/.claude/hooks/`, project checkouts). The change is comment-only — the terminal contract and its two producers — so nothing behaves differently; take it so the file you read matches the file that runs.
2. **`hooks/enforce-delegation.sh` changes behaviour, in the ALLOW direction.** If you mirror it, re-copy it. Commands that were denied for containing a runner name inside a heredoc body now pass. Nothing that was allowed becomes denied.
3. **`skills/sync-template/SKILL.md` — re-copy it and RESTART the session** before running `/sync-template`. The step-1 version marker now reads `v2.3.0` and will tell you if you did not. The body is otherwise unchanged this release.
4. **Nothing is removed.** No hook, no template file, no agent, and **`hooks/local/` was never shipped** — if you built one against the plan, it is unsupported; chain a preflight from `**Gate**` instead and see `docs/verification.md`.
5. **`RUN_GATE_TERMINAL` is now a name you may depend on.** If you have a terminal guard of your own inside a gate chain, this is the release in which touching that marker is a documented contract rather than an accident. It also means we are committed to the name: it will not be renamed without a major version.
6. Verifying a `lastSynced` against this release's tag: `git rev-parse v2.3.0^{commit}`, never `git rev-parse v2.3.0`.

## v2.2.6 — 2026-09-01

**A patch release with no subtractions.** Its purpose is to clear the verification tooling that the next two releases depend on: `/sync-template`'s step 6b is the only check a consumer runs to confirm their hooks are wired, and a subtraction release cannot be verified by a collector known to under-count hook references. Thirteen items, eleven of them found by consumers, none by the suite — the thirteenth (§4) found in this repo, by reading a guard that every assertion said was fine.

### 1. Step 6b's hook-reference extractor recovered ZERO — a fail-open inside the step that exists to catch fail-open

The step said to collect `hooks/<name>.sh` references **on a `command:` line**, justified as keeping the `Bash(bash hooks/run-gate.sh*)` PERMISSIONS pattern out of the set. But the hook path sits **after an escaped quote** inside the command value, so the obvious implementation truncates at the escape:

```
grep -o '"command": "[^"]*'            ->  "command": "bash \        <- truncates AT the escape
grep -o 'hooks/[A-Za-z0-9_.-]*\.sh'    ->  12
```

A consumer collected **5 of 12** and printed `Hooks verified: 5 referenced, 5 present`. Seven hooks unchecked; nothing said so. Their five came **entirely from the step's two unanchored collectors** (3 from agent frontmatter, 2 from the lib grep) — the one anchored collector contributed nothing, so **the step already succeeded everywhere it did not anchor**.

**Why it survived a release is the durable half:** a **zero** would have looked broken; a **partial** read as plausible. The anchor bought protection against a harmless false positive at the cost of a silent false clean.

Fixed with the step's own over-collection principle, already blessed for libs: collect the PATH. The single false positive (`hooks/run-gate.sh`) is a real, tracked file and costs one existence check.

**And the count is now cross-checked against an independent source** — `ls hooks/*.sh`, the filesystem, not the configuration text — with every unreferenced on-disk hook listed by name. A collector returning a partial result reads as success; two differently-sourced numbers do not agree by accident.

New consistency check `21c-3f` runs the pattern **as written in `SKILL.md`** (not a copy of it) against a shipped `settings.json`, and compares the result against hook paths sourced independently from the 127-wrapper error messages — a different region of the same file that the truncating anchor also loses. Delete-the-guard verified: with the anchor restored the collector recovers 3 and misses 7 of 7.

### 2. "The toolkit gates itself" was one-third true

v2.2.5 shipped the file the gates **READ** (root `PROJECT_CONTEXT.md`) and not the wiring that makes them **RUN**. Measured two-sided immediately after release:

```
git push --dry-run origin main   ->  BLOCKED: pushing to a protected branch (main)     POSITIVE
project .claude/settings.json    ->  absent (only settings.local.json)                 NEGATIVE
```

**The negative arm is a config read, and that is deliberate.** It was originally a timing reading — a `git commit` that "completed in 0 s against a 58-117 s **Test**" — and that reading is **retracted**: a PreToolUse hook completes *before* the Bash tool runs the command, so a timer started inside the command can never observe the hook. Nothing in this item rests on it any more. See the method lesson at the end of this section.

There was no project `.claude/settings.json` at all (only `settings.local.json`), and user-level wires only `no-push-main.sh` — `run-gate.sh` appears there solely as a *permissions* pattern, the exact confusion a consumer flagged in their own settings. So `pre-commit-test.sh` and `gate-before-merge.sh` were registered **nowhere**, and the v2.2.5 merge was not gated by `gate-before-merge.sh` (its artifact existed only because the gate had been run by hand). Every v2.2.5 assertion was green throughout: **a census over CONFIG cannot see whether the config is REGISTERED.**

This ships:

- `.claude/settings.json` at the repo root, wiring all three git gates with the fail-closed 127 wrapper, matching what the templates ship.
- A root `.gitignore` change from `/.claude/` to `/.claude/*` + `!/.claude/settings.json`. **Git never descends into an excluded DIRECTORY**, so a re-include below `/.claude/` is unreachable — with the old pattern the wiring would exist on the author's disk and ship to nobody.
- Consistency check `21c-3e`: each of the three gates is registered, each carries the **fail-CLOSED** wrapper (a git gate registered with the exit-0 WARN wrapper waves through its own absence), and the settings file is trackable.

**Three claims, three different instruments — and keeping them apart is the whole lesson of this item.** Registration is established by *reading* `.claude/settings.json`. Correct behaviour is established by *feeding* the registered command a payload. Whether the harness actually *fires* the hook needs a third instrument, and neither of the first two can stand in for it.

The registered command string was probed two-sided, executed verbatim from `.claude/settings.json` with real PreToolUse payloads:

```
POSITIVE (git commit payload)   rc=0  elapsed=55s
    PRE-COMMIT: Running 'bash scripts/verify-template-consistency.sh'...
    PRE-COMMIT: 'bash scripts/verify-template-consistency.sh' passed. (54s)
NEGATIVE (ls payload)           rc=0  elapsed=0s
```

55 s versus 0 s, with the hook naming the command it ran. **That proves the scripts parse the payload and discriminate correctly on a fed payload — it does not prove the hook fires**, because the payload is handed to the script directly and the harness is never in the loop.

**The hook does fire. The gate runs on every commit, and always did — measured from OUTSIDE the command.** Two consecutive tool calls, each stamping the time:

```
commit:      21:18:26 -> 21:19:30  = 64s
non-commit:  21:19:55 -> 21:20:02  =  7s   (turn latency)
delta ~= 57s = exactly the Test suite's runtime, measured independently
```

Confirmed independently on two consumer machines: one asserted a marker file as the **first statement of its own command** and found it PRESENT — which proves the hook ran *and completed* ahead of the command — and one measured a ~151 s wall-clock split across tool calls.

**That closes the check earlier drafts of this item left owed**, and it closes it by a different instrument than the one they named. They asked for a `git commit` to be *timed*; timing it from inside the command is exactly the invalid reading. What closes it is a clock read from outside the command, or a side effect that outlives the interval.

**The method lesson is worth more than the release.** It is consumer-authored, it is the durable output of the whole affair, and it lives here — once, so there is one place for it to be right:

- **An instrument that lives inside the thing it measures cannot observe the interval before it starts, so a null result from it is not a measurement.** The remedy is a side effect that outlives the interval: a marker file answered in one commit what two sessions of timing could not.
- **The decisive probe shape** — assert the marker as the **FIRST** statement of your own command. PRESENT there proves the hook ran *and completed* ahead of it.
- **Two agreeing measurements add no evidence when they share a method**, and the agreement is what creates the confidence. One consumer's process-sampling "corroborated" their timing; both instruments start after the hook's children have exited.
- **The pre-flight question for any probe: *what would this show if the thing DID work?*** If the answer matches the failure reading, the probe measures nothing. That is checkable before running it, and without knowing the mechanism.
- **Hold a probe to the same standard as shipped code** — both arms, and a control. The product had a suite, controls and four reviewers; the instrument had none, which is why it survived hours of scrutiny aimed at everything downstream of it.

**Consequence for our own shipped wording:** the `2 0 0` probe reported as `Gates: live` feeds payloads directly, so it proves **"the scripts parse and behave correctly on a fed payload"** — never that the hook fires. It is relabelled accordingly in `skills/sync-template/SKILL.md`. The mis-labelling originated here and consumers inherited it.

### 3. Nine further queued consumer items

- **7b's control fixture trap** (three independent reports; one reporter "nearly reported your implementation as broken"). The arm needs an untagged commit and the step never said how to pick one, so `<release-sha>~1` gets used — which on a well-tagged repo is very often *the previous release*. `describe --tags` then correctly returns a bare tag and the arm reports FAIL, indistinguishably from the `--abbrev=0` regression it guards. Now: walk back until `describe --exact-match` fails, and **assert the fixture is untagged before concluding anything about the implementation.** Position is provenance; taggedness is the property.
- **7b's stamping order.** Python dicts are insertion-ordered, so assigning into the loaded manifest **appends**: one consumer's two version labels landed 270 lines below the `lastSynced` they annotate, past the whole `files` map, where a reader checking the header sees a bare sha and concludes nothing was stamped — which is exactly what happened. 7b now rebuilds the mapping in documented order and asserts `list(manifest)[:6]`, because `template_compute_status`, `template_load_manifest` and a key check all read **by key** and are structurally blind to position. Unknown top-level keys are still preserved (measured with a planted canary).
- **`lastSyncedVersionOf` was missing from `docs/template-sync.md`'s field table** — shipped in the skill, never documented, so the two sources disagreed about the file's shape. Added, with the authoritative top-level key order beside it so the docs and the skill cannot drift apart.
- **Step 2b's named worst case was the one population NOT exposed.** It warned about *bootstrap*; both bootstrap paths (`setup-project.sh` and `.ps1`) generate a populated manifest, and neither runs this skill. A reader reasoned "bootstrap means a script I am not running, so this is not about me" — and was right. Rewritten around **adoption into an existing repository**: a minimal manifest over a tree already full of files, every one present-on-disk and absent-from-manifest, which does run `/sync-template` and is very likely where the 156-line gate was lost. Also states that an empty `new_template_files` is **structural** for a mature repo, not evidence the step ran.
- **Piping the gate discards its exit code.** `bash hooks/run-gate.sh | tail -100` reports **tail's** rc. Step 9 now says to read the `GATE PASS` line or `.gate/last-pass.json`, and to set `pipefail` if the pipe is needed — the same hazard the placeholder sweep already warns about, one command over.
- **The skill named only the short field form.** python and java ship `**Test Command**` / `**Gate Command**` / `**Build Command**`; the skill's prose said `**Test**` everywhere, so a python consumer grepping their own `PROJECT_CONTEXT.md` gets nothing and reasonably concludes the gate is unconfigured. A false clean one layer up, **in prose rather than in a regex** — the hooks were always tolerant (`\*\*Test( Command)?\*\*:`). rust-tauri's absent `**Test**` is documented as deliberate (Gate-only fallback), not a defect.
- **Annotated-tag deref.** `git rev-parse v2.2.5` is the **tag object** (`300020f`); the commit is `git rev-parse v2.2.5^{commit}` (`640ba5e`). Verifying a consumer's `lastSynced` against a tag without `^{commit}` reports a false mismatch.
- **`verify-user-level-drift.sh`'s VERBATIM INSTALL arm is now a derived line.** Delete-the-guard on our own check: over the released set it never contributes information alone. `drift == 0` already implies verbatim install, because **byte-identical is strictly stronger than same-placeholder-count**; `drift != 0` leaves staleness and substitution both live and a placeholder count cannot distinguish them. Observed during the v2.2.5 release, pre-propagation: `VERBATIM INSTALL VIOLATED … live has 4 … reference has 12` — caused by **staleness, not substitution**, printed beside a correct `4 drift`. A wrong causal claim stacked on correct information, aimed at someone mid-migration, on every release before propagation: the disabled-within-a-week shape in a check we had just added. Softening the wording was rejected (it preserves the false alarm and makes it vaguer); so was coupling it to the adjacent drift line (adjacent output is not a condition the check evaluated). It survives where it carries information: **UNRELEASED files**, which `check_file` skips entirely, are still measured and still fold into the exit code.

### 4. FOURTEENTH fail-open: a `command` the gate cannot read would have made all three git gates exit 0

**No defect was observed in the field, and none is claimed here.** §2 settles that: the hook fires and the gate ran on every commit. What this item closes is a **reachable state in the code**, found by reading it — not a symptom anyone measured.

`[ -n "$GC_CMD" ] || exit 0` stood in `pre-commit-test.sh`, `no-push-main.sh` and `gate-before-merge.sh` — **a fail-OPEN guard on a fail-CLOSED gate**, shipped since v2.0. `pre-commit-test.sh`'s own header warned about the state at `:35` and contemplated only a *missing JSON parser*; nobody considered the payload arriving with the parser present, the JSON valid, the `command` key **present**, and the read yielding nothing. In that state a security gate exits 0 in silence — which is the wrong polarity whatever produces it, and *in a gate, an unreadable input is a block, never a pass*.

**Everything once offered as a live sighting of this state is withdrawn.** An instrumented trace of `git commit` calls, and the *"the **Test** takes ~87 s, so a 1-second commit is unambiguous non-execution"* corroboration beside it, both rest on the in-command timer §2 retracts — and the instrumentation was itself applied inside the tool call whose hook had already run, so its nulls measured the sequencing rather than the hook. There was no intermittency. Do not go looking for one. The full account, including four mechanism hypotheses that died before the instrument was understood, is preserved in `.superpowers/sdd/sync-feedback/empty-payload-failopen.md` under its retraction banner so none of them is re-tried.

**The fix stands on its own merits and stays.** It is narrow, two-sided-controlled, and closes a state that exists in the code; it is not a fix for the phantom.

**The obvious fix is unsafe, and refusing it is the design.** `exit 0` → `exit 2` unconditionally would refuse every payload that legitimately carries no command — **a hard block on ordinary Bash calls**, traded for a silent gap. The delete-the-guard table below measures exactly that: with the narrowing removed, 3 of 3 `Bash payload with no command` arms flip to a refusal. So the states were separated first, and two of the three turned out to be **already** fail-closed:

| state | verdict | where |
|---|---|---|
| stdin empty or unreadable entirely | already refuses (exit 2) | `json_valid` treats empty stdin as INVALID, deliberately; `gc_read_stdin` exits on it |
| no JSON parser on PATH | already refuses (exit 2) | `gc_read_stdin`, since v2.2.0 |
| payload parsed, `GC_CMD` empty | **the live one** | the guard above |

And the live one splits three further ways, which is what the fix keys on — `gc_cmd_unreadable` in `hooks/lib/git-cmd.sh`:

- **tool is not `Bash`/`PowerShell`** → `GC_CMD` is empty *by design*. Allow.
- **no `command` key in the payload at all** → a legitimate Bash call carrying no command. **Allow** — and this is narrower than "missing or empty", deliberately: refusing an absent key would hard-block a documented, fixture-covered case (`Bash payload with no command`, shipped in all three hook sections).
- **a `command` key IS present and the read still yielded nothing** → the gate cannot do its job on a real invocation. **Refuse (exit 2).**

The key probe is a `grep` over the RAW payload, not another `json.sh` call — the same reasoning `json_session` already uses: the state being detected is one where *the parser has already returned nothing*, so asking it again proves nothing. It is also backend-invariant, so it answers identically under node, python3 and jq.

**An empty `tool_name` is included in the matched set**, and that is not incidental. The gates are registered on `Bash|PowerShell`, so an empty `tool_name` on a live invocation is the identical cannot-determine one field over — the read that came back empty happened to be `tool_name` instead of `tool_input.command`. `gate-before-merge.sh`'s `*)` arm is exactly the door it would otherwise walk through, so the refusal is checked BEFORE that hook's tool case, and the comment block that documented the arm as deliberate fail-open was rewritten rather than left contradicting the code.

**The fix is mechanism-agnostic, and says so.** The fixture drives the STATE (key present, read yielded nothing), not the cause. The traced live cause — a transient empty read on a real commit — cannot be fabricated deterministically and does not need to be: an empty string, a non-scalar value and a transient interpreter failure are one cannot-determine and warrant one refusal.

**Delete-the-guard, both halves — one deletion would have under-tested this:**

| mutation | expected to flip | observed |
|---|---|---|
| delete the `gc_cmd_unreadable` block from all three hooks | the empty-command arms | 6 of 6 flip 2 → 0 — red |
| delete only the `"command"`-key grep (refusal becomes unconditional on an empty `GC_CMD`) | the `Bash payload with no command` arms | 3 of 3 flip 0 → 2 — red |

The second is the one that matters: without it the narrowing would be decoration, and the "fix" would be the unconditional inversion this item exists to reject.

**No retroactive exposure is claimed.** Earlier drafts of this item told consumers their individual commits might be ungated. That advisory is **withdrawn** — it followed from the intermittency above, and §2 establishes that the gate ran. There is nothing to re-audit.

What survives is an epistemic point about evidence, not a gap in history:

> **A green commit does not prove the tests ran. Only an observed `run-gate.sh` output does.**

The merge path was never in question either way: `run-gate.sh` is invoked as a **direct command**, not through hook stdin, and its output is observed — test counts plus a `GATE PASS <sha>` line tied to the tree.

Method lessons kept with the investigation, not repeated here in full, but two travel: **a fed payload proves the SCRIPT runs, never that the HOOK fires**; and **a block message names *a* sufficient blocker, never *the only* one**, so "its message did not appear" is never evidence a hook did not fire. The third, and the one that cost the most, is in §2: **a timer started inside the command cannot observe the hook that precedes it** — so observe a side effect that outlives it.

### Counts

Consistency **292 → 295** (`21c-3e` contributes two assertions — registration + trackability — and `21c-3f` one). Hook fixtures **376 → 385 passed / 0 failed / 0 skipped** (§4 adds three arms in each of the three gate sections: the refusal with its message, the empty-`tool_name` door, and the other-tool control that keeps the refusal scoped). `test-hooks-parser-matrix.sh` was **not** run. `hooks/lib/json.sh` is untouched and `gc_read_stdin` — the shared reader — is byte-identical; §4 adds a NEW function to `hooks/lib/git-cmd.sh` whose only engine is `grep`, so it is backend-invariant by construction and cannot answer differently under node, python3 or jq. Stated rather than assumed: that is an argument, not a measurement, and the matrix remains the measurement.

### Downstream migration

1. **Re-copy `skills/sync-template/SKILL.md` into `~/.claude/skills/sync-template/`**, then **RESTART the session** before running `/sync-template`. A running session obeys the body it LOADED — the step-1 version marker now reads `v2.2.6` and will tell you if it did not.
2. **Definition of done is a probe that runs:** `bash scripts/verify-user-level-drift.sh` reports 0 drift against the **released tag** `v2.2.6`. Never "remember to copy the file".
3. **Nothing is removed in this release.** No hook, no template file, no agent. A `TEMPLATE_DELETED` entry on this sync is not from us.
4. **Three shipped hooks DO change (§4), and there is NO advisory about work you already did:** `hooks/pre-commit-test.sh`, `hooks/no-push-main.sh`, `hooks/gate-before-merge.sh` and `hooks/lib/git-cmd.sh`. Re-copy all four wherever you mirror them.
   - **Do not re-audit your commit history.** An earlier advisory said your individual commits might have been silently ungated. It is **withdrawn**: it rested on a timer started inside the command, which cannot observe the PreToolUse hook that precedes it. The gate fired. §2 and §4 both say so.
   - **§4 closes a state found by reading the code**, not a defect anyone hit: with the `command` key present and the read yielding nothing, a git gate used to exit 0 in silence. In a gate, an unreadable input is a block, never a pass.
   - **After the upgrade, a NEW `BLOCKED: … could not read` on a git command is possible.** That is the fix working: it is retryable, re-run the command. It is deliberately narrow — a payload with no `command` key at all still passes, so it cannot block ordinary Bash calls. Nobody has reported seeing it; no frequency is claimed.
   - **If you want to check that your own hooks fire, observe a persistent side effect** — a marker file asserted as the FIRST statement of your own command, or the gate artifact read in a LATER tool call. Never elapsed time measured from inside the command.
   - The rest of the release still touches only the sync skill, the toolkit's own gate wiring, the docs and two verification scripts.
5. Verifying a `lastSynced` against this release's tag: `git rev-parse v2.2.6^{commit}`, never `git rev-parse v2.2.6`.

## v2.2.5 — 2026-08-31

**A synced repo could not name its own toolkit version, and the toolkit did not gate itself.** Two independent self-description gaps, both found by asking a repo a question it had no way to answer.

### 1. `lastSynced` is a commit sha, and nothing else carries a version

Measured across four live consumers, every manifest answered "which toolkit version is this?" with an opaque hex string:

| repo | `lastSynced` | actually |
|---|---|---|
| Motorsport-Manager-AI-Agent | `d67b507` | v2.2.4 |
| penumbra | `707052c` | v2.2.3 |
| panoscribe | `707052c` | v2.2.3 |
| Yutraffic-Challenge | `707052c` | v2.2.3 |

No synced file carries a marker either — grepping `templates/` for `v2.2.x` returns zero hits. So resolving that sha needs the toolkit checkout **present with its tags fetched**; missing, stale or never-fetched and the answer is unavailable. Same class as the toolkit ↔ `mcp-dev-servers` version contract in v2.2.3: *"do I have the fix?"* needs a version handle, not a sha.

Two additive manifest fields, documented in `docs/template-sync.md`:

| field | value | written by |
|---|---|---|
| `lastSyncedVersion` | toolkit tag for `lastSynced` | **the `sync-template` skill — CLIENT-side** |
| `templateSyncToolsVersion` | the `template-sync-tools` version that synced | **reserved for the server — nothing writes it yet** |

**Which half shipped, plainly.** Only `lastSyncedVersion` is written, and it is written by the *skill*, not by `template_finalize_sync` — so it is reproducible (`git -C <templateRepo> describe --tags [--exact-match] <lastSynced>`, over the same repo and sha the server itself recorded) but it is **not server-authoritative**, and a repo synced by an older skill will not have it. Do not read it as a server guarantee.

**`templateSyncToolsVersion` is deliberately NOT written client-side**, and this is the one place the brief's preferred "ship it client-side" answer is the wrong one. The client can compute a tag from a sha; it cannot observe the version of the process on the other side of the MCP boundary. No `template_*` response carries one — which *is* the underlying complaint, since the consumer found on 0.1.0 this week could only discover it by describing a symptom. A user-typed or inferred number written into a server-owned file is strictly worse than an absent key, because the next reader cannot tell it from an authoritative one. The field is defined, reserved, read and reported; writing it is upstream's to own.

Both are **labels, never gates**: absent means *unknown*, never *stale*. Existing manifests stay valid untouched, nothing classifies or migrates on either field, and a sync never fails because a version would not resolve. The skill also stamps **only if the key is absent or empty**, so a future server that writes them authoritatively always wins.

The sync report gains the two lines, so a human never has to open the manifest:

```
Toolkit:      v2.2.5 (d67b507)
Sync server:  unknown (server reports no version — client never guesses it)
```

"Defined and reported but not written" needs one clarification, because on its face it contradicts "the client cannot observe the server's version": **"reported" means the summary prints a labelled slot with an explicitly unknown value** (`Sync server: unknown`), not an observed one. The slot is the deliverable; the value is honestly absent.

**`lastSyncedVersion` resolved to a bare `""` on exactly the hosts that most need it — item 1 reproducing its own problem one level down.** Client-side resolution needs the toolkit checkout present **with its tags fetched**, which is the very condition this item opens by saying cannot be assumed, and `""` is indistinguishable from "resolved, to nothing". Four distinct outcomes now get four distinct values: an exact tag; a suffixed `describe` form for an untagged commit (a real, precise answer, not a failure); `unknown:no-checkout`; `unknown:no-tags`. The key stays **absent** where this skill never ran. Bounding datum: on a host with the checkout and its 18 tags fetched, `--exact-match` resolves correctly — the failure is bounded to no checkout, a shallow clone, or a fetch without tags.

**A hazard that does NOT fire, pinned so it cannot start.** `git describe --tags --abbrev=0 <sha>` on an untagged intermediate returns the nearest **ancestor** tag — a bare `v2.2.4` for a commit strictly *newer* than v2.2.4 — so the manifest would record a version **older than the one applied**, with no error and no empty string, on exactly the consumers who sync off-tag to pick up a fix early. `""` is honest; a nearest-ancestor tag is confidently wrong. What ships is `describe --tags` **without** `--abbrev=0`, which yields `v2.2.4-3-gabc1234` and is self-evidently intermediate — but it is one "tidy-up" away, since `--abbrev=0` is what someone reaches for when the suffix looks like noise. A comment at the call site now says the omission is deliberate and why, with a two-arm control: a tagged HEAD resolves to the exact tag, and an untagged HEAD produces a value **matching `-g[0-9a-f]{7,}`**. That second arm is asserted **positively**, not as "is not an ancestor tag" — the negative phrasing passes vacuously on an empty string, a malformed value or a swallowed exception, giving a fixture the *shape* of a failing-arm test whose failing arm can go green for unrelated reasons. Every other pair in this release was re-checked against that test.

**One measured trap, now in the skill.** All four consumer manifests store `templateRepo` as an MSYS path (`/g/git/claude-code-toolkit`), which native `git.exe` spawned from Python cannot resolve — both fallbacks "fail" and the label silently comes out `""` on a repo whose tags are right there. Same sha, same repo: `''` from a Python `subprocess`, `v2.2.3` from Bash. The resolution runs in Bash and is handed to the stamping script.

**Not shipped here:** `template_finalize_sync` writing both fields itself, and any `template_*` response reporting the server version. Both live in the upstream `template-sync-tools` (`mcp-dev-servers`) repository; file them there. When they land, the client-side stamp becomes a no-op by construction — it only fills an absent key.

### 2. The toolkit did not gate itself

> **CORRECTION (v2.2.6).** This section overstated what shipped. v2.2.5 added the file the gates **READ** and not the wiring that makes them **RUN**: v2.2.5 shipped no project `.claude/settings.json` at all (only `settings.local.json`), so `pre-commit-test.sh` and `gate-before-merge.sh` were registered nowhere for this repo. Only `no-push-main.sh` was live, via user-level settings. **That is established by reading the config, not by timing anything** — this correction originally cited a `git commit` that "still completed in 0 s", and that figure is withdrawn: a timer inside the command cannot observe the PreToolUse hook that precedes it, so it was an invalid instrument. The conclusion is unchanged. Read the claim below as "the config the gates read now exists"; v2.2.6 §2 supplies the registration.

There was no root `PROJECT_CONTEXT.md`, so `run-gate.sh` printed `GATE SKIP` and `pre-commit-test.sh` and `gate-before-merge.sh` both no-opped **in the repository that defines them**. Consequences, observed: every toolkit PR merged through the artifact path as a no-op, and two of the three git gates could not discriminate in their own repo — which cost fixture coverage twice, since both the malformed-payload rows and item K's four-way matrix had to be verified against scratch repos built by hand.

`PROJECT_CONTEXT.md` now exists at the root, filled in, placeholder-free, with the **Test/Gate split**:

```
- **Test**: bash scripts/verify-template-consistency.sh                                (58-117s, every commit)
- **Gate**: bash scripts/verify-template-consistency.sh && bash scripts/test-hooks.sh  (512-619s, merge only)
- **Protected branches**: main
```

The split is the point, not an optimisation. `test-hooks.sh` builds a throwaway git repo per fixture; collapsed into one command it would put ten minutes on **every commit** in this repo — the exact trap a consumer is living in right now. **The brief's estimates were ~20s and ~600s; the measured numbers are 58-117s and 512-619s.** Both were taken on the release host over several runs, and the spread inside each range is filesystem-cache and concurrency noise on Windows — the first Test measurement was 117s purely because a suite was running beside it. Neither absolute travels to another host; the ~10× ratio does, and the ratio is what the split is for. `verify-template-consistency.sh` is unbothered by the new file (it does not mistake it for a template artifact) and four assertions now hold the arrangement in place: the file exists and is placeholder-free, `**Test**` is the consistency script *without* `test-hooks.sh`, `**Gate**` runs both, and `test-hooks.sh` unsets `RUN_GATE_ACTIVE` (item 3). Deleting the file would otherwise restore the old silence with no other symptom.

### 3. Dogfooding found a real bug on its first run — in the suite, not in the hooks

The first `bash hooks/run-gate.sh` in this repository's history went **323 passed, 19 failed**, against a `test-hooks.sh` that is 342/0 when run standalone. Every one of the 19 was a fixture that nests `run-gate.sh` in a throwaway repo.

`run-gate.sh` **exports** `RUN_GATE_ACTIVE=1` before running the gate command, to stop a `**Gate**` that invokes `run-gate.sh` from recursing until the fd limit kills it. Now that the gate command *is* `test-hooks.sh`, every nested fixture inherits that variable and trips the guard on entry: exit 2, no artifact written, 19 reds. Same value, same script, two different answers depending on who invoked it.

**Fixed in the suite, not in the hook.** The hook is doing exactly what its header says, and the leak is the harness's — `test-hooks.sh` already masks `PATH` and `TMPDIR` per case, and `RUN_GATE_ACTIVE` is the same class it had not handled. It now `unset`s the variable at the top; the one case that *tests* the recursion guard sets it explicitly per-invocation and is unaffected. The alternative — keying the guard on the repo top instead of a bare `1` — was rejected: it cannot stay recursion-safe as a single value (repo A's gate runs run-gate in B, B's runs it in A, each sees a different value and recurses forever), it would need a set inside a script that is deliberately standalone and parser-free, and it changes shipped consumer hook behaviour to paper over a test-harness environment leak. A consistency assertion pins the `unset` so the next person who reshuffles the suite header gets a red instead of 19.

This is the value of item 2 arriving on day one: the bug was invisible for as long as the gate no-opped.

**Self-reference risk, named in `CLAUDE.md`.** The gates now enforce against the repository that defines them, so a bug in `pre-commit-test.sh` can block the commit that fixes `pre-commit-test.sh`. The documented escape is the pre-existing kill switch `<cwd>/.claude/git-guard-off` — read the block message first, since it is far more often a real red gate than a broken hook.

**Fixture re-check, as asked: nothing should be simplified.** The committed fixtures already build their own repos through `mkrepo`; pointing them at the toolkit checkout would couple the suite to the very `PROJECT_CONTEXT.md` under test and make it non-hermetic on hosts that run the suite from a different tree. What genuinely got easier is *ad-hoc* verification — a hand-built scratch repo is no longer needed to watch a gate discriminate — and that is where the benefit lands.

### 4. The sync destroyed a file that was present on disk — real data loss, already suffered

Reported by a consumer who lost a 156-line project-specific gate.

`template_compute_status` puts a path in `new_template_files` when it is absent **from the manifest**, and never looks at the disk. Step 5 then applied `source="template"` to every entry the user said yes to — with no disk check. Step 6b rule 4 said the opposite for exactly this class (present at the project root, untracked in the manifest → register `source="skip"`, never write), and **step 5 runs first, so the destructive rule won**. The user could not save themselves either: they were asked "add this new file?" about a file that already existed with their content in it.

**The backup could not cover it, which is what makes it severe.** Step 2b backs up *manifest-tracked* paths; not being manifest-tracked is the defining property of this class. The reporter recovered only because the file happened to be git-tracked — a gitignored one would be gone.

Measured against the real `template-sync-tools` server, scratch project, `hooks/run-gate.sh` present on disk with local content and absent from the manifest:

```
hooks/run-gate.sh in new_template_files: True     (29 entries, none carrying any disk fact)
ARM 1  source="template"  (shipped)     project content survived: False
ARM 2  source="skip"      (corrected)   project content survived: True  + manifest entry returned
```

**The hoisted invariant is NOT what fixes this, and the evidence is the reporter.** An invariant of exactly this shape *already existed* — step 6b rule 4 states the prohibition for this class in near-identical terms, they had read it, and they still called `source="template"` in step 5. The invariant is an abstract prohibition at the top; the action is a concrete imperative naming a tool call, minutes of reading later, and **when executing literally the imperative at the point of action beats the rule stated elsewhere**. Adding a second invariant would repeat the mechanism that just failed. So step 5 is **restructured to make the destructive call unreachable**: it branches on disk presence first, and `source="template"` appears only inside the "does not exist" arm. A reader following it literally *cannot reach* the wrong call rather than being expected to remember not to. **I1** — a file that exists in the project is never written from the template without an explicit conflict resolution — remains, as a backstop, alongside **I2** (see item 8). Scope is confirmed complete: every other `source="template"` site in the skill was audited; step 3 is manifest-tracked by definition and 6b step 3 is explicitly guarded by MISSING. Step 5 was the only hole.

**And a present-on-disk path is now surfaced as a CONFLICT, not a silent skip.** Skipping is safe but it *hides* that the template ships a different version of a file the project already has — semantically both sides have content, which is the definition of a conflict. Under a silent skip the consumer who lost the file would have been told nothing and would never have learned the template's `run-gate.sh` existed and differed — **which is the comparison that produced item 7 of this release.** So the normal three options are offered, **defaulting to keep-mine**, with the diff shown: safe by default, and the user learns the template has a version. Every such path is listed individually under `Skipped:`/`Conflicts:` — never as a count, which is how the one file someone cared about goes unnoticed. `source="skip"` remains the mechanism for the keep-mine outcome: it registers a manifest entry from the project's own content *without writing*, so future template moves arrive as ordinary conflicts with real diffs.

**Bootstrap is the worst case and the original writeup did not cover it.** A fresh bootstrap has an empty manifest, so **every hand-written file in the tree is simultaneously present-on-disk and absent-from-manifest** — the entire destructive intersection at once, on the one path where step 2b's manifest-scoped backup protects nothing at all. Now stated explicitly, and covered: **step 2b's backup set is extended to `new_template_files` ∩ exists-on-disk**, which is the only mechanism on the table that reaches the gitignored member of that class — the file with no history, no diff and no undo. 2b is *not* reordered to make that work: measured against the shipped skill, 2b already sits after Compute Status, so `new_template_files` is in hand. (The confusion came from its *label*: "2b" reads as belonging to step 2's inputs when it is sequenced after step 2's output. Moving a step whose whole contract is *before any write* is exactly how the next data-loss bug gets introduced.)

**A post-apply guard, and two ways it could have shipped broken.** After step 5's last write, every keep-mine path is byte-compared against its 2b backup.

- A `git status --porcelain` invariant was proposed first and **rejected**: porcelain does not list ignored files without `--ignored`, so it is blind to precisely the severe case — present on disk, manifest-untracked **and gitignored**. It would have had overlapping coverage of the recoverable case and zero coverage of the unrecoverable one. The byte comparison does not depend on git's visibility rules at all.
- Keyed on the **path list**, the guard reproduces the very bug it closes: a user who deliberately chooses accept-template *should* see the bytes change, and the guard would fire on a correct, user-approved outcome — after which someone weakens it and the hole reopens. **That is how item 4 happened in the first place**: two rules, each right in isolation, contradicting for one class. So the guard is scoped by the **recorded resolution** — the manifest already carries `"resolution": "keep-mine"` where `source="skip"` set it, and omits the key elsewhere (verified populated on a live consumer manifest). Step-4 keep-mine files are explicitly out of scope: they are ordinary tracked paths that 2b does not back up, and pulling them in would hard-error a correct sync.

> **The durable rule from this round, stated in the skill next to both guards: a guard must be keyed on the DECISION that was made, not on the list the file arrived in.** A list describes provenance; a guard enforces intent. It outlives every specific fix here — item 7's clamp is the same rule one layer down.

**The guard itself could fail by reporting success**, which is the signature of the bug it guards: a byte comparison against a backup that does not contain the path finds nothing to compare and passes. So it asserts the backup **covers** each path first, and a missing backup entry is a **hard error, not a clean result** — with the reason in the step text, or the next reader deletes it as a redundant existence check.

**Upstream, filed separately:** `template_compute_status` should carry `present_on_disk: true` on `new_template_files` entries, so a client cannot get this wrong. The client fix depends on the agent remembering to check; the server fix makes it structural.

### 5. The placeholder sweep's `--include` never applied — and the v2.2.4 measurement was taken with it inert

`grep -rn -- '{{…}}' .claude hooks --include='*.sh'` parses the `--include` as another **path**. Two live consequences, both reproduced by a consumer on GNU grep 3.0 (Git Bash / Windows) and re-measured here on a planted fixture of `conf.json`, `doc.md` (line 1 `# {{FOO_BAR}}`) and `s.sh`:

```
SHIPPED (options after paths):   conf.json, doc.md, s.sh    filter inert, every type matched
                     stderr:     grep: --include=*.sh: No such file or directory
CORRECTED (options first):       s.sh                       correct
SHIPPED + comment filter:        conf.json, s.sh            <- doc.md's "# {{FOO_BAR}}" DROPPED
CORRECTED + comment filter:      s.sh                       correct
```

The third row is the defect that matters: a **genuine markdown placeholder silently eaten**, because arm 2's shell-comment filter reads `# {{FOO}}` as a comment. The sweep failing at its entire job, quietly — the same shape as the BOM false-clean the v2.2.4 arms were written to prevent. Fixed by putting the options before the paths, and `verify-template-consistency.sh` now pins that ordering, since it is the only part of this item with executable surface.

**Say it plainly: the v2.2.4 "22 hits → 0" sweep measurement was taken with this filter inert.** The net result was still correct — arm 1 covers markdown properly and both planted controls fired — but it was correct **by luck rather than by construction**, and a number that happens to be right is not evidence the thing that produced it works.

**Keeping stderr visible is necessary but not sufficient — the EXIT CODE hides too.** A malformed `grep` invocation exits **2**, but arm 2 is a pipeline, so a bare `$?` is the *last* grep's status and the 2 never surfaces: anyone wrapping the sweep in a script that tests its result gets a clean-looking answer even with stderr unsuppressed. `set -o pipefail` (or a `${PIPESTATUS[0]}` check) now ships with the sweep. Stderr caught this for a human; the exit code is what catches it for a script.

**A whole class both arms are blind to, decided deliberately rather than by omission: placeholders inside FENCED CODE BLOCKS are OUT OF SCOPE.** A reviewer scanning unfiltered found a consumer's `CLAUDE.md` carrying `{{BUILD_COMMAND}}`, `{{TEST_COMMAND}}` and `{{FORMAT_COMMAND}}` unfilled inside its Quick Start block — arm 1 misses them (not a `- **Key**:` line), arm 2 misses them (not `.sh`), and fixing `--include` does not touch it. **The decision is to leave them out, and the skill now says so with the reasoning.** First, it is the same constraint that narrowed arm 1 to begin with: a pattern broad enough to reach fenced blocks flags the toolkit's own *documentation* of placeholder handling — including the sweep's own source and every template's Quick Start — and the better the handling is documented, the noisier its own detector becomes. Second, the failure this sweep exists for is a config value read as data by a **tool**: v2.2.0's `- **Protected branches**: {{DEFAULT_BRANCH}}` silently unprotected trunk. A fenced snippet telling a human what to type is read by a human, who has the surrounding sentence — in the reported case the file's own "Replace placeholders above with your project's actual commands." The residual gap is **named** in the skill rather than left implicit, and the fact that would reverse the decision is stated: a fenced-block placeholder that some tool parses. There is not one today.

**No `2>/dev/null` anywhere near the sweep**, and the skill now says so in a comment. That `No such file or directory` was the only signal the invocation was malformed; the reporting consumer had wrapped the shipped line in `2>/dev/null` in their own script and so could not see it. After the ordering fix the error is gone anyway — the principle is for the next mistake. A guard whose diagnostic is suppressed is not a guard.

### 6. `bash -n` driven from Python on Windows checks nothing — it returns 127 for everything

Reported as a false FAILURE; the measurement is worse than that. The bare name `bash` does not resolve to the shell you meant: `shutil.which('bash')` reports `C:\Program Files\Git\usr\bin\bash.EXE`, while `subprocess.run(['bash', …])` executes **WSL** bash, which cannot see a Windows path. One language's standard library, two mechanisms, two different programs. Reproduced on two hosts; re-measured here:

```
interpreter                             valid  broken  missing  directory
bare name 'bash'                          127     127      127        127   <- indistinguishable
shutil.which('bash')  (Git\usr\bin)         0       2      127        126
C:\Program Files\Git\bin\bash.exe           0       2      127        126
C:\Program Files\Git\usr\bin\bash.exe       0       2      127        126   <- IDENTICAL to bin
```

All the bare-name rows are identical, so the check could not distinguish anything — a consumer following step 4 would go hunting a syntax error in a file that is fine. Same class as the `command -v python3` App-Installer stub: the name resolves, the program is not the one you meant.

**Two things this entry originally said were wrong, and both are corrected here rather than smoothed over.**

**(a) The prescribed fix hardcoded `C:\Program Files\Git\bin\bash.exe` and warned against the `usr\bin` path `shutil.which` reports. Both halves are withdrawn.** The last two rows above are the comparison that warning was written without ever running: `bash -n` parses without executing, needs no path translation, and the two binaries are indistinguishable. And the hardcoded path **does not exist on Linux, WSL or macOS**, so shipping it makes the check unrunnable everywhere except this one host — while any fallback to the bare name restores the bug it was meant to fix. An unmeasured warning is worse than no warning: it teaches the next reader to distrust the correct binary. The root cause is narrower than the fix assumed — **`shutil.which(name)` and `subprocess.run([name])` resolve the same BARE NAME by different rules; they cannot disagree about an absolute path** — so the shipped fix is one host-agnostic line with no platform knowledge in it: `exe = shutil.which("bash")`, then only ever exec `exe`.

**(b) "Treat `rc=127` as the check did not run" was a FAIL-OPEN, and would have been the eleventh in this series.** `rc=127` is bash's own verdict *about the file it was handed* — "No such file or directory". It is not "the interpreter failed to launch". As written, the rule waves through `bash -n hooks/deleted-thing.sh` on a manifest still referencing a script that is gone — **a missing hook script is exactly the condition this toolkit's 127-wrapper exists to catch**, the one mechanism the v2.2.1 entry calls "the only thing that turns a fail-open into a fail-close". Shipping it would have reinstalled that fail-open one layer up, inside the checker, in the release that adds a reserved code for making failure modes distinguishable.

The distinction actually wanted is **structural and needs no exit code**: "the interpreter did not launch" is an *exception*, not a return code — Python raises `FileNotFoundError` before any rc exists (verified). The skill now ships this table, and `hooks/lib/git-cmd.sh` states next to its own 127 line that the hook meaning does not carry across to a checker you invoke yourself:

```
FileNotFoundError  -> could not check; name the interpreter. THIS is "did not run"
rc 0               -> pass
rc 2               -> syntax error — the ONLY fail verdict
rc 126             -> could not READ it (permissions, or a DIRECTORY passed where a
                      script was expected). ERROR; print the path
rc 127             -> bash could not find THE FILE. ERROR; print the path
anything else      -> unknown. ERROR
```

`rc 126` was unhandled everywhere before this round — a directory passed where a script was expected lands there rather than at 0, so it is now an explicit arm.

**Process note, because this is the second time the same move produced a wrong instruction.** Round 2 measured the datum that contradicts (a) — it recorded that `usr\bin\bash.exe` by explicit path also returns 2, i.e. the breakage is the PATH lookup and not that binary — and then shipped the unchanged fix anyway. The datum was one step short of its own conclusion. **A brief that describes code is a secondary source**; the cheap discriminator is *did this come from the thing, or from a description of the thing?* Every wrong instruction in this release shares that tell: an unrun comparison, an unopened file, a label inference, a probe's own flag read as the implementation.

### 7. A guard that fires correctly, then tells you to retry what cannot succeed

`run-gate.sh`'s `RUN_GATE_ACTIVE` guard (v2.1.3) is right: a project whose `**Gate**` value is `bash hooks/run-gate.sh` — a natural value — would otherwise recurse. But adopting the template's `run-gate.sh` on such a project turns every gate run into a failure, and the guard's accurate one-line diagnosis was then buried under two layers of generic text that **both said "fix the failures and re-run"**:

```
BLOCKED: **Gate** must not invoke run-gate.sh itself          <- accurate, and correct
GATE FAILED: '…' exited nonzero. Fix the failures and re-run 'bash hooks/run-gate.sh'.
BLOCKED: 'run-gate.sh' failed — re-run it and fix the failures before committing.
```

A hard-blocked repo and circular advice. **The defect is not the wording** — the outer handler had no way to tell a *terminal* failure from a *retryable* one, so rewording this guard would leave every future guard to hit the same wall and every outer handler to remember a special case.

**THE BRANCH IS THE FIX; THE NUMBER IS ONLY A NAME — and the brief had this backwards.** `run-gate.sh`'s self-reference guard has exited a distinct, non-generic code (`2`) since **v2.1.3**, and no outer handler ever read it: before this release **no script in `hooks/` captured `$?` into a variable or compared an exit code against anything at all**. The advice was circular not because the code was indistinguishable — it already was — but because **nothing looked at it**. So the load-bearing half of this item is `pre-commit-test.sh` learning to *capture and branch*; renaming 2 to 78 while the callers still tested truthiness would have changed nothing observable and shipped the same circular message with a fresh number. The rename is still right, for a different reason than the one first given: `2` is already the hooks' own **block** code, so the moment anything does branch, a terminal *gate* condition and an ordinary *hook* block would be indistinguishable.

> **`GC_TERMINAL_RC = 78` means TERMINAL. The `sysexits.h` name is a coincidence, not a rationale.** The original justification — 78 is `EX_CONFIG`, "configuration error" — is withdrawn twice over. First, the class is wider than configuration: the self-reference guard *is* a config error, but "not inside a git repository" and a consumer's missing-dependency preflight are **environment** errors; all three are terminal and only one is a config error, so anyone checking the number against `sysexits.h` would conclude two codes are needed and re-fragment the class this exists to unify. Second, a *documented* code is **more** likely to collide, not less, because other sysexits-aware programs emit 78 for its documented meaning. All meanings live together in `hooks/lib/git-cmd.sh` — including the note that `0` is overloaded at the success end (passed **or** did not run), which v2.2.4's BOM bug is exactly the mechanism for making live. Not fixed here; documented so the next person adding a code sees the whole shape.

**78 is an INTERNAL signal and never a hook's own exit status.** The harness treats every non-zero, non-`2` PreToolUse exit as a *non-blocking* error and lets the tool call proceed — so a hook that *exits* 78 warns and **allows**. `run-gate.sh` may return 78 because it is a runner, not a hook; `pre-commit-test.sh` still exits **2** when it blocks and uses the 78 only to pick which remediation text to print. Both arms are asserted.

**The clamp — and it is what makes 78 safe, not the number.** Until this release every nonzero from the gate command collapsed to a hardcoded `exit 1`, because `$?` was never captured. *That was already a clamp, and it existed by accident.* Giving the guard a distinguishable code is precisely the change that leads someone to refactor that line into `rc=$?; exit $rc` — at which point a consumer gate command exiting 78 for its own reason inherits the terminal remedy *"edit your `**Gate**:` value"*, printed over a plain test failure. That is **inverted** advice, strictly worse than the generic retry line it replaced, and quieter. Real: a peer's `scripts/gate.mjs:43` is `process.exit(res.status ?? 1)`, the child's code verbatim, and `uv run` propagates a child's code exactly. So the clamp is now **explicit and controlled**: a gate command's 78 is mapped to 1 before it is read.

**Which creates a contradiction the brief did not see, and it is resolved with provenance rather than with the number.** In the motivating case the gate command **is** `run-gate.sh`, so the terminal 78 arrives *through* the clamp — clamping it unconditionally would swallow the one signal this item exists to deliver, and turn the existing two-arm fixture red. The exit code carries a **value**; what the outer layer needs is **provenance**. So the recursion guard touches a marker file inside the outer run's temp dir (`RUN_GATE_TERMINAL`, exported before the gate command runs and inherited at any nesting depth, including through a wrapper), and the clamp fires only when the marker is *absent*. Keyed on **who decided**, not on the number — the same rule item 4 below states for the sync skill. Zero false positives in either direction, and no substring guess about what the gate command "looks like".

**There was a SECOND terminal guard already in the file, and shipping without it would have fixed one instance of a class this release names.** `run-gate.sh`'s *"not inside a git repository"* exited **1**, so a consumer running the gate from outside a checkout got `GATE ERROR: not inside a git repository` followed by `re-run it and fix the failures` — the identical circular advice, in a guard that already existed rather than a hypothetical future one. Re-running from the same cwd cannot make that directory a repository: it is terminal, and it moves to 78 in the same commit, with a remedy line naming the fix. Its sibling `cd "$REPO_TOP" || exit 1` **deliberately stays 1**, and the file says why: a `cd` failing on a path git *just* resolved is a transient environment fault — a race, a permissions change, an unmounted share — where retrying can legitimately succeed. That sentence is what stops someone "consistency-fixing" it later. A third member of the class exists in the field (a consumer's `pytest-cov` preflight, remedied by `uv sync`, exiting 1 today); they will move it to 78 *after* the outer handlers ship the branch, not before, which is the correct sequencing.

`run-gate.sh` exits 78 from the guard with the **specific remedy as the last line** (*edit `**Gate**:` in `PROJECT_CONTEXT.md` to your real build/test commands — `run-gate.sh` RUNS that value, so it cannot BE that value*), and propagates 78 when its gate command exits 78; its terminal arm is deliberately silent, because only the guard knows the remedy and a trailing summary would bury it again. `pre-commit-test.sh` suppresses its retry advice **structurally** — it tests the code, matches no message and names no guard, on both its run-gate path and its direct-eval path — and still blocks with exit 2, since 78 is consumed there and never handed to the harness, whose contract is 0/2. Any future terminal guard inherits the behaviour by exiting 78.

`run-gate.sh` must stay standalone (it has to run with no JSON parser on PATH, so it cannot source `git-cmd.sh`), so it repeats the literal exactly as it repeats `GC_KEY_PRE` — and `verify-template-consistency.sh` now asserts the two copies agree. That census is the part that stops the next instance: a silent drift would turn the terminal failure back into an ordinary one with nothing red to show for it.

The census asserts **name and value**, not the name alone — `grep -qF 'GC_TERMINAL_RC=78'` in both files — because two copies that are *different numbers* pass a name-only census as readily as one. (The `GC_KEY_PRE` census it is modelled on was already value-checking; the pair of name-only checks next to it are *bypass* censuses over call sites, where the name is the right thing to look for.)

Fixtures assert **both** arms of every guard, because a one-armed fixture cannot catch a suppression that fires on everything: terminal (78, no generic advice, remedy last, `pre-commit-test.sh` blocks 2 without retry advice) and ordinary red (`run-gate.sh` still exits 1, both layers still print the retry advice); a gate command exiting 78 for an **unrelated** reason clamped to 1 with the retry advice restored, against the nested case where the 78 must survive; and the not-a-git-repository guard returning 78 against the ordinary red gate returning 1. Each was verified **by deleting its guard** and confirming the control goes red — a control that still passes with its guard removed is decorative and tests the surrounding machinery instead.

**`gate-before-merge.sh` is unchanged, and this is a deliberate deviation from the brief, which named it too.** It observes an *artifact*, never an exit code — it invokes nothing — so it has no terminal signal to suppress on. The only way to give it one would be a sentinel file written by `run-gate.sh`, which would be stale by construction: a repo whose `**Gate**` had been fixed but not yet re-gated would be told it has a terminal configuration error it no longer has. Replacing circular advice with wrong advice is not an improvement. Its message ("run `bash hooks/run-gate.sh`, then merge") is correct in every state except the one `pre-commit-test.sh` now diagnoses first — and a consumer in that state hits the commit gate before the merge gate.

### 8. Four smaller corrections to the sync skill, all from consumer syncs

- **New files arrive after `settings.json` in the numbering, and 9 of 11 of them were hooks it wires.** Following step 3's "settings.json last of the enforcement wiring" literally, then adopting new files in step 5, installs a `settings.json` naming nine scripts that do not yet exist — every matching tool call exits 127 and fails closed. The reporter ignored the numbering and applied libs → hooks → agents → settings.json → docs, which is right. Now stated as invariant **I2** — and as a **PRECONDITION checked at the point of the write**, not as an ordering rule: before writing `settings.json`, verify every `hooks/` path it references exists and is non-empty, and refuse otherwise. An ordering rule silently degrades the next time a step is inserted or renumbered, which is exactly how this bug arose; a precondition does not. (Untested from the field: none of the reporting consumer's four syncs brought new hook or lib files, so nobody has confirmed or refuted the ordering break in practice.)
- **Step 9's own commit is blocked by the gate it just installed** — the sixth instance of this trap this week. `gate-before-merge.sh` scans the whole command string, and a template-sync commit message *naturally describes merge-gating changes*. Step 9 now prescribes writing the message to a file with the Write tool and using `git commit -F <path>`; the short `-m` it used to carry dodged the gate by luck, not design. **The same trap sits one command later in `gh pr create --body`**, and a sync PR body describes gate changes by its nature — `--body-file` or `--fill` instead. One reviewer dodged it only by using the GitHub MCP tool rather than `gh`, which is luck again, so the skill now states the general rule: **any text describing gate changes goes in a FILE, never in a command string.** Field evidence in favour: one consumer already writes the sync commit message to a file and uses `git commit -F` on every sync — four running — precisely for this reason. The prescription documents existing practice.
- **Step 2b's assertions are now labelled by what each one can tell you, and the non-empty one gets a control.** The `\r` defect that v2.2.4 fixed was caught by the three-method **cross-check**, not by the non-empty assertion: one method disagreed with two others, which *localised* the fault to path hygiene. The non-empty assertion would have fired on the same defect and reported only "empty", sending the consumer hunting a manifest bug that did not exist — a path-hygiene artifact wearing the costume of a real finding. Both stay, with that difference stated: **it tells you something is wrong, not what.** It has never fired in four syncs, which is what an invariant is supposed to do — and it is the only guard that survives both cross-check arms being wrong *together*, since both call `git check-ignore`. It stops being untested cheaply: plant a known-gitignored temp path and a known-not-ignored one, assert the first comes back and the second does not. **Both arms**, because a positive-only control passes just as happily against a derivation that returns every path — and this step explicitly permits a superset fallback, so that is a live failure mode, not a hypothetical one.
- **The item this round expected to find here does not exist, and saying so is the point.** A defect was reported in step 2b's shipped example code — a Python one-liner printing paths in text mode, emitting `\r\n`, which `mapfile -t` strips only `\n` from. **Step 2b ships no such snippet.** Since v2.2.4 it prescribes `sys.stdout.buffer`, carries the CR guard verbatim, and names Method 2 as the more exposed of the two precisely because its path source is left to the implementer. Reported as a contradiction rather than "fixed" by inventing the defect; what survives of the item is the two lessons above.
- **Step 7's part-hash hint is silent on a recently-synced repo** (`hint: ""` on all 36 entries of one consumer, because the last two syncs already re-registered everything). One clause added: an empty hint set is the healthy state, not a missing step — the clause exists for manifests that predate the part-hash fields.
- **Step 2b is unexecutable where Bash `git` commands are hard-blocked** — both prescribed backup methods shell out to `git check-ignore`, and the step anticipated a false clean but not a hard block. This reaches only consumers on pre-v2.1 configs (`block-bash-vcs.sh` was removed from this toolkit in v2.1). Git-free fallback added: prefer the server's `template_list_gitignored`, else parse `.gitignore` and back up the manifest's path list as a **superset** — over-copying costs disk, under-copying costs the file. Skipping 2b because the check will not run is a 127 read as a verdict.

### 9. Round 4 — the boundary that was not clamped, two warn-and-allow exits, and a label that goes stale after being right

**`pre-commit-test.sh` clamped one path and not its parallel.** The run-gate path is safe because `run-gate.sh` clamps its own gate command's 78 internally, keyed on the provenance marker it created — so a 78 emerging from it has already been *decided* to be a terminal guard talking. The `eval "$TEST_CMD"` boundary has nothing behind it: `$TEST_CMD` is a consumer's `**Test**` value, or the raw `**Gate**` value when `run-gate.sh` is absent beside the hook, and 78 is `EX_CONFIG`, which real programs emit. **So the identical gate command got opposite remediation depending only on whether `run-gate.sh` sat beside the hook** — contradicting the conventions block shipped in the same commit (*"a hook NEVER forwards a child's exit code"*), and the same *fixes-one-instance-of-a-class-it-just-defined* shape that forced the second terminal guard into round 3. The boundary is now clamped, the terminal arm it made unreachable is deleted rather than left as a branch nothing can observe, and **the asymmetry between the two boundaries is stated in the file** because it is real. One residual edge is recorded rather than engineered around: `**Test**: bash hooks/run-gate.sh` over a self-referencing `**Gate**` loses the terminal *framing* (never the guard's own remedy, which still prints) — two pathologies at once, and attributing across a boundary this hook did not create would mean rebuilding a causal chain out of a file.

**`exit 1` from a PreToolUse hook is warn-and-ALLOW — the twelfth instance of this release's defining shape.** The harness treats every non-zero, non-2 PreToolUse exit as a **non-blocking** error and lets the tool call proceed. Both `cd "$REPO_PATH" || exit 1` sites in `pre-commit-test.sh` therefore let a commit through **ungated** when the resolved repo path was unreachable: cannot-determine permits. Pre-existing, and in `main` too — but only *knowable* since this release documented the harness contract. Both are now `exit 2`, naming the path. **Deliberately 2 and not 78**, on the axis round 3 settled: a `cd` failing on a path git just resolved is a transient **fault**, not a settled condition, so "re-run it" is honest advice — which is also why `run-gate.sh`'s sibling `cd "$REPO_TOP" || exit 1` correctly stays 1 (it is a runner, not a hook). Reaching either site needs the directory to vanish between the `PROJECT_CONTEXT.md` grep and the `cd`, a race no fixture can honestly drive, so the property is asserted **structurally**: no `exit 1` may appear in a registered git gate.

**A stale version label is worse than an absent one, and step 7b's never-clobber rule guaranteed staleness.** Rule 2 (*"only if the key is absent or empty — the client never clobbers a value it did not write"*) applied to **both** version fields. Correct for `templateSyncToolsVersion`, which is server-owned; **wrong for `lastSyncedVersion`**, a pure function of `templateRepo` + `lastSynced`, and `lastSynced` changes on every sync. Harmful or vacuous with no third case: if `template_finalize_sync` preserves the key, every later sync leaves a confidently-wrong label; if it drops it, the rule was dead code there. That one clause undid all of item 1's honest-unknown work — *absent* reads as unknown and sends the reader to the sha, *stale* reads as authoritative and answers **"do I have the fix?" wrongly**, which is the exact question the field was added to answer, failing hardest on the consumers who sync most often.

Fixed as a **class exclusion, not a named exemption**, so the next derived field cannot land in the same trap:

> **Never-clobber exists to protect values the client cannot REPRODUCE.** A derived field is by definition reproducible, so it is not in the class the rule protects, and applying the rule to it converts *"do not destroy information"* into *"preserve a wrong answer"*.
>
> **A derived field is rewritten with its source, or not at all.** If `lastSynced` changes, everything computed from it is recomputed in the same write.

`lastSyncedVersion` then falls out automatically and never-clobber applies **solely** to `templateSyncToolsVersion`, for the stated reason rather than by enumeration. **Backstop shipped too**, for when the exclusion is forgotten — round 3's provenance move one level up: *a version label that cannot be checked against the thing it labels is a value that needs provenance*. A new `lastSyncedVersionOf` records the sha the label was computed from, so a reader compares it to `lastSynced`: match means good, mismatch means stale **and known stale**. A confidently wrong answer becomes a detectable one.

**The G5 guard was keyed on provenance again, one layer down.** Its check set excluded *step-4 keep-mine files as a category* — keyed on **which step produced the resolution** when the property that matters is **whether step 2b's specification covers the path**. Those diverge in the direction that loses coverage: a step-4 keep-mine file that is **gitignored** is in 2b's set (a), *is* backed up, would compare fine, and the blanket exclusion dropped it — manifest-tracked, gitignored, keep-mine: no history, no diff, no undo, exactly the class 2b exists for, and **`CLAUDE.local.md` resolved keep-mine is the routine instance, not a corner case.** The set is now `keep-mine ∩ (set a ∪ set b)`, with no step attribution anywhere; step-4 non-gitignored files fall out on their own. And the set is **derived from the specification, never from the backup directory's contents** — otherwise the coverage assertion is vacuous by construction and a 2b derivation failure silently shrinks the set until the guard passes, a guard failing by reporting success while guarding a bug whose signature is failing by reporting success.

**`RUN_GATE_TERMINAL` leaked into the suite, in the worse direction.** `test-hooks.sh` unset `RUN_GATE_ACTIVE` but not the marker path. Under self-gating a fixture's nested recursion guard touches **the real outer run's marker**, and the outer clamp then declines to fire — a genuinely retryable failure reading as terminal, the inverted direction. Latent (the chain must also exit exactly 78), and the same environment leak this release already fixed once. Unset plus a companion pin in the verifier.

**A running session obeys the body it LOADED.** Measured live: an installed `~/.claude/skills/sync-template/SKILL.md` byte-identical to the held branch while sessions started earlier were still executing the v2.2.4 body — so *"re-copy"* and *"drift reports 0"* both pass while every live session runs the old steps. That is this release's own bug moved one layer out: the artifact that runs is not the artifact you verified. Three closes: a **version marker inside the skill body** that step 1 asserts against the installed file and the report states, so a stale session fails loudly on its next invocation; the DoD now says **RESTART-REQUIRED, not re-copy** (the report has told users *"restart before relying on changed agent definitions or skills"* for several versions — the skill knew this about agents and not about itself); and `verify-user-level-drift.sh` now compares against **the last released tag, not the working tree**, because "0 drift" against an unmerged branch certified that an unreviewed, ship-blocked revision had reached a user's machine, which is the opposite of what the probe is for. **State the limit plainly: the marker cannot rescue sessions already at risk** — a session running an *older* body has no assertion in it to fire and can never self-detect. It prevents the next occurrence only.

**The sweep's exit contract is inverted and nothing said so.** `set -o pipefail` is correct, but it leaves `0 = hits found (a problem)`, `1 = clean (success — grep's no-match)`, `2 = malformed invocation`. So `if ! sweep; then fail` marks every clean tree broken, and since the skill mandates putting logic in a script file, `set -euo pipefail` typed from muscle memory **aborts the script on a clean sweep**. The contract is now stated, with *check for 2 specifically; non-zero alone is not an error*, and `pipefail` is **scoped to a subshell** so it cannot change the exit semantics of the hosting script's later pipelines.

**Two comments the mechanism needed.** The provenance marker is a **FILE**, and that is load-bearing on Windows: MSYS rewrites a POSIX-looking env value crossing into a native Windows process (`/tmp/…` → `C:/Users/…/Temp/…`), and since the path comes from `mktemp -d` this happens in the real script — it survives only because both spellings resolve to the same file and the translation is consistent both ways, **never because the value passes through untouched**. Compared as a string it would break silently on Windows and nowhere else. And the marker's honest limit: it proves *a* nested `run-gate.sh` exited terminally during this invocation, **not** that *this* `$GATE_RC` came from it — `bash hooks/run-gate.sh; some-other-tool` sets the marker and then takes its rc from the second command. Contrived, no fix wanted; the comment simply no longer reads as though the marker settles provenance outright.

**Two items closed rather than implemented.** The step-2b `sys.stdout.buffer` report (item L) is **retracted**: it has been prescribed since v2.2.4 and the defect was in the reporter's own scratchpad script, never in the shipped snippet — third instance in one thread of *my instrument's property reported as the system's*. And **K3's second half — "nobody hardcodes a bare `78`" — was NOT satisfied before this round**, contrary to an earlier summary: the value census asserted the two definitions agree, and nothing asserted a third site could not appear as a literal. Checked in the file rather than taken from the summary; the bypass census (verifier check 21c-2e) closes it now.

### 9b. Round 5 — THIRTEENTH fail-open: a config VALUE could kill the hook, and the census that should have caught it reads the wrong surface

**`eval "$TEST_CMD"` ran in the hook's own shell.** `hooks/pre-commit-test.sh` evaluates the consumer's `**Test**` value — or, where `run-gate.sh` is not installed beside it, the raw `**Gate**` value — and a value whose top level reaches `exit` or `exec` therefore terminated **the hook itself**, bypassing the if/else that decides the verdict. Found by independent QA, verified by execution; **pre-existing since v2.1.x, not a regression of this branch.** Measured, before → after:

| `**Test**` value | before | after |
|---|---|---|
| `exit 1` | hook exit **1**, `BLOCKED` lines **0** | exit 2, 1 |
| `exec bash -c "exit 1"` | hook exit **1**, `BLOCKED` lines **0** | exit 2, 1 |
| `exec bash -c "exit 78"` | hook exit **78**, `BLOCKED` lines **0** | exit 2, 1 |
| control `bash -c "exit 1"` | exit 2, 1 | exit 2, 1 |
| control `true` | exit 0, 0 | exit 0, 0 |

A non-2 PreToolUse exit is **warn-and-ALLOW**, so every one of those let the commit through **ungated and silently**, and leaked the captured `$OUT` file. The 78 row additionally violated the invariant this very release documents — *78 is never a hook's own exit status; a hook never forwards a child's exit code*. `exec` is this codebase's own idiom: the R5e fixture wrapper uses it.

**Reachability is consumer-authored only** — no shipped `templates/*/PROJECT_CONTEXT.md` and nothing `setup-project.{sh,ps1}` derives contains that shape. Hence major, not critical. `gate-before-merge.sh` evals no consumer command and is clean (probed: exit 2).

The fix is one pair of parentheses — `( eval "$TEST_CMD" ) > "$OUT" 2>&1`. A subshell contains both builtins that end a process: `exit` ends the subshell, `exec` replaces the subshell's process, and either way `$?` is a child's status reaching the test like any other. **Stated narrowly on purpose:** this is containment of `exit` and `exec`, *not* immunity to arbitrary consumer values, which is not a property an eval boundary can have. Round 4's clamp reasoning is undisturbed — a child's 78 still lands with no provenance marker and still takes the retryable message.

**The durable half is the control gap, and it is worth more than the fix.** Census 21c-2f — *"no `exit 1` in a registered hook"* — was **green throughout**, and it had been *observed* going red when an `exit 1` was appended to the hook's source. It reads **source text**; the `exit 1` here arrived as **config data**. So the claim *"`pre-commit-test.sh` never exits anything but 0 or 2"* was true of the file and false of the process, and the census measured the right property on the wrong surface.

> **Ask of every green number: what would have to be true for this to be green while the thing I care about is broken?** Here the answer was `exec` in a config value.

Two things follow, and both shipped. A **behavioural** counterpart — R5g in `test-hooks.sh` — drives the hook with `exit`- and `exec`-bearing `**Test**` values and asserts exit 2 plus a `BLOCKED` line in each, with a passing-command arm so that "exit 2 on everything" cannot satisfy it. And 21c-2f now **says beside itself** that a source census cannot reach this class, so neither check is deleted on the strength of the other being green.

**There is ONE `eval` but TWO config keys reach it, and round 5's behavioural arm covered one of them (round 6).** Consumer-reported, controller-verified. `pre-commit-test.sh:201` is the only `eval` in the file; `:175` — on the mirror-fallback path taken when `run-gate.sh` is not found beside the hook — assigns the **`**Gate**`** value into `$TEST_CMD` and falls through to that same statement. So the fail-open is reachable through `**Test**` *and* through `**Gate**`, and the second is not a variant: it is the identical statement with a different value source. R5g driving only `**Test**` was therefore a correct behavioural test of *one of the two ways in* — **the finding's own shape one level up.** R5g gains a `**Gate**: exec bash -c "exit 1"` arm with `run-gate.sh` absent beside the hook, asserting the fallback WARN (so the path is *proved* taken, not assumed), exit 2, and a `BLOCKED` line.

**And the Gate path is the LESS VISIBLE of the two.** It prints `WARN: … evaluating the Gate command directly instead` **by design** — so a fail-open there arrives *wearing a warning that looks like the known degradation*. A consumer who sees that line has been told to expect a **lesser** path, not a **bypassed** one, and nothing in the transcript distinguishes them. Reachability was re-swept over **both** keys across all six variants and the root file: every shipped value is either a blanked placeholder or the `dotnet format … && dotnet build … && dotnet test` chain — no `exec`, no top-level `exit`. The major-not-critical rating holds.

> **A census over source text cannot see behaviour that arrives through data.**
>
> Round 5 noted this beside 21c-2f. Round 6 promotes it to a **banner over the whole 21c-\* family**, because `pre-commit-test.sh` will not be the last hook to eval a consumer-authored string and the source census will be green for every one of them. The banner states the rule, names 21c-2f as the worked example, records that round 6 found a *second* key reaching the same eval, and says that an eval boundary needs a behavioural counterpart covering **every** key that reaches it — not just the obvious one.

**The eval boundary's missing terminal arm is now mechanical, not a comment (item 1).** Round 4 correctly declined to clamp there — with no terminal arm present the clamp was unobservable, and shipping it would have been the decorative-guard shape this release forbids. But that safety is a fact about *today*, and **a comment defends against a reader, not against a refactor: the person who adds a terminal arm is precisely the person not reading the note about hypothetical terminal arms.** Verifier check **21c-2h** asserts the **negative** — nothing below the `eval` keys on `GC_TERMINAL_RC` — and its failure message names the *prerequisite* (give the boundary a provenance channel first) rather than the symptom. It is positional by necessity, like 21c-2d: the identical test one branch up is the `run-gate.sh` path and is legitimate, so a whole-file grep would be red on day one. It duplicates no coverage: this file is the toolkit's per-commit `**Test**`, `test-hooks.sh` runs only under the full `**Gate**`.

**Propagation gating now ASSERTS what makes it valid — as two assertions, because verbatim-install is not the one that matters (item 3).** A consumer flagged the hazard from their own false positive: for a placeholder-bearing file the released reference is the manifest's **processed** hash, not the tag's raw blob, and their `pre-commit-test.sh` read as drift against the blob (`templateRawHash 07de572b…`) while matching the processed template exactly (`templateHash cd29e1b1…`). A check that noisy is disabled within a week, which is how a real check dies.

Blob-versus-tag is nevertheless correct here — but **not because placeholders are absent**. Three in-scope files carry them (`hooks/lib/git-cmd.sh` 2, `hooks/pre-commit-test.sh` 1, `skills/sync-template/SKILL.md` 3) and the live copies carry them identically. It is correct because **the user-level install is VERBATIM**: there is no substitution step at user level, unlike the project bootstrap. The files match precisely *because* nobody processes them.

That property explains why the comparison is **valid**. It says nothing about whether the files **work**, and the two come apart exactly where it matters:

> **A placeholder added in a shell VALUE position keeps verbatim-install true, keeps the blob comparison green, and makes the hook execute a literal `{{...}}`.** The new assertion passes, drift reports 0, and the hook is broken.

That is v2.2.0's `- **Protected branches**: {{DEFAULT_BRANCH}}` — a config value read as data — one directory over. So both ship, labelled by what each protects:

| assertion | protects | where | red means |
|---|---|---|---|
| verbatim install | the drift check's **validity** | `verify-user-level-drift.sh` | blob-versus-tag is no longer a legitimate baseline; use the manifest's processed hash |
| no placeholder in an **executable position** | the hooks' **correctness** | verifier check 21c-3b | a shipped user-level hook will run a literal `{{...}}` |

**Only the second catches the failure worth catching**, and it is pinned to a measured number rather than a hoped-for one. **Use the refined sweep arms or the assertion is red on day one, permanently, and gets disabled by someone whose reasoning looks sound**: a plain `grep -rn '{{[A-Z_]\{2,\}}}' user-level-reference` returns **29** hits, not one of them actionable — `.mcp.json.template` 12 (a never-installed template whose placeholders are *supposed* to be unfilled), `README.md` 8, `sync-template/SKILL.md` 6, and 3 comment lines across the two hooks. The `SKILL.md` set includes the passage documenting this exact false positive: *the detector flags the documentation of its own false positives.* With the refined arms (shell comment lines excluded, markdown hits required on a `- **Key**: value` line) both arms measure **0**.

**The scanned surface is `*.sh` + `*.md` only, said out loud because a bare 0 is otherwise overread.** `settings.json` is not scanned, and a settings.json hook `command` *is* an executable position — the same class as the `{{DEFAULT_BRANCH}}` case above. Measured: no `*.json` under `user-level-reference/` carries a placeholder at all except `.mcp.json.template`, which is never installed. The boundary is real; nothing sits outside it today. The check is **born with its control in band**: every run first drives the detector against a planted fixture — a placeholder in a shell value line must be found, the same placeholder in a BOM'd comment must not, a markdown config line must be found, inline prose must not — and if that self-test fails the 0 is reported as INERT rather than as a pass.

**The verbatim assertion reproduced the consumer's own lesson while being written.** Its first cut counted placeholders in the **working tree**, which reported `SKILL.md` as PROCESSED (11 reference placeholders against 4 live) on a live tree that was byte-identical to the released tag. Wrong baseline, not processing — the identical mistake, one directory over, inside the check added to prevent it. It now counts against the same reference `check_file` uses, falling back to the working tree only for files absent from the tag, which is its one **independent** red: an unreleased reference file is skipped by every other line in the script.

**And its honest limit, stated rather than glossed:** for a file that *is* compared, a processed live copy differs byte-wise too, so `DRIFT` fires as well — there the verbatim assertion contributes the **cause**, not the red.

**`verify-user-level-drift.sh` now states the `settings.json` exclusion and its reason (item 2).** The loop covers `CLAUDE.md` + `hooks/` + `skills/` + `agents/`; `user-level-reference/settings.json` ships as reference material and is **never compared**. That is deliberate — a user's own `~/.claude/settings.json` legitimately carries their personal permissions, env and MCP entries, so force-matching it would report every user as drifting from a file they were never meant to copy verbatim — but nothing said so, and its presence in the reference tree implies it is tracked. Same class as `.mcp.json.template`, `README.md` and `settings-reference.md`, which a consumer's audit flagged as MISSING and which are never installed by design. The header now says so, with a *do not add these to the loop* line, and records that extending the script to any **processed** tree requires the manifest's processed hash instead.

(Scope note for the bare-`78` census added in round 4: it scans `hooks/*.sh hooks/lib/*.sh` only.)

**Round 6's measured JSON residual is CLOSED, not re-dated — at BOTH ends (round 7).** 21c-3b scans `*.sh` + `*.md` only, so JSON — where a hook `command` string lives, an **executable position**, the same class as v2.2.0's `{{DEFAULT_BRANCH}}` config value read as data — had **no placeholder detector at either end**: not in the census, and not in the skill's consumer-side sweep (its markdown arm needs a `- **Key**: value` line, its shell arm is `--include='*.sh'`). A literal `{{...}}` in a `command` string is a path that does not resolve → `127` → fail-open, and that is this release's own class: `templates/general/.claude/settings.json` carries **30** `command` strings of which **9** mention a 127 guard — byte-identical on a live consumer, so the ratio is shipped rather than local. Not 21 live holes; the point is that the surface no sweep covered is the surface where a missing path fails open *by default*.

**And it was the cheapest arm to add, not the most expensive.** The `*.sh` and `*.md` arms needed refinement — comment-line exclusion, the `- **Key**: value` shape — precisely because those formats carry prose that *legitimately* mentions placeholders. **JSON has no comments, so any `{{...}}` in a `.json` file is in a value by construction:** no exclusions, no shape requirement, no false-positive class to tune. Both ends ship pinned at the measured **0**:

- `21c-3c` — repo-side census over `templates/**/*.json` + `user-level-reference/**/*.json`, the same command round 6 ran by hand.
- the sync-template sweep's **json arm** — `git grep -n -e '…' -- '*.json'`, tracked files only.

**JSON needs no content-shape tuning; it DOES need scope discipline — two different things.** A `find ~/.claude -name '*.json'` arm was measured red on its first run on a real machine: **3430 files, 1 hit**, in a dated backup nothing reads, carrying `{{GUIDE_TEMPLATE}}`/`{{USAGE_DATA}}`/`{{WINDOW_DAYS}}` — *another tool's* keys. That is the "reports a problem forever, gets disabled within a week" failure reappearing inside the arm designed from the argument against it. Both ends scope to what the toolkit **owns** — never a filesystem walk, and explicitly **not** by filtering on known toolkit key names, which rots on the first new key and would hide a genuine placeholder under it. The user-level half is a repo-side census that never touches `$HOME`: the only user-level JSON shipped is `user-level-reference/settings.json`, one file, which `verify-user-level-drift.sh` deliberately excludes as user-owned anyway.

**Two structural arguments are written into the code, because a future cleanup would otherwise merge or drop one of them.** First: the repo-side census is sufficient at user level **only because the install is verbatim** — reference clean + verbatim install ⇒ live copy clean. That verbatim property is round 5's separate assertion in `verify-user-level-drift.sh`; the two look independent and are **one argument with two halves**, so each now names the other. Second, cutting the *opposite* way: for the project tree the census is **necessary but not sufficient**, because the project install is not verbatim — `template_apply_file` substitutes only placeholders present in **the project's** manifest, so a key the manifest predates lands as a literal. **That is the v2.2.0 chain exactly: template correct → substitution incomplete → consumer carries `- **Protected branches**: {{DEFAULT_BRANCH}}` → trunk unprotected, with a template-side census green throughout.** An install defect, not a shipping defect. The skill's json arm is the only detector for that class, and `21c-3d` pins its presence so a tidy-up cannot delete it as redundant.

**`git grep`, not `git ls-files … | xargs grep` — measured.** `xargs` maps any grep exit in 1–125 to its own **123**, so a clean sweep and a malformed invocation become the same code, collapsing the distinction round 4's `pipefail` work exists to expose. `git grep` needs no pipeline and keeps 0 = hits / 1 = clean; it reports malformed as **128** rather than grep's 2, so the sweep's exit contract now states the testable form — *0 means hits, 1 means clean, anything else means broken* — with the literal `2` marked grep-specific.

**Controls, with the negative doing the real work.** Positive: a planted `{{…}}` in a JSON value inside the scoped set → red. **Negative: the same plant outside the scoped set → green** — without it the *scoping* is untested and the next person widens it back to a walk. A third fixture pins the `.mcp.json.template` extension carve-out. Delete-the-guard, unconfounded (planted in all six variants so the cross-variant identity check stays green): the suite reports **six shipped placeholders as its only FAIL**, and with the arm removed goes fully green with all six still shipped. For the consumer arm, in a scratch git repo: markdown and shell arms both exit 1 (clean) on a `.claude/settings.json` carrying a placeholder; the json arm exits 0 and names it; the *untracked* copy of the same file is invisible to the json arm and would be flagged by a filesystem walk.

**Stale counts removed rather than updated (round 6).** Root `CLAUDE.md` and the self-gating census comment in `verify-template-consistency.sh` both carried `342/0 standalone versus 323/19 under the gate` — two releases out of date. Per this release line's own v2.2.3 precedent, **prose that names no number cannot go stale**, whereas a second place holding a count drifts out of agreement with the authoritative one. Both now describe the *effect* (the suite unsets an inherited `RUN_GATE_ACTIVE`; every fixture nesting `run-gate.sh` would otherwise trip the recursion guard and skip) and point at this file, which is the one place that carries the counts.

### 10. Verification

`verify-template-consistency.sh` **283/283** (+19 over v2.2.4: three self-gating assertions, the `RUN_GATE_ACTIVE` pin, the `GC_TERMINAL_RC` census, the sweep-ordering pin, the matrix script joining the shell-syntax sweep, round 4's six — the `RUN_GATE_TERMINAL` pin, the guard-ordering census, the bare-`78` bypass census, the no-`exit 1` census and the two SKILL-marker censuses — round 5's three: 21c-2h's no-terminal-arm census and 21c-3b's two, its in-band detector self-test and the pinned zero — and round 7's three: 21c-3c's in-band detector self-test and its pinned JSON zero, plus 21c-3d's consumer-arm pin). `test-hooks.sh` **376 assertions** (+34 over v2.2.4: the terminal-vs-retryable arms, the clamp control, the second terminal guard, round 4's eight — R5e's wrapper-nested marker and R5f's two remaining 78-bearing paths — round 5's eight, R5g's three `exit`/`exec` config-value arms with their message assertions, the 78-framing arm and the passing-command control, and round 6's two: R5g's `**Gate**`-through-the-mirror-fallback arm, asserting the fallback WARN and the `BLOCKED` line), all three parser configurations, with the interpreter each one resolved to printed by the harness:

| configuration | resolved to | v2.2.5 | v2.2.4 |
|---|---|---|---|
| node | `/c/Program Files/nodejs/node` | `376 passed, 0 failed, 0 skipped` | 342 / 0 / 0 |
| python3 (node not usable) | `/c/Users/…/AppData/Local/Python/bin/python3` | `273 passed, 0 failed, 103 skipped` | 239 / 0 / 103 |
| jq (node + python3 not usable) | `/c/Users/…/WinGet/Links/jq` | `257 passed, 0 failed, 119 skipped` | 223 / 0 / 119 |

The skip counts are **unchanged** (103 and 119): all thirty-four new assertions are parser-independent, which is the check that the restricted configurations were really restricted — a new fixture that silently skips in two of three configurations is a fixture that only ever ran once, and **a restricted configuration reporting zero skips would be proof the restriction did not apply, not proof of improvement.** `bash hooks/run-gate.sh` green end to end, writing `.gate/last-pass.json`.

**Two measurement traps, both of which produced a green-looking void before the harness caught them.** Prepending a shim directory to `PATH` in **Windows spelling** (`C:/…`) silently does nothing — the drive colon is a `PATH` separator, so the entry splits into `C` and `/Users/…` and the real `node` still resolves; the first pair of restricted runs came back `352 / 0 / 0`, identical to the node run, which is the tell. And hiding *the directory `command -v python3` reports* is not enough: `python3` remained resolvable through Windows' App-Installer stub at `…/WindowsApps/Microsoft.DesktopAppInstaller_…/python3` — **the same stub this repository already documents as "the name resolves, the program is not the one you meant"**, now appearing in the harness written to avoid exactly that. Every PATH directory providing an interpreter is dropped, and all of them are printed.

**Every guard in this release ships with a control, and every control was verified BY DELETING ITS GUARD.** This supersedes "defend it with a comment": a comment defends a guard against a reader, not against a refactor, a merge, or a tidy-up six months out — and a guard whose non-firing is indistinguishable from its absence gives a maintainer no signal at all when they remove it. That is the same detectability problem the guards themselves address, one level up.

> **A guard that cannot be observed firing is indistinguishable from one that was deleted — so every guard against an invisible failure ships with a control that makes it visible.**

The audit needs a guard of its own, because a control written in a hurry passes for the wrong reason: assert "the guard fired" by observing a nonzero exit and the control also passes when the command failed for something unrelated, **or when the guard is gone entirely** — leaving a green control, a deleted guard, and a *stronger* false sense of coverage than before the audit. Reading a control tells you it looks fine; deleting its guard tells you the truth. And a control **set** needs both arms: positives alone cannot distinguish a working guard from one that fires on everything — the BOM sweep's fourth control (a BOM'd comment that must *not* fire) was not thoroughness, since three positives alone would pass against a regex matching everything.

Results, all red where they must be:

| guard | control | with the guard deleted |
|---|---|---|
| sweep option ordering | verifier check 21c-2c | `total=1 bad=1` — red |
| `GC_TERMINAL_RC` census (name **and** value) | verifier check 21c-2b | one copy set to 79 → `found=1 of 2` — red |
| the `:141` clamp | R5c (unrelated gate exits 78) | 4 of 4 assertions flip — red |
| the provenance marker | R5b arm 1 (nested run-gate.sh) | 5 of 5 assertions flip — red |
| not-a-git-repository → 78 | R5d | 2 of 2 assertions flip — red |
| the parser matrix's interpreter self-check | a configuration whose hidden interpreter is still resolvable | `MATRIX FAIL: 'python3' is still visible at …` — red (observed on a real run, before the fix) |
| the parser matrix's **skip-count** assertion | `MATRIX_SUITE` pointed at a stub reporting 0 skips | node row green (exact 0), python3 and jq rows red |
| — its opposite arm | a stub reporting an in-band skip count | all three green — so the assertion is not one that fires on everything |
| **round 4:** `GC_TERMINAL_RC` census, re-run | verifier 21c-2b | `GC_TERMINAL_RC=79` in `run-gate.sh` → `found=1 of 2` — red. Asked because it had never been *observed* firing, only read |
| `RUN_GATE_TERMINAL` unset pin | verifier 21c-2d's companion | pin line deleted → red |
| bare-`78` bypass census | verifier 21c-2e | `exit 78` appended to a hook → red |
| no `exit 1` in a registered gate | verifier 21c-2f | `exit 1` appended to `pre-commit-test.sh` → red |
| guard ordering in `run-gate.sh` | verifier 21c-2d | the two guards physically swapped → `ordering INVERTED: line 63 must come BEFORE 58` — red |
| the provenance marker, **through a wrapper** | R5e (new) | the recursion guard's `: > "$RUN_GATE_TERMINAL"` deleted → 3 of 3 flip. R5b arm 1 is single-level and could not catch a marker written to a self-created temp dir |
| no terminal arm at the `eval` boundary | R5f (new) | the terminal arm restored → **4 of 5** flip. The fifth (*"WARN names the fallback"*) is not about the arm and correctly stays green |
| **round 5:** no terminal arm at the `eval` boundary, *mechanically* | verifier 21c-2h (new) | guards a NEGATIVE, so the control ADDS what must stay absent: a terminal arm spliced above the `BLOCKED` line → red, naming the provenance prerequisite. Baseline green |
| the `( eval … )` subshell | R5g (extended in round 6) | the parentheses removed → **9 of 10** flip (`exit 1` → hook exit 1, `exec … exit 78` → hook exit 78, `**Gate**: exec …` → hook exit 1 *with the fallback WARN still printed*, zero `BLOCKED` lines throughout). The tenth is the passing-command arm and correctly stays green — so the block is not one that fires on everything. The Gate row is the one worth reading twice: the guard removed, that arm fails while the transcript still shows the by-design `WARN: … evaluating the Gate command directly instead`, which is exactly why the bypass is invisible there |
| no placeholder in an executable position | verifier 21c-3b (new) | four arms: a placeholder in a shell VALUE line → red; **the same placeholder in a BOM'd comment → green**; a markdown `- **Key**: value` line → red; the detector's own regex broken → **INERT**, not a silent 0 |
| **round 7:** no placeholder in a shipped `*.json` | verifier 21c-3c (new) | three arms: a placeholder in a JSON **value** inside the scoped set → red; **the same placeholder OUTSIDE the scoped set → green**, which is what makes the *scoping* testable rather than assumed; a `.mcp.json.template` sibling → green, pinning the extension carve-out. Delete-the-guard, planted in all six variants so the cross-variant identity check stays green: the census is the suite's **only** FAIL, and with the arm removed the suite is fully green with six placeholders shipped |
| the sweep's own json arm | run in a scratch git repo | `.claude/settings.json` carrying a placeholder: markdown and shell arms both exit **1** (clean), the json arm exits **0** and names the file → **it is the only detector**. Negative: an *untracked* copy of the same file is invisible to `git grep` and *would* be flagged by a filesystem walk, so the tracked-files scoping is tested rather than assumed |
| the *pin* on that arm | verifier 21c-3d (new) | the `git grep … '*.json'` line deleted from `SKILL.md` → 21c-3d red. The two other censuses over the same file — 21c-2c (sweep ordering) and 21c-3 (BOM tolerance) — both stay **green** on the same mutation, which is what makes 21c-3d non-redundant rather than a third grep of a file already grepped twice |
| verbatim install | the drift script's own fixture (a fake `HOME`; nothing written to the real `~/.claude`) | placeholders substituted in the fake live copy → `VERBATIM INSTALL VIOLATED` + the `PROCESSED` line; guard deleted → the `PROCESSED` line disappears while `1 drift` remains, which is the honest limit recorded above: for a *released* file this assertion contributes the cause, not the red |

**And one of round 4's own controls was written wrong, caught by the same rule.** The first cut of the `eval`-boundary fix wrote a clamp (`PCT_RC=1`) *and* deleted the terminal arm, and its probe mutated **both** — reporting "clamp deleted → 4 assertions flip". Traced properly, deleting the clamp alone changes nothing: `PCT_RC` stays 78, the else branch never tests it, the same retry line prints and the hook still exits 2. **The clamp had no observable effect; the absence of the branch was the entire fix.** A guard whose non-firing is indistinguishable from its absence is exactly what this rule forbids, so the clamp was removed and the control relabelled to the mutation it actually performs. Second time in two rounds that a control passed for the wrong reason because it changed two things at once.

The matrix's own two guards were themselves wrong until this test was applied to them, which is the argument for the rule rather than an aside. The skip-count arm — the assertion the whole script exists for — had **never been observed firing**; only the self-check arm had, so that table row was decorative as first written. And `EXP_NODE_SKIP=0` with a ±20 band accepted **15 skips as "in band (~0)"** on the one configuration where 0 is the only correct answer, and where a fixture that silently skips everywhere would hide. An expected count of 0 is now asserted exactly, and `MATRIX_SUITE` makes the control a seconds-long probe instead of a ninety-minute one.

**Field-coverage honesty, for the two items where the evidence is thinner than it reads.** The v2.2.4 BOM fix's coverage is **synthetic, not field-confirmed**: two consumers report no BOM anywhere in their trees, so both sweeps return 0 on both arms and every control that fired was planted. Neither repo is field confirmation. The one real-file datum available is an *under*-fire check that passed: after a three-way merge of `run-gate.sh`, the BOM-tolerant `**Gate**:` grep still extracted a consumer's actual Gate command rather than falling through to `GATE SKIP`. And item 8's I2 has **no** field evidence either way, as noted there.

**The matrix found a latent defect in the suite on its first honest run.** It is the first thing to run `test-hooks.sh` with `python3` **genuinely off PATH** rather than merely non-functional, and `mkpathdir` was building the python3-only stub directory unconditionally — reporting `FAIL stub PATH minimum tool set (missing: python3)` in a configuration that was otherwise skipping correctly (`238 passed, 1 failed, 119 skipped`). That report is a *loud* guard and right for **core** tools, whose silent absence corrupts every case run under a stub PATH; `python3` and `jq` are not core, they are the tools being varied, and their absence is already handled by the `HAVE_*` skips. The harness was failing for a harness reason and reporting it as a hook result — the exact shape this release exists to stop. The two optional stub directories are now built only where their parser exists; no assertion changed and the skip counts are untouched.

The three-configuration run is now a **script** — `scripts/test-hooks-parser-matrix.sh` — rather than a remembered procedure, because the remembered version was performed wrongly and the wrong result looked right. It builds every restricted PATH in MSYS spelling only, prints what `node`, `python3` and `jq` actually resolve to, refuses to run a configuration whose hidden interpreter is still visible, and **asserts the skip count is non-zero and in band**. A restricted configuration reporting zero skips is proof the restriction did not apply, not proof of improvement.

Items 4, 5 and 6 have **no executable surface in this repository** — they are skill prose, so a green gate does not cover them and must not be read as covering them. Each was reproduced by measurement instead: item 4 against the real `template-sync-tools` server on a scratch project, items 5 and 6 against planted fixtures, all three pasted above.

### Downstream migration

- **No action for existing repos, and no manifest churn.** The two version fields are additive; an existing manifest without them is valid and stays valid. Item 1 changes only what the **next** sync writes. Absent means unknown, never stale.
- **`~/.claude/skills/sync-template/SKILL.md` — RE-COPY IT, or you have none of items 4, 5, 6 or 8.** All four ship in `user-level-reference/skills/sync-template/SKILL.md`, and **the copy that actually runs is the one installed under `~/.claude/skills/`**. The tag alone delivers nothing: pulling this release, or reading this entry, does not change the file your next `/sync-template` executes. Item 4 is the data-loss fix, so this is the one migration step in this release that is not optional. (It also carries step 7b's stamp and the two new report lines from item 1.)
- **Item 7: if your `**Gate**` value is `bash hooks/run-gate.sh`, replace it with your actual build/test commands BEFORE adopting the template's `run-gate.sh`.** Otherwise every gate run fails and `pre-commit-test.sh` / `gate-before-merge.sh` fail closed until you rewrite it. The failure is now self-explaining rather than circular — exit 78, no "re-run it" advice, and the field to edit named on the last line — but the fix is still yours to make, and making it first costs nothing.
- **Item 7 also changes two exit codes.** `hooks/run-gate.sh`'s self-reference guard exits **78** (was 2), and its *"not inside a git repository"* guard exits **78** (was 1). If any of your tooling keys on either of those, or treats "nonzero == 1", update it. Ordinary red gates still exit 1, `run-gate.sh`'s own `cd "$REPO_TOP"` failure still exits 1 (it is a runner, and a `cd` failing on a just-resolved path is a transient fault), **`pre-commit-test.sh`'s two `cd` failures now exit 2** (round 4 — from a hook, `exit 1` is warn-and-ALLOW and let the commit through ungated), and **a gate command of your own that exits 78 is clamped to 1** — so a consumer gate legitimately using `EX_CONFIG` keeps the ordinary retry advice rather than inheriting the terminal remedy. If you have a terminal guard of your own inside your gate chain, move it to 78 **after** you adopt this release's `pre-commit-test.sh`, not before: ahead of that it is just a stranger nonzero and behaves worse than the 1 it replaces.
- **The delivery check for this release is a PROBE, not a step you tick — and the definition of done is RESTART-REQUIRED, not re-copy.** `scripts/verify-user-level-drift.sh` compares `user-level-reference/{hooks,skills,agents}` against your live `~/.claude/` tree file by file, and `user-level-reference/skills/sync-template/SKILL.md` is in that set. **It now compares against the last released tag** rather than the working tree (round 4): "0 drift" against an unmerged branch is not evidence of delivery, it is evidence an unreviewed revision reached a machine. Files that exist only on a branch are listed as `UNRELEASED`. Pass `--worktree` for pre-release inspection; that mode prints a banner and is never a release check.
- **Copying the file is not the end of the migration.** A session that has already loaded a skill keeps running the body it read — measured: an installed `SKILL.md` identical to the new release while live sessions still executed the previous version's steps, with the drift check reporting clean the whole time. **Restart your session** after installing a changed user-level skill or agent. `SKILL.md` now carries a `SYNC-TEMPLATE-SKILL-VERSION` marker that step 1 checks against the installed file, so the *next* stale session fails loudly — it cannot help a session already running an older body, which has no such check in it to fire.
- **Item 10 — if you spliced anything into `run-gate.sh` between `echo "GATE: running: $GATE_CMD"` and `cd "$REPO_TOP" || exit 1`, hand-merge that region this round.** That window is the last point before the gate runs and therefore exactly where consumers splice (one reporting consumer's dependency preflight lives there). v2.2.5 now occupies it with the five-line *"this `exit 1` DELIBERATELY STAYS 1"* comment. One consumer's merge script asserts `tl[te+1].startswith('cd "$REPO_TOP"')` and **fails against v2.2.5 — correctly**: it is refusing to reassemble their file around a changed template shape, their own guard earning its place on a change neither side anticipated. When you re-merge, **the new comment must travel with the `cd`**, not be stranded above your splice; the failure mode if unnoticed is a comment attached to the wrong statement — cosmetic now, misleading later.
- **Item 9b — RE-COPY `hooks/pre-commit-test.sh` into every repo that carries it, and into `~/.claude/hooks/` if you keep a copy there.** The one-line subshell fix is the thirteenth fail-open and the only round-5 change with consumer-visible behaviour. You are exposed **only if your `**Test**` or `**Gate**` value reaches `exit` or `exec` at its top level** — nothing shipped does, so most repos are fine — but if yours does, your commit gate has been silently passing every commit. Quick self-check without adopting anything: run your own `**Test**` value as `bash -c '<value>'` and then as `( <value> )`; if the first ends your shell, you were exposed. Nothing else about the hook's contract changed, and a repo whose value is an ordinary command sees no difference at all.
- **Items 2 and 3 are toolkit-internal.** Consumers are unaffected: no hook, template or setup path changed — `hooks/run-gate.sh` is deliberately untouched by item 3 — and no consumer needs a root `PROJECT_CONTEXT.md` added, since they already have one. Worth knowing anyway if your `**Gate**` command runs a tool that itself shells out to `run-gate.sh` in another repository: it will be blocked by the recursion guard, and that is by design.

## v2.2.4 — 2026-08-30

**Three bytes at position 0 turned every field extractor off, and the hook that reads them fails open.** Credit: the Yutraffic-Challenge sync report (items 1, 2, 3) and penumbra (item 4). Every measurement below was reproduced by the controller.

### 1. TENTH fail-open path — a UTF-8 BOM defeats the `**Key**:` extractors

The server strips a leading BOM before **hashing**; the hooks did not strip it before **grepping**. So the same file was two different files depending on which subsystem was looking. The BOM (`ef bb bf`) sits at byte 0, which is *inside line 1*, so `^` stops abutting the key and the grep finds nothing:

| fixture | before | after |
|---|---|---|
| **key on LINE 1, BOM present** | **0 — not found** | 1 |
| same key on line 2, BOM present | 1 | 1 |
| no BOM, key on line 1 (control) | 1 | 1 |

No `**Gate**` found means `pre-commit-test.sh` **warns and allows** — a silently ungated commit, not a parse error. Same shape as the other nine.

**This is routine, not exotic.** PowerShell 5.1's `>` and `Out-File` default to UTF-8 **with** BOM, so a config file touched once by a PS redirect acquires one permanently and invisibly — on Windows, where most consumers are. A consumer's `PROJECT_CONTEXT.md` was found carrying one; harmless only because their keys sit on lines 14 and 29. The regression actually being guarded is therefore *someone moved a key to the top of the file*, not *someone added a BOM* — which is why the fixtures are a **pair by position** (line 1 and line 2) and not a single line-1 arm: a line-1-only arm would also pass a partial fix that strips the BOM only when the key immediately follows it.

**Fixed as a class, not as an instance**, because this class has been patched one site at a time three times here. One constant, `GC_KEY_PRE` in `hooks/lib/git-cmd.sh`, carries the BOM tolerance together with the existing list-marker tolerance, with the explanation above it in the file; all five extractors go through it — `**Gate**` in `run-gate.sh` and `gate-before-merge.sh`, `**Test**` and `**Gate**` in `pre-commit-test.sh`, `**Protected branches**` in `git-cmd.sh`. The paired `sed` needed no change: its leading `.*` consumes the BOM along with the list marker. `run-gate.sh` is deliberately standalone (it must run with no JSON parser on PATH, which sourcing `git-cmd.sh` forbids) so it repeats the literal — and `verify-template-consistency.sh` now asserts both that the two copies agree and that **every** `grep -E` over `PROJECT_CONTEXT.md` in `hooks/` goes through `GC_KEY_PRE`. That census is the part that stops the next instance, which is why it ships instead of four edits.

Fixture arms: `**Test**` and `**Gate**` × line 1 / line 2 × pass / fail, plus a `**Protected branches**` pair through `no-push-main.sh`. The polarity pair matters as much as the position pair: the `false`/blocked arms cannot discriminate on their own, because a partial fix that matches but leaves the BOM glued to the value runs `bash -c '<BOM>false'`, which is command-not-found — also nonzero, also a block. The `true` arms carry it, and since their exit 0 is shared with the pre-fix fail-open, the assertion is the **absence** of the `no Test/Gate command` WARN (new harness helper `check_nomsg`).

### 2. `sync-template` step 7: the mandatory client-side re-hash is removed

It required recomputing each entry's hash from disk and asserting it matched `localHash`. **It is not implementable from the skill text as written**, and the first file it reddens is `PROJECT_CONTEXT.md` — the one file the skill's own conflict guidance says every consumer must splice. Both honest responses to that red are bad: finalize anyway (and learn to ignore the guard), or stop a clean sync.

`localHash` is `_sha256(_read_file(path))` upstream: `path.read_text(encoding="utf-8")` — **Python universal newlines**, so CRLF and CR become LF — with a leading BOM stripped, then sha256 over the UTF-8 bytes with the BOM stripped again. A consumer ruled out raw sha256, LF/CRLF normalisation, whitespace stripping and placeholder reversal in all six permutations before the BOM turned out to be the difference. Asking every consumer to reimplement an unspecified function is not a guard, it is a coin flip.

What replaces it: nothing new. The original hand-typed-hash incident is already covered server-side — `template_finalize_sync` rejects malformed hashes — and by the standing "build `applied_files` programmatically" rule. The post-finalize `template_compute_status` check stays: that is the server checking its own arithmetic with the function that governs. The hash definition survives only as an **optional diagnostic**, with the normalisation stated exactly, and says outright that a mismatch is evidence about your reimplementation first.

### 3. `sync-template` step 2b: the `\r` hazard is one layer earlier than v2.2.3 documented

v2.2.3 documented `\r` as a hazard on `check-ignore`'s **stdin**. It is really a hazard on **any path list that passes through Python text mode** — and **Method 2**, presented there as the works-everywhere alternative, is the *more* exposed of the two, because its path source is left to the implementer. Method 1 escapes only because it builds bytes inside Python (`b"\0".join`) and never round-trips through text mode. A consumer's `python3 -c 'print(...)' | mapfile -t` produced `CLAUDE.local.md\r` for all 36 paths and `check-ignore -q` returned 1 for every one; their cross-check is what caught it. The step now says to write the list with `sys.stdout.buffer` or assert it is CR-free, and carries their guard verbatim.

### 4. `sync-template` step 7: act on the predates-part-hash hint

`template_compute_status` emits a hint saying "re-register to get region-aware classification", and nothing in the skill told an agent to act on it — penumbra did so only because the hint was in front of them twice. Any file carrying that hint now joins the sync's `source="skip"` set, re-registered last, which pairs with the existing ordering rule. Measured on their repo: `CLAUDE.md` came back `localPartHash == templatePartHashAtSync`, reclassified `region_only: true, deviates_from_template: false`, and the deviating count dropped 4 → 3 — the honest number, since that file does not deviate from the template, it only carries region content.

### Downstream migration

- **Removing a BOM from `PROJECT_CONTEXT.md` cannot desync your manifest — this first, because the fear of the edit is the blocker, not the edit.** The server strips a leading BOM *before* hashing, so removing it from disk leaves `localHash` byte-identical. Controller-verified on a real file:

  ```
  server-algorithm hash, BOM present : 187d06eb…
  server-algorithm hash, BOM removed : 187d06eb…   IDENTICAL
  raw sha256, BOM present            : a390c69d…    (why a naive re-hash disagrees)
  ```

  So it is **zero manifest churn**: no `source="skip"`, no finalize, no status change. One consumer shipped theirs as a 3-byte commit touching nothing else, with the pre-commit gate running on it — end-to-end proof the extractor still finds `**Gate**` afterwards. To check whether you have one: `head -c 3 PROJECT_CONTEXT.md | od -An -tx1` → `ef bb bf` means BOM present. Removing it is optional once the hooks below are in place; the fix makes the BOM harmless either way.
- **`hooks/lib/git-cmd.sh`, `hooks/run-gate.sh`, `hooks/pre-commit-test.sh`, `hooks/gate-before-merge.sh`** — all four carry item 1. Re-copy all four into the project's `hooks/`; a partial copy leaves the extractor that was not copied still blind. Mirrors at `user-level-reference/hooks/…` for `~/.claude/`.
- **`~/.claude/skills/sync-template/SKILL.md`** — re-copy from `user-level-reference/skills/sync-template/SKILL.md`; it carries items 2, 3, 4 and 5.
- **Not shipped here:** BOM tolerance in the upstream `template-sync-tools` server's own field reads, and a server-side refusal for step 2b — both live in that repository, not this one.

### 5. The placeholder sweep had the same hole, in the release named after it

The sweep in `sync-template` is the skill's own detector for unfilled placeholders, and its markdown arm is `^`-anchored exactly like the hook extractors were. It was first scoped out of item 1 as a warning generator rather than a gate; that was the wrong line to draw. BOMs are confirmed in the wild in precisely this file, a placeholder on the first line is the case a reordering consumer most plausibly creates, and the failure mode is a **false clean** — the shape this whole release is named for. Shipping a documented BOM-caused false clean inside the fix for BOM-caused false cleans reads as an oversight to everyone who was not in the review.

The two arms fail in opposite directions and both are now BOM-tolerant. Measured on a fixture:

| arm | before | after |
|---|---|---|
| markdown, placeholder on LINE 1 behind a BOM | **0 — MISSED (false clean)** | 1 |
| markdown, same on line 2 behind a BOM | 1 | 1 |
| markdown, no BOM on line 1 (control) | 1 | 1 |
| shell, BOM'd COMMENT line (must be excluded) | **1 false positive** | 0 |

Arm 2's mirror-image failure is worth naming: the BOM lands between the `:` and the `#`, so the comment filter stops recognising a comment and the sweep gets noisier — the same byte, the opposite symptom. Verification is **by measured reproduction, not by a suite fixture**: the sweep is skill prose with no executable surface in this repository, so the numbers above come from a fixture tree run against both pattern versions, and the standing contract (zero hits on a clean tree) was re-checked against this tree — 0 on both arms. What the suite *can* hold is drift: `verify-template-consistency.sh` now asserts both arms still carry the optional BOM prefix.

### 6. Verification

`verify-template-consistency.sh` **264/264** (+3: the BOM census, the `GC_KEY_PRE` drift check, and the placeholder-sweep BOM check). `test-hooks.sh` **342 assertions** (+8: six BOM arms on `pre-commit-test.sh`/`run-gate.sh`, two on `no-push-main.sh`), all three parser configurations:

| configuration | v2.2.4 |
|---|---|
| node | `342 passed, 0 failed, 0 skipped` |
| python3 (node not usable) | `239 passed, 0 failed, 103 skipped` |
| jq (node + python3 not usable) | `223 passed, 0 failed, 119 skipped` |

The skip counts are unchanged from v2.2.3 (103 and 119) — the eight new fixtures are parser-independent, which is the check that the restricted configurations were really restricted. Both restricted runs shim `node`/`python3` to a non-interpreter rather than removing them from PATH, which is the same thing the probes measure: `command -v` AND `json_probe_ok`.

12 hook scripts + `hooks/lib/`, 8 skills; 264 consistency assertions, 342 hook fixtures.

## v2.2.3 — 2026-08-30

**Warning is not protecting, and the silent case was the bigger one.** Credit: the Yutraffic-Challenge sync report for `47341e7` (PR #226), panoscribe and penumbra for item 4, plus controller runs that executed the fixed path against real repos and found what the fixtures did not state.

### 1. A non-`main`/`master` trunk was unprotected — and this is a PRE-EXISTING hole, not v2.2.x fallout

`main master` does not contain `develop`. Every arm of `gc_protected_branches` that is not a configured answer returned exactly that, so a `develop`-trunk repo was pushable. The **absent**-line case is the one that matters most and it predates v2.2.0 entirely — it is the original `main|master` hardcode's own blind spot, inherited by the documented `absent -> "main master"` fallback. It affects every repo that never configured the field, not only those that took the v2.2.0 template, and unlike the placeholder case it was **silent**: there is no placeholder to warn about. v2.2.1's placeholder warn was backwards on severity, warning about the smaller, louder population.

The full matrix, measured against the v2.2.2 hooks and this branch:

| repo | v2.2.2 | v2.2.3 |
|---|---|---|
| **absent line, `develop` trunk, push `develop`** | **ALLOWED, silently** | **blocked (`main master develop`)** |
| absent line, `main` trunk, push `main` | blocked | blocked |
| **placeholder, `develop` trunk, push `develop`** | **ALLOWED** (+ WARN) | **blocked (`main master develop`)** |
| placeholder, `main` trunk, push `main` | blocked + WARN | blocked + WARN |
| empty value, `develop` trunk, push `develop` | ALLOWED (+ WARN) | blocked (`main master develop`) + WARN |
| filled `main`, push `main` (control) | blocked | blocked |
| `none`, push `main` (control) | allowed | allowed |

The warn was never a mitigation: `json_warn_once` prints one line per session, on stderr, which does not reach the lead's transcript. A consumer could be told once, days ago, and be unprotected now.

All three unconfigured arms — **absent**, **placeholder**, **empty** — now resolve the repo's real trunk from `git symbolic-ref --short refs/remotes/origin/HEAD` through one helper, `gc_fallback_protected`, and add it to the fallback. `none` and any explicit value are configured answers and are untouched. The absent arm deliberately does **not** warn: nothing there is misconfigured, the repo simply never said, and it is now protected anyway.

**Where the resolution went, and why the hook resolver rather than the apply layer.** The apply layer is not in this repository — `template_apply_file` lives in the upstream `template-sync-tools` server; `mcp-servers/` here is a HOWTO. So "resolve at apply time" is a proposal to file upstream, not a change that can ship in this release. Beyond that: the exposure is live *now* in every repo that accepted the v2.2.0 line, and the resolver repairs all of them by re-copying one file, whereas an apply-layer fix would only reach a repo on its next sync. The hot-path objection is real and is answered structurally, not by assertion — the git call sits **inside the placeholder arm**, so a correctly-configured repo never makes it, and the command is a local ref read that cannot hang, which is why no timeout wrapper was invented for it.

**Three deliberate constraints on the resolution:**

- **Union, never replacement.** The set is `main master` PLUS the resolved trunk. Narrowing to the trunk alone would strip `main`'s protection from a repo that has both — fixing one exposure by opening another. Deduped, so a resolved trunk of `main` yields `main master`, not `main master main`.
- **Not every local branch.** The brief's own prohibition, and the mirror of the original bug. Two-to-three members, each individually justified.
- **Not the current branch.** The upstream proposal's second fallback was `HEAD`, which is correct at *bootstrap* time (`setup-project.sh` keeps it) and wrong in a hook: at push time `HEAD` is almost always the feature branch being pushed, so protecting it would block the developer's own push. The resolver chain is two links — `origin/HEAD`, else `main master`.

Fail-safe, unchanged in kind from v2.2.1: no remote, a missing or unreadable `origin/HEAD`, a value that is not a plain ref name, or a value that is itself a placeholder all yield the historical `main master`. Never empty, never the literal.

**Note the asymmetry, because it is deliberate:** this file fails **closed** when it cannot read the COMMAND (an integrity failure — something is running and we cannot see what) and **open** when it cannot read the REPO'S CONFIGURATION (an unconfigured environment — an unknown is not a violation). `origin/HEAD` is unset on any clone that never ran `git remote set-head`, and blocking pushes over a missing local ref would be a worse bug than the one being fixed. So an unknowable trunk lets the push through. It is not silent, though: when the trunk is unknowable **and** the repo has no local `main` and no local `master`, the fallback set provably covers no branch it has, and that one case warns and names the remedy (`git remote set-head origin -a`). That predicate cannot fire on a main-trunk repo and cannot fire on a feature branch, so it costs correctly-configured work nothing.

**On the proposed push-time three-conjunct block (fallback-derived set AND the pushed branch is the trunk AND the trunk is not in the set): it was designed as an interim mitigation against the PRE-FIX behaviour, and this fix subsumes it — it is unreachable once the fallback resolves the trunk, so it is not implemented as a block.** Recorded here so it is not re-proposed: it is not rejected on taste, it is rejected because it can no longer fire. Conjunct 3 is false by construction — the resolved trunk is now always in the fallback set. The only residue is the case where `origin/HEAD` cannot be resolved at all, and there conjunct 2 cannot be evaluated either; that residue is exactly the warn described above. Shipping the block would have been dead code, and the reasoning that a gate blocking ordinary work gets disabled with `.claude/git-guard-off` — which takes all three gates down with it — argues against inventing a looser predicate to make it reachable.

### 2. The prose line stops carrying a placeholder that nothing fills

`templates/*/PROJECT_CONTEXT.md` shipped `- **Branch strategy**: … PR into \`{{DEFAULT_BRANCH}}\` …`. No consumer manifest carries a `DEFAULT_BRANCH` key, so it arrives literal on every sync. Harmless today, but `unresolved_placeholders`-on-every-write is queued upstream, and when it lands this line warns on every apply, for everyone, forever, on a placeholder that is *supposed* to be there. A permanent expected warning trains people to ignore the mechanism.

An exception list would have made the warning correct by making it blind. Item 1's resolution lands in the hook resolver, not the apply layer, so it does not fill this line either. The smallest fix that removes the problem rather than hiding it is to remove the placeholder: the line now points at the `**Protected branches**:` line below it, which is the authoritative value anyway and which `setup-project.{sh,ps1}` already rewrite when `main master` would not cover the trunk. No template file carries `{{DEFAULT_BRANCH}}` any more; the substitution and its manifest entry stay in both setup scripts, so a reintroduced placeholder would still resolve for a bootstrapped repo. `docs/templates.md`' placeholder table drops the row; `docs/setup.md` describes `--default-branch` by what it now does.

In a repo bootstrapped with `--default-branch develop` the line now reads `PR into the trunk — the branch named on the **Protected branches**: line directly below`, with `- **Protected branches**: develop` filled below it. It is deliberately left naming no branch even though `setup-project` has the value in hand: prose that names nothing cannot be wrong, and a second place holding the trunk name is precisely the failure this release is about — a line that reads as configured while the authoritative line says something else.

Had the resolution landed in the apply layer instead, items 1 and 2 would have been the same fix — a filled `DEFAULT_BRANCH` resolves the prose line too, and `unresolved_placeholders` goes back to meaning "something is genuinely wrong" with no carve-out anywhere. That remains the better end state and is the shape to file upstream; removing the placeholder reaches the same place for this line without waiting for it.

### 3. `sync-template`: re-register keep-mine files LAST

Yutraffic registered `PROJECT_STATE.md` with `source="skip"`, then wrote the sync notes into it, then committed — so the manifest's `localHash` was stale from that moment and the next sync reported `changed_since_sync: true` on a file nothing had touched. Benign there, but on a file with a live PROJECT-CUSTOM region the stale part hashes are precisely what classification reads. Step 7 now says it in one sentence: a hash recorded before a later edit describes nothing.

### 4. `sync-template` step 2b backed up NOTHING on Windows and reported success

Found mid-sync by panoscribe, reproduced independently by penumbra on a different repo, and confirmed by the controller. Step 2b is the mandatory pre-sync backup of manifest-tracked **gitignored** files — the guard that exists specifically for `CLAUDE.local.md`, the one file a sync can destroy unrecoverably. It said to derive the set with `git check-ignore --stdin`. Implemented literally from Python on Windows, text mode turns `\n` into `\r\n`, `check-ignore` without `-z` splits on `\n` and tests `CLAUDE.local.md\r`, which matches no rule — **exit 1, meaning "none of these paths are ignored", indistinguishable from a genuine clean result, with nothing on stderr.** The file was 9,329 bytes, untracked, and matched by `.gitignore:51`. Typed in Git Bash the same pipe works, because the shell writes bare `\n`; it fails specifically under the script-driven invocation the step actually uses. Penumbra caught it only by expecting that specific file and refusing the empty result — an agent trusting the output would have written with no backup and reported `Backup: <dir> []`.

Both fixes ship, not one: the exact `git check-ignore -z --stdin` invocation fed NUL-separated bytes (plus the per-path `git check-ignore -v -- <path>` form and a required cross-check that the two agree), **and** an assertion that the set is non-empty whenever the manifest tracks `CLAUDE.local.md`, which every variant does. The assertion is the important half — it is the only part that does not depend on getting the invocation right, so it catches the next variant of this too.

**The pattern, stated because it is now five for five:** missing parser, unfilled placeholder, unparseable payload, uncollected lib, and an ignore-check returning "nothing to protect" — **every one of them failed by reporting success.** This instance is the most expensive of the set, because step 2b's own prose says every other file it touches is recoverable and these are not. A false clean is the only one of the five that loses data.

### 5. The placeholder sweep flagged the toolkit's own documentation of the fix

Reported independently by penumbra and panoscribe. `grep -rn '{{[A-Z_]\{2,\}}}' .claude hooks *.md` hit three **comment** lines — two in `hooks/lib/git-cmd.sh` explaining the `{{DEFAULT_BRANCH}}` arms, one in `hooks/pre-commit-test.sh` naming `{{TEST_COMMAND}}` — so the sweep the v2.2.2 skill mandates flagged v2.2.1's own documentation, in the file that implements the fix. Every consumer hits it and has to reason it out, and the more thoroughly the handling is documented the noisier its own detector becomes.

Refined rather than excluded: in `.sh` files, skip lines whose first non-whitespace character is `#`; in markdown, require the hit on a `- **Key**: value` line, which is where a placeholder is load-bearing. **`hooks/lib/` is deliberately NOT excluded by name** — that rots on the first rename and would hide a genuine unfilled placeholder in a hook. Verified on this tree: the old sweep reports 22 hits, the refined one reports **0**, and both arms still fire on a planted placeholder (`- **Protected branches**: {{DEFAULT_BRANCH}}` in markdown, `X={{GATE_COMMAND}}` in a shell line) while ignoring a comment that merely mentions one.

### Downstream migration

- **`hooks/lib/git-cmd.sh`** — the only behavioural file. Re-copy it into the project's `hooks/lib/`; it repairs a placeholder-carrying repo without a full sync. Mirror at `user-level-reference/hooks/lib/git-cmd.sh` for `~/.claude/`.
- **`PROJECT_CONTEXT.md`** — optional, prose only. Take the template's `- **Branch strategy**:` line if you want the placeholder gone; nothing reads it either way.
- **`~/.claude/skills/sync-template/SKILL.md`** — re-copy from `user-level-reference/skills/sync-template/SKILL.md`. **Do this one first**: it carries the step 2b backup fix (item 4), which protects `CLAUDE.local.md` on the *next* sync, and the refined placeholder sweep (item 5).
- **Not shipped here:** the server-side fixture for region-only deviation against a template change (penumbra's stated scope limit — their `CLAUDE.md` template side did not move that cycle, so the harder case is still unexercised in the field). That suite lives in the upstream `template-sync-tools` server, not in this repository; it is filed there, and the same is true of resolving `DEFAULT_BRANCH` at apply time.

### 6. The jq-only configuration had never been green — and the cause was a fake interpreter, not an unsatisfiable test

`verify-template-consistency.sh` 261/261. `test-hooks.sh`, all three:

| configuration | this branch | unmodified v2.2.2 |
|---|---|---|
| node | `334 passed, 0 failed, 0 skipped` | `321 passed, 0 failed, 0 skipped` |
| python3 (node off PATH) | `231 passed, 0 failed, 103 skipped` | — |
| jq (node + python3 off PATH) | **`215 passed, 0 failed, 119 skipped`** | `210 passed, **8 failed**, 103 skipped` — and the controller's independent run, on a differently-stubbed PATH, `195 passed, 7 failed, 119 skipped` |

**The eight jq-only failures were not tests that should have been skipped. `HAVE_PY` was a bare `command -v python3`** — and Windows ships a non-interpreter App-Installer stub at `%LOCALAPPDATA%/Microsoft/WindowsApps/python3` that is on PATH by default, satisfies `command -v`, and prints "Python was not found" when run. So on a host with no real python3 the suite believed it had one, ran the python3-only blocks, copied the stub into the python3-only PATH, and reported eight hook failures whose actual cause was a fake interpreter. **This is the identical bug v2.2.1 fixed inside `json_require_node`; the harness never got the fix.** The hooks decide with `command -v` AND `json_probe_ok`; a suite that tests them must use the same definition of "present", or it measures a different machine than the one the hooks see. All three `HAVE_*` probes now do. The jq-only configuration is green for the first time — the 16 additional SKIPs are cases that genuinely cannot run without a working python3, which is what `skip` is for, and no assertion was silenced to get there.

Two runs of "the same thing" had also produced 8 and 7 failures, which was its own finding: **the harness's stub PATH was under-specified in the silent direction.** `mkpathdir` copies a fixed tool list out of the ambient PATH with `command -v` and skipped, without a word, anything it could not find. Two consequences, both now fixed:

- **`no session id: WARN printed once` / `traversal session id: one WARN` (want 1, got 2) are a missing `stat`, not test-isolation leakage.** Diagnosed by removing exactly one tool at a time from a reconstructed stub PATH: without `date` the count stays 1; **without `stat` it becomes 2**; with a session-keyed payload it stays 1 even without `date`. That is the mechanism exactly — `json_warn_once` returns early for a session-keyed marker, and only the no-session/discarded-session cases fall through to the TTL branch, which reads the marker's mtime. With no `stat`, the mtime reads `0`, an unexpired marker looks expired, and the hook warns twice. Those two fixtures are the only two that reach that branch, which is why they are the only two that fail.
- **`seq` was a dependency nothing declared** (`seq: command not found` in the controller's run). It is not a shell builtin and was never in the stub tool list; the four fixture files it built now come from a `while` loop instead, removing the dependency rather than documenting it.

`mkpathdir` now records every tool it could not find and the suite reports `stub PATH minimum tool set` as a real assertion — a harness that builds an incomplete environment and reports the result as a *test* failure is the same "fails by reporting something other than the failure" shape as items 4 and 1, and it is why the eight failures above were readable as hook bugs for as long as they were.

12 hook scripts + `hooks/lib/`, 8 skills; 261 consistency assertions, 334 hook fixtures.

## v2.2.2 — 2026-08-30

**A contract that cannot determine whether the agent is finished must not demand the artifact of finishing.** That is the mirror, on the reporting side, of v2.2.1's gate posture — and `hooks/enforce-agent-contract.sh` violated it three ways at once. Credit: the Motorsport-Manager-AI-Agent session, 2026-08-30. Their agent read the hook source, diagnosed the mechanism, then confirmed it by adding a tool call to a turn specifically to force array-shaped content and watching the violation clear — and it **reported the defect rather than patching the hook**, which is what made the diagnosis trustworthy.

### 1. The contract could not be satisfied — a compliant final report was never read

`enforce-agent-contract.sh`'s transcript scan read `message.content` only when it was an **array**:

```
if (j.type==="assistant" && j.message && Array.isArray(j.message.content)){
```

In this transcript format `content` is an array only for turns that **mix text with tool calls**. A plain text-only assistant turn — which is exactly what a compliant final report is — serializes `content` as a **string**. Those turns were skipped entirely, so `txt` kept whatever the last array-shaped turn held: an earlier, non-compliant, mid-run message. An agent that ended with a pure-text compliant report was told it violated the contract, forever, no matter how many times it complied.

Measured against the shipped hook, one compliant report in each wire shape:

| final turn `content` | v2.2.1 | v2.2.2 |
|---|---|---|
| array | 0 | 0 |
| **string** | **2** | **0** |

Both shapes are read now, string first. The semantics for a `tool_use`-only final turn are deliberately unchanged: empty text still means the agent ended without a report, and still blocks.

**This bug class was already in this project's own notes.** The v2.1 mining pass that produced "64 of 90 teammates never reported" made the mirror-image mistake — it parsed `content` only when it was a *string* — and the corrected figure was 4 of 90. The lesson was written down and then recurred in a hook, so every transcript reader in the repo was audited this time rather than only the reported one:

| reader | shape handled | verdict |
|---|---|---|
| `hooks/enforce-agent-contract.sh` | array only | **fixed** — reads both |
| `hooks/retro-ledger.sh` (+ mirror) | array only | **correct as written**, no change — it matches `tool_result` blocks, which only ever exist inside array content; a string turn cannot contain one |
| `tools/measure-context-bloat.py` | both | already fixed after the mining error |
| `hooks/retro-brief.sh` | n/a | parses the ledger JSON, not a transcript |
| `hooks/bash-output-guard.sh`, `hooks/pre-commit-test.sh`, `scripts/check-activation.sh` | n/a | mention `transcript` in prose only |

### 2. It read a transcript field the payload table does not list for this event

Found while fixturing item 1. The measured-stdin table in `user-level-reference/settings-reference.md` lists `agent_transcript_path` for `SubagentStop` and describes it as "the SUBAGENT's own JSONL, not the session's". `retro-ledger.sh`, the repo's other `SubagentStop` consumer, reads that field; `enforce-agent-contract.sh` read `transcript_path` instead, and `mkstop` — the fixture builder the two hooks share — set only the former. The hook now prefers `agent_transcript_path` and falls back to `transcript_path`.

**Stated precisely, because the temptation is to overclaim it:** what is established is that the two consumers disagreed and that one of them used a field the table does not list for this event. What is *not* established is that `transcript_path` resolved to the session transcript on the live payload — the consumer's own experiment (adding a tool call to a turn to force array-shaped content, and watching the violation clear) could only have worked if the hook was already reading the agent's own transcript. So this is an ambiguity removed, not a second confirmed misread. The code change is correct under either reading, which is why it ships.

`mkstop` now sets **both** fields, as the live payload does. That is not cosmetic: with only `agent_transcript_path` set, a hook reading `transcript_path` gets an empty value and fails OPEN, so every `want 0` assertion below would have passed vacuously against a hook that never opened a transcript. With both set, six of the twelve new assertions fail against the pre-v2.2.2 hook, which is what a fixture for a bug is supposed to do.

### 3. The loop guard bounded nothing

The header claimed "a marker file bounds enforcement to EXACTLY ONE forced continuation per session+agent". It did not: the marker was deleted on **both** the compliant path and the let-through path, so the next stop started fresh and prodded again. Three consecutive stops, same session+agent, non-compliant each time:

```
v2.2.1   stop1: exit=2   stop2: exit=0   stop3: exit=2
v2.2.2   stop1: exit=2   stop2: exit=0   stop3: exit=0
```

An unbounded alternation — prod on every odd stop, forever. The marker is now **sticky**: written once, never removed by this hook on any path. Every later stop for that session+agent passes with the non-blocking `CONTRACT-ENFORCER` line.

**Cleanup is left to `TMPDIR` lifetime, not a `json_warn_once`-style TTL**, and that is the cheaper choice on both counts: an hour-long TTL re-arms the prod mid-run, which is the same unbounded loop with a slower clock, whereas a stale zero-byte marker costs one inode until the temp directory is cleared.

### 4. Terminal-stop detection: investigated, not available — and deliberately not guessed

The consumer's first hypothesis was "it fires every turn". Wrong as stated — it is registered on `SubagentStop`, matcher `^([a-z0-9]+-)?coder$|^code-reviewer$`. But the observation underneath it stands: an agent that yields a turn mid-run gets its contract checked against an unfinished transcript.

The measured `SubagentStop` payload carries `agent_id`, `agent_type`, `agent_transcript_path` and `last_assistant_message`. **There is no `stop_hook_active` and no "this agent will resume" flag** — `stop_hook_active` exists on `Stop`, not here. A trailing `tool_use` block is not a substitute discriminator either: that is the same fact the hook already encodes as "empty text ⇒ no report", so reusing it would make every mid-tool yield indistinguishable from a terminal stop, not distinguishable.

So: **no signal, and no heuristic added.** A wrong terminal-detection guess would reintroduce exactly the "cannot determine → act anyway" shape v2.2.1 exists to remove. With items 1–3 fixed the cost of not knowing is bounded to one prod per agent per session, and that bound is now what the fixtures assert. The reasoning is recorded in the hook header so the next reader does not re-open it.

### 5. What it cost the consumer

Both re-attributed from "agent misjudgement" to this hook once the mechanism was known:

1. One completed run notified the lead **four times** with near-identical reports.
2. An agent ran a **ten-minute gate including a plugin deploy into a live game install** on a task that changed zero source files, explicitly "to satisfy the stop-hook's mechanical requirement". It was safe only because that agent checked the game lock was free first.

### 6. The hook had no behavioural fixture at all

That is the gap all three defects lived in. `scripts/test-hooks.sh` covered only the degraded paths (`no lib:`, `no parser:`), which pass whatever the verdict logic does. Twelve new assertions, `HAVE_NODE`-guarded: both wire shapes of a compliant report; a string report following a non-compliant array turn (the reported shape); a `tool_use`-only final turn still blocking; the `code-reviewer` `clean`/prose verdicts in string form; and the loop-guard sequence over a **shared** marker directory — stop 1 blocks, stops 2 and 3 pass with the enforcer line, a different agent id in the same session still gets its own single prod, and a compliant stop does not re-arm the prod. The shared-`TMPDIR` helper is the deliberate opposite of `check_msg`'s fresh-per-case idiom, and says so: the guard is only meaningful across stops that share one marker dir.

The total is host-independent, the split is not. Measured at this commit:

| PATH | result |
|---|---|
| node + python3 + jq | `321 passed, 0 failed, 0 skipped (321 assertions)` |
| python3 + jq, no node | `218 passed, 0 failed, 103 skipped (321 assertions)` |
| jq only | `202 passed, 0 failed, 119 skipped (321 assertions)` |

All twelve new assertions are node-only, so they land wholly in the skip column on the lower two rows — the same posture as every other embedded-node hook's fixtures.

### Downstream migration

Re-copy **one file**: `hooks/enforce-agent-contract.sh`. It has no `user-level-reference` mirror by design (it is a project-level hook). No other hook changed — the audit in item 1 confirmed `retro-ledger.sh` is correct as written, so its mirror is untouched too.

**If you are on v2.1.x–v2.2.1, your coder and reviewer agents have been prodded into redundant work.** Any agent that ended with a plain-text report was told it violated the contract and re-ran its gate — repeatedly, since the loop guard did not bound. Re-copying the hook stops it; nothing else in your repo needs to change.

12 hook scripts (2 lib files), 8 skills; **261 consistency assertions** (unchanged) and 309 → **321 hook fixtures**, both measured at this commit.

## v2.2.1 — 2026-08-29

**SECURITY-RELEVANT — read item 0 first if you accepted the v2.2.0 template.** Credit for this release: the home-agent WSL field report, panoscribe, penumbra, Yutraffic-Challenge and Motorsport-Manager-AI-Agent, all 2026-08-29.

The whole release is one posture, applied in five places: **a gate that cannot determine the answer must refuse, not permit.** v2.2.0 closed the missing-parser case; four more paths to the same fail-open outcome are closed here, plus the harness that was supposed to catch them.

### 0. `**Protected branches**: {{DEFAULT_BRANCH}}` silently unprotected trunk (SECURITY-RELEVANT)

**If you accepted the v2.2.0 `PROJECT_CONTEXT.md`, your trunk is currently unprotected.** Found independently by two consumer sessions — panoscribe traced the mechanism, penumbra hit the merge half.

v2.2.0 added `- **Protected branches**: {{DEFAULT_BRANCH}}` to all six `templates/*/PROJECT_CONTEXT.md`. `gc_protected_branches()` special-cased only an ABSENT line (→ `main master`) and `none`/empty (→ nothing protected). An unreplaced `{{DEFAULT_BRANCH}}` matched neither, so it was returned as a literal branch NAME — and `no-push-main.sh` has no hardcoded fallback, so a repo on `main` compared `main` against the string `{{DEFAULT_BRANCH}}`, never matched, and **the push was allowed**. `gate-before-merge.sh` shares the resolver.

It reached every existing consumer: `template_apply_file` substitutes only placeholders present in the project's manifest, and no manifest predating v2.2.0 has a `DEFAULT_BRANCH` key — so the literal was written on accept-template AND on accept-merged, since the placeholder sits on the template side of the merge. The asymmetry that made it dangerous: `pre-commit-test.sh` strips a placeholder `Gate`/`Test` value, so those fail CLOSED; nothing stripped this one, so it failed OPEN, and the sync report was silent because the apply "succeeded".

Panoscribe's reproduction, isolated throwaway repo, unmodified v2.2.0 hooks, only this line differing between runs:

```
Run 1  - **Protected branches**: {{DEFAULT_BRANCH}}   -> exit=0, no output   (push to main ALLOWED)
Run 2  line deleted                                    -> exit=2, "BLOCKED: pushing to a protected branch (main master)"
```

The fix is in the resolver, so **it repairs every already-synced repo with no re-sync** — take `hooks/lib/git-cmd.sh` and you are covered whatever your `PROJECT_CONTEXT.md` says. New shared predicate `gc_is_placeholder()` states the rule it enforces: **an unreplaced placeholder must never widen access** — a `{{FOO}}` value means "not configured", so the hook behaves exactly as if the line were absent.

The three cases are now distinct, and asserted separately:

| value | resolves to | why |
|---|---|---|
| line absent | `main master` | pre-v2.2.0 default, unchanged |
| `{{DEFAULT_BRANCH}}` | `main master` | not configured — never a literal branch name |
| empty | `main master`, **+ one WARN** | a typo or a truncated sync, not a decision (v2.2.0 treated it as an opt-out — a silent unprotect; this supersedes the earlier "empty == none" behaviour) |
| `none` | nothing protected | the ONE deliberate opt-out. Branch rules only: `gh pr merge` stays gated |

`no-push-main.sh`'s block message keeps naming the set it read (`protected branch (main master)` vs `(develop release)`) — consumers use it as the cheapest proof the config path works, and the skill now says so next to the field.

**Second propagation path, also fixed:** `templates/*/AGENT_TEAM.md`'s PROJECT_CONTEXT authoring block carried the same `{{DEFAULT_BRANCH}}` literal. Inert where it sat (prose in a fenced example; the resolver reads only `PROJECT_CONTEXT.md`) but it is a COPY SOURCE — and worse than stale, since on panoscribe a `source="template"` apply overwrote a correctly filled `main` with the placeholder. It now carries a real value, and it gained the `**Protected branches**:` line it never had, so a file created from it surfaces the knob instead of silently taking the default.

**The templates no longer ship a placeholder on that line at all.** An earlier draft of this release kept `{{DEFAULT_BRANCH}}` live, arguing that with the resolver fix it was as safe as an absent line and was the only thing making the knob discoverable. That argument holds for a `main`/`master` repo and **fails for every other trunk**: `template_apply_file` does no substitution for it, so a `develop` repo received a line that *reads as configured*, silently resolved to `main master`, and had `git push origin develop` permitted — could-not-determine → permit, the shape this whole release exists to eliminate. All six templates now ship the literal `main master`, which is what the resolver actually does, above a comment telling a non-main/master repo to edit it.

**And the bootstrap fills the line in, so no repo is left to notice on its own.** Dropping the placeholder would otherwise have traded a silent gap in existing repos for a silent gap in new ones: `setup-project.{sh,ps1}` still accepted `--default-branch develop` while nothing carried that value to the protected-branches line, and there was no longer a placeholder for the "Remaining placeholders" report to flag. Both scripts now rewrite the line from the resolved trunk when the static default would not cover it — the template's default is right for the common case, and the bootstrap is the only layer that KNOWS the branch. No placeholder is reintroduced.

They also SAY what they did, in the report: `Branch protection: main master (trunk 'main' is covered).` or `Branch protection: develop — set from the resolved trunk.` — and, when `PROJECT_CONTEXT.md` was skipped because it already existed, that the file was not written and the line is the user's to check. The hook warns too, but hook stderr never reaches the session transcript; this output is the channel that actually reaches the person running it. Both halves are exercised: the `.sh` real-run write path does **not** go through `render_file`, so the first implementation reported `develop` in the dry run and wrote `main master` for real — caught by a bootstrap test, and the `.ps1` has the same two-path shape. The prose `- **Branch strategy**:` line keeps the placeholder (setup substitutes it, no hook reads it) and now says outright that no hook reads it, pointing at the key instead — it used to read like protection config four lines above the key that is one.

**The placeholder arm warns.** It fell back correctly but returned *silently*, while the empty-value arm warned — backwards, since an empty value is visibly empty and an unreplaced placeholder reads as configured. That is precisely the case a consumer does not know they are in. And `gc_is_placeholder` matches as a **substring**: a half-filled `{{DEFAULT_BRANCH}} develop` was read as two literal branch names, neither of which is a branch. Falling back costs one edit; treating the placeholder as data costs the repo its protection.

### 1. A parser that EXISTS but does not WORK (sixth fail-open path)

Found while fixing the harness. `command -v python3` succeeds for the Windows App-Installer **stub** at `%LOCALAPPDATA%/Microsoft/WindowsApps/python3`, which is on PATH by default on many Windows boxes and is not an interpreter; a conda/pyenv shim pointing at a removed env fails identically. `json_get` then returned `""` for every field, the git gates read an empty command, and they exited 0. Worse than the missing-parser case v2.2.0 fixed — a missing parser is detected, a broken one was not — and it lands specifically on the platform most of this toolkit's users are on.

`hooks/lib/json.sh` now PROBES a backend before trusting it (`json_probe_ok`): a nested read of a known-good document, so a backend that executes but extracts the wrong thing is rejected too. A failing backend is treated as **absent** — fall through to the next, and to the fail-closed path if none remains. `json_require_node()` runs the same probe: it was the second entry point a broken interpreter reached, and the six node-program hooks never touch `json_parser`. Its WARN now reads `node not usable (found python3)` rather than `node not on PATH`. Cost: one extra process per hook process, memoised, documented in the header.

### 2. An UNPARSEABLE payload (third fail-open path)

Reported by Motorsport-Manager-AI-Agent, and broader than reported. Here the parser is present and works, but the INPUT does not parse — and `json_get` returns `""` for that exactly as for a genuinely absent field, which the gates read as "nothing to inspect, allow":

| payload | v2.2.0 | v2.2.1 |
|---|---|---|
| valid push-to-main | 2 | 2 |
| valid, `ls -la` | 0 | 0 — legitimate allow, unchanged |
| valid, no `command` field | 0 | 0 — legitimate allow, unchanged |
| malformed JSON | **0, silent** | **2** |
| truncated JSON | **0, silent** | **2** |
| empty stdin | **0, silent** | **2** |

`gc_read_stdin` now blocks with its own message — `BLOCKED: hook payload did not parse — the git gates cannot inspect the command` — after the same `.claude/git-guard-off` check as the no-parser branch. The distinct wording is worth as much for diagnosis as for enforcement: all six rows looked identical from outside, which is why the first report of this nearly went unfiled as a false alarm. Production severity is genuinely low (the harness builds the payload, so it is well-formed); the posture is the point.

### 3. `enforce-delegation.sh` false-denied on a filename in DATA

Panoscribe's blocked call was a heredoc writing the sync's `applied_files` JSON to a scratch file. The cause is narrower than the "trigger words anywhere" hypothesis: every runner pattern is already anchored to command position (`/^pytest\b/`, `/^npm\s+test\b/`, …) — exactly one was not, `/hooks\/run-gate\.sh/`, which matched the string anywhere. Since step 7's payload necessarily NAMES that file, the more faithfully the skill was followed, the more certainly the command was denied. Now anchored like its siblings, with a leading class of PATH characters rather than `\S*`: `/^(bash\s+|sh\s+)?[\w./\\-]*hooks\/run-gate\.sh\b/`. `\S*` was the first cut and was still too wide — a pretty-printed JSON line whose first token merely ENDS in the path (a quote, a brace, a colon before it) matched it, which is the hole the anchor was closing. Covered forms: bare `hooks/run-gate.sh`, `./hooks/run-gate.sh`, `bash hooks/run-gate.sh`, `sh ./hooks/run-gate.sh`; not covered, and correctly so, the same path appearing as data anywhere in a command.

**Deliberately not generalised to the git gates.** `enforce-delegation` is fail-OPEN workflow policy, where a false DENY costs real work and no safety argument justifies catching a filename in a payload. `no-push-main` / `pre-commit-test` / `gate-before-merge` are fail-CLOSED security gates that scan the whole string on purpose, so `bash -c "git push origin main"` cannot evade them; there a false positive costs one retry. The contrast is now stated in both headers so the next person does not "fix" the git gates the same way.

### 4. The test harness had the bug it was written to catch

Credit: the home-agent WSL field report, from a genuinely node-less host (`node` absent, `python3` 3.12, `jq` 1.7). Every v2.2.0 fix held there. `bash scripts/test-hooks.sh` did not: **133 passed, 128 failed, 3 skipped**, exit 1 — and not one of those failures was a hook.

**1. Payload builders no longer assume `node`.** `mkjson`, `mkjson_mcp`, `mkjson_nocmd`, `mkspawn`, `mkread`, `mkpost`, `mkstop`, `mkstart`, the transcript writers and the assertion-side field readers were all `node -e` one-liners — 24 call sites. With no node each printed **nothing**, so every fixture fed a hook an empty stdin, every hook exited 0, and the suite recorded "want 2, got 0" against the very gates that were working. PR15 round 3 had already hit this and hand-written the warn-once payloads with `printf`; the other 24 sites were missed.

They are all `printf` now, with a `jesc` helper (pure `sed`) escaping the interpolated values. **Deliberately no interpreter at all** — not even the node/python3/jq trio `hooks/lib/json.sh` picks from. Routing the builders through `json.sh` was the other option on the table and was rejected for the reason the report itself names: a builder sharing the reader's backend lets a broken lib make the git-gate fixtures pass vacuously, which is the one failure mode this suite must never have. The assertion-side READER does go through `json.sh` (`jfield`), so the suite still self-tests that lib — just never in a way that can hide its own failure. Five new `jesc` round-trip assertions run **first** in the file, before any fixture depends on the escaper: em dash, backslashes, embedded `"`, embedded newlines, trailing newline.

Two details worth keeping: `natpath()` (via `cygpath -m`) now does explicitly what the node builders used to do by accident — hand a hook the platform's spelling of a path, since the embedded node program in `read-size-gate` / `retro-ledger` cannot stat a Git Bash `/tmp/...` on Windows. And `nchars` replaces `"A".repeat(n)`.

**2. The six node-only hooks SKIP instead of failing.** `read-size-gate`, `bash-output-guard`, `enforce-delegation`, `retro-ledger`, `retro-brief` and `enforce-agent-contract`'s transcript scan are embedded node *programs*, not field reads: with no node `json_require_node` makes them warn once and pass, which their fixtures cannot tell apart from a broken hook. Those four blocks (21 + 15 + 32 + 11 assertions) are now guarded by `HAVE_NODE` and reported as `SKIP`, the same idiom the python3-only / jq-only blocks already used. `HAVE_NODE` / `HAVE_PY` / `HAVE_JQ` and `skip()` moved up beside the assertion helpers, since the first block that needs them is 400 lines above where they used to be defined. The degraded paths keep their own coverage — `no parser: <hook> warns`, `python3: read-size-gate names node`, and the warn-once block are unchanged.

The summary line now prints the total: `309 passed, 0 failed, 0 skipped (309 assertions)`. The three tallies are host-dependent, the total is not, so a wrong `skip <n>` count is visible immediately instead of hiding as a silent coverage hole. Measured at this commit:

| host | summary |
|---|---|
| node + python3 + jq | `309 passed, 0 failed, 0 skipped (309 assertions)` |
| python3 + jq, no node | `218 passed, 0 failed, 91 skipped (309 assertions)` |
| jq only | `202 passed, 0 failed, 107 skipped (309 assertions)` |

### 5. `/sync-template`: the skill that was supposed to prevent all of this

**Step 6b never collected `hooks/lib/json.sh`, so a COMPLIANT sync silently disabled seven hooks** (panoscribe). Step 1b named one reference form — the `. "$(dirname "$0")/lib/…"` **source** form, plus a literal `lib/git-cmd.sh`. Every node-program hook uses an **assignment** instead (`jlib="$(dirname "$0")/lib/json.sh"` in `bash-output-guard`, `enforce-agent-contract`, `enforce-delegation`, `read-size-gate`, `require-skills-block`, `retro-brief`, `retro-ledger`). Neither pattern matched, so an agent following the step literally never applied the lib, never noticed it missing, and those seven hooks WARN-and-disabled while the report said clean. The three git gates were unaffected — they source `git-cmd.sh` behind a hard `[ -f … ] || exit 2`. Step 1b now matches **any** `lib/*.sh` mention in any form (`grep -oE 'lib/[A-Za-z0-9_.-]+\.sh' hooks/*.sh`), so the next lib added in a new form does not reopen it. Over-collecting is harmless.

**The seven hooks keep their fail-OPEN polarity, deliberately.** `exit 2` is wrong for them — a missing `read-size-gate` must not block every `Read`, and a missing `enforce-delegation` must not block every Bash call. The real gap is that "enforcement inactive" reaches nobody, since hook stderr does not surface in the lead transcript; routing it into the retro ledger (which IS read at session start) is the shape that would fix it, and is not shipped here.

**Post-apply placeholder sweep, now a mandatory step.** One grep — `grep -rn '{{[A-Z_]\{2,\}}}' .claude hooks *.md` — and every hit goes under `Warnings:`. On the panoscribe sync it found exactly the two files that mattered, `PROJECT_CONTEXT.md` and `AGENT_TEAM.md`, with `.claude/` and `hooks/` clean. Until a server-side unresolved-placeholder guard exists, this grep is the only thing standing between a consumer and item 0.

**Step 7 gets a shape and a mechanical check.** Write `applied_files` and any validator to the scratchpad and run `python3 <validator> <json>` — a short command line with no trigger words. The payload always contains hook paths, so this is the reliable shape even after the item-3 anchor fix, and it is the standing "move logic into a script file" rule arriving from a third direction. And: re-compute each entry's hash from disk and assert it matches the recorded `localHash` before `template_finalize_sync`. That validation exists on the server because hand-typed hashes corrupted a manifest; prose alone has not stopped it.

**`PROJECT_CONTEXT.md`: splice, never accept-template.** It conflicts for every consumer with real command values, and accept-template replaces a working `- **Gate**: npm run gate` with the placeholder — silently breaking `pre-commit-test.sh` and `run-gate.sh` on the next commit, worst on a Gate-only repo where nothing else notices. Your `**Gate**:` / `**Test**:` / `**Build**:` values are a legitimate permanent deviation, not drift to clean up.

**`template-sync-tools` >= 0.2.0 is now a stated requirement.** 0.1.0 carries the classification bug that silently overwrites a "keep mine" file; 0.2.0 is the first release with the fix. The two repos keep **independent** semver on different cadences — the contract is stated, not mirrored. The fix lives in the SERVER PROCESS, so a consumer on a remote box must **pull, then restart**; a restart alone re-launches the same code. One breaking field change a caller could key on: `locally_modified` changed meaning from "changed since the last sync" to "deviates from the template", and the old meaning moved to a new `changed_since_sync` field.

**Report format.** The `Gates:` line now names the backend AND its consequence — `live (parser: node — all 12 hooks enforcing)` / `live (parser: python3 — 6 node-only hooks inactive)`; "live" alone hid which half of the enforcement layer was running. Format lifted verbatim from panoscribe, who shipped it voluntarily before the skill asked. `Spliced:` is a new report category: the conflict guidance now recommends splicing for files carrying project values, and a spliced file is neither auto-updated nor merged — reporting it as "Skipped" hides work that was done.

**The step-3 smoke test proved the wrong thing.** `Bash(true)` succeeding shows only that the session is not fail-CLOSED — a completely inert enforcement layer passes it identically, and that is the failure mode that actually follows a `settings.json` write. Replaced with a both-ways probe, run from a script file: `bash -n` over every `hooks/*.sh` and `hooks/lib/*.sh`, then each git gate against the command IT owns plus two it must allow. Three 2s and six 0s is the only healthy shape; **all-0 means enforcement is gone**, which is precisely what a node-less box printed before v2.2.0 and what nobody was looking for.

**The routine probe covers `no-push-main.sh` only, and that is a deliberate narrowing.** Two earlier drafts of this matrix were wrong, in different ways, and the second is the interesting one. Draft 1 fed all three gates a push-to-main payload — but `pre-commit-test.sh` returns 0 for a push (it gates *commits*) and `no-push-main.sh` returns 0 for a commit or a merge, so a healthy install produced two false "enforcement gone" readings. Draft 2 gave each gate the command it owns and expected three 2s — **also unreachable**, because those 2s are conditional on failure: `pre-commit-test.sh` returns 2 only when the suite FAILS, and it *runs* `**Test**` (or `run-gate.sh`) to find out. In a Gate-only repo that `run-gate.sh` run writes `.gate/last-pass.json` on green, after which `gate-before-merge.sh` finds a fresh artifact and returns 0 too. So the documented healthy shape could not occur in a green Gate-configured repo, and the skill would have told that consumer enforcement was gone.

Worse than a wrong expectation: **the probe was not read-only.** It executed the project's test suite and could mint a gate artifact keyed to HEAD — leaving a *real* merge un-gated for up to 60 minutes. A diagnostic that runs the build and weakens a gate is not a routine step. `no-push-main.sh` needs no configuration, reads only `PROJECT_CONTEXT.md` and the current branch, and answers `2 0 0` deterministically on every install; the other two are now an explicitly opt-in deeper check with their side effects and per-gate conditions stated at the point of use. `enforce-delegation.sh` stays out entirely — it denies on **stdout** and always exits 0, so an exit-code probe reads every case as PASS.

**`CLAUDE.local.md` is the one UNRECOVERABLE file in a sync.** It is gitignored in every variant AND manifest-tracked AND deviates by design in any project that customised its MCP rules. Every other synced file is tracked: a wrong apply is a `git checkout --` away and shows in the PR diff before anyone merges it. This one has no history, no diff, no undo. New mandatory step 2b, before any write: derive the set with `git check-ignore` over the manifest's file list — a project may gitignore more than the one file — copy each hit to a scratch directory preserving relative paths, and name that directory in the report as `Backup:`. The server is the only layer that can see both facts at once and a server-side refusal is the real fix; this is the client-side guard until it lands.

**Probing the merge gate from inside a guarded session blocks itself, and that block IS the positive result** (Motorsport-Manager-AI-Agent). Their probe command contained the literal `git merge` while building its payload; the real hook matched the echo constructing it. That is the fail-closed matcher doing its documented job, and their accidental block was better proof than a synthetic payload would have been — real command, real block, named shas. Stated in the skill's testing guidance and in `docs/verification.md`, along with the rule that a genuinely-needed synthetic probe is driven from outside the session, never inline.

### 6. `pre-commit-test.sh`: two things a reader could not tell from its output

Both from a consumer who timed the hook with `date +%s` rather than assuming — which is also what confirmed the probe decision above from the outside.

**A green run prints nothing but `passed.`, because it deletes its captured output on success.** That is the right call for noise, and it means **"I saw no test output" is not evidence the tests did not run**. Timing was the only external discriminator, so the success line now carries it: `passed. (616s)`. A real suite takes minutes; a hook that fell through its own guards returns in about a second. One number, no output noise, and a no-op becomes self-evident — asserted by a fixture on the shape, not the number.

**A `**Test**` value that chains projects with `&&` SHORT-CIRCUITS.** When the first project fails, the later ones are UNRUN — not passing. The block message names the whole command, so a reader can take it as "everything after the first project was fine" when in fact nothing after it executed. Stated in the hook header.

### 7. The bootstrap now has fixtures, because a comment did not hold

`setup-project.{sh,ps1}` render each file through **two** code paths — one for `--dry-run`, one for the real write — and those paths have now diverged twice, one release apart. v2.2.0's PR16 existed precisely to fix the first divergence (the dry run exited before the placeholder report; the real-run version grepped files on disk). One release later, this release's protected-branches rewrite went into the dry-run path only: the dry run reported `develop`, the real run wrote `main master`. It was caught by running both by hand, and the fix shipped with an adjacent comment saying "do not let these diverge".

That comment is exactly what was already there, in spirit, when the second divergence happened — nothing executed both paths and compared them. So: **`scripts/test-setup-project.sh`**, which runs both modes for a `develop` trunk and a `main` trunk and asserts (a) the dry-run report equals the real-run report, (b) the report describes the line actually written, and (c) no placeholder survives on it; plus a rerun case that must say the file was kept, and a `setup-project.ps1` parity case where PowerShell exists. Verified against a deliberately reverted transform: it reproduces the exact r5 failure (`want develop, got main master`) and passes on the restored tree.

It is **invoked from `verify-template-consistency.sh`** (check 27) rather than added as a third gate command, so the documented gate runs it with no consumer, doc, routine or CI wiring having to learn a new name. A test nothing runs is worth what the comment was worth.

### 8. Two checks that existed but did not cover the case

Both found while fixing the above, both the same shape as everything else in this release. `scripts/verify-template-consistency.sh` grew from 230 to 259 assertions:

**Check 21c — every `hooks/lib/*` must be mirrored.** Check 21 walks the MIRROR, so it cannot see a root file nobody mirrored. For top-level hooks that is deliberate (whether a hook belongs at user level is a judgement call — `retro-brief.sh` and `enforce-delegation.sh` do not mirror on purpose). For `lib/` it never is: the mirrored gates SOURCE those files and fail closed without them, so a new root lib with no mirror is a user-level enforcement outage the moment a mirrored gate starts requiring it. `json.sh` is now where the fail-closed logic lives, which makes undetected drift there the one we can least afford.

**Check 21d — every shipped shell script parses.** Not hypothetical: the node-program hooks embed their engine as a single-quoted shell argument (`node -e '…'`), and one apostrophe in that body — in a comment, in prose, in "the PO's own command" — ends the string early and disables the whole hook. It happened while writing item 3 of this release. `bash -n` catches it in one pass (verified against a deliberately broken fixture, which the check correctly fails); nothing else in the suite would, and the hook fixtures that DID notice it are `HAVE_NODE`-guarded and skip on exactly the hosts where a silent hook is hardest to spot. The check is parser-free, so it runs everywhere, and it covers `scripts/*.sh` and the mirror too.

### 9. Documentation

**On a trunk-committing repo the merge artifact is stale most of the time — by construction, and correctly** (Motorsport-Manager-AI-Agent, raised as a question; answered in `hooks/gate-before-merge.sh`'s header and `docs/verification.md`). Acceptance is `artifact.sha == HEAD` **or** `artifact.tree == HEAD^{tree}`; a docs-only commit moves both, because docs are tracked content. This is not a gap in v2.1.5's tree-hash keying — that key was added to fix the artifact's `sha` being the PARENT commit when an agent chains `git add … && git commit`, not to make an artifact outlive later commits. It costs nothing: the gate fires only on merge-shaped commands, so staleness is invisible until an actual merge, where re-running the gate is exactly the requirement. **No path-filtered or docs-excluding tree key** — deciding which file changes are safe to skip is the judgement a gate must not make.

**`none` and `git merge`, stated exactly.** The `**Protected branches**: none` note read as though *all* merges stayed gated; the code comment in `gate-before-merge.sh` was the accurate one. `none` unprotects the BRANCH rules, so a plain `git merge` on that repo **is ungated** — only `gh pr merge` stays gated, because a PR merge is a merge whatever branch it runs on. The field-verified matrix is now in the `v2.2.0-pr15` §3 entry and referenced from the roll-up's migration item 5. The reporter chased this as a suspected regression before finding the comment.

**`agent-budget-warn.sh` is parser-free by construction.** It reads its one field (`agent_id`) with a grep over the raw payload and never sources `hooks/lib/json.sh`, so it needs no parser and prints no `no JSON parser on PATH` line — surprising after v2.2.0's "the fail-open hooks print one WARN". A header comment now says so, and says not to add a warn call: it would fire on every agent tool call for an enforcement gap that does not exist. Behaviour unchanged; the hook has no mirror under `user-level-reference/hooks/`.

**WARN markers survive across runs.** `json_warn_once` keeps its marker at `${TMPDIR:-/tmp}/claude-hook-warn-<hook>[-<session>]` for the session, or an hour without one — correct in a session, and it silently swallowed the reporter's warnings across repeated manual runs. `docs/verification.md` and the `scripts/test-hooks.sh` header now say: use a fresh `TMPDIR` per case when testing WARN behaviour.

### Downstream migration

1. **NOT OPTIONAL — re-copy `hooks/lib/git-cmd.sh` and `hooks/lib/json.sh`.** `cp -r user-level-reference/hooks/. ~/.claude/hooks/`; in a project, `/sync-template` picks up `hooks/**`. Between them these carry items 0, 1 and 2 — the placeholder unprotect, the broken-parser probe, and the unparseable-payload block. `git-cmd.sh` alone repairs an already-unprotected trunk **with no `PROJECT_CONTEXT.md` change**.
2. **Check whether you are currently unprotected**, before or after: `grep 'Protected branches' PROJECT_CONTEXT.md`. A `{{DEFAULT_BRANCH}}` there means every push to trunk has been allowed since you accepted the v2.2.0 template. Item 1 above fixes it either way — but **if your trunk is not `main` or `master`, the fallback does not protect it**: set a real name on that line. v2.2.1 also warns once per session when it finds an unfilled placeholder there.
3. **Re-copy `hooks/enforce-delegation.sh`** (item 3) and `hooks/gate-before-merge.sh` (header comment only). `hooks/agent-budget-warn.sh` gained a comment block only.
4. **Re-copy `scripts/test-hooks.sh`** if your project runs the suite.
5. **BACK UP `CLAUDE.local.md` BEFORE YOUR NEXT SYNC.** It is gitignored *and* manifest-tracked, so a wrong apply there is unrecoverable — no history, no diff, no `git checkout --`. `cp CLAUDE.local.md CLAUDE.local.md.bak` costs nothing. The new step 2b automates this (and finds anything else your `.gitignore` covers), but it only helps once you have taken the skill.
6. **`/sync-template` skill:** re-copy `user-level-reference/skills/sync-template/SKILL.md`. Step 1b's lib collection was broken (item 5) — until you take it, check by hand that `hooks/lib/json.sh` exists in your project; if it does not, seven hooks are inactive right now. Step 3's smoke test is also replaced: `Bash(true)` could not tell a healthy gate from an inert one.
7. **`template-sync-tools` must be >= 0.2.0**, and the fix is in the server PROCESS: pull, then **restart** the server. A restart alone re-runs the old code.
8. **If you SPLICED against the v2.2.0 placeholder** — the advisory told you to — `PROJECT_CONTEXT.md`, `CLAUDE.md` and `AGENT_TEAM.md` are now registered `keep-mine` on your repo, so all three surface as `CONFLICT` on the next sync that touches them. That was the correct call and this is how to get back:
   - **`AGENT_TEAM.md` can go back to a clean `source="template"` accept.** The template now ships a real branch value there, and an unreplaced placeholder is treated as absent anyway — re-register it to clear the keep-mine status.
   - **`PROJECT_CONTEXT.md` stays deviating, correctly.** `**Gate**:` / `**Build**:` / `**Test**:` are genuinely project-specific. Do not "clean up" a legitimate deviation.
   - **`CLAUDE.md`** depends on whether your deviation is region-only; the region-stripped comparison already handles that case.
9. `PROJECT_CONTEXT.md` and `AGENT_TEAM.md` changed in all six templates (item 0). `PROJECT_CONTEXT.md` will conflict — **splice, never accept-template**.

**Known, not fixed here.** On Windows, `jq`'s stdout is in TEXT mode, so `json_get`'s jq backend can return a multi-line value with stray CRs. MSYS `grep`'s `$` tolerates them, so no hook misbehaves (`jq: skills block present passes` covers it), and the one exact-match assertion normalises. A CR-safe jq backend belongs in a `json.sh` change, not in the harness.

12 hook scripts (2 lib files), 8 skills; **261 consistency assertions** and **309 hook fixtures**, both measured at this commit.

## v2.2.0 — 2026-08-29

**Every hook assumed `node`, so on a box without it the whole enforcement layer was silently off — and a home-agent WSL dry run of the whole bootstrap path found that the dry run itself lied by omission, and that a consumer who already has a CLAUDE.md gets nothing.** Source for both halves: the home-agent WSL dry-run report of 2026-08-29.

**The PR15 half — hooks stop assuming `node`.** A native Claude Code install ships no Node runtime, and `hooks/lib/git-cmd.sh` parsed the hook payload with `node -e … 2>/dev/null`; with node absent every field came back empty and 10 of the 12 hooks fell through their own guards and exited 0 in silence — pushes to main, ungated merges and untested commits all passed with nothing printed. A new shared reader, `hooks/lib/json.sh`, tries `node`, then `python3`, then `jq`, and the three git gates (`no-push-main.sh`, `pre-commit-test.sh`, `gate-before-merge.sh`) now fail **CLOSED** with none of the three on PATH instead of waving everything through, while the fail-open hooks stay fail-open and print one WARN line per session rather than vanishing. Also in that half: an optional `**Protected branches**:` field in `PROJECT_CONTEXT.md` replaces the hardcoded `main|master`, and the `Read(.env*)` deny became six enumerated names so `.env.example` is readable again. Detail in `v2.2.0-pr15` below.

**The PR16 half — the bootstrap path.**

**1. The dry run prints the placeholder report (BUG 2).** `--dry-run` exited before the "Remaining placeholders to fill manually" section, and the real-run version grepped files on disk — which do not exist yet in a dry run. Both scripts now compute the report over the RENDERED content in memory and print it in both modes, so the dry run shows exactly the list the real run will. Only files the real run would actually write contribute (a `SKIP (exists)` file is excluded, matching the real run's behaviour). For `general` with no command flags the report is 9 placeholders: `BUILD`/`TEST`/`FORMAT`/`LINT`/`GATE_COMMAND`, `WORKTREE_BASE`, `LOG_PATH`, and — before item 4 below — `DB_FILENAME`/`DB_DIRECTORY`; it is 7 afterwards.

**2. Command flags for every variant (G1).** `--build-cmd`, `--test-cmd`, `--format-cmd`, `--lint-cmd`, `--gate-cmd`, `--default-branch` (`-BuildCmd` … `-DefaultBranch` in PowerShell) join the existing `--worktree-base` / `--log-path`. `general` derived nothing and therefore always shipped five unfilled command placeholders; now it can be fully specified. **An explicit flag always wins over a variant-derived default**, and that precedence is now explicit rather than positional in both scripts — `.sh` substitutes in insertion order (first wins) while `.ps1` assigns into a hashtable (last wins), so mirroring code position alone would have inverted the behaviour between them. The derived blocks route through `add_derived` / `Add-Derived`, which refuse to overwrite an existing key. `--default-branch` is validated as a plain ref name and otherwise detected via `git symbolic-ref --short HEAD` on the target, falling back to `main`.

**3. `--wrap-existing-claude-md` (G2).** An existing `CLAUDE.md` was skipped outright, so a consumer whose file is all hard rules received none of the template. With the flag, the template is rendered and the existing file's full content is placed inside the `PROJECT-CUSTOM` region, which `sync-template` preserves; the manifest records `locallyModified: true` with a `localHash` of what was actually written, so the consumer's first sync does not report phantom drift. A file that already carries a `PROJECT-CUSTOM` region is left alone — nesting two regions would corrupt the region logic. Without the flag the skip is unchanged but now names the flag in one line. The region stays at the end of the file (consumers already have it there); instead every variant `CLAUDE.md` gained one line near the top pointing at it.

**4. Template fixes.** *(BUG 3)* `templates/*/gitignore` had `/.mcp.json  # project-scope MCP servers (…)` — an inline `#` is part of the pattern in a gitignore, so the rule never matched and generated `.mcp.json` files were committable. The comment moved to its own line; `git check-ignore -v .mcp.json` now resolves to `.gitignore:6:/.mcp.json`. *(BUG 4)* The `{{DB_FILENAME}}` / `{{DB_DIRECTORY}}` SQLite mount paragraph left `general`, `dotnet`, `rust-tauri`, `java`, and `python` `CLAUDE.local.md` — none of them ask for DB values, so those placeholders could never be filled; only `dotnet-maui` keeps it. *(G6)* `CLAUDE.local.md` no longer presents its MCP servers as present: the section states each applies **only if registered**, and "GitHub Operations (MCP) — HARD REQUIREMENT" became "GitHub Operations" — MCP GitHub tools when registered, otherwise the `gh` CLI, whose `gh pr merge` the gates already cover. *(G5)* `PROJECT_CONTEXT.md` uses `{{DEFAULT_BRANCH}}` instead of a hard-coded `main` and gained an optional `- **Protected branches**: {{DEFAULT_BRANCH}}` line (PR15's hooks read it; empty or `none` means no protected branch). *(G4)* The `autoMode.environment` snippet both scripts print is neutrally worded — the "confidential material may be committed here" clause is gone.

**5. Docs.** `AGENTS.md`: the general Q&A now covers the five commands, the flag-beats-derived rule is stated, the dry-run step tells the agent to read the placeholder report, §6's manifest path is corrected to `.claude/template-manifest.json` (it named a file that has never existed), and §3's hook count is corrected from 15 to 12 (BUG 5). `docs/getting-started.md` and `user-level-reference/README.md` warn that a user-level `settings.json` carries personal keys (`advisorModel`, `autoCompact*`, `contextCompactionThreshold`, `statusLine`) and must be MERGED — take `permissions.deny` and `hooks` only, per the v2.1 Python-merge pattern.

**6. Bootstrap correctness (review round 1).** `setup-project.ps1` copied `hooks/` with a **non-recursive `*.sh`** filter, so `hooks/lib/git-cmd.sh` never reached the target — and the gates `source` it and fail **closed** (exit 2) when it is missing, leaving a Windows-bootstrapped project unable to commit, push, or merge. Both scripts now copy **every file under `hooks/`, recursively** (12 top-level scripts + `hooks/lib/`), which also covers PR15's new `hooks/lib/json.sh`. The `.gitignore` merge tested existing entries by **substring**, so an existing `.claude/.mcp.json` line suppressed the root `/.mcp.json` rule on every upgrade path — it is a whole-line match now (`grep -qxF`; `-notcontains` in PowerShell), and both scripts share one append-block helper so the dry-run list equals the real run's. `--default-branch` detection now fires only when the target **is** the repo root (`git` walks up, so a target inside another checkout inherited that repo's branch) and prefers `refs/remotes/origin/HEAD` over whatever branch happens to be checked out — bootstrapping from a feature branch used to write that branch into `**Protected branches**:`. It prints `Detected default branch: X (override with --default-branch)`. `--force` together with `--wrap-existing-claude-md` is now a hard error (they ask for opposite things). `templates/*/AGENT_TEAM.md`'s PROJECT_CONTEXT example uses `{{DEFAULT_BRANCH}}` too, and `CLAUDE.local.md`'s Open Brain section is prefixed "If `open-brain` is registered:" instead of "HARD REQUIREMENT", matching the new only-if-registered header.

### Downstream migration

The union of both halves — this is the list to work from. Items 1, 3, 4 and 5 are the PR15 half, stated here in short form; `v2.2.0-pr15` below carries the mechanics and the exact strings.

1. **Re-copy `hooks/` INCLUDING `hooks/lib/`**: `cp -r user-level-reference/hooks/. ~/.claude/hooks/`; in a consumer project `/sync-template` picks up `hooks/**` including `hooks/lib/`. The new `hooks/lib/json.sh` is required — `git-cmd.sh` refuses to run without it, and `require-skills-block.sh` / `enforce-agent-contract.sh` disable themselves (with a WARN) when it is absent.
2. **Windows consumers bootstrapped with `setup-project.ps1` before v2.2.0: check `ls <project>/hooks/lib`.** The PowerShell copy was non-recursive, so `hooks/lib/` never arrived — and the gates exit 2 without it, leaving the project unable to commit, push, or merge. This is the one item that is not optional.
3. **Check your PATH.** With none of `node`, `python3`, `jq` present the git gates now block instead of waving everything through. Install one — `jq` is the smallest, `node` unlocks the six node-only hooks.
4. **User-level `settings.json` deny list changed**: replace `Read(.env*)` with the six enumerated names (`v2.2.0-pr15` §4), or `.env.example` stays unreadable. In a consumer project the same change arrives through your normal `settings.json` sync.
5. **Optional:** add `- **Protected branches**: <names>` to `PROJECT_CONTEXT.md` if your trunk is not `main`/`master`. Omitting it keeps the old behaviour exactly. `none` unprotects the branch rules — a plain `git merge` is then ungated; `gh pr merge` stays gated regardless (matrix in `v2.2.0-pr15` §3).
6. **Re-run nothing else.** The new setup-script flags only affect fresh bootstraps. The `templates/*/gitignore` fix arrives through `/sync-template`.
7. `CLAUDE.local.md` is gitignored per project, so no sync touches it — re-copy `templates/<variant>/CLAUDE.local.md` by hand if you want the "only if registered" wording.
8. **`PROJECT_CONTEXT.md` will CONFLICT — splice, never accept-template** *(added in v2.2.1, applies to this release)*. All six templates ship both the prose `- **Branch strategy**:` line and the new `- **Protected branches**:` key, so the file comes back as a conflict for any consumer with real command values — and accepting the template replaces a working `- **Gate**: npm run gate` with the placeholder, which silently breaks `pre-commit-test.sh` and `run-gate.sh` on the next commit, worst on a Gate-only repo where nothing else notices. Your `**Gate**:` / `**Test**:` values live in that file. **Also see v2.2.1 item 0: this release's `**Protected branches**: {{DEFAULT_BRANCH}}` line unprotects trunk until you take v2.2.1's `hooks/lib/git-cmd.sh`.**

12 hook scripts (2 lib files), 8 skills; **230 consistency assertions** and **264 hook fixtures**, both measured at this commit. The node-only, python3-only and jq-only fixtures SKIP where that interpreter is absent (the suite prints a `skipped: N` tally, counted per assertion), so the fixture total is host-dependent: 264 is the count with all three parsers present.

## v2.2.0-pr15 — 2026-08-29

**Every hook assumed `node`, so on a box without it the whole enforcement layer was silently off.** Credit: the home-agent WSL dry-run report (2026-08-29) — a native Claude Code install ships no Node runtime, and `hooks/lib/git-cmd.sh` parsed the payload with `node -e … 2>/dev/null`. With node absent, `GC_TOOL`/`GC_CMD` came back empty and every gate fell through its `[ -n "$GC_CMD" ] || exit 0` guard: pushes to main, merges without a gate artifact, and commits without tests all passed, with nothing printed. 10 of the 12 hooks were affected.

**1. One shared JSON reader: `hooks/lib/json.sh`.** `json_get <json> <dotted.path>` tries `node`, then `python3` (`json.load(sys.stdin)`), then `jq`, and prints the scalar at that path or nothing. `hooks/lib/git-cmd.sh` sources it and reads `tool_name`, `cwd` and `tool_input.command` through it; `require-skills-block.sh` (`subagent_type`, `prompt`) and `enforce-agent-contract.sh` (`agent_type`, `transcript_path`, `agent_id`, `session_id`) do the same. `gc_protect_c_paths` — the quoted-`git -C <path with space>` protection that keeps the gates from evaluating the wrong repo — was a node regex substitution and is now pure `sed`, so the three git gates need no node-specific behaviour at all.

**2. Polarity, stated explicitly.** The three git gates (`no-push-main.sh`, `pre-commit-test.sh`, `gate-before-merge.sh`) **fail CLOSED** with none of the three parsers on PATH: `BLOCKED: no JSON parser (node, python3 or jq) on PATH — the git gates cannot inspect the command`, exit 2. The documented `<cwd>/.claude/git-guard-off` escape hatch still wins (looked for under the process cwd, since the payload cwd is unreadable then). The fail-open hooks stay fail-open and print exactly one stderr line instead of vanishing: `WARN: <hook>: no JSON parser on PATH — enforcement inactive`. Six of them (`read-size-gate`, `bash-output-guard`, `enforce-delegation`, `retro-ledger`, `retro-brief`, and `enforce-agent-contract`'s transcript scan) are embedded node *programs*, not field reads — they still require node specifically and say so: `WARN: <hook>: node not on PATH (found python3) — enforcement inactive` (v2.2.1 rewords this to `node not usable`, since a present-but-broken node reaches the same line). Porting those to three backends is deliberately out of scope. Two more consequences worth knowing: on a node-less box the WARN fires per invocation (`read-size-gate` on every `Read`), and `require-skills-block.sh`/`enforce-agent-contract.sh` disable themselves silently if `hooks/lib/json.sh` is missing — they were fail-open by construction, unlike the git gates, which block on the same condition. `agent-budget-warn.sh` never used a parser (it greps the raw payload) and is untouched.

**3. `**Protected branches**:` — an optional PROJECT_CONTEXT.md field (G3).** `no-push-main.sh` and `gate-before-merge.sh` hardcoded `main|master`. They now read the field with the same tolerant grep as `**Gate**:` (leading list marker, backticks, comma- or space-separated names). Absent → `main master` as before; `- **Protected branches**: develop release` → those two instead; `none` (or an empty value) → nothing is branch-protected. **`none` does not mean "merges are still gated"** — it unprotects the BRANCH rules, so a plain `git merge` on that repo is ungated; only `gh pr merge` stays gated, because a PR merge is a merge whatever branch it runs on. Field-verified (v2.2.1):

| field | `git push master` | `git merge` | `gh pr merge` |
|---|---|---|---|
| `Protected: master` | rc=2 | rc=2 | rc=2 |
| `Protected: none` | rc=0 | rc=0 | rc=2 |
| field absent | rc=2 | rc=2 | rc=2 |
 `gc_targets_main_ref` takes the repo as a second argument so the ref check uses the same list. PR16 adds the field line to the PROJECT_CONTEXT templates.

**4. `.env` deny precision (BUG 6).** `Read(.env*)` also denied `.env.example`, a tracked file most repos ship as the documented variable list. All six `templates/*/.claude/settings.json` and `user-level-reference/settings.json` now enumerate `Read(.env)`, `Read(.env.local)`, `Read(.env.*.local)`, `Read(.env.production)`, `Read(.env.staging)`, `Read(.env.development)`. A new consistency check asserts the six names AND that the `.env*` glob has not come back.

**Fixtures.** The no-parser cases run each hook with `PATH` pointing at a directory of one-line `exec` wrapper scripts for git and coreutils only — text files, so nothing is copied and Windows DLL loading is not involved — and the suite asserts *first* that `command -v node|python3|jq` genuinely fails inside that PATH, since a fixture that still sees node would pass green and prove nothing. The git-gate must-block/must-not-block cases (including the quoted `-C` with a space) are then repeated on a python3-only and on a jq-only PATH.

**Fix round 1 (review of aefa6b5).** Five real defects in the first pass, all in the new code. (a) `enforce-agent-contract.sh` sourced `lib/json.sh` conditionally but called `json_get` unconditionally — with the lib absent (the ordinary partial-sync state) it printed `json_get: command not found` four times and enforced nothing; it now WARNs and exits 0, as does `require-skills-block.sh`, which previously exited 0 in silence. `check_env` fails any fixture whose stderr contains `command not found`, so the class cannot come back. (b) The python3 backend used `json.load(sys.stdin)`, which decodes in the **locale** encoding: on Windows Git Bash or under `LC_ALL=C`, an em dash in a command raised `UnicodeDecodeError`, the field came back empty and the gate exited 0 — the very bug this PR exists to kill, reintroduced one layer down. It now reads `sys.stdin.buffer` and decodes `utf-8-sig`, and writes `sys.stdout.buffer` (the encode side had the same trap). A UTF-8 BOM is stripped once in `json_get` for all three backends. Fixtures compare the three backends' output to each other, not to a hardcoded string, and pin the `LC_ALL=C` case. (c) The WARN lines are now emitted at most once per hook per `TMPDIR` (`json_warn_once`, marker `$TMPDIR/claude-hook-warn-<hook>`) — a PreToolUse hook fires on every tool call, so the first pass would have printed thousands of identical lines per session on a node-less host. (d) The python3-only/jq-only fixtures SKIP with a note where that interpreter is absent instead of turning the whole suite red on a node-only box. (e) `verify-template-consistency.sh` asserts that `hooks/lib/json.sh` exists in BOTH trees and that `git-cmd.sh` still sources it — the mirror walk starts from the mirror, so a file missing on both sides was invisible to it. Also: the no-parser BLOCKED message now names the `git-guard-off` escape hatch, and the `pre-commit-test.sh` / `bash-output-guard.sh` headers document their new behaviour.

**Fix round 2.** Three follow-ups. (a) The warn-once marker had no session scope — `$TMPDIR/claude-hook-warn-<hook>` on a host-global `TMPDIR` means the hook warns once *ever* and every later outage is silent, the opposite failure to the one round 1 fixed. The marker is now keyed on the payload's `session_id`, grepped out of the raw JSON (`json_session`, deliberately not `json_get`: the warn path has to work with no parser at all), so each hook warns once per session; where the id cannot be read the marker expires after an hour instead. The six node-engine hooks read stdin *before* the guard so there is a payload to key on. Fixtures: same session → one WARN, two sessions → two, no session id → one, and a marker aged with `touch -d '2 hours ago'` → re-warns. (b) The `node: em dash / BOM` assertions ran on the ambient PATH with no `HAVE_NODE` guard, so on a node-less host they would have gone green while exercising a different backend; they now run on a node-only PATH dir and SKIP when node is absent. (c) The summary line reports `N passed, M failed, K skipped`, counted per assertion rather than per block, so the host-dependent total is explainable.

**Fix round 3.** Two more, both about the code paths a node-less host actually takes. (a) The warn-once-per-session fixtures built their payloads with bare `node -e` — on the very host class this PR exists to support, that returns `""` for every payload, both session ids collapse to one, and `two sessions: two WARNs` FAILS (2 wanted, 1 seen) rather than skipping. They are printf literals now (fixed shapes, no encoder needed), and the whole block was re-run with node, python3 and jq hidden from both the hook AND the fixture builder: 7 of 7 green. (b) `json_session`'s value lands in a filename, so `"session_id":"../../evil"` steered the marker outside the warn directory — where the write then failed, so the hook warned on *every* call. A session id containing `/`, `\` or `..` is now discarded rather than sanitised: an unusable key is exactly the no-session case, and the TTL path is the right fallback for it. Three fixtures pin it (one WARN, nothing written outside the warn dir, and the marker is the plain session-less name); the negative control against the unsanitised lib gives 2 WARNs, so they have teeth.

### Downstream migration

Rolled up into `v2.2.0` above (items 1, 3, 4 and 5 there are this half's); stated here in full.

1. **Re-copy the hooks INCLUDING `lib/`**: `cp -r user-level-reference/hooks/. ~/.claude/hooks/`. The new `hooks/lib/json.sh` is required — `git-cmd.sh` refuses to run without it (`BLOCKED: … hooks/lib/json.sh missing`), by design: a missing reader must not silently disarm the gates. In a consumer project `/sync-template` picks up `hooks/**` including `hooks/lib/`.
2. **Check your PATH.** If the box has none of `node`, `python3`, `jq`, the git gates now block instead of waving everything through. Install one — `jq` is the smallest, `node` unlocks the six node-only hooks.
3. **User-level `settings.json` deny list changed**: replace `Read(.env*)` with the six enumerated names, or `.env.example` stays unreadable.
4. **Optional**: add `- **Protected branches**: <names>` to `PROJECT_CONTEXT.md` if your trunk is not `main`/`master`. Omitting it keeps the old behaviour exactly.

12 hook scripts (2 lib files), 8 skills; 212 → 230 consistency assertions and 204 → 264 hook fixtures. The node-only, python3-only and jq-only cases SKIP where that interpreter is absent (the suite prints a `skipped: N` tally, counted per assertion), so the fixture total is host-dependent: 264 is the count with all three present.

## v2.1.5 — 2026-08-29

**Two consumers hit the same wall from opposite sides: the gate artifact never matched what agents actually commit, and the delegation guard denied the PO's own sync commit.** Credit: Yutraffic-Challenge (PR #223, commits e59e6fd vs 567f0d1) and panoscribe (PR #123).

**1. `hooks/run-gate.sh` keys the artifact on the WORKING TREE.** The PreToolUse hook fires *before* a chained `git add … && git commit` stages anything, so v2.1.3's index tree was the PARENT tree, and v2.1.3-round-2's `git diff --quiet` guard recorded no tree at all whenever the working tree was dirty — which is the ordinary agent shape. The artifact therefore matched nothing and the single-run merge path never fired in practice. The guard is replaced with a temp-index hash: a copy of the real index is `add -A`'d under `GIT_INDEX_FILE` and `write-tree`'d, so `tree` is always recorded, the real index is never touched, and `.gitignore` is respected (`.gate/` and build output stay out of the hash). Consequently `git add -A && git commit`, `git commit -a`, and separate add/commit calls all yield `HEAD^{tree} == tree`. A PARTIAL-add commit mismatches **by design** — the committed tree is not what was gated, so `gate-before-merge.sh` correctly demands a fresh run. `gate-before-merge.sh` itself is unchanged apart from its header, which now states the sha-OR-tree acceptance and what `tree` means as of v2.1.5.

**Caveat, stated in the hook header too:** the hash is taken *before* the gate command runs — deliberately, so a failing gate cannot bless its own mutations. A gate that MUTATES the tree therefore makes the following commit mismatch anyway: a formatter inside the gate rewriting tracked files, or gate-generated output that is untracked and not gitignored (coverage reports, `pytest-of-*`, build logs). `add -A` on the temp index writes blobs for every unignored untracked file on every run, so such output lands in the *next* run's hash and never in this one's. The fix is on the project side: gitignore everything the gate produces, and run the formatter before the gate rather than inside it. Mirrored byte-identical to `user-level-reference/hooks/run-gate.sh`. The toolkit's own `.gitignore` gained `/.gate/`, which the tree key makes load-bearing (every `templates/*/gitignore` already had it).

**2. `hooks/enforce-delegation.sh` exempts git/gh segments.** The Bash deny matched the whole command STRING, so `git add hooks/run-gate.sh` was denied by the `hooks/run-gate.sh` pattern and a commit message naming a test runner could trip the runner patterns — blocking the very sync commit the `sync-template` skill prescribes. The command is now split on `&&`, `||`, `;`, `&`, `|`, and newline; each segment is stripped of a leading `cd X` and of `VAR=value` assignments; a segment whose first token is `git` or `gh` PASSES (git/GitHub I/O is the PO's documented role, per `AGENT_TEAM.md`); every other segment keeps the existing deny logic verbatim. `git add x && bash hooks/run-gate.sh` still denies on its second segment, and the `VAR=value` strip closes a pre-existing hole (`CI=1 pytest` used to pass). Project-only hook — there is deliberately no `user-level-reference` copy.

**3. `sync-template` skill.** Step 9 now spells out the full sync-commit sequence under v2.1.3+ hooks: `git add -- <paths>` → `git commit` (with `**Test**` present this runs tests only and writes no artifact) → delegate ONE `bash hooks/run-gate.sh` run to `ops` **after** the commit → `git push -u` → `gh pr create` → `gh pr merge --squash --delete-branch` → `git fetch -p`. Gating before the commit yields "artifact stale" at merge time unless the tree is identical. Steps 3 and 8 gained a **positive control** for gate liveness — a temp script piping a `git push origin main` payload into `hooks/no-push-main.sh`, run via `bash <path>`, expecting exit 2 + `BLOCKED`; exit 0 means the gates are inert, with the recovery note. (`Bash(true)` succeeding proves only that nothing blocked it; an inert layer passes that test too.) Step 9's context-mode check is now `grep -c '^# context-mode' CLAUDE.md` must be `0` — the template's own sentinel section contains the substring by design, so a substring grep false-positives on a clean file.

**4. `AGENT_TEAM.md` + the 11 coder contracts.** The merge protocol notes that CI fires on `pull_request` and push-to-main, so a bare branch push produces no run — open the PR first, then look up the run id; an empty workflow list right after `git push` is not a CI failure. The working-tree gate-key sentence is added to the merge protocol and to all 11 coder files' deliverable contract.

### Downstream migration

1. Re-copy `hooks/run-gate.sh`: `cp -r user-level-reference/hooks/. ~/.claude/hooks/` (the standard hooks re-copy). In a consumer project, `/sync-template` picks up both `hooks/run-gate.sh` and `hooks/enforce-delegation.sh` (project-only — it has no user-level mirror).
2. Re-copy the sync skill: `cp -r user-level-reference/skills/sync-template ~/.claude/skills/`.
3. **Gitignore `.gate/` and everything your gate generates**, or the commit tree will not match the gated tree. `add -A` on the temp index writes blobs for every unignored untracked file on every run, so an un-ignored `.gate/`, coverage report, `pytest-of-*` directory, or build log silently pushes the next run's hash off the tree you commit. Also move any formatter out of the gate command and run it beforehand — the hash is taken before the gate runs, so a gate that rewrites tracked files mismatches by construction.
4. Nothing else changed — no settings.json delta, no new files.

12 hook scripts, 8 skills; 212 consistency assertions (unchanged) and 184 → 204 hook fixtures.

## v2.1.4 — 2026-08-29

Follow-ups from penumbra's third sync report (cf15dcc → 4dfd894, otherwise clean) plus two deferred review minors. **Wording correction:** the v2.1.3 entry's "`pre-commit-test.sh` now prefers `run-gate.sh`" sentence read as if the second gate run were eliminated; it is not, in the common case — see the amendment inline above. **Sync skill:** the step 3 smoke-test paragraph now warns that a hook probe must live in a script file run via `bash <path>`, never inline — a compound command that merely mentions a guarded git command (e.g. `git push origin main`) trips the gate it is trying to test, and the result is then uninterpretable. Step 9's commit guidance drops `git add -A excluding CLAUDE.local.md` for staging exactly the sync's touched files (the step-7 `applied_files` results plus any step-6 `git rm` deletions) via `git add -- <paths>` — `-A` sweeps up untracked run artifacts that were never part of the sync. **Retro ledger:** `hooks/retro-ledger.sh` (+ `user-level-reference/hooks/retro-ledger.sh` mirror, newly added) now tallies a `hooks/agent-budget-warn.sh` block separately as `budget=<n>` instead of folding it into `blocks=[...]` — a budget ceiling is a liveness control tripping as designed, not a failure needing investigation. A resumed subagent keeps its prior tool-call counter, so a budget block soon after a resume may just reflect the PO's own choice to keep going. `hooks/retro-brief.sh` is unchanged — it prints ledger lines verbatim. **Two deferred review minors:** `hooks/pre-commit-test.sh`'s placeholder-`{{...}}` guard at the tail of the script was dead code (both `TEST_CMD` and `GATE_CMD_RAW` are already stripped of a `{{...}}` placeholder at extraction, and an empty `TEST_CMD` exits earlier) — removed, with a one-line comment explaining why; and `scripts/verify-template-consistency.sh` check 13's hook-name extraction regex widened from `[a-z-]*` to `[A-Za-z0-9_-]*` (check 24's census does not share this class, so it is untouched). A new check 26 asserts that all six `templates/*/CLAUDE.md` carry the `context-mode` sentinel on the line immediately above `PROJECT-CUSTOM:BEGIN`. 210 → 212 consistency assertions, 182 → 184 hook fixtures.

### Downstream migration

1. Re-copy the sync skill: `cp -r user-level-reference/skills/sync-template ~/.claude/skills/` — the corrected smoke-test and step-9 staging guidance only helps on the next sync.
2. Re-copy `hooks/retro-ledger.sh`: `cp -r user-level-reference/hooks/. ~/.claude/hooks/` (the standard hooks re-copy step) picks up both the `budget=<n>` field and the newly-added user-level mirror.
3. Nothing else changed — no new files, no settings.json delta, no agent-file delta.

## v2.1.3 — 2026-08-29

**A fifth consumer's report (penumbra) caught stale text the v2.0 native-git move left behind, and a sixth (panoscribe) caught two ways the sync's own final step could silently corrupt or block itself.** The architect agent's `Rules` section still instructed itself to "Use MCP GitHub tools for issue comments" and "Use MCP git tools for git operations" — tools it does not carry in its `tools:` frontmatter and that no longer exist in this repo's MCP surface. `AGENT_TEAM.md` already documents the real contract ("Git runs through the git/gh CLI"; "agents without Bash return work; the PO commits"), so the architect's own rules contradicted the team doc it is supposed to follow. Both stale lines are replaced with one bullet: "No git or GitHub tools — return your deliverable (ADR/doc/plan text) to the PO, who commits it with the git CLI." Applied to `templates/*/.claude/agents/architect.md` (all six variants) and `user-level-reference/agents/architect.md`.

**Correction (fix round 1):** `architect.md` is NOT byte-identical across variants — dotnet, dotnet-maui, and rust-tauri each carry a real per-variant "Architecture Knowledge" section (Clean Architecture layers, Tauri IPC boundary, etc.), and the first pass's `cp` from `templates/general/` silently deleted them. Worse, java and python had been seeded from the dotnet file at some earlier point and carried a wrong "You are a senior software architect with .NET conventions awareness" line plus a Clean-Architecture-via-Microsoft.Extensions.DependencyInjection knowledge section that named the wrong stack entirely. All six variant files are now restored from `cf15dcc` (pre-fix) with only the two-bullet → one-bullet edit applied on top; java and python additionally got their `.NET conventions awareness` line and knowledge section rewritten to their own stack (Spring Boot layered architecture for java: Controller → Service → Repository; Route/View → Service → Repository/ORM for python). There is no byte-identity assertion for `architect.md` in `verify-template-consistency.sh` — only `AGENT_TEAM.md`, `settings.json`, and `ops.md` carry that check — so this was a content-review gap, not a broken invariant.

Separately, panoscribe's sync hit two failures at the commit step itself. First, delegating the final commit to a worktree-isolated agent (`coder`, `*-coder`, `tester`, `test-writer` all set `isolation: worktree`) creates that worktree from `main`, whose `hooks/` predate the sync it's supposed to commit, while the session's hot-reloaded `settings.json` already fires the *new* gates — every Bash call in that worktree then blocks, even `ls`. Second, the context-mode plugin re-appends its `# context-mode — MANDATORY routing rules` block to `CLAUDE.md` after `PROJECT-CUSTOM:END` on every session start, so a `CLAUDE.md` the sync cleaned earlier in the session is dirty again by commit time. `user-level-reference/skills/sync-template/SKILL.md` gained step 9 ("Commit the Sync"): the PO commits the synced tree directly from the main thread (never a worktree-isolated agent), and checks `git diff CLAUDE.md` for a re-appended context-mode block before staging. Panoscribe also flagged a stale piece of migration advice: the v2.1.1 CHANGELOG entry told consumers to restart the session before any git operation because the gates were inert until then, but v2.1.2 §1 made hooks hot-reload immediately — the two entries contradicted each other. The v2.1.1 entry is amended in place to note the supersession.

Yutraffic-Challenge re-synced to confirm v2.1.1/v2.1.2 hold (apply order, hot-reloaded `${CLAUDE_PROJECT_DIR:-.}` paths, region markers, a clean manifest drop) and flagged a latency gap: `hooks/pre-commit-test.sh` re-derives and re-evals the Test/Gate command from `PROJECT_CONTEXT.md` on every commit, duplicating work `hooks/run-gate.sh` already does — and a green commit gate leaves nothing behind for `gate-before-merge.sh` to check at merge time, forcing a second ~2-minute gate run there. `pre-commit-test.sh` now prefers `run-gate.sh` over evaluating the Gate command itself when it sits alongside the hook, **when there is no `**Test**` field** (see the precedence correction below). **This does not eliminate the second gate run in the common case.** Five of the six templates ship a `**Test**` field, and when it is present `pre-commit-test.sh` runs that command only and writes no `.gate/last-pass.json` artifact — `gate-before-merge.sh` still needs its own `bash hooks/run-gate.sh` before the first merge of a branch. What the tree-keyed artifact (fix round 1, below) actually buys: run `run-gate.sh` once before that first merge, and its recorded tree hash spares a re-run on a later tree-identical commit on the same branch (an amend-message, a docs-only re-commit) — and, separately, lets a Gate-only repo's own commit-time `run-gate.sh` invocation count toward the merge gate instead of running twice.

### Fix round 1 (same-day review)

A review of the first pass found two Critical issues plus the architect.md content-loss regression corrected above. All fixed on the same branch before merge:

- **Placeholder Gate guard.** A still-unfilled `**Gate**: {{GATE_COMMAND}}` could route straight into `run-gate.sh` (which itself no-ops on a placeholder and returns 0) producing a false green with nothing ever run. `hooks/pre-commit-test.sh` now strips a placeholder Gate command to empty before deciding whether to invoke `run-gate.sh` or fall through to the WARN ("nothing to run") path — matching the placeholder guard that already existed for a directly-eval'd `**Test**`/legacy-Gate command.
- **Precedence ruling.** `**Test**` wins when present — the cheap commit path is unchanged for repos that declare a lightweight Test command. `run-gate.sh` is consulted ONLY when there is no Test field and a real (non-placeholder) Gate line exists. A repo that wants the full gate at commit time removes its Test line. (This reverses the first pass's "Gate wins when both present," which the review correctly flagged as an undocumented behavior change nobody asked for.)
- **Tree-keyed gate artifact (Critical 2, and closes penumbra's earlier #2c report).** `hooks/run-gate.sh` now writes both `sha` (HEAD) and `tree` (`git write-tree`, the INDEX tree) into `.gate/last-pass.json`. At PreToolUse commit time — `pre-commit-test.sh` invoking `run-gate.sh` before the `git commit` actually runs — the artifact's `sha` is still the PARENT commit, but its `tree` is exactly the tree the new commit is about to get. `hooks/gate-before-merge.sh` now accepts the artifact when EITHER the sha matches HEAD OR the tree matches `HEAD^{tree}`, still within the 60-minute freshness window. Accepted miss, documented inline: `git commit -a` or an extra `git add` after the gate ran stages more than the snapshot that was hashed, producing a tree mismatch too — the merge gate then falls back to requiring a fresh run, same as before this fix. A full chain fixture (stage → pre-commit-test.sh allows → real `git commit` → `gate-before-merge.sh` accepts; and the negative: a further commit → stale/blocked) is now in `scripts/test-hooks.sh`.
- **Recursion guard.** A `**Gate**` command that itself invokes `bash hooks/run-gate.sh` (copy/paste mistake, or a gate that shells out to a wrapper that shells out here) would recurse until the process/fd limit killed it. `run-gate.sh` exports `RUN_GATE_ACTIVE=1` before running the gate command and refuses to proceed (`BLOCKED: **Gate** must not invoke run-gate.sh itself`, exit 2) if it finds that variable already set on entry.
- **`scripts/verify-user-level-drift.sh`** now `cd`s to the repo root first (works from any cwd) and compares `hooks/**`, `skills/**`, and `agents/**` against `~/.claude`, not just `CLAUDE.md`; it ends with `N files checked, M in sync, K drift` and exits 1 only when `K > 0`.
- **Sync skill clarifications, all from consumer reports:** the skill is `disable-model-invocation: true`, so "run `/sync-template`" in a migration note means the human types it — a PO session or a scheduled routine cannot invoke it; a harmless `Bash(true)` runs right after the `settings.json` write as a smoke test, and a block there means the recovery note applies; `git rm`/`git add`/`git commit` during a sync are the PO's documented git-I/O role per `AGENT_TEAM.md`, not hands-on coding.
- **`templates/*/CLAUDE.md` context-mode sentinel — corrected placement (fix round 2).** The first pass put the literal substring `context-mode` on the inner placeholder comment INSIDE the PROJECT-CUSTOM region. That does not work: the sync server's region split keeps the whole BEGIN..END block from the project side once a project has customized it (BEGIN line included), so the sentinel would never reach an already-synced consumer — only a brand-new project. It is now a template-owned line immediately ABOVE `PROJECT-CUSTOM:BEGIN`: `<!-- Project-specific rules and plugin routing blocks (context-mode, …) belong inside the PROJECT-CUSTOM region below -->`. The BEGIN/END marker lines are byte-for-byte unchanged (the consistency check's `PROJECT-CUSTOM:BEGIN` prefix grep and `tail -n 1` END check both still pass), and the inner placeholder comment reverts to its original text since it no longer needs to carry the sentinel — credit penumbra.
- 173 hook fixtures (up from 165), 210 consistency assertions.

### Fix round 2 (re-review)

- **Placeholder `**Test**` + real `**Gate**` was still a silent false green.** dotnet and dotnet-maui ship `PROJECT_CONTEXT.md` with exactly this shape (`**Test**: {{TEST_COMMAND}}` alongside a real `**Gate**:`) — round 1's placeholder guard only covered the Gate side. `hooks/pre-commit-test.sh` now strips a `{{...}}` `TEST_CMD` to `""` immediately after extraction, so precedence correctly falls through to the real Gate / `run-gate.sh`; if both fields are still placeholders, it falls all the way to the WARN path — never a silent exit 0.
- **`RUN_GATE` resolution was cwd-fragile.** `"$(dirname "$0")/run-gate.sh"` is a relative path when the harness invokes `bash hooks/pre-commit-test.sh`; it was not re-resolved until first USED, by which point the script had already `cd`'d into `REPO_PATH` — which `git -C <other-repo> commit` can point anywhere. The stale relative path would then resolve against the wrong repo: silently missing there (masking an intended `run-gate.sh` as the legacy eval path) or, worse, executing that other repo's own `hooks/run-gate.sh`. `RUN_GATE` is now absolutized (`$(cd "$(dirname "$0")" && pwd)/run-gate.sh`) at the top of the script, before any `cd`.
- **User-level `run-gate.sh` mirror.** The stale comment in `scripts/verify-template-consistency.sh` (check 21) claiming "most root hooks... deliberately do not [mirror]" is corrected — `run-gate.sh` IS mirrored as of the previous round, because the user-level `pre-commit-test.sh` shells into it. If a machine's `~/.claude/hooks/run-gate.sh` predates that (never migrated), the user-level `pre-commit-test.sh` now WARNs and falls back to eval'ing the Gate command directly instead of a silent no-op or a 127.
- **`run-gate.sh` tree recording is now conditional.** `git write-tree` hashes the INDEX; if the working tree has unstaged changes beyond it, a later `git commit -a` (or an extra `git add`) would fold those in too, producing a tree different from the one just hashed. `run-gate.sh` now only records `tree` when `git diff --quiet` confirms the working tree matches the index; otherwise `tree` is `""` and only the sha match applies at merge time. Documented in `run-gate.sh`'s header comment and in `user-level-reference/settings-reference.md`.
- **Test-path repos write no gate artifact at commit.** Five of the six templates ship a `**Test**` line (only dotnet-maui is Gate-only out of the box), so the single-run `pre-commit-test.sh` → `run-gate.sh` win from the previous round applies to Gate-only repos; a Test-path commit runs the lightweight Test command directly and leaves `.gate/last-pass.json` untouched — `gate-before-merge.sh` still needs a separate `bash hooks/run-gate.sh` before merging those. Fixture added asserting no artifact appears after a Test-path commit.
- Malformed bold fixed in the "Precedence ruling" bullet above (stray trailing `**` inside a backtick span).
- Root `CLAUDE.md`'s Gate/drift sentence now names the widened `hooks/**`/`skills/**`/`agents/**` comparison instead of just `CLAUDE.md`.

### Downstream migration

1. Type `/sync-template` yourself (the skill is `disable-model-invocation`; a PO session or a scheduled routine cannot invoke it) to pick up the edit to `.claude/agents/architect.md` as an AUTO_UPDATE, unless your project has locally edited that file — in which case it shows as CONFLICT and any project-specific customizations should live inside the file's PROJECT-CUSTOM region, not mixed into the template body.
2. User-level: re-copy `user-level-reference/agents/architect.md` to `~/.claude/agents/architect.md`.
3. Re-copy the sync skill: `cp -r user-level-reference/skills/sync-template ~/.claude/skills/` — the new commit step (main-thread only, context-mode block check) only helps on the next sync.
4. If the CHANGELOG describes skill behaviour you don't see, re-read `SKILL.md` from disk — the skill text is injected at invocation from whatever is on disk at that instant.
5. Re-run `bash scripts/verify-user-level-drift.sh` from anywhere in the repo (it now `cd`s to root itself) to see the widened `hooks/`/`skills/`/`agents/` comparison against `~/.claude/`. If it reports `run-gate.sh` missing at user level, `cp -r user-level-reference/hooks/. ~/.claude/hooks/` (the standard hooks re-copy step from earlier releases) already covers it — no separate step needed, just re-run it.
6. `CLAUDE.md`'s new sentinel line arrives with the next `CLAUDE.md` sync as ordinary template text — accept it. It lives immediately ABOVE the `PROJECT-CUSTOM:BEGIN` marker, a template-owned line the sync server keeps; it does not touch the marker lines or the region your custom content lives between.

## v2.1.2 — 2026-08-29

**A fourth consumer synced and hit three failures that all trace to the same blind spot: the sync knows *what* to write but not *when*, and the hooks it writes assume a cwd nobody guarantees.** Built from the **Motorsport-Manager-AI-Agent** report (dotnet variant, `59ec37c` → `5c64a9b`). As with v2.1.1, nothing here is a feature.

### 1. The sync had no apply order, and `settings.json` takes effect immediately

Hooks hot-reload: the moment `.claude/settings.json` lands on disk, the running session is using it. Applying it before the v2 hook scripts therefore wired the **new** `Bash|PowerShell` matcher to the **old** `gate-before-merge.sh`, which could not parse a command payload it had never seen — so it exited non-zero on everything. The consumer spent the rest of that session fail-closed on `ls`.

`user-level-reference/skills/sync-template/SKILL.md` step 3 now carries a numbered apply order — `hooks/lib/**`, then `hooks/*.sh`, then `.claude/agents/*`, `.claude/rules/*`, `.claude/settings.json`, everything else — with the reason stated inline, and the note that the same order binds the CONFLICT (step 4) and new-file (step 5) paths. Step 6's `TEMPLATE_DELETED` branch gained the matching constraint: a template-removed hook is deleted only *after* the new `settings.json` is applied **and** the 6b reference grep re-run against it shows the hook unreferenced — deleting it while the in-memory settings still name it turns every matching call into a 127 fail-close. And there is now a recovery note for the state the consumer was actually in: if every Bash call is blocked mid-sync, apply `hooks/lib/git-cmd.sh` and the three gates through `template_apply_file` (which needs no shell) — do **not** restart first, the half-applied state persists on disk.

### 2. Hook commands resolved against the shell's cwd

`bash hooks/x.sh` is relative. A `cd` inside any earlier Bash call persists for the session, so from that point on every hook exited 127 and the 127-wrapper announced `HOOK SCRIPT MISSING` — for a file sitting right where it belongs — and advised a full re-sync that would not have helped.

Command hooks are given `CLAUDE_PROJECT_DIR`, and `"$CLAUDE_PROJECT_DIR"/path/script.sh` is the documented placeholder form. Every hook `command:` in all six `templates/*/.claude/settings.json` and in the 11 coder-agent frontmatter blocks now reads `bash "${CLAUDE_PROJECT_DIR:-.}/hooks/<name>.sh"` — written with the `:-.` default so a host that does not export the variable degrades to the old cwd-relative behaviour instead of hard-blocking every tool call on a 127. The 127 wrapper stays (it is the only thing that turns a fail-open into a fail-close) but its message now names the absolute form and says "check that `hooks/` exists at the project root" instead of recommending `/sync-template`. Verified in Git Bash from an unrelated cwd with both a backslash and a forward-slash `CLAUDE_PROJECT_DIR`: `rc=0` either way, where the relative form is a 127.

`scripts/verify-template-consistency.sh` gained check 24, which fails if any hook `command:` still uses the cwd-relative form and fails if none uses the `${CLAUDE_PROJECT_DIR:-.}` form (so a broken extraction cannot pass vacuously). The check-13 hook-ref extraction was re-anchored on the `command:` line and now accepts both forms — that also keeps the `Bash(bash hooks/run-gate.sh*)` **permissions** pattern, which is a prompt rule and not a hook, correctly out of the set. Skill step 6b matches both forms for the same reason.

### 3. `accept-template` deleted hard-won lines from agent definitions

Only `CLAUDE.md` carried `PROJECT-CUSTOM` markers, so a mature downstream's accumulated agent instructions had nowhere safe to live. The server's region split is file-agnostic — shipping the markers *is* the whole fix. All 59 files under `templates/*/.claude/agents/*.md` (including `Explore.md`) and all six `AGENT_TEAM.md` now end with the same marker pair `CLAUDE.md` uses. New check 25 asserts every one of those 65 files ends with it. The skill notes that these files now merge like `CLAUDE.md`, that existing custom lines must be moved into the region once, and — closing a gap the markers would otherwise open — that "empty region" in the accept-template disqualifier means *no content beyond the shipped placeholder comment*, so the safety net keeps firing.

User-level files (`user-level-reference/agents/*.md`) are deliberately **not** marked: nothing syncs them. No check compares template and user-level agents byte-for-byte, so nothing needed adjusting there.

### Downstream migration

1. **Re-copy the sync skill**: `cp -r user-level-reference/skills/sync-template ~/.claude/skills/` — the apply order and the deletion ordering live there, and they only help before the next sync starts.
2. **Re-sync each consumer project** to pick up the `PROJECT-CUSTOM` regions and the `$CLAUDE_PROJECT_DIR` hook paths. `settings.json` and the agent files will both show as CONFLICT in a project that edited them; resolve with the region splice rather than accept-template.
3. **Move existing custom agent lines into the region.** On the first sync that brings the markers in, anything a project added to `.claude/agents/*.md` or `AGENT_TEAM.md` is still *above* the BEGIN marker, i.e. still template territory. Cut it into the region once; after that it survives.
4. **If your `settings.json` is locally modified** and you keep it: replace each `bash hooks/<name>.sh` in a `"command"` value with `bash "${CLAUDE_PROJECT_DIR:-.}/hooks/<name>.sh"` by hand. Leave the `Bash(bash hooks/run-gate.sh*)` entry in `permissions.allow` alone — it is a prompt pattern, not a hook.

## v2.1.1 — 2026-08-29

**Three consumers synced v2.0 → v2.1 and all three found the same shape of bug: a mechanism that reported success while doing nothing.** This is a patch release built entirely from their reports — **panoscribe** (python variant, `59ec37c` → `d7251b9`), **penumbra** (python, → `d7251b9`, write-up in that repo at `docs/reviews/2026-08-29-sync-template-feedback.md`), and **Yutraffic-Challenge** (rust-tauri, [PR #221](https://github.com/dagonet/Yutraffic-Challenge/pull/221)). Nothing here is a new feature; every change closes a path where enforcement was silently off.

### The three HIGH items

**1. The git gates could run with everything disabled, and said nothing.** Two independent paths, both ending in `exit 0`. (a) `hooks/lib/git-cmd.sh` was never materialised — the sync's hook-verification step greps for `bash hooks/<name>.sh` and never saw the *sourced* lib. Bash returns non-zero from a failed `.` but keeps going, so every `gc_*` helper was undefined, `GC_CMD` stayed empty, and `[ -n "$GC_CMD" ] || exit 0` waved through every push, commit and merge. (b) The sync rewrites the three gate scripts to their v2 (command-parsing) form while the *running* session still holds the pre-v2 `settings.json`, which invokes them on `mcp__git-tools__git_push` / `git_commit`. Those payloads carry no `tool_input.command`, so the v2 gates again found nothing and allowed everything — for the rest of that session.

Both now **fail closed**. Each gate checks its lib exists before sourcing it and exits 2 with `run /sync-template step 6b`; `no-push-main.sh` and `pre-commit-test.sh` exit 2 on a `mcp__git-tools__git_(push|commit)` tool name with `settings.json predates this hook (MCP matcher) — restart the session after /sync-template`. `gate-before-merge.sh` keeps its existing MCP branch (the GitHub merge tools are gated unconditionally); `mcp__git-tools__git_merge` never existed in any shipped matcher, so nothing was added for it. The `sync-template` skill's final report now leads with the restart warning.

**2. The native-git move left an MCP bypass open.** v2.0 dropped the `mcp__git-tools__git_commit|git_push` PreToolUse matchers because git runs through the CLI now. But `git-tools` is registered at **user** level (`~/.claude.json`), so it stays reachable in every project, and under `"defaultMode": "auto"` an `mcp__git-tools__git_push` to `main` ran with no hook on it at all. Seven write ops — `git_push`, `git_commit`, `git_revert`, `git_merge`, `git_rebase`, `git_reset`, `git_push_tags` — are now in `permissions.deny` in all six variants and in `user-level-reference/settings.json`; `mcp__git-tools__*` stays in `allow` for the read ops. Five of the seven (`git_push`, `git_commit`, `git_revert`, `git_rebase`, `git_reset`) exist in today's server — `git_revert` creates a commit and bypassed `pre-commit-test.sh` exactly as `git_commit` did. `git_merge` and `git_push_tags` are denied pre-emptively and are harmless no-ops.

**3. A project's own agents lost their hook wiring on every sync.** Both `SubagentStop` matchers enumerated the template's coder names, so a project that added `cpp-coder` had `^(coder|code-reviewer|tester|architect)$` written back over `^(coder|cpp-coder|…)$` with no warning — the agent files survived, the wiring did not. The matchers now own the *shape*: `^([a-z0-9]+-)?coder$|^code-reviewer$|^tester$|^architect$`. `hooks/require-skills-block.sh` binds `coder|*-coder` for the same reason, and the `AGENT_TEAM.md` binding-table row says so.

### Also

- `hooks/pre-commit-test.sh` falls back to **Gate** when `PROJECT_CONTEXT.md` declares no **Test** command (projects that gate rather than test made it a silent no-op), and prints `WARN: pre-commit-test: no Test/Gate command in PROJECT_CONTEXT.md — nothing verified` when it has neither. A silent pass was indistinguishable from a green run. **Latency note:** a Gate-only project now runs its whole gate — build, tests, format, lint — on every `git commit`, which is slower than the test run this hook used to imply. Add a `**Test**:` line to `PROJECT_CONTEXT.md` to get the cheap path back; the escape hatch (`.claude/git-guard-off`) still works. The block message also names the command that failed and carries the last 20 lines of its output, instead of "Tests failed" with the output discarded.
- `user-level-reference/skills/sync-template/SKILL.md` — six changes, all "clean" outcomes that were not: model-bump surfacing fires on `CLAUDE.local.md`, on a `settings.json` hook-list delta, and on any deleted `hooks/` file; a `has_conflicts: false` merge must be diffed for dropped lines and `bash -n`'d before it is applied (a three-way merge dropped the `LOG_FILE=` assignment from `hooks/read-size-gate.sh` in one repo and the closing `];` of an embedded JS array in `hooks/enforce-delegation.sh` in another, both reporting clean); accept-template is refused when the `PROJECT-CUSTOM` region is empty with project headings outside it, or when a `settings.json` matcher names agents the template version does not; step 6b collects sourced libs as well as `bash hooks/` entries; `TEMPLATE_DELETED` becomes an explicit ask with referenced/unreferenced evidence and a `git rm`, replacing the blanket "NEVER delete" (which still holds for project-owned files) and cross-referencing `~/.claude/hooks/`; the report carries a `verify-user-level-drift.sh` line. Plus: read the toolkit tree with Read/Grep, never the context-mode sandbox — `git -C` fails silently on its `/tmp` paths and `grep -c` returns 0.
- `templates/rust-tauri/.claude/rules/frontend.md` is framework-agnostic. It loads on every `src/**/*.ts` touch and was naming SolidJS and `vi.mock("../lib/tauri-api")` at projects using neither.

**Server-side, tracked separately in `mcp-dev-servers`:** the three-way merge dropping lines while reporting `has_conflicts: false`; `compute_status` omitting root-tracked `hooks/**` from `new_template_files`; the `AUTO_UPDATE`-hides-local-edits flag; stale placeholders; `LOCAL_MISSING` status for a gitignored absent file; and `get_diff` returning 91 KB for a 300-line file.

### By the numbers

| | v2.1 | v2.1.1 |
|---|---|---|
| consistency assertions | 172 | **205** |
| hook fixtures | 131 | **160** |

### Downstream migration

1. **Re-copy the whole hook mirror — `lib/` included — and the sync skill to `~/.claude/`.** The user-level copies are what run in repos without a project `hooks/` directory, and the `lib/` subdirectory is now **mandatory**: the gates exit 2 without it. Copying only the three scripts would hard-block every `git commit` and `git push` in every such repo.
   ```bash
   mkdir -p ~/.claude/hooks/lib
   cp -r user-level-reference/hooks/.               ~/.claude/hooks/
   cp -r user-level-reference/skills/sync-template  ~/.claude/skills/
   ```
   Verify before you rely on it: `ls ~/.claude/hooks/lib/git-cmd.sh`. If a gate ever prints `BLOCKED: … lib/git-cmd.sh missing`, this step was skipped or half-done.
2. **Add the `git-tools` deny entries** — `/sync-template` and accept `.claude/settings.json`, and copy the same seven `mcp__git-tools__*` deny lines into `~/.claude/settings.json`. If `git-tools` MCP is registered anywhere, **these deny entries are what keep the gates from being bypassable**. The alternative is to drop the server: `claude mcp remove git-tools -s user` — do it with the CLI, not by editing `~/.claude.json`, which Claude Code rewrites continuously (a Read→Edit round trip fails with "file has been modified since read").
3. **Restart the session after the sync, before any git push/merge/commit.** The rewritten gates are inert against the in-memory pre-sync `settings.json` until then. This is the one step that has no workaround. — superseded by v2.1.2 §1: hooks hot-reload, no restart is needed for the gates; agent definitions and skills still load per session, so restart before relying on updated agents/skills.
4. **Addendum to the v2.0 migration:** if a `# context-mode — MANDATORY routing rules` block keeps reappearing in your project `CLAUDE.md` below `PROJECT-CUSTOM:END`, nothing in this toolkit writes it — the **context-mode plugin** does, from its own `configs/claude-code/CLAUDE.md`, re-appended by its SessionStart auto-injection every session. Checked the plugin cache at `~/.claude/plugins/cache/context-mode/context-mode/1.0.162/`: **no opt-out env var or config toggle was found** in its README or its `hooks/*.mjs`. The only fix is to turn the plugin off — `claude plugin disable context-mode@context-mode`.

## v2.1 — 2026-08-29

**Two rules deleted, one judgement call added.** v2.0 was a measurement release; v2.1 is an alignment one. Boris Cherny, June 2026: *"I don't use plan mode anymore… starting with 4.6, and definitely with 4.7, it just doesn't need it."* The toolkit's plan gate encoded the opposite assumption, and so did a pinned session `effortLevel` — Anthropic's model-config docs now call `xhigh` *"the new default reasoning level"* for Opus 4.7 and later, which made a pinned `medium` a cap rather than a setting. Both are gone. What arrives in their place is not a third mechanism but a phrase: when a task is too big for one pass, the PO says **"use a workflow"** and Claude scripts its own fan-out. Detail per part is in the `v2.1-prN` entries below; this entry consolidates the migration.

### What changed

**PR7 — the plan gate is gone** ([#58](https://github.com/dagonet/claude-code-toolkit/pull/58), `6c2e64f`). `hooks/tier-before-coder.sh` refused a coder spawn unless a file in `docs/plans/` carried `Tier: T[1-4]` and challenge evidence — which made the plan file a password rather than a document. Deleted, not loosened. **Task Brief Upfront** replaces it as prose: every spawn prompt states goal, constraints, acceptance criteria, files in scope, and what "done" means. An agent that has to go looking for one of the five is under-briefed — a prompt defect, not an agent failure. Plan files stay useful and become optional. Verify: 174 → 172 assertions.

**PR8 — effort defaults to the model; the orchestrator model is a written choice** ([#59](https://github.com/dagonet/claude-code-toolkit/pull/59), `be13797`). `effortLevel` is removed from `user-level-reference/settings.json` — **unset means the model's default**. Effort is raised only where judgement happens: `architect` and `code-reviewer` go `high` → **`xhigh`**; coders and testers stay `medium`; `Explore` and `doc-generator` stay `low`. Alongside it, a documented model policy — **`/model fable` for T3/T4 sessions, Opus for T1/T2** — on the strength of Cherny on Fable 5 (*"the best model I have used for coding, by a wide margin… higher trust & autonomy"*) balanced against roughly 2× Opus price. Guidance, not a mechanism: the user picks with `/model`.

**PR9 — "use a workflow", a nightly routine, and the promised deletions.** Cherny and Cat Wu on dynamic workflows (May 28 + Jun 9 2026): the trigger phrase is exactly **"use a workflow"**, the orchestrator fans out implementer → two verifiers → fixer per task, and you *"default to auto mode so Claude isn't stopping for permissions"*. It is for **one task too big for a single pass** — a multi-module migration, a sweep across many files, competing hypotheses — and explicitly not for sequential work or several tasks on the same file, both of which break the independence a wave assumes. The merge gate is untouched: a workflow's branch rebases and gates like any other. Routines are the other half of the same distinction — *recurring maintenance*, where a workflow is one complex task — so this PR also ships `user-level-reference/routines/toolkit-nightly-check.md`, a **cloud** routine prompt (created with `/schedule` or at claude.ai/code/routines) that clones this repo daily, runs both verify scripts plus a stale-reference grep and a `VERSION`-vs-tag check, stays **silent on success**, and otherwise keeps one rolling `nightly-check: <date>` issue open. A routine runs over a clone and cannot reach `~/.claude` or uncommitted files, so everything it cannot see went into a local counterpart instead: the new **`retro-review` skill** reads the per-project retro ledger, runs `verify-user-level-drift.sh`, and lists sibling checkouts behind this repo's `VERSION`. Both are read-only; neither pushes.

**Also in PR9:** the two v2.0 no-op stubs are deleted as announced (below), and four review minors carried from PR7/PR8 are fixed — the appendix plan template's `Tier:`/`Team:` lines are annotated as parsed by nothing, both Lean Dev Prompt templates now carry the five Task-Brief headings and a `## Required Skills` block, check 6's absence grep no longer passes vacuously on a missing file, and a new assertion pins every agent's `effort:` and `model:` to the documented value lists — the PR8 probe showed the CLI accepts `effort: banana` without a warning, so nothing else was catching a typo.

### By the numbers

| | v2.0 | v2.1 |
|---|---|---|
| `hooks/*.sh` | 15 (incl. 2 no-op stubs) | **12** |
| skills | 7 | **8** |
| routines | 0 | **1** |
| consistency assertions | 174 | **172** |
| hook fixtures | 133 | **131** |
| always-loaded on `general` | 25,814 B | **25,999 B** (−36.8% vs the 41,167 B baseline) |

The always-loaded surface grew by 185 B, and that is deliberate: the *Pick the session model* bootstrap step and the `use a workflow` line are both decisions taken before any file is open, which is where always-loaded text earns its cost. No cut was invented elsewhere to keep the −37% headline round. Every figure here is `wc -c` / a counted script run on this commit, not carried forward.

### Downstream migration

1. **Run `/sync-template`** and accept `AGENT_TEAM.md`, `CLAUDE.md`, and `.claude/settings.json`. The root-tracked `hooks/tier-before-coder.sh`, `hooks/block-bash-vcs.sh`, and `hooks/require-teammate-report.sh` show up as template **deletions** — accept those too.
2. **User level, once per machine:**
   ```bash
   rm -f ~/.claude/hooks/tier-before-coder.sh \
         ~/.claude/hooks/block-bash-vcs.sh \
         ~/.claude/hooks/require-teammate-report.sh
   ```
   and delete any `settings.json` matcher group that still invokes one of them. Do the two together: those entries are 127-wrapped fail-closed, so an entry left behind after the script is gone blocks every call on its matcher — for the `Agent` matcher that means **every agent spawn**.
3. **Remove `"effortLevel"` from `~/.claude/settings.json`** to inherit the model's default. Keeping it breaks nothing; it just caps you below the model's own default.
4. **Re-copy the two agents and the new skill:**
   ```bash
   cp    user-level-reference/agents/architect.md      ~/.claude/agents/
   cp    user-level-reference/agents/code-reviewer.md  ~/.claude/agents/
   cp -r user-level-reference/skills/retro-review      ~/.claude/skills/
   ```
5. **Optional:** create the `toolkit-nightly-check` routine — `/schedule` from a toolkit checkout, or claude.ai/code/routines. Paste the prompt body from `user-level-reference/routines/toolkit-nightly-check.md` and give it GitHub issue write access. Nothing in the toolkit depends on it existing.
6. **Habit changes, not config:** `/model fable` at the start of a T3/T4 session, Opus otherwise; put the five-part task brief in every spawn prompt; say **"use a workflow"** when a task is too big for one pass.

Then start a new session — settings, skills, and agent definitions load per session.

### Removed

- `hooks/tier-before-coder.sh` (PR7) — the plan gate; superseded by the task brief in the spawn prompt.
- `hooks/block-bash-vcs.sh` and `hooks/require-teammate-report.sh` (PR9) — the two v2.0 no-op stubs, kept non-empty for exactly one release so a downstream `settings.json` still naming them would not fail closed on an exit 127. That release has shipped. Both were unregistered, so neither the hook-ref invariant nor the mirror check is affected.

### Known minor follow-ups

Carried from the v2.0 list plus this cycle's ledger, minus what was fixed since. **None are implemented in this release** — they are recorded so the omissions read as deliberate. Fixed here and therefore dropped from the carried list: `docs/architecture.md`'s Session Bootstrap step drift (PR8 fix round), `docs/workflow-audit.md`'s stale T1 row, and the four PR7/PR8 review minors described above.

*From v2.0 PR1:*

- `gc_protect_c_paths` regex also encodes non-git `-C "a b"` args (grep/diff) in the same segment — harmless, scope to `git … -C`.
- 12 processes per Bash call (3 node calls per gate × 3 gates) — consolidate `gc_read_stdin` into one `node -e`.
- unanchored commit match makes `grep "git commit"` run the full test suite — skip segments whose first token is echo/grep/rg/printf.
- drop unverified `_note_git_tools` key from `user-level-reference/.mcp.json.template`.

*From v2.0 PR2:*

- raw agent_type/agent_id interpolation into ledger row (strip `\r\n|`, slice 64).
- retro-ledger slurps whole transcript (`readFileSync`) — stream or size-cap.
- the mandate assertion compares mismatched sets (exclude coders consistently; include user-level agents).

*From v2.0 PR3:*

- read-size-gate offset advice off-by-one when offset absent (advise 501).
- bash-output-guard `mkdir -p` runs on every Bash call; no log pruning (`find -mtime +7 -delete`).

*From v2.0 PR4:*

- `## Working Preferences` heading now near-empty (rename/fold).
- duplicated formatter line inside python/java/csharp rules.
- further diet candidates — Compact Instructions (~1.6 KB) and Workflow TL;DR tier table (duplicated in AGENT_TEAM.md).
- dotnet/dotnet-maui CLAUDE.md have no `## Quick Start`.
- rust-tauri Quick Start uses literal commands because setup-project derives none for that variant — derive them (cargo build/test/fmt/clippy), then switch to placeholders.
- `tools/measure-context-bloat.py` needs `PYTHONIOENCODING=utf-8` on Windows.

*From v2.0 PR5:*

- `verify-user-level-drift.sh` red-by-design — add `--expect-drift`/WARN mode.
- "PR1 removed…" jargon in `skills/commit/SKILL.md:9`.
- `challenge` skill made explicit-only (`disable-model-invocation`) — was 2nd-most-used command; consider splitting guidance (auto) from architect spawn (explicit).

*New in v2.1:*

- `docs/architecture.md` §Session Bootstrap step 5 names MCP tools (`git_status`, `git_worktree_list`) where the templates name the CLI (`git status`) — cosmetic drift between two descriptions of the same step.
- Nothing asserts the `use a workflow` phrase or the routine/skill pair — they are prose and a prompt, and no hook reads either. A future verify check could at least pin that the phrase still appears in all six `AGENT_TEAM.md` copies.
- `toolkit-nightly-check.md` is a prompt body a human pastes into `/schedule`; there is no mechanism keeping the pasted routine in sync with the file after that.

## v2.1-pr8 — 2026-08-29

**Stop setting a session effort level; spend the effort where judgement happens.** Anthropic's model-config docs now describe `xhigh` as *"the new default reasoning level"* for Opus 4.7 and later, and the Claude 5 generation models decide per step how hard to think. A pinned `effortLevel: medium` at session level therefore capped the model below its own default on every turn, for no measured benefit. It is removed from `user-level-reference/settings.json` — **unset means the model's default**. Effort is now raised only where it pays: `architect` and `code-reviewer` move `high` → **`xhigh`**, coders and testers stay `medium`, `Explore` and `doc-generator` stay `low`.

**Orchestrator model is a per-session choice, and the choice is written down.** Boris Cherny, June 9 2026, on Fable 5: *"the best model I have used for coding, by a wide margin… higher trust & autonomy."* That advantage shows up on long, multi-file, architectural sessions — and Fable is roughly **2× Opus price**, so it is not the blanket default. The documented policy: **`/model fable` for T3/T4 sessions, Opus for T1/T2**. It is guidance, not a mechanism — the user picks with `/model`; nothing enforces it. The diagnostic rule is unchanged and now sits next to it: wrong despite full context → bigger model; skipped files or tests not run → raise effort.

**Probe note.** `effort: xhigh` was checked against a throwaway project agent before the change: `claude -p --agent` returned a normal response with no frontmatter warning, and `claude plugin validate` passed. Both, however, also accepted a deliberately invalid `effort: banana` — the CLI does **not** validate this field, so the probe proves nothing beyond "no crash". `xhigh` ships on the strength of the documented level list (`low` / `medium` / `high` / `xhigh`), not the probe.

**Files:** `user-level-reference/settings.json` (`effortLevel` removed); `user-level-reference/settings-reference.md` (mirrored JSON + the `alwaysThinkingEnabled`, *Model & Effort*, and `advisorModel` prose); `templates/*/.claude/agents/{architect,code-reviewer}.md` ×12 and `user-level-reference/agents/{architect,code-reviewer}.md` ×2 (`effort: xhigh`); `templates/*/AGENT_TEAM.md` ×6 (*Model & Effort Policy*, still byte-identical); `templates/*/CLAUDE.md` ×6 (Session Bootstrap gains a step 2, *Pick the session model* — it has to precede the work it governs, so it sits right after assuming the PO role, not after the spawn); `README.md`, `docs/architecture.md` (policy paragraph, and its §Session Bootstrap list resynced to the same 7 steps in the same order — it had drifted to 5), `user-level-reference/README.md`. `scripts/verify-template-consistency.sh` unchanged — **no assertion pinned an effort value**, so the total stays at **172**; `scripts/test-hooks.sh` unchanged (133 passed).

### Downstream migration

1. Remove `"effortLevel"` from `~/.claude/settings.json` to inherit the model's default — or keep it if you deliberately want a fixed level; nothing breaks either way.
2. Re-copy `agents/architect.md` and `agents/code-reviewer.md` from `user-level-reference/agents/` into `~/.claude/agents/` (only the `effort:` line changed).
3. Run `/sync-template` in template-consuming repos and accept `AGENT_TEAM.md`, `CLAUDE.md`, and the two agent files.
4. Habit change: `/model fable` at the start of a big (T3/T4) session, Opus otherwise. Fable costs about twice as much per token — the payoff is fewer steers over a longer session, not a cheaper one.

## v2.1-pr7 — 2026-08-29

**The plan gate is gone.** Boris Cherny, June 2026: *"I don't use plan mode anymore… starting with 4.6, and definitely with 4.7, it just doesn't need it."* The models the toolkit targets do not need a staged planning ritual — they need the whole task in the prompt. `hooks/tier-before-coder.sh` enforced the opposite: a coder spawn was refused unless a file in `docs/plans/` carried `Tier: T[1-4]` and challenge evidence, which made the plan file a password rather than a document. It is deleted, not loosened; a hardened version was on the roadmap (`docs/workflow-audit.md` W1, follow-up PR B) and that roadmap item is superseded.

What replaces it is prose, not another mechanism: **Task Brief Upfront** in `AGENT_TEAM.md`. Every spawn prompt states goal, constraints, acceptance criteria, files in scope, and what "done" means (tests + `bash hooks/run-gate.sh`). An agent that has to go looking for one of the five is under-briefed — a prompt defect, not an agent failure. Plan files in `docs/plans/` stay useful and become optional: write one when the work spans sessions or records a decision. `/challenge` stays as an optional skill for architectural work.

Unchanged on purpose: `hooks/require-skills-block.sh` (the `## Required Skills` spawn contract), `hooks/enforce-delegation.sh` (the PO never does hands-on work), the tier table as **size caps** for team composition, and the review/tester/merge-gate pipeline.

**Files:** deleted `hooks/tier-before-coder.sh` and `user-level-reference/hooks/tier-before-coder.sh`; the `Agent` → tier hook entry dropped from `templates/*/.claude/settings.json` ×6 and `user-level-reference/settings.json`; `templates/*/AGENT_TEAM.md` ×6 (Plan Challenge Protocol → Task Brief Upfront, architect lifecycle, sprint-planning flow, Rule 13); `templates/*/CLAUDE.md` ×6 (bootstrap step 6, TL;DR); `scripts/verify-template-consistency.sh` (check 6 inverted to assert the gate vocabulary is absent; check 1 removed as subsumed — **174 → 172 assertions**); `scripts/check-activation.sh`; `hooks/require-skills-block.sh` (stale comment); `README.md` (**15 → 14 hook scripts**, counts recomputed); `docs/architecture.md`, `docs/templates.md`, `docs/workflow-audit.md`, `docs/hook-enforcement-ideas.md`, `user-level-reference/{README,CLAUDE,settings-reference}.md`, `user-level-reference/skills/karpathy-guidelines/SKILL.md`. `scripts/test-hooks.sh` unchanged — the gate never had fixtures (133 passed, still 133).

### Downstream migration

1. Run `/sync-template` and **accept** the changes to `AGENT_TEAM.md`, `CLAUDE.md`, and `.claude/settings.json`. The root-tracked `hooks/tier-before-coder.sh` shows up as a template deletion — accept that too.
2. At user level: `rm ~/.claude/hooks/tier-before-coder.sh` and delete its `Agent` matcher entry from `~/.claude/settings.json`. Do them together — the entry is 127-wrapped fail-closed, so an entry left behind after the script is gone blocks **every** agent spawn.
3. No plan file is required before spawning coders any more. Put the task brief in the spawn prompt instead; keep writing plan files where they earn their keep.

## v2.0 — 2026-08-29

**Six weeks of transcripts, read instead of guessed at.** Every change below was proposed by a measurement, not by a preference: a hook that blocked 1,240 turns to buy nothing, a stall mode that only ever affected named teammates, 219 exploration spawns billed at Opus, ~400 calls to tools the calling agent did not have, 12 skills invoked 0 times. The direction is the same in all five parts — **let a mechanism enforce what prose used to repeat, and load the prose only when it is actionable.** Always-loaded config on `general`: **41,167 → 25,814 B (−37%)**, measured with `wc -c` on the shipped files rather than carried forward. Detail for each part is in the `v2.0-prN` entries below; this entry consolidates the migration.

### What changed

**PR1 — the git ban became a git gate** ([#52](https://github.com/dagonet/claude-code-toolkit/pull/52), `0da3f1d`). `hooks/block-bash-vcs.sh` blocked **1,240 turns in six weeks** and bought nothing: the three git gates keyed on `mcp__git-tools__*` tool names only because Bash git was banned in the first place, so the ban was load-bearing for its own workaround. Claude Code 2.1.250 PreToolUse hooks can read `tool_input.command` and deny with exit 2, so the gates now parse the command itself — a new shared parser `hooks/lib/git-cmd.sh` splits on `&&`/`||`/`;`/`|`, unwraps `bash -c` and `pwsh -Command`, and honours `git -C`. The CLI is allowed and *gated*: a red-gate commit, a push to main, and an ungated merge still stop. `scripts/test-hooks.sh` arrived with it — 46 stdin fixtures over throwaway git repos, including every must-**not**-block case. **`git-tools` MCP is optional from here on**, and work routed through it bypasses the gates.

**PR2 — agent teams retired; parallelism comes from the Agent tool** ([#53](https://github.com/dagonet/claude-code-toolkit/pull/53), `6b3b144`). Every "sub-agent stalled without returning" complaint in the window traced back to a *named teammate*; the **1,777 Agent-tool spawns** in the same window never stalled once. Agent teams are experimental and off by default, `TeamCreate`/`TeamDelete` no longer exist, and `team_name` is deprecated — so the toolkit stops depending on them. `AGENT_TEAM.md` lost its naming convention and gained a final-message contract; long tasks use `background: true`. What did **not** change: the PO still never does hands-on work, and `hooks/enforce-delegation.sh` is untouched. New in its place: a **retro ledger** (`retro-ledger.sh` on `SubagentStop`, `retro-brief.sh` on `SessionStart`) that records each failing subagent run to the project's auto-memory and replays the last ten at the next session start, so a broken `tools:` allowlist surfaces once instead of every session.

**PR3 — every agent declares what it costs** ([#54](https://github.com/dagonet/claude-code-toolkit/pull/54), `dd2cd8e`). The orchestrator ran on Opus, workers on `sonnet`, Haiku almost unused, and the *built-in* `Explore` inherited the session model — **219 exploration spawns at Opus prices**. In the same window **~400 tool calls hit tools the calling agent did not have** (`dotnet-tools`: 87 of 87 failed, advertised in the agent body and absent from its `tools:`) and **5,032 of 10,336 `Read` calls passed no `limit`**. So: `model:` + `effort:` on every agent, aliases only; a custom `Explore` pinned to haiku in all seven locations; `Skill` added to the 54 agents told to invoke skills (the `## Required Skills` block had been dead for coders); a tool-allowlist invariant asserted by the verify script. `read-size-gate.sh` stopped blocking and started **capping** — it rewrites an unbounded `Read` to `limit: 500` and names the next offset — and `bash-output-guard.sh` head/tail-truncates any Bash stream over 12,000 chars to a log file. Both native, both replacing a routing contract the model had to remember.

**PR4 — CLAUDE.md is facts; conventions are path-scoped** ([#55](https://github.com/dagonet/claude-code-toolkit/pull/55), `549453c`). A C# style rule was loading on every turn of every session, including the ones that never opened a `.cs` file. Seven `.claude/rules/*.md` files with a `paths:` frontmatter glob list now carry those conventions and load only when Claude touches a matching file, re-injected after compaction. Only `paths:`-scoped rules ship — an unconditional rule is always-loaded context wearing a `rules/` filename. A second round routed two more sections by **audience**: *Open Brain Context for Agents* duplicated `AGENT_TEAM.md` (on-demand, more detailed), and *Working Preferences* binds developer agents, not the PO, so its 11 bullets moved into the `karpathy-guidelines` skill that all 12 coders preload. `general` CLAUDE.md **13,892 → 10,362 B**; across all six, 94,467 → 64,837 B (−31%). The revised ≤ 9 KB target was **not** met and no further cut was invented to reach it.

**PR5 — commands became skills, and most of them stopped existing** ([#56](https://github.com/dagonet/claude-code-toolkit/pull/56), `6f72a06`). The toolkit's 12 skills were invoked **0 times** in the measured window and its 23 slash commands close to it; all 493 measured skill invocations went to `superpowers:*` and `karpathy-guidelines`. Anthropic has since made `.claude/commands/<n>.md` equivalent to `.claude/skills/<n>/SKILL.md`, so there is one artifact type to keep instead of two: **23 commands + 12 skills → 7 skills, no `commands/` directory**. `/build` and `/test` were already redundant with the `Gate:` mechanism; `/skill-eval` + `/skill-improve` were replaced by the official `skill-creator` plugin. The user-level `CLAUDE.md` lost its `# context-mode — MANDATORY routing rules` block (8,637 → 5,089 B, −41%): it mandated `ctx_batch_execute`, which **failed 28.6% of its calls**, and subagents made **164 calls to `ctx_*` tools they do not have** — the block was being inherited into prompts where it was pure hallucination bait.

**PR6 — this release.** `VERSION`, this roll-up, a docs sweep, and one item PR1–PR5 surfaced: `user-level-reference/hooks/` now **mirrors** the fail-closed hooks (`no-push-main.sh`, `tier-before-coder.sh`, `pre-commit-test.sh`, `gate-before-merge.sh`, `lib/git-cmd.sh`) byte-for-byte from the toolkit root, so the user-level install is one `cp -r` instead of a two-directory scavenger hunt. A new glob-derived assertion fails the build if any mirrored file drifts from its root original — a stale mirror would have enforced an older contract at user level than at project level, silently.

**This also repairs the user-level push gate.** The v2.0-pr5 copy step was `cp user-level-reference/hooks/*.sh` followed by `cp hooks/no-push-main.sh hooks/tier-before-coder.sh` — **neither glob recurses, and `lib/git-cmd.sh` was in neither source set**, so anyone who followed it installed a v2.0 `no-push-main.sh` that cannot load the parser it sources on its first line. The failure is quiet: the script file *exists*, so the wrapper's `127 → exit 2` fail-closed path never fires. If you already copied the hooks under the pr5 instructions, re-run step 4 below and confirm `~/.claude/hooks/lib/git-cmd.sh` is present.

### By the numbers

| | v1.5 | v2.0 |
|---|---|---|
| `hooks/*.sh` | 13 | **15** (incl. 2 no-op stubs) |
| agent definitions (6 variants + user-level) | 61 | **68** |
| skills | 12 | **7** |
| slash commands | 23 | **0** |
| `templates/general/CLAUDE.md` | 13,892 B | **10,362 B** |
| always-loaded on `general` | 41,167 B (baseline) | **25,814 B** (−37%) |
| consistency assertions | 131 | **174** |
| hook fixtures | 0 | **133** |

### Downstream migration

Five steps. Steps 1–3 are per project; step 4 is once per machine; step 5 is once per machine.

1. **Run `/sync-template` and accept the template version** of `CLAUDE.md`, `AGENT_TEAM.md`, `.claude/agents/*` (including the new `Explore.md`), `.claude/settings.json`, and the new `.claude/rules/*.md`. `CLAUDE.md` will report **CONFLICT** for any project with local edits — accept the template, then re-paste your customisations between the `PROJECT-CUSTOM:BEGIN/END` markers, which the sync server preserves verbatim. If your project already had language conventions pasted into `CLAUDE.md`, delete them there once the rules land, or the same text loads twice.
2. **Delete the plugin-installed `# context-mode — MANDATORY routing rules` block from every project `CLAUDE.md`** you own, including projects bootstrapped from an earlier toolkit version. The context-mode plugin is optional now; if you still run it, its own SessionStart hook supplies its guidance, and the native `Read` cap and Bash output guard do the same job without a contract the model has to remember.
3. **If your `settings.json` was locally modified**, `/sync-template` will not rewrite it. By hand: delete the whole `TeammateIdle` block and the `PreToolUse` matcher that invokes `block-bash-vcs.sh`, then add the four v2.0 entries — `PreToolUse` `"Bash|PowerShell"` running the three git gates in order, `PostToolUse` `"Bash|PowerShell"` → `bash hooks/bash-output-guard.sh`, `SubagentStop` → `bash hooks/retro-ledger.sh`, and `SessionStart` → `bash hooks/retro-brief.sh`. The last three go in **without** the 127 wrapper: they cannot block, so wrapping them would only invent a failure mode. Copy the shape from `templates/general/.claude/settings.json`.
4. **User level (`~/.claude/`), once per machine.**
   ```bash
   cp    user-level-reference/CLAUDE.md      ~/.claude/CLAUDE.md
   cp    user-level-reference/settings.json  ~/.claude/settings.json
   cp -r user-level-reference/skills/.       ~/.claude/skills/
   cp -r user-level-reference/agents/.       ~/.claude/agents/
   cp -r user-level-reference/hooks/.        ~/.claude/hooks/
   rm -rf ~/.claude/commands/
   rm -rf ~/.claude/skills/{arch-analyze,code-review,explaining-code,fix-errors,impact-analysis,orient,refactor,security-audit}
   rm -f  ~/.claude/hooks/allow-ctx-plan.sh
   ```
   The single `cp -r` of `hooks/` **supersedes the two-step copy in v2.0-pr5** — the fail-closed hooks are mirrored into this directory as of PR6, and unlike the two `*.sh` globs it took, `cp -r` carries `lib/git-cmd.sh` across. Verify with `ls ~/.claude/hooks/lib/git-cmd.sh`: the three git gates source it on their first line, and without it the user-level push gate silently cannot evaluate a command. Deleting `~/.claude/commands/` is not optional: a leftover command file shadows its skill. Then, in `~/.claude/settings.json`: **add a `permissions.autoMode.environment`** describing your machine's trust boundary in prose (`defaultMode: auto` routes undecided calls through a classifier and `environment` is what it reasons over; `autoMode` is **User/managed scope only**, so a project cannot ship one — the right polarity, since a hostile repo must not widen its own trust), **delete `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`**, remove the `allow-ctx-plan.sh` matcher group, and **remove the `git-tools` MCP server from `~/.claude.json` if you do not use it directly** — nothing in the toolkit requires it, and git routed through it bypasses the gates. If you run a model proxy, exempt the auto-mode classifier from it as you already do for `advisorModel`: 83 classifier outages were observed when it was proxied.
5. **Install `skill-creator@claude-plugins-official`** — it replaces `/skill-eval`, `/skill-improve`, and the toolkit's hand-rolled `evals/evals.json` convention with eval authoring, LLM grading, and benchmarking. `settings.json` already enables it.

Then **start a new session** — settings, skills, and agent definitions load per session. `setup-project.sh` / `.ps1` print the `autoMode.environment` line for you at the end of every run, dry or real.

Until steps 1–5 are done, `scripts/verify-user-level-drift.sh` reports DRIFT. That is expected, not a failure: the reference leads and the live copy follows. See [`docs/verification.md`](docs/verification.md) → *Verifying the toolkit repo itself*.

### Deprecated (removed in v2.1)

Both are **no-op stubs** — header plus `exit 0` — and both are unregistered. They stay non-empty for one release so that a downstream `settings.json` still naming them does not fail closed on an exit 127.

- `hooks/block-bash-vcs.sh` — superseded by the three command-parsing git gates (PR1).
- `hooks/require-teammate-report.sh` — the `TeammateIdle` gate; agent teams are retired (PR2).

### Known minor follow-ups

Carried verbatim from the implementation ledger. **None of the entries below are implemented in this release** — they are recorded so the omissions read as deliberate.

Four ledger entries *were* fixed here, because each was a dangling or contradictory reference in a **shipped artifact** rather than a nice-to-have, and are therefore not listed below:

- mirror `no-push-main.sh` + `tier-before-coder.sh` into `user-level-reference/hooks` — done, plus the two other gates and `lib/`.
- `Explore.md` (×7) named `hooks/agent-budget-warn.sh` by repo-relative path, which dangles at user level → now "the agent-budget-warn hook", no path.
- `templates/python/.claude/rules/python.md` listed `ruff.toml` in `paths:`, which no variant ships → dropped. `.editorconfig` added to both `python.md` and `java.md`, since each rule's text already calls it authoritative.
- `AGENT_TEAM.md` let the PO SendMessage a completed subagent while the agent mandate says "no side channel" → the paragraph now states the exception explicitly ("a follow-up question may arrive after you finish — answer it in a new final message. Nothing arrives *during* a run."). Byte-identity across all six variants preserved.

*From PR1:*

- `gc_protect_c_paths` regex also encodes non-git `-C "a b"` args (grep/diff) in the same segment — harmless, scope to `git … -C`.
- 12 processes per Bash call (3 node calls per gate × 3 gates) — consolidate `gc_read_stdin` into one `node -e`.
- unanchored commit match makes `grep "git commit"` run the full test suite — skip segments whose first token is echo/grep/rg/printf.
- drop unverified `_note_git_tools` key from `user-level-reference/.mcp.json.template`.

*From PR2:*

- raw agent_type/agent_id interpolation into ledger row (strip `\r\n|`, slice 64).
- retro-ledger slurps whole transcript (`readFileSync`) — stream or size-cap.
- verify `:889-891` mandate assertion compares mismatched sets (exclude coders consistently; include user-level agents).

*From PR3:*

- read-size-gate offset advice off-by-one when offset absent (advise 501).
- bash-output-guard `mkdir -p` runs on every Bash call; no log pruning (`find -mtime +7 -delete`).

*From PR4:*

- `## Working Preferences` heading now near-empty (rename/fold).
- duplicated formatter line inside python/java/csharp rules.
- further diet candidates — Compact Instructions (~1.6 KB) and Workflow TL;DR tier table (duplicated in AGENT_TEAM.md).
- dotnet/dotnet-maui CLAUDE.md have no `## Quick Start`.
- rust-tauri Quick Start uses literal commands because setup-project derives none for that variant — derive them (cargo build/test/fmt/clippy) in v2.1, then switch to placeholders.
- `tools/measure-context-bloat.py` needs `PYTHONIOENCODING=utf-8` on Windows.

*From PR5:*

- `verify-user-level-drift.sh` red-by-design — add `--expect-drift`/WARN mode.
- "PR1 removed…" jargon in `skills/commit/SKILL.md:9`.
- `challenge` skill made explicit-only (`disable-model-invocation`) — was 2nd-most-used command; consider splitting guidance (auto) from architect spawn (explicit).

## v2.0-pr5 — 2026-08-28

**Commands became skills, and most of them stopped existing.** In six weeks of transcripts the toolkit's 12 skills were invoked **0 times** and its 23 slash commands close to it — `/sync-template` 22, `/challenge` 10, `/commit` and `/sprint` a handful, the rest zero. All 493 measured skill invocations went to `superpowers:*` and `karpathy-guidelines`. Anthropic has since made `.claude/commands/<n>.md` equivalent to `.claude/skills/<n>/SKILL.md`, so there is one artifact type to keep instead of two. 23 commands + 12 skills → **7 skills, no `commands/` directory**.

### Skills: kept, migrated, deleted

- **Kept:** `sync-template`, `contribute-upstream`, `karpathy-guidelines` (its `## Toolkit working preferences (developer agents)` section from PR4 is untouched), `mcp-usage` (description trimmed 496 → 172 chars; its table of pointers to now-deleted skills was repointed at `/code-review` and `superpowers:*`).
- **Migrated command → skill:** `challenge`, `sprint`, `commit`. `$ARGUMENTS` works unchanged in a skill body. `commit` was rewritten for **native git** (`git add` / `git diff --cached` / `git commit`) since PR1 dropped the MCP-git mandate, keeping its verification checklist. `sprint` was rewritten for the **subagents-only** model from PR2: no teammate pings, `background: true` spawns, final-message reporting; rebase-before-merge and gate-before-merge rules kept.
- **`disable-model-invocation: true`** on all five explicit workflows — `sync-template`, `contribute-upstream`, `sprint`, `commit`, `challenge`. They run only when the user types the slash command, never on the model's initiative. `challenge` is on the list because its step 2 spawns the architect: a model-invocable skill that dispatches a subagent can start work the PO never planned, and `tier-before-coder.sh` sits on the same `Agent` matcher. Unprompted challenging is not lost — the Plan Challenge Protocol in every variant's `CLAUDE.md` already mandates it. Only `karpathy-guidelines` and `mcp-usage`, which are pure guidance, auto-trigger.
- **Deleted (skills):** `arch-analyze`, `code-review`, `explaining-code`, `fix-errors`, `impact-analysis`, `orient`, `refactor`, `security-audit`, including their `evals/` directories.
- **Deleted (commands):** `add-tests`, `api-design`, `arch-doc`, `build`, `coverage-report`, `dependency-audit`, `dotnet-analyze`, `ef-check`, `godot-run`, `issue-create`, `new-feature`, `nuget-audit`, `pre-release`, `skill-eval`, `skill-improve`, `spec-to-issues`, `tech-debt`, `test`, `traceability`, `user-story`. The `commands/` directory is gone.
- **What replaced them:** `/build` and `/test` → the `Gate:` mechanism (`bash hooks/run-gate.sh`), which already had to be the single source of build/test commands for `gate-before-merge.sh` to work. `/skill-eval` + `/skill-improve` and the hand-rolled `evals/evals.json` convention → the official **`skill-creator@claude-plugins-official`** plugin (flipped to `true` in `settings.json`), which ships eval authoring, LLM grading, and benchmarking. `fix-errors` → `superpowers:systematic-debugging`. `code-review` / `security-audit` → the bundled `/code-review` plugin and `superpowers:requesting-code-review`. `arch-analyze` / `impact-analysis` / `explaining-code` / `orient` → the `Explore` subagent plus `superpowers:writing-plans`.
- **No binding broke.** The `AGENT_TEAM.md` Spawn-Prompt Binding Table and `hooks/require-skills-block.sh` reference only `karpathy-guidelines` and `superpowers:*`; the `code-reviewer` row was already *(none — review is the agent's core job)*. `require-skills-block.sh` is therefore unchanged — and had to be, since `verify-template-consistency.sh` diffs it against the table.

### Reference sweep

Every prose reference to a deleted artifact was replaced or removed: `templates/*/CLAUDE.local.md` (`fix-errors` ×6 → `superpowers:systematic-debugging`; `security-audit` ×2 → `/code-review`), `docs/verification.md` (`/orient` → `/challenge` as the skill smoke-test; `/build` → `bash hooks/run-gate.sh`), `docs/architecture.md` and `README.md` inventory counts, and `user-level-reference/README.md` (rewritten). Remaining matches for the sweep regex are all non-references: `tech-debt` as a **GitHub issue label** in `github-issues` mode, `refactor` inside the conventional-commit list `feat/fix/refactor/test`, and one English "a refactor" in `Explore.md`.

### user-level CLAUDE.md — 8,637 → 5,089 B (−41%)

- **The `# context-mode — MANDATORY routing rules` block (65 lines) is gone.** It mandated `ctx_batch_execute` as the PRIMARY tool; that tool failed **28.6%** of its calls in the measured window. Worse, subagents made **164 calls** to `ctx_*` tools they do not have — the block was being inherited into prompts for agents where it was pure hallucination bait. Three lines replace it: the plugin is optional, its own SessionStart hook carries its guidance, and subagents have no `ctx_*` tools.
- **`ENABLE_TOOL_SEARCH` removed the original rationale.** MCP tool definitions are deferred by default now, so the tool-bloat problem context-mode was mitigating no longer exists at session start.
- **Two Platform bullets scoped to the main thread.** "MCP tools for release notes" and "use MCP GitHub tools, not `gh release create`" were unconditional, but subagents have no MCP servers — the same failure mode as the context-mode block (164 subagent calls to tools that were not there). Both now carry a `**PO / main thread only**` prefix.
- **Read & Search table de-ctx-ed:** analyze-one-file → `Read` with `limit`/`offset` (`hooks/read-size-gate.sh` caps at 500 lines and hands back the next offset), multi-file research → the `Explore` subagent on haiku. The 22%-of-context statistic keeps its single authoritative copy, now noting the cap is enforced mechanically.

### Toolkit root CLAUDE.md — 3,842 → 1,848 B

It was a verbatim copy of the context-mode block: zero repo-specific content in the repo's own always-loaded file. Replaced with toolkit facts — what the repo is, the six variants, the verify scripts as the gate, the byte-identity invariant and "edit general then `cp`", LF, the PowerShell/UTF-8 trap, and the `docs/plans/` convention.

### user-level settings.json

- **`autoMode.environment` added — as a top-level key**, a sibling of `permissions`, not nested inside it. `defaultMode: auto` (PR1) routes undecided calls through a classifier; `environment` is the prose it reasons over. Four lines: `$defaults` plus primary use, trusted repos, and what counts as a sensitive remote target. `autoMode` is **User/managed scope only** — a project cannot ship one, which is the right polarity: a hostile repo must not be able to widen its own trust.
- **Do not route the classifier through a model proxy.** 83 classifier outages were observed when it was; `cc-proxy` users must exempt it, as with `advisorModel`.
- `advisorModel: "opus"` added (top level). `settings-reference.md` documented it but the shipped file never set it.
- `skill-creator@claude-plugins-official` → `true`.
- `Bash(*)`, `WebFetch(*)`, `mcp__git-tools__*` confirmed absent (removed in PR1); `deny: Read(.env*)` kept. `CLAUDE_CODE_DISABLE_1M_CONTEXT` and `CLAUDE_CODE_AUTO_COMPACT_WINDOW` **kept and annotated** — they are not redundant on the MAX plan; dropping them clamps `/context` back to 200k. `alwaysThinkingEnabled` kept with a note that it has no effect on Fable 5.
- `settings-reference.md`: the *Full Settings JSON* block was three PRs stale (it still showed `Bash(*)`, `defaultMode: dontAsk`, and 14 enabled plugins) — it is now taken verbatim from the shipped file. Hook section rewritten for the v2.0 set (`no-push-main`, `tier-before-coder`, `bash-output-guard`, `read-size-gate`) with `block-bash-vcs` marked retired at user level, and `ENABLE_TOOL_SEARCH` documented as the replacement for context-mode's tool-bloat rationale.

### Downstream migration

Copy from `user-level-reference/` in this repo to `~/.claude/`:

```bash
cp    user-level-reference/CLAUDE.md      ~/.claude/CLAUDE.md
cp    user-level-reference/settings.json  ~/.claude/settings.json
cp -r user-level-reference/skills/.       ~/.claude/skills/
cp -r user-level-reference/agents/.       ~/.claude/agents/
cp    user-level-reference/hooks/*.sh     ~/.claude/hooks/
cp    hooks/no-push-main.sh hooks/tier-before-coder.sh ~/.claude/hooks/
```

Then:

1. **`rm -rf ~/.claude/commands/`** — every surviving command is a skill now, and a leftover command file shadows its skill.
2. **Delete the removed skill directories:** `rm -rf ~/.claude/skills/{arch-analyze,code-review,explaining-code,fix-errors,impact-analysis,orient,refactor,security-audit}`.
3. **Install `skill-creator@claude-plugins-official`** for eval authoring and grading (`settings.json` already enables it).
4. **Remove the `# context-mode — MANDATORY routing rules` block from every project `CLAUDE.md`** you own, including projects bootstrapped from an earlier toolkit version. If you still run the plugin, its SessionStart hook supplies its own guidance.
5. Start a new session — settings and skills load per session.

Until step 1–5 are done, `scripts/verify-user-level-drift.sh` will report DRIFT. That is expected: the reference leads, the live copy follows.

## v2.0-pr4 — 2026-08-28

**CLAUDE.md is facts; conventions are path-scoped.** A C# style rule was being loaded on every turn of every session, including the ones that never opened a `.cs` file. `.claude/rules/*.md` files with a `paths:` frontmatter glob list load only when Claude reads or edits a matching file, and are re-injected after compaction — so the conventions arrive exactly when they are actionable.

### Path-scoped rules (new, 7 files; 1,224–2,270 B per variant)

- `templates/dotnet/.claude/rules/csharp.md` — `**/*.cs`, `**/*.csproj`, `**/*.props`, `**/*.targets`, `.editorconfig`.
- `templates/dotnet-maui/.claude/rules/csharp.md` (same globs) + `xaml.md` — `**/*.xaml`, `**/*.xaml.cs`, carrying the CommunityToolkit.Maui and ContentPage-namespace checks.
- `templates/rust-tauri/.claude/rules/rust.md` — `**/*.rs`, `rustfmt.toml`, `Cargo.toml`; `frontend.md` — `src/**/*.ts`, `src/**/*.tsx`, `**/*.css`, `.prettierrc`. The single Rust+TypeScript *Code Style* section was split along the language boundary so each half is scoped to the files it governs.
- `templates/java/.claude/rules/java.md` — `**/*.java`, `pom.xml`, `**/build.gradle*`, `src/main/resources/application.*`.
- `templates/python/.claude/rules/python.md` — `**/*.py`, `pyproject.toml`, `requirements*.txt`, `ruff.toml`.
- **Only `paths:`-scoped rules ship.** An unconditional rule loads at launch at CLAUDE.md cost — it is always-loaded context wearing a `rules/` filename, and buys nothing. `general` has no language of its own and therefore ships no rules; its CLAUDE.md says where conventions belong instead.
- `{{FORMAT_COMMAND}}` / `{{LINT_COMMAND}}` placeholders survive the move: `setup-project.sh` / `.ps1` walk `.claude/` recursively and run `apply_replacements` on every copied file, so rules are populated and manifest-tracked like any other template file.

### CLAUDE.md diet (×6)

- **Spawn-Prompt Binding Table deleted.** It duplicated `AGENT_TEAM.md` → *Spawn-Prompt Binding Table* and is enforced by `hooks/require-skills-block.sh`, which reads neither copy. One pointer line remains.
- *Code Style (MANDATORY)*, *Enforcement Notes*, and the per-variant *Project Conventions* sections moved verbatim into rules, each replaced by `Conventions: see .claude/rules/<name>.md (loads when you touch matching files).`
- Gate rule and commit checklist compressed to name the enforcing hook once instead of restating what it does.
- Emphasis rationed: `# Session Bootstrap (MANDATORY)` → `# Session Bootstrap`, "The PO MUST use `EnterPlanMode`" → "the PO calls `EnterPlanMode`", "Every plan MUST declare its tier" → "Every plan declares its tier". The one surviving shouted line is the Superpowers header, which two hooks and the verify script pin.
### CLAUDE.md diet, round 2 — routed by audience

Two more sections left the always-loaded set once the question changed from "is this important?" to "**who** needs it, and **when**?".

- **`## Open Brain Context for Agents` deleted** (×6). Every claim it made — spawned agents cannot reach Open Brain, search before spawning, capture decisions with rationale and bug root causes, skip routine outcomes — is already stated, in more detail and with per-agent tables, in `AGENT_TEAM.md` §Open Brain (moved there in v1.4). CLAUDE.md keeps one line: `Open Brain search/capture guidance for spawns: AGENT_TEAM.md §Open Brain.` `AGENT_TEAM.md` is unchanged and still byte-identical across all six variants.
- **`## Working Preferences` bullets moved into the `karpathy-guidelines` skill** as `## Toolkit working preferences (developer agents)`. The section's own actor note says these bind **developer agents**, not the PO — and all 12 coders preload the skill (`skills: [karpathy-guidelines]`, added in PR3), so the preferences now arrive at spawn, in the context that acts on them, at zero always-loaded cost. CLAUDE.md keeps the `Enforced mechanically:` line (PO-relevant) plus one pointer.
- **Bytes:** general 13,892 → 12,522 → **10,362** · dotnet 15,450 → **10,612** · dotnet-maui 15,699 → **10,651** · java 16,378 → **10,945** · python 16,299 → **10,971** · rust-tauri 16,749 → **11,296**. Always-loaded total on `general`: **32,888 → 29,358 B**, and **41,167 → 29,358 (−29%)** against the pre-trim baseline. Total across the six CLAUDE.md files: 94,467 → 64,837 B (−31%).
- The revised **≤ 9 KB target was not met** — the two moves yielded 2.2 KB and land the variants at 10.3–11.3 KB. What remains is the §B keep-list (Session Bootstrap, Workflow TL;DR, Superpowers, Quick Start, Build & Test, Verification, Debugging, Commit Workflow, Compact Instructions) plus the PROJECT-CUSTOM region. No further cut was invented to reach the number.

### Verification (round 2)

- No *existing* assertion needed changing: grepping `scripts/`, `hooks/`, `tools/`, and both setup scripts for `Open Brain Context for Agents` and `Working Preferences` returned zero hits, so nothing pinned either heading.
- **New check 20 — working-preferences custody.** Moving prose out of the always-loaded set also moves it out from under every existing check, and the 11 developer-agent preferences now live in exactly one file that nothing referenced. Check 20 asserts the `## Toolkit working preferences` heading exists in `user-level-reference/skills/karpathy-guidelines/SKILL.md`, that the section holds at least 11 bullets (the v1.5 post-trim floor, parsed from the section — no line numbers, no bullet text, so adding a preference passes and losing one fails), and that all 6 CLAUDE.md files still name the skill. 159 → 167 assertions.
- The CLAUDE.md pointer now reads "see `AGENT_TEAM.md` → *Spawn-Prompt Binding Table*". It briefly said "see `## Required Skills`" — an anchor that no longer exists in CLAUDE.md, since this PR cut the table that defined it. The new target is pinned by check 4.
- Suite green, including the Superpowers header, the `superpowers:` token, the `PROJECT-CUSTOM` region, the banned-phrase sweep over `templates/*/CLAUDE.md`, and AGENT_TEAM.md byte-identity ×6.

### Verification

- `scripts/verify-template-consistency.sh` §19 (new, 3 assertion groups, all glob-derived): every non-`general` variant ships ≥ 1 `.claude/rules/*.md`; every rules file carries a `paths:` list with at least one glob; every such variant's CLAUDE.md still points at `.claude/rules/`. 148 → 159 assertions (→ 167 with §20 below).
- The dangling-`VERIFICATION_PLAYBOOK.md` fix in the plan was **not applied — the premise was wrong.** The file ships in all 6 variants and `setup-project.sh` copies it; the reference resolves in a generated project.

### Downstream migration

- `/sync-template` reports `CLAUDE.md` as **CONFLICT** for any project with local edits outside the `PROJECT-CUSTOM` region. Accept the template version, then re-paste your customisations between the `PROJECT-CUSTOM:BEGIN/END` markers — that region is preserved verbatim by the sync server.
- The new `.claude/rules/*.md` arrive as `new_template_files`; accept them. If your project already had language conventions pasted into CLAUDE.md, delete them there once the rules land, or the same text loads twice.
- **Re-copy `user-level-reference/skills/karpathy-guidelines/SKILL.md` to `~/.claude/skills/karpathy-guidelines/SKILL.md`.** The *Working Preferences* bullets now live in that skill, and coder agents preload it by name from the user-level skills directory. A stale copy means developer agents silently lose the preferences that CLAUDE.md no longer carries — this is the one migration step with a real behavioural consequence.
- If a plugin-installed context-mode routing block is still present in your CLAUDE.md, delete it (removed toolkit-side in PR3).

## v2.0-pr3 — 2026-08-28

**Every agent now declares what it costs.** Transcripts showed the orchestrator on Opus, workers on `sonnet`, Haiku almost unused, and the *built-in* `Explore` inheriting the session model — 219 exploration spawns at Opus prices. In the same window ~400 tool calls hit tools the calling agent did not have (`dotnet-tools`: 87 of 87 failed, advertised in the body and absent from `tools:`), and 5,032 of 10,336 `Read` calls passed no `limit`.

### Model & effort routing

- Every agent file carries `model:` and `effort:`: coders `sonnet` / `medium` / `isolation: worktree`; `tester` + `test-writer` keep their model and gain `effort: medium` + `isolation: worktree`; `architect` + `code-reviewer` `opus` / `high`; `requirements-engineer` + `ops` `sonnet` / `medium`; `doc-generator` `haiku` / `low`.
- **Aliases only** (`sonnet` / `opus` / `haiku` / `fable` / `inherit`) — a model proxy reroutes aliases, and a pinned `claude-*` id bypasses it. Asserted by the verify script.
- `mode: bypassPermissions` is removed from all 61 pre-existing agent files: it is not a documented subagent field and was silently ignored.
- New `## Model & Effort Policy` section in `AGENT_TEAM.md` (×6) with the diagnostic rule: wrong despite full context → bigger model; skipped files or tests not run → raise effort.

### Custom `Explore` agent (new, ×7)

- `.claude/agents/Explore.md` in all 6 variants + `user-level-reference/` overrides the built-in `Explore` and pins it to `haiku`, `effort: low`, `tools: Read, Grep, Glob, Bash`. It carries a breadth contract (`quick` / `medium` / `very thorough`), a 500-line-per-`Read` rule, and a fixed output shape: ranked `path:line — why it matters` plus a ≤5-line synthesis.
- The `model: "haiku"` spawn snippets are gone from `CLAUDE.md` (×6) and the three `AGENT_TEAM.md` spots — the agent file carries the model now, and passing one in the Agent call overrides it.

### Skills actually reachable

- `Skill` added to `tools:` for all 54 agent files that are told to invoke skills. Without it a subagent cannot run the `## Required Skills` block the PO injects — the block had been dead for coders.
- All 12 coders preload `skills: [karpathy-guidelines]`, so the house style is in context from turn one, and all 12 gain `Write`: a coder that cannot create a file is not a coder (44 `Write` calls died on the allowlist in the mined sessions).
- `dotnet-coder` (dotnet, dotnet-maui) gains `mcp__dotnet-tools__build_and_extract_errors` + `mcp__dotnet-tools__run_tests_summary` in `tools:` — the body already told it to use them.

### Native context hooks

- `hooks/read-size-gate.sh` **caps instead of blocking**: an unbounded `Read` whose remaining length exceeds 500 lines is rewritten via `hookSpecificOutput.updatedInput` to carry `limit: 500`, with `additionalContext` naming the next offset. `updatedInput` replaces the whole input object, so `tool_input` is copied wholesale (`pages` and future fields survive). Silent when `limit` is set, the file is short, or the extension is `png|jpg|jpeg|gif|pdf|ipynb`. Fixes the pre-existing bug where `offset` was ignored. The context-mode advice in the old block message is gone.
- `hooks/bash-output-guard.sh` (new, `PostToolUse` on `Bash|PowerShell`, registered unwrapped ×6 + user-level): `tool_response.stdout` **and** `stderr` are checked independently; a stream over 12,000 chars is written whole to `$TMPDIR/claude-bash-out/<session_id>-<epoch>[-stderr].log` and replaced by head 4,000 + a marker naming the log + tail 4,000 via `updatedToolOutput`. Payload shape observed from a real event: `{stdout, stderr, interrupted, isImage, noOutputExpected}`; the sibling fields are copied, not re-invented.
- Both hooks pipe the payload to `node` on **stdin**, never in argv (Linux caps one argument at 128 KiB, Windows CreateProcess caps the command line at 32,767 chars — an argv-passed 200 KB build log would fail to exec and slip through untruncated). `read-size-gate.sh` also runs a single node process per Read instead of five, and decides from `stat` alone above 10 MB rather than scanning the file to count lines.
- `hooks/allow-ctx-plan.sh` deleted. context-mode is an optional plugin from here on, not a routing mandate.

### Verification

- `scripts/verify-template-consistency.sh`: new check **17** (tool-allowlist invariant — every `mcp__server__tool` named in an agent body must be in that agent's `tools:` line; files without `tools:` inherit everything and are exempt) and check **18** (Explore ×7 on haiku, no `claude-*` ids, no `mode:`, `Skill` in all 47 skill-invoking agents, `karpathy-guidelines` preloaded in all 11 coders). Agent count is now 68.
- `scripts/test-hooks.sh`: 101 → 125 fixtures — the Read cap (field-level assertions on `updatedInput`, offset handling, image skip) and the output guard (shape, head/tail, log file, pass-through).

### Downstream migration

1. Run `/sync-template`. `Explore.md` appears as a **new template file** in every variant; accept the agent definitions (`model` / `effort` / `Skill` / `mode:` removal), `AGENT_TEAM.md`, `CLAUDE.md` and `settings.json`.
2. If your `settings.json` is locally modified, add the one new entry by hand: `PostToolUse` matcher `Bash|PowerShell` → `bash hooks/bash-output-guard.sh`, **without** the 127 wrapper. Nothing else in `settings.json` changed.
3. **Delete the plugin-installed `# context-mode — MANDATORY routing rules` block from your project `CLAUDE.md`** if present. The context-mode plugin is optional now; the Read cap and the output guard do the same job natively, without a routing contract the model has to remember.
4. Delete `~/.claude/hooks/allow-ctx-plan.sh` and its matcher group from `~/.claude/settings.json` if you installed it.
5. Do **not** pass `model:` in Agent calls any more — it overrides the agent file's routing silently.

## v2.0-pr2 — 2026-08-28

**Agent teams are retired; parallelism comes from the Agent tool.** Every "sub-agent stalled / went idle without returning" complaint in six weeks of transcripts traced back to a *named teammate*; the 1,777 Agent-tool spawns in the same window never stalled. Agent teams are experimental and off by default, `TeamCreate`/`TeamDelete` no longer exist and `team_name` is deprecated — so the toolkit stops relying on them. What does **not** change: the PO still never does hands-on work at any tier, and `hooks/enforce-delegation.sh` is untouched (it keys on `agent_id`, which Agent-tool subagents provide).

### Retired

- `hooks/require-teammate-report.sh` — the `TeammateIdle` gate becomes a **no-op stub** (header + `exit 0`), removed in v2.1. It stays non-empty so a downstream `settings.json` that still names it does not fail closed on a 127. PR1 already dropped its registration.
- `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` — gone from `user-level-reference/settings.json` and `settings-reference.md`.
- `AGENT_TEAM.md` — the *Agent Naming Convention* section (`dev-1`, `reviewer-2`, …) is deleted: a workstream is a position in the plan, not an agent name. The *Communication Protocol* is now the final-message contract; long tasks use `background: true` and the task-completion notification. The only surviving use of `SendMessage` is asking a *completed* subagent one follow-up question. The stall runbook is rewritten for Agent-tool completions (a foreground call cannot stall — it returns or errors; a background agent is checked once, then treated as failed) and no longer mentions `TaskStop` or `git status` polling. Worktrees are created with `isolation: worktree`, not by hand.
- All 61 agent definitions: the SendMessage progress-ping bullet becomes the final-message contract, and `Team-mode reporting` is renamed `Subagent reporting`. The `## Liveness & Scope` header and the `Scope abort:` clause are unchanged.

### Retro ledger (new)

- `hooks/retro-ledger.sh` (`SubagentStop`, no matcher) parses the finished subagent's own transcript and appends one line per failing run to the project's auto-memory `memory/retro.md`: `date | agent_type | agent_id | dead=[…] | blocks=[…] | errors=n`. A failure is a `tool_result` matching `No such tool available|BLOCKED:|DELEGATE:|CONTRACT VIOLATION|hook error`.
- `hooks/retro-brief.sh` (`SessionStart`, no matcher) prints the last 10 entries; SessionStart stdout is injected as session context, and the Session Bootstrap in every `CLAUDE.md` now has a step that says to fix the cause (agent `tools:` allowlist, prompt, hook) or delegate it before starting new work.
- Both are registered **unwrapped** — no exit-127 fail-closed wrapper. They cannot block anything: every failure path (missing node, missing transcript, unparseable payload, unwritable dir) exits 0. Wrapping a hook that cannot block would only invent a failure mode, exactly as with the other stop-style hooks.
- `scripts/test-hooks.sh`: 71 → 92 fixtures, including a round-trip case (ledger writes, brief reads) that catches the two hooks computing different project slugs — the one way this feature silently does nothing.

### Downstream migration

1. Run `/sync-template` — accept `AGENT_TEAM.md`, the agent definitions, `CLAUDE.md` and `settings.json`.
2. Delete `"CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS"` from your `~/.claude/settings.json`.
3. **Named-teammate spawns are no longer required.** Use plain Agent calls (several in parallel for parallel workstreams) and read each subagent's final message. If your `settings.json` is locally modified, add the two new entries by hand: `SubagentStop` → `bash hooks/retro-ledger.sh` and `SessionStart` → `bash hooks/retro-brief.sh`, both **without** the 127 wrapper.
4. The retro ledger lands in `~/.claude/projects/<project-slug>/memory/retro.md`, next to `MEMORY.md` — the slug is your project path with every `:` `\` `/` `.` `_` replaced by `-` (`G:\git\foo` → `G--git-foo`). Delete the file to reset the ledger.

## v2.0-pr1 — 2026-08-28

**The git ban is over; the git gates stay.** `hooks/block-bash-vcs.sh` blocked **1,240 turns in 6 weeks** of transcripts to buy nothing — the three git gates keyed on the `mcp__git-tools__*` tool names only because Bash git was banned in the first place. Claude Code 2.1.250 PreToolUse hooks can read `tool_input.command` and deny with exit 2, so the gates now fire on the command itself and the CLI is allowed.

### Hooks

- `hooks/lib/git-cmd.sh` (new) — shared parsing: split the command on `&&`, `||`, `;`, `|` and newlines, unwrap `bash -c "…"` / `sh -lc` / `pwsh -Command` payloads, match **unanchored** per segment (a false positive on `echo "git push origin main"` is the accepted cost of failing closed). `git -C <path>` retargets the repo; `<cwd>/.claude/git-guard-off` is the escape hatch for all three gates.
- `hooks/pre-commit-test.sh` — fires on `git commit` (any `-C` / `-c` prefix, any wrapper). Unchanged behaviour otherwise.
- `hooks/no-push-main.sh` — fires on `git push` to an explicit `main`/`master` ref (including `HEAD:main` and `refs/heads/main`) **or** on a refspec-less push while the checkout is on main. `git push origin feature/x`, `--force-with-lease`, `--tags` and `origin :feature/x` are not blocked.
- `hooks/gate-before-merge.sh` — adds `gh pr merge`, `git merge` while on main, and a push targeting main. The MCP branch for `mcp__MCP_DOCKER__merge_pull_request` / `mcp__github-tools__github_pr_auto_merge` is unchanged (those are GitHub tools, not git-tools). Artifact freshness logic untouched.
- `hooks/block-bash-vcs.sh` — no-op stub for one release, removed in v2.1.
- `scripts/test-hooks.sh` (new) — 46 stdin fixtures over throwaway git repos, including every must-NOT-block case.

### settings.json (all 6 variants + `user-level-reference`)

One `PreToolUse` entry `"Bash|PowerShell"` runs the three gates in order; the `mcp__git-tools__git_commit` / `git_push` entries and the `block-bash-vcs` entry are gone. `Read` gains `hooks/read-size-gate.sh` with a **fail-open** wrapper (127 → exit 0). The `TeammateIdle` block is removed. `permissions.defaultMode` `dontAsk` → `auto`; `Bash(*)`, `WebFetch(*)` and `mcp__git-tools__*` drop out of `allow`, `Bash(bash hooks/run-gate.sh*)` comes in.

### Agents

The `Bash(git *)` / `Bash(gh *)` frontmatter blocks are gone from all 26 coder/tester/test-writer definitions, and the 19 `mcp__git-tools__*` entries leave every coder's `tools:`. The coder merge gate now matches `Bash|mcp__MCP_DOCKER__merge_pull_request|mcp__github-tools__github_pr_auto_merge`, so `gh pr merge` is gated exactly like the MCP tools.

### Downstream migration

1. Run `/sync-template` — it accepts the new `settings.json` and agent definitions.
2. **If your `settings.json` was locally modified**, sync will not rewrite it. Delete the whole `TeammateIdle` block and the `PreToolUse` matcher that invokes `block-bash-vcs.sh` by hand, then add the `"Bash|PowerShell"` entry from `templates/general/.claude/settings.json`. Leaving the old `block-bash-vcs` entry in place is safe but pointless — the script is now a no-op stub.
3. Agents may use the `git` and `gh` CLIs. The **`git-tools` MCP server becomes optional**: nothing in the toolkit requires it, and git work done through it bypasses the gates, which key on `Bash`/`PowerShell` commands.

## v1.5 — 2026-07-29

Closes the item v1.4 recorded as outstanding: `CLAUDE.md`'s *Working Preferences* section restating rules that hooks already enforce.

**18 bullets → 11. 3,939 → 2,393 B per variant.** Always-loaded config on `general`: **34,084 → 32,538 B**, and **41,167 → 32,538 (−20%)** against the pre-trim baseline.

### What was cut, and what enforces it instead

| Bullet | Enforced by |
|---|---|
| Read before editing | the harness — `Edit` fails without a prior `Read` |
| Test after every change | `hooks/pre-commit-test.sh`, `run-gate.sh`, `gate-before-merge.sh` |
| Never push to main | `hooks/no-push-main.sh` (PreToolUse on `git_push`) |
| Read tool discipline | `hooks/read-size-gate.sh` + the routing table in `~/.claude/CLAUDE.md` |
| Subagent discipline | `hooks/enforce-delegation.sh` — the PO cannot edit or build |
| Summarize tool work | no behavioural content |
| Fix CI proactively | no behavioural content beyond "fix the failure" |

In their place, one line naming where the enforcement lives, so the omission reads as deliberate rather than as an oversight. Stating that a mechanism exists, instead of repeating the rule it enforces, is the unhobbling move the Claude 5 context-engineering guidance argues for.

**Kept (11)** — the judgement calls no hook can make: implement-don't-suggest, minimal fix first, analyze before coding, re-plan on failure, tests, post-merge verification, update docs with code, commit messages explain why, clean finish, checkpoint long sessions, learn from corrections. The *Actor note* preamble is kept verbatim: it assigns these to developer agents and is load-bearing for the delegate-everything model.

**Duplication:** the `"22% of total context"` statistic went from **7 files to 1** — the single authoritative copy in `user-level-reference/CLAUDE.md`, which already carries the full Read & Search routing table.

### Why this cut was safe

Nothing under `hooks/` or `scripts/` greps any of this section — verified before editing, not after. That is the opposite of the Superpowers block in v1.4, where two consistency assertions depended on an exact header and a token. Deleting prose a mechanism enforces is safe in a way that deleting an unenforced rule is not.

### Verification

131 assertions green. The section is byte-identical across all six variants before *and* after (single md5), so this was one rewrite applied six times. All seven cut phrases return zero hits across `templates/`. The six enforcing hooks are present and untouched. Section boundaries intact — `general`/`rust-tauri` are followed by `## Quick Start`, the other four by `# Code Style (MANDATORY)`, and the extraction had to stop at any `^#` rather than `^## ` to handle both.

## v1.4 — 2026-07-29

Closes the two items v1.3 left open: the context trim, and a copyable user-level `settings.json`.

### Context trim — measured, and a relocation rather than a deletion

Always-loaded config on the `general` variant: **41,167 B → 34,084 B (−17%)**.

| File | Before | After |
|---|---|---|
| `templates/general/CLAUDE.md` | 17,871 | **15,281** |
| `templates/general/CLAUDE.local.md` | 13,845 | **9,352** |
| user-level `CLAUDE.md` | 8,505 | 8,505 |
| `PROJECT_CONTEXT.md` | 946 | 946 |

Per-variant after: general 34,084 · java 37,254 · python 37,064 · dotnet 38,083 · rust-tauri 39,176 · dotnet-maui 39,861.

Nothing was dropped — three moves, each to a surface that loads on demand:

- **New `mcp-usage` skill** takes ten procedures out of every `CLAUDE.local.md`: Ollama warm-up, large-input digestion, structured extraction, project orientation, code-quality and security sweeps, Context7 lookups, headless batch runs, performance guidance, and the default MCP-first workflow. All ten were present in 6/6 variants and are needed occasionally, so they were pure always-on cost. What stays inline is what binds every turn: registered servers, the git/GitHub MCP-only requirement, Open Brain, trust/verification, failure handling. Skills 11 → 12.
- **Open Brain per-agent tables** (1,750 B of search-query and capture guidance, only relevant while spawning) moved into `AGENT_TEAM.md`, which is already on-demand — appended identically to all six so the §7 byte-identity invariant still holds (47,968 → 49,724 B).
- **Superpowers block** keeps its exact header, its three hard triggers, and a `superpowers:` token, and points at the user-level copy for strong triggers, plugin defaults, and meta skills.

The on-demand side growing while the always-loaded side shrinks is the intended direction, not an accident.

**Guardrail:** `verify-template-consistency.sh` checks 2 and 3 assert the exact `## Superpowers Skills — MUST Invoke Before Responding` header *and* a `superpowers:` token in `CLAUDE.md` and `AGENT_TEAM.md`. Both survived the reduction — verified at 1 exact header and 10 tokens per variant. 131 assertions, all green.

**Still on the list:** `CLAUDE.md`'s 17-bullet *Working Preferences* (~3.9 KB) still restates rules that `no-push-main.sh`, `enforce-delegation.sh`, and the gate now enforce mechanically.

### A copyable user-level `settings.json`

`user-level-reference/` previously shipped only prose. The blocker was whether `~` survives inside a hook `command` string — untested, and a wrong answer would have produced silently dead hooks.

**Measured, not assumed:** a probe bound at both `bash ~/.claude/hooks/…` and `bash $HOME/.claude/hooks/…` fired, and `$0` resolved to the real absolute path in both. So the shipped file uses `~`.

Sanitised: no machine paths (only `CLAUDE_CODE_SHELL`, which is documented as Windows-only), no `statusLine`, no third-party marketplaces or their plugins, no project-specific permission entries. Two permissive settings are called out in the README rather than left for a copier to discover — `Bash(*)` in `permissions.allow`, and the Windows shell path. Two new assertions check the file is valid JSON and that no hook command uses an absolute home path.

## v1.3 — 2026-07-29

Two correctness fixes, both of the same shape: **config that was built correctly and wired to a path nothing reads.**

- **`user-level-reference/` made safe and accurate as a `~/.claude/` source** (#47). Its `coder.md` was a copy of the *template* coder, carrying `PreToolUse` hooks that run `hooks/gate-before-merge.sh` with a `127 → exit 2` fallback. A user-level agent applies in every repo and its frontmatter hooks travel with it: measured, **11 of 20 local repos fall back to user-level agents and 10 have no `hooks/` directory**, so copying it as-is would have made PR merges impossible in 10 repos. Template copies keep the gate; the user-level copy does not; `verify-template-consistency.sh` asserts both halves.
- **Project MCP config now written to `<project-root>/.mcp.json`** (#48) — the only path Claude Code reads for project scope. `dotnet-tools` / `rust-tools` / `windows-mcp` had never loaded in any generated project. Includes a migration warning, an activation check, and a repo-wide correction of the user-scope path to `~/.claude.json`.
- **README documents the toolkit's stance on context engineering for Claude 5 generation models**, with measured numbers on both sides of the ledger: what is already progressive-disclosed (`AGENT_TEAM.md`, 47,968 B, not auto-loaded; 11 on-trigger skills; 13 hooks doing enforcement instead of prose) and what is not yet trimmed (~41 KB always-loaded across 4 files, 11–14 directives/100 lines, known cross-layer duplication).

129 consistency assertions, all green. Detail for each change is in the entries below.

## 2026-07-29 — project MCP servers were written to a path Claude Code never reads

`setup-project.{sh,ps1}` generated `<target>/.claude/.mcp.json`. **Claude Code reads project-scope MCP servers only from `<project-root>/.mcp.json`** — `<project>/.claude/.mcp.json` is an open upstream feature request, not current behaviour (anthropics/claude-code #43296, #3321).

For `dotnet`, `dotnet-maui`, and `rust-tauri` that file was the **sole** registration of `dotnet-tools` / `rust-tools` / `windows-mcp`. Those servers have therefore **never loaded in any project this toolkit set up**. `enableAllProjectMcpServers: true` does not help — it governs auto-approval, not file discovery.

Corroborated locally, independent of the docs: 7 repos keep a working root `.mcp.json`; `InvestmentAdvisor`'s generated `.claude/.mcp.json` (`sqlite`, 2026-02-22) was superseded by a root file (`sqlite, windows-mcp, playwright`, 2026-04-12); in `Yutraffic-Challenge` the `windows-mcp` entry sits only in `.claude/` and is not loaded.

### Changes

- Both setup scripts now write **`<target>/.mcp.json`**, and **never clobber an existing root file** without `--force` (several repos already keep a hand-maintained one) — they print which servers the variant *would* have added instead.
- Both **warn when they find a legacy `.claude/.mcp.json`**, naming it as a path that is not read.
- `scripts/check-activation.sh` gained a *project MCP wiring* section: root file + servers, stale `.claude/` copy, and the exact `mv` to run.
- Root `/.mcp.json` is gitignored in all 6 variants — the generated file carries machine-specific paths (sqlite DB path, `mcp-dev-servers` venv). The legacy line stays so migrating projects don't suddenly start tracking it.
- User-scope path corrected repo-wide to **`~/.claude.json`** (`~/.claude/.mcp.json` is not a concept; an `mcpServers` key in any `settings.json` is silently ignored).
- 12 new consistency assertions pin the write path, the legacy warning, and the gitignore entries (129 checks, all green).

### Migration — required for existing projects

```bash
git mv .claude/.mcp.json .mcp.json     # or merge into an existing root .mcp.json
bash scripts/check-activation.sh .     # confirms wiring
```

### Verification

End-to-end against real setup runs, not just greps: dry-run announces the root path; a real `rust-tauri` run puts `rust-tools, windows-mcp` in root `.mcp.json` as valid JSON with **no** `.claude/.mcp.json`; a pre-existing hand-made root file survives untouched; a planted legacy file triggers the warning.

## 2026-07-29 — v1.2: liveness caps corrected after four days of production exposure

v1.1's two liveness hooks were installed in a real project on 2026-07-25 11:41 and ran for four days. They worked — and both were mis-sized. This release fixes the sizing, adds an audit trail, and adds a way to answer "is it on?" without a transcript investigation.

### What the production data showed

Project `Motorsport-Manager-AI-Agent`, one 208 MB / 10-day transcript. The hooks' own state directories are written on every run, so they are direct proof of execution: the liveness ledger held exactly **3** `.blocked` markers and the budget directory held **150** counter files.

- **The liveness gate exhausted itself in 21 hours.** Its three blocks landed 07-25 18:24, 07-26 13:43 and 07-26 15:49, hitting the session-wide `MAX_BLOCKS=3`. From that point it returned 0 for every subsequent idle — and **618 idle notifications** followed over the next three days.
- **The budget's single block does not stop a runaway.** Across 150 tracked agents: median **15** calls, **35 over 60**, **19 over 120**, worst **417**. Blocking once at 120 and warning thereafter left the 417-call agent running.
- **Neither hook was observable.** Their stderr goes to the agent or teammate, not the lead transcript, and nothing was logged. Grepping the transcript for the hooks' own output returns zero — which is exactly why an initial analysis concluded, wrongly, that the fix had never activated.

### Changes

- **`hooks/require-teammate-report.sh`** — the session-wide `MAX_BLOCKS` cap is **deleted**, not retuned. The per-teammate marker (one block per teammate, ever) is now the only throttle; it already bounds the total at the number of teammates that qualify. An intermediate design added a daily cap and was cut: the measured worst day is 10, so it could never bind.
- **`hooks/agent-budget-warn.sh`** — blocks now **escalate**: 120, 180, 240, and every 60 thereafter, instead of blocking once. Every threshold test is `-eq`, never `-ge`, so calls between thresholds pass and a blocked agent can still deliver its partial report.
- **Audit trail** — both hooks append to `.claude/liveness.log` (gitignored in every variant). **Threshold events only**: the budget hook runs on every tool call, so logging passes would add a second hot-path write and ~10,000 lines of no signal per session. Writes are best-effort and can never change an exit code.
- **`scripts/check-activation.sh`** (new) — reports, for any project: hook bindings in `settings.json`, hook scripts on disk, kill switches, `.claude/liveness.log` contents, and the ledger directories that prove execution.

### Measured effect

Replayed the **shipped** script over the same 208 MB transcript, feeding each of the 250 qualifying triggers the transcript prefix it would have seen in production:

| | blocks | worst day |
|---|---|---|
| v1.1 (`MAX_BLOCKS=3`) | **3** | — |
| v1.2 (no session cap) | **41** | 10 |

That is the whole claim. It does not say teammates now report reliably — it says the gate stays armed for the life of a long session instead of 21 hours.

### Rollout — required, and not automatic

**A template is a source, not a shipment.** v1.1 was merged to `templates/` and reached exactly **one of 15** projects; the rest have no `TeammateIdle` binding and mostly no `hooks/` directory, so for them the fix has never existed. Getting v1.2 into a project needs both halves:

1. the scripts in `<project>/hooks/`, and
2. the bindings in `<project>/.claude/settings.json`.

`/sync-template` installs both. Verify with `bash scripts/check-activation.sh <path-to-project>`. These hooks are deliberately **not** registered at user level: their commands are `bash hooks/…`, resolved relative to the project root.

### Verification

21 hook assertions plus the replay gate, all passing. Notable cases: a 4th distinct teammate blocks (v1.1's cap suppressed it) and 10 more after that; a teammate that reported is never blocked (guards the escape-tolerant regex against JSON-escaped tags); calls 121–179 all pass between block thresholds; the budget log contains exactly 4 lines after 250 calls, not 250.

## 2026-07-25 — Agent liveness, part 2: TeammateIdle report gate + tool-call budget

Part 2 binds the two hooks part 1 deferred, after verifying every mechanism against live hook stdin rather than documentation. **Also corrects a number reported in part 1.**

### Correction to part 1

Part 1 claimed "64 of 90 teammates never sent a substantive message." **That figure was wrong — the true count is 4 of 90.** The mining pass that produced it only parsed `message.content` when it was a string, so it missed every teammate message delivered as array-form content. Re-measured over the full transcript: 90 teammates, 279 bare idle notifications, **305** substantive messages, and 86 of 90 teammates reported at least once.

The pain point is real but has a different shape than reported. It is not "teammates never report" — it is **teammates idling repeatedly between reports**. Worst observed run: `m13-coder` with the sequence `R R I I I I I I I I I I R …` — ten consecutive idles with no output. That reframing changed the trigger: a "never reported" gate would have fired for 4 of 90 teammates and been useless.

### Verified hook contracts (measured, not documented)

A log-only probe captured real stdin for every candidate event:

- **`TeammateIdle`** carries `teammate_name`, `team_name`, `session_id`, `transcript_path` (the **lead's** transcript, where teammate messages land), `cwd`, `prompt_id`, `permission_mode`. `exit 2` **blocks the idle**, and the stderr text is delivered **to the teammate** — confirmed end-to-end: a probe teammate read the block message and converted its silent idle into a report. It has **no loop guard**; it fired twice for the same teammate 9 s apart, so a hook here must carry its own ledger.
- **`PreToolUse` fires for named teammates and carries `agent_id` plus `agent_type`.** This was the open question that gated the budget hook: teammates are separate sessions, and `agent_id` is documented as subagent-only. It is present, so the agents that actually run away are reachable.
- **`Stop`** carries `last_assistant_message` and `background_tasks`, but `background_tasks` reported `status: "running"` for a teammate that had idled 12 s earlier and carries no `teammate_name` — useless for idle detection. **`TaskCompleted`** carries no `teammate_name` and no task result, so it cannot attribute a completion to a teammate or judge report substance.
- Hook config **hot-reloads**; the "read at session start" note added in part 1 was wrong and is corrected here.
- `"*"` is not a match-all matcher (malformed regex); omitting `matcher` is. Per-hook `if` filters work, verified firing exactly once on a narrow pattern.

### New hooks

- **`hooks/require-teammate-report.sh`** (`TeammateIdle`, **not** 127-wrapped — a missing stop-style gate must never trap teammates in a loop). Blocks when a teammate has **2 recorded unreported idles**, i.e. this is at least its second idle with no report in between — the point at which the existing Escalation Protocol runbook says to act. On the measured transcript that selects 14 of 90 teammates; a threshold of 1 would have selected 84 of 90 and fired on healthy report-then-idle cycles. Append-only ledger keyed `session_id` + `teammate_name` (never deleted — deleting on a second idle, the pattern `enforce-agent-contract.sh` safely uses for a once-per-agent `SubagentStop`, would loop block→pass→block forever here), one block per teammate, max 3 per session, `.claude/liveness-off` kill switch, fail-open on every unexpected condition. A teammate absent from the transcript fails open: absence of evidence is not evidence of silence.
- **`hooks/agent-budget-warn.sh`** (`PreToolUse`, no matcher, WARN-on-127 wrapper). Advisory WARN at 60 tool calls, blocks **once** at 120, then warns every 60. Not a hard wall — the goal is one deliberate reconsideration, since a wall would break legitimate large tasks. Pure-shell hot path (one `grep`, no `node`) and an immediate `exit 0` on the main thread, because it runs on every agent tool call. Counters are per-`agent_id` under a per-session directory.

### Verification

32 assertions across two suites, all passing: trigger thresholds (report-then-one-idle does not block; two idles do; a report resets the streak), ledger non-deletion across repeated idles, per-session cap, fail-open paths (missing/malformed/absent), budget thresholds and per-agent counter isolation, and the kill switch. Both hooks were then replayed against the real 167-hour transcript and agreed with hand-verified ground truth on every teammate tested; whole-file scan of 68 MB costs ~0.6 s and only runs on a teammate idle.

Two bugs were caught by testing and are worth recording. The report detector originally required bare `"` in the message tags, but transcript tags are JSON-encoded (`from=\"name\"`), so every reporting teammate read as silent — the patterns are now escape-tolerant. And an apostrophe inside the `node -e` script terminated its single-quoted shell string, making bash parse the JavaScript and exit 2 on every call, which masqueraded as the gate working.

### Downstream migration
- Re-run `/sync-template`, then **restart the session** (or rely on hot-reload) so the two new hook bindings load. `settings.json` changes in all 6 variants: one `TeammateIdle` entry and one matcher-less `PreToolUse` entry.
- Both hooks fail open and both honour `.claude/liveness-off` if you need them off.
- Tune `IDLE_STREAK_BEFORE_BLOCK`, `MAX_BLOCKS`, `WARN_AT`, and `BLOCK_AT` at the top of each script.

## 2026-07-25 — Agent liveness & right-sizing, part 1: prose contracts + hook-event reference

Session-mining round 6, from a 167-hour Motorsport-Manager-AI-Agent transcript (18,237 lines, 107 user turns). Two reported pain points — sub-agents going stale without reporting, and long phases for small issues — were measured rather than assumed, and the measurement contradicted the obvious fix.

**What the data showed.** There are two agent populations and only one fails. `Agent`-tool sub-agents: **35 of 35 completed and reported**, with every `<result>` payload ≥1,606 chars (median 8,371) and zero stall-like finals — the notification carries the report inline, so a sub-agent that stops properly reports automatically. Named teammates (separate sessions, `teammate-message` protocol): **64 of 90 never sent a substantive message**, against 145 bare idle notifications and 43 real ones. Widening the `SubagentStop` contract matcher — the intuitive fix — was therefore dropped: it targets a population with a 0% failure rate. Separately, 22 of 107 turns spawned more than 2 agents (6 agents for a read-only question, 5 for `"continue"`), and the worst single spawn ran 565 tool calls over 4.2 hours against a median of 38.

**Landing in this part (prose + docs only — no behavior-gating hooks yet):**
- All **61 agent definitions** (53 template across 6 variants + 8 `user-level-reference/`) gain a `## Liveness & Scope (HARD REQUIREMENT)` block: a progress-ping cadence (one line via SendMessage roughly every 20 tool calls, so silence is distinguishable from work) and a **scope-abort** clause — if the task grows past its stated scope, stop and report partial + blocker rather than expanding inside one spawn. The scope-abort clause targets the runaway spawns directly.
- `AGENT_TEAM.md` (all 6, md5-identical): right-sizing rules in *Tier Selection Guidelines* — lowest defensible tier wins, the tier table is a **cap** on team size rather than a menu, single file/symbol ⇒ T1, question-shaped turns spawn at most one agent, and never spawn `Explore` for a file that is already named. Three new *T1 Examples* rows drawn from the mined incidents. Both spawn-prompt snippets (report agents **and** coders) now carry the ping + scope-abort lines.
- `CLAUDE.md` (all 6): team-size-is-a-maximum note under the tier table.
- `user-level-reference/settings-reference.md`: **corrected a wrong claim** that `SubagentStop` is informational — it blocks with exit 2, which is exactly what `hooks/enforce-agent-contract.sh` depends on. Added the agent-team lifecycle events (`Stop`, `TeammateIdle`, `TaskCreated`, `TaskCompleted`, `SubagentStart`), the full authoritative event enum, `async`/`asyncRewake`, the note that **`"*"` is malformed regex and not a match-all matcher** (omit `matcher` instead), and that hook config is only read at session start.
- `commands/sprint.md`: treat missing pings, not elapsed time, as the stall signal.

**Deliberately deferred to part 2**, because the mechanism must be verified before it is shipped: `TeammateIdle` and `TaskCompleted` are documented, blockable, and bound by nothing in this toolkit — that is where the 64 silent teammates are reachable. A probe is staged locally to capture their real stdin before any gate is written. Note also that the 64-teammate figure proves silence on the *message channel only*; MMAA's work did land on `main`, so any future gate must trigger on "no report **and** no completed task", never on "no report" alone.

### Downstream migration
- Re-run `/sync-template`. Agent definitions, `AGENT_TEAM.md`, and `CLAUDE.md` change in all 6 variants; all changes are additive prose — no hook or settings changes in this part, so nothing needs a restart.
- No new hooks and no `settings.json` changes, so the §13 hook-ref invariant and existing gate behavior are untouched.

## 2026-07-19 — Downstream sync findings: hook-ref invariant, PROJECT-CUSTOM region, migration discipline (#43)

Response to `docs/2026-07-19-sync-template-dotnet-findings.md` (MMAgent's dotnet sync). Toolkit side: consistency §13 asserts every hook referenced by any variant's `settings.json` or agent frontmatter exists non-empty at the toolkit ROOT `hooks/` (root-tracked design — variants do NOT ship `hooks/`; now documented explicitly in `docs/template-sync.md` and `docs/architecture.md`). All 6 `CLAUDE.md` templates ship a `<!-- PROJECT-CUSTOM:BEGIN/END -->` sentinel region for project-owned extensions. `/sync-template` step 6b now materializes missing hook scripts via `template_apply_file(source="template")` (the server resolves root-tracked paths — never hand-copy), surfaces operating-model bumps when `CLAUDE.md`/`AGENT_TEAM.md` are in the change set, builds `applied_files` programmatically only, and re-runs `template_compute_status` after finalize as a corruption self-check. `CONTRIBUTING.md` now requires a CHANGELOG entry with a Downstream-migration subsection for behavior-changing PRs.

Server side (`mcp-dev-servers`): `template_finalize_sync` validates hash fields (`^[0-9a-f]{64}$`) and rejects path traversal; writes are LF-safe on Windows (`write_text(newline="")`); PROJECT-CUSTOM region awareness — when BOTH template and project carry the markers, region-only project edits reclassify to `UP_TO_DATE`, `apply_file(source="template")` splices the project's region into the applied template, and three-way merges exclude/reattach the region. Stored hashes remain full-content (no manifest migration).

### Downstream migration
- Re-run `/sync-template` once after updating: `CLAUDE.md` gains the PROJECT-CUSTOM sentinel — move any project-appended `CLAUDE.md` content INTO the region so future syncs preserve it mechanically.
- Update + restart the `template-sync-tools` server (`pip install -e` in its venv) before the next sync to get region preservation, hash validation, and LF-safe writes.
- No agent/hook behavior changes in this release.

## 2026-07-19 — Delegate-everything workflow (#42)

Operating-model shift: **the PO never does hands-on work at any tier** — coding, reviewing, testing, builds, env setup, and exploration are all sub-agent work on cheaper models (architect and code-reviewer stay opus). New `hooks/enforce-delegation.sh` (PreToolUse on `Edit|Write|NotebookEdit` + `Bash` in every variant) discriminates main-thread vs subagent via the `agent_id` stdin field: main-thread edits outside the orchestration surface (`docs/plans/`, `PROJECT_STATE.md`, `PROJECT_CONTEXT.md`, `.claude/`, `CLAUDE.md`, `AGENT_TEAM.md`) and main-thread build/test commands (incl. `hooks/run-gate.sh`) are denied with a delegate message; subagent calls always pass. Deliberately fail-open with a WARN-wrapper; kill-switch `.claude/delegation-off`.

Tier model: T1 = ONE coder via the uniform PR pipeline (a 3-line `Tier: T1` plan file satisfies the spawn gate; the PO direct-commit exception is deleted); T2 adds a code-reviewer (was T3+). New `ops` agent (sonnet) for env setup/downloads/binary ops/diagnostics/gate re-runs. `Explore` added to the roster (pass `model: "haiku"`/`"sonnet"`). Report agents carry a Team-mode reporting mandate (end with a SendMessage to `main`; bare idle = non-report) because the SubagentStop stop-gate does not fire on teammate idle. Stall runbook: never self-perform; dead-coder merge handoff via a fresh coder given the PR URL + branch + worktree.

PR: https://github.com/dagonet/claude-code-toolkit/pull/42

### Downstream migration
- Run `/sync-template`: pulls the new tier tables (`CLAUDE.md`, `AGENT_TEAM.md`), updated agents, and `settings.json` hook registrations.
- Step 6b materializes `hooks/enforce-delegation.sh` and registers it in the manifest; adopt the new `.claude/agents/ops.md`.
- Expect behavior changes: the PO can no longer edit source or run builds/tests (deny messages name the right agent); T1 fixes now spawn a coder; reviewers are spawned from T2 up.
- Escape hatch for emergencies: create `.claude/delegation-off` at the repo root.

## 2026-07-09 — Session-mining round 3: plan-mode friction, config hygiene (#40)

Mined two months of session transcripts plus a full config inventory. Root-caused the recurring plan-mode permission prompts: **plan mode overrides `permissions.allow` for tools it does not classify read-only**, so an allow-listed `mcp__plugin_context-mode_context-mode__*` never stopped the `ctx_*` prompts. Fix: new `hooks/allow-ctx-plan.sh` — a PreToolUse `permissionDecision: "allow"` hook (runs before the permission system) for the nine `ctx_*` tools, with a `PermissionRequest` fallback via `EVENT=permission-request`. Deliberately **not** 127-wrapped — an allow hook must fail open. It is a user-preference hook, documented in `settings-reference.md` and shipped in `hooks/`, but not registered in any template `settings.json`.

Also: `mcp__MCP_DOCKER__update_pull_request` added to all coder agents (the PO no longer edits PR bodies on their behalf); a "Read & Search Tool Selection" decision table in `user-level-reference/CLAUDE.md` replaces three previously contradictory search rules; `/sync-template` step 6b now registers manifest-untracked hook scripts via `template_apply_file(source="skip")` (never `"template"`, which would overwrite local edits), making hook drift visible to `template_compute_status` in consumers bootstrapped before hooks tracking. `verify-template-consistency.sh` gained an `update_pull_request` lock-in check.

Files touched: `hooks/allow-ctx-plan.sh` (new), `templates/*/.claude/agents/coder.md` + variant coders, `user-level-reference/{CLAUDE.md,settings-reference.md,agents/coder.md,skills/sync-template/SKILL.md}`, `scripts/verify-template-consistency.sh`.

PR: https://github.com/dagonet/claude-code-toolkit/pull/40

## 2026-07-09 — Session-mining round 2: SubagentStop stop-gate, fail-closed hooks (#39)

Added `hooks/enforce-agent-contract.sh` — a **SubagentStop stop-gate**: exit-2 blocks a coder from ending without `## Gate Results` + `## Spec Compliance` sections and a reviewer without findings or the literal `clean` (strict equality via a node parse of the last assistant message). A per-session+agent marker file bounds it to one forced continuation; a second non-compliant stop passes with a `CONTRACT-ENFORCER:` stderr signal to the PO. Deliberately fail-open when broken and **not** 127-wrapped (a missing stop-gate must not trap agents in an unstoppable loop).

Hardened the remaining enforcement layer: all PreToolUse script hooks in every variant now carry a 127-wrapper converting a missing script (fail-open by Claude Code design) into a loud `HOOK SCRIPT MISSING → exit 2`, because a synced project with an empty `hooks/` directory otherwise runs with its entire enforcement layer silently absent. `block-bash-vcs.sh` block messages now name the exact MCP replacement per subcommand. `/sync-template` gained a mandatory post-sync hook-script verification step. `verify-template-consistency.sh` repaired (a header rename had left it red on `main`) and extended with settings.json byte-identity checks.

Files touched: `hooks/enforce-agent-contract.sh` (new), `hooks/block-bash-vcs.sh`, `templates/*/.claude/{settings.json,agents/coder.md,agents/code-reviewer.md}`, `templates/*/AGENT_TEAM.md`, `templates/*/VERIFICATION_PLAYBOOK.md`, `scripts/verify-template-consistency.sh`.

PR: https://github.com/dagonet/claude-code-toolkit/pull/39

## 2026-07-09 — Merge gate + agent deliverable contracts (#38)

Weak-model-parity change set: move judgment into mechanism. Projects declare a gate via a `**Gate**:` field in `PROJECT_CONTEXT.md`; `hooks/run-gate.sh` runs it and writes `.gate/last-pass.json` `{sha,branch,ts,status}` on green; `hooks/gate-before-merge.sh` (PreToolUse on `mcp__MCP_DOCKER__merge_pull_request|mcp__github-tools__github_pr_auto_merge`) hard-blocks a merge without a fresh, SHA-matching artifact. Coder agents gained a `## Deliverable Contract` (grep-auditable `## Gate Results` + `## Spec Compliance` sections); `code-reviewer` is pinned to `opus` with an output contract (findings or the literal `clean`). A `VERIFICATION_PLAYBOOK.md` promotes the recurring incident rules to every template root.

Files touched: `hooks/{run-gate,gate-before-merge,pre-commit-test,no-push-main}.sh`, `templates/*/{PROJECT_CONTEXT.md,CLAUDE.md,AGENT_TEAM.md,VERIFICATION_PLAYBOOK.md,gitignore,.claude/settings.json,.claude/agents/*}`, `setup-project.{sh,ps1}`, `scripts/verify-template-consistency.sh`.

PR: https://github.com/dagonet/claude-code-toolkit/pull/38

## 2026-04-26 — Open Brain v0.3.0 sync

Synced template and reference docs to match Open Brain v0.3.0 (mcp-server@0.3.0, 14 tools): the existing `thoughts_*` and `system_status` tools are joined by a write-time wiki layer (`wiki_get`, `wiki_list`, `wiki_refresh`) and on-demand contradiction surfacing (`contradictions_list`, `contradictions_resolve`, `contradictions_audit`). Documents the per-repo opt-out env var `OPEN_BRAIN_TOOLS_DISABLED=wiki,contradictions`.

The session-bootstrap directive in `CLAUDE.md` keeps the unconditional `thoughts_search`/`thoughts_recent` mandate; the wiki-first rule is appended as an intentionally conditional follow-up for synthesis-style questions on a known topic, gated on the page being non-stale (`stale_since_n_thoughts > 5`, `open_contradictions_count > 0`, or `compiled_at` older than 7 days). The three-layer enforcement structure (`CLAUDE.md` bootstrap → MCP server instructions → `CLAUDE.local.md` hard requirement) is preserved — only extended.

Files touched: `templates/<6 variants>/CLAUDE.md`, `templates/<6 variants>/CLAUDE.local.md`, `user-level-reference/README.md`, `mcp-servers/HOWTO.md`, `docs/architecture.md`. `settings.json` and `settings-reference.md` already use the `mcp__open-brain__*` wildcard, so the new tools are permitted automatically.

Upstream: https://github.com/dagonet/open-brain/pull/7

Inspired-by: karpathy/442a6bf555914893e9891c11519de94f (gist) via Nate B Jones (youtu.be/dxq7WtWxi44)
