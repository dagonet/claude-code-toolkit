# Settings Reference (`~/.claude/settings.json`)

What each setting in [`settings.json`](settings.json) does and why it has this value. How to install the file is in the [README](README.md) of this folder.

The file leaves out what is personal: a status line, other marketplaces and their plugins, permissions for single projects.

| Setting | Value | In one line |
|---|---|---|
| [`env`](#env) | five variables | shell, context size, prompt cache |
| [`permissions`](#permissions) | allow, deny, ask | what runs without a question |
| [`autoMode`](#auto-mode) | `environment` | what the classifier should know about your machine |
| [`enabledPlugins`](#enabledplugins) | five on | plugins cost context in every session |
| [`hooks`](#the-time-hook) | the time hook | all other hooks come from the plugin |
| [`outputStyle`](#output-style) | `cct:pm-report` | how Claude reports |
| [the rest](#other-settings) | | thinking, compaction, MCP servers, advisor |

## `env`

| Variable | Value | Purpose |
|---|---|---|
| `CLAUDE_CODE_SHELL` | path to `bash.exe` | Windows: the Bash tool uses Git Bash |
| `CLAUDE_CODE_USE_POWERSHELL_TOOL` | `"1"` | Windows: also offers a PowerShell tool. The guards cover both |
| `CLAUDE_CODE_DISABLE_1M_CONTEXT` | `"false"` | Allows the 1M context window. A string, not a JSON boolean |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | `"1000000"` | The **size** of the window, not the moment of compaction. It must match the model |
| `ENABLE_PROMPT_CACHING_1H` | `"1"` | Keeps the prompt cache for an hour, good for long sessions |

- **Keep both 1M variables.** Without them `/context` shows 200k on a model that can do 1M.
- **To compact earlier,** change [`contextCompactionThreshold`](#other-settings). A smaller window only cuts off usable context.

## `permissions`

| List | Holds | Reason |
|---|---|---|
| `allow` | file tools, `WebSearch`, the known MCP servers, `bash hooks/run-gate.sh` | they run without a question |
| `deny` | commit, push, revert, rebase and reset of the `git-tools` server; edits of `~/.claude/cct/` | the first would pass by the git guards, the second is your record of merge consent |
| `ask` | `npm publish` | it cannot be undone |
| `defaultMode` | `auto` | a classifier judges everything else, call by call |

A `deny` always wins. Do not put these back into the file:

| Entry | Why not |
|---|---|
| `Bash(*)` in `allow` | it approves every shell command |
| `WebFetch(*)` in `allow` | fetched pages fill the context. Use `WebSearch`, or approve a page |
| `Read(.env...)` in `deny` | auto mode then asks on ordinary reads, because it cannot prove that a relative path is not that file. The hook `deny-secret-reads` protects these files |

Entries for a server that you do not have do nothing. Servers for one project are not registered here: see [MCP layering](../docs/architecture.md#mcp-layering).

### Auto mode

`autoMode.environment` tells the classifier in plain sentences what is normal on your machine. `$defaults` keeps the built-in text, and your lines are added. `verify-user-level-drift.sh` reports lines of your own as drift.

```json
"permissions": { "defaultMode": "auto" },
"autoMode": {
  "environment": [
    "$defaults",
    "**Trusted repos**: the working directory's repo and its `origin` remote only"
  ]
}
```

- **`autoMode` stands beside `permissions`,** not inside it. Inside, it does nothing.
- **It works only in the user's file.** In a project's `settings.json` it is ignored, so a repository cannot trust itself.
- **Do not name one repository as trusted.** Then the classifier refuses work in all others.
- **Be concrete.** "Any name with `prod` as a whole word" helps; "be careful with production" does not.
- **No model proxy for the classifier,** nor for `advisorModel`. Both need the real model.

**Auto mode keeps asking although the settings are right?** After 3 refusals in a row, or 20 in total, it pauses. Approve one question to resume it. After a change of `environment`, restart the session.

## `enabledPlugins`

| Plugin | Shipped | Purpose |
|---|---|---|
| `cct@dagonet` | on | this toolkit. A toolkit project refuses every tool call without it |
| `superpowers` | on | the working methods that the rules name: brainstorming, debugging, test first, verification |
| `code-review` | on | the command `/code-review` |
| `context7` | on | current documentation of libraries |
| `skill-creator` | on | writes and tests skills |
| `frontend-design`, `feature-dev`, `code-simplifier`, `claude-md-management`, `ralph-loop`, `claude-code-setup`, `chrome-devtools-mcp` | off | turn one on when you need it |

`context-mode` is [not recommended](../mcp-servers/HOWTO.md) and not in the list. `permissions.allow` still holds its tools, which does no harm.

## Output style

`"outputStyle": "cct:pm-report"` picks the style of every new session: plain language, a time stamp, and news only when something changed.

- The `cct:` is needed. If the name is wrong, Claude Code uses its own style without a word.
- `/output-style default` switches one session back.

## Other settings

| Setting | Value | Purpose |
|---|---|---|
| `alwaysThinkingEnabled` | `true` | Extended thinking for older models. Models that decide by themselves ignore it |
| `autoCompactEnabled` | `true` | Shortens the conversation by itself when the window fills |
| `contextCompactionThreshold` | `70` | Starts that at 70 % of the window: 700k of 1M. `50` keeps more quality, `83` and above more history |
| `enableAllProjectMcpServers` | `true` | Uses the servers of a project's `.mcp.json` without asking. Tool descriptions load only when needed, so this costs little |
| `advisorModel` | `"opus"` | The model behind the `advisor` tool |

Two things are left out on purpose:

- **Effort and model of the session.** Set them with `/effort` and `/model`. Agents bring their own: `AGENT_TEAM.md` → *Model & Effort Policy*.
- **`statusLine`.** It points to a script on your machine. Add your own, with `type: "command"`.

Name models by alias (`opus`, `sonnet`, `haiku`, `fable`), never by a full id: a full id passes by a model proxy.

## The time hook

The only hook in this file. Before each of your messages it gives Claude the time, for the time stamp in its reports:

```json
"command": "LC_ALL=C date '+Current local time: %H:%M (%Y-%m-%d %a)'"
```

It is one line and not a script, so nothing can be missing. `LC_ALL=C` keeps the weekday in English.

## Hooks in general

All hooks of the toolkit, with what they refuse, are listed in [`docs/architecture.md`](../docs/architecture.md#hooks). This part is for people who write or repair one.

| Registered in | Applies to |
|---|---|
| a plugin's `hooks/hooks.json` | every session with the plugin |
| `~/.claude/settings.json` | every project on the machine |
| `<project>/.claude/settings.json` | one project. The template registers only the plugin-off guard |

- A user-level hook may use only files that exist for every project. A blocking hook with a missing script stops all work.
- Old toolkit hooks from v4.x must leave `~/.claude/settings.json`. The [Linux installer](README.md#new-machine-setup) does that; for Windows see [the migration page](../docs/plugin-migration-windows.md).
- A changed `hooks` block works at once, without a restart.

### Fields

| Field | Meaning |
|---|---|
| `matcher` | the tool name: `Read`, a list `Edit\|Write`, or a pattern `mcp__.*`. For all tools leave it out; `"*"` is not a wildcard |
| `type`, `command` | `"command"` and the shell command |
| `timeout` | seconds, 600 without it |
| `async`, `asyncRewake` | runs in the background; the second wakes the model on exit 2 |
| `onFailure` | `"block"`: a hook that crashes, cannot start or runs into its time limit refuses the call (Claude Code 2.1.295 and later) |
| `if` | a filter on the arguments, such as `Edit(*.cs)`. Not for shell commands at user level: it also blocks harmless commands of several lines |

### Exit codes

| Exit code | Effect |
|---|---|
| 0 | the call goes on |
| 2 | the call is refused; Claude reads what the hook wrote to stderr |
| any other, also 127 for a missing script | an error is logged and **the call goes on**, unless the hook has `"onFailure": "block"` |

So the plugin's safety hooks carry `"onFailure": "block"`, and its starters `hooks/dispatch.sh` and `hooks/run-hook.sh` turn a missing safety hook into exit 2: [when a hook itself is broken](../docs/architecture.md#when-a-hook-itself-is-broken). Hooks also run in the mode `bypassPermissions`.

### Events

| Event | When | Exit 2 blocks | Used by the toolkit |
|---|---|---|---|
| `PreToolUse` | before a tool call | yes | the guards |
| `PostToolUse` | after a successful call | no | notes, shorter output, a build |
| `SubagentStop` | an agent ends | yes: the agent goes on | the check of its report |
| `UserPromptSubmit` | before your message | yes; output goes into the context | time, `/goal` |
| `UserPromptExpansion` | a typed command | yes | `/cct:merges` |
| `SessionStart`, `SessionEnd` | start and end | no; output of a start goes into the context | marker, checks, short lines |
| `Stop` | the main session ends its answer | yes | no |
| `TaskCreated`, `TaskCompleted` | a task is created or done | yes | no |

There are more events. The settings schema is the full list: a wrong name fails and prints all valid ones.

### Measured stdin fields

Every hook gets JSON on stdin with `session_id`, `transcript_path`, `cwd`, `hook_event_name`, `prompt_id` and `permission_mode`. In addition:

| Event | Fields |
|---|---|
| `PreToolUse` | `tool_name`, `tool_input`, `tool_use_id`, `effort`. Inside an agent also `agent_id` and `agent_type`; without `agent_id` the call comes from the main session |
| `SubagentStop` | `agent_id`, `agent_type`, `agent_transcript_path` (the agent's own record), `last_assistant_message` (the report, also one handed over with `SubagentHandback`), `model`, `effort`. Measured on 2.1.358 |
| `Stop` | `stop_hook_active`, `last_assistant_message`, `background_tasks`, `effort`, `session_crons` |
| `TaskCreated`, `TaskCompleted` | `task_id`, `task_subject`, `task_description`, but no result |
| `PostToolUse` of Bash | `tool_response` with `stdout`, `stderr`, `interrupted`, `isImage`, `noOutputExpected` |

A `PreToolUse` hook that returns `updatedInput` replaces the whole input, so it must copy the other fields.

### PostToolUse Agent payload

From the [Claude Code documentation](https://code.claude.com/docs/en/hooks), read on 2026-11-22:

| Question | Answer |
|---|---|
| Where is the report? | in `tool_response.content`, a list of text blocks. After a failure `tool_response` is a text |
| And for `SubagentHandback`? | `content` is only a short note. The report is in that call's `tool_input.message` |
| And for an agent in the background? | the hook runs at its start, with `status: "async_launched"` and no report. The report never arrives here |
| Which model ran? | `resolvedModel`. It can differ from `tool_input.model` |
| How does a hook add a note? | `{"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": "..."}}`. Over 10,000 characters only a preview is passed |

**`SubagentStop` is no replacement:** what it returns goes to the agent, not to the main session.
