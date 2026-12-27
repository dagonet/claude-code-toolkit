#!/usr/bin/env bash
# data-archive.sh -- the archive of the data folder: an entry moves to another drive and back (v7.8.0, B-55; design:
# docs/plans/2026-12-27-archive-design.md). Sourced after data.sh, by bin/cct-data only: the session start never looks
# into the archive. This code removes originals. The rule: the original goes last, after a complete copy was compared and
# an index says where it is. In doubt nothing is moved and nothing is removed.
#
#   dd_archive_to <folder> | dd_archive <entry> | dd_fetch <entry>     (after dd_locate)
#
# The place: ~/cct-data/archive-place holds the path and an id; the marker .cct-archive in the archive holds the id.

DDA_MARK=.cct-archive

_dda_no() {
  printf 'cct-data: %s\n' "$*" >&2
  return 1
}

_dda_id() { # <file> -> its first line when it is an id
  local id=
  IFS= read -r id 2>/dev/null <"$1"
  id=${id%$'\r'}
  [[ $id =~ ^[A-Za-z0-9-]{8,}$ ]] && printf '%s' "$id"
}

# _dda_set: DDA_PLACE and DDA_ID as written down on this machine; 1 when there is none.
_dda_set() {
  local f=$HOME/cct-data/archive-place
  DDA_PLACE= DDA_ID=
  [ -f "$f" ] || return 1
  { IFS= read -r DDA_PLACE; IFS= read -r DDA_ID; } 2>/dev/null <"$f"
  [ -n "$DDA_PLACE" ] && [ -n "$DDA_ID" ]
}

# _dda_reach: the folder is there and its marker has the id. Everything else is "not connected": nothing is written there.
_dda_reach() { _dda_set && [ -d "$DDA_PLACE" ] && [ "$(_dda_id "$DDA_PLACE/$DDA_MARK")" = "$DDA_ID" ]; }

# _dda_fits <resolved folder>: it may be the archive place of the data folder.
_dda_fits() {
  local a=$1 d dev
  ! _dd_up "$a" _dd_repo >/dev/null || { _dda_no "the archive place is inside a repository"; return 1; }
  for d in "$DD_REAL" "$HOME/cct-data"; do
    ! _dd_up "$a" test "$d" -ef >/dev/null && ! _dd_up "$d" test "$a" -ef >/dev/null ||
      { _dda_no "the archive place and the data folder $(dd_safe "$d") lie in one another"; return 1; }
  done
  d=$(_dd_up "$DD_REAL" test -d) && _dd_free "$d" && dev=$DD_DEV && _dd_free "$a" && [ -n "$dev" ] && [ -n "$DD_DEV" ] ||
    { _dda_no "df does not say on which drive the two folders are"; return 1; }
  [ "$dev" != "$DD_DEV" ] || { _dda_no "the archive place is on the same drive as the data folder"; return 1; }
}

dd_archive_to() {
  local a id new f=$HOME/cct-data/archive-place
  _dd_absolute "$1" || { _dda_no "give the archive place as an absolute path"; return 1; }
  case $1 in *[[:cntrl:]]*) _dda_no "the path holds a control character"; return 1 ;; esac
  [ -d "$1" ] && [ -w "$1" ] && a=$(CDPATH='' cd -P -- "$1" 2>/dev/null && pwd -P) ||
    { _dda_no "$(dd_safe "$1") is not an existing folder that can be written"; return 1; }
  _dda_fits "$a" || return 1
  id=$(_dda_id "$a/$DDA_MARK")
  [ -n "$id" ] || ! _dd_there "$a/$DDA_MARK" || { _dda_no "its marker $DDA_MARK cannot be read"; return 1; }
  if _dd_there "$f"; then
    _dda_set || { _dda_no "$(dd_safe "$f") cannot be read; look at it first"; return 1; }
    [ "$id" = "$DDA_ID" ] ||
      { _dda_no "an archive is set already ($(dd_safe "$DDA_PLACE")); this folder does not hold its marker"; return 1; }
  fi
  if [ -z "$id" ]; then
    new=$(od -An -N16 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
    (set -C; printf '%s\n' "${new:-$(date +%s)-$$-$RANDOM}" >"$a/$DDA_MARK") 2>/dev/null
    id=$(_dda_id "$a/$DDA_MARK") || { _dda_no "the marker cannot be written there"; return 1; }
  fi
  mkdir -p -- "$HOME/cct-data" && printf '%s\n%s\n' "$a" "$id" >"$f.$$" && mv -f -- "$f.$$" "$f" && _dda_reach &&
    [ "$DDA_PLACE" = "$a" ] || { rm -f -- "$f.$$"; _dda_no "the archive place could not be written down"; return 1; }
  printf 'archive place: %s\n' "$(dd_safe "$a")"
}

