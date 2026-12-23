#!/usr/bin/env bash
# hooks/codex-context.sh -- SessionStart, machine class, polarity open.
# Claude Code loads CLAUDE.md, .claude/project-instructions.md and the unscoped .claude/rules/*.md (no `paths:` key in
# their leading --- frontmatter) itself; Codex does not. Under Codex only, this hook prints them as SessionStart
# additionalContext (measured: docs/plans/2026-12-19-codex-measurements.md M4), rules in C filename order:
#   {"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"<CLAUDE.md>\n\n<project-instructions.md>\n\n<rule>..."}}
# Codex keeps only the start and end of a hook text over about 10,000 characters (measured: M16), so above 8,000
# bytes the text opens with a line that names the files and says to read them in full.
# Unreadable or empty files are left out. Under Claude (or any payload that is not Codex's), without a readable
# CLAUDE.md, or with nothing to send, it prints nothing. Every error path prints nothing and exits 0: it never blocks.
# Project dir: the launcher's CLAUDE_PROJECT_DIR (CCT_CODEX_LAUNCHER=1), else the git toplevel of the payload cwd.

[ -t 0 ] && exit 0
IFS= read -r -d '' payload || :   # a builtin: no process is started on a Claude SessionStart
# Cheap exit for Claude sessions: no JSON parser is started unless the payload could be Codex's. Under the launcher it
# always is, also with transcript_path null.
case $payload in *rollout-*) ;; *) [ "${CCT_CODEX_LAUNCHER:-}" = 1 ] || exit 0 ;; esac

here=$(cd "$(dirname "$0")" && pwd) || exit 0
. "$here/lib/codex.sh" 2>/dev/null || exit 0
cx_is_codex "$payload" || exit 0

if [ "${CCT_CODEX_LAUNCHER:-}" = 1 ] && [ -d "${CLAUDE_PROJECT_DIR:-}" ]; then
  proj=$CLAUDE_PROJECT_DIR
else
  proj=$(cx_project_root "$payload") || exit 0
fi
[ -r "$proj/CLAUDE.md" ] || exit 0

# cc_scoped <file>: rc 0 when the file opens with a --- frontmatter block that has a `paths:` key (a scoped rule).
cc_scoped() {
  local l n=0
  while IFS= read -r l || [ -n "$l" ]; do
    n=$((n + 1))
    if [ "$n" = 1 ]; then [ "$l" = --- ] || return 1; continue; fi
    [ "$l" = --- ] && return 1
    case $l in paths:*) return 0 ;; esac
  done < "$1"
  return 1
}

files=()
LC_COLLATE=C
for f in "$proj/CLAUDE.md" "$proj/.claude/project-instructions.md" "$proj"/.claude/rules/*.md; do
  [ -f "$f" ] && [ -r "$f" ] && [ -s "$f" ] || continue
  case $f in "$proj"/.claude/rules/*) cc_scoped "$f" && continue ;; esac
  files+=("$f")
done
[ "${#files[@]}" -gt 0 ] || exit 0

# cc_encode: stdin text -> the JSON answer on stdout, with the parser json.sh already settled on.
cc_encode() {
  case $(json_parser) in
    node) node -e 'let s="";process.stdin.setEncoding("utf8");process.stdin.on("data",c=>s+=c).on("end",()=>process.stdout.write(JSON.stringify({hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:s}})))' ;;
    python3) python3 -c 'import json,sys;print(json.dumps({"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":sys.stdin.buffer.read().decode("utf-8","replace")}}),end="")' ;;
    jq) jq -Rsj '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:.}}' ;;
    *) return 1 ;;
  esac
}

note=
if [ "$(cat "${files[@]}" 2>/dev/null | wc -c)" -gt 8000 ]; then
  note="IMPORTANT: the project instructions below are too long for Codex and are cut in the middle. Before any other work, read each of these files in full. Codex cuts long command output too, so read at most 20,000 bytes per command:"
  for f in "${files[@]}"; do note+=$'\n'"- $f ($(($(wc -c < "$f"))) bytes)"; done
  note+=$'\n\n'
fi

out=$({ printf '%s' "$note"; sep=; for f in "${files[@]}"; do printf '%s' "$sep"; cat "$f"; sep=$'\n\n'; done; } 2>/dev/null | cc_encode 2>/dev/null) || exit 0
[ -n "$out" ] && printf '%s\n' "$out"
exit 0
