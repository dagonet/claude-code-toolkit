# claude-code-toolkit — Project State

## Now

- **Goal:** projects that stay in order and follow the user's goal (B-48).
- **Done:** v7.4.0 (B-43) and v7.5.0 (B-44, B-47), released and installed on the Linux server. Open there: the first live merge by an agent and the first live `/goal`.
- **Current step:** the user tries the goal and the merge consent live. The self-review for v7.4.0 to v7.7.0 is written.
- **Next step:** the Windows tests, then the installation on the PC.
- **Waits for the user:** the data folder of this project and the inventory of both machines; ten untracked notes from October in the server's checkout; the open items 3 to 10 of the self-review of 2026-12-27, which also sorts the 18 older ones.

## Backlog

### Untriaged

### Ranked

- B-48 [p1] [2026-12-26] Goal: projects that stay in order and follow the user's goal
  Text: projects that stay in order and work towards the user's goal, in four small releases: `docs/plans/2026-12-26-order-and-goal-plan.md`.
- B-55 [p2] An archive for data (v7.8.0): one place per machine, for example a NAS; moved data stays in the index; a line when the drive gets full
- B-21 [p4] sync-template SKILL.md: a placeholder-sweep hit in a once-class file the project already held gets "Fill it or delete the line" and "NEVER edit a once-class file the project already holds" at the same time (seen in the v7.1.0 review; older than v7.1.0)
- B-23 [p4] Retro counter: `BLOCKED_TEXT_RE` has no word boundary, so `UNBLOCKED: x` matches (seen while building B-7)
- B-29 [p4] Plugin `bin/` folder: `claude plugin validate` (Claude Code 2.1.336 and later) warns that claude.ai refuses a plugin with files in `bin/`, and `--strict` fails on it; cct ships `bin/cct-gate`. Terminal sessions load the plugin unchanged. Decide before any publication on claude.ai; `--strict` also fails on the missing marketplace description and on the root `CLAUDE.md` (measured 2026-12-11 on 2.1.345)
- B-30 [p4] User-level `CLAUDE.md`: "If `cct-guards` is installed, `read-size-gate` caps a `Read` at 500 lines" leaves out that the hook is project-class and steps aside in a repo without `.claude/template-manifest.json` (measured 2026-12-11: a 600-line read in the toolkit checkout was not capped), and its `Sub-Agent Model Choice` sentence "otherwise it inherits the orchestrator's" is no longer what happens on a machine with the plugin (the spawn is refused)
- B-31 [p4] Jev router in auto mode: like the model floor before B-28, it returns `updatedInput` with no decision, so under auto mode's server-side check every routed spawn is refused once and has to be sent again (121 such refusals on typed agents, 2026-11-03 to 2026-11-25); routing is off on both machines
- B-32 [p4] Model floor wording that v7.2.0 left as it is: the `**Subagent default model**` comment in `templates/*/PROJECT_CONTEXT.md` still says a spawn "gets" that model (it is the model the refusal names; once-class and size-capped, so it needs a release that re-measures the column), and `AGENT_TEAM.md` line 58 names only general-purpose and the built-ins although an agent file with no `model:` or `model: inherit` is refused too (seen in the v7.2.0 whole-branch review)
- B-33 [p4] Hook suite on Windows: the row `S4 -C: 16 KB quoted path is protected in under 2 s` fails by chance on Git Bash (3175 ms in the v7.2.0 run; 1214 to 2985 ms in five more timings on the idle PC), because the timed call starts a subshell, `timeout`, `bash` and `awk` and those starts alone take about that long there; choose the bound from a measurement of the old quadratic loop, or time the work without the process starts (row added in 6713c7b; `hooks/lib/git-cmd.sh` unchanged since v7.1.0)
- B-36 [p4] Self-review counter: review follow-ups: `measures()` copies the keys of `hook_blocks`, `jev`, `toolkit_use` and `notes` from a hand-made shared file into row labels unchecked, and likewise the `kind` of `correction_kinds` and the `claude_code_versions:` header line (the new keys are checked for shape: a name, never a path or free text; a single word still passes); a single-word name from a hand-made file still passes into the `start_models`, `starts_above`, `step_ups` and `tokens_by_agent` type labels and into the `counter versions:` line (possible fix: accept only `other`, `unknown`, the built-in agent names, the names the toolkit ships and `project-local <a toolkit bare name>`, and a version-shaped `counter_version`); `num()` lets a negative count through; the quoting refusal of the shared git library names no hook, so in the numbered record form it counts under the shared `other`, and nothing pins the library's wording to the counter's row for it; refusal-call forms in the hooks that the self-test's patterns do not read; `file_model()` does not handle a byte-order mark or a model written as `opus[1m]`; the self-test pins the backlog refusal texts but not their modes
- B-37 [p4] Drift probe and Codex: `scripts/verify-user-level-drift.sh` checks the Codex side on every machine that has the `codex` CLI, so a machine where the toolkit's Codex setup is not wanted never reaches 0 drift (the PC, 2026-12-26). Give it a way to say "Codex deliberately not set up"; a setup that is half there must stay drift
- B-38 [p4] Drift probe leaves a `cct-codex-hooks-*.json` in the temp folder on each run where the machine-level Codex hooks file is absent or differs (it calls `codex-setup.py --print-root-steps`, which writes the file for the printed copy command). The probe should compare without leaving a file and name the command that writes it (seen on the PC, 2026-12-26)
- B-39 [p4] `now-brief` is not enforced in Codex: the SessionStart source after a compaction is unmeasured there (only `startup` was seen). Measure it in a live Codex session, then turn its line in `scripts/lib/codex-guards.txt` into `applies` with a same-verdict test row, or write down why it stays off
- B-40 [p4] `enforce-delegation` compares a path with the repo root case-sensitively (only the drive letter of an `apply_patch` path is folded), so on a case-insensitive filesystem a path in another letter case counts as outside the repo and passes. Fold only where the filesystem does
- B-42 [p4] Moving the Codex plugins to a new release is not documented: `codex-setup.py` does not replace an existing `dagonet` marketplace entry, so a changed source needs `codex plugin marketplace remove dagonet` before the setup (done by hand on the Linux server, 2026-12-23; the cached plugins survived the removal). Measure whether `codex plugin marketplace add` accepts a `#v<version>` pin, then write the recipe or let the setup do it
- B-49 [p4] Shorten `skills/sync-template/SKILL.md` (257 KB, 230 lines over 400 characters). It steers a dangerous process, so it is a piece of work of its own, with a real sync as its test. Its number in consistency check 91 goes down with it
- B-50 [p4] The templates do not pre-approve `cct-clean` and `cct-data`, so Claude may ask before it runs them. Whether `cct-clean --do` and `cct-data --clean` may run without a question is the user's decision (found in the v7.6.0 review)
- B-51 [p4] `bash <path>/cct-clean` is refused by `backlog-item-check`, which reads the script and finds the words for listing merged pull requests. Started by its name it runs (found 2026-12-27)
- B-54 [p4] `enforce-agent-contract` lets a bold `**Gate:**` with nothing behind it pass (review of B-53)
- B-8 [p5] (parked: with related work) Backlog guard edge cases: B-03 vs B-3, an open copy under an unlisted subsection counts as moved, a glob in the verb, a setsid gh child outlives `timeout 3`, the mawk title cap counts bytes
- B-9 [p5] (parked: with related work) Contract notes: an indentation-trimmed contract passes with no note; the tester template line fires an empty note; one missing pin row
- B-13 [p5] (parked: with related work) Windows suite counts 7412 assertions vs Linux 7413: one skip differs on Git Bash, not traced
- B-14 [p5] (parked: with related work) Installer: no regression row for the marketplace-already-present path
- B-20 [p5] (parked: with related work) Leftovers of B-10 and B-12, left open on purpose in v7.1.0: `jev_ctl.py status` prints "routing spawns in this checkout: no" in the toolkit checkout when `CLAUDE_PLUGIN_ROOT` is unset; a crashed session's marker after a `cct-jev` uninstall lets the model floor step aside with no router; the RETRO step in the template `CLAUDE.md` reads as always-on (a template change, which v7.1.0 avoids)