_dd_report_archived() {
  local line name where there= gone=
  [ -n "$DD_ARCHIVED" ] || return 0
  # without the project's name there is nowhere to look: nothing is called missing
  [ -n "$DD_NAME" ] || { _dd_section 'in the archive' "$DD_ARCHIVED"; return; }
  _dda_reach || { _dd_section 'in the archive, which is not connected' "$DD_ARCHIVED"; return; }
  while IFS= read -r line; do
    name=${line%%$'\t'*} where=${line##*$'\t'}
    case $where in [Aa][Rr][Cc][Hh][Ii][Vv][Ee]) ;; *) continue ;; esac
    if _dda_name "$name" && _dd_there "$DDA_PLACE/$DD_NAME/$name"; then
      there=$there$(dd_safe "$name")$DD_NL
    else
      gone=$gone$(dd_safe "$name")$DD_NL
    fi
  done <<EOF
$DD_ROWS
EOF
  _dd_section "in the archive ($(dd_safe "$DDA_PLACE"))" "$there"
  _dd_section 'in the archive, but missing' "$gone"
}

# ---- names

# _dda_name <text>: the name of something directly in a data folder that may move.
_dda_name() {
  case $1 in
    ''|.|..|*/*|*[[:cntrl:]]*) return 1 ;;
    [Ii][Nn][Dd][Ee][Xx].[Mm][Dd]|[Tt][Mm][Pp]|.[Pp][Aa][Rr][Tt]-*|.[Aa][Rr][Cc][Hh][Ii][Vv][Ii][Nn][Gg]|"$DDA_MARK") return 1 ;;
  esac
}

_dda_listed() { # <folder> <name>: it holds the name, in exactly this spelling
  local e shopts found=1
  shopts=$(shopt -p dotglob nullglob)
  shopt -s dotglob nullglob
  for e in "$1"/*; do [ "${e##*/}" != "$2" ] || found=0; done
  eval "$shopts"
  return $found
}

_dda_taken() { # <folder> <name>: the name is there in any letter case, or that cannot be told
  local e shopts found=1
  ! _dd_there "$1/$2" || return 0
  [ -r "$1" ] && [ -x "$1" ] || return 0
  shopts=$(shopt -p dotglob nullglob nocasematch)
  shopt -s dotglob nullglob nocasematch
  for e in "$1"/*; do [[ ${e##*/} != "$2" ]] || found=0; done
  eval "$shopts"
  return $found
}

# ---- INDEX.md as a table. Rows and columns are found as dd_rows finds them.

# _dda_awk <get|set|add|del> <file>. From the environment: DDA_N the name; set: DDA_V the value of `where`; add: DDA_WHY,
# DDA_UNTIL, DDA_M; DDA_EOL=1 when the file ends with a newline. get prints why, keep until, where and machine of each
# row of the name (tab-separated, as written in the table); the others print the new file. Every other byte stays.
_dda_awk() {
  LC_ALL=C awk -v mode="$1" '
    function trim(s) { gsub(/^[ \t`]+|[ \t`]+$/, "", s); return s }
    function bare(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); gsub(/\t/, " ", s); return back(s) }
    function back(s,   q, k, i, r) { k = split(s, q, "\001"); r = q[1]; for (i = 2; i <= k; i++) r = r "\\|" q[i]; return r }
    function esc(s,   q, k, i, r) { k = split(s, q, "|"); r = q[1]; for (i = 2; i <= k; i++) r = r "\\|" q[i]; return r }
    # cells(line): C[1..N] the cells; PRE, TAIL (blanks and CR at the end), PIPE (1: closed by a pipe)
    function cells(s,   i, k, q) {
      TAIL = ""; if (match(s, /[ \t\r]+$/)) { TAIL = substr(s, RSTART); s = substr(s, 1, RSTART - 1) }
      gsub(/\\\|/, "\001", s)
      match(s, /^[^|]*\|/); PRE = substr(s, 1, RLENGTH); s = substr(s, RLENGTH + 1)
      PIPE = sub(/\|$/, "", s)
      N = split(s, C, "|")
    }
    function join(   i, r) { r = PRE; for (i = 1; i <= N; i++) r = r (i > 1 ? "|" : "") C[i]; return back(r) (PIPE ? "|" : "") TAIL }
    function isrule(   i) { for (i = 1; i <= N; i++) if (C[i] !~ /^[ \t:-]*$/) return 0; return 1 }
    { L[NR] = $0 }
    /\001/ { bad = 1 }
    END {
      for (r = 1; r <= NR; r++) {
        s = L[r]; sub(/^\357\273\277/, "", s)
        if (s !~ /^[ \t]*\|/) continue
        cells(s)
        if (isrule()) continue
        if (!hdr) {
          what = until = where = why = mach = 0
          for (i = 1; i <= N; i++) {
            t = tolower(trim(C[i]))
            if (t == "what") what = i
            if (t == "keep until") until = i
            if (t == "where") where = i
            if (t == "why it is kept") why = i
            if (t == "machine") mach = i
          }
          if (what && until) { hdr = r; cols = N }
          continue
        }
        name = trim(C[what]); sub(/\/+$/, "", name); sub(/^(\.\/+)+/, "", name); gsub(/\001/, "|", name)
        if (name != ENVIRON["DDA_N"]) continue
        hits++; at = r
        if (mode == "get") printf "%s\t%s\t%s\t%s\n", why ? bare(C[why]) : "", bare(C[until]), where ? bare(C[where]) : "", mach ? bare(C[mach]) : ""
      }
      if (bad || !hdr) exit 1
      if (mode == "get") exit 0
      cr = L[hdr] ~ /\r$/ ? "\r" : ""
      if (mode == "set") {
        if (hits != 1) exit 1
        col = where ? where : cols + 1
        cells(L[at])
        if (!where && N > cols) exit 1
        while (N < col) C[++N] = " "
        C[col] = " " ENVIRON["DDA_V"] " "; PIPE = 1
        L[at] = join()
        if (!where) {
          cells(L[hdr]); C[++N] = " where "; PIPE = 1; L[hdr] = join()
          if (hdr < NR) { cells(L[hdr + 1]); if (L[hdr + 1] ~ /^[ \t]*\|/ && isrule()) { C[++N] = "---"; PIPE = 1; L[hdr + 1] = join() } }
        }
      }
      if (mode == "add") {
        if (!mach) exit 1
        for (last = hdr; last < NR && L[last + 1] ~ /^[ \t]*\|/; last++) ;
        row = "|"
        for (i = 1; i <= cols; i++) {
          v = i == what ? esc(ENVIRON["DDA_N"]) : i == why ? ENVIRON["DDA_WHY"] : i == until ? ENVIRON["DDA_UNTIL"] : i == mach ? ENVIRON["DDA_M"] : ""
          row = row " " v " |"
        }
      }
      if (mode == "del" && hits != 1) exit 1
      out = 0
      for (r = 1; r <= NR; r++) {
        if (mode == "del" && r == at) continue
        printf "%s%s", out++ ? "\n" : "", L[r]
        if (mode == "add" && r == last) printf "\n%s%s", row, cr
      }
      if (ENVIRON["DDA_EOL"] == 1) printf "\n"
    }' "$2"
}

