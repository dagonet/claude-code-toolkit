# Plans

Designs, build plans and measurements of this repository. Each file is a dated record of what was decided, not a description of today: that is in [`docs/architecture.md`](../architecture.md).

- **File names:** `<date>-<topic>-design.md` says what and why, `<date>-<topic>-plan.md` says how it is built. `measurements/` holds numbers that a design relies on.
- **What stays here:** plans of the current work, and older ones that code or a document still refers to, by name or by version.
- **What left:** in v7.6.0, 42 older plans that nothing outside this folder refers to, except perhaps the CHANGELOG. Git keeps them.

## Read a removed plan

The tag `v7.5.0` is the last one that holds them all:

```bash
git ls-tree --name-only v7.5.0 docs/plans/                  # the list
git show v7.5.0:docs/plans/2026-10-14-v5.1-jev-routing-plan.md   # one plan
```

A plan that is still here may name a removed one. The same command shows it.

## Find the plan behind a comment

A comment such as `v5.0 spec §3.1` or `v4.0.3 item 13` means the design file with that version in its name, and `v3.0.3 Task 8` means the plan file. Some names do not show the version:

| In a comment | File |
|---|---|
| `v2.0 plan`, `v2.0 PR3` | [`2026-08-28-v2-modernization.md`](2026-08-28-v2-modernization.md) |
| `v4.2.0 spec`; for `Task 5` its implementation plan | [`2026-09-27-pm-reporting-design.md`](2026-09-27-pm-reporting-design.md) |
| `v4.3.0 spec`, `v4.3.0 A1` | [`2026-09-28-agent-time-sinks-design.md`](2026-09-28-agent-time-sinks-design.md) |
| `v4.3.0`, rulings `R-A` to `R-C` | [`2026-09-28-agent-time-sinks-implementation.md`](2026-09-28-agent-time-sinks-implementation.md) |
| `plan R-6` in `pre-commit-test.sh` | [`2026-10-04-v4.3.2-implementation.md`](2026-10-04-v4.3.2-implementation.md) |
| `v6.1 S1` to `S5` | [`2026-11-09-v6.1-implementation-plan.md`](2026-11-09-v6.1-implementation-plan.md) |
| `spec R-5` in the server's tests | [`2026-10-04-hook-slimming-implementation.md`](2026-10-04-hook-slimming-implementation.md) |
| `v4.4.0 C2` | [`2026-10-04-hook-slimming-design.md`](2026-10-04-hook-slimming-design.md) |
| `v4.4.0 spec D1` | [`2026-09-28-jev-phase1-design.md`](2026-09-28-jev-phase1-design.md) |
