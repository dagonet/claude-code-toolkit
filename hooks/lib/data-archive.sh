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
      { _dda_no "an archive is set already ($(dd_safe "$DDA_PLACE")); this folder does not hold its marker. Was the first place wrong, and is nothing archived there yet: remove $(dd_safe "$f")"; return 1; }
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
  local name there= gone=
  # without the project's name there is nowhere to look: nothing is called missing
  [ -n "$DD_NAME" ] || { _dd_section 'in the archive' "$DD_ARCHIVED"; return; }
  _dda_reach || { _dd_section 'in the archive, which is not connected' "$DD_ARCHIVED"; return; }
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    if case /$name/ in */../*) false ;; esac && _dda_name "${name%%/*}" && _dd_there "$DDA_PLACE/$DD_NAME/$name"; then
      there=$there$(dd_safe "$name")$DD_NL
    else
      gone=$gone$(dd_safe "$name")$DD_NL
    fi
  done <<EOF
$DD_MOVED
EOF
  _dd_section "in the archive ($(dd_safe "$DDA_PLACE"))" "$there"
  _dd_section 'in the archive, but missing' "$gone"
  for name in "$DDA_PLACE/$DD_NAME"/.part-*; do
    ! _dd_there "$name" || DD_UNFINISHED=$DD_UNFINISHED$(dd_safe "$name")$DD_NL
  done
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
  ( shopt -s dotglob nullglob
    for e in "$1"/*; do [ "${e##*/}" != "$2" ] || exit 0; done
    exit 1 )
}

_dda_taken() { # <folder> <name>: the name is there in any letter case, or that cannot be told
  ! _dd_there "$1/$2" || return 0
  [ -r "$1" ] && [ -x "$1" ] || return 0
  ( shopt -s dotglob nullglob nocasematch
    for e in "$1"/*; do [[ ${e##*/} != "$2" ]] || exit 0; done
    exit 1 )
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
        if (name "" != ENVIRON["DDA_N"] "") continue # as text: 1.1 is not 1.10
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

_dda_is() { # <set|add|del> <INDEX.md>: its row of DDA_N is as that change makes it
  local rc=0
  _dda_row "$2" || rc=$?
  case $1 in
    set) [ $rc = 0 ] && [ "$DDA_R_WHERE" = "$DDA_V" ] ;;
    add) [ $rc = 0 ] && [ "$DDA_R_M" = "$DDA_M" ] ;;
    del) [ $rc = 2 ] ;;
  esac
}

# _dda_put <set|add|del>: set changes the cell `where` here to DDA_V, add and del the row in the archive. Done already: fine.
_dda_put() {
  local f=$DDA_INDEX lock=$DDA_LOCK
  [ "$1" = set ] || f=$DDA_T/INDEX.md lock=$DDA_ALOCK
  _dda_is "$1" "$f" || _dda_edit "$1" "$f" "$lock"
}

# _dda_edit <set|add|del> <INDEX.md> <folder for the new file, beside it>: writes it beside, checks what changed, renames
# it over the old one and reads it back.
_dda_edit() {
  local mode=$1 f=$2 new=$3/index.new eol=0 before=$DDA_WORK/index.before want=$DDA_WORK/index.want old
  [ -f "$f" ] && [ ! -L "$f" ] && [ -w "$f" ] || return 1
  [ -n "$(tail -c 1 "$f")" ] || eol=1
  cp -- "$f" "$before" && { cp -p -- "$f" "$new" 2>/dev/null || cp -- "$f" "$new"; } || return 1 # -p: its rights
  DDA_EOL=$eol _dda_awk "$mode" "$before" >"$new" && [ -s "$new" ] || return 1
  old=$(_dda_others "$before") && [ "$old" = "$(_dda_others "$new")" ] && _dda_is "$mode" "$new" || return 1
  cp -- "$new" "$want" && cmp -s "$f" "$before" && mv -f -- "$new" "$f" && cmp -s "$f" "$want"
}

