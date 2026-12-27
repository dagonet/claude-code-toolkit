# Post-Setup Verification

[Back to README](../README.md)

## Verification Steps

After applying a template, walk through this checklist to confirm everything is working:

1. **Open Claude Code** in the project directory

2. **Verify CLAUDE.md is auto-loaded** — project context should be visible in the session

3. **Verify PO session initialization runs** — the bootstrap reads `PROJECT_CONTEXT.md`, then presents the current state (`AGENT_TEAM.md` is read on demand)

4. **Verify the cct plugin is active** — `/plugin` lists `cct@dagonet` enabled and the agents appear as `cct:<name>`. Without it, every tool call in the project is refused with `BLOCKED: the cct plugin is not active in this session. ...` (the plugin-off guard); install it and restart the session

5. **Run `/cct:challenge`** (or any bundled skill) to confirm skills load and run

6. **Test `mcp__plugin_github-tools_github-tools__gh_repo_from_origin` (or `mcp__github-tools__gh_repo_from_origin` for a manual registration)** to confirm MCP tools are connected

7. **For .NET / Rust-Tauri**: if the `dotnet-tools` / `rust-tools` plugin is installed, confirm it is enabled for this clone (`claude plugin list`) by calling one of its tools (`cct-gate` never calls an MCP server)

8. **For MAUI**: verify SQLite MCP connects to database if enabled (project-level, passed via `--sqlite-db-path` at setup time)

9. **For Rust/Tauri**: verify `cargo test` and `npm test` both pass

10. **For Python**: verify `pytest` runs and `ruff check` passes

11. **Run one T1 task end to end** to verify the `AGENT_TEAM.md` workflow — the PO plans, spawns a single `cct:coder` subagent with the Agent tool, and reads its final message. Agent teams and named teammates were retired in v2.0; parallelism comes from spawning several Agent calls, not from a team.

### When a control turns out to be invalid

> **When a control is found invalid, re-run every row that used it — not just the rows you are writing now. An invalidated control retroactively voids past results; the instinct is to fix forward only.**

Measured, v3.0.3 finding 63: a consumer's `git -C <a> -C <b> push origin main` row gated through the **refspec** arm — the refspec names the protected branch whichever repository resolves — so the row returned 2 without `-C` ever being resolved and could not see the repetition defect it was believed to cover. The control was replaced for the new rows and the earlier results that had leaned on it were not re-run.

From the v3.0.3 consumer verification round:

> **Probes are script files, never inline command strings** (the live gates scan the whole command). Every probe sets `GIT_PAGER=cat`, uses `--no-pager`, and runs under a hard timeout — a probe that never returns looks like work in progress; a probe that cannot fail looks like a pass.

> **Fixture repos in a resolution test must be DISTINGUISHABLE**: different Test commands or a marker naming the repo, and the artifact's repo path asserted — identical fixtures cannot tell "resolved to the right one" from "resolved to any one". Assert per repo, through git, that it is a repo with commits on the expected branch.

> **A check that shares the fixture's failure mode proves nothing in either direction** (a shell file test on an odd path, a guard that tests "made a directory" for "made a repo").

> **Run the harness against a known-answer state (e.g. the previous release) before pointing it at the release candidate**; a harness that has never produced a correct result has not been shown to produce results at all.

From the v3.0.4 consumer verification round:

> **A suite's verdict is `passed == expected_total AND skipped == 0`, never `failed == 0`.** A skip is a non-measurement wearing a green costume, exactly as an exit 127 is; asserting the EXPECTED TOTAL costs one integer and catches every silent-skip variant at once, including the ones not yet invented. `963/0/0` is a verdict; `all passed` is not, and neither is `0 failed`. The parser matrix already enforces this at release time (the node configuration asserts skip count 0 exact, the restricted configurations assert an in-band non-zero count) — but the finding that produced this rule was on a pre-matrix run, so the rule applies to EVERY suite run, not only the matrix.
>
> **Removing the offending string is a fix; excluding it is a standing exception that accumulates — the fix for a guard that fires is never to weaken the guard** (panoscribe). When this rule fires — a skip appears, a count comes up short — the corrective action is to remove whatever produced the skip, not to allowlist it, carve out an exception, or otherwise teach the guard to stop looking at it; every carve-out is a permanent reduction in what the guard can ever catch again.

