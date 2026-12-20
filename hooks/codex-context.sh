#!/usr/bin/env bash
# hooks/codex-context.sh -- SessionStart, machine class, polarity open.
# Claude Code loads CLAUDE.md and .claude/project-instructions.md itself; Codex does not. Under Codex only, this
# hook prints them as SessionStart additionalContext (measured: docs/plans/2026-12-19-codex-measurements.md M4):
#   {"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"<CLAUDE.md>\n\n<project-instructions.md>"}}
# Under Claude (or any payload that is not Codex's) it prints nothing. Every error path prints nothing and exits 0:
# this hook never blocks.
# Project dir: the launcher's CLAUDE_PROJECT_DIR (CCT_CODEX_LAUNCHER=1), else the git toplevel of the payload cwd.

[ -t 0 ] && exit 0
payload=$(cat 2>/dev/null) || exit 0
# Cheap exit for Claude sessions: no JSON parser is started unless the payload could be Codex's.
case $payload in *rollout-*) ;; *) exit 0 ;; esac

here=$(cd "$(dirname "$0")" && pwd) || exit 0
. "$here/lib/codex.sh" 2>/dev/null || exit 0
cx_is_codex "$payload" || exit 0

if [ "${CCT_CODEX_LAUNCHER:-}" = 1 ] && [ -d "${CLAUDE_PROJECT_DIR:-}" ]; then
  proj=$CLAUDE_PROJECT_DIR
else
  proj=$(cx_project_root "$payload") || exit 0
fi
[ -f "$proj/CLAUDE.md" ] || exit 0

# cc_encode: stdin text -> the JSON answer on stdout, with the parser json.sh already settled on.
cc_encode() {
  case $(json_parser) in
    node) node -e 'let s="";process.stdin.setEncoding("utf8");process.stdin.on("data",c=>s+=c).on("end",()=>process.stdout.write(JSON.stringify({hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:s}})))' ;;
    python3) python3 -c 'import json,sys;print(json.dumps({"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":sys.stdin.buffer.read().decode("utf-8","replace")}}),end="")' ;;
    jq) jq -Rsj '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:.}}' ;;
    *) return 1 ;;
  esac
}

out=$({ cat "$proj/CLAUDE.md"; if [ -f "$proj/.claude/project-instructions.md" ]; then printf '\n\n'; cat "$proj/.claude/project-instructions.md"; fi; } 2>/dev/null | cc_encode 2>/dev/null) || exit 0
[ -n "$out" ] && printf '%s\n' "$out"
exit 0
