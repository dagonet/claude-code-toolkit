# Data and short texts: design (B-46, v7.7.0)

Status: written in the night of 2026-12-27 on the user's word "continue the work until v7.7.0". The user has not read it yet. So it deletes nothing that exists today, and every part can be taken back.

Part 4 of `docs/plans/2026-12-26-order-and-goal-plan.md`.

**Why.** Images, save games, analyses and exports lie wherever somebody put them. Nobody knows what is still needed. And answers grow longer than they need to be.

```mermaid
flowchart LR
  N["New file that is<br/>not for the repo"] --> Q{"Needed after<br/>this session?"}
  Q -->|"no"| S["Session scratch folder"]
  Q -->|"yes"| D["Data folder,<br/>one line in INDEX.md"]
  D --> E{"Past its date?"}
  E -->|"in tmp/"| X["cct-data --clean<br/>removes it"]
  E -->|"elsewhere"| U["Listed, the user decides"]
```

## 1. One data folder per project
- Place: `~/cct-data/<project>/`, or the field `**Data folder**` in `PROJECT_CONTEXT.md`. Outside the repository, the same on Linux and Windows.
- `INDEX.md` in it, one line per file or folder: `| what | why it is kept | keep until |`. "Keep until" is a date, or `always`.
- `tmp/` in it is for things with a short life: 14 days after the last change they may go.
- Data that belongs to the code (test fixtures, pictures of the documents) stays in the repository.

## 2. `cct-data`
- Without an option: what lies there, how large, what has no line in the index, what is past its date.
- `--clean` removes only entries in `tmp/` that are older than 14 days, and names each one. Everything else is listed for the user.
- `--inventory` measures the usual places on this machine that grow by themselves: session records, plugin versions, backups of the settings, caches, temporary folders. It shows sizes and ages. It never deletes.

## 3. In the daily work
- The `order:` line at session start also counts data past its date and data without an index line.
- The rules say where a new file goes, and that the index line is written in the same turn.
- Nothing existing is moved or deleted by the update.

## 4. Short texts
- **Answers to the user:** at most about 150 words and one table, unless the user asks for more. The answer comes first, details on request.
- **Pull requests:** at most 200 words. When one is opened with more than 300, the agent gets a note, not a refusal.
- **Documents:** no paragraph, bullet or table cell over 400 characters. In this repository a check counts the longer ones; the number may only go down.
- **Never cut:** a failed or skipped check, a risk, a decision the user has to take, a command they have to run.

## Consequences
- Agents write one more line when they keep a file.
- The limits are rules for agents, and a count in one check. No machine judges whether a text is good.

## Considered and dropped
- **Deleting by age everywhere:** a save game from last year can be the only one.
- **Data in the repository with git LFS:** needs a server, and old versions never go away.
- **Refusing long answers with a hook:** it would also cut the ones that must be long.

## Done when
- This project has its data folder with an index, and `cct-data --inventory` has shown both machines to the user, who decided about the largest entries.
