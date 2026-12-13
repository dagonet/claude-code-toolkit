# claude-code-toolkit — Project State

## Now

v7.2.0 (B-28, B-26, B-27, B-24, B-22, B-25: the model floor refuses instead of rewriting, and wording fixes from consumer feedback) is released (PR #229, 2026-12-13) and live on agent-host-1 (drift 0); the PC still runs v7.1.0 until its install is approved there. Next, by the user's order of 2026-12-11: v7.2.1, the self-review counter (B-35, and B-34 found while preparing it), then the Windows search (item 7 of the self-review of 2026-12-11).

## Backlog

### Untriaged

- B-21 sync-template SKILL.md: a placeholder-sweep hit in a once-class file the project already held gets "Fill it or delete the line" and "NEVER edit a once-class file the project already holds" at the same time (seen in the v7.1.0 review; older than v7.1.0)
- B-23 Retro counter: `BLOCKED_TEXT_RE` has no word boundary, so `UNBLOCKED: x` matches (seen while building B-7)
- B-29 Plugin `bin/` folder: `claude plugin validate` (Claude Code 2.1.336 and later) warns that claude.ai refuses a plugin with files in `bin/`, and `--strict` fails on it; cct ships `bin/cct-gate`. Terminal sessions load the plugin unchanged. Decide before any publication on claude.ai; `--strict` also fails on the missing marketplace description and on the root `CLAUDE.md` (measured 2026-12-11 on 2.1.345)
- B-30 User-level `CLAUDE.md`: "If `cct-guards` is installed, `read-size-gate` caps a `Read` at 500 lines" leaves out that the hook is project-class and steps aside in a repo without `.claude/template-manifest.json` (measured 2026-12-11: a 600-line read in the toolkit checkout was not capped), and its `Sub-Agent Model Choice` sentence "otherwise it inherits the orchestrator's" is no longer what happens on a machine with the plugin (the spawn is refused)
- B-31 Jev router in auto mode: like the model floor before B-28, it returns `updatedInput` with no decision, so under auto mode's server-side check every routed spawn is refused once and has to be sent again (121 such refusals on typed agents, 2026-11-03 to 2026-11-25); routing is off on both machines
- B-32 Model floor wording that v7.2.0 left as it is: the `**Subagent default model**` comment in `templates/*/PROJECT_CONTEXT.md` still says a spawn "gets" that model (it is the model the refusal names; once-class and size-capped, so it needs a release that re-measures the column), and `AGENT_TEAM.md` line 58 names only general-purpose and the built-ins although an agent file with no `model:` or `model: inherit` is refused too (seen in the v7.2.0 whole-branch review)
- B-33 Hook suite on Windows: the row `S4 -C: 16 KB quoted path is protected in under 2 s` fails by chance on Git Bash (3175 ms in the v7.2.0 run; 1214 to 2985 ms in five more timings on the idle PC), because the timed call starts a subshell, `timeout`, `bash` and `awk` and those starts alone take about that long there; choose the bound from a measurement of the old quadratic loop, or time the work without the process starts (row added in 6713c7b; `hooks/lib/git-cmd.sh` unchanged since v7.1.0)
- B-34 Self-review counter counts a resumed session's sub-agent records twice: Claude Code puts hard links to the earlier session's `subagents/agent-*.jsonl` files into the resumed session's folder, and `scripts/self-review-count.py` reads every folder. Measured 2026-12-13 on agent-host-1 for the window 2026-11-28 to 2026-12-11: 1,655 starts counted against 870 distinct records and 879 Agent calls; sub-agent tokens 13.8 bn counted against 7.1 bn once per record; main-session tokens repeat by about 1 % (message ids copied into a resumed transcript). The Linux hook-refusal rows are doubled too, because most refusals happen inside sub-agents (`deny-hang-shapes` 1,376 counted against 730). The Linux start, sub-agent token, cost and refusal figures of `docs/self-review/2026-12-11.md` and its items 1, 2, 8, 9 and 10 rest on the doubled counts; the Windows column shows no such gap

### Ranked

- B-35 Self-review counter batch (items 1, 2, 8, 9 and 10 of the self-review of 2026-12-11; the user's order of that day): starts on a model above the agent type's own, the `agent` rows labelled as calls, `deny-hang-shapes` refusals by reason, project-owned agents in a row of their own, cache writes in the token rows, tokens by agent type, the machine-load refusal in a row of its own, and the number of typed rows the correction filter looked at
- B-8 (parked: with related work) Backlog guard edge cases: B-03 vs B-3, an open copy under an unlisted subsection counts as moved, a glob in the verb, a setsid gh child outlives `timeout 3`, the mawk title cap counts bytes
- B-9 (parked: with related work) Contract notes: an indentation-trimmed contract passes with no note; the tester template line fires an empty note; one missing pin row
- B-13 (parked: with related work) Windows suite counts 7412 assertions vs Linux 7413: one skip differs on Git Bash, not traced
- B-14 (parked: with related work) Installer: no regression row for the marketplace-already-present path
- B-20 (parked: with related work) Leftovers of B-10 and B-12, left open on purpose in v7.1.0: `jev_ctl.py status` prints "routing spawns in this checkout: no" in the toolkit checkout when `CLAUDE_PLUGIN_ROOT` is unset; a crashed session's marker after a `cct-jev` uninstall lets the model floor step aside with no router; the RETRO step in the template `CLAUDE.md` reads as always-on (a template change, which v7.1.0 avoids)

### Done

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
