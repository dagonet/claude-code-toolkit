# Plan: projects that stay in order and work towards your goal

Approved by the user on 2026-12-26 ("you" is the user). Four small releases: B-43 to B-46. Before each one there is a one-page design to approve; nothing is built before that.

## 1. Merge consent per project (v7.4.0)
- Measured on 2026-12-26 from two weeks of session records on the Linux server: in auto mode, 25 merges through the GitHub MCP tool went through and none was refused by auto mode; both refused merges used `gh pr merge` ("Merge Without Review"). Of about 590 branch pushes, 8 were refused. So agents merge through the MCP tool.
- Off by default. Only you can switch it on, once per project. It is stored outside the project, so an agent can't grant it to itself.
- With consent, an agent merges only if the tests passed on exactly this version, a second agent approved it, and it names its task.
- Always yours: releases, safety rules and permissions, deleting data for good, anything that costs money or goes live.
- After a merge: branch and worktree removed, main updated, one line to you. If main breaks, merging pauses until it is fixed.
- **Done when:** an agent merges a small pull request alone in the trial project, and is refused without consent.

## 2. Backlog that follows your goal (v7.5.0)
- One set of rules for open-brain, GitHub issues and the project file. Each project uses exactly one.
- Five states: open, in progress, waiting, done, dropped. Priorities: 1 urgent, 2–3 needed for the goal, 4–5 later.
- You set `/goal`: the agent writes it into the project status, derives the tasks and sorts the open ones again. No goal: it asks you.
- Every "needed" task says in one line how it helps the goal. When the goal is reached, the agent reports and stops.
- A merge finishes its task in all three places. If the backlog can't be reached, work continues but merges wait.
- Warnings: too many tasks in progress, tasks forgotten for two days, tasks without a priority.
- Issues from strangers in public projects are ignored until you or your agents approve them.
- open-brain needs short task numbers. That is a small change in its own project.
- **Done when:** one project per backlog kind runs on the new rules, and Motorsport no longer needs the "no task" marker.

## 3. Order in the project (v7.6.0)
- One health line at session start: tasks without priority, leftover branches and worktrees, docs behind.
- Clean-up removes only what is merged and unchanged. Everything else is listed for you.
- Each pull request updates the docs or says in one line why not. The reviewing agent checks that, and flags code nothing uses.
- The toolkit goes first: readable architecture document with diagrams, old plans removed from main (git keeps them).
- **Done when:** the health line is clean in the toolkit, and a pull request without a docs answer is refused.

## 4. Data and short texts (v7.7.0)
- One data folder per project outside the repo, with an index: what, why, keep until when.
- Temporary data is deleted automatically after its date. Everything else only after your OK.
- One-time inventory per machine, sorted by size, for you to decide (for example 44 old settings backups, 13 GB of session records).
- Length limits for reports, pull requests and documents. Failed checks and risks are never cut.
- **Done when:** both machines are inventoried and every active project has its data folder.

## For all four
- Checks before text: a new rule replaces an old one, so the rules loaded in every session don't grow.
- Tested here first. PC tests only with your go. Projects get each release when you run the sync.

## Assumptions, approved
- Trial project for merging: this toolkit. Changes to its safety rules would still come to you.
- At most 3 tasks in progress per project.
- Temporary data is kept for 14 days.
- The linked-folder gap (B-41) is fixed before step 1, as a small pull request that you merge.
