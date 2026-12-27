#!/usr/bin/env bash
# data.sh -- a project's data folder, for what is not for the repository (v7.7.0, B-46; design:
# docs/plans/2026-12-27-data-design.md). Sourced: sets no options, never exits. bin/cct-data is its command.
#
#   dd_locate <dir>  finds the project of <dir> and its data folder. Sets DD_TOP, DD_DIR (as written) and DD_REAL (links
#                    resolved; it may not exist). Returns 1 with DD_WHY when the folder may not be used.
#   dd_rows          one line per row of DD_REAL/INDEX.md, tab-separated: name, keep until
#   dd_report | dd_init | dd_clean | dd_inventory
#
# Only dd_clean removes anything, and only entries directly in DD_REAL/tmp.
# File names and index cells are other people's text: they are printed through dd_safe.

_dd_lib=${BASH_SOURCE%/*}
. "$_dd_lib/backlog.sh"

DD_DAYS=14

dd_safe() { printf '%s' "$1" | LC_ALL=C tr '\n\r\t' '   ' | bl_safe; }

# _dd_within <path> <folder>: <folder> is <path> or one of its parents (-ef: links and letter case do not matter).
_dd_within() {
  local p=$1
  while :; do
    [ "$p" -ef "$2" ] && return 0
    case $p in /|'') return 1 ;; esac
    p=${p%/*}
    p=${p:-/}
  done
}

# _dd_repo <folder>: it or a parent holds .git, or is a bare repository. No git call: git's refusals (dubious
# ownership) would read as "no repository".
_dd_repo() {
  local p=$1
  while :; do
    [ -e "$p/.git" ] && return 0
    [ -f "$p/HEAD" ] && [ -d "$p/objects" ] && [ -d "$p/refs" ] && return 0
    case $p in /|'') return 1 ;; esac
    p=${p%/*}
    p=${p:-/}
  done
}

# _dd_top <dir>: the nearest folder upwards that holds .git, else <dir>.
_dd_top() {
  local start p
  start=$(CDPATH='' cd -P -- "$1" && pwd -P) || return 1
  p=$start
  while [ -n "$p" ] && [ "$p" != / ]; do
    [ -e "$p/.git" ] && { printf '%s' "$p"; return 0; }
    p=${p%/*}
  done
  printf '%s' "$start"
}

_dd_absolute() {
  case $1 in
    /*) return 0 ;;
    [A-Za-z]:/*) case ${OSTYPE:-} in msys*|cygwin*) return 0 ;; esac ;;
  esac
  return 1
}

_dd_no() {
  DD_WHY=$1
  return 1
}

dd_locate() {
  local f home a rest=
  DD_WHY= DD_DIR= DD_REAL=
  _dd_absolute "${HOME:-}" && home=$(CDPATH='' cd -P -- "$HOME" 2>/dev/null && pwd -P) || { _dd_no "HOME is not set to a folder"; return 1; }
  DD_TOP=$(_dd_top "$1") || { _dd_no "the current folder cannot be read"; return 1; }
  f=$(_bl_field "$DD_TOP" 'Data folder')
  case $f in
    ''|*'{{'*)
      bl_project "$DD_TOP"
      case $BL_PROJECT in ''|.|..|*/*) BL_PROJECT=${DD_TOP##*/} ;; esac
      case $BL_PROJECT in ''|.|..) _dd_no "the project has no name; set **Data folder** in PROJECT_CONTEXT.md"; return 1 ;; esac
      f=$HOME/cct-data/$BL_PROJECT ;;
    '~') f=$HOME ;;
    '~/'*) f=$HOME/${f#??} ;;
  esac
  DD_DIR=$f
  _dd_absolute "$f" || { _dd_no "the path is not absolute"; return 1; }
  case /$f/ in */../*) _dd_no "the path holds .."; return 1 ;; esac
  while [ "$f" != / ] && [ "${f%/}" != "$f" ]; do f=${f%/}; done
  # resolve the part that exists; the rest is appended as written
  a=$f
  while [ ! -e "$a" ] && [ ! -L "$a" ]; do rest=/${a##*/}$rest; a=${a%/*}; a=${a:-/}; done
  a=$(CDPATH='' cd -P -- "$a" 2>/dev/null && pwd -P) || { _dd_no "it is not a folder that can be entered"; return 1; }
  DD_REAL=${a%/}$rest
  DD_REAL=${DD_REAL:-/}
  [ "$DD_REAL" != / ] || { _dd_no "it is /"; return 1; }
  ! _dd_within "$home" "$DD_REAL" || { _dd_no "it is the home folder or a parent of it"; return 1; }
  ! _dd_within "$DD_TOP" "$DD_REAL" || { _dd_no "it is the project or a parent of it"; return 1; }
  ! _dd_repo "$a" || { _dd_no "it is inside a repository"; return 1; }
}

dd_rows() {
  [ -f "$DD_REAL/INDEX.md" ] || return 0
  LC_ALL=C awk '
    function trim(s) { gsub(/^[ \t`]+|[ \t`]+$/, "", s); return s }
    { sub(/^\357\273\277/, ""); sub(/\r$/, "") }
    /^[ \t]*\|/ {
      gsub(/\\\|/, "\001"); sub(/^[ \t]*\|/, ""); sub(/\|[ \t]*$/, "")
      n = split($0, c, "|")
      rule = 1
      for (i = 1; i <= n; i++) if (c[i] !~ /^[ \t:-]*$/) rule = 0
      if (rule) next
      if (!seen++) {
        what = 1; until = 3; head = 0
        for (i = 1; i <= n; i++) {
          t = tolower(trim(c[i]))
          if (t == "what") { what = i; head = 1 }
          if (t == "keep until") until = i
        }
        if (head) next
      }
      name = trim(c[what]); sub(/\/+$/, "", name); gsub(/\001/, "|", name)
      if (name != "") printf "%s\t%s\n", name, trim(c[until])
    }' "$DD_REAL/INDEX.md"
}

# _dd_date <text>: YYYY-MM-DD and a day that exists.
_dd_date() {
  local y m d max
  case $1 in [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;; *) return 1 ;; esac
  y=$((10#${1%%-*})) m=${1#*-} d=$((10#${1##*-}))
  m=$((10#${m%-*}))
  case $m in
    1|3|5|7|8|10|12) max=31 ;;
    4|6|9|11) max=30 ;;
    2) max=28; { [ $((y % 4)) = 0 ] && [ $((y % 100)) != 0 ]; } || [ $((y % 400)) = 0 ] && max=29 ;;
    *) return 1 ;;
  esac
  [ "$d" -ge 1 ] && [ "$d" -le "$max" ]
}

# _dd_old <path>: 0 nothing in it changed for DD_DAYS days, 1 something did, 2 it cannot be read. The date of a folder
# counts only when it holds no file at all. Links are not followed; a date in the future counts as new.
_dd_old() {
  local r min=$((DD_DAYS * 24 * 60 + 1))
  r=$(find "$1" ! -type d -mmin "-$min" -print 2>/dev/null) || return 2
  [ -z "$r" ] || return 1
  r=$(find "$1" ! -type d -print 2>/dev/null) || return 2
  [ -z "$r" ] || return 0
  r=$(find "$1" -type d -mmin "-$min" -print 2>/dev/null) || return 2
  [ -z "$r" ]
}

# _dd_section <title> <newline-separated safe lines>
_dd_section() {
  [ -n "$2" ] || return 0
  printf '%s (%s):\n' "$1" "$(printf '%s' "$2" | grep -c '')"
  printf '%s' "$2" | sed 's/^/  /'
}

# _dd_human: KiB on stdin line to a short size.
_dd_human() {
  awk -v k="$1" 'BEGIN { if (k < 1024) printf "%d K", k; else if (k < 1048576) printf "%.1f M", k / 1024; else printf "%.1f G", k / 1048576 }'
}

_dd_missing() {
  [ -d "$DD_REAL" ] && return 1
  printf 'no data folder: %s\nstart one with: cct-data --init\n' "$(dd_safe "$DD_DIR")"
}

dd_report() {
  _dd_missing && return 0
  local kb rows names today name until safe norow= noentry= past= unread= twice= old= at= shopts e nl='
'
  kb=$(du -sk -- "$DD_REAL" 2>/dev/null) && at= || at='at least '
  printf 'data folder: %s (%s%s)\n' "$(dd_safe "$DD_DIR")" "$at" "$(_dd_human "${kb%%[!0-9]*}")"
  [ -r "$DD_REAL" ] || { echo "it cannot be read"; return 1; }
  [ -f "$DD_REAL/INDEX.md" ] || echo "no INDEX.md: cct-data --init writes one"
  rows=$(dd_rows)
  names=$(printf '%s\n' "$rows" | cut -f1)
  today=$(date +%Y-%m-%d)
  while IFS=$'\t' read -r name until; do
    [ -n "$name" ] || continue
    safe=$(dd_safe "$name")
    case $name in
      */*|.|..) noentry=$noentry$safe$nl ;;
      *) [ -e "$DD_REAL/$name" ] || [ -L "$DD_REAL/$name" ] || noentry=$noentry$safe$nl ;;
    esac
    case $until in
      always) ;;
      *) if ! _dd_date "$until"; then unread="$unread$safe ($(dd_safe "$until"))$nl"
        elif [[ $until < $today ]]; then past="$past$safe ($until)$nl"; fi ;;
    esac
  done <<EOF
