# Windows: move to the plugin, and to a new release

[Back to README](../README.md)

| You have | Go to |
|---|---|
| the toolkit v4.x, with its hooks copied into `~/.claude/` | [From v4.x to the plugin](#from-v4x-to-the-plugin) |
| the plugin, and want a newer release | [Later releases](#later-releases) |

On Linux `scripts/install-user-level-linux.sh` does this. Optional plugins need `--with <names>`, and it prints what is left for you: Jev and the restart.

## From v4.x to the plugin

```mermaid
flowchart LR
  A["Install<br/>the plugin"] --> B["Copy<br/>CLAUDE.md"] --> C["Take old hooks out<br/>of settings.json"] --> D["Move old files<br/>to a backup"] --> E["Restart,<br/>check"]
```

Keep this order. The plugin comes before anything is removed, so the machine is never without its guards. If step 1 fails, stop: the old copies still protect you.

### 1. Install the plugin

In Claude Code:

```
/plugin marketplace add dagonet/claude-code-toolkit#v7.7.0
/plugin install cct@dagonet
```

`claude plugin list` must show `cct@dagonet` at `7.7.0`. While the old hooks are still registered, the plugin steps aside for them, so nothing runs twice.

Parts of v4.x that are now [optional plugins](../README.md#optional-plugins) do not come with it. Install those you use:

```
/plugin install cct-guards@dagonet
/plugin install cct-learning@dagonet
/plugin install cct-helpers@dagonet
/plugin install dotnet-tools@dagonet
```

Some commands and agents have new names; the list is in the v7.0.0 section of the [CHANGELOG](../CHANGELOG.md).

### 2. Copy CLAUDE.md

Back up `~/.claude/CLAUDE.md`, then copy `user-level-reference/CLAUDE.md` over it. Take your own lines along.

### 3. Take the old hooks out of settings.json

1. Copy `~/.claude/settings.json` to `settings.json.bak-<date>`.
2. Delete each hook entry whose `args` name one of these files in `~/.claude/hooks/`, and any group that is empty after that:

   | File | Event | Matcher |
   |---|---|---|
   | `no-push-main.sh` | `PreToolUse` | `Bash\|PowerShell` |
   | `deny-secret-reads.sh` | `PreToolUse` | `Read\|Bash` |
   | `deny-hang-shapes.sh` | `PreToolUse` | `Bash` |
   | `model-floor.sh` | `PreToolUse` | `Agent` |
   | `bash-output-guard.sh` | `PostToolUse` | `Bash\|PowerShell` |
   | `verify-hooks.sh` | `SessionStart` | |

3. Keep the time hook (`UserPromptSubmit`) and every hook of your own.
4. Set `"outputStyle": "cct:pm-report"`.

### 4. Move the old files to a backup

`scripts/lib/v4-user-leftovers.txt` lists them, relative to `~/.claude/`: agents, skills, the report style and hooks.

- Move them to `~/.claude/v4-leftovers.bak-<date>/` and keep the folders.
- **Not into `skills/` or `agents/`:** a copy there would still be loaded.
- Delete `~/.claude/hooks/lib/` and then `~/.claude/hooks/`, each only if it is empty. Hooks of other tools stay.

### 5. Jev, if you use it

Install `cct-jev`. Then type `/cct-jev:jev off` and `/cct-jev:jev on` in each checkout where it was on. That removes the old registration.

### 6. Restart and check

Restart all sessions; a running one keeps its old hooks. Then, in the toolkit checkout:

```bash
bash scripts/verify-user-level-drift.sh v7.7.0
```

It must report 0 drift.

### Back to v4.x

Move the files back, restore `settings.json.bak-<date>` and restart. Do not just uninstall the plugin: projects that are on v5.0 or later then refuse every tool call.

## Later releases

The plugin is pinned to a tag. `claude plugin update` does not move it, so you remove the marketplace and add it again at the new tag. **That also uninstalls every other `@dagonet` plugin and deletes its options.**

Run this outside your projects, from a normal terminal:

1. **Is the tag there?** `git ls-remote --tags https://github.com/dagonet/claude-code-toolkit refs/tags/<new tag>`
2. **Write down** each `@dagonet` plugin and whether it is enabled: `claude plugin list --json`. For one with options: `claude plugin configure <name>@dagonet --json`. Options can hold secrets, so keep them out of chats and commits.
3. **Move:**
   ```bash
   claude plugin marketplace remove dagonet
   claude plugin marketplace add dagonet/claude-code-toolkit#<new tag>
   claude plugin install cct@dagonet
   ```
   Between the first and the last line toolkit projects refuse every tool call.
4. **Restore the others,** each one from your list:
   - `claude plugin install <name>@dagonet`
   - its options, as JSON on stdin: `claude plugin configure <name>@dagonet --values-stdin`
   - `claude plugin disable <name>@dagonet`, if it was off
5. **Pull the toolkit checkout** to the same tag.
6. **Restart every session,** then run the drift check from [step 6](#6-restart-and-check) with the new tag. A session that was not restarted cannot sync.

Coming from v6.x: `cct-guards`, `cct-learning`, `cct-helpers` and `cct-jev` were part of `cct` then and are not on your list. Install those you use.

### If a project had its own installation

Installed for one project (`"scope": "project"` in the list of step 2), the plugin loses that record, and `"cct@dagonet": true` can vanish from the project's `.claude/settings.json`.

- Run `git status` there. If the file changed: `git checkout -- .claude/settings.json`.
- If a session offers to install the plugin again, answer "user scope". That covers all projects.