_dda_others() { # <INDEX.md>: its rows without those of DDA_N
  dd_rows "$1" >"$DDA_WORK/rows" && LC_ALL=C awk -F '\t' '$1 "" != ENVIRON["DDA_N"] ""' "$DDA_WORK/rows"
}

# ---- a run: scratch folder, locks, interrupt

_dda_begin() {
  DDA_LOCK= DDA_ALOCK=
  DDA_WORK=$(_dd_scratch) || { _dda_no "no scratch folder"; return 1; }
  DDA_SAY='nothing was changed' DDA_MOVED=
  trap '_dda_stop' HUP INT PIPE TERM
  if command -v sha256sum >/dev/null 2>&1; then DDA_SUM=(sha256sum)
  elif command -v shasum >/dev/null 2>&1; then DDA_SUM=(shasum -a 256)
  else _dda_no "no sha256sum and no shasum: files cannot be compared"; return 1; fi
  if stat -c %Y / >/dev/null 2>&1; then DDA_STAT=-c DDA_SIZE='%s %y' DDA_STATUS='%f %z' DDA_PATH=%n
  else DDA_STAT=-f DDA_SIZE='%z %Fm' DDA_STATUS='%p %Fc' DDA_PATH=%N; fi
  printf x >"$DDA_WORK/u"
  DDA_P=p DDA_CPU=
  ! cp -pu -- "$DDA_WORK/u" "$DDA_WORK/u2" 2>/dev/null || DDA_CPU=u # a second run goes on where the first broke off
}

_dda_end() {
  local d
  for d in "$DDA_ALOCK" "$DDA_LOCK"; do
    [ -n "$d" ] && _dda_mine "$d" || continue
    rm -f -- "$d/child" "$d/index.new" "$d/probe" "$d/holder"
    rmdir -- "$d" 2>/dev/null
  done
  _dd_scrap "$DDA_WORK"
  DDA_ALOCK= DDA_LOCK= DDA_WORK=
  trap - HUP INT PIPE TERM
}

_dda_stop() {
  local p
  trap '' HUP INT PIPE TERM
  p=$(jobs -p)
  [ -z "$p" ] || { kill $p; wait $p; } 2>/dev/null
  if [ -n "$DDA_MOVED" ]; then _dda_undo interrupted; else _dda_no "interrupted: $DDA_SAY"; fi
  _dda_end
  exit 130
}

