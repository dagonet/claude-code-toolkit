# Workflow audit

[Back to README](../README.md)

An audit of 2026-04-12 found 17 weaknesses in the agent workflow. This page keeps the ones that are still open. The workflow itself is in [`architecture.md`](architecture.md), and what hooks cannot do is in [`hook-enforcement-ideas.md`](hook-enforcement-ideas.md). The original text: `git show v7.5.0:docs/workflow-audit.md`.

## Still open

| Id | Weakness | What helps today |
|---|---|---|
| W2 | A T3 task can run without a reviewer or tester | an agent merge needs a review (v7.4.0) |
| W3 | Nobody counts the fix rounds of a task | the rule "three, then escalate" in `AGENT_TEAM.md` |
| W5 | Nothing forces the memory search at session start | an instruction in `CLAUDE.md`; a hook cannot call an MCP tool |
| W6 | "Done" is not tied to the acceptance criteria | the tester checks them one by one |
| W12 | The tester could write outside the test folder | the limit is in its agent file, no hook checks it |

## Settled

- **W1**, the plan check: removed in v2.1.
- **W4**, two merges at once: an agent merge is refused when the branch does not hold the newest trunk (v7.4.0).
- **W8, W9:** `CLAUDE.md` names the escalation and points to the Merge Protocol.
- **W10**, when the architect ends: clarified in April 2026. Every agent now ends with its report.
- **W15 to W17**, overlapping skill lists: the lists are gone since v4.5.0.
- **W7, W11, W13, W14** were never taken up: the coverage rule is gone, and builds, tests and CI run through the project's own commands and the language plugins.