# _dda_row <file>: the one row of DDA_N into DDA_R_WHY, DDA_R_UNTIL, DDA_R_WHERE and DDA_R_M; 1 when the file has no
# such table, 2 when it has no row of the name, 3 when it has more than one.
_dda_row() {
  local out rest
  DDA_R_WHY= DDA_R_UNTIL= DDA_R_WHERE= DDA_R_M=
  out=$(_dda_awk get "$1") || return 1
  [ -n "$out" ] || return 2
  case $out in *"$DD_NL"*) return 3 ;; esac
  # not `read` with a tab as IFS: it would drop an empty field
  DDA_R_WHY=${out%%$'\t'*} rest=${out#*$'\t'}
  DDA_R_UNTIL=${rest%%$'\t'*} rest=${rest#*$'\t'}
  DDA_R_WHERE=${rest%%$'\t'*} DDA_R_M=${rest#*$'\t'}
}

_dda_archived() {
  case $1 in [Aa][Rr][Cc][Hh][Ii][Vv][Ee]) ;; *) return 1 ;; esac
}

# _dda_edit <set|add|del> <INDEX.md> <folder for the new file, beside it>: writes it beside, checks what changed, renames
# it over the old one and reads it back.
_dda_edit() {
  local mode=$1 f=$2 new=$3/index.new eol=0 before=$DDA_WORK/index.before want=$DDA_WORK/index.want
  [ -f "$f" ] && [ ! -L "$f" ] && [ -w "$f" ] || return 1
  [ -n "$(tail -c 1 "$f")" ] || eol=1
  cp -- "$f" "$before" && cp -p -- "$f" "$new" || return 1
  DDA_EOL=$eol _dda_awk "$mode" "$before" >"$new" && [ -s "$new" ] || return 1
  # what the rows must be afterwards
  { dd_rows "$before" >"$DDA_WORK/rows.old" && dd_rows "$new" >"$DDA_WORK/rows.new"; } || return 1
  case $mode in
    set) LC_ALL=C awk 'BEGIN { FS = OFS = "\t" } $1 == ENVIRON["DDA_N"] { $3 = ENVIRON["DDA_V"] } { print }' "$DDA_WORK/rows.old" >"$want" ;;
    del) LC_ALL=C awk -F '\t' '$1 != ENVIRON["DDA_N"]' "$DDA_WORK/rows.old" >"$want" ;;
    add) LC_ALL=C awk -F '\t' '$1 != ENVIRON["DDA_N"]' "$DDA_WORK/rows.new" >"$DDA_WORK/rows.rest"
      cmp -s "$DDA_WORK/rows.rest" "$DDA_WORK/rows.old" &&
        [ "$(grep -c '' <"$DDA_WORK/rows.new")" = "$(($(grep -c '' <"$DDA_WORK/rows.old") + 1))" ] || return 1
      cp -- "$DDA_WORK/rows.new" "$want" ;;
  esac
  cmp -s "$want" "$DDA_WORK/rows.new" || return 1
  cp -- "$new" "$want" && cmp -s "$f" "$before" && mv -f -- "$new" "$f" && cmp -s "$f" "$want"
}

# ---- a run: scratch folder, locks, interrupt

