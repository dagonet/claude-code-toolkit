#!/usr/bin/env bash
# data.sh -- a project's data folder, for what is not for the repository (v7.7.0, B-46; design:
# docs/plans/2026-12-27-data-design.md). Sourced: sets no options, exits only when a measuring run is interrupted.
# bin/cct-data is its command.
#
#   dd_locate <dir>  finds the project of <dir> and its data folder. Sets DD_TOP, DD_NAME (the project's name; may be
#                    empty when the folder is set), DD_SET (1 when **Data folder** is set), DD_DIR (as written) and
#                    DD_REAL (links resolved; it may not exist). Returns 1 with DD_WHY when the folder may not be used.
#   dd_rows          one line per row of DD_REAL/INDEX.md, tab-separated: name, keep until, where (empty without that
#                    column). Returns 1 when it cannot be read or holds no table with the columns `what` and `keep until`
#   dd_report | dd_init | dd_clean | dd_inventory
#
# Here only dd_clean removes anything of the data, and only entries directly in DD_REAL/tmp that _dd_look lets go. In
# doubt they stay. Moving to the archive and back, which removes originals, is in data-archive.sh.
# File names and index cells are other people's text: they are printed through dd_safe.

_dd_lib=${BASH_SOURCE%/*}
. "$_dd_lib/backlog.sh"

DD_DAYS=14
DD_NL='
'

dd_safe() { printf '%s' "$1" | LC_ALL=C tr '\n\r\t' '   ' | bl_safe; }

_dd_there() { [ -e "$1" ] || [ -L "$1" ]; }

# _dd_up <path> <test...>: the nearest of <path> and its parents that passes `<test...> <folder>`; 1 when none does.
_dd_up() {
  local p=$1
  shift
  until "$@" "$p"; do
    case $p in /|'') return 1 ;; esac
    p=${p%/*}
    p=${p:-/}
  done
  printf '%s' "$p"
}

# _dd_repo <folder>: it holds .git, or is a bare repository. No git call: git's refusals (dubious ownership) would read
# as "no repository".
_dd_repo() { [ -e "$1/.git" ] || { [ -f "$1/HEAD" ] && [ -d "$1/objects" ] && [ -d "$1/refs" ]; }; }

_dd_absolute() {
  case $1 in
    /*) ;;
    [A-Za-z]:/*) case ${OSTYPE:-} in msys*|cygwin*) ;; *) return 1 ;; esac ;;
    *) return 1 ;;
  esac
}

_dd_no() {
  DD_WHY=$1
  return 1
}

dd_locate() {
  local f home a n rest=
  DD_WHY= DD_DIR= DD_REAL= DD_NAME= DD_SET=
  _dd_absolute "${HOME:-}" && home=$(CDPATH='' cd -P -- "$HOME" 2>/dev/null && pwd -P) || { _dd_no "HOME is not set to a folder"; return 1; }
  a=$(CDPATH='' cd -P -- "$1" && pwd -P) || { _dd_no "the current folder cannot be read"; return 1; }
  DD_TOP=$(_dd_up "$a" _dd_repo) || DD_TOP=$a
  n=$(_bl_origin "$DD_TOP")
  if [ -z "$n" ]; then # the main checkout, so that every worktree has the same folder
    n=$(git -C "$DD_TOP" rev-parse --git-common-dir 2>/dev/null)
    n=${n%/.git}
    case $n in ''|.|.git) n=$DD_TOP ;; esac
    n=${n##*/} n=${n%.git}
  fi
  case $n in .|..) ;; *) DD_NAME=$n ;; esac
  f=$(_bl_field "$DD_TOP" 'Data folder')
  DD_SET=1
  case $f in
    ''|*'{{'*)
      DD_SET=
      [ -n "$DD_NAME" ] || { _dd_no "the project has no name; set **Data folder** in PROJECT_CONTEXT.md"; return 1; }
      f=$HOME/cct-data/$DD_NAME ;;
    '~') f=$HOME ;;
    '~/'*) f=$HOME/${f#??} ;;
  esac
  DD_DIR=$f
  _dd_absolute "$f" || { _dd_no "the path is not absolute"; return 1; }
  case /$f/ in */../*) _dd_no "the path holds .."; return 1 ;; esac
  while [ "$f" != / ] && [ "${f%/}" != "$f" ]; do f=${f%/}; done
  # resolve the part that exists; the rest is appended as written
  a=$f
  while ! _dd_there "$a"; do
    case $a in */*) ;; *) _dd_no "its drive is missing"; return 1 ;; esac
    rest=/${a##*/}$rest a=${a%/*}
    a=${a:-/}
  done
  a=$(CDPATH='' cd -P -- "$a" 2>/dev/null && pwd -P) || { _dd_no "it is not a folder that can be entered"; return 1; }
  DD_REAL=${a%/}$rest
  DD_REAL=${DD_REAL:-/}
  # -ef: links and letter case do not matter
  ! _dd_up "$home" test "$DD_REAL" -ef >/dev/null || { _dd_no "it is the home folder or a parent of it"; return 1; }
  ! _dd_up "$DD_TOP" test "$DD_REAL" -ef >/dev/null || { _dd_no "it is the project or a parent of it"; return 1; }
  ! _dd_up "$a" _dd_repo >/dev/null || { _dd_no "it is inside a repository"; return 1; }
}