### Done

- B-53 `enforce-agent-contract` accepts concerns below the word `Concerns:`, as the agent files ask for them (v7.7.0)
- B-52 This repository runs `enforce-agent-contract` and `goal-note`, so that an approving review is recorded and a typed `/goal` reaches the backlog here; check 92 names project hooks it leaves out (v7.7.0)
- B-46 Data and short texts: one data folder per project with `cct-data`, an inventory per machine, length limits for answers, pull requests and documents (v7.7.0)
- B-45 Order in the project: one line at session start and `cct-clean` for finished branches and worktrees; a docs answer in every pull request; readable documents, 42 old plans removed (v7.6.0)
- B-47 `no-push-main` also refuses the GitHub MCP tools that write to a protected branch directly (push_files, create_or_update_file, delete_file) (v7.5.0)
- B-44 Backlog that follows the goal: `/goal` creates and sorts the items; one set of rules for the project file, GitHub issues and open-brain; one line at session start; a pull request names its item in all three places (v7.5.0)
- B-43 Merge consent per project: `/cct:merges on`, typed by the user, lets an agent merge a pull request alone when the gate, the review, the newest trunk and the ask paths allow it; the hook suite runs in ten parts (v7.4.0)
- B-41 `deny-claude-md-writes` asks the filesystem whether the edited file is the root `CLAUDE.md`, so a write through a symlinked folder, from a session opened in one, or through a symlinked `AGENTS.md` is refused (v7.4.0)
- B-34 Self-review counter counted a resumed session's sub-agent records twice: a record counts once per project (the largest file of that name), and the 2026-12-11 report carries a dated correction block (v7.2.1)
- B-35 Self-review counter batch: starts above the agent type's own model, `agent_calls` labels, hang shapes by reason, project-local agent names, cache writes, tokens by agent type, the machine-load refusal, typed user rows, more backlog-check reasons (v7.2.1)
- B-28 Model floor in auto mode: `hooks/model-floor.sh` refuses a model-less spawn (exit 2, one stderr line naming the project default) instead of rewriting it, since auto mode refuses a changed call; the Jev router's same problem is B-31 (v7.2.0)
- B-26 Coder agents and the team template: commit first, then run `cct-gate` on that commit; a coder that does not merge runs it after its final commit or tells the merger to (v7.2.0)
- B-27 Worktree wording in the six agent files and the team template shrinks to what Claude Code 2.1.345 still refuses (git aimed at the shared checkout); lead sessions are told where a coder's worktree lives (v7.2.0)
- B-24 sync-template SKILL.md: the "Already in sync" passage names the closing steps a sync with no changed file still owes (v7.2.0)
- B-22 sync-template SKILL.md: the "Already in sync" shortcut no longer finalizes without step 6b (v7.2.0)
- B-25 sync-template SKILL.md: the hook probe takes the plugin copy the skill was loaded from, and the `Gates:` line names the copy probed (v7.2.0)
- B-18 Once-class lines: the sync offers the changed lines of a once-class file (`PROJECT_CONTEXT.md`) that the project still holds in their old form, adopt or skip (v7.1.0)
- B-7 Retro counter: the question flag is reset after a typed user row; two-sided fixtures pin the rows (v7.1.0)
- B-12 Model ladder: at fable, stop and tell the user; the Jev skill names the review floor difference; the other leftovers were already fixed or moved to B-20 (v7.1.0)
- B-10 Plugin split: check 88 strips table lines only and prints one line per missing file; check 76 guards every plugin with skills; the other leftovers were already fixed or moved to B-20 (v7.1.0)
- B-6 deny-hang-shapes: a quoted `sed -n` range rewrite and a literal `SEDN` word are refused in a cd chain (v7.0.1)
- B-15 Backlog check: the refusal for a PR title word starting with `-` says to write "to" instead of "->"; the sync title reads `vX to vY` (v7.0.1)
- B-16 sync-template SKILL.md: advice for a GitHub 5xx on PR creation after the push (v7.0.1)
- B-11 sync-template SKILL.md: sample `Gates:` lines without a hook count, node-only hooks listed by plugin, every scanned kind listed (v7.0.1)
- B-19 Backlog check: the base-shape refusal says the `Item: none` trailer must sit in the last paragraph of the commit message (MM-Agent report, 2026-11-27) (v7.0.1)
- B-17 Gate artifact 24 h window expired during a ~1-day GitHub outage: closed without a change (re-run the gate; a longer window would weaken the merge check)
- B-5 Docs consistent with v7.0.0 (README, AGENTS.md, docs/, MCP plugin setup)
- B-1 v7.0.0 release (PR #221)
- B-2 Model ladder (cheap-first model choice, step-up note) (PR #221)
- B-3 Backlog discipline (PR #221)
- B-4 Plugin split (slim core) (PR #221)