_dda_begin() {
  local t
  DDA_WORK= DDA_PID= DDA_LOCK= DDA_ALOCK=
  DDA_WORK=$(mktemp -d "${TMPDIR:-/tmp}/cct-data.XXXXXX") || { _dda_no "no scratch folder"; return 1; }
  DDA_SAY='nothing was changed'
  trap '_dda_stop' HUP INT PIPE TERM
  if command -v sha256sum >/dev/null 2>&1; then DDA_SUM=(sha256sum)
  elif command -v shasum >/dev/null 2>&1; then DDA_SUM=(shasum -a 256)
  else _dda_no "no sha256sum and no shasum: files cannot be compared"; return 1; fi
  if stat -c %Y / >/dev/null 2>&1; then DDA_STAT=-c DDA_SIZE='%s %y' DDA_STATUS='%f %z' DDA_PATH=%n
  else DDA_STAT=-f DDA_SIZE='%z %Fm' DDA_STATUS='%p %Fc' DDA_PATH=%N; fi
  printf x >"$DDA_WORK/u"
  DDA_CPU=
  ! cp -pu -- "$DDA_WORK/u" "$DDA_WORK/u2" 2>/dev/null || DDA_CPU=u # a second run goes on where the first broke off
}

_dda_end() {
  local d
  for d in "$DDA_ALOCK" "$DDA_LOCK"; do
    [ -n "$d" ] && _dda_mine "$d" || continue
    rm -f -- "$d/child" "$d/index.new" "$d/holder"
    rmdir -- "$d" 2>/dev/null
  done
  [ -z "$DDA_WORK" ] || rm -rf -- "$DDA_WORK"
  DDA_ALOCK= DDA_LOCK= DDA_WORK=
  trap - HUP INT PIPE TERM
}

_dda_stop() {
  trap '' HUP INT PIPE TERM
  [ -z "$DDA_PID" ] || { kill "$DDA_PID" 2>/dev/null; wait "$DDA_PID" 2>/dev/null; }
  printf 'cct-data: interrupted: %s\n' "$DDA_SAY" >&2
  _dda_end
  exit 130
}

# _dda_run <command...>: in the background and waited for, so that an interrupt ends it at once.
_dda_run() {
  local rc
  "$@" &
  DDA_PID=$!
  wait "$DDA_PID"
  rc=$?
  DDA_PID=
  return $rc
}

# _dda_cp <arguments of cp>: as _dda_run. cp first writes its process id into both locks: should this run be killed, the
# next one waits until cp is gone too.
_dda_cp() {
  _dda_run sh -c 'echo $$ >"$1/child" && echo $$ >"$2/child" && shift 2 && exec cp "$@"' sh "$DDA_LOCK" "$DDA_ALOCK" "$@"
}