$rows
EOF
  while IFS= read -r name; do
    [ -z "$name" ] || twice=$twice$(dd_safe "$name")$nl
  done <<EOF
$(printf '%s\n' "$names" | LC_ALL=C sort | uniq -d)
EOF
  shopts=$(shopt -p dotglob nullglob)
  shopt -s dotglob nullglob
  for e in "$DD_REAL"/*; do
    name=${e##*/}
    case $name in INDEX.md|tmp) continue ;; esac
    printf '%s\n' "$names" | DD_NAME=$name awk '$0 == ENVIRON["DD_NAME"] { f = 1 } END { exit !f }' ||
      norow=$norow$(dd_safe "$name")$nl
  done
  if [ -d "$DD_REAL/tmp" ] && [ ! -L "$DD_REAL/tmp" ]; then
    for e in "$DD_REAL"/tmp/*; do
      ! _dd_old "$e" || old=$old$(dd_safe "${e##*/}")$nl
    done
  fi
  eval "$shopts"
  _dd_section 'no row' "$norow"
  _dd_section 'row without entry' "$noentry"
  _dd_section 'past its date' "$past"
  _dd_section 'date not readable' "$unread"
  _dd_section 'listed twice' "$twice"
  _dd_section "tmp/ older than $DD_DAYS days" "$old"
  [ -n "$norow$noentry$past$unread$twice$old" ] || echo "nothing to note"
}

