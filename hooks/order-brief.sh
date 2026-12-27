#!/usr/bin/env bash
# order-brief.sh -- SessionStart (every source): one line, only when something is left over (B-45, v7.6.0):
#   order: 2 branches already in main, 1 finished worktree, 4 untracked files not changed for more than 7 days (cct-clean shows them)
# and since v7.7.0 (B-46) a second one, only when the project's data folder needs a look:
#   data: 2 entries not in INDEX.md, 1 entry past its date (cct-data shows them)
# which since v7.8.0 (B-55) begins with `40.0 G free on this drive` when space is short. It measures no sizes.
# ADVISORY, class project, polarity open: every path exits 0, silent when it cannot answer. Local git only, no
# network, no deep checks (ignored files, running programs): it only counts, cct-clean decides.

[ -t 0 ] || cat >/dev/null 2>&1

case ${BASH_SOURCE[0]} in */*) ob_dir=${BASH_SOURCE[0]%/*} ;; *) ob_dir=. ;; esac
[ -f "$ob_dir/lib/leftovers.sh" ] || exit 0
. "$ob_dir/lib/leftovers.sh"

top=$(git -C "${CLAUDE_PROJECT_DIR:-.}" rev-parse --show-toplevel 2>/dev/null) || exit 0
lo_scan "$top" "" fast

branches=0 trees=0
while IFS=$LO_S read -r group kind _; do
  [ "$group" = safe ] || continue
  if [ "$kind" = branch ]; then branches=$((branches + 1)); else trees=$((trees + 1)); fi
done <<<"$LO_OUT"
files=$(lo_old_untracked "$top" | wc -l)
files=$((files))

line=""
add() { # <count> <one> <many>
  [ "$1" -gt 0 ] || return 0
  local word=$3
  [ "$1" != 1 ] || word=$2
  line="$line${line:+, }$1 $word"
}
add "$branches" "branch already in $LO_TRUNK" "branches already in $LO_TRUNK"
add "$trees" "finished worktree" "finished worktrees"
add "$files" "untracked file not changed for more than 7 days" "untracked files not changed for more than 7 days"
[ -z "$line" ] || printf 'order: %s (cct-clean shows them)\n' "$line"

[ -f "$ob_dir/lib/data.sh" ] || exit 0
. "$ob_dir/lib/data.sh"
if dd_locate "$top" && [ -d "$DD_REAL" ]; then
  line="" low="" hint="cct-data shows them"
  ! _dd_low || low="$(_dd_human "$DD_FREE") free on this drive"
  if DD_ROWS=$(dd_rows); then
    _dd_index "$DD_ROWS"
    add "$(printf '%s' "$DD_NOROW" | grep -c '')" "entry not in INDEX.md" "entries not in INDEX.md"
    add "$(printf '%s' "$DD_PAST" | grep -c '')" "entry past its date" "entries past their date"
  fi
  [ -n "$line" ] || hint="cct-data shows the largest entries"
  line="$low${low:+${line:+, }}$line"
  [ -z "$line" ] || printf 'data: %s (%s)\n' "$line" "$hint"
fi 2>/dev/null
exit 0
