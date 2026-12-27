# `template_migrate_manifest`: the migration contract

[Back to README](../README.md)

What a caller of the migration tool may rely on. The steps for a user are in the sync skill (`skills/sync-template/SKILL.md`, step 1c). When this file and the code disagree, the code in `server/src/template_sync/` is right: report the difference.

## Who migrates what

```mermaid
flowchart LR
  V1["v1"] -->|"load, in memory;<br/>finalize saves it"| V2["v2"]
  V2 -->|"template_migrate_manifest"| V3["v3"]
  V3 -->|"template_migrate_manifest,<br/>a second call"| V4["v4<br/>current"]
```

- Nothing but `template_migrate_manifest` moves a project to v3 or v4. `template_finalize_sync` writes a v2 manifest back as v2 and does not complain.
- Read `manifest_migration` (`from`, `to`, `required`) in the answer of `template_load_manifest`. The older `migration_required` covers only v2 to v3.
- `required` does not promise that the migration succeeds. It can still refuse, see below.

## Order of calls

1. `template_load_manifest`, always first. Only this call checks the `requires_server` floor of the manifest.
2. `template_migrate_manifest(dry_run=True)`. It needs no `backup_dir` and writes nothing.
3. Look at the result: refusals, dropped entries, the diff outside the region.
4. `template_migrate_manifest(backup_dir=...)`.
5. `template_compute_status`, `template_apply_file`, `template_finalize_sync`.

- **v2 to v3:** migrate first, then apply and finalize in the same sync.
- **v3 to v4:** sync everything else first, then migrate. Only then does `CLAUDE.md` apply as a v4 file.
- A v2 project does both, one after the other.

## Reading the answer

Test in this order. A key that is missing says nothing about the server version; `server_version` from the load call does.

1. `error` is present: refused, nothing written.
2. `migrated` is false and `reason` is present: already v4, nothing to do.
3. Otherwise all fields are there. The tool's docstring lists them.

Two values are easy to misread (v2 to v3):

- `migration_base` is never `null`. When the old revision cannot be found it is the text `"unavailable"`, with a warning `migration_base_unavailable`. Test the warning.
- `region_was_seed` has three values. `null` means "could not be compared", not "no".

`dropped_resolutions` lists files whose old "keep mine" note is gone. Only the class of the file decides whether that matters:

| `ownership` | The next apply | To do |
|---|---|---|
| `template` | overwrites the project's version | apply the change again, or send it upstream |
| `once` | keeps the project's file | nothing |
| `project` or `null` | never writes the file | nothing |

## What each step writes

Both steps copy the old `CLAUDE.md` and manifest into `backup_dir` first (`*.pre-migration`).

| Step | Written in the project | Not written |
|---|---|---|
| v2 to v3 | the manifest; `.claude/rules/project.md` when absent, with the seed header only | `CLAUDE.md`. Its diff outside the region goes to `backup_dir/CLAUDE.md.out-of-region.diff` |
| v3 to v4 | `.claude/project-instructions.md` from the old region, `CLAUDE.md` from the template, the manifest | everything else; stored hashes are carried over unchanged |

## Refusals

| Condition | Step |
|---|---|
| the manifest is v1: load and finalize first, so that v2 is saved | every call |
| no `backup_dir` in a real run | both |
| `skill_version` missing, below the floor, or malformed, in a real run | both |
| a `**Gate**` or `**Test**` value points at a file the template owns (`gate_self_reference`) | v2 to v3, real run |
| `CLAUDE.md` differs from the template outside the region | v3 to v4, dry run too |
| `.claude/project-instructions.md` already exists | v3 to v4, dry run too |

## The two floors

| Floor | Declared in | Checked by |
|---|---|---|
| `requires_server` | the project's manifest | `template_load_manifest` |
| `requires_skill` | `templates/ownership.json` | `template_load_manifest` (since v5.0) and `template_migrate_manifest`, real run |

- `skill_version` is the marker in the skill text the session is running, never a value read from disk. A session can run an older text than the one installed.
- It has the form `v5.0.0`. `5.0.0` is refused.
- A caller that is not the skill passes exactly `not-a-skill`. Any other spelling is refused.
- The answer repeats the value as claimed; the server cannot check it.

A running server keeps the code it started with. Restart the session after an update, and trust `server_version`, not `pip show`.