dd_rows() { # [file, default DD_REAL/INDEX.md]
  LC_ALL=C awk '
    function trim(s) { gsub(/^[ \t`]+|[ \t`]+$/, "", s); return s }
    function cell(s) { s = trim(s); gsub(/\t/, " ", s); return s } # a tab would move the fields behind it
    { sub(/^\357\273\277/, ""); sub(/\r$/, "") }
    /^[ \t]*\|/ {
      gsub(/\\\|/, "\001"); sub(/^[ \t]*\|/, ""); sub(/\|[ \t]*$/, "")
      n = split($0, c, "|")
      rule = 1
      for (i = 1; i <= n; i++) if (c[i] !~ /^[ \t:-]*$/) rule = 0
      if (rule) next
      if (!(what && until)) {
        where = 0
        for (i = 1; i <= n; i++) {
          t = tolower(trim(c[i]))
          if (t == "what") what = i
          if (t == "keep until") until = i
          if (t == "where") where = i
        }
        next
      }
      name = trim(c[what]); sub(/\/+$/, "", name); sub(/^(\.\/+)+/, "", name); gsub(/\001/, "|", name)
      if (name != "") printf "%s\t%s\t%s\n", name, cell(c[until]), where ? cell(c[where]) : ""
    }
    END { exit !(what && until) }' "${1:-$DD_REAL/INDEX.md}" 2>/dev/null
}

# _dd_date <text>: YYYY-MM-DD and a day that exists.
_dd_date() {
  local y=$((10#0${1%%[!0-9]*}))
  [[ $1 =~ ^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$ ]] || return 1
  case $1 in
    *-02-3?|*-0[469]-31|*-11-31) return 1 ;;
    *-02-29) [ $((y % 400)) = 0 ] || { [ $((y % 4)) = 0 ] && [ $((y % 100)) != 0 ]; } ;;
  esac
}

# _dd_recent <path>: what in it changed within DD_DAYS days, its content or its status. Links are not followed; a date in
# the future counts. Fails when a part cannot be read.
_dd_recent() {
  local min=$((DD_DAYS * 24 * 60 + 1))
  find "$1" \( -mmin "-$min" -o -cmin "-$min" \) -print 2>/dev/null
}

