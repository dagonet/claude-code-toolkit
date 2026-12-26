# Backlog that follows the goal (B-44, v7.5.0): build plan

Design, approved by the user on 2026-12-26: `docs/plans/2026-12-26-backlog-goal-design.md`. Tasks 1 to 3 run at the same time, each on its own branch from `feat/backlog-goal`; Task 4 follows.

## Measured on 2026-12-26
- A typed `/goal ...` reaches `UserPromptSubmit` with the raw text in `prompt`. `UserPromptExpansion` does not fire for it.
- `brain task list` and `gh issue list` answer in 0.4 to 0.5 s. `brain` has `task list` and `task set`, no create; `set` takes the full id only. Its list has `--project`, `--status`, `--limit`, `--json` (id, title, status, priority, created_at, updated_at, planned, plan_shape). It exits 1 when the server cannot be reached, its wrapper exits 2 without its configuration.
- Short numbers (`number` in the JSON, `T-12`) are requested in dagonet/open-brain#139 and not released. Until then an open-brain item is named by its full id.

## Shared interface: `hooks/lib/backlog.sh` (Task 1 writes it, Tasks 2 and 3 rely on it)
- `bl_mode <top>` sets `BL_MODE` to `file`, `issue`, `brain` or empty, from `**Task source**` in `<top>/PROJECT_CONTEXT.md` (`plan-files`, `github-issues`, `open-brain`). It replaces both copies of `bic_mode`; consistency check 86 goes.
- `bl_project <top>` sets `BL_PROJECT`: the field `**Backlog project**`, else the last part of the origin address.
- `bl_rows <top>` prints one line per item that is not finished: id, state (`open`, `in progress`, `waiting`), priority (1 to 5, `r` for ranked by its place in the file, or `-`), last change (`YYYY-MM-DD` or `-`), title; separated by tabs. In a title `|` and every control, format, line-separator and direction character becomes a space, then it is cut to 80. Returns 1 when the place cannot be read, 4 when it holds a full page (200 issues, 1000 tasks) or more. Every network call runs under `timeout -k 1 3`, or `timeout 3` where `-k` is missing.
- `bl_item <top> <id>` prints the state of one item (`open`, `in progress`, `waiting`, `done`), returns 1 when it cannot be read and 2 when there is no such item.
- An item whose title starts with `Goal:` and whose priority is 1 is the goal, in all three places. It counts in no number. Without priority 1 it is an ordinary item: anybody can open an issue, only triage rights set a label. The session line never shows the title of an item without a priority.
- File lines: `- B-12 [p2] [in progress] [2026-12-26] title`; tags in any order, each optional, `[waiting]` and, under `### Done`, `[dropped]`. A line under `### Ranked` without `[p…]` is prioritised, its place is its rank: `bl_rows` prints `r`, which comes after priority 1 and 2 and before items without a priority, and the session line shows no tag for it.

## Rules for every task
- KISS. Reading hooks are advisory and stay silent when they cannot answer; guards refuse when they cannot tell.
- Test first, two-sided rows, `gh` and `brain` as stand-ins on PATH; no call to a real server in a test.
- Titles are other people's text: printed without `|`, control, format and direction characters, cut to 80, never run.

## Task 1: reading, and the line at session start
- `hooks/lib/backlog.sh` as above. `gh` parses its own JSON (`--jq`); `brain` needs node, so node parses it.
- `hooks/backlog-brief.sh` prints one line for all three places, for example:
  `goal: Win the title | 12 open, 2 in progress, 1 waiting | next: B-12 [p1] Pit stop rule | check: 3 without priority, 1 untouched for 2 days, 4 in progress (3 is the limit)`
- `check:` only when something is wrong. No goal: `goal: none, ask the user to set one with /goal`. A full page: the line says so, without numbers. An open-brain project without items: `open-brain project "x": no unfinished items`. Next: the highest priority that is open and not 4 or 5; equal ones by age, in a file by position.

## Task 2: a pull request and its item
- `hooks/backlog-item-check.sh`, open-brain: a commit of the pull request carries the trailer `Item: <id>` or `Item: none`. The item must exist and not be finished. The place cannot be read: a create passes with a note, a merge is refused.
- GitHub issues: a merge now checks the body too; `mc_judge` already asks `gh`, so read `body` in the same call.
- New `hooks/backlog-finish.sh`, PostToolUse on the merge tools: after a successful merge an open-brain item is set to done with the note `merged: <owner/repo>#<n>`. When that fails it says so in one line. Files and issues need nothing.

## Task 3: the goal, and the rules
- New `hooks/goal-note.sh`, UserPromptSubmit: a prompt that starts with `/goal ` and sets a goal (not `clear`, `stop`, `off`, `reset`, `none`, `cancel`) adds a short instruction for the agent: close the old goal item, record the new one, derive items, give each priority 1 to 3 item its line on how it helps, sort the open ones again. Any other prompt: exit at once, without starting a parser.
- `AGENT_TEAM.md`, Backlog and Mode Table: the rules of the design's sections 1 to 4 for three places. The size cap stays, so the text gets shorter. `PROJECT_CONTEXT.md` (three values, `**Backlog project**`), `skills/sprint`, the reviewers' and coders' texts where they name the modes.
- GitHub labels `in progress`, `waiting`, `priority:1` to `priority:5`: the rules say who creates them and when.

## Task 4: documents and release
- README, architecture, verification, templates.md, CHANGELOG, version 7.5.0; this repository's own backlog in the new form; full tests, whole-feature review.
- Live: one project per place.
