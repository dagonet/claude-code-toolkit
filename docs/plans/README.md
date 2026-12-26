# Plans

Designs, build plans and measurements of this repository. Each file is a dated record of what was decided, not a description of today: that is in [`docs/architecture.md`](../architecture.md).

- **File names:** `<date>-<topic>-design.md` says what and why, `<date>-<topic>-plan.md` says how it is built. `measurements/` holds numbers that a design relies on.
- **What stays here:** plans of the current work, and older ones that a script, a document or the CHANGELOG still names.
- **What left:** in v7.6.0, 39 older plans that nothing outside this folder referred to. Git keeps them.

## Read a removed plan

The tag `v7.5.0` is the last one that holds them all:

```bash
git ls-tree --name-only v7.5.0 docs/plans/                  # the list
git show v7.5.0:docs/plans/2026-10-13-v5.0-cct-plugin-plan.md   # one plan
```

A plan that is still here may name a removed one. The same command shows it.

## Find the plan behind a comment

A comment such as `v5.0 spec §3.1` or `v4.1.2 spec §1` means the design file with that version in its name. Three names do not show the version:

| In a comment | File |
|---|---|
| `v2.0 plan` | [`2026-08-28-v2-modernization.md`](2026-08-28-v2-modernization.md) |
| `v4.2.0 spec` | [`2026-09-27-pm-reporting-design.md`](2026-09-27-pm-reporting-design.md) |
| `v4.3.0 spec` | [`2026-09-28-agent-time-sinks-design.md`](2026-09-28-agent-time-sinks-design.md) |
