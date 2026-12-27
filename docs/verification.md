# Verification

[Back to README](../README.md)

Does the setup work, and what does this refusal mean?

| You want to | Read |
|---|---|
| check a new project | [Check a new project](#check-a-new-project) |
| know why something was refused or is missing | [Troubleshooting](#troubleshooting) |
| understand a refused pull request | [Refusals of the item check](#refusals-of-the-item-check) |
| understand a refused merge | [Merge consent](#merge-consent-v740), [Merge and pull on a protected branch](#merge-and-pull-on-a-protected-branch) |
| read the line about goal and backlog | [The session line](#the-session-line) |
| let your gate say "a new run does not help" | [Terminal conditions](#terminal-conditions-in-a-gate-command) |
| work on the toolkit itself | [Verifying the toolkit repo itself](#verifying-the-toolkit-repo-itself) |

## Check a new project

1. **Open Claude Code** in the project folder. It presents the state of the project, read from `PROJECT_CONTEXT.md`.
2. **The plugin:** `/plugin` shows `cct@dagonet` as enabled, and the agents are named `cct:<name>`.
3. **A skill:** `/cct:challenge` starts.
4. **The MCP servers:** `claude mcp list` shows those you use as connected.
5. **The gate:** ask Claude to let an agent run `cct-gate`; the main session may not. It ends with `GATE PASS <commit>`. `GATE SKIP` means that `**Gate**` in `PROJECT_CONTEXT.md` is empty or still a placeholder.
6. **One small task from start to end:** the main session plans, starts one `cct:coder`, and reads its report.

What the variants need in addition:

| Variant | Check |
|---|---|
| .NET, MAUI, Rust/Tauri | if you installed `dotnet-tools` or `rust-tools`: `claude plugin list` shows it as enabled in this clone |
| .NET MAUI | the SQLite server opens the database you named with `--sqlite-db-path` |
| Rust/Tauri | `cargo test` and `npm test` pass |
| Python | `pytest` and `ruff check` pass |

## Troubleshooting

| You see | Reason | Do this |
|---|---|---|
| `BLOCKED: the cct plugin is not active in this session` at every call | the plugin is missing, disabled, or was installed after the session started | `/plugin marketplace add dagonet/claude-code-toolkit`, `/plugin install cct@dagonet`, restart. These commands also work in the blocked session |
| no `cct:` agents | they come from the plugin, not from the project | check `/plugin`. An agent file of the project stands beside them |
| `CLAUDE.md` is not loaded | the session runs in another folder | start Claude Code where `CLAUDE.md` is |
| MCP tools fail | the server is not registered or does not start | `claude mcp list`, then [`mcp-servers/HOWTO.md`](../mcp-servers/HOWTO.md) |
| `BLOCKED: No gate artifact found` at a merge | the gate has not passed on this commit | let an agent run `cct-gate` on the head of the pull request, then merge |
| `Gate artifact is stale` | commits came after the pass, or the checkout is another one | run the gate again there |
| `Gate artifact expired` | the pass is too old, or the tools changed ([limits](template-sync.md#the-gate-artifact)) | run the gate again |
| `DELEGATE: ...` | the main session tried to edit, build or test | it starts an agent for that. To do one thing yourself: [Switches](architecture.md#switches) |
| a hook seems to do nothing | it may act only in a toolkit project | [Is a hook active in this project?](template-sync.md#is-a-hook-active-in-this-project) |

## Merge and pull on a protected branch

What `gate-before-merge` does when the checkout is on `main` or another protected branch. It acts only in a project with a real `**Gate**` command; without one it allows all local ones, while a pull request stays refused for agents ([Merge consent](#merge-consent-v740)):

| Command | Answer |
|---|---|
| `git merge --abort`, `--continue`, `--quit` | allowed, so that you can leave a conflict |
| **`git pull --ff-only`**, alone or as `git pull --ff-only origin <this branch>` | **allowed: the safe way to catch up** |
| any other `git pull` | refused, also with a passed gate |
| any other `git merge`, also `--ff-only` | refused, also with a passed gate |
| `gh pr merge`, the GitHub merge tools | refused, also with a passed gate |
| a merge after a checkout of a protected branch, in one command | refused |
| a merge after a checkout of an unprotected branch | judged on that branch |

- **Why `merge --ff-only` is refused:** it trusts a local reference that anybody can move. `git pull --ff-only` fetches first.
- **Why other pulls are refused:** the check runs before any fetch, so it cannot know what they bring.
- **Why the checkout in front counts:** a hook runs before the command. In `git checkout main && git merge x` it would still see the old branch. A target it cannot read, such as `git checkout -`, is refused too.
- **To be safe from that,** use two calls, or name the target: `git push origin <branch>`.
- **The full contract** is at the top of `hooks/gate-before-merge.sh`.

A pass belongs to one content. Each commit changes it, also one that touches only documents, so the gate runs again before the next merge.

## Terminal conditions in a Gate command

`cct-gate` runs the `**Gate**` from `PROJECT_CONTEXT.md`, in this checkout or in the one you name: `cct-gate <absolute worktree path>`. A red gate ends with exit 1, and the advice is "fix it and run again".

Some failures do not go away by running again: a missing tool, a setting that is not filled in. Your gate can say so:

```mermaid
flowchart LR
  P{"condition<br/>met?"} -->|"yes"| G["your real gate"]
  P -->|"no"| R["print the remedy<br/>on stderr"] --> T["touch the file<br/>$RUN_GATE_TERMINAL"] --> E["exit 78"]
```

Put a check in front:

```
- **Gate**: `bash preflight.sh && <your real gate>`
```

```sh
# preflight.sh, chained from **Gate**: bash preflight.sh && <your real gate>
if ! <precondition>; then
  echo "GATE ERROR: <what is wrong>" >&2
  echo "run: <the remedy>"           >&2
  [ -n "${RUN_GATE_TERMINAL:-}" ] && : > "$RUN_GATE_TERMINAL"
  exit 78
fi
```

- **The remedy goes to stderr.** After an exit 78 the runner prints nothing, so your text is the last one.
- **Both are needed,** the file and the 78. A 78 without the file becomes 1, because other programs end with 78 too.
- **Only the existence of the file counts.** Its content is never shown.
- **`${RUN_GATE_TERMINAL:-}`** with `:-` lets the script also run by hand.
- **Nothing to clean up:** the runner makes and removes the folder.

The name of the variable and the 78 are a fixed contract; the consistency check guards the export.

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
| `finished, but you are in it` | `cct-clean` does not remove the folder you are in | run it in another checkout |
| `finished: switch to main` | your main checkout is still on the merged branch | `git switch main`, then `cct-clean` again |
| `no branch is checked out`, `its state cannot be read` | nobody can tell whether it is finished | look into it |
| `4 untracked files not changed for more than 7 days` | files that Git does not have | commit, ignore or delete them. Until then the line at session start stays |
| `stash@{0}` | changes put aside | `git stash pop`, or `git stash drop` |

- **Squash and rebase merges** are found through `gh`. Without it they show as not merged.
- **A mirror clone** is refused: a fetch there would overwrite local branches.
- **The line at session start** only counts and asks no network, so `cct-clean` may list something it counted as finished.

### `cct-data` (v7.7.0)

| It says | Means | Do this |
|---|---|---|
| `not in INDEX.md` | a file or folder without a row | add a row: what, why, keep until (`YYYY-MM-DD` or `always`) |
| `in INDEX.md, but missing` | a row without its file | look for the file first, also among unfinished copies in the archive. Remove the row only when the data is not needed |
| `past its date` | it was to be kept until then | delete it yourself, or set a new date |
| `older than 14 days in tmp/` | nothing in it changed for 14 days, content or status | `cct-data --clean` removes it |
| `kept in tmp/` | old, but `INDEX.md` lists it, it holds a git repository, something is mounted in it, a program uses it, or it cannot be read | look into it; `--clean` never touches it |
| `not removed, or only partly` | the system refused, for example for missing rights | look into it, remove it yourself |
| `not started: it has a tmp/ but no INDEX.md` | the folder may belong to something else | choose another folder |
| `the data folder ... is not used` | the path is `/`, your home folder, the project, or inside a repository | correct `**Data folder**` |

- **Moved or unpacked files** count as new for 14 days, also with an old date.
- **Running programs** are seen on Linux only, and only your own. A Python environment in use is seen only while it has loaded a compiled module from there, because the program itself lies elsewhere. On other systems a line says that nothing was checked.
- **Outside `tmp/`** only `--archive` and `--fetch` remove something: the original, after its copy was compared and noted. Everything else you decide.

### The archive of `cct-data` (v7.8.0)

```mermaid
flowchart LR
  A["copy beside<br/>the target"] --> B["compare folders<br/>and SHA-256"]
  B --> C["give it its name,<br/>row in the archive"]
  C --> D["mark the row here"] --> E["remove the original"]
```

A step that fails stops the move, and the original stays. Most messages say what to do. These need a word more:

| It says | Means | Do this |
|---|---|---|
| `the archive is not connected` | the folder or its marker file `.cct-archive` is missing. An empty mount point looks like that | connect the drive; never create the marker by hand |
| `in the archive, which is not connected` | the entries are there, nobody can look now | nothing |
| `in the archive, but missing` | the archive is connected, the entry is not in it | look there under the project's former name, if it was renamed; else in an older copy of the archive |
| `marked as archived, but also here` | the move was killed before the original was gone | delete the one here only if every file in it is the same in the archive. If not, the one here may be newer: keep it |
| `unfinished copies` | a run was killed while copying; the part is named `.part-...`, here or in the archive | run the command again, it starts a fresh copy. Delete the part only when the entry itself is there, complete, and no run is at work |
| `only that machine brings it back` | another machine archived the entry | read it in the archive, or fetch it there. After a renaming of this machine: change the cell that the message names |
| `it holds a link or a special file` | a NAS often cannot store these | pack the entry into one file first |
| `another run is at work` | a run on the machine it names, or a killed one that left its lock | wait. Only when no run and no copy works there any more, remove the folder it names |
| `once more, without times and rights` | a NAS may refuse them; the contents are compared all the same | nothing; to keep them, pack the entry into one file first |
| `an archive is set already` | the new folder has another marker | copy the whole old archive, marker included. Only the marker is checked: before you delete the old one, `diff -r <old> <new>` must print nothing. Or remove `~/cct-data/archive-place` when nothing is archived |

- **The archive explains itself:** `<archive>/<project>/INDEX.md` has each row, with the machine that moved the entry.
- **It takes time:** each file is read twice. Large entries can run in the background. A move that broke off starts from the beginning.
- **Do not write into an entry while it moves.** A change is noticed and stops the move, except in the last moment before the original goes.
- **Known limit:** the comparison may read a file from this machine's memory instead of the NAS's disk.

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
| (a note, no refusal) `this pull request's text has 412 words` | any | shorten it, but keep failed checks, risks and decisions |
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

**The folder counts, not the paths.** The merge check judges the folder in which the session or agent works. One that sits in the main checkout and only names paths in a worktree is refused there. Give the coder its own worktree, or start the session in it.

`.claude/git-guard-off` does not open a pull request merge. The backlog item refusals are under [Backlog discipline](#backlog-discipline-v700).

## Codex (v7.3.0)

The guards also run under OpenAI Codex.

- **`hooks/codex-context.sh`** gives a Codex session `CLAUDE.md`, `.claude/project-instructions.md` and the rules without `paths:`. Under Claude it does nothing.
- **`hooks/codex-launch.py`** is called by the one `hooks.json` of the machine and runs the hooks of the plugins. A refusal is exit 2, with the reason on stderr.
- **Which hook works there** is listed in `scripts/lib/codex-guards.txt`. `not enforced in Codex yet` is a known gap.
- **Drift:** on a machine with `codex`, `scripts/verify-user-level-drift.sh` also checks the machine's `hooks.json`. Without that file no rule runs in Codex.

## Verifying the toolkit repo itself

For people who change the toolkit.

| Script | Green means | When |
|---|---|---|
| `bash scripts/verify-template-consistency.sh` | the variants agree, every text that a hook looks for exists, setup works | every commit |
| `bash scripts/test-hooks.sh` | every hook decides correctly, also where it must **not** refuse | the gate |
| `bash scripts/test-server.sh` | the sync server works. It needs `bash server/install.sh` once | the gate |
| `bash scripts/test-hooks-parser-matrix.sh` | the hooks work with node, with python3 only and with jq only | before a release |
| `bash scripts/plugin-smoke.sh` | real sessions with the plugin work, also without any optional plugin. It calls a model | before a release |
| `bash scripts/verify-user-level-drift.sh` | your `~/.claude` equals the release: `CLAUDE.md`, `autoMode.environment`, plugin version, no leftovers of v4.x, every enabled plugin installed | after a release |

- **Lines of your own** in `autoMode.environment` count as drift. That is expected if you want them.
- **Drift right after a release is normal.** It says that this machine is not updated yet: follow the CHANGELOG entry, then run it again.
- **Side by side:** `TEST_HOOKS_JOBS=10 bash scripts/test-hooks.sh`. Alone it runs one part after the other, in the gate as many as there are processors, at most 10, and on Windows always one.
- **Parts:** a part sees the lines before `#@part 1` and its own. What two parts need belongs before `#@part 1`. After moving rows, compare the results with a run at `TEST_HOOKS_JOBS=1`.
- **The numbers `EXP_*_SKIP`** in the parser matrix are measured. When the suite grows, derive the new one from the `skip` calls, never from what a run printed.

### Without being asked

| | Runs | Sees |
|---|---|---|
| [`toolkit-nightly-check`](../user-level-reference/routines/toolkit-nightly-check.md) | daily in the cloud (`/schedule`); opens one GitHub issue when something fails | a clone of the repository |
| `/cct-learning:retro-review`, if `cct-learning` is installed | on this machine, also without a session | failed agents, drift of `~/.claude`, projects behind the release |

From cron or Task Scheduler:

```bash
env -u CLAUDE_CODE_SESSION_ID claude -p "/cct-learning:retro-review" --permission-mode auto
```

The `env -u` keeps the marker of a session that starts it.

### Probe a hook

- **A probe is a script file,** never a command typed in a session: the real guards read the whole command and refuse words such as a merge. That refusal is proof that they work.
- **`bash scripts/probe-a6.sh`** shows what the merge check answers in this checkout. Exit 9 means that it could not give a true answer, for example away from a protected branch.
- **A warning appears once per session,** or once per hour without a session id. Give each case its own `TMPDIR=$(mktemp -d)`.

### Rules for a test or a probe

1. **Test both sides:** one input that must be refused, a similar one that must pass.
2. **Show that it can fail.** Run it against a known state first. State the difference you expect before you run it.
3. **Check that the case reaches the code.** A project without a `**Gate**` lets everything pass, for a different reason.
4. **Check that the thing under test exists,** in both versions you compare. A missing function also returns a number.
5. **Compare with the commit you measured last,** not with the version that is installed.
6. **Make test repositories different,** or you cannot see that the wrong one was used.
7. **Give a probe the same surroundings as the suite:** its own `TMPDIR`, `GIT_PAGER=cat`, a time limit.
8. **Measure the code, not the measuring script.** Count calls inside the function, not in the script that calls it.
9. **A suite is green when all expected rows passed and none was skipped.** "0 failed" says less.
10. **When a control was wrong, run again every row that relied on it,** also the old ones.
11. **Remove the cause, do not add an exception.** Every exception stays and hides the next fault.

### For the release owner

- **Leave the toolkit checkout on the release tag** while a project may be syncing. The sync reads what is checked out, not the tag. If it is not on the tag but has the same template files, the manifest still names the release; with other template files `template_version` stays `null`.
- **Codex, once per release and with the user's consent:** one `codex exec` in an empty folder must refuse a marked command, without `--dangerously-bypass-hook-trust`. Also check that the context arrives complete, after a compaction too, and only once after a resume.
- **After a live update** open a new session and type `/status`. It must name no broken agent, skill or style, and no hook matcher that never matches.