# _dd_look <entry in tmp/>: how it is now; nothing is remembered from an earlier look. Returns 1 when it is not old (or
# gone meanwhile), else 0 with DD_KEEP: why it stays, or empty when it may go. DD_ROWS holds the rows of INDEX.md.
_dd_look() {
  local r f p=$DD_REAL/tmp/${1##*/}
  DD_KEEP='it cannot be read'
  r=$(_dd_recent "$1") || { _dd_there "$1"; return; }
  [ -z "$r" ] || return 1
  DD_KEEP='INDEX.md lists it'
  case $DD_NL$DD_ROWS in *"${DD_NL}tmp/${1##*/}"[$'\t/']*) return 0 ;; esac
  _dd_held "$1" "$p" || return 1
  [ -z "$DD_KEEP" ] || return 0
  r=$(_dd_recent "$1") && [ -z "$r" ] # last: something may have come during the checks
}

# _dd_held <path> <the same, resolved and absolute>: what holds an entry where it is. Used by --clean, --archive and
# --fetch. Sets DD_KEEP, empty when nothing does; returns 1 when the entry is gone meanwhile.
_dd_held() {
  local r f p=$2
  DD_KEEP='it cannot be read'
  r=$(find "$1" \( -name .git -o -name HEAD \) -print 2>/dev/null) || { _dd_there "$1"; return; } # HEAD: a bare one
  DD_KEEP='it holds a git repository'
  [ -z "$r" ] || return 0
  DD_KEEP='cannot tell what is mounted'
  r=$(mount 2>/dev/null)
  r=$(_dd_fold "$r")
  case $r in *' on / '*) ;; *) return 0 ;; esac
  DD_KEEP='something is mounted in it'
  f=$(_dd_fold "$p")
  case $r in *" on $f "*|*" on $f/"*) return 0 ;; esac
  case ${OSTYPE:-} in
    linux*) # elsewhere see _dd_unchecked. ls fails for the programs of other users and goes on; this one is always there
      r=$(QUOTING_STYLE=literal ls -l /proc/[0-9]*/cwd /proc/[0-9]*/exe /proc/[0-9]*/fd/ 2>/dev/null)$DD_NL
      # a file that is mapped into memory may be closed; there a newline in a name reads \012. LC_ALL=C: names need not be UTF-8
      f=${p//$DD_NL/\\012}
      f=$(LC_ALL=C grep -hF -- " $f" /proc/[0-9]*/maps 2>/dev/null | sed 's/\\012/\
/g')$DD_NL
      DD_KEEP='a running program uses it'
      case $r$f in *" $p$DD_NL"*|*" $p/"*|*" $p (deleted)"*) return 0 ;; esac
      DD_KEEP='cannot tell which programs run'
      case $r in *' -> /'*) ;; *) return 0 ;; esac ;;
  esac
  DD_KEEP=
}

# _dd_fold <text>: mount prints ? for a control character in a name; letter case does not matter on every system.
_dd_fold() { printf '%s' "${1//[[:cntrl:]]/?}" | LC_ALL=C tr '[:upper:]' '[:lower:]'; }

_dd_unchecked() { # <what>
  case ${OSTYPE:-} in linux*) ;; *) echo "not checked on this system: whether a running program uses $1" ;; esac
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

# _dd_free [folder, default DD_REAL]: DD_FREE and DD_SIZE, in KiB, and DD_DEV (df's first column) of its drive; 1 when
# df's answer cannot be read. The device and the mount point may hold blanks, so the numbers are found by the `%` field
# behind them.
_dd_free() {
  local out re=' ([0-9]+) +-?[0-9]+ +(-?[0-9]+) +[0-9]+% +/'
  DD_FREE= DD_SIZE= DD_DEV=
  out=$(LC_ALL=C df -Pk "${1:-$DD_REAL}" 2>/dev/null) && [[ $out =~ $re ]] || return 1
  DD_DEV=${out%%"${BASH_REMATCH[0]}"*}
  DD_DEV=${DD_DEV##*$'\n'}
  DD_DEV=${DD_DEV%"${DD_DEV##*[! ]}"}
  DD_SIZE=${BASH_REMATCH[1]} DD_FREE=${BASH_REMATCH[2]}
  case $DD_FREE in -*) DD_FREE=0 ;; esac # BSD: less than nothing is left for others than root
  [ "$DD_SIZE" -gt 0 ]
}

