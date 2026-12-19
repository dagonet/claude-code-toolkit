#!/usr/bin/env bash
# hooks/lib/codex.sh
#
# Codex CLI payload layer: lets the existing guards recognise an OpenAI Codex
# session and read the paths an `apply_patch` call touches. Facts measured in
# docs/plans/2026-12-19-codex-measurements.md (M8 patch shape, M9 Windows
# separators, M10 no CODEX* env var reaches hooks).
#
# Source it from a hook:  . "$(dirname "$0")/lib/codex.sh"
# Needs only json.sh (pulled in here); no new dependency.

_CX_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$_CX_DIR/json.sh"

# cx_is_codex <payload> -- rc 0 when the payload is Codex's: the basename of
# transcript_path (either separator) matches rollout-*.jsonl (M10). turn_id is
# not used, SessionStart payloads have none.
cx_is_codex() {
  json_fields "$1" transcript_path || return 1
  local _cx_t=${JF[0]}
  _cx_t=${_cx_t##*/}
  _cx_t=${_cx_t##*\\}
  case "$_cx_t" in rollout-*.jsonl) return 0 ;; esac
  return 1
}

# cx_patch_paths <payload> -- prints every path an apply_patch touches, one per
# line: Add, Update, Delete and both sides of a Move. Relative paths are
# resolved against cwd. rc 3 when the patch text cannot be parsed (unreadable
# payload, no Begin/End markers, or no file header at all).
cx_patch_paths() {
  json_fields "$1" cwd tool_input.command || return 3
  local _cx_cwd=${JF[0]} _cx_patch=${JF[1]} _cx_line _cx_p _cx_begin=0 _cx_end=0 _cx_out=""
  while IFS= read -r _cx_line || [ -n "$_cx_line" ]; do
    _cx_line=${_cx_line%$'\r'}
    _cx_p=""
    case "$_cx_line" in
      "*** Begin Patch") _cx_begin=1 ;;
      "*** End Patch") _cx_end=1 ;;
      "*** Add File: "*) _cx_p=${_cx_line#"*** Add File: "} ;;
      "*** Update File: "*) _cx_p=${_cx_line#"*** Update File: "} ;;
      "*** Delete File: "*) _cx_p=${_cx_line#"*** Delete File: "} ;;
      "*** Move to: "*) _cx_p=${_cx_line#"*** Move to: "} ;;
    esac
    [ -n "$_cx_p" ] || continue
    case "$_cx_p" in
      /* | \\* | [A-Za-z]:[/\\]*) ;;
      *) _cx_p="${_cx_cwd%/}/$_cx_p" ;;
    esac
    _cx_out="$_cx_out$_cx_p"$'\n'
  done <<< "$_cx_patch"
  [ "$_cx_begin" = 1 ] && [ "$_cx_end" = 1 ] && [ -n "$_cx_out" ] || return 3
  printf '%s' "$_cx_out"
}

# cx_project_root <payload> -- CLAUDE_PROJECT_DIR if set, else the git
# toplevel of cwd, else cwd.
cx_project_root() {
  if [ -n "${CLAUDE_PROJECT_DIR:-}" ]; then
    printf '%s\n' "$CLAUDE_PROJECT_DIR"
    return 0
  fi
  json_fields "$1" cwd || return 1
  local _cx_cwd=${JF[0]} _cx_top
  if _cx_top=$(git -C "$_cx_cwd" rev-parse --show-toplevel 2>/dev/null) && [ -n "$_cx_top" ]; then
    printf '%s\n' "$_cx_top"
  else
    printf '%s\n' "$_cx_cwd"
  fi
}
