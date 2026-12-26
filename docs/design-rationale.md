# Design rationale — why the template files say what they say

> Describes the pre-v5 layout (project-level agents and hook registrations); since v5.0 the `cct` plugin carries them.

This is the reasoning record for the toolkit's template files (the toolkit itself is a template repository that bootstraps a Claude Code configuration into a project; see the README). The operative files (`CLAUDE.md`, `AGENT_TEAM.md`) carry
**facts and instructions only**. Every "why" lives here, keyed by file and
section, so an instruction can be short and its reasoning can still be found.
Check 35 in `scripts/verify-template-consistency.sh` enforces the byte budget
that makes this split necessary.

## Byte table — `templates/<variant>/CLAUDE.md`

Measured at `bf436dc` (before) and after the v3.1 diet (this commit):

| variant | before (bytes) | after (bytes) |
|---|---|---|
| general | 11,649 | 6,143 |
| dotnet | 11,899 | 6,140 |
| dotnet-maui | 11,938 | 6,139 |
| rust-tauri | 12,583 | 6,139 |
| java | 12,232 | 6,135 |
| python | 12,258 | 6,139 |

At v4.0.3 (2026-09-19, `wc -c`): general 6,143 · dotnet 6,140 · dotnet-maui 6,139 · rust-tauri 6,141 · java 6,135 · python 6,139 — within 1–9 B of the cap, which is what a ratchet looks like when it holds.

At v4.1.0 (2026-09-19, `wc -c`, measured by Task 3): general 6,114 · dotnet 6,111 · dotnet-maui 6,110 · rust-tauri 6,112 · java 6,106 · python 6,110 — every variant **−29 B** from v4.0.3, not a ratchet violation: the PROJECT-CUSTOM region block and the lines 3–4 blockquote left (−16 B net, once the rewritten context-mode sentinel line and a dropped blank line are counted — see "PROJECT-CUSTOM region" below), and the delegation write-surface enumeration on line 32 dropped `` `CLAUDE.md` `` (−13 B, R-L) since `CLAUDE.md` is no longer PO-writable under manifest v4 at all. Headroom widened to 30–38 B per variant.

Budget: `BUDGET_CLAUDE_MD = 6144` (`scripts/verify-template-consistency.sh`).
For the non-`general` variants, language-specific overflow (agent-fallback
detail, build/test/debugging conventions, and — for `rust-tauri` — the
frontend build commands and directory overview) moved into the matching
`.claude/rules/*.md` file(s), which load only on a matching-path touch, not
every turn.

## CLAUDE.md

### Session Bootstrap

The step list keeps only the four load-on-demand triggers for `AGENT_TEAM.md`
as one line each. Cut to the rationale file:

- **Clause (d) history.** A load-on-demand doc is only as good as its trigger
  list: a reader who asked "which agents cannot commit?" once concluded the
  answer existed nowhere, while it sat in `AGENT_TEAM.md` under *CRITICAL:
  Sub-Agent Tool Limitations*. From outside, a missing trigger and a missing
  document are indistinguishable — hence clause (d) covers "editing a file
  naming an agent" broadly rather than listing specific files.
- **Why no line count is given for `AGENT_TEAM.md`'s size.** A figure in prose
  describing another file's shape goes stale the moment that file is edited,
  and nothing detects the drift — an earlier version of this line said
  "850+ lines" and was wrong for most of its life.
- **Open Brain staleness thresholds.** The specific numbers
  (`stale_since_n_thoughts > 5`, `open_contradictions_count > 0`,
  `compiled_at` older than 7 days) are implementation detail of the wiki
  layer's staleness heuristic, not something the PO needs to reason about
  turn-by-turn — the action ("fall back to `thoughts_search` if stale") is
  the operative instruction.

### Workflow TL;DR

Cut to the rationale file:

- **Why team size is a ceiling, not a target.** Sprint teams sized to the
  table's maximum by default over-allocate on the common case; the tiers
  describe the largest defensible team for a task shape, and the PO is
  expected to justify escalation upward, not restraint downward.
- **Why `Explore` is never re-spawned on a named file.** Spawning a
  read-only exploration agent for a path the PO or a prior agent has already
  identified duplicates work the assigned developer will do anyway when it
  reads the file — the redundant spawn costs a full agent turn for zero new
  information.
- **Why the write surface is enumerated.** `hooks/enforce-delegation.sh`
  enforces the code/build part of "PO never does hands-on work" mechanically;
  the explicit list of PO-writable paths exists so a PO reading the rule
  doesn't have to infer the boundary from the hook's regex.

