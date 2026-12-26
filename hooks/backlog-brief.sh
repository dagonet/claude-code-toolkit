#!/usr/bin/env bash
# backlog-brief.sh -- SessionStart (every source: startup, resume, clear, compact): one line about the backlog
# (v6.3; v7.5.0, B-44: one line for all three places). SessionStart stdout reaches the model.
# ADVISORY, class project, polarity open: every path exits 0, no onFailure, at most one network call.
# now-brief.sh is separate and untouched (it re-shows ## Now after a compaction only).
#
#   goal: <title> | <n> open, <n> in progress, <n> waiting | next: <id> [p<n>] <title> | check: <what is wrong>
#
# The items come from hooks/lib/backlog.sh. An item titled `Goal: ...` with priority 1 is the goal and counts in no
# number; without priority 1 it is an ordinary item (anybody can open an issue, few can label it). Next is the open
# item with the highest priority of 1 to 3, the first of equals (oldest; in a file, by position); one ranked only by
# its place in the file ranks as 3 and shows no tag. So a title without a priority is never shown. `check:` only when
# something is wrong: no priority, more than 3 in progress, or an item in progress not changed for 2 days.
# Silent when the place cannot be read; a PROJECT_STATE.md without the three subsections gets the hint line, a full
# page of items (its counts would be wrong) and an open-brain project without items get a line of their own.
# The root is the repo's top level, else CLAUDE_PROJECT_DIR, else `.`.

[ -t 0 ] || cat >/dev/null 2>&1

case ${BASH_SOURCE[0]} in */*) bb_dir=${BASH_SOURCE[0]%/*} ;; *) bb_dir=. ;; esac
[ -f "$bb_dir/lib/backlog.sh" ] || exit 0
. "$bb_dir/lib/backlog.sh"

top=$(git -C "${CLAUDE_PROJECT_DIR:-.}" rev-parse --show-toplevel 2>/dev/null) || top=${CLAUDE_PROJECT_DIR:-.}
bl_mode "$top"
[ -n "$BL_MODE" ] || exit 0
rows=$(bl_rows "$top"); rc=$?
if [ "$rc" = 4 ]; then
  echo "backlog: a full page of open items or more, too many to read: no goal, counts or next item here"
  exit 0
fi
if [ "$rc" != 0 ]; then
  [ "$BL_MODE" = file ] && [ -r "$top/PROJECT_STATE.md" ] &&
    echo "backlog: PROJECT_STATE.md has no ### Untriaged/### Ranked/### Done -- see AGENT_TEAM.md § Backlog"
  exit 0
fi

if [ "$BL_MODE" = brain ] && [ -z "$rows" ]; then   # a wrong name or letter case looks the same as an empty project
  bl_project "$top"
  printf 'open-brain project "%s": no unfinished items\n' "$(printf '%s' "$BL_PROJECT" | bl_safe)"
  exit 0
fi

printf '%s\n' "$rows" | awk -F'\t' -v today="$(date +%Y-%m-%d)" '
  # A day number for YYYY-MM-DD (only differences are used), so no date arithmetic outside awk.
  function day(s,   y, m, d) {
    y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0
    if (m < 3) { y--; m += 12 }
    return 365 * y + int(y / 4) - int(y / 100) + int(y / 400) + int((153 * m - 457) / 5) + d
  }
  $1 == "" { next }
  $3 == "1" && $5 ~ /^Goal:/ { goal = $5; sub(/^Goal:[[:space:]]*/, "", goal); have = 1; next }
  { n[$2]++ }
  $3 == "-" { bare++ }
  $2 == "in progress" && $4 != "-" && day(today) - day($4) >= 2 { stale++ }
  $2 == "open" && $3 ~ /^[123r]$/ {
    rank = ($3 == "r" ? 3 : $3 + 0)
    if (best == "" || rank < best) { best = rank; nx = $1 ($3 == "r" ? "" : " [p" $3 "]") " " $5 }
  }
  END {
    wrong = ""
    if (bare) wrong = wrong ", " bare " without priority"
    if (stale) wrong = wrong ", " stale " untouched for 2 days"
    if (n["in progress"] > 3) wrong = wrong ", " n["in progress"] " in progress (3 is the limit)"
    printf "goal: %s | %d open, %d in progress, %d waiting | next: %s%s\n",
      (have ? goal : "none, ask the user to set one with /goal"),
      n["open"], n["in progress"], n["waiting"], (nx == "" ? "none" : nx),
      (wrong == "" ? "" : " | check: " substr(wrong, 3))
  }'
exit 0
