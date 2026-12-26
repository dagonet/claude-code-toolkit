# Project Context

## Project

- **Name**: {{PROJECT_NAME}}
- **Tech stack**: {{TECH_STACK}}
- **Repository**: {{REPO_URL}}
- **Solution file**: `{{SOLUTION_FILE}}`
- **MAUI project**: `{{MAUI_PROJECT}}`
- **Test project**: `{{TEST_PROJECT}}`
- **Branch strategy**: feature branches per task, PR into the trunk — the branch named under Protected branches below (see AGENT_TEAM.md Mode Behavior Table for naming convention). Prose for humans — **no hook reads this line**, and it is deliberately placeholder-free: nothing fills a placeholder here on a sync, so one would report unresolved on every apply, forever, on a value that is supposed to be there.
<!-- THE line the protection hooks read; space- or comma-separated names.
     EDIT THIS if your trunk is not main/master — nothing fills it in for you,
     and a trunk that is not named here is NOT protected.
     Absent, empty, or an unfilled {{...}} all fall back to `main master`;
     `none` protects nothing (branch rules only; a PR merge stays gated). -->
- **Protected branches**: main master
<!-- Optional. A merge onto a matching branch still needs a fresh gate
     artifact, exactly like a protected branch, but a PUSH to it stays
     ungated -- for a session/worktree branch that lands milestones before one
     PR. GLOBS, space- or comma-separated. Absent, `none`, or empty all mean
     "no gate-checked branches"; an unfilled {{...}} is reported, not silently
     dropped. A branch listed here AND above is still protected. -->
- **Gate-checked branches**: none <!-- setup fills {{GATE_CHECKED_BRANCHES}}; none = no branch is gate-checked (the merge guard demands a gate artifact only on the branches listed here) -->

## Commands

- **Build**: {{BUILD_COMMAND}}
- **Run**: `dotnet build {{MAUI_PROJECT}} -f net9.0-windows10.0.19041.0 -t:Run`
- **Test**: {{TEST_COMMAND}}
- **Format**: `dotnet format {{SOLUTION_FILE}}`
- **Lint**: `dotnet format {{SOLUTION_FILE}} --verify-no-changes`
- **Gate**: `dotnet format {{SOLUTION_FILE}} --verify-no-changes && dotnet build {{SOLUTION_FILE}} && dotnet test`
<!-- - **Test paths**: src/ tests/ -- optional, unset here by default; unset = every commit runs **Test**; space-separated git pathspecs of code a test could exercise; a commit touching none of them (staged, unstaged or untracked) skips **Test** for that commit only, and the merge gate still runs in full; plain paths/globs only -- ':' pathspec magic is ignored; the skip applies only to a lone `git commit` (a quoted-heredoc -m message is fine), never to a chained command or -a/-i/-o -->
<!-- - **Gate extra**: bash scripts/lint.sh && bash scripts/typecheck.sh -- optional, unset here by default; the Gate legs beyond **Test**; honoured only when **Gate** is exactly `<Test> && <Gate extra>` (R-A) -- lets the merge gate reuse a passing commit-time **Test** run for the same content instead of re-running it -->
<!-- - **Subagent default model**: sonnet -- optional, unset here by default; unset = `sonnet`; one of `haiku`, `sonnet`, `opus`, `fable`: the model a sub-agent spawn gets when neither the call nor its agent file sets one -- general-purpose and built-in agents otherwise inherit the orchestrator's (most expensive) model -->
<!-- - **Test timeout**: 540 -- optional, unset here by default; unset = 540; whole seconds, 30-3300: how long the per-commit **Test** may run before pre-commit-test.sh stops it and every process it started and REFUSES the commit (the harness kills a hook at its own timeout and lets the call through, so this budget must fire first); it also bounds the Gate fallback used when there is no **Test**, so a slow Gate-only repo is refused at the budget (540 s unset); keep **Test** a fast subset and put the full suite in **Gate** / **Gate extra** -->
- **Post-edit build**: none <!-- setup fills {{POST_EDIT_BUILD}}; none = no post-edit build -->
<!-- Post-edit build runs after every Edit/Write if `cct-guards` is installed; `none` is a real no-op here (unlike Gate), and an unfilled {{...}} is reported to stderr rather than run. -->
<!-- - **Always ask paths**: infra/ -- optional; agents never merge a PR that touches these -->
- **PO write surface**: none
<!-- extra path prefixes the PO may write directly, space-separated; `none` = the template default -->
<!-- Declaring BOTH means the Test runs on commit and the Gate does not, so no artifact is minted and every merge needs a separate `cct-gate`. Worth it only above roughly gate_seconds / (gate_seconds - test_seconds) commits per PR — measure yours. Below that, declare the Gate alone and leave the Test field empty: a literal `none` IS an opt-out here (fixed since v3.0.3) -- pre-commit-test.sh treats a trimmed, case-insensitive `none` as absent and falls through to the Gate, the same as leaving the field out. -->
<!-- Join Gate command steps with `&&`, never `;` — `;` discards an earlier step's failure status, so `<real gate> ; <anything>` exits 0 and the gate mints a pass artifact on a failing suite. -->

## Paths

- **Worktree base**: {{WORKTREE_BASE}} (convention only — read by nothing mechanical; Claude Code's own EnterWorktree always uses `<repo>/.claude/worktrees/` and cannot be redirected)
- **Architecture docs**: `README.md`, `docs/`
- **Database directory**: `{{DB_DIRECTORY}}`  <!-- optional: remove if project doesn't use SQLite -->
- **Database file**: `{{DB_PATH}}`  <!-- optional: remove if project doesn't use SQLite -->
- **Log location**: {{LOG_PATH}}

## Workflow Configuration

- **Task source**: `plan-files`
- **Max parallel workstreams**: 5
- **Commit convention**: `feat:`, `fix:`, `chore:`, `test:`, `docs:` prefixes
- **Issue labels** (github-issues mode only): `feature`, `bug`, `tech-debt`

## Preprocessing

- **Ollama**: available (MCP: `ollama-tools`) -- see the `mcp-usage` skill (if `cct-helpers` is installed) for usage rules
- **Context7**: available (MCP: `context7`)