## The PROJECT-CUSTOM markers are load-bearing for DATA, not just for delivery

**Historical (v3.1 to v4.0.x).** Since v4.1.0 the template `CLAUDE.md` carries no `PROJECT-CUSTOM` markers (check 52 asserts none survives; check 39 now only asserts the `.claude/rules/` pointer line), and only `AGENT_TEAM.md` keeps its region (the agent files kept theirs until v5.0, when templates stopped shipping agents). Through v4.0.x, `CLAUDE.md`'s `PROJECT-CUSTOM:BEGIN`/`:END` markers were asserted by consistency check 39. Two independent reasons required them, and only the first is obvious:

1. **Delivery, corrected in v4.0.1 (item 14, re-measured with this repo's own `zz-load-probe.md`).** A `.claude/rules/*.md` file carrying a `paths:` key is delivered only when a tool call touches a file that key matches, and is never present at session or subagent start — that much holds. But a rules file with **no `paths:` key** is not "delivered to nobody": it loads at **every session start**, at the same priority as `CLAUDE.md`, exactly like the PROJECT-CUSTOM region does. So the region is not the *only* always-on channel — `.claude/rules/project.md` (unscoped by design) is a second one. The reason always-on project conventions still belong in `CLAUDE.md`'s PROJECT-CUSTOM region rather than in `project.md` is not delivery — it is that writing the same rule in both places makes it exist twice and drift; `project.md`'s own seeded header says so. Safety rules, prohibitions and tool-selection guidance CAN technically live in an unscoped rules file; the toolkit's convention is to keep them in the region instead, for that single-source-of-truth reason.
2. **Preservation.** The sync server keeps a consumer's region by splicing it into the template, and **the splice happens only when both sides carry the markers**. Measured on a real consumer fixture across 24 runs and two server builds: markers present in the template → a region-only difference round-trips byte-identically in the **working file**; markers **absent** from the template → the consumer's region is dropped from the working file and survives only in `backup_dir`. That holds on both the pre- and post-fix server, so it is a property of the design rather than a bug awaiting a fix.

**Consequence: deleting the markers from the template silently discards every consumer's region on their next sync.** Anyone revisiting the "should CLAUDE.md be fully template-owned?" question needs both reasons in front of them; the delivery argument alone could be answered by a future harness change, and the preservation argument would still stand.

**Known state, worth documenting rather than fixing:** if `BEGIN` is present and `END` is missing, the whole file is replaced and the original goes to `backup_dir` — no crash, no truncation to EOF, but the working file still loses the region.

## Instrument checklist

Every row below was paid for by a real false result during a release. One line each, imperative:

- **Assert the thing under test EXISTS on both sides before comparing them.** A consumer diffed against a lib where the function under test did not exist and read `127` as a verdict on every row — an absent implementation returns a number too.
- **The baseline is the sha you last measured, not the version you happen to have installed.** A consumer flagged three intended narrowings as regressions this way.
- **A probe must inherit the suite's isolation, not just its payload shape.** An ad-hoc rig copied the suite's `session_id` but not its per-case `TMPDIR`; `json_warn_once` dedups per `(key, session_id)` with a marker that never expires, so a stale marker suppressed a warning hours later in an unrelated run. Exit codes stayed correct; only stderr vanished.
- **A control you have to tune to make it pass is not a control.** Four "intact lib" controls were silently broken because the fixture copied one file out of a directory whose contents source each other.
- **A clean result from a fixture that never reaches the code is vacuous.** Two consumers reported reassuring results from trees that do not declare the key under test, so the changed lines never executed. Check that the key is declared and say which rows reached the code.
- **A test whose control matches it exactly has measured nothing.** State the expected difference between test and control before running.
- **Rules delivery is once per context** — a row that reads two matching files and expects two injections fails for the wrong reason.
- **A field recording your HARNESS's own call is not evidence about the library's behaviour.** A rig verifying "the expensive lookup runs only when the cheap comparison is inconclusive" logged `lookup_actually_ran: true` on every case, including the conclusive control — because the harness itself called that function to label the case. Read as evidence it would have contradicted the claim; read correctly it says nothing about it either way. The fix is to instrument the library rather than the harness: a counting wrapper monkeypatched around the function *before* the code under test is invoked, so the count reflects only what the library did (measured: 1 call when inconclusive, 0 when conclusive). **This is the same defect as a check that greps a whole bundle for a string its target merely contains — the assertion names one thing and measures another.**

**Timing, measured, and no cold-cache number is quoted because none worth quoting was measured** — the earlier "~10 s" figure was a cold ceiling divided by a budget and is retracted:

> roughly 3–4 s per `gate-before-merge.sh` invocation on Windows; expect ~0.5 s run-to-run variance, and a multi-harness suite on a cold cache 2–3× that.

**The parser matrix's `EXP_*_SKIP` constants are measurements, not targets.** When the suite grows, derive the new value from the `skip` call sites and record the arithmetic — never raise the constant to whatever the run happened to print.

## Verifying the toolkit repo itself

Three scripts run from the toolkit root. All three are safe to run at any time and none of them write to your project.

| Script | Green means | Red means |
|---|---|---|
| `bash scripts/verify-template-consistency.sh` | the six variants agree on everything that must be identical, every literal a hook greps still exists, and the bootstrap fixtures pass (it invokes `scripts/test-setup-project.sh` as check 27 — the `setup-project.{sh,ps1}` dry-run and real-run paths must agree) | a real regression — fix before committing |
| `bash scripts/test-hooks.sh` | every hook decides correctly on real stdin fixtures, including the must-**not**-block cases | a real regression — fix before committing |
| `bash scripts/verify-user-level-drift.sh` | your live `~/.claude/CLAUDE.md` matches the released reference, `cct@dagonet` is installed and enabled at that release's `VERSION`, no v4.x user-level leftover remains, and every dagonet plugin that `enabledPlugins` enables is installed (the installed optional plugins are listed on an `OPTIONAL PLUGINS` line, information only; a plugin installed at another version is drift even when disabled, and an install record at project scope only counts as installed) | usually just *"you have not synced yet"* — see the polarity note below |

**Probing the merge gate from inside a guarded session blocks itself — that block IS the positive result.** A probe that builds a payload containing the literal `git merge` is matched by the real PreToolUse hook on the command constructing it, not on any merge. The git gates are fail-CLOSED and scan the whole command string on purpose, so that `bash -c "…"` wrapper forms cannot evade them; a false positive on a probe is the accepted price and is itself proof the hook fires. Do not synthesise a payload to "really" test it — a real command, really blocked, with real shas in the message (`BLOCKED: Gate artifact is stale (artifact sha: …, HEAD: …)`) is the better evidence. Where a synthetic probe genuinely is needed, drive the script from outside the session rather than inline in a command string.

**On a repo that commits straight to trunk, the merge artifact is stale most of the time — by construction, and correctly.** `gate-before-merge.sh` accepts `artifact.sha == HEAD` **or** `artifact.tree == HEAD^{tree}`; any commit moves both, a docs-only commit included, because docs are tracked content. The artifact blesses one specific tree and that tree genuinely changed. It costs nothing: the gate only fires on merge-shaped commands, so staleness is invisible until an actual merge, where re-running the gate is exactly the requirement. A path-filtered or docs-excluding tree key would "fix" it by making the gate decide which changes are safe to skip — the one judgement a gate must not make.

**What `gate-before-merge.sh` does to `merge` and `pull` on a protected branch (v3.0.1).** This file is toolkit-internal and has **no downstream equivalent** — no template ships it — so the copy consumers can actually reach is the header comment of `hooks/gate-before-merge.sh` in the installed cct plugin, plus the hook's own block message. Treat what follows as the toolkit reader's summary, and keep the hook's header as the source of truth.

| Command, run while the checkout is on a protected branch | Verdict |
|---|---|
| `git merge --abort` / `--continue` / `--quit` | **allowed, always** — they land nothing new, and a conflicted merge on `main` is exactly the state you must be able to leave |
| `git merge <anything else>`, also `--ff-only` | refused, also with a passed gate |
| **`git pull --ff-only`**, alone or as `git pull --ff-only origin <this branch>` | **allowed: the safe way to catch up** |
| any other `git pull` | refused, also with a passed gate |
| `gh pr merge`, the GitHub merge tools | refused, also with a passed gate |
| a merge after a checkout of a protected branch, in one command | **refused**, see below |
| a merge after a checkout of an unprotected branch | judged on that branch |

- **Why `merge --ff-only` is refused:** it trusts a local reference that anybody can move. `git pull --ff-only` fetches first.
- **Why other pulls are refused:** the check runs before any fetch, so it cannot know what they bring.
- **The full contract** is at the top of `hooks/gate-before-merge.sh`.

**A guard must not read a premise the command it gates can change.** Both git gates resolve the branch with `git branch --show-current`, and both are **PreToolUse** hooks — they run *before* the command. So `git checkout main && git merge feature/x` was evaluated on the feature branch and let an entire unreviewed branch onto `main`; `git checkout main && git push` did the same to `no-push-main.sh`'s no-refspec path. `gate-before-merge.sh` did not merely skip: it fell through to the artifact comparison and ran it under the feature-branch premise, so a fresh artifact made it **pass** — a green receipt for a merge it never checked. A skipped guard leaves no evidence; that one leaves a positive one.

The fix keys on **the checkout's target**, which is an argument in the payload, not ambient state: a branch change that *precedes* a gated clause and names a **protected** branch is refused, one that names an unprotected branch is not, and an unresolvable target (`git checkout -`, `git checkout $VAR`) is refused as cannot-determine. Order is the discriminator, not co-presence — the recommended `gh pr merge …; git checkout main; git pull --ff-only` runs its gated clause first and is unaffected. A push that **names its destination** (`git push origin <branch>`) never consults ambient state at all and is immune by construction. The general rule, worth applying to any new hook: **prefer keying on the payload's arguments; treat every ambient read as something to justify.**

**`bash scripts/probe-a6.sh`** answers the same question about the checkout you are standing in, by feeding the real hook a table of payloads. It **refuses with exit 9** — neither hook verdict — and prints no table when a precondition would make the answer vacuous: not on a protected branch, no `**Gate**` command configured, or `hooks/lib/git-cmd.sh` missing. The last one is the reason the refusal exists: a missing lib makes the gate fail closed on everything, and a probe expecting BLOCKED reads all-blocked as a healthy gate.

**Testing a hook's WARN behaviour by hand: use a fresh `TMPDIR` per case.** `json_warn_once` drops a marker at `${TMPDIR:-/tmp}/claude-hook-warn-<hook>[-<session>]` and suppresses the warning while it is there — keyed on the session id, or for an hour when the payload carries none. That is correct in a session and confusing at a prompt: the second and every later invocation of the same hook prints nothing, which reads like the warning regressed. Run each case with its own `TMPDIR=$(mktemp -d)`, exactly as `check_env` in `scripts/test-hooks.sh` does.

**`test-hooks.sh` in parts.** `TEST_HOOKS_JOBS=10 bash scripts/test-hooks.sh` runs the ranges between the `#@part` lines side by side (`scripts/lib/test-hooks-parallel.sh`) and prints one summed summary line. The default is serial; under `run-gate.sh` it is the processor count, at most 10; on Windows it is always serial. A part sees only the preamble (everything before `#@part 1`) and its own range, so a fixture that two parts use belongs in the preamble, and a section variable such as `H` is set again at the start of a part. A part without a tally, or with `unbound variable` or `command not found` on stderr, fails the run; a row that merely reads a file an earlier part wrote, or calls its function behind `2>/dev/null`, is not caught, so compare the sorted result rows with a `TEST_HOOKS_JOBS=1` run after moving rows across a part.

**`verify-user-level-drift.sh` polarity: the reference leads, the live copy follows.** The script compares the released user level (since v5.0: `CLAUDE.md`, the plugin at `VERSION`, no leftovers) against your `~/.claude/` and **exits 1 whenever they differ**, without judging which side is newer. Immediately after a release that changed `user-level-reference/`, a red run is the *expected* state and simply means the migration steps in `CHANGELOG.md` have not been applied yet — perform them, then re-run and expect green. It is red-by-design in that window; it is not a build failure of the toolkit, and CI does not gate on it. (A `--expect-drift` / WARN mode that would let the two cases be told apart mechanically is a known follow-up, not shipped.)

### Running these unattended

Two shipped artifacts schedule the checks above so drift surfaces without anyone asking.
They are split by what each can *reach*, not by preference:

- **`user-level-reference/routines/toolkit-nightly-check.md`** — a **cloud** routine
  (`/schedule`, or claude.ai/code/routines) that clones this repo daily and runs
  `verify-template-consistency.sh`, `test-hooks.sh`, a stale-reference grep, and a
  `VERSION`-vs-latest-tag comparison. Silent when everything passes; on failure it opens
  or retitles a single GitHub issue `nightly-check: <date>`. A routine sees only the
  clone and its connectors — never `~/.claude`, never uncommitted files.
- **the `retro-review` skill** (`/cct-learning:retro-review [project-dir]`, if `cct-learning` is installed) — the local counterpart,
  covering exactly what a routine cannot see: the per-project retro ledger under
  `~/.claude/projects/<slug>/memory/`, `verify-user-level-drift.sh` against the live
  `~/.claude/`, and sibling checkouts whose `.claude/template-manifest.json` is behind
  this repo's `VERSION`. Run it headless with
  `env -u CLAUDE_CODE_SESSION_ID claude -p "/cct-learning:retro-review" --permission-mode auto` from Task Scheduler or cron
  (from inside a session, the `env -u` stops the nested run deleting that session's cct marker).

## Terminal conditions in a `**Gate**` command

`hooks/run-gate.sh` (in a project: `cct-gate`, which runs the plugin's copy) runs the `**Gate**:` command from `PROJECT_CONTEXT.md` for the current directory's repository, or for the work tree given as its one argument (`cct-gate <absolute worktree path>`; a missing or non-work-tree path is refused with exit 2, never replaced by the current directory), and reports
two kinds of failure. An **ordinary red gate** exits 1 and every layer above it says
"fix the failures and re-run". A **terminal** failure is one that re-running cannot
change — a missing toolchain, an unfilled config, a lockfile that has to be regenerated —
and there "re-run it" is circular advice.

**Your `**Gate**` command can declare a terminal condition itself.** Print your remedy to
stderr, touch the file named by `$RUN_GATE_TERMINAL`, and exit `78`. `run-gate.sh` passes
that 78 through instead of collapsing it to 1, and its terminal branch is deliberately
silent, so *your* remedy stays the last thing on screen.

Ship a preflight as a chained gate — no toolkit file needs editing:

```
- **Gate**: `bash preflight.sh && <your real gate>`
```

```sh
# preflight.sh — chained from **Gate**: bash preflight.sh && <your real gate>
if ! <precondition>; then
  echo "GATE ERROR: <what is wrong>" >&2
  echo "run: <the remedy>"           >&2
  [ -n "${RUN_GATE_TERMINAL:-}" ] && : > "$RUN_GATE_TERMINAL"
  exit 78
fi
```

Four details that are load-bearing:

- **`78` is written as a literal.** The toolkit's own `GC_TERMINAL_RC` is not exported;
  the number is the contract.
- **The touch is what earns the 78.** A gate command that exits 78 *without* touching the
  marker is clamped to 1 on purpose — 78 is `EX_CONFIG` and real programs emit it, so an
  unrelated 78 must not inherit the terminal remedy text. The marker is a claim of
  responsibility, not a number.
- **Only the file's EXISTENCE is contractual; its CONTENT is ignored.** The clamp tests
  `-f` and nothing else, so writing a reason into the marker instead of touching it still
  works — and nothing will ever print what you wrote. Do not use it as a message channel:
  the terminal branch is deliberately silent so *your* stderr lands last, and that same
  silence would swallow anything you put in the file. Your remedy goes to stderr.
  `run-gate.sh` creates the marker's directory with `mktemp -d` and removes it on an `EXIT`
  trap, and it removes any stale marker before your gate command starts — so the path is
  yours to write for the duration of the run, and there is nothing to clean up.
- **Guard the variable with `${RUN_GATE_TERMINAL:-}`** so the same script still works when
  run by hand outside `run-gate.sh`.
- **Print the remedy before exiting.** Nothing downstream will print one for you; that
  silence is the point.

**The cost, stated plainly.** This promotes `RUN_GATE_TERMINAL` from an internal
implementation detail to a **public contract**: it can no longer be renamed or repurposed
freely, and `scripts/verify-template-consistency.sh` now pins its export *above* the line
that runs your gate command. That was accepted because the variable is **already exported
into every gate command's environment** — consumers can depend on it today whether or not
it is written down, and an undocumented dependency is not less of a dependency.

This is also why the proposed `hooks/local/` extension point was **cancelled**: a chained
`**Gate**` already does the job, and the one thing it could not express — the terminal
exit — is expressible with the variable that was already there.

## Backlog discipline (v7.0.0)

A pull request names a backlog item, and you see the state at session start. The hooks are in the table in [`docs/architecture.md`](architecture.md#hooks). `**Task source**` picks the [place](templates.md#task-source-and-backlog-project).

### The session line

```
goal: Win the title | 12 open, 2 in progress, 1 waiting | next: B-12 [p1] Pit stop rule | check: 3 without priority
```

| Part | Means |
|---|---|
| `goal:` | the item titled `Goal: ...` (keep that word for the goal) with priority 1 (on GitHub also the label `goal`). `none, ask the user to set one with /goal` when there is none |
| `open`, `in progress`, `waiting` | unfinished items in each state. The goal is not counted |
| `next:` | the open item with the highest priority from 1 to 3; equal ones by age, in a file by position. `none` if there is none |
| `[p1]` | its priority. A `### Ranked` line without a tag ranks as 3 and shows no tag |
| `check:` | shown only when something is wrong: items without a priority, more than 3 in progress, or one in progress untouched for 2 days |

A title without a priority is never shown: anybody can open an issue. On GitHub a title holding `Goal:` without the label `goal` is shown as `(no goal label) ...`.

| Instead of the line | Means | Do this |
|---|---|---|
| `a full page of open items or more` | 200 issues or 1000 tasks: counts would be wrong | close or drop items |
| `PROJECT_STATE.md has no ### Untriaged/...` | the file lacks a subsection | add the three headings |
| `open-brain project "x": no unfinished items` | nothing open, or the wrong name | check `**Backlog project**`, letter case too |
| nothing | not a synced project, no `Task source`, or the place cannot be read (on GitHub also an ssh host alias as `origin`) | `gh auth status`, or `brain task list` |

### `cct-clean` (v7.6.0)

Without an option it lists, and updates only origin's tracking references (`git fetch --prune`). With `--do` it checks each finished item once more and removes it. A deleted branch is printed with its full id: `git branch <name> <id>` brings it back.

| Under "Yours to decide" | Means | Do this |
|---|---|---|
| `3 commit(s) not in main` | work that is not merged | merge it, or delete the branch yourself |
| `already in main, still on origin` | merged, or a long-lived branch such as `develop` | delete it on GitHub if it is finished |
| `changed or untracked files` | work that is not committed | commit it, or remove it yourself |
| `ignored files: .env` | files Git does not know. Caches and build output do not count | save what you need, then remove the worktree yourself |
| `another repository or worktree is inside it` | also a submodule | look into it |
| `files marked skip-worktree or assume-unchanged` | Git hides changes in them | look at them |
| `a program is running in it` | a terminal or a session is open there | close it |
| `locked` | an agent is at work, or somebody locked it | wait, or `git worktree unlock` |
| `its folder is missing` | deleted by hand, or a disk is not mounted | mount it, or `git worktree prune` |
| `finished, but you are in it` | no command can remove the folder it runs in | switch to the trunk, or run `cct-clean` in another checkout |
| `no branch is checked out`, `its state cannot be read` | nobody can tell whether it is finished | look into it |
| `4 untracked files not changed for more than 7 days` | files that Git does not have | commit, ignore or delete them. Until then the line at session start stays |
| `stash@{0}` | changes put aside | `git stash pop`, or `git stash drop` |

- **Squash and rebase merges** are found through `gh`. Without it they show as not merged.
- **A mirror clone** is refused: a fetch there would overwrite local branches.
- **The line at session start** only counts and asks no network, so `cct-clean` may list something it counted as finished.

### Refusals of the item check

The message starts `BLOCKED: backlog-item-check:`. A merge also passes the [merge check](#merge-consent-v740) first.

| Refusal says | Place | Do this |
|---|---|---|
| no usable `Task source` | any | set one of the three values |
| the PR body names no item | GitHub | add `Closes #12`, or a line `Item: none` |
| closes no open issue of this repository (merge) | GitHub | put `Closes #12` with an open issue in the body, or `Item: none` |
| would close issue #12, the goal (merge) | GitHub | take its closing keyword or link out, name the issue the work belongs to |
| cannot read issue #12, which this merge closes (merge) | GitHub | `gh auth status`, retry, or merge yourself |
| changes no document | any | update the document it affects, or add a line `Docs: none, <reason>` of two words or more to the text |
| moves no backlog item | file | move the item into `### Done` in this pull request, or commit `Item: none` |
| has no `## Backlog` with the subsections | file | add the three headings, commit `Item: none` |
| no commit names its open-brain item | open-brain | add the trailer `Item: <id>`, or `Item: none` |
| holds something that is not an item id | open-brain | one id per `Item:` line |
| no open-brain item `<id>` in this project | open-brain | `brain task list`, name one that exists |
| is finished | open-brain | name an unfinished item, or open a new one |
| is the goal | open-brain | name the item the work belongs to |
| cannot read the backlog, so a merge waits | open-brain | check `brain task list`, retry, or merge yourself |
| no base branch, or does not exist locally | any; on GitHub only without a `Docs: none` line | `git remote set-head origin -a`, or `git fetch` |
| checkout is on another branch, or push first | any; on GitHub only without a `Docs: none` line | run from the pushed branch of the pull request |
| cannot read the diff, commits or trailers | any; on GitHub only without a `Docs: none` line | run from the pull request's own checkout |
| `gh pr` must be one plain command, or `--body-file` | any | run `gh pr create --body-file F` alone |
| the title holds a flag-shaped word | any | reword: no word starting with `-` |
| a flag has no value, or is given twice | any | give each flag once, with a value |
| cannot read the body file, or its path holds `$`, a glob or `~` | any | pass a plain path to an existing file |
| not a branch name, or detached HEAD | any; on GitHub only without a `Docs: none` line | pass `--base <branch>`, check out the branch |
| not inside a git checkout, or names no repository | any | run from the checkout; give `owner` and `repo` |
| payload, command or tool input cannot be read, no JSON parser, unknown tool | any | re-run it; install node, python3 or jq |
| a hook library is missing or corrupt | any | run `/cct:sync-template` step 6b |
| auto-merge, or a `gh` merge | any | use `merge_pull_request` ([merge check](#merge-consent-v740)) |

- **On a GitHub merge** the list of issues comes from GitHub, not from the text: a keyword in code does not count, a linked issue does. `Item: none` does not allow closing the goal. A closing keyword in a commit message is not seen.
- **Item trailers** go in the last paragraph of a commit message.
- **`Item: none`** is for trivial work and template syncs.
- **A change to `PROJECT_STATE.md` only** needs no item (file).
- **open-brain cannot be read on create:** the pull request is created, with a note that the item was not checked.

### After an agent's merge (open-brain)

`hooks/backlog-finish.sh` sets the named items to `done`. It sees only merges by an agent: after a merge on the website, tell the agent, or set the item yourself. It never blocks. If it says `backlog-finish: ...` (an item could not be set, the merge's answer could not be read, or the pull request has 100 commits or more), set the item yourself:

```
brain task set T-12 --status done
```

GitHub closes the issue through `Closes #12`. The file is updated by the pull request itself.

### Other parts

- **The follow-ups note** (`hooks/agent-result-notes.sh`) fires on a reviewer or tester report with a `Follow-ups:` line followed at once by a `- ` line.
- **To probe the item check,** feed it a payload on stdin as `scripts/test-hooks.sh` does. Never create a real pull request to see whether it fires.
- **Counters.** `scripts/self-review-count.py` counts `backlog_item_none` (a lower bound: body files are not visible), `followups`, and `backlog_refusals` as `<mode>/<reason>`, with mode `file`, `issue`, `brain` or `other`.

## Merge consent (v7.4.0)

Type `/cct:merges status` in the project. It names the project and says whether consent is on. A refused agent merge says why:

| Refusal says | It means | Do this |
|---|---|---|
| no merge consent | the switch is off on this machine | merge yourself, or type `/cct:merges on` |
| no usable origin address | the project cannot be identified | set `origin` |
| `origin/HEAD` is not set | the trunk is unknown | `git remote set-head origin -a` |
| cannot read from origin, or the base | no network, or `gh` is missing, signed out or too old | `gh auth status`, then retry |
| not the trunk | the pull request targets another branch | retarget it, or merge yourself |
| another repository, or another commit | wrong checkout, or unpushed work | merge from the pull request's checkout, all pushed |
| does not contain the newest trunk | the trunk moved | rebase, gate, push |
| no passed gate | this exact commit was not tested | `cct-gate` |
| needs a `**Gate**` command | `PROJECT_CONTEXT.md` names none, on the trunk or here | merge yourself, or add one |
| no approving review | the reviewer has not approved this change, or judged it against an old trunk | `git fetch`, then `cct:code-reviewer` on the pushed commit |
| always goes to the user | an always-ask path changed | merge yourself |
| `gh` merge, `--admin` or auto-merge | agents may not use these | use `merge_pull_request` |
| name the commit you merge | the call lacks `expectedHeadSha` | repeat it with the commit the text names |

`.claude/git-guard-off` does not open a pull request merge. The backlog item refusals are under [Backlog discipline](#backlog-discipline-v700).

## Codex (v7.3.0)

The guards also run under OpenAI Codex. Two parts belong to it:

- **`hooks/codex-context.sh`** (SessionStart) prints `CLAUDE.md`, `.claude/project-instructions.md` and the unscoped `.claude/rules/*.md` as session context, only when the payload is Codex's. Silent under Claude, never blocks.
- **The Codex launcher** (`hooks/codex-launch.py`) is called by the one machine-level `hooks.json` and runs the plugins' own registrations. A tool call that a rule refuses leaves as exit 2 with the reason on stderr.
- **Which script applies** is `scripts/lib/codex-guards.txt`; consistency check 90 requires one line per registered hook script, and every `applies` line a `codex: <script> ...` row in `scripts/test-hooks.sh`. A `not enforced in Codex yet` line is a named gap (see the CHANGELOG's v7.3.0 section).
- **Drift:** `scripts/verify-user-level-drift.sh` runs a Codex section only on a machine with `codex`. Absent or different machine-level `hooks.json` is drift, because then no Codex rule runs at all.
- **Live smoke (release owner, once per release, user's go):** in a throwaway folder, one `codex exec` with the installed plugins and without `--dangerously-bypass-hook-trust` must block a marked command. Also check that a resumed session does not get its context twice, that the context arrives after a compaction, and that a full-size context arrives intact.

## For the release owner

**Keep the toolkit checkout on the tagged commit for as long as any consumer may be syncing; never switch its branch during a consumer sync.** `template_compute_status` resolves against the checkout's HEAD, not against any tag, so a checkout moved to a docs branch mid-sync makes the manifest record an untagged commit as `lastSynced` even when every file hash still matches the tagged build (`sync-template`'s v3.0.4 pre-step catches this — stops in case 4, rewrites to the tag commit in case 2 — but the safer fix is not to create the condition; penumbra).

If the checkout does drift onto a docs-only descendant of the tag, the skill's pre-step now recovers the correct label for the consumer by rewriting `lastSynced` to the tag commit when the tracked tree is unchanged — **do not rely on that as a substitute for keeping the checkout on the tag.** It only recovers a tree-identical drift; a checkout that has moved onto a commit carrying real template changes past the tag has no such rescue, and stays on the honest-but-unlabeled path.

**Run `bash scripts/plugin-smoke.sh` before each release; it is not in the gate.** Since v7.0.0 it has a row 11 for the slim core: a nested `claude -p --plugin-dir <checkout>` with `cct` alone and no optional plugin. The row reads every command registered in `hooks/hooks.json` first (at least five, none naming a script that moved to `cct-guards`, `cct-learning` or `cct-jev`, each script present), then runs one command in a scratch repo and fails if the session stream names a moved script. It makes real model calls, so it runs at release, not per commit.

**After a live update, open a fresh session and run `/status`.** It must list no broken agent, skill, command or output-style file and no never-matching hook matcher (Claude Code 2.1.327); if it lists one, the update is not done.

## Troubleshooting

**CLAUDE.md not loaded**
Check that you opened Claude Code in the correct project directory. CLAUDE.md must be at the project root.

**MCP tools fail**
Run `claude mcp list` to confirm registered servers. See [`../mcp-servers/HOWTO.md`](../mcp-servers/HOWTO.md) for installation and configuration details.

**Every tool call is refused with `BLOCKED: the cct plugin is not active in this session`**
The project's plugin-off guard found no session marker: the cct plugin is not installed, not enabled, or was installed after the session started. Install it (`/plugin marketplace add dagonet/claude-code-toolkit`, `/plugin install cct@dagonet`; slash commands still work in the locked session), then restart the session.

**`cct:` agents missing**
The agents ship in the cct plugin, not in the project. Check `/plugin` for `cct@dagonet`. A project's own `.claude/agents/<name>.md` sits beside `cct:<name>` and never replaces it.