dd_init() {
  mkdir -p -- "$DD_REAL/tmp" || return 1
  if [ ! -e "$DD_REAL/INDEX.md" ] && [ ! -L "$DD_REAL/INDEX.md" ]; then
    printf '# Data\n\nOne row per file or folder at the top of this folder. Keep until: YYYY-MM-DD or always. `tmp/` needs no row.\n\n| what | why it is kept | keep until |\n|---|---|---|\n' \
      >"$DD_REAL/INDEX.md" || return 1
  fi
  printf 'data folder: %s\n' "$(dd_safe "$DD_DIR")"
}

dd_clean() {
  _dd_missing && return 0
  [ -f "$DD_REAL/INDEX.md" ] || { echo "nothing removed: no INDEX.md, so this may not be a data folder"; return 1; }
  [ ! -L "$DD_REAL/tmp" ] || { echo "nothing removed: tmp/ is a symlink"; return 1; }
  [ -d "$DD_REAL/tmp" ] || { echo "nothing to remove: no tmp/"; return 0; }
  ( # in a subshell: the folder is entered once and checked, so a link put there later changes nothing
    CDPATH='' cd -P -- "$DD_REAL/tmp" 2>/dev/null && [ "$(pwd -P)" = "$DD_REAL/tmp" ] && [ -r . ] ||
      { echo "nothing removed: tmp/ cannot be entered"; exit 1; }
    shopt -s dotglob nullglob
    rc=0 n=0
    for e in ./*; do
      safe=tmp/$(dd_safe "${e#./}")
      _dd_old "$e"
      case $? in
        0) rm -rf -- "$e" 2>/dev/null
          if [ -e "$e" ] || [ -L "$e" ]; then echo "could not remove: $safe"; rc=1
          else echo "removed: $safe"; n=$((n + 1)); fi ;;
        2) if [ -e "$e" ] || [ -L "$e" ]; then echo "kept, cannot be read: $safe"; rc=1; fi ;;
      esac
    done
    [ "$n" != 0 ] || echo "nothing removed"
    exit "$rc" )
}

# ---- --inventory: names, sizes and dates only. The one file read is the list of installed plugins. Removes nothing
# but its own scratch folder.

# _dd_run <end, in $SECONDS> <out file> <command...>: 2 when the time is up (the command is ended), else its code.
_dd_run() {
  local end=$1 out=$2 pid
  shift 2
  [ "$SECONDS" -lt "$end" ] || return 2
  rm -f -- "$out" # a command ended earlier may still hold the old file
  "$@" >"$out" 2>/dev/null &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$SECONDS" -ge "$end" ]; then
      kill "$pid" 2>/dev/null
      wait "$pid" 2>/dev/null
      return 2
    fi
    sleep 0.1
  done
  wait "$pid"
}

# _dd_share <places left>: the end time of the next place, an equal share of what is left.
_dd_share() {
  local left=$((DD_END - SECONDS)) n=$1
  [ "$left" -gt 0 ] || { echo "$SECONDS"; return; }
  echo $((SECONDS + (left + n - 1) / n))
}

# _dd_scan <end> <path...>: one line per file in $DD_SCAN (links, inode, 512-byte blocks, mtime, path).
# Returns 1 when something could not be read, 2 when the time is up.
_dd_scan() {
  local end=$1
  shift
  _dd_run "$end" "$DD_SCAN" find "$@" -type f -exec stat "$DD_STATOPT" "$DD_STATFMT" {} +
}

# _dd_sum <label> <scan code>: one line for all of $DD_SCAN.
_dd_sum() {
  if [ "$2" = 2 ]; then printf '%s: not measured, it takes too long\n' "$1"; return; fi
  DD_LABEL=$1 DD_PART=$2 DD_ROOT= _dd_table all
}

# _dd_table <all|group> [rows]: groups $DD_SCAN by the first part of the path under $DD_ROOT (all: one group, named
# $DD_LABEL), largest first, the first [rows] of them.
_dd_table() {
  LC_ALL=C awk -v mode="$1" -v now="$(date +%s)" '
    $0 !~ /^[0-9]+ [0-9]+ [0-9]+ [0-9]+ / { next }
    {
      if ($1 > 1 && linked[$2]++) next
      kb = $3 / 2; t = $4 + 0; path = $0
      sub(/^[0-9]+ [0-9]+ [0-9]+ [0-9]+ /, "", path)
      if (mode == "all") g = ENVIRON["DD_LABEL"]
      else {
        g = substr(path, length(ENVIRON["DD_ROOT"]) + 2)
        sub(/\/.*/, "", g)
        if (mode == "project") {
          sub(/--claude-worktrees-.*/, "", g)
          if (index(g, ENVIRON["DD_HOMEKEY"]) == 1) g = substr(g, length(ENVIRON["DD_HOMEKEY"]) + 1)
        }
        if (mode == "version") { split(substr(path, length(ENVIRON["DD_ROOT"]) + 2), p, "/"); g = p[1] "/" p[2] "/" p[3] }
      }
      size[g] += kb; files[g]++
      if (!(g in new) || t > new[g]) new[g] = t
      if (!(g in old) || t < old[g]) old[g] = t
    }
    END {
      for (g in size) printf "%d\t%d\t%d\t%d\t%s\n", size[g], files[g], (now - new[g]) / 86400, (now - old[g]) / 86400, g
    }' "$DD_SCAN" | LC_ALL=C sort -t "$(printf '\t')" -k1,1nr -k5 >"$DD_SCAN.table"
  local kb files new old g n=0 rest=0 restkb=0
  while IFS=$'\t' read -r kb files new old g; do
    n=$((n + 1))
    if [ -n "${2:-}" ] && [ "$n" -gt "$2" ]; then rest=$((rest + 1)); restkb=$((restkb + kb)); continue; fi
    printf '%s%s: %s%s, %s files, newest %sd, oldest %sd\n' "${DD_INDENT:-}" "$(dd_safe "$g")" \
      "$([ "${DD_PART:-0}" = 0 ] || printf 'at least ')" "$(_dd_human "$kb")" "$files" "$new" "$old"
  done <"$DD_SCAN.table"
  [ "$rest" = 0 ] || printf '%s%s more: %s\n' "${DD_INDENT:-}" "$rest" "$(_dd_human "$restkb")"
  [ "$n" != 0 ] || printf '%s%s: nothing\n' "${DD_INDENT:-}" "${DD_LABEL:-all}"
}