### Superpowers Skills — MUST Invoke Before Responding

No cuts — check 3 greps the exact heading text, check 2 greps `superpowers:`,
and check 20 greps `karpathy-guidelines`; the section is short enough
(1,129 bytes) that it fits the post-diet budget unmodified in every variant.

### Working Preferences

Cut to the rationale file: the mechanism behind each enforced preference
(which hook enforces which rule, and how) — `hooks/pre-commit-test.sh`,
`hooks/run-gate.sh`, `hooks/gate-before-merge.sh`, `hooks/no-push-main.sh`,
and `read-size-gate` (if `cct-guards` is installed) collectively enforce read-before-edit,
tests-before-commit, never-push-main, the 500-line `Read` cap, and
delegation. The rule stays in `CLAUDE.md`; the hook names moved here because
which specific hook enforces which rule is diagnostic detail, not something
a session needs to re-derive every turn.

### Quick Start

The section now carries exactly one placeholder-free command
(`cct-gate`) plus a pointer to `PROJECT_CONTEXT.md` for the
underlying build/test/format/lint commands, and to `.claude/rules/*.md` for
language conventions. Every `{{BUILD_COMMAND}}`/`{{TEST_COMMAND}}`/
`{{FORMAT_COMMAND}}`/`{{LINT_COMMAND}}` placeholder — previously present in
`general`, `java`, and `python` (the latter two also carried a second,
duplicate placeholder block just above the PROJECT-CUSTOM region, which was
deleted outright as redundant cruft rather than moved) — is gone from every
variant's `CLAUDE.md`. Rationale: a placeholder that survives unresolved into
a real project's `CLAUDE.md` reads as a broken template, and the gate command
already resolves the underlying commands from `PROJECT_CONTEXT.md` without
the agent needing to see them inline.

### Build & Test Discipline / Debugging