# _dd_low: under a tenth of the drive is free, and under 100 GiB.
_dd_low() { _dd_free && [ $((DD_FREE * 10)) -lt "$DD_SIZE" ] && [ "$DD_FREE" -lt 104857600 ]; }

_dd_missing() {
  [ -d "$DD_REAL" ] && return 1
  if [ -n "$DD_SET" ]; then
    printf 'the data folder %s is not there. Is its drive connected? For a new folder: cct-data --init\n' "$(dd_safe "$DD_DIR")"
  else
    printf 'no data folder: %s\nstart one with: cct-data --init\n' "$(dd_safe "$DD_DIR")"
  fi
}

# _dd_largest: the five largest entries at the top of the folder, tmp/ and unfinished copies too, INDEX.md and a lock not.
# Nothing is printed before _dd_end: its traps would turn a closed pipe into an error text.
_dd_largest() {
  local rc out=
  _dd_begin 2>/dev/null || { echo "largest entries: not measured, no scratch folder"; return 0; }
  _dd_run "$DD_END" "$DD_SCAN" find "$DD_REAL/." ! -path '*/./INDEX.md' ! -path '*/./.archiving/*' -type f -exec stat "$DD_STATOPT" "$DD_STATFMT" {} +
  rc=$?
  if [ "$rc" = 2 ]; then out=' not measured, it takes too long'
  elif [ -s "$DD_SCAN" ]; then out=$DD_NL$(DD_ROOT=$DD_REAL/. DD_PART=$rc DD_INDENT='  ' _dd_table group 5)
  elif [ "$rc" != 0 ]; then out=' not measured, the scan failed'
  fi
  _dd_end
  [ -z "$out" ] || printf 'largest entries:%s\n' "$out"
}

dd_report() {
  _dd_missing && return 0
  local kb safe old= kept= at= free= shopts e
  DD_ROWS=
  kb=$(du -sk -- "$DD_REAL" 2>/dev/null) && at= || at='at least '
  ! _dd_free || free=", $(_dd_human "$DD_FREE") free on this drive"
  printf 'data folder: %s (%s%s%s)\n' "$(dd_safe "$DD_DIR")" "$at" "$(_dd_human "${kb%%[!0-9]*}")" "$free"
  [ -r "$DD_REAL" ] || { echo "it cannot be read"; return 1; }
  _dd_largest
  if _dd_there "$DD_REAL/INDEX.md"; then
    DD_ROWS=$(dd_rows) || { echo "INDEX.md cannot be read, or has no table with the columns what and keep until"; return 1; }
  elif _dd_there "$DD_REAL/tmp"; then
    echo "no INDEX.md, but a tmp/: the folder may belong to something else, so nothing in it will be removed. For another folder set **Data folder** in PROJECT_CONTEXT.md"
  elif [ -n "$DD_SET" ] && [ -z "$(ls -A "$DD_REAL")" ]; then # an empty mount point looks like this
    echo "no INDEX.md. Is the drive of this folder connected? For a new folder: cct-data --init"
    return 0
  else
    echo "no INDEX.md: cct-data --init writes one"
  fi
  _dd_index "$DD_ROWS"
  shopts=$(shopt -p dotglob nullglob)
  shopt -s dotglob nullglob
  if [ -d "$DD_REAL/tmp" ] && ! { [ -r "$DD_REAL/tmp" ] && [ -x "$DD_REAL/tmp" ]; }; then echo "tmp/ cannot be read"
  elif [ -e "$DD_REAL/INDEX.md" ] && [ ! -L "$DD_REAL/tmp" ]; then
    for e in "$DD_REAL"/tmp/*; do
      _dd_look "$e" || continue
      safe=$(dd_safe "${e##*/}")
      if [ -n "$DD_KEEP" ]; then kept="$kept$safe ($DD_KEEP)$DD_NL"; else old=$old$safe$DD_NL; fi
    done
  fi
  eval "$shopts"
  _dd_section 'not in INDEX.md' "$DD_NOROW"
  _dd_section 'in INDEX.md, but missing' "$DD_NOENTRY"
  _dd_section 'past its date' "$DD_PAST"
  _dd_section 'date not readable, use YYYY-MM-DD or always' "$DD_UNREAD"
  _dd_report_archived
  _dd_section 'marked as archived, but also here' "$DD_BOTH"
  _dd_section 'unfinished copies' "$DD_UNFINISHED"
  _dd_section "older than $DD_DAYS days in tmp/, cct-data --clean removes them" "$old"
  _dd_section 'kept in tmp/, cct-data --clean does not remove them' "$kept"
  [ -z "$old" ] || _dd_unchecked 'an entry of tmp/'
  [ -n "$DD_NOROW$DD_NOENTRY$DD_PAST$DD_UNREAD$DD_ARCHIVED$DD_BOTH$DD_UNFINISHED$old$kept" ] || echo "nothing to note"
}