_dd_plugins() { # <end> <claude folder>
  local cache=$2/plugins/cache list=$2/plugins/installed_plugins.json installed d key rc gone=()
  installed=$(grep -o '"installPath"[[:space:]]*:[[:space:]]*"[^"]*"' "$list" 2>/dev/null | sed 's/"$//;s/\\\\/\//g')
  if [ -z "$installed" ]; then echo "plugin versions not installed: not measured, no list of installed plugins"; return; fi
  for d in "$cache"/*/*/*; do
    [ -d "$d" ] || continue
    key=${d#"$cache"/}
    printf '%s\n' "$installed" | DD_KEY=/plugins/cache/$key awk '
      { k = ENVIRON["DD_KEY"]; sub(/\/$/, ""); if (substr($0, length($0) - length(k) + 1) == k) f = 1 }
      END { exit !f }' || gone+=("$d")
  done
  if [ ${#gone[@]} = 0 ]; then echo "plugin versions not installed: none"; return; fi
  _dd_scan "$1" "${gone[@]}"; rc=$?
  if [ "$rc" = 2 ]; then echo "plugin versions not installed: not measured, it takes too long"; return; fi
  echo "plugin versions not installed:"
  DD_ROOT=$cache DD_PART=$rc DD_INDENT='  ' _dd_table version 10
}

_dd_cache() { # <end> <folder>: one scan per entry, so a huge one does not hide the others
  local end=$1 d pass rc left i n slow='' todo=() late=()
  for d in "$2"/*; do todo+=("$d"); done
  [ ${#todo[@]} != 0 ] || { echo "~/.cache: nothing"; return; }
  : >"$DD_SCAN.all"
  for pass in 1 2; do # the second time for the big ones, with the time the others left
    n=${#todo[@]} i=0 late=()
    [ "$n" != 0 ] || break
    for d in "${todo[@]}"; do
      left=$((end - SECONDS))
      _dd_scan "$((SECONDS + (left > 0 ? (left + n - i - 1) / (n - i) : 0)))" "$d"
      rc=$?
      i=$((i + 1))
      if [ "$rc" = 2 ]; then late+=("$d"); else cat "$DD_SCAN" >>"$DD_SCAN.all"; fi
    done
    todo=()
    [ ${#late[@]} = 0 ] || todo=("${late[@]}")
  done
  for d in ${todo[@]+"${todo[@]}"}; do slow="$slow${slow:+, }$(dd_safe "${d##*/}")"; done
  mv "$DD_SCAN.all" "$DD_SCAN"
  echo "~/.cache:"
  [ ! -s "$DD_SCAN" ] || DD_ROOT=$2 DD_INDENT='  ' _dd_table group 10
  [ -z "$slow" ] || printf '  not measured, it takes too long: %s\n' "$slow"
}

_dd_backups() { # <end> <path...>
  local end=$1 p have=()
  shift
  for p; do [ ! -e "$p" ] || have+=("$p"); done
  if [ ${#have[@]} = 0 ]; then echo "backups of settings: none"; return; fi
  _dd_scan "$end" "${have[@]}"
  _dd_sum 'backups of settings' $?
}

_dd_place() { # <end> <label> <folder>
  if [ ! -d "$3" ]; then printf '%s: none\n' "$2"; return; fi
  _dd_scan "$1" "$3/"
  _dd_sum "$2" $?
}

# dd_inventory: cheap places first, ~/.cache last. CCT_DATA_SECONDS shortens the limit (the tests use it).
dd_inventory() {
  local claude=${CLAUDE_CONFIG_DIR:-$HOME/.claude} codex=${CODEX_HOME:-$HOME/.codex} tmp=${TMPDIR:-/tmp}
  local limit=${CCT_DATA_SECONDS:-55} work shopts rc
  case $limit in ''|*[!0-9]*) limit=55 ;; esac
  # 55 s for measuring: the rest of the minute is for sorting and printing
  work=$(mktemp -d "$tmp/cct-data.XXXXXX") || return 1
  DD_SCAN=$work/scan
  DD_END=$((SECONDS + limit))
  if stat -c %Y / >/dev/null 2>&1; then DD_STATOPT=-c DD_STATFMT='%h %i %b %Y %n'
  else DD_STATOPT=-f DD_STATFMT='%l %i %b %m %N'; fi
  shopts=$(shopt -p dotglob nullglob)
  shopt -s dotglob nullglob

  _dd_plugins "$(_dd_share 6)" "$claude"
  _dd_backups "$(_dd_share 5)" "$claude"/*.bak* "$claude/backups" "$claude/plugins"/*.bak* "$codex"/*.bak*
  _dd_place "$(_dd_share 4)" Codex "$codex"
  if [ -d "$claude/projects" ]; then
    _dd_scan "$(_dd_share 3)" "$claude/projects/"; rc=$?
    if [ "$rc" = 2 ]; then echo "Claude Code session records: not measured, it takes too long"
    else
      echo "Claude Code session records, per project:"
      DD_ROOT=$claude/projects DD_HOMEKEY=$(printf '%s-' "$HOME" | sed 's/[^A-Za-z0-9]/-/g') \
        DD_PART=$rc DD_INDENT='  ' _dd_table project 10
    fi
  else
    echo "Claude Code session records: none"
  fi
  # this run's own scratch folder is left out of the temporary folder
  if [ -d "$tmp" ]; then
    _dd_run "$(_dd_share 2)" "$DD_SCAN" find "$tmp/" -path "$tmp/${work##*/}" -prune -o -type f -exec stat "$DD_STATOPT" "$DD_STATFMT" {} +
    _dd_sum "temporary folder $tmp" $?
  fi
  if [ -d "$HOME/.cache" ]; then _dd_cache "$DD_END" "$HOME/.cache"; else echo "~/.cache: none"; fi

  eval "$shopts"
  rm -rf -- "$work"
}
