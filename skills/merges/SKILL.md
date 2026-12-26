---
name: merges
description: Say whether agents may merge pull requests in this project (/cct:merges on, off or status). The user types it; a hook answers.
disable-model-invocation: true
argument-hint: "[on|off|status]"
---

# Merge consent

`/cct:merges` is answered by a plugin hook before any model call. You are reading this because the hook did not run.

Tell the user that the command did nothing and that merge consent is unchanged, then stop. Do not create, edit or remove anything under `~/.claude/cct/`, and do not try to switch consent any other way. Codex has no such command: agents there never merge.
