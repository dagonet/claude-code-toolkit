# Merge consent (B-43, v7.4.0): build plan

Design, approved by the user on 2026-12-26: `docs/plans/2026-12-26-merge-consent-design.md`. Tasks 1 to 3 run at the same time, each on its own branch from `feat/merge-consent`; Task 4 follows.

## Measured on 2026-12-26 (Claude Code 2.1.358)
- `UserPromptExpansion` for a typed plugin command: `command_name` is `cct:merges`, `command_args` the argument, `command_source` is `plugin`, `expansion_type` is `slash_command`. `{"decision":"block","reason":"..."}` shows the reason to the user and starts no model call.
- `CLAUDE_CODE_ENTRYPOINT` in the hook's environment: `cli` in a terminal session, `sdk-cli` under `claude -p`. It does not identify the user: a background session (`claude --bg`) reports `cli` too, and `claude -p` keeps an inherited `claude-desktop` or `claude-vscode`.
- `CLAUDE_CODE_SESSION_ATTENDED` is `1` in an attended terminal session. The marker alone is inherited by `claude -p`; only a terminal session with the user has both `cli` and `1`. It is undocumented: if a later version drops it, the switch refuses everywhere until this check is adapted.
- `SubagentStop` carries `agent_type` and `last_assistant_message`. In a terminal session the report is not there: the agent hands it over as the `message` input of a `SubagentHandback` tool call, its last tool call in `agent_transcript_path`. `enforce-agent-contract.sh` reads text blocks only and misses it.
- `permissions.deny` with `Edit(~/dir/**)` refuses the Write tool in that folder, in auto mode too.

## Shared interface (done): `hooks/lib/merge-consent.sh`
- `mc_key <dir>` sets `MC_KEY` (`host+owner+repo`), `MC_FILE`; `mc_base <dir>`; `mc_change_id <dir> <base> <commit>`; `mc_ask_path <path> <extra>`; `mc_extra <top> <commit>` prints the project's own always-ask entries; `mc_judge <top> <pr number> <owner/repo>` sets `MC_MSG`.
- Consent: the file `$HOME/.claude/cct/merge-consent/$MC_KEY` exists.
- Review record: the file `<gate dir>/review.<change id>` exists (`gc_gate_dir` in `hooks/lib/git-cmd.sh`).

## Rules for every task
- KISS. Cannot determine means: no consent, no record, merge refused.
- Test first, two-sided rows (one that refuses, one that passes), against throwaway repositories and a throwaway `HOME`. Never the real `~/.claude`.
- LF line ends; no `AGENTS.md ->` style arrows after a document name in comments (check 30 reads them as citations).

## Task 1: the switch
- `hooks/merge-consent.sh`, registered in `hooks/hooks.json` under `UserPromptExpansion`, matcher `cct:merges`, through `run-hook.sh`; class machine, polarity open in `hooks/lib/hook-class.sh`.
- Accepts only: `command_source` `plugin` and no `agent_id`; `on` also needs `CLAUDE_CODE_ENTRYPOINT` `cli` together with `CLAUDE_CODE_SESSION_ATTENDED` `1`. Anything else answers "refused" with the reason and changes nothing. The desktop app and VS Code therefore cannot switch consent on: the user types the command in a terminal session. `off` and `status` work in any session.
- `hooks/dispatch.sh` refuses, in every project, a Bash or PowerShell command that contains the store path `cct/merge-consent`, the command `cct:merges` with `on` as its next word, or that starts the hook with `sh`, `bash` or `run-hook.sh`. A search or a commit message that only names the command passes.
- `on` writes the file (content: UTC time, origin address without credentials), `off` removes it, `status` or no argument reports. Every answer names the project and the state in one or two plain sentences. No origin: refuse.
- `skills/merges/SKILL.md` with `disable-model-invocation: true` and `agents/openai.yaml`. Its body is only the fallback when the hook did not run: say so, change nothing.
- `Edit(~/.claude/cct/**)` in `permissions.deny` of the six templates (byte-identical) and `user-level-reference/settings.json`. One line in `scripts/lib/codex-guards.txt`: not enforced in Codex yet.

## Task 2: the review record
- `hooks/enforce-agent-contract.sh`: the report is the last of a text block and a `SubagentHandback` `message`. This alone changes who gets prodded: add rows for a compliant and a non-compliant hand-back, for a coder and for the reviewer.
- For `code-reviewer`, the verdict is stated, never read out of the prose: exactly one line `Approved: <40 hex>` or `Not approved: <40 hex>`. Approved, when the contract holds: write `review.<change id>` (content: commit id and UTC time) for `mc_change_id <cwd> origin/<mc_base> <commit>`. Not approved, whether the contract holds or not: remove it. Approved next to a critical or warning severity tag is a contradiction and counts as not approved.
- No verdict line, several, a malformed id or an unknown commit: nothing is written or removed, never an error. The line is optional for the contract.
- `agents/code-reviewer.md`: the output contract names the line, also allowed after `clean`; the reviewer names the commit it was asked to review, approves only after reading its whole change against the trunk, rejects on any critical or warning finding, and otherwise writes neither line for a partial or fix-only review.

## Task 3: the merge check
- `hooks/backlog-item-check.sh`: a merge through any server's `merge_pull_request` tool calls `mc_judge` before the item check, in both backlog modes. Refusal text: `MC_MSG`. Number and repository come from `tool_input.pullNumber`, `owner`, `repo`. `hooks/hooks.json` matches `mcp__.*__merge_pull_request` for both merge guards.
- `mc_judge` reads the pull request's base and head with `gh pr view <n> -R <host/owner/repo> --json baseRefName,headRefOid` and the newest trunk with `git ls-remote`. It refuses when either cannot be read, or the base is not the trunk.
- The auto-merge tools are refused: a later push would land unseen. Every `gh pr merge` is refused and names the MCP tool.
- `**Always ask paths**`, read from the trunk: files or folders, separated by commas or blanks; `none` or no field means no extra paths. An empty field, or an entry with other characters than letters, digits, `.`, `_`, `/`, `-`, refuses the merge.
- Rows for every reason `mc_judge` can give, with a local bare origin that holds the trunk and a stand-in for `gh`, and one that passes. Existing merge rows get consent in a throwaway `HOME`.
- `scripts/self-review-count.py`: the new refusal texts count under the right hook.

## Task 4: documents and release
- `AGENT_TEAM.md` merge protocol (six variants), `PROJECT_CONTEXT.md` optional field `**Always ask paths**` if the size cap allows, README, `docs/architecture.md`, `docs/verification.md`, CHANGELOG with the downstream note (projects whose agents merge today stop until the user types the command), version 7.4.0, Context Budget column.
- This repository: `**Always ask paths**` with `user-level-reference/ templates/ agents/ plugins/`.
- Full tests, whole-branch review, live trial: an agent merges a small docs pull request here.