No cuts beyond wording tightened for length. For the five non-`general`
variants, the variant-specific build/test and debugging clauses (e.g.
"Use `dotnet build` + `dotnet test`...", "trace paths through Repository →
Service → ViewModel...") moved into the matching `.claude/rules/*.md` file
under a new "Agent Routing and Build/Test Notes" section, because they are
consulted while editing matching files, not on every turn — the general
project-specific reminder stays inline and identical across all six variants.

### Verification

Cut to the rationale file:

- **Why "evidence before claims" instead of a longer explanation.** The
  original text listed the categories of instrument that answer the
  *adjacent* question (e.g. "a passing unit suite proves the suite passes,
  not that the baseline moved correctly") — that catalogue lives in the
  CHANGELOG's verification-instrument entries already; repeating it in
  `CLAUDE.md` duplicated it in the wrong file.
- **Why the PO reads the `<common git dir>/gate/last-pass.<sha>.json` artifact instead of running anything.**
  The gate is dispatched to `ops` or the coder and its result is read, not
  reproduced — this is `hooks/enforce-delegation.sh`'s domain and is
  documented there, not restated per-rule in `CLAUDE.md`.

### Commit Workflow

Cut to the rationale file: the "keep momentum between implement -> commit ->
plan-next cycles" framing was aspirational color around the same instruction
("commit and push promptly, without excessive re-verification") — kept once,
not twice.

### Compact Instructions

Cut to the rationale file: the sub-bullet justifications ("why each chosen",
"and why the chosen fix addresses it") describing *why* each preserved
category matters. The categories themselves (decisions, bug root causes,
active work state, in-flight agent work, merge sequence) are fact-shaped
retention rules and stayed; the parenthetical reasoning for retaining them
is exactly the kind of "why" this file exists to hold.

### PROJECT-CUSTOM region (retired from `CLAUDE.md` at v4.1.0)

**Through v4.0.3:** no cuts. The markers (`<!-- PROJECT-CUSTOM:BEGIN -->` /
`<!-- PROJECT-CUSTOM:END -->`) and the one line above the opening marker
containing the literal `context-mode` survived verbatim in every variant —
check 26 pinned both the literal and its position, and the context-mode MCP
server's own `writeRoutingInstructions()` writer checks the file for that
literal before appending its own routing block. Both markers and the
sentinel line were slated for removal in a later, separate
ownership-transfer commit per the v3.1 plan — not then.

**At v4.1.0, that later commit is this one** (`docs/plans/2026-09-18-v4.1-design.md`,
option B): the `PROJECT-CUSTOM` region is REMOVED from the template
`CLAUDE.md` in all six variants, and ONLY there — `AGENT_TEAM.md` and the 41
`.claude/agents/*.md` files keep theirs unchanged, and every region
instrument (`region.sh`, `region_markers`, `is_empty()`) stays live for those
47 files. `CLAUDE.md` becomes byte-identical per variant, ending in a plain
tail block: a precedence sentence addressed to the model, an editing note in
an HTML comment, and `@.claude/project-instructions.md` as the last line.
Project content that used to live in the region now lives in that
once-class file (seeded at bootstrap; at migration, the former region body
verbatim). **The sentinel survives, rewritten, not removed** — check 26/37
now pin the literal `context-mode` on the line immediately above the tail
block, rewritten to point at `.claude/project-instructions.md` instead of a
region that no longer exists (R-F). It has to survive because it defends
against a non-tool write the new `hooks/deny-claude-md-writes.sh` cannot
stop: the context-mode plugin's own writer appends its routing block
whenever the file lacks that substring (measured on a consumer install,
`server.bundle.mjs:11`), and on a keep-mine-less, region-less `CLAUDE.md`
that append would loop every session start into `CONFLICT`.

**Why `CLAUDE.md` alone, not the other 47.** A region split file-agnostically
in v2.1.2 for a reason that only `CLAUDE.md` needed solved differently:
`CLAUDE.md` is the one file a `@import` line can point away from, so its
region's content had somewhere real to go (a project-owned file the server
never touches). An agent file has no equivalent — its "project content" is a
`tools:` addition, which v4.1.0 solves with a server-spliced grants file
(`.claude/agent-grants.json`) instead, and its region stays for genuine prose
customisation. Retiring the other 47 regions is a v4.2 decision with its own
spec, not a side effect of this one.

## AGENT_TEAM.md

Byte-identical across all six variants, measured at `3975c1a` (before) and at the branch tip after the review fixes (after):

| variant | before (bytes) | after (bytes) |
|---|---|---|
| general | 35,845 | 20,472 |
| dotnet | 35,845 | 20,472 |
| dotnet-maui | 35,845 | 20,472 |
| rust-tauri | 35,845 | 20,472 |
| java | 35,845 | 20,472 |
| python | 35,845 | 20,472 |

At v4.0.3 (2026-09-19): 20,467 B, all six variants, still byte-identical.

At v4.1.0 (2026-09-19, fix round 1, R-R): 20,454 B, all six variants, still byte-identical (sha256 `048a72457d37f2a5dd484bdc68b3adeb87f7c5c5ab459e02aa17332aad1e2438`) — `−13 B`, the same delegation write-surface enumeration fix as `CLAUDE.md`'s line 32 (R-L): `` , `CLAUDE.md` `` dropped from "**The PO NEVER edits code, at any tier.** Write surface: …". `AGENT_TEAM.md`'s own `PROJECT-CUSTOM` region is unaffected by v4.1.0 (§1 scopes region removal to `CLAUDE.md` alone) — this is the unrelated write-surface fix riding along, not a region change.

Budget: `BUDGET_AGENT_TEAM_MD = 20480` (`scripts/verify-template-consistency.sh`, check 35).

### Sub-Agent Tool Limitations

The per-agent git/GitHub capability bullets shrank to two short sentences plus a
pointer at each of the three `###` subheadings. Cut to here: the measured
consumer incident that motivated the rule in the first place — a session where
a consumer demanded `Edit` from an `architect` spawn that never carried that
tool in its frontmatter, discovering the gap only when the agent bailed
mid-task. The rule survives ("`.claude/agents/<name>.md` is the source of
truth"); the story that proved the rule was needed did not, because the file
itself cannot go stale the way a restated capability matrix can.

### Product Owner role

The role's bullets stay (write surface, delegation targets, spawn-prompt skill
injection, read discipline) because each one gates a specific PO behavior a
hook enforces (`hooks/enforce-delegation.sh`; `hooks/require-skills-block.sh`, retired in v4.5.0).
Cut: the connective "why" prose between bullets — e.g. why the PO never reviews
code inline is that a `code-reviewer` is spawned from T2 up, which is now
stated once as the fact rather than argued.

**Retired in v4.5.0:** the skills spawn mandate, `require-skills-block.sh` and checks 4, 5, 8, 9 and 10 are gone; each agent opens skills on demand from its own `## Skills` table (CHANGELOG v4.5.0).

### Model & Effort Policy

Kept the table-shaped policy (alias-only models, per-role effort, the
diagnostic rule). Cut: the worked-example reasoning for "wrong despite full
context → bigger model, not effort". Also cut: the model-proxy caveat (never
route the auto-mode classifier or `advisorModel` through an alias-rewriting
proxy). That one is NOT derivable from the alias-only rule — the alias rule
wants the proxy to reroute, the caveat wants these two exempted from it. It is
user-scope settings guidance, and it lives in full, with its measurement
(83 classifier outages), at `user-level-reference/settings-reference.md:189`.

