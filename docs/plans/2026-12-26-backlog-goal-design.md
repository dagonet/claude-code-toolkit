# Backlog that follows the goal: design (B-44, v7.5.0)

Status: approved by the user on 2026-12-26. Part 2 of `docs/plans/2026-12-26-order-and-goal-plan.md`.

**Why.** The backlog should be right at any moment, and the next task should always be the one that brings the user's goal closer.

```mermaid
flowchart LR
  G["User types /goal"] --> S["Agent records the goal,<br/>derives and sorts the items"]
  S --> N["Next item: highest priority"]
  N --> W["In progress"]
  W --> D["Merged: done, with evidence"]
  D --> Q{"Goal reached?"}
  Q -->|"no"| N
  Q -->|"yes"| R["Report, suggest what is next, stop"]
  F["New finding"] --> S
```

## 1. One set of rules, three places
A project names its place in `**Task source**`: `open-brain` (new), `github-issues` or `plan-files`.

| | open-brain | GitHub issues | project file |
|---|---|---|---|
| open | `open` | open | a line |
| in progress | `in_progress` | label `in progress` | `[in progress]` |
| waiting | `blocked` | label `waiting` | `[waiting]` |
| done | `done` | closed, completed | under `### Done` |
| dropped | `cancelled` | closed, not planned | under `### Done`, `[dropped]` |
| priority | field | label `priority:1` to `5` | `[p1]` to `[p5]` |
| name | `T-12` | `#12` | `B-12` |

## 2. Priorities, as the user set them for one project in October
- **1:** blocks the goal now, or is urgent whatever the goal: data loss, a security hole
- **2:** the next step towards the goal
- **3:** supports the goal
- **4:** nice to have
- **5:** parked

Items with priority 1 to 3 say in one line how they help the goal. An agent starts none with 4 or 5 on its own.

## 3. The goal
- The user sets it with `/goal`. A hook sees the typed text (measured on 2026-12-26) and tells the agent to record it, derive the items and sort the open ones again.
- It is stored in the backlog's own place as one item named `Goal: ...` with priority 1 (on GitHub also the label `goal`, so that no stranger can set it), so every session on every machine reads the same one. A new goal closes the old one.
- No goal: the agent asks. Goal reached: it reports, suggests what is next and stops.

## 4. Staying right
- An item exists before the work starts. Its state changes in the same turn as the work.
- Done needs evidence: a merge, a test result or a live result.
- A session closes only its own items. For another session's item it sends the evidence.
- A merge finishes its item: GitHub does it through `Closes #12`, the file through the pull request itself, open-brain through a step after the merge.
- At session start one line: the goal, items per state, and what is wrong: more than 3 in progress, untouched for 2 days, no priority.

## 5. Consequences
- **The file is right only after a merge.** It suits small projects.
- **Strangers' issues** in public projects get no priority label by themselves. Agents ask the user before they give one.
- **If the place cannot be reached,** work continues, and merges by agents wait.
- **open-brain needs a short number** (`T-12`): a small change in its own project, done by its own session.
- **Moving a project** is a choice per project, by hand: 19 items here, 3 in penumbra, 1 each in two others. Nothing moves by itself.

## Considered and dropped
- **One place for everyone:** other users of the toolkit have no open-brain, and some projects have no GitHub.
- **Copying between places:** two copies drift apart, which is today's problem.

## Done when
- One project per place runs on these rules, and the Motorsport project no longer marks its commits "no item".