# bin/cct-data replaces this with the one of data-archive.sh, which looks into the archive; the session start must not.
_dd_report_archived() { _dd_section 'in the archive' "$DD_ARCHIVED"; }

# _dd_index <rows>: compares them with the folder. Sets DD_NOROW, DD_NOENTRY, DD_PAST, DD_UNREAD, DD_ARCHIVED (rows
# marked archive, and rows inside such an entry: not looked for here; DD_MOVED has their plain names), DD_BOTH (those that are here too) and DD_UNFINISHED (.part-*), one safe line per
# entry. The names are made safe together at the end: a process per name is too slow for the line at session start.
_dd_index() {
  local line name rest until where here shopts e nl=$DD_NL today
  local norow= noentry= past= unread= archived= both= unfinished= tops=$nl
  today=$(date +%Y-%m-%d)
  while IFS= read -r line; do
    name=${line%%$'\t'*}
    case ${line##*$'\t'} in [Aa][Rr][Cc][Hh][Ii][Vv][Ee]) case $name in */*) ;; *) tops=$tops$name$nl ;; esac ;; esac
  done <<EOF
$1
EOF
  while IFS= read -r line; do # not `read` with a tab as IFS: it would drop an empty field
    name=${line%%$'\t'*} rest=${line#*$'\t'}
    until=${rest%%$'\t'*} where=${rest#*$'\t'}
    [ -n "$name" ] || continue
    # inside an archived entry; a name with a slash is never in $tops itself
    case $name in */*) case $tops in *"$nl${name%%/*}$nl"*) where=archive ;; esac ;; esac
    here=
    case /$name/ in */./*|*/../*) ;; *) ! _dd_there "$DD_REAL/$name" || here=1 ;; esac
    case $where in
      [Aa][Rr][Cc][Hh][Ii][Vv][Ee])
        archived=$archived$name$nl
        [ -z "$here" ] || both=$both$name$nl ;;
      *) [ -n "$here" ] || { noentry=$noentry$name$nl; continue; } ;;
    esac
    case $until in
      [Aa][Ll][Ww][Aa][Yy][Ss]) ;;
      *) if ! _dd_date "$until"; then unread="$unread$name ($until)$nl"
        elif [[ $until < $today ]]; then past="$past$name ($until)$nl"; fi ;;
    esac
  done <<EOF
$1
EOF
  shopts=$(shopt -p dotglob nullglob)
  shopt -s dotglob nullglob
  for e in "$DD_REAL"/*; do
    name=${e##*/}
    case $name in
      INDEX.md|tmp|.archiving) continue ;;
      .part-*) unfinished=$unfinished${name//[$'\n\r\t']/ }$nl; continue ;;
    esac
    case $nl$1 in *"$nl$name"$'\t'*) ;; *) norow=$norow${name//[$'\n\r\t']/ }$nl ;; esac
  done
  eval "$shopts"
  DD_NOROW=$(printf '%s' "$norow" | bl_safe)${norow:+$nl}
  DD_NOENTRY=$(printf '%s' "$noentry" | bl_safe)${noentry:+$nl}
  DD_PAST=$(printf '%s' "$past" | bl_safe)${past:+$nl}
  DD_UNREAD=$(printf '%s' "$unread" | bl_safe)${unread:+$nl}
  DD_MOVED=$archived
  DD_ARCHIVED=$(printf '%s' "$archived" | bl_safe)${archived:+$nl}
  DD_BOTH=$(printf '%s' "$both" | bl_safe)${both:+$nl}
  DD_UNFINISHED=$(printf '%s' "$unfinished" | bl_safe)${unfinished:+$nl}
}