### Mode Behavior Table

Verified against `3975c1a`: the table's two columns are already
`github-issues` / `plan-files` — there is no legacy teammate/team column to
retire, so nothing here needed a CHANGELOG entry. Only the one-line "which
column applies" lead-in was tightened; the table itself (a hook-independent
but functionally load-bearing reference) is unchanged.

### Tiered Sprint Model, Tier Selection, Definition of Done

The tier table and DoD table are the two things a PO actually looks up
mid-sprint, so both stay intact in structure; only cell wording was
tightened (`Required` → `Yes`, merged adjacent guideline bullets). Cut: the
measured-cost anecdote for "lowest defensible tier wins" (the 167-hour-session,
22-of-107-turns statistic) — the rule reads the same without the number that
originally justified writing it down.

### Lean Dev Prompt Templates

Both `github-issues` and `plan-files` mode blocks keep their own
`## Required Skills` heading — check 8 floors the count at 5 in
`templates/general/AGENT_TEAM.md`, and the file was already sitting exactly at
that floor, so merging the two templates into one would have failed the gate.
The `plan-files` block is written as a delta on the `github-issues` block
instead (same shape, different context/architect-guidance line) rather than
repeating the full template a second time.

**Retired in v4.5.0:** the skills spawn mandate, `require-skills-block.sh` and checks 4, 5, 8, 9 and 10 are gone; each agent opens skills on demand from its own `## Skills` table (CHANGELOG v4.5.0).

### Worktrees, Merge Protocol

Numbered steps and rules stay; the worktree lag explanation (`isolation:
worktree` cuts from `origin/main`, not the session branch) stays because it is
the PO's own troubleshooting check, not narrative. Cut: restated context that
duplicated the Rules section (developers own the merge, PO sequences it).

### Task Brief Upfront, Rules, Escalation Protocol

The five brief fields, the numbered rules (renumbered 1-11 after merging two
overlapping rules about worktree/task ownership — no rule's substance was
dropped, two adjacent ones were combined), and the three escalation options
plus the 7-step missing-report runbook all stay, because each is either
grepped (`Team:` line, `tier-before-coder` absence) or is the literal procedure
an agent follows during a live incident. Cut: restated "why current models
don't need a staged planning ritual" prose beyond the one sentence that states
the rule.

### Superpowers Skills Integration

The `### Spawn-Prompt Binding Table` heading, its table (one row per agent
kept; four rows lost inline commentary — the `(...)`-list of language coders,
`in v3.0.0` on two rows, `— review is the agent's core job`. Safe because no
hook parses the table at runtime — `verify-template-consistency.sh` checks
8/9/10 grep skill-name substrings in the coder/tester/architect rows, all of
which survive), the `Spawn-prompt skill injection` phrase, and every
`superpowers:` skill name are hook-read literals (`require-skills-block.sh`,
check 4, check 5, check 10) and survive byte-exact. The Coder copy-paste
snippet now says "the Report-agents CRITICAL block above, plus:" instead of
repeating the CRITICAL paragraph a second time — same instruction, one fewer
copy of it.

**Retired in v4.5.0:** the skills spawn mandate, `require-skills-block.sh` and checks 4, 5, 8, 9 and 10 are gone; each agent opens skills on demand from its own `## Skills` table (CHANGELOG v4.5.0).

### Appendix: PROJECT_CONTEXT.md Template

The ~960-byte duplicate of the real `PROJECT_CONTEXT.md` template is gone.
v3.1 left a one-line pointer in its place; v7.5.0 removed that appendix too:
*Session Initialization* step 2 names the file that `setup-project.{sh,ps1}`
ships. The duplicate was flagged for removal because it drifts from the
real template rather than because it was long — a stale second copy of a
project-facing file is a correctness bug, not just a diet target.

### Open Brain Context for Agents

Both tables collapsed from a 4-column ("Agent Type / Search Query / Include in
Prompt") shape to a 2-column search-query table plus one prose sentence
for "what to include," and a single "after agent returns" sentence covering
all four agent types instead of a four-row table repeating "decisions /
patterns / approaches / bugs" with light variation per row.

## CLAUDE.local.md

Retired in v4.0.1 (item 16): the template no longer ships this file. A
project that already has one keeps it -- never manifest-tracked, gitignored,
untouched by a sync.
