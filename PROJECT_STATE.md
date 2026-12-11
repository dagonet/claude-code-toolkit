# claude-code-toolkit — Project State

## Now

v7.1.0 (B-18, B-7, B-12, B-10) is released (PR #227) and live on agent-host-1 and the PC (drift 0). v7.2.0 (B-28, B-26, B-27, B-24, B-22, B-25) is being built: the model floor refuses instead of rewriting, and wording fixes from consumer feedback. Ranking by the user, 2026-12-11, from the self-review of that day; the counter batch (its items 1, 2, 8, 9, 10) and the Windows search (item 7) follow.

## Backlog

### Untriaged

- B-21 sync-template SKILL.md: a placeholder-sweep hit in a once-class file the project already held gets "Fill it or delete the line" and "NEVER edit a once-class file the project already holds" at the same time (seen in the v7.1.0 review; older than v7.1.0)
- B-23 Retro counter: `BLOCKED_TEXT_RE` has no word boundary, so `UNBLOCKED: x` matches (seen while building B-7)
- B-29 Plugin `bin/` folder: `claude plugin validate` (Claude Code 2.1.336 and later) warns that claude.ai refuses a plugin with files in `bin/`, and `--strict` fails on it; cct ships `bin/cct-gate`. Terminal sessions load the plugin unchanged. Decide before any publication on claude.ai; `--strict` also fails on the missing marketplace description and on the root `CLAUDE.md` (measured 2026-12-11 on 2.1.345)
- B-30 User-level `CLAUDE.md`: "If `cct-guards` is installed, `read-size-gate` caps a `Read` at 500 lines" leaves out that the hook is project-class and steps aside in a repo without `.claude/template-manifest.json` (measured 2026-12-11: a 600-line read in the toolkit checkout was not capped)
- B-31 Jev router in auto mode: like the model floor before B-28, it returns `updatedInput` with no decision, so under auto mode's server-side check every routed spawn is refused once and has to be sent again (121 such refusals on typed agents, 2026-11-03 to 2026-11-25); routing is off on both machines

### Ranked

- B-28 [in progress] (v7.2.0) Model floor in auto mode: auto mode's server-side check refuses an Agent call whose input a hook changed after the review ("a hook changed this call's input after auto mode reviewed it"), so every floored spawn costs a refused call and a repeat, and about one in five was not repeated soon after (210 refusals, 2026-11-03 to 2026-11-25; reproduced on Claude Code 2.1.345). The hook refuses a model-less spawn with a message that names the project default, and no longer rewrites the call
- B-26 (v7.2.0) Coder agents: the gate sentence says "immediately before the merge call" and has no rule for a coder that hands the merge on; coders ran the gate before their last commit, so the pass record named an older commit (consumer feedback, 2026-12-05)
- B-27 (v7.2.0) Worktree sentence in six agent files: Claude Code 2.1.337 and 2.1.345 fixed refusals in worktree sessions; shorten the sentence to what a probe on 2.1.345 still shows refused, and tell lead sessions that a coder's worktree lives where the harness puts it and holds the branch until it is removed (consumer feedback, 2026-12-05)
- B-24 (v7.2.0) sync-template SKILL.md: the "Already in sync" shortcut says "finalize" but not which closing checks a manifest-only sync still owes; a consumer skipped the hook probe, the drift check and the pre-push check on its own judgment (consumer feedback on its v7.1.0 sync, 2026-11-30; related to B-22)
- B-22 (v7.2.0) sync-template SKILL.md: the "Already in sync" shortcut finalizes without step 6b, although the Rules forbid a finalize without it (seen in the v7.1.0 review; older than v7.1.0)
- B-25 (v7.2.0) sync-template SKILL.md: the no-push-main probe takes the plugin's hooks from the newest cached cct copy (`ls -d .../cct/*/hooks | sort -V | tail -n 1`), which is a cached but not installed version on a host that holds a newer copy; reading the installed version from `claude plugin list` would probe the copy that runs (consumer feedback on its v7.1.0 sync, 2026-11-30)
- B-8 (parked: with related work) Backlog guard edge cases: B-03 vs B-3, an open copy under an unlisted subsection counts as moved, a glob in the verb, a setsid gh child outlives `timeout 3`, the mawk title cap counts bytes
- B-9 (parked: with related work) Contract notes: an indentation-trimmed contract passes with no note; the tester template line fires an empty note; one missing pin row
- B-13 (parked: with related work) Windows suite counts 7412 assertions vs Linux 7413: one skip differs on Git Bash, not traced
- B-14 (parked: with related work) Installer: no regression row for the marketplace-already-present path
- B-20 (parked: with related work) Leftovers of B-10 and B-12, left open on purpose in v7.1.0: `jev_ctl.py status` prints "routing spawns in this checkout: no" in the toolkit checkout when `CLAUDE_PLUGIN_ROOT` is unset; a crashed session's marker after a `cct-jev` uninstall lets the model floor step aside with no router; the RETRO step in the template `CLAUDE.md` reads as always-on (a template change, which v7.1.0 avoids)

### Done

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
