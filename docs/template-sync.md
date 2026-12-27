# Template Sync

[Back to README](../README.md)

How template updates reach a project that `setup-project` created, and how to check the result. The steps of a sync are in the skill itself, `skills/sync-template/SKILL.md`; this page explains what they work with.

```mermaid
flowchart LR
  T["Toolkit checkout<br/>on a release tag"] --> S["template-sync-tools<br/>compares, merges, writes"]
  S -->|"/cct:sync-template"| P["Project files"]
  P -->|"contribute-upstream"| T
  S --- M["template-manifest.json<br/>what was synced"]
```

The MCP server **template-sync-tools** does everything that has one right answer: comparing, merging, filling placeholders. Claude shows you the result and asks where a decision is yours.

## Sync a project

You need:

- `.claude/template-manifest.json` in the project; setup writes it.
- `template-sync-tools` registered: see [`mcp-servers/HOWTO.md`](../mcp-servers/HOWTO.md).
- The plugin, the toolkit checkout and the running server on the same release.

Then:

1. **Update the toolkit** ([below](#after-a-toolkit-release)) and restart the session.
2. **Type `/cct:sync-template`** in the project, on a branch, with a clean working tree. Only you can start it.
3. **Decide** where the skill asks: files you edited, new files that already exist, deleted files.
4. **Read the report.** A `FAIL` line means that the sync is not complete.

### After a toolkit release

| What changed | Do this |
|---|---|
| the plugin (every release) | move it to the new tag as in the [README](../README.md), pull the toolkit checkout to the same tag, restart every session |
| only code under `server/` | reconnect the server with `/mcp` |
| `server/pyproject.toml` | `bash server/install.sh` or `server\install.ps1`, then reconnect |

- The server and the skills keep what they loaded at their start. `/mcp` reloads the server, only a new session reloads the skills.
- `claude plugin update` does not move a plugin that is pinned to a tag.

### When the sync refuses to start

`template_load_manifest` answers `valid: false` and names the reason:

| Refusal | Remedy |
|---|---|
| `stale server`: the server is older than the toolkit checkout | reconnect with `/mcp` or restart. If it stays, another checkout is registered: run `bash server/install.sh` in the right one and enter the path it prints in `~/.claude.json` |
| the skill is older than `requires_skill`, or than the checkout's own skill | move the plugin to the tag, restart |
| the server is below `requires_server` of the manifest | the toolkit checkout is older than the project: move it to the newest tag, `bash server/install.sh`, restart |
| the template folder was not found | correct `templateRepo` or `variant` in the manifest |

- The skill itself needs server 5.2.0 or later and stops below that.
- A server that is newer than the checkout only adds a note, `version_skew_note`.

## Who owns which file

`templates/ownership.json` puts every file of a template into a class:

| Class | A sync | Examples |
|---|---|---|
| `template` | updates it | `CLAUDE.md`, `AGENT_TEAM.md`, `.claude/settings.json`, language rules |
| `once` | creates it when it is missing, then never writes it again | `PROJECT_CONTEXT.md`, `PROJECT_STATE.md`, `.claude/project-instructions.md`, `.claude/rules/project.md`, `.gitignore` |
| no class: yours | never touches it | everything else |

### Status of a file

`template_compute_status` compares three versions: the project's file, the template of today, and the template of the last sync.

| Status | Means | The sync |
|---|---|---|
| `IDENTICAL` | nothing to do | skips it |
| `TEMPLATE_UPDATED` | the template changed, you did not | applies it |
| `LOCAL_EDITED` | you changed a file that the template owns | shows the difference and asks; see [below](#keep-your-own-text) |
| `MIGRATION_REQUIRED` | `CLAUDE.md` still has the form of manifest v3 | migrates first |
| `TEMPLATE_DELETED` | the template no longer has this file | asks; see [below](#files-the-template-no-longer-has) |
| `ACKNOWLEDGED_KEPT` | the same, and you chose to keep it | skips it |
| `PRESENT`, `MISSING` | only for `once` files: it is there, or not | leaves it, or creates it |

- Files the manifest does not know yet are listed as `new_template_files`. New for the manifest does not mean new for the project: `present_on_disk` says so, and the server refuses to overwrite such a file unless you chose that.
- `UP_TO_DATE`, `AUTO_UPDATE`, `PROJECT_CUSTOM` and `CONFLICT` exist only for a manifest v2, which the skill migrates first.

### Keep your own text

Put it where no sync writes:

| Text | Place |
|---|---|
| Instructions for Claude, always loaded | `.claude/project-instructions.md` |
| Rules for certain files | a file of your own in `.claude/rules/` with `paths:` in its head |
| Additions to `AGENT_TEAM.md` or `.gitattributes` | between the [PROJECT-CUSTOM markers](#the-project-custom-region) |
| A hook of your own | a script in `hooks/` with its own name, registered in `.claude/settings.json` |

For a `LOCAL_EDITED` file you choose at every sync:

- **Move the text** to one of these places and take the template. This is the way that lasts.
- **Merge.** Claude shows the merged text, you correct it, and it is written. The file stays `LOCAL_EDITED`.
- **Take the template.** Your version and the difference go to the backup folder first (`template-sync-backup-<time>/` in the temporary folder; the report names the full path). Without one the server refuses.

Leaving the file alone is not a choice: the server refuses `source="skip"`, and `template_verify` fails on `status_clean`.

### Files the template no longer has

- **Delete it:** `git rm` before the sync is finalized. The entry leaves the manifest when both sides no longer have the file.
- **Keep it:** `template_finalize_sync(acknowledged_deleted=[...])` stores the path in `deletedAcknowledged`, and it is no longer reported. If the template ships the file again, it is tracked again.
- Text between PROJECT-CUSTOM markers protects a file: the skill never offers such a file for deletion.
- The answer of finalize names the dropped entries. Read them; a finalize that dropped nothing ends just as green.

### Old names in your own files

v7.0.0 renamed the language coders and moved some skills into optional plugins. A sync never edits your files, so the skill lists old names in them as `<file>:<line>: <old> -> <new>` and names the plugin to install. You change them.

## The manifest

`.claude/template-manifest.json` records what was synced. Setup writes version 4. Older ones are migrated by the skill: [the migration contract](template-sync-migration-contract.md).

| Field | Meaning |
|---|---|
| `manifest_version` | `4`; `3` can still be read |
| `variant` | the template in use |
| `templateRepo` | the toolkit checkout. If the path does not exist on this machine, the server uses the checkout it runs from and says so in `template_repo_note` |
| `template_commit` | the commit of the last sync |
| `template_version` | the release tag with the same template files; `null` when there is none |
| `requires_server` | the oldest server that may read this manifest |
| `placeholders` | the values from setup |
| `files` | one entry per file: `{"ownership": "template", "hash": "sha256:..."}` or `{"ownership": "once"}` |
| `deletedAcknowledged` | files kept although the template dropped them |
| `instructions_file` | where the project's instructions are: `.claude/project-instructions.md` |
| `pending_once_notes`, `pending_once_lines` | template news for `once` files that you have not taken over yet |
| `agent_grants` | a remainder of v4.x; nothing reads it |

- **Only `template_finalize_sync` and the migration write it.** Do not edit hashes by hand.
- **Read it by key.** The order of the keys has no meaning.
- **Keys of your own** start with `x-`. Any other unknown key is kept, but fails `unknown_keys_empty`.
- **A check of your own** compares `template_version` with the tag of `template_commit`, never with a version written into the check.
- **The hash `e3b0c442...b7852b855`** is the hash of nothing: the path was wrong or the file is missing.

### What the server says about itself

`template_load_manifest` also returns:

| Field | Meaning |
|---|---|
| `server_version`, `server_commit`, `server_source` | which server is running. All are fixed when it starts |
| `registered_tools`, `capabilities` | what this server can do. Test for a capability, not for a version |
| `effective_template_repo` | the checkout it really reads |
| `server_in_template_repo` | whether it runs from that checkout |

## The PROJECT-CUSTOM region

Two files that the template owns have a place for your text: `AGENT_TEAM.md` and `.gitattributes`. A sync keeps everything between the markers.

```markdown
<!-- PROJECT-CUSTOM:BEGIN — sync-template preserves everything between these markers -->
<!-- Project-specific rules, routing blocks, and extensions go here. -->
<!-- PROJECT-CUSTOM:END -->
```

In `.gitattributes` they are the last two lines, as comments: `# <!-- PROJECT-CUSTOM:BEGIN -->` and `# <!-- PROJECT-CUSTOM:END -->`.

- A change inside the region does not count as an edit of yours.
- Text outside the region makes the file `LOCAL_EDITED`. Move it inside once.
- **Both markers must be there, on both sides.** With only one, the sync writes the whole template file and your text is only in the backup. `template_verify` reports it as `region_markers`: put the missing marker back.
- **Do not write your own search for the markers.** Use `skills/sync-template/region.sh`; the two forms above are easy to get wrong.

## CLAUDE.md and the project's instructions

- The template owns `CLAUDE.md` as a whole. Its last line is `@.claude/project-instructions.md`, which loads your file.
- **`import_line_present` fails:** the synced template lost that line, for example because the checkout is on a branch. Put the checkout on a release tag and sync again.
- **`.claude/rules/project.md`** has no `paths:` and so is loaded in every session too. Write a rule in one of the two files, not in both.
- **Keep both files,** even empty. Setup, the migration and the sync create them only when they are missing.
- **`CLAUDE.local.md`** is not part of the template. If you have one, no sync touches it.
- A `.claude/agent-grants.json` from v4.x has no effect any more.

## Hooks in a project

The hooks run from the plugin. A project holds only three files for the native `git push` hook, because git calls it without Claude: `hooks/git-pre-push.sh`, `hooks/lib/git-cmd.sh` and `hooks/lib/json.sh`.

- Setup and the sync take them from `hooks/` of the toolkit. No variant has a `hooks/` folder.
- Other toolkit hooks from v4.x are `TEMPLATE_DELETED`; the sync removes them.
- **Your own hook** in `.claude/settings.json` survives when its command is exactly `bash hooks/<name>.sh`, or the same with `$CLAUDE_PROJECT_DIR`, and the script is a normal file with a name the toolkit does not use.

### Is a hook active in this project?

A hook that was merged here protects nobody yet. It needs:

1. the plugin at that release, installed and enabled, in a session started after that;
2. `.claude/template-manifest.json` in the project. Without it most hooks stay silent: [where a hook acts](architecture.md#where-a-hook-acts).

```bash
bash scripts/check-activation.sh /path/to/project   # the project: manifest, off switches, traces of hooks that ran
bash scripts/verify-user-level-drift.sh             # the machine: plugin and user files
```

Two things look like a failure and are none:

- **No hook text in the session:** hooks around an agent speak to the agent.
- **An empty `liveness.log`** (in `<common git dir>/cct/`): it only records crossed limits.

**To test a hook,** use a pair: one input that it must refuse (exit 2) and a similar one that it must let pass (exit 0). A row of refusals alone may be a broken hook.

## Key audit: keys in PROJECT_CONTEXT.md

The hooks read `PROJECT_CONTEXT.md`, which no sync writes. So each sync reports, but does not change:

- **`missing_declared_keys`:** a key the variant sets that is missing, unfilled, or written in an old way (`Gate Command` is now `Gate`). `template_default` is the value of your own variant.
- **`optional_absent`:** an optional key you do not have. That is fine; the table says what it means.

| Key | Absent means | `none` means |
|---|---|---|
| `**Test**` | a commit runs the Gate instead, within the time limit of `**Test timeout**` | the same as absent |
| `**Gate-checked branches**` | no branch is only gate-checked | the same as absent; it opens nothing |
| `**Post-edit build**` | no build after an edit (needs `cct-guards`) | the same as absent |
| `**PO write surface**` | the main session edits only the [default paths](architecture.md#before-a-tool-call) | the same as absent |
| `**Test (frontend)**` | no separate frontend test | the same as absent |
| `**Log location**`, `**Log Path**` | nothing; no hook reads them | no log folder |

A new optional key needs an entry under `optional_keys` in `templates/ownership.json` that states both columns, before it ships.

`gate_unverified: true` only says that the project has a `**Gate**`. The server never runs it; `cct-gate` does.

## `template_verify`: is the sync complete?

A read-only check of the result. It answers `ok`, a count, and 30 lines with `measured`, `expected` and `remedy`. `ok` is true when no line is `FAIL`.

| Who runs it | When |
|---|---|
| the sync skill | with `mode="pre_commit"` before its commit, `post_commit` after it |
| `setup-project` | at the end, when the server is installed. A `FAIL` is shown and does not stop setup |
| `bash scripts/verify-consumers.sh <dir>...` | by the release owner, over several projects |
| you | `mcp-template-sync-tools --verify <dir> [--template-repo <dir>] [--mode pre_commit\|post_commit]` |

It sees the state at the end, not a mistake on the way there. It does not list files of your own (`orphans`): they are no defect.

### Lines that can fail

| Line | Fails when |
|---|---|
| `manifest_valid` | the manifest cannot be loaded, or a field is missing |
| `manifest_version_supported` | the version is neither 3 nor 4 |
| `manifest_bytes` | the file has a BOM, CRLF, or not exactly one line end at its end |
| `unknown_keys_empty` | a key is unknown and does not start with `x-` |
| `superseded_absent` | `lastSynced`, `lastSyncedVersion` or `lastSyncedVersionOf` is back |
| `template_commit_known` | the toolkit checkout does not know the commit |
| `requires_server` | the server is too old for this manifest |
| `server_skew` | `server/` changed after the server started: reconnect. Also with uncommitted changes in `server/`: commit or stash them. INFO when only other files changed, SKIP for a server from another checkout |
| `no_errors` | the folder of the variant is missing |
| `no_warnings` | `templates/ownership.json` has a mistake |
| `unclassified_empty` | a template file has no class |
| `status_clean` | a file is `TEMPLATE_UPDATED`, `LOCAL_EDITED`, `MISSING` or `MIGRATION_REQUIRED` |
| `new_template_files_empty` | a template file is not in the manifest |
| `classes_and_hashes` | an entry has the wrong form, or a status that does not exist |
| `gate_self_reference_empty` | `**Gate**` or `**Test**` runs a file that the template owns |
| `declared_keys` | `missing_declared_keys` is not empty |
| `region_markers` | a PROJECT-CUSTOM marker has no partner |
| `claude_md_identical` | `CLAUDE.md` differs from the template (manifest v4 only) |
| `import_line_present` | `CLAUDE.md` does not end with the import line (manifest v4 only) |
| `instructions_file_present` | `.claude/project-instructions.md` is missing (manifest v4 only) |
| `tree_clean` | there are uncommitted changes after the commit; SKIP in `pre_commit` |

**`LOCAL_EDITED` with an empty difference** is an outdated hash, not an edit. Pass the file to `template_finalize_sync(applied_files=[...])`.

### Lines that only inform

| Line | Says |
|---|---|
| `template_behind_head` | whether the toolkit has newer template files. No failure: the checkout moves on |
| `encoding_drift` | files that differ only in BOM or line ends |
| `project_md_seed_current` | an outdated sentence in the head of `.claude/rules/project.md`. Correct it by hand; no sync writes the file |
| `project_md_seed_differs` | whether that head differs from the shipped one. You may leave it so |
| `project_md_scoped_consistent` | whether a file with `paths:` still claims to have none |
| `legacy_gate_dir` | gate files from before v4.0.1 in `.gate/`. Delete the files it names |
| `once_notes_changed` | new explanations in the template for one of your files |
| `retired_rule_names` | names of rules that no longer exist, in your files |
| `project_hooks` | your own hooks in `.claude/settings.json`. Look at them: such a script can approve tool calls |

## The gate artifact

A passed gate leaves a small file. The merge check reads it, so gate and merge can happen in different worktrees. The format is a contract: you may replace `run-gate.sh` by your own runner.

```mermaid
flowchart LR
  G["cct-gate<br/>on the commit"] -->|"green"| A["last-pass file in<br/>git common dir/gate/"]
  A --> M{"merge check:<br/>same commit or<br/>same content?<br/>young enough?"}
  M -->|"yes"| Y["merge goes on"]
  M -->|"no"| N["refused"]
```

```json
{"sha":"<HEAD>","tree":"<content>","branch":"<branch>","ts":"<UTC time>","status":"pass",
 "env":"<hash>","env_detail":"<parts>","reused_test":"","legs":[]}
```

| Key | Read by `gate-before-merge.sh` |
|---|---|
| `sha` | must be there. Matches when it is the commit to merge |
| `tree` | matches when it is the content of that commit. One of the two must match |
| `env`, `env_detail` | only when the file is [older than an hour](#expired-artifact-grace) |
| all others | no. The age comes from the file's date, not from `ts` |

- **Place:** `<common git dir>/gate/`, the same for all worktrees, never part of a commit. Before git 2.31 it is `.gate/` in each worktree.
- **Name:** `last-pass.<sha>.json`, or `last-pass.tree-<tree>.json` when the gate ran before the commit.
- **Why `tree` counts:** a gate that runs before the commit knows only the parent's `sha`. A squash also changes the `sha` and keeps the content.
- **A red gate deletes the file.** There is no `"status":"fail"`.
- **Order of the search:** the name with the commit, the name with the content, any file with the same content, and last the old `.gate/last-pass.json` with a note.
- **An agent's merge of a pull request** needs one of the first two: [merge consent](verification.md#merge-consent-v740).

A runner of your own writes at least `sha` and `tree`, under one of the two names, first to a `.tmp` file and then with `mv`.

### Expired artifact grace

A pass counts for 60 minutes. After that, up to 24 hours, it still counts when nothing has changed:

- `tree` is the content of the commit, and
- `env` equals the environment of today: virtual environment, installed Python packages, versions of Python and Node.

If a part changed, or cannot be determined (`absent`), the refusal names it, and you run `cct-gate` again. The numbers are `GC_GATE_TTL_S` and `GC_GATE_PRUNE_S` in `hooks/lib/git-cmd.sh`.

### The commit's own record

`pre-commit-test` writes `last-precommit.<tree>.json` into the same folder when it ran `**Test**`. It has no `sha` and does not allow a merge. Without a `**Test**` the commit runs the Gate, and that writes a `last-pass` file.

## Send an improvement back

`/cct-helpers:contribute-upstream`, if `cct-helpers` is installed:

1. It lists the files of the template that you changed, without `PROJECT_CONTEXT.md`.
2. It shows each difference. You say: good for all projects, or only for this one.
3. It turns your values back into placeholders.
4. It checks whether the file is the same in all variants, and updates them together.
5. It stages the changes in the toolkit checkout. You review and commit.

**Known gap with a manifest v3 or v4:**

- Step 1 looks for the field `locally_modified`, which only a manifest v2 has. If it finds nothing, name the files yourself: those with status `LOCAL_EDITED`.
- The reminder in `/cct-helpers:commit` that a sync is due looks for v2 status names and stays silent.
