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

# cx_is_codex <payload> -- rc 0 when the payload is Codex's: the launcher
# started this hook (CCT_CODEX_LAUNCHER=1; Codex may send transcript_path null),
# or the basename of transcript_path, or of agent_transcript_path
# (transcript_path may be missing on SubagentStop, M3), either separator,
# matches rollout-*.jsonl (M10). turn_id is not used, SessionStart payloads have
# none.
cx_is_codex() {
  [ "${CCT_CODEX_LAUNCHER:-}" = 1 ] && return 0
  json_fields "$1" transcript_path agent_transcript_path || return 1
  local _cx_t _cx_i
  for _cx_i in 0 1; do
    _cx_t=${JF[_cx_i]}
    _cx_t=${_cx_t##*/}
    _cx_t=${_cx_t##*\\}
    case "$_cx_t" in rollout-*.jsonl) return 0 ;; esac
  done
  return 1
}

# _cx_trim <text> -- sets _CX_T to the text without leading/trailing whitespace.
_cx_trim() {
  _CX_T=$1
  _CX_T=${_CX_T#"${_CX_T%%[![:space:]]*}"}
  _CX_T=${_CX_T%"${_CX_T##*[![:space:]]}"}
}

# _cx_lcdrive <path> -- sets _CX_D to the path with a leading drive letter in
# lower case (`C:/x` -> `c:/x`), so callers can compare paths as strings.
_cx_lcdrive() {
  _CX_D=$1
  local _cx_u=ABCDEFGHIJKLMNOPQRSTUVWXYZ _cx_l=abcdefghijklmnopqrstuvwxyz _cx_n
  case "$_CX_D" in
    [A-Za-z]:*)
      _cx_n=${_cx_u%%"${_CX_D:0:1}"*}
      [ "${#_cx_n}" -ge 26 ] || _CX_D="${_cx_l:${#_cx_n}:1}${_CX_D:1}" ;;
  esac
}

# _cx_resolve <cwd> <path> -- sets _CX_R to the path with `\` turned into `/`,
# joined to cwd when relative, `.`/`..` resolved lexically (no filesystem
# access), and a drive letter in lower case. rc 3 when the answer would be
# wrong: a cwd or path that starts with `//` (UNC: server and share are not
# segments `..` may remove; on Linux `//x` is `/x`), a relative path with an
# empty or relative cwd, a drive-relative path (`C:x`), a path that starts with
# `/` under a cwd with a drive letter (Windows takes the cwd's drive), or a `..`
# above the root.
_cx_resolve() {
  local _cx_c=${1//\\//} _cx_p=${2//\\//} _cx_root _cx_s _cx_i
  local -a _cx_segs _cx_st=()
  case "$_cx_c" in //*) return 3 ;; esac
  case "$_cx_p" in
    //*) return 3 ;;
    /*) case "$_cx_c" in [A-Za-z]:*) return 3 ;; esac ;;
    [A-Za-z]:/*) ;;
    [A-Za-z]:*) return 3 ;;
    *) [ -n "$_cx_c" ] || return 3
       _cx_p="${_cx_c%/}/$_cx_p" ;;
  esac
  _cx_lcdrive "$_cx_p"
  _cx_p=$_CX_D
  case "$_cx_p" in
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
# A drive letter is printed in lower case. Header lines are matched after
# trimming surrounding whitespace, so an indented context line that reads like
# a header adds its path (over-reporting is safe). rc 3 when the answer would
# otherwise be wrong: unreadable payload, no Begin/End markers, no file header,
# a header with an empty path, any other line starting with `***` in column 1
# (an indented one is patch content, e.g. a comment banner), a cwd or path
# starting with `//`, a relative path with no absolute cwd, a drive-relative
# path, a `/` path under a drive-letter cwd, or a `..` above the root (M8, M9).
cx_patch_paths() {
  json_fields "$1" cwd tool_input.command || return 3
  local _cx_cwd=${JF[0]} _cx_patch=${JF[1]} _cx_line _cx_raw _cx_p _cx_h _cx_begin=0 _cx_end=0 _cx_out=""
  local _cx_cr _cx_nl
  _cx_cr=$(printf '\r')
  _cx_nl='
'
  while IFS= read -r _cx_line || [ -n "$_cx_line" ]; do
    _cx_raw=$_cx_line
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
      "***"*) case "$_cx_raw" in "***"*) return 3 ;; esac ;;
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

# _cx_slash <path> -- prints the path with `/` separators, a drive letter in
# lower case and no trailing separator (a bare root such as `/` or `c:/` is
# kept).
_cx_slash() {
  local _cx_p=${1//\\//}
  while :; do
    case "$_cx_p" in
      / | [A-Za-z]:/) break ;;
      */) _cx_p=${_cx_p%/} ;;
      *) break ;;
    esac
  done
  _cx_lcdrive "$_cx_p"
  printf '%s\n' "$_CX_D"
}

# cx_project_root <payload> -- the git toplevel of the payload's cwd; `/`
# separators, lower-case drive letter, no trailing separator.
# CLAUDE_PROJECT_DIR is not read: Codex never sets it, so a value there was
# inherited and may name another session's project. Non-zero when the payload
# cannot be read, its cwd is empty, relative (git would resolve it against the
# hook's own directory) or starts with `//`, or cwd is in no git work tree.
cx_project_root() {
  json_fields "$1" cwd || return 1
  local _cx_cwd=${JF[0]} _cx_top
  case "${_cx_cwd//\\//}" in
    //*) return 1 ;;
    /* | [A-Za-z]:/*) ;;
    *) return 1 ;;
  esac
  _cx_top=$(git -C "$_cx_cwd" rev-parse --show-toplevel 2>/dev/null) && [ -n "$_cx_top" ] || return 1
  _cx_slash "$_cx_top"
}
