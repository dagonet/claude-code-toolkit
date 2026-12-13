# Self-review report

`/self-review` turns your Claude Code session records into a short report: which models agents run on and what they cost in tokens, which hooks block and which skills and agents get used, which agent corrections recur, and which new Claude Code features could make a toolkit rule redundant. It proposes at most 10 items, each with evidence, change, effect, risk and files. Nothing is applied until you approve that item.

**What never leaves a machine.** The counter reads your session records locally. It writes two files: a shared JSON of counts (safe to copy to another machine) and a `.local.json` holding the raw correction candidates, which you keep where it is. Project and repo names are removed from the report before it is saved.

## One machine

In a toolkit checkout, run `/self-review` in Claude Code. It runs the counter, groups the corrections, reads the Claude Code changelog and writes `docs/self-review/<date>.md`.

## Several machines

On each other machine, in a toolkit checkout:

1. Run `python3 scripts/self-review-count.py --since <date>` (`python` on Windows), with the same `--since` as the machine that runs `/self-review`. Keep the default machine label; never use a hostname or user name.
2. Follow the `Next:` line it prints: group the corrections into generic behaviour kinds (no project, repo, path or person names, no quoted words) and add `correction_kinds` to the shared JSON.
3. Copy the shared JSON into `~/.cache/cct-self-review/` on the machine that runs `/self-review`. That one directory holds every machine's file; the counter writes there by default.

Then run `/self-review` there. It merges the directory; for a repeated machine label the newest run wins and the merge names the file it skipped. Afterwards it moves exactly the files it listed before merging (and their `.local.json`) into `merged-<date>/` there, never overwriting an earlier archive; a file that arrived in between stays put and is flagged. A machine you do not re-run then shows as "not included this time".

## The counter

`python3 scripts/self-review-count.py [flags]`

| Flag | Default |
|---|---|
| `--since YYYY-MM-DD` | 30 days ago |
| `--until YYYY-MM-DD` | no upper bound |
| `--root DIR` | `$CLAUDE_CONFIG_DIR/projects`, else `~/.claude/projects` |
| `--clone-root DIR` (repeatable) | the parent of the toolkit checkout; if this checkout is a git worktree, pass the directory that holds your clones |
| `--toolkit DIR` | the checkout the script lives in |
| `--machine LABEL` | `<os>-<6 random hex>`, made once and kept in `~/.cache/cct-self-review/machine-id`; keep the default, and never use a hostname or user name |
| `--out FILE` | `~/.cache/cct-self-review/<machine>-<today>.json` (the local file is the same name ending `.local.json`) |
| `--merge DIR` | merge every `*.json` in DIR except `*.local.json`; needs no session records |
| `--self-test` | run the built-in tests |

A sub-agent record that sits in several session folders of one project (a resumed session links to its parent's records) is counted once, by file name, the largest copy.

Rows the merged table adds since v7.2.1: `starts_above <type> <own>-><started>` (a start on a ladder model above the type's own: the `model:` line in the frontmatter of the toolkit agent file, or `sonnet` for `general-purpose`; a type with no own model, or a model off the ladder, is not counted); `start_models project-local <name> <model>` (an unprefixed agent type that has the name of a toolkit agent; a project's other own agent names stay `other`; `web-fetch` is a built-in type; the same `project-local <name>` key appears in the `step_ups` rows, where an older counter prints `other`, and in the `tokens_by_agent` rows); `tokens <model> cache_write` and `cache_write` in `token_share`; `tokens_by_agent <type> <field>` (sub-agent tokens by the same type as `start_models`). The Agent-call rows are labelled `agent_calls <name>` (they were `agent <name>`). `sub_share` now includes cache writes. `hang_shapes <heredoc|poll|cd|other>` splits the `hook_blocks deny-hang-shapes` refusals by the fixed text of the shape (`other` is a text the counter does not know; `hook_blocks deny-hang-shapes` stays as their sum). `hook_blocks machine-load` counts hook refusals that read `System under resource pressure` (another tool's hook, which names no hook in the record; if that text changes they fall back to `other`). `typed_user_rows` is the number of typed user rows of main transcripts (not sub-agent records) in the window that are not meta, not empty and do not start with `<` (command and reminder rows), a typed answer to a question included: the base `correction_candidates` is read against. `backlog_refusals <mode>/<reason>` has more reasons: `title`, `command-shape`, `payload` and `missing-lib` (all mode `other`, as the hook prints each of these texts before it knows the mode or in both modes; `command-shape` also counts the directory-change and script-quoting texts that the shared `gc_dir_rule` in `hooks/lib/git-cmd.sh` prints under the hook's name), so `other/other` holds only texts that neither the hook nor `gc_dir_rule` prints under its name. No refusal text and no typed text is kept, only these counts.

The line `counter versions:` (the last line above the table, after `window:` and, when it is printed, `windows differ:`) lists the counter version of each machine's file (`unknown` for a file from a counter that did not write one). A row an older counter did not know reads 0 for that machine and means "not counted", not "none"; in a table that mixes counter versions, `sub_share` and the token totals of a machine counted by an older counter were computed without cache writes, so they are not comparable with the newer machine's.

Toolkit skill, agent and hook names come from the checkout you run it in, so keep that checkout on the same release as your installed plugin.

Sessions whose records are on no included machine (for example cloud-hosted ones) are not counted. Keep the report in your own checkout, or offer findings upstream with `/cct-helpers:contribute-upstream` (if `cct-helpers` is installed).
