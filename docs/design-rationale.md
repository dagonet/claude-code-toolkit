# Design rationale: why the template files say what they say

[Back to README](../README.md)

`CLAUDE.md` and `AGENT_TEAM.md` hold facts and instructions only. The reasons are here, so that an instruction can stay short.

Check 35 in `scripts/verify-template-consistency.sh` caps the size of both files. A cap is only ever lowered. The measured sizes are in [Context Budget](architecture.md#context-budget).

## CLAUDE.md

- **Facts, not procedures.** The test for a line: would removing it cause a mistake? A procedure goes into a skill, an "always do X" into a hook, a rule for some files into `.claude/rules/`.
- **`AGENT_TEAM.md` loads on demand.** The bootstrap names the moments when to read it. Without a named moment nobody finds a rule that is in there.
- **No numbers about other files.** A line count in prose is wrong after the next edit, and nothing notices.
- **A tier's team size is a cap.** Teams filled up to the table's maximum cost too much on ordinary tasks. Going up needs a reason, staying low does not.
- **No `Explore` for a file that is already named.** The agent that does the work reads the file anyway.
- **One command, no placeholders.** *Quick Start* names `cct-gate`; the build and test commands are in `PROJECT_CONTEXT.md`. An unfilled placeholder would look like a broken template.
- **Language rules are in `.claude/rules/`.** They load when a matching file is touched, not in every session.

### The import line at the end

- `CLAUDE.md` belongs to the template and is the same in every project of a variant, apart from its placeholders. The project's own text is in `.claude/project-instructions.md`, which the last line imports.
- Only `CLAUDE.md` can do this, because only there an `@import` line works. `AGENT_TEAM.md` and `.gitattributes` keep a `PROJECT-CUSTOM` region inside the file.
- `hooks/deny-claude-md-writes.sh` refuses edits to `CLAUDE.md`, because the next sync would overwrite them.

### The word `context-mode`

That plugin appends its own text to any `CLAUDE.md` that does not contain the word, at every start of its server. The hook above cannot stop it, because it is not an editing tool. One comment line with the word prevents it. Checks 26 and 37 keep it there.

## AGENT_TEAM.md

- **One file for all variants.** It is byte-identical in all six. What differs between projects is in `PROJECT_CONTEXT.md`.
- **No table of who may use which tool.** The `tools:` line of the agent file is the truth. A copy would go stale: a session once asked the architect for an edit it has no tool for.
- **The product owner's limits are bullets, not prose.** Each names one behaviour. `hooks/enforce-delegation.sh` enforces the ones about editing and building.
- **Model names are aliases only.** A full model id bypasses a model proxy. The one exception for proxies is in `user-level-reference/settings-reference.md`.
- **Agents open skills on demand**, from the `## Skills` table in their own file. Until v4.5.0 every spawn prompt had to carry a list of skills, and a coder for a small task started with about 29 KB of instructions.
- **The steps for a missing report stay complete.** An agent follows them literally while something is going wrong.
- **No copy of the `PROJECT_CONTEXT.md` template.** The copy that used to be here drifted from the real one.