# _dda_run <command...>: in the background and waited for, so that an interrupt ends it at once.
_dda_run() {
  "$@" &
  wait $!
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
  while IFS= read -r -d '' f; do
    [ -r "$f" ] && { [ ! -d "$f" ] || { [ -w "$f" ] && [ -x "$f" ]; }; } ||
      { _dda_no "$(dd_safe "$f") cannot be read, or not be removed"; return 1; }
  done < <(find "$1" -print0 2>/dev/null)
  _dd_held "$1" "$1" || { _dda_no "it is gone"; return 1; }
  [ -z "$DD_KEEP" ] || { _dda_no "$DD_KEEP"; return 1; }
  _dd_unchecked it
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

_dda_sum1() { exec "${DDA_SUM[@]}" <"$1"; } # exec: an interrupt ends the tool, not a shell around it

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

# _dda_probe <lock folder of the target>: a network drive may refuse times or rights, and then cp -p fails for every file.
_dda_probe() {
  local u=$DDA_WORK/u
  touch -t 200001010000 "$u" && chmod 640 "$u" || return 1
  DDA_P=p
  ! cp -p -- "$u" "$1/probe" 2>/dev/null || return 0
  DDA_P=
  echo "times and rights are not kept there: the target refuses them"
}

# _dda_again <from> <to>: copies once more what is missing or differs. Folders without -p: see the reach check before.
_dda_again() {
  local f
  if [ ! -d "$1" ]; then _dda_cp -f$DDA_P -- "$1" "$2"; return; fi
  while IFS= read -r -d '' f; do
    if [ -d "$1/$f" ]; then [ -d "$2/$f" ] || mkdir -- "$2/$f" || return 1
    else cmp -s -- "$1/$f" "$2/$f" || _dda_cp -f$DDA_P -- "$1/$f" "$2/$f" || return 1; fi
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
    _dda_cp -Rf$DDA_P$DDA_CPU -- "$from/." "$part/"
  else
    _dda_cp -f$DDA_P$DDA_CPU -- "$from" "$part"
  fi || { _dda_no "the copy failed; the original is untouched"; return 1; }
  _dda_flush || { _dda_no "sync failed; the original is untouched"; return 1; }
  echo comparing
  _dda_same "$from" "$part"; rc=$?
  [ $rc != 2 ] || return 1
  [ $rc != 0 ] || return 0
  _dda_reach || { _dda_no "the archive is not connected any more; the original is untouched"; return 1; }
  _dda_again "$from" "$part" || { _dda_no "the copy failed; the original is untouched"; return 1; }
  _dda_flush || { _dda_no "sync failed; the original is untouched"; return 1; }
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

# _dda_start <entry>: what --archive and --fetch ask for first. Sets DDA_M (this machine), DDA_INDEX (the local
# INDEX.md) and what its row says, and holds the lock of the data folder. _dda_connect sets DDA_T, the project's folder in
# the archive.
_dda_start() {
  DDA_INDEX=$DD_REAL/INDEX.md
  _dda_name "$1" || { _dda_no "name one file or folder at the top of the data folder (not INDEX.md, not tmp)"; return 1; }
  [ -d "$DD_REAL" ] || { _dda_no "the data folder $(dd_safe "$DD_DIR") is not there"; return 1; }
  [ -f "$DDA_INDEX" ] && [ ! -L "$DDA_INDEX" ] && [ -w "$DDA_INDEX" ] ||
    { _dda_no "INDEX.md is missing, a link, or cannot be written"; return 1; }
  DDA_M=$(uname -n | LC_ALL=C tr -c 'A-Za-z0-9._\n-' '-')
  [ -n "$DDA_M" ] || { _dda_no "this machine has no name"; return 1; }
  DDA_WHO=$({ uname -s; readlink /proc/self/ns/pid; cat /etc/machine-id; } 2>/dev/null | cksum)
  DDA_WHO=${DDA_WHO%% *}
  DDA_ME="$DDA_M process $$ $DDA_WHO"
  DDA_LOCK=$DD_REAL/.archiving
  _dda_lock "$DDA_LOCK" || return 1
  export DDA_N=$1 DDA_M
  _dda_row "$DDA_INDEX"
  case $? in
    0) ;;
    2) _dda_no "$(dd_safe "$1") has no row in INDEX.md"; return 1 ;;
    3) _dda_no "$(dd_safe "$1") has more than one row in INDEX.md"; return 1 ;;
    *) _dda_no "INDEX.md cannot be read, or has no table with the columns what and keep until"; return 1 ;;
  esac
  export DDA_WHY=$DDA_R_WHY DDA_UNTIL=$DDA_R_UNTIL
  DDA_WAS=$DDA_R_WHERE
}