# _dda_lock <lock folder>: one run at a time in the folder around it, for the whole run: in the data folder and in the
# project's folder of the archive, which other machines and other data folders use too. Its file `holder` names machine
# and process. Taken over only when both are of this system and the process is gone. DDA_WHO tells apart what may share
# a machine's name but not its processes: another system on the same machine, a container, a second machine.
_dda_lock() {
  local d=$1 m= x= p= who= c= q
  if mkdir -- "$d" 2>/dev/null; then
    printf '%s\n' "$DDA_ME" >"$d/holder" && return 0
    rm -f -- "$d/holder"
    rmdir -- "$d"
  fi
  [ -d "$d" ] && [ ! -L "$d" ] || { _dda_no "$(dd_safe "${d%/*}") cannot be written"; return 1; }
  IFS=' ' read -r m x p who 2>/dev/null <"$d/holder"
  IFS= read -r c 2>/dev/null <"$d/child"
  case ${p:-x}$c in *[!0-9]*) _dda_no "a lock is there without a process id; if no run is active, remove $(dd_safe "$d")"; return 1 ;; esac
  for q in $p $c; do
    [ "$m $who" = "$DDA_M $DDA_WHO" ] && _dda_gone "$q" || {
      _dda_no "another run is at work: $(dd_safe "$m") process $q. If that is another program, or no run is active there, remove $(dd_safe "$d")"
      return 1
    }
  done
  # only one may take it over, and only while it is still that dead one
  mkdir -- "$d/takeover" 2>/dev/null || { _dda_no "another run takes over a lock; if not, remove $(dd_safe "$d")"; return 1; }
  [ "$(cat "$d/holder" 2>/dev/null)" = "$m $x $p $who" ] && rm -f -- "$d/child" && printf '%s\n' "$DDA_ME" >"$d/holder" ||
    { rmdir -- "$d/takeover"; _dda_no "another run is at work here"; return 1; }
  rmdir -- "$d/takeover"
}

_dda_gone() { # <process id>: no such process; one that may not be asked is there
  case $(LC_ALL=C kill -0 "$1" 2>&1) in *'o such process'*) ;; *) return 1 ;; esac
}

_dda_mine() { [ "$(cat "$1/holder" 2>/dev/null)" = "$DDA_ME" ]; } # <lock folder>

# ---- checking, copying, comparing

# _dda_fit <entry, resolved>: it can be copied faithfully and removed completely, and nothing holds it.
_dda_fit() {
  local r f
  r=$(find "$1" ! -type f ! -type d -print 2>/dev/null) || { _dda_no "it cannot be read"; return 1; }
  [ -z "$r" ] || { _dda_no "it holds a link or a special file"; return 1; }
  r=$(find "$1" -print 2>/dev/null) || { _dda_no "it cannot be read"; return 1; }
  while IFS= read -r -d '' f; do
    [ -r "$f" ] && { [ ! -d "$f" ] || { [ -w "$f" ] && [ -x "$f" ]; }; } ||
      { _dda_no "$(dd_safe "$f") cannot be read, or not be removed"; return 1; }
  done < <(find "$1" -print0 2>/dev/null)
  _dd_held "$1" "$1" || { _dda_no "it is gone"; return 1; }
  [ -z "$DD_KEEP" ] || { _dda_no "$DD_KEEP"; return 1; }
}

# _dda_note <entry> <out>: every path in it with size, mtime, mode and ctime.
_dda_note() {
  find "$1" -exec stat "$DDA_STAT" "$DDA_SIZE $DDA_STATUS $DDA_PATH" {} + >"$2.raw" &&
    [ -s "$2.raw" ] && LC_ALL=C sort "$2.raw" >"$2"
}

_dda_unchanged() { # <entry>: as noted in $DDA_WORK/note
  _dda_note "$1" "$DDA_WORK/note.now" && cmp -s "$DDA_WORK/note" "$DDA_WORK/note.now"
}

# _dda_shape <copy> <out>: size, mtime and relative path of its files, and the paths of its folders. It must read the same
# after a rename and on a network drive: so nothing else of a file, and no times of folders.
_dda_shape() {
  if [ -d "$1" ]; then
    (_dda_in "$1" -type f -exec stat "$DDA_STAT" "$DDA_SIZE $DDA_PATH" {} +) >"$2.raw" && (_dda_in "$1" ! -type f -print) >>"$2.raw"
  else stat "$DDA_STAT" "$DDA_SIZE" "$1" >"$2.raw"; fi &&
    [ -s "$2.raw" ] && LC_ALL=C sort "$2.raw" >"$2"
}

_dda_compared() { # <copy>: still as it was when it was compared
  [ ! -L "$1" ] && _dda_shape "$1" "$DDA_WORK/shape.now" 2>/dev/null && cmp -s "$DDA_WORK/shape" "$DDA_WORK/shape.now"
}

# _dda_rename <from> <to>: never over a file (-n). Into a folder that appeared meanwhile mv would move it: taken out again.
_dda_rename() {
  local in=$2/${1##*/}
  ! _dda_taken "${2%/*}" "${2##*/}" || return 1
  mv -n -- "$1" "$2"
  ! _dd_there "$1" && _dda_compared "$2" && return 0
  _dd_there "$1" || ! _dda_compared "$in" || mv -n -- "$in" "$1"
  return 1
}

_dda_in() { # <folder> <find arguments...>: in a process of its own
  CDPATH='' cd -P -- "$1" || exit 1
  shift
  exec find . "$@"
}

_dda_sum1() { "${DDA_SUM[@]}" <"$1"; }

# _dda_list <entry> <out>: <out>.sums (checksum and path of every file, sorted) and <out>.dirs. 1 when either is not
# complete: two lists that are empty because something failed must never compare equal.
_dda_list() {
  local n line re='^[\]?[0-9a-f]{64} '
  if [ -d "$1" ]; then
    _dda_run _dda_in "$1" -type f -exec "${DDA_SUM[@]}" {} + >"$2.raw" || return 1
    _dda_run _dda_in "$1" -type f -exec printf '.%.0s' {} + >"$2.n" || return 1
    _dda_run _dda_in "$1" -type d -exec printf '%s\0' {} + >"$2.d" || return 1
    LC_ALL=C sort -z "$2.d" >"$2.dirs" && [ -s "$2.dirs" ] || return 1
    n=$(($(wc -c <"$2.n")))
  else
    _dda_run _dda_sum1 "$1" >"$2.raw" || return 1
    : >"$2.dirs" || return 1
    n=1
  fi
  [ "$(($(grep -c '' <"$2.raw")))" = "$n" ] || return 1
  while IFS= read -r line; do [[ $line =~ $re ]] || return 1; done <"$2.raw"
  LC_ALL=C sort "$2.raw" >"$2.sums"
}

# _dda_same <from> <copy>: compares them. The copy is noted before, and must still be as noted after it was read.
_dda_same() {
  _dda_shape "$2" "$DDA_WORK/shape" || { _dda_no "the copy cannot be read"; return 2; }
  _dda_list "$1" "$DDA_WORK/a" || { _dda_no "the files cannot all be read or summed"; return 2; }
  _dda_list "$2" "$DDA_WORK/b" || { _dda_no "the copy cannot all be read or summed"; return 2; }
  cmp -s "$DDA_WORK/a.sums" "$DDA_WORK/b.sums" && cmp -s "$DDA_WORK/a.dirs" "$DDA_WORK/b.dirs" && _dda_compared "$2"
}

# _dda_again <from> <to>: copies once more what is missing or differs. Folders without -p: see the reach check before.
_dda_again() {
  local f
  if [ ! -d "$1" ]; then _dda_cp -pf -- "$1" "$2"; return; fi
  while IFS= read -r -d '' f; do
    if [ -d "$1/$f" ]; then [ -d "$2/$f" ] || mkdir -- "$2/$f" || return 1
    else cmp -s -- "$1/$f" "$2/$f" || _dda_cp -pf -- "$1/$f" "$2/$f" || return 1; fi
  done < <(CDPATH='' cd -P -- "$1" && find . -print0)
}

# _dda_copy <from> <part>: copies, with what an earlier run left in the part, and compares.
_dda_copy() {
  local from=$1 part=$2 kind=f r rc
  [ ! -d "$from" ] || kind=d
  if _dd_there "$part"; then
    r=$(find "$part" ! -type f ! -type d -print 2>/dev/null) && [ -z "$r" ] && [ ! -L "$part" ] && [ -$kind "$part" ] ||
      { _dda_no "$(dd_safe "$part") is not what an earlier run of this left; look at it and remove it"; return 1; }
  fi
  if [ $kind = d ]; then
    [ -d "$part" ] || mkdir -- "$part" || { _dda_no "the copy cannot be started"; return 1; }
    _dda_cp -Rp$DDA_CPU -- "$from/." "$part/"
  else
    _dda_cp -p$DDA_CPU -- "$from" "$part"
  fi || { _dda_no "the copy failed; the original is untouched"; return 1; }
  sync
  echo comparing
  _dda_same "$from" "$part"; rc=$?
  [ $rc != 2 ] || return 1
  [ $rc != 0 ] || return 0
  _dda_reach || { _dda_no "the archive is not connected any more; the original is untouched"; return 1; }
  _dda_again "$from" "$part" || { _dda_no "the copy failed; the original is untouched"; return 1; }
  sync
  _dda_same "$from" "$part"; rc=$?
  [ $rc != 2 ] || return 1
  [ $rc != 0 ] || return 0
  _dda_no "the copy still differs; the original is untouched. Remove $(dd_safe "$part") and run again. These differ:"
  LC_ALL=C comm -3 "$DDA_WORK/a.sums" "$DDA_WORK/b.sums" | sed 's/^	*[\]\{0,1\}[0-9a-f]\{64\} [ *]//' | LC_ALL=C sort -u | head -n 10 | bl_safe >&2
  cmp -s "$DDA_WORK/a.dirs" "$DDA_WORK/b.dirs" || echo "folders differ" >&2
  return 1
}

# _dda_room <entry> <part> <folder of the target>: the entry's size plus 5 % is free, without what the part holds already.
_dda_room() {
  local kb have=0
  kb=$(du -sk -- "$1" 2>/dev/null) || { _dda_no "its size cannot be told"; return 1; }
  DDA_KB=${kb%%[!0-9]*}
  ! _dd_there "$2" || { have=$(du -sk -- "$2" 2>/dev/null) || have=0; have=${have%%[!0-9]*}; }
  _dd_free "$3" || { _dda_no "df does not say what is free there"; return 1; }
  [ $((DDA_KB + DDA_KB / 20 - have)) -le "$DD_FREE" ] ||
    { _dda_no "not enough space there: $(_dd_human "$DDA_KB") are needed, $(_dd_human "$DD_FREE") are free"; return 1; }
}

# _dda_remove <folder> <name>: in a subshell that entered the folder and checked where it is.
_dda_remove() {
  ( CDPATH='' cd -P -- "$1" 2>/dev/null && [ "$(pwd -P)" = "$1" ] || exit 1
    rm -rf -- "./$2"
    ! _dd_there "./$2" )
}

_dda_left() { # <path>: what a removal left
  find "$1" 2>/dev/null | head -n 10 | while IFS= read -r f; do printf '  %s\n' "$(dd_safe "$f")" >&2; done
}

# _dda_start <entry>: what --archive and --fetch ask for first. Sets DDA_T (the project's folder in the archive), DDA_M
# (this machine) and DDA_INDEX (the local INDEX.md).
_dda_start() {
  DDA_INDEX=$DD_REAL/INDEX.md
  _dda_name "$1" || { _dda_no "name one file or folder at the top of the data folder (not INDEX.md, not tmp)"; return 1; }
  [ -d "$DD_REAL" ] || { _dda_no "the data folder $(dd_safe "$DD_DIR") is not there"; return 1; }
  [ -f "$DDA_INDEX" ] && [ ! -L "$DDA_INDEX" ] && [ -w "$DDA_INDEX" ] ||
    { _dda_no "INDEX.md is missing, a link, or cannot be written"; return 1; }
  DDA_M=$(uname -n | LC_ALL=C tr -c 'A-Za-z0-9._\n-' '-')
  [ -n "$DDA_M" ] || { _dda_no "this machine has no name"; return 1; }
  DDA_WHO=$({ uname -s; readlink /proc/self/ns/pid; cat /etc/machine-id; } 2>/dev/null | cksum)
  DDA_WHO=${DDA_WHO%% *} DDA_ME="$DDA_M process $$ ${DDA_WHO%% *}"
  DDA_LOCK=$DD_REAL/.archiving
  _dda_lock "$DDA_LOCK" || return 1
  export DDA_N=$1
  _dda_row "$DDA_INDEX"
  case $? in
    0) ;;
    2) _dda_no "$(dd_safe "$1") has no row in INDEX.md"; return 1 ;;
    3) _dda_no "$(dd_safe "$1") has more than one row in INDEX.md"; return 1 ;;
    *) _dda_no "INDEX.md cannot be read, or has no table with the columns what and keep until"; return 1 ;;
  esac
}

