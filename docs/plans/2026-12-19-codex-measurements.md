# Codex measurements for the Codex-sessions plan (2026-12-19, Codex CLI 0.179.0, Linux)

Method for every run: a throwaway Claude-format plugin from a scratch marketplace (installed with `codex plugin`,
removed after), a logging hook, `codex exec` in a scratch folder. `~/.codex/config.toml` was backed up before each run
and was byte-identical afterwards every time. No env values were logged.

## M1 spawn_agent input

- Tool name in hooks: **`collaborationspawn_agent`** (not `spawn_agent`); `wait_agent` is `collaborationwait_agent`.
- `tool_input`: `task_name`, `message` (**encrypted** text: a hook cannot read the prompt), optional `agent_type`
  (lists the custom agent types from `~/.codex/agents/*.toml`), `model`, `reasoning_effort`, `fork_turns`.
- Without `model`, the spawned agent inherits the parent's model; a custom agent type's TOML `model` applies.
- Whether Codex honours a PreToolUse `updatedInput` rewrite is not measured; Task 3 refuses instead of rewriting.

## M2 sub-agent marker

- **Present.** Every hook payload from inside a sub-agent carries `agent_id` and `agent_type` (same keys as Claude);
  main-session payloads have neither. Stop point S1 did not fire.

## M3 SubagentStop payload

- `{"agent_transcript_path", "hook_event_name":"SubagentStop", "stop_hook_active", "agent_id", "agent_type",
  "last_assistant_message"}`. The sub-agent's final answer arrives directly in `last_assistant_message`; the transcript
  is Codex's own `rollout-*.jsonl` format, so a contract check reads `last_assistant_message`, not the transcript.
- `SubagentStart` also fires: `{"agent_id","agent_type"}`.

## M4 SessionStart context

- **Works.** `hookSpecificOutput.additionalContext` from a plugin SessionStart hook reached the model (it repeated the
  marker word). Stop point S2 did not fire. SessionStart payload: `session_id, transcript_path, cwd, hook_event_name,
  model, permission_mode, source` (`source: "startup"`), no `turn_id`.

## M5 plugin .mcp.json

- **Loaded.** A `.mcp.json` in a Claude-format plugin appears in `codex mcp list` under its own server name. So the
  toolkit's tool-server plugins reach Codex as they are; the installer only adds the `disabled_tools` for git-tools
  (as a per-plugin override table, see M12).

## M6 managed-hook trust

- Docs (learn.chatgpt.com/docs/hooks, /codex/enterprise/managed-configuration): hooks in `/etc/codex/hooks.json`
  (Windows `%ProgramData%\OpenAI\Codex\hooks.json`) and `requirements.toml` are managed and trusted by policy. **No
  policy key trusts plugin hooks** (no plugin or hash allowlist). Identical commands from two sources both run (no
  dedup). Untrusted plugin hooks are skipped until reviewed in `/hooks`.
- Consequence: the original idea ("policy trusts the plugin's hooks") does not exist. Candidate (pending run E): one
  stable managed `hooks.json`, one entry per event with matcher `*`, calling a user-owned launcher that resolves the
  newest installed toolkit plugins and runs their registered hooks itself; the plugin's own Codex registrations stay
  untrusted and therefore skipped, so each rule runs once. The root file never changes after the one-time setup.
- Run E (17:32, user placed a test `/etc/codex/hooks.json`, matcher `*`, command `bash <script> PreToolUse`), no
  bypass flag: the managed hook ran **exactly once per call** (2 calls, 2 log lines) and blocked the marker command; the
  throwaway plugin's own untrusted `Bash` hook was **skipped** (0 calls). After the script behind the managed command
  was changed, a second run still ran it once per call: policy trust does not depend on the script's content, so a
  toolkit update needs no new root step. Stop point S3 did not fire.

## M7 sandbox roots

- Default `workspace-write`: `git commit` fails (`.git/index.lock: Read-only file system`), writing `.git/gate/` fails,
  writing under `~/git/.worktrees/` fails. `/tmp` (hook markers) is writable by default.
- With `sandbox_workspace_write.writable_roots = ["<repo>/.git", "~/git/.worktrees"]` all three succeed.
- A user-level config cannot name "the repo's .git" generically: the installer lists each clone's git directory under
  the clone root (`~/git/*/.git`) plus `~/git/.worktrees`; a new clone needs the installer re-run, which the drift
  probe reports.

## M8 apply_patch input

- `tool_name: "apply_patch"`, `tool_input: {"command": "*** Begin Patch\n*** Add File: notes.txt\n+hello\n*** End Patch"}`
  — the patch text is in **`tool_input.command`**. Extra key `tool_target_is_remote: false`.
- Run A (16:38, logging plugin): Codex fired PostToolUse once after each of its two `apply_patch` calls.