dd_init() {
  if ! _dd_there "$DD_REAL/INDEX.md"; then
    ! _dd_there "$DD_REAL/tmp" || { echo "not started: it has a tmp/ but no INDEX.md, so it may belong to something else"; return 1; }
    mkdir -p -- "$DD_REAL" || return 1
    printf '# Data\n\nOne row per file or folder at the top of this folder. Keep until: YYYY-MM-DD or always. `tmp/` needs no row.\n\n| what | why it is kept | keep until |\n|---|---|---|\n' \
      >"$DD_REAL/INDEX.md" || return 1
  fi
  mkdir -p -- "$DD_REAL/tmp" || return 1
  printf 'data folder: %s\n' "$(dd_safe "$DD_DIR")"
}

dd_clean() {
  _dd_missing && return 0
  DD_ROWS=$(dd_rows) || { echo "nothing removed: INDEX.md is missing, cannot be read, or has no table with the columns what and keep until"; return 1; }
  [ ! -L "$DD_REAL/tmp" ] || { echo "nothing removed: tmp/ is a symlink"; return 1; }
  [ -d "$DD_REAL/tmp" ] || { echo "nothing to remove: no tmp/"; return 0; }
  ( # a subshell: the folder is entered once and checked, so a link put there later changes nothing
    CDPATH='' cd -P -- "$DD_REAL/tmp" 2>/dev/null && [ "$(pwd -P)" = "$DD_REAL/tmp" ] && [ -r . ] ||
      { echo "nothing removed: tmp/ cannot be entered"; exit 1; }
    shopt -s dotglob nullglob
    rc=0 n=0
    _dd_unchecked 'an entry of tmp/'
    for e in ./*; do
      safe=tmp/$(dd_safe "${e#./}")
      _dd_look "$e" || continue
      if [ -n "$DD_KEEP" ]; then
        echo "kept: $safe ($DD_KEEP)"
        case $DD_KEEP in *cannot*) rc=1 ;; esac
        continue
      fi
      rm -rf -- "$e" 2>/dev/null
      n=1
      if _dd_there "$e"; then echo "not removed, or only partly: $safe"; rc=1; else echo "removed: $safe"; fi
    done
    [ "$n" != 0 ] || echo "nothing removed"
    exit "$rc" )
}

# ---- measuring, for --inventory and the report: names, sizes and dates only. The one file read is the list of installed
# plugins. Removes nothing but its own scratch folder.

# _dd_scratch prints a new scratch folder, _dd_scrap removes it: nothing but a path that ends like one, whatever mktemp said.
_dd_scratch() {
  local t
  t=$(mktemp -d "${TMPDIR:-/tmp}/cct-data.XXXXXX") && _dd_ours "$t" && printf '%s' "$t"
}
_dd_scrap() { ! _dd_ours "$1" || rm -rf -- "$1"; }
_dd_ours() { [[ $1 =~ /cct-data\.[A-Za-z0-9]{6}$ ]]; }

# _dd_begin: what _dd_scan and _dd_table need: a scratch folder, the end time and the form of stat; _dd_end removes the
# folder. CCT_DATA_SECONDS shortens the limit (the tests use it).
_dd_begin() {
  local limit=${CCT_DATA_SECONDS:-55} # for measuring: the rest of the minute is for sorting and printing
  case $limit in ''|*[!0-9]*) limit=55 ;; esac
  DD_WORK=$(_dd_scratch) || return 1
  DD_PID=
  trap '[ -z "$DD_PID" ] || kill "$DD_PID" 2>/dev/null; _dd_scrap "$DD_WORK"; exit 130' HUP INT PIPE TERM
  DD_SCAN=$DD_WORK/scan
  DD_END=$((SECONDS + limit))
  if stat -c %Y / >/dev/null 2>&1; then DD_STATOPT=-c DD_STATFMT='%h %i %b %Y %n'
  else DD_STATOPT=-f DD_STATFMT='%l %i %b %m %N'; fi
}

_dd_end() {
  _dd_scrap "$DD_WORK"
  trap - HUP INT PIPE TERM
}

# _dd_run <end, in $SECONDS> <out file> <command...>: 2 when the time is up (the command is ended), else its code.
_dd_run() {
  local end=$1 out=$2 rc
  shift 2
  [ "$SECONDS" -lt "$end" ] || return 2
  rm -f -- "$out" # a command ended earlier may still hold the old file
  "$@" >"$out" 2>/dev/null &
  DD_PID=$!
  while kill -0 "$DD_PID" 2>/dev/null; do
    [ "$SECONDS" -lt "$end" ] || { kill "$DD_PID" 2>/dev/null; break; }
    sleep 0.1
  done
  wait "$DD_PID" 2>/dev/null
  rc=$?
  DD_PID=
  [ "$rc" -le 128 ] || rc=2 # ended by the kill above
  return "$rc"
}

# _dd_share <places left> [end]: the end time of the next place, an equal share of what is left.
_dd_share() { echo $((SECONDS + (${2:-$DD_END} - SECONDS + $1 - 1) / $1)); }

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
        if (index(path, ENVIRON["DD_ROOT"] "/") != 1) next # the rest of a name with a newline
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
    }' "$DD_SCAN" | LC_ALL=C sort -t "$(printf '\t')" -k1,1nr -k5 >"$DD_SCAN.table" ||
    { printf '%s%s: not measured\n' "${DD_INDENT:-}" "${DD_LABEL:-all}"; return 1; }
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
  local end=$1 d pass rc i n slow='' todo=() late=()
  for d in "$2"/*; do todo+=("$d"); done
  [ ${#todo[@]} != 0 ] || { echo "~/.cache: nothing"; return; }
  : >"$DD_SCAN.all"
  for pass in 1 2; do # the second time for the big ones, with the time the others left
    n=${#todo[@]} i=0 late=()
    [ "$n" != 0 ] || break
    for d in "${todo[@]}"; do
      _dd_scan "$(_dd_share $((n - i)) "$end")" "$d"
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

# dd_inventory: cheap places first, ~/.cache last.
dd_inventory() {
  local claude=${CLAUDE_CONFIG_DIR:-$HOME/.claude} codex=${CODEX_HOME:-$HOME/.codex} tmp=${TMPDIR:-/tmp}
  local shopts rc
  _dd_begin || return 1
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
    _dd_run "$(_dd_share 2)" "$DD_SCAN" find "$tmp/" -path "$tmp/${DD_WORK##*/}" -prune -o -type f -exec stat "$DD_STATOPT" "$DD_STATFMT" {} +
    _dd_sum "temporary folder $tmp" $?
  fi
  if [ -d "$HOME/.cache" ]; then _dd_cache "$DD_END" "$HOME/.cache"; else echo "~/.cache: none"; fi

  eval "$shopts"
  _dd_end
}