_dda_connect() {
  _dda_reach || { _dda_no "the archive is not connected, or none is set (cct-data --archive-to <folder>)"; return 1; }
  case $DD_NAME in ''|*/*|*[[:cntrl:]]*) _dda_no "the project has no name"; return 1 ;; esac
  DDA_T=$DDA_PLACE/$DD_NAME
  [ ! -L "$DDA_T" ] || { _dda_no "$(dd_safe "$DDA_T") is a link"; return 1; }
}

# ---- there: the steps of the build plan, in their order

_dda_archive() {
  local name=$1 src=$DD_REAL/$1 part final row i
  _dda_start "$name" || return 1 # 1
  ! _dda_archived "$DDA_R_WHERE" || { _dda_no "it is in the archive already"; return 1; }
  [ -z "$DDA_R_WHERE" ] || { _dda_no "its cell where holds other text: $(dd_safe "$DDA_R_WHERE")"; return 1; }
  _dda_listed "$DD_REAL" "$name" && [ ! -L "$src" ] && { [ -f "$src" ] || [ -d "$src" ]; } ||
    { _dda_no "$(dd_safe "$name") is not a file or folder in the data folder"; return 1; }
  _dda_connect || return 1 # 2
  _dda_fits "$(CDPATH='' cd -P -- "$DDA_PLACE" && pwd -P)" || return 1
  _dda_fit "$src" || return 1 # 3
  # the edit of step 10 is tried first: a copy that cannot be written down would be left over
  cp -p -- "$DDA_INDEX" "$DDA_WORK/try.md" && DDA_V=archive _dda_edit set "$DDA_WORK/try.md" "$DDA_WORK" ||
    { _dda_no "the row in INDEX.md cannot be marked"; return 1; }
  part=$DDA_T/.part-$DDA_M+$name final=$DDA_T/$name
  # the checks above can take long: never make a folder where the archive is no longer connected, and never -p
  _dda_reach || { _dda_no "the archive is not connected any more; the original is untouched"; return 1; }
  [ -d "$DDA_T" ] || mkdir -- "$DDA_T" || { _dda_no "the archive cannot be written"; return 1; }
  DDA_ALOCK=$DDA_T/.archiving
  _dda_lock "$DDA_ALOCK" || return 1
  _dda_free_name "$name" "$final" || return 1 # 4
  _dda_room "$src" "$part" "$DDA_T" || return 1
  _dda_note "$src" "$DDA_WORK/note" || { _dda_no "it cannot be read"; return 1; } # 5
  DDA_SAY="the original is untouched; what was copied stays in $(dd_safe "$part")"
  printf 'copying %s\n' "$(_dd_human "$DDA_KB")"
  _dda_copy "$src" "$part" || return 1 # 6, 7
  _dda_unchanged "$src" || { _dda_no "it changed while it was copied; the original is untouched"; return 1; } # 8
  _dda_reach || { _dda_no "the archive is not connected any more; the original is untouched"; return 1; }
  if ! _dd_there "$DDA_T/INDEX.md"; then
    printf '# Archive\n\n| what | why it is kept | keep until | machine |\n|---|---|---|---|\n' >"$DDA_ALOCK/index.new" &&
      mv -- "$DDA_ALOCK/index.new" "$DDA_T/INDEX.md" || { _dda_no "the archive's index cannot be written"; return 1; }
  fi
  DDA_SAY="the original is untouched; the copy is at $(dd_safe "$part") or $(dd_safe "$final")"
  _dda_rename "$part" "$final" ||
    { _dda_no "the copy could not be renamed; the original is untouched"; return 1; }
  if ! DDA_WHY=$DDA_R_WHY DDA_UNTIL=$DDA_R_UNTIL DDA_M=$DDA_M _dda_edit add "$DDA_T/INDEX.md" "$DDA_ALOCK"; then
    mv -- "$final" "$part"
    ! _dd_there "$part" || final=$part
    _dda_no "the archive's index cannot be written; the original is untouched. The copy is at $(dd_safe "$final"); if the archive's INDEX.md has a row for it, remove the row"
    return 1
  fi
  DDA_SAY="the original is untouched; a complete copy is at $(dd_safe "$final")"
  DDA_V=archive _dda_edit set "$DDA_INDEX" "$DDA_LOCK" && _dda_row "$DDA_INDEX" && _dda_archived "$DDA_R_WHERE" || { # 10
    _dda_no "INDEX.md cannot be written; the original is untouched. A complete copy is at $(dd_safe "$final"), with its row in the archive's INDEX.md: remove both before the next try"
    return 1
  }
  # once more, directly before the original goes: the steps above can take long
  _dd_held "$src" "$src" && [ -z "$DD_KEEP" ] && _dda_reach && _dda_listed "$DDA_T" "$name" &&
    _dda_row "$DDA_T/INDEX.md" && [ "$DDA_R_M" = "$DDA_M" ] && _dda_row "$DDA_INDEX" && _dda_archived "$DDA_R_WHERE" &&
    _dda_mine "$DDA_LOCK" && _dda_mine "$DDA_ALOCK" && _dda_compared "$final" && _dda_unchanged "$src" || {
    _dda_no "something changed at the end, so the original stays. The copy of before is at $(dd_safe "$final"): compare the two, then remove one"
    return 1
  }
  DDA_SAY="the original may be partly removed; a complete copy is at $(dd_safe "$final")"
  _dda_remove "$DD_REAL" "$name" || { # 11
    _dda_no "not all of the original could be removed; a complete copy is at $(dd_safe "$final"). Left here:"
    _dda_left "$src"
    return 1
  }
  printf 'archived: %s\n' "$(dd_safe "$name")"
}

_dda_free_name() { # <name> <its place in the archive>: nothing there has it, in the folder or in the index
  local n rows
  if _dda_taken "$DDA_T" "$1"; then
    _dda_no "$(dd_safe "$2") is there already, or the archive cannot be read; nothing is overwritten"
    return 1
  fi
  _dd_there "$DDA_T/INDEX.md" || return 0
  [ -f "$DDA_T/INDEX.md" ] && [ ! -L "$DDA_T/INDEX.md" ] && rows=$(dd_rows "$DDA_T/INDEX.md") ||
    { _dda_no "the archive's INDEX.md cannot be read"; return 1; }
  shopt -s nocasematch
  while IFS= read -r n; do
    [[ ${n%%$'\t'*} != "$1" ]] || { shopt -u nocasematch; _dda_no "the archive's index has a row $(dd_safe "$1") already"; return 1; }
  done <<EOF
$rows
EOF
  shopt -u nocasematch
}

# ---- and back

_dda_fetch() {
  local name=$1 src part=$DD_REAL/.part-$1 final=$DD_REAL/$1
  _dda_start "$name" || return 1
  _dda_archived "$DDA_R_WHERE" || { _dda_no "INDEX.md does not say that it is in the archive"; return 1; }
  _dda_connect || return 1
  src=$DDA_T/$name
  if [ -d "$DDA_T" ]; then DDA_ALOCK=$DDA_T/.archiving; _dda_lock "$DDA_ALOCK" || return 1; fi
  _dda_listed "$DDA_T" "$name" && [ ! -L "$src" ] && { [ -f "$src" ] || [ -d "$src" ]; } ||
    { _dda_no "$(dd_safe "$src") is not there"; return 1; }
  [ -f "$DDA_T/INDEX.md" ] && [ ! -L "$DDA_T/INDEX.md" ] && _dda_row "$DDA_T/INDEX.md" ||
    { _dda_no "the archive's INDEX.md has no single row for it; it can be read at $(dd_safe "$src")"; return 1; }
  [ "$DDA_R_M" = "$DDA_M" ] ||
    { _dda_no "it was archived by $(dd_safe "${DDA_R_M:-an unknown machine}"), only that machine brings it back; it can be read at $(dd_safe "$src")"; return 1; }
  ! _dda_taken "$DD_REAL" "$name" || { _dda_no "something named $(dd_safe "$name") is here already; nothing is overwritten"; return 1; }
  _dda_fit "$src" || return 1
  _dda_room "$src" "$part" "$DD_REAL" || return 1
  _dda_note "$src" "$DDA_WORK/note" || { _dda_no "it cannot be read"; return 1; }
  DDA_SAY="the archive's copy is untouched; what was copied stays in $(dd_safe "$part")"
  printf 'copying %s\n' "$(_dd_human "$DDA_KB")"
  _dda_copy "$src" "$part" || return 1
  _dda_reach || { _dda_no "the archive is not connected any more; its copy is untouched"; return 1; }
  _dda_unchanged "$src" || { _dda_no "it changed while it was copied; the archive's copy is untouched"; return 1; }
  _dda_rename "$part" "$final" ||
    { _dda_no "the copy could not be renamed; the archive's copy is untouched"; return 1; }
  DDA_SAY="the archive's copy is untouched; a complete copy is at $(dd_safe "$final")"
  DDA_V= _dda_edit set "$DDA_INDEX" "$DDA_LOCK" && _dda_row "$DDA_INDEX" && [ -z "$DDA_R_WHERE" ] || {
    _dda_no "INDEX.md cannot be written; the archive's copy is untouched, and a complete copy is at $(dd_safe "$final")"
    return 1
  }
  # once more, directly before the archive's copy goes
  _dda_edit del "$DDA_T/INDEX.md" "$DDA_ALOCK" && _dda_reach && _dda_mine "$DDA_LOCK" && _dda_mine "$DDA_ALOCK" &&
    _dda_compared "$final" && _dda_unchanged "$src" || {
    _dda_no "the entry is here, but the archive's row or copy could not be removed; see $(dd_safe "$src")"
    return 1
  }
  DDA_SAY="the entry is here; the archive's copy may be partly removed"
  _dda_remove "$DDA_T" "$name" || {
    _dda_no "the entry is here; not all of the archive's copy could be removed. Left there:"
    _dda_left "$src"
    return 1
  }
  printf 'fetched: %s\n' "$(dd_safe "$name")"
}

_dda_do() { # <_dda_archive|_dda_fetch> <entry>
  local rc name=$2
  while [ "${name%/}" != "$name" ]; do name=${name%/}; done
  _dda_begin && "$1" "$name"
  rc=$?
  _dda_end
  return $rc
}

dd_archive() { _dda_do _dda_archive "$1"; }
dd_fetch() { _dda_do _dda_fetch "$1"; }