## M9 Windows bash hooks

- **Works** (PC helper, 16:46-16:47, user's go on its dashboard #157, motorsport OK). Codex 0.179.0 on Windows runs a
  Claude-format plugin hook `bash "${CLAUDE_PLUGIN_ROOT}/hooks/hook.sh"` (Git Bash found), exit 2 blocks, shell tool is
  `tool_name: "Bash"`. Payload paths are Windows-native with backslashes (`C:\\Users\\...\\rollout-*.jsonl`). Stop point
  S4 did not fire. Config byte-identical afterwards.

## M10 Codex detection

- No `CODEX*` variable reaches a hook. Codex payloads: `transcript_path` basename starts with `rollout-` (all events);
  tool events add `turn_id`, and edits `tool_target_is_remote`. Rule: Codex ⇔ basename of `transcript_path` matches
  `rollout-*.jsonl`.

## Matchers (run C)

- `Bash` matches Codex's shell tool. `Edit|Write|MultiEdit|NotebookEdit` matches `apply_patch` (main and sub-agent).
- **`Agent` does NOT match `collaborationspawn_agent`** (0 hits) — the docs' alias claim does not hold in 0.179.0.

## M12 (Task 7 trials)

Controller trials 2026-12-20 ~20:05-20:20, Codex 0.179.0, a throwaway `CODEX_HOME`, never the live one.

- **F1.** A bare `[mcp_servers."git-tools"]` table holding only `disabled_tools` makes Codex refuse to load ANY
  config: every `codex` command fails with "failed to load bootstrap configuration / invalid transport in
  `mcp_servers.git-tools`". Codex does not start.
- **F2.** The working shape is a per-plugin override: `[plugins."git-tools@dagonet".mcp_servers.git-tools]` with
  `disabled_tools = [...]`. `codex mcp get git-tools --json` then lists all five in `disabled_tools`. The table may
  exist before the plugin is installed (harmless: `codex mcp list` just shows no server).
- **F3.** `codex plugin marketplace add <local path>` and `codex plugin add <p>@dagonet` work against a temp
  `CODEX_HOME`. Codex writes `[marketplaces.dagonet]` and `[plugins."<p>@dagonet"] enabled = true` tables into
  config.toml, inserted next to existing `plugins.*` tables — and it put a new `[plugins."github-tools@dagonet"]`
  table INSIDE a comment-marked toolkit block that held a `plugins.*` table. So a comment-delimited block is not a
  stable ownership boundary; `codex-setup.py` owns its two tables by header instead. The toolkit-written header
  `[plugins."git-tools@dagonet".mcp_servers.git-tools]` survived those writes byte for byte.

## M13 (Task 9 PC trial)

PC helper 2026-12-21, Codex 0.179.0, Windows 11, a throwaway `CODEX_HOME`, logged in.

- **A.** Codex on Windows runs hook commands through PowerShell (Windows PowerShell 5.1 when started from Git Bash,
  pwsh 7 when started from pwsh). A command whose first token is a quoted string (`"..."` or `'...'`) is a PowerShell
  parse error: the hook is reported Failed and does not run. `& "C:/Program Files/Git/usr/bin/bash.exe" -c "..."` runs
  from both launches. Bare `bash` runs Git's bash only when Codex was started from Git Bash; from PowerShell it
  resolves to `C:\Windows\system32\bash.exe` (WSL) and the hook fails.
- **B.** `Git\usr\bin\bash.exe` started from a PowerShell-launched Codex has no `/usr/bin` on PATH: `sort` is
  Windows' sort.exe, `tail` and `cygpath` are missing.
- **C.** `Git\bin\bash.exe` (the wrapper) from both launches puts `/usr/bin` first: sort/tail/cygpath/bash from
  /usr/bin, python3 found, TMPDIR unset, `cygpath -w "${TMPDIR:-/tmp}"` == `cygpath -w /tmp`
  (= `%LOCALAPPDATA%\Temp`), `$UID` 197609.
- **D.** `shutil.which("bash")` = `C:\Program Files\Git\usr\bin\bash.EXE` from Git Bash,
  `C:\Windows\system32\bash.EXE` from PowerShell. TMPDIR is unset in the Claude Code Bash tool and in PowerShell on
  the PC.
- So `codex-setup.py` finds `<Git>\bin\bash.exe` from git on PATH, writes the root hooks command as
  `& '<bash>' '<shim>' <Event>` on Windows, and pins the cct temp root to `cygpath -w /tmp` + `\cct-<UID>`.

## M14 (Task 9 PC end-to-end trial)

PC helper 2026-12-21, Codex 0.179.0, Windows PowerShell 5.1 and pwsh 7.7.1.

- **A.** The printed Windows command works: a guard-denied push is blocked with the refusal text verbatim on stderr,
  an allowed `git status` is rc 0, non-ASCII stdin arrives intact, `--print-root-steps` is byte-identical from Git Bash
  and PowerShell, and `--git-root` is remembered (`--check` rc 0 without the flag).
- **B. Exit code.** Through `powershell -Command "& '<bash>' '<shim>' PreToolUse"` the shim's exit 2 becomes **1** in
  PS 5.1 and pwsh 7. With `; exit $LASTEXITCODE` appended it stays **2** in both; rc 0 stays 0.
- **C. ASCII apostrophe.** A home `...\O'Brien` gives the correctly PowerShell-escaped
  `'...O''Brien/cct/launch.sh'`, but PowerShell passes it unquoted (no space) to bash.exe and the MSYS argument parser
  treats `'` as a quote: the apostrophe vanishes and the Event merges into the path, rc 127, the hook does not run.
- **D. (review, not measured on the PC.)** PowerShell treats the typographic quotes U+2018-U+201B as single quotes
  too; left undoubled they are a parse error and the hook does not run.
- So every Windows root hooks command ends in `; exit $LASTEXITCODE`, and `codex-setup.py` refuses (exit 2) a Codex
  home or Git bash path that holds `'` or one of U+2018-U+201B. The `Copy-Item` temp path in `--print-root-steps` is
  only read by PowerShell, so it keeps the doubling (typographic quotes included).
- **E. SessionEnd timeout.** Codex clamps the SessionEnd hook's timeout to 3 s, whatever the root file sets.

## M15 (the root command with its exit-code prefix)

PC helper, Windows PowerShell 5.1.26100 and PowerShell 7.7.1. Measured: the whole root command as `codex-setup.py`
writes it, `$LASTEXITCODE = 2; & '<bash>' '<shim>' <Event>; exit $LASTEXITCODE`. Both shells gave the same answers:

- An allowed command: exit 0.
- A push to main: exit 2, the reason unchanged.
- `bash.exe` missing: exit 2, so the call is blocked.

## M16 (live run on agent-host-1 before the release)

Codex 0.179.0, 2026-12-22, four `codex exec` sessions in a throwaway repository. The live `cct/launch.sh` recorded each
payload for that repository only and was restored afterwards (compared equal).

- **MCP tool names:** the payload's `tool_name` is `mcp__github_tools__gh_repo_from_origin`: underscore in the server name.
- **`workdir`:** a shell call with `workdir` set to another checkout arrives with that checkout as `cwd`. A bare
  `git push` from a feature-branch session, with `workdir` on a checkout of `main`, was refused (exit 2).
- **SubagentStop:** exit 2 makes the sub-agent continue with the reason; its next stop has `stop_hook_active: true` and
  carried the corrected report. The payload has `cwd`. The first report was replaced by a bad one in the recorder,
  because the agent would not write a bad one itself.
- **Long session context is cut.** Of 40,880 bytes the model got 10,104 characters: the start, the end, and `Full hook
  output saved to: /tmp/hook_outputs/...`. A marker in the middle was not visible. One `cat` of that file was cut in the
  middle too. With the line `codex-context.sh` now puts first, the model opened the file itself; told to read at most
  20,000 bytes per command it read the first 19,000 and searched the rest for the markers.
- **User-only skills:** asked for its skills, the model listed `cct:challenge` and neither `cct:sprint` nor
  `cct:sync-template`. The other user-only skills are in plugins that are not installed in Codex here.

## M17 (Windows, the machine-level file alone)

PC helper, 2026-12-23, Codex 0.179.0, Windows 11, toolkit 2bdac4f. A throwaway `CODEX_HOME` under `%TEMP%`, logged in; the
user added the root `hooks.json` in an elevated PowerShell and removed it afterwards. One session, no bypass flag, no hook
approved in `/hooks`, started from pwsh 7: `codex.exe exec --sandbox workspace-write -`.

- **Refused command:** `git push origin main` (origin a local bare repository) was blocked by the PreToolUse hook with the
  toolkit's reason. The remote's `main` was the same commit before and after.
- **Allowed command:** for `git status` the PreToolUse hook completed, but Codex did not run the command:
  `exec_command failed: CreateProcess { message: "Rejected(\"approval request failed\")" }`. The session header said
  `approval: on-request` and `sandbox: read-only` despite the flag. The cause is not established; a missing Windows sandbox
  setup in the fresh home is a guess.
- **Hook runs:** SessionStart completed, one PreToolUse per call, none failed. No SessionEnd line was printed.
- **Warnings:** the SessionEnd timeout is clamped to 3 s, for the root file and for the cct plugin's own `hooks.json`; the
  plugin's file is read, but its hooks did not run.
- **Left behind:** the removal line deletes the file, not the folder `%ProgramData%\OpenAI\Codex`.