_dda_connect() {
  _dda_reach || { _dda_no "the archive is not connected, or none is set (cct-data --archive-to <folder>)"; return 1; }
  case $DD_NAME in ''|*/*|*[[:cntrl:]]*) _dda_no "the project has no name"; return 1 ;; esac
  DDA_T=$DDA_PLACE/$DD_NAME
  [ ! -L "$DDA_T" ] || { _dda_no "$(dd_safe "$DDA_T") is a link"; return 1; }
}

# _dda_on: the archive is there, still the one this run began with, and both locks are still held by this run.
_dda_on() { _dda_reach && [ "$DDA_PLACE/$DD_NAME" = "$DDA_T" ] && _dda_mine "$DDA_LOCK" && _dda_mine "$DDA_ALOCK"; }

# ---- the move, the same in both directions

# _dda_move: from DDA_SRC over DDA_PART to DDA_FINAL. DDA_V is what `where` says afterwards, DDA_OP what happens to the
# archive's row (add or del). At every step INDEX.md names a place that holds a complete copy.
_dda_move() {
  cp -- "$DDA_INDEX" "$DDA_WORK/try.md" && _dda_edit set "$DDA_WORK/try.md" "$DDA_WORK" ||
    { _dda_no "the row in INDEX.md cannot be marked"; return 1; }
  [ -w "$DDA_T/INDEX.md" ] && cp -- "$DDA_T/INDEX.md" "$DDA_WORK/try.md" && _dda_edit $DDA_OP "$DDA_WORK/try.md" "$DDA_WORK" ||
    { _dda_no "the archive's INDEX.md cannot be written, or has no table with the column machine: $(dd_safe "$DDA_T")"; return 1; }
  _dda_room "$DDA_SRC" "$DDA_PART" "${DDA_FINAL%/*}" || return 1
  _dda_note "$DDA_SRC" "$DDA_WORK/note" || { _dda_no "it cannot be read"; return 1; }
  _dda_probe "${DDA_FINAL%/*}/.archiving" || { _dda_no "no scratch file"; return 1; }
  DDA_SAY="the original is untouched; what was copied stays in $(dd_safe "$DDA_PART")"
  printf 'copying %s\n' "$(_dd_human "$DDA_KB")"
  _dda_copy "$DDA_SRC" "$DDA_PART" || return 1
  _dda_unchanged "$DDA_SRC" || { _dda_no "it changed while it was copied; the original is untouched"; return 1; }
  _dda_on || { _dda_no "the archive is not connected any more, or a lock was removed; the original is untouched"; return 1; }
  DDA_MOVED=1 # from here on everything that goes wrong is taken back
  _dda_rename "$DDA_PART" "$DDA_FINAL" || { _dda_undo "the copy could not be renamed"; return 1; }
  [ $DDA_OP != add ] || _dda_put add || { _dda_undo "the archive's index cannot be written"; return 1; }
  # the two folders are on two drives, and each writes when it likes: what INDEX.md will point to must be on disk first
  _dda_flush && _dda_sure || { _dda_undo "$DDA_NOT"; return 1; }
  _dda_put set || { _dda_undo "INDEX.md cannot be written"; return 1; }
  [ $DDA_OP != del ] || _dda_put del || { _dda_undo "the archive's index cannot be written"; return 1; }
  # everything on disk; then once more all checks, directly before the original goes: the steps above can take long
  _dda_flush && _dda_is set "$DDA_INDEX" && _dda_is $DDA_OP "$DDA_T/INDEX.md" && _dda_sure || { _dda_undo "$DDA_NOT"; return 1; }
  DDA_MOVED= DDA_SAY="a complete copy is at $(dd_safe "$DDA_FINAL") and counts; the original may be partly removed"
  _dda_remove "${DDA_SRC%/*}" "$DDA_N" && { DDA_SAY='the move is complete'; return 0; }
  _dda_no "not all of the original could be removed. The complete copy at $(dd_safe "$DDA_FINAL") counts. Left:"
  _dda_left "$DDA_SRC"
  return 1
}

_dda_flush() { # everything written so far is on disk
  DDA_NOT='sync failed'
  sync && DDA_NOT='something changed at the end'
}

_dda_sure() { # the original and its copy are as compared, and nothing holds the original; else DDA_NOT says what
  _dd_held "$DDA_SRC" "$DDA_SRC" && [ -z "$DD_KEEP" ] || { DDA_NOT=${DD_KEEP:-the original is gone}; return 1; }
  _dda_on && _dda_compared "$DDA_FINAL" && _dda_unchanged "$DDA_SRC"
}

# _dda_undo <what went wrong>: after the rename, before the removal. Decides from what is there, not from what failed. The
# original counts again: first INDEX.md says so, then the copy becomes a part again, but only as this run compared it, and
# after INDEX.md is on disk.
_dda_undo() {
  local not=
  if [ $DDA_OP = del ] && _dda_is set "$DDA_INDEX" && _dd_there "$DDA_FINAL" && ! { _dda_on && _dd_there "$DDA_SRC" && _dda_compared "$DDA_FINAL"; }; then
    # brought back and marked already, and now the archive is gone or the entry is in use here
    _dda_no "$1. The entry here counts: $(dd_safe "$DDA_FINAL"). Remove the archive's copy $(dd_safe "$DDA_SRC") and its row only if every file there is the same here, or was changed here on purpose"
    return
  fi
  DDA_V=$DDA_WAS
  if [ $DDA_OP = add ]; then
    if ! _dda_put set; then not="in INDEX.md the cell where of this entry must be empty"
    elif ! _dda_on || ! _dda_put del; then not="the row of this entry in the archive's INDEX.md must go"; fi
  elif ! _dda_is set "$DDA_INDEX"; then
    _dda_on && _dda_put add && _dda_put set || not="in INDEX.md the cell where of this entry must be archive, and the archive's INDEX.md needs its row"
  fi
  [ -n "$not" ] || _dd_there "$DDA_PART" || ! _dda_compared "$DDA_FINAL" || ! sync || _dda_rename "$DDA_FINAL" "$DDA_PART"
  if _dd_there "$DDA_SRC"; then _dda_no "$1. The original counts, nothing of it was removed: $(dd_safe "$DDA_SRC")"
  else _dda_no "$1. The original is gone, and not by this run: $(dd_safe "$DDA_SRC"). Keep the copy"; fi
  [ -z "$not" ] || _dda_no "not all could be taken back: $not"
  ! _dd_there "$DDA_PART" || _dda_no "what was copied stays in $(dd_safe "$DDA_PART"); the next run goes on with it"
  ! _dd_there "$DDA_FINAL" || _dda_no "there is also $(dd_safe "$DDA_FINAL"): remove it only if every file in it is the same in the original; it may belong to somebody else"
}

_dda_archive() {
  local name=$1
  _dda_start "$name" || return 1
  ! _dda_archived "$DDA_WAS" || { _dda_no "it is in the archive already. If a run broke off and it is still here: remove it here only if every file here is the same there. Otherwise the entry here is newer: empty its cell where instead"; return 1; }
  [ -z "$DDA_WAS" ] || { _dda_no "its cell where holds other text: $(dd_safe "$DDA_WAS")"; return 1; }
  DDA_SRC=$DD_REAL/$name
  _dda_listed "$DD_REAL" "$name" && [ ! -L "$DDA_SRC" ] && { [ -f "$DDA_SRC" ] || [ -d "$DDA_SRC" ]; } ||
    { _dda_no "$(dd_safe "$name") is not a file or folder in the data folder"; return 1; }
  _dda_connect || return 1
  _dda_fits "$(CDPATH='' cd -P -- "$DDA_PLACE" && pwd -P)" || return 1
  _dda_fit "$DDA_SRC" || return 1
  # the checks above can take long: never make a folder where the archive is no longer connected, and never -p
  _dda_reach || { _dda_no "the archive is not connected any more; the original is untouched"; return 1; }
  [ -d "$DDA_T" ] || mkdir -- "$DDA_T" 2>/dev/null || [ -d "$DDA_T" ] || { _dda_no "the archive cannot be written"; return 1; }
  DDA_ALOCK=$DDA_T/.archiving
  _dda_lock "$DDA_ALOCK" || return 1
  DDA_PART=$DDA_T/.part-$DDA_M+$name DDA_FINAL=$DDA_T/$name
  _dda_free_name "$name" "$DDA_FINAL" || return 1
  if ! _dd_there "$DDA_T/INDEX.md"; then
    printf '# Archive\n\n| what | why it is kept | keep until | machine |\n|---|---|---|---|\n' >"$DDA_ALOCK/index.new" &&
      mv -n -- "$DDA_ALOCK/index.new" "$DDA_T/INDEX.md" || { _dda_no "the archive's index cannot be written"; return 1; }
  fi
  export DDA_V=archive
  DDA_OP=add
  _dda_move || return 1
  printf 'archived: %s\n' "$(dd_safe "$name")"
}

_dda_free_name() { # <name> <its place in the archive>: nothing there has it, in the folder or in the index
  local n rows
  if _dda_taken "$DDA_T" "$1"; then
    _dda_no "$(dd_safe "$2") is there already, or the archive cannot be read; nothing is overwritten. The entry here counts for this project. Remove the one there, and its row in the INDEX.md there, only if every file there is the same here: it may belong to another project of the same name"
    return 1
  fi
  _dd_there "$DDA_T/INDEX.md" || return 0
  [ -f "$DDA_T/INDEX.md" ] && [ ! -L "$DDA_T/INDEX.md" ] && rows=$(dd_rows "$DDA_T/INDEX.md") ||
    { _dda_no "the archive's INDEX.md cannot be read, or has no table with the columns what and keep until: $(dd_safe "$DDA_T")"; return 1; }
  ( shopt -s nocasematch
    while IFS= read -r n; do
      [[ ${n%%$'\t'*} != "$1" ]] || { _dda_no "the archive's index has a row $(dd_safe "$1") already, without an entry. The entry here counts; if a run broke off, remove that row"; exit 1; }
    done <<EOF
$rows
EOF
  )
}

_dda_fetch() {
  local name=$1
  _dda_start "$name" || return 1
  _dda_archived "$DDA_WAS" || { _dda_no "INDEX.md does not say that it is in the archive, so the entry here counts. If a run broke off and a copy is left there: remove that copy and its row only if every file there is the same here"; return 1; }
  _dda_connect || return 1
  DDA_SRC=$DDA_T/$name DDA_PART=$DD_REAL/.part-$name DDA_FINAL=$DD_REAL/$name
  if [ -d "$DDA_T" ]; then DDA_ALOCK=$DDA_T/.archiving; _dda_lock "$DDA_ALOCK" || return 1; fi
  _dda_listed "$DDA_T" "$name" && [ ! -L "$DDA_SRC" ] && { [ -f "$DDA_SRC" ] || [ -d "$DDA_SRC" ]; } ||
    { _dda_no "$(dd_safe "$DDA_SRC") is not there"; return 1; }
  [ -f "$DDA_T/INDEX.md" ] && [ ! -L "$DDA_T/INDEX.md" ] && _dda_row "$DDA_T/INDEX.md" ||
    { _dda_no "the archive's INDEX.md has no single row for it; it can be read at $(dd_safe "$DDA_SRC")"; return 1; }
  [ "$DDA_R_M" = "$DDA_M" ] ||
    { _dda_no "it was archived by $(dd_safe "${DDA_R_M:-an unknown machine}"), only that machine brings it back; it can be read at $(dd_safe "$DDA_SRC"). Was this machine renamed: write $DDA_M into the cell machine of its row in $(dd_safe "$DDA_T/INDEX.md")"; return 1; }
  DDA_WHY=$DDA_R_WHY DDA_UNTIL=$DDA_R_UNTIL
  ! _dda_taken "$DD_REAL" "$name" || { _dda_no "something named $(dd_safe "$name") is here already; nothing is overwritten. The archive's copy counts. If a run broke off: remove the one here only if every file here is the same there"; return 1; }
  _dda_fit "$DDA_SRC" || return 1
  export DDA_V=
  DDA_OP=del
  _dda_move || return 1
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
