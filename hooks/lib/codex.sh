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

# _cx_trim <text> -- sets _CX_T to the text without leading/trailing whitespace.
_cx_trim() {
  _CX_T=$1
  _CX_T=${_CX_T#"${_CX_T%%[![:space:]]*}"}
  _CX_T=${_CX_T%"${_CX_T##*[![:space:]]}"}
}

# _cx_resolve <cwd> <path> -- sets _CX_R to the path with `\` turned into `/`,
# joined to cwd when relative, and `.`/`..` resolved lexically (no filesystem
# access). rc 3 when the answer would be wrong: a relative path with an empty
# or relative cwd, a drive-relative path (`C:x`), or a `..` above the root.
_cx_resolve() {
  local _cx_c=${1//\\//} _cx_p=${2//\\//} _cx_root _cx_s _cx_i
  local -a _cx_segs _cx_st=()
  case "$_cx_p" in
    /* | [A-Za-z]:/*) ;;
    [A-Za-z]:*) return 3 ;;
    *) [ -n "$_cx_c" ] || return 3
       _cx_p="${_cx_c%/}/$_cx_p" ;;
  esac
  case "$_cx_p" in
    //*) _cx_root=// ;;
    /*) _cx_root=/ ;;
    [A-Za-z]:/*) _cx_root=${_cx_p:0:3} ;;
    *) return 3 ;;
  esac
  IFS=/ read -ra _cx_segs <<< "${_cx_p#"$_cx_root"}"
  for _cx_s in "${_cx_segs[@]}"; do
    case "$_cx_s" in
      "" | .) ;;
      ..) [ "${#_cx_st[@]}" -gt 0 ] || return 3
          unset "_cx_st[$((${#_cx_st[@]} - 1))]" ;;
      *) _cx_st+=("$_cx_s") ;;
    esac
  done
  _CX_R=$_cx_root
  for _cx_i in "${!_cx_st[@]}"; do
    _CX_R="$_CX_R${_cx_st[_cx_i]}/"
  done
  [ "$_CX_R" = "$_cx_root" ] || _CX_R=${_CX_R%/}
}

# cx_patch_paths <payload> -- prints every path an apply_patch touches, one per
# line: Add, Update, Delete and both sides of a Move, with `/` separators.
# Relative paths are resolved against cwd; `.` and `..` are resolved lexically.
# Header lines are matched after trimming surrounding whitespace. rc 3 when the
# answer would otherwise be wrong: unreadable payload, no Begin/End markers, no
# file header, a header with an empty path, any other line starting with `***`,
# a relative path with no absolute cwd, a drive-relative path, or a `..` above
# the root (M8, M9).
cx_patch_paths() {
  json_fields "$1" cwd tool_input.command || return 3
  local _cx_cwd=${JF[0]} _cx_patch=${JF[1]} _cx_line _cx_p _cx_h _cx_begin=0 _cx_end=0 _cx_out=""
  local _cx_cr _cx_nl
  _cx_cr=$(printf '\r')
  _cx_nl='
'
  while IFS= read -r _cx_line || [ -n "$_cx_line" ]; do
    _cx_trim "${_cx_line%"$_cx_cr"}"
    _cx_line=$_CX_T
    _cx_h=0
    case "$_cx_line" in
      "*** Begin Patch") _cx_begin=1 ;;
      "*** End Patch") _cx_end=1 ;;
      "*** End of File") ;;
      "*** Add File:"*) _cx_h=1; _cx_p=${_cx_line#"*** Add File:"} ;;
      "*** Update File:"*) _cx_h=1; _cx_p=${_cx_line#"*** Update File:"} ;;
      "*** Delete File:"*) _cx_h=1; _cx_p=${_cx_line#"*** Delete File:"} ;;
      "*** Move to:"*) _cx_h=1; _cx_p=${_cx_line#"*** Move to:"} ;;
      "***"*) return 3 ;;
    esac
    [ "$_cx_h" = 1 ] || continue
    _cx_trim "$_cx_p"
    [ -n "$_CX_T" ] || return 3
    _cx_resolve "$_cx_cwd" "$_CX_T" || return 3
    _cx_out="$_cx_out$_CX_R$_cx_nl"
  done <<< "$_cx_patch"
  [ "$_cx_begin" = 1 ] && [ "$_cx_end" = 1 ] && [ -n "$_cx_out" ] || return 3
  printf '%s' "$_cx_out"
}

# _cx_slash <path> -- prints the path with `/` separators and no trailing
# separator (a bare root such as `/` or `C:/` is kept).
_cx_slash() {
  local _cx_p=${1//\\//}
  while :; do
    case "$_cx_p" in
      / | [A-Za-z]:/) break ;;
      */) _cx_p=${_cx_p%/} ;;
      *) break ;;
    esac
  done
  printf '%s\n' "$_cx_p"
}

# cx_project_root <payload> -- CLAUDE_PROJECT_DIR if set, else the git
# toplevel of cwd, else cwd; `/` separators, no trailing separator. Non-zero
# when the payload cannot be read or carries no cwd (never the hook's own
# directory).
cx_project_root() {
  if [ -n "${CLAUDE_PROJECT_DIR:-}" ]; then
    _cx_slash "$CLAUDE_PROJECT_DIR"
    return 0
  fi
  json_fields "$1" cwd || return 1
  local _cx_cwd=${JF[0]} _cx_top
  [ -n "$_cx_cwd" ] || return 1
  if _cx_top=$(git -C "$_cx_cwd" rev-parse --show-toplevel 2>/dev/null) && [ -n "$_cx_top" ]; then
    _cx_slash "$_cx_top"
  else
    _cx_slash "$_cx_cwd"
  fi
}
