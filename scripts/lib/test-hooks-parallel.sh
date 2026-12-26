# Parallel runner for scripts/test-hooks.sh, sourced by it (bash 3.2 and later).
#
# The suite is cut into ranges by `#@part <n>` lines, ending at `#@part end`.
# Above 1 job, each part runs as its own script: preamble + its range + footer,
# in its own process group with its own TMPDIR (so its own TMPROOT and HOMEs).
# Output is printed in part order, then one summary line with the summed tallies.

# -> the job count: TEST_HOOKS_JOBS if set; else, under run-gate.sh, the
# processor count (at most 10); else 1. Always 1 on Windows (not measured there).
hp_jobs() {
  local n=${TEST_HOOKS_JOBS:-}
  case "$(uname -s 2>/dev/null)" in MINGW* | MSYS* | CYGWIN*) echo 1; return ;; esac
  if [ -z "$n" ] && [ "${RUN_GATE_ACTIVE:-}" = 1 ]; then
    n=$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null)
    case "$n" in '' | *[!0-9]*) n=1 ;; esac
    [ "$n" -le 10 ] || n=10
  fi
  case "$n" in '' | *[!0-9]*) n=1 ;; esac
  echo "$n"
}

# Ends every part with its children (each part leads a process group). Two things stay behind: a child that runs under
# its own `timeout`, as in a serial run, and everything when this script itself is killed with KILL.
hp_kill() {
  local p
  for p in $HP_PIDS; do kill -TERM -- "-$p" 2>/dev/null; done
  wait
}

hp_miss() { # <text> -- a broken parallel run is a failed assertion
  printf 'FAIL  %-42s (%s)\n' "parallel runner" "$1"
  hp_fail=$((hp_fail + 1))
}

hp_run() { # <suite script> <jobs> -- returns the suite's exit code
  local suite=$1 jobs=$2 d n count pid rc p f s bad
  local hp_pass=0 hp_skip=0
  hp_fail=0
  HP_PIDS=""
  d=$(mktemp -d 2>/dev/null || mktemp -d -t hookparts) || return 1
  HP_DIR=$d # the EXIT trap runs after this function has returned
  trap 'rm -rf "$HP_DIR"' EXIT
  trap 'hp_kill; exit 130' INT TERM HUP

  # One snapshot, so an edit during the run cannot give the parts different files.
  cp "$suite" "$d/suite" || return 1
  : > "$d/pre"; : > "$d/foot"
  count=$(awk -v d="$d" '
    BEGIN { out = d "/pre" }
    /^#@part end$/ { out = d "/foot"; ends++ }
    /^#@part [0-9]+$/ { if ($2 != n + 1 || ends) bad = 1; n = $2; out = d "/body" n }
    { print > out }
    END { print (bad || ends != 1) ? 0 : n + 0 }' "$d/suite")
  [ "${count:-0}" -gt 0 ] || { echo "test-hooks.sh: the #@part lines must be numbered from 1 and end with one '#@part end'" >&2; return 1; }
  # Every line of the suite is in the preamble, in exactly one part, or in the footer.
  cp "$d/pre" "$d/joined"
  n=1; while [ "$n" -le "$count" ]; do cat "$d/body$n" >> "$d/joined"; n=$((n + 1)); done
  cat "$d/foot" >> "$d/joined"
  cmp -s "$d/suite" "$d/joined" || { echo "test-hooks.sh: the parts do not add up to the suite" >&2; return 1; }
  # A row outside the parts would run in a serial run only (a part exits before the summary).
  if grep -nE '^(check|expect|skip)[a-z_]* "' "$d/pre" >&2 || grep -nE '^[[:space:]]*(check|expect|skip)[a-z_]* "' "$d/foot" >&2; then
    echo "test-hooks.sh: the rows above stand before '#@part 1' or after '#@part end': move them into a part" >&2; return 1
  fi

  n=1
  while [ "$n" -le "$count" ]; do
    while [ "$(jobs -rp | wc -l)" -ge "$jobs" ]; do sleep 1; done
    mkdir "$d/tmp$n"
    cat "$d/pre" "$d/body$n" "$d/foot" > "$d/part$n.sh"
    set -m # job control for this launch only: the part leads a process group (hp_kill)
    env -u RUN_GATE_ACTIVE TEST_HOOKS_PART="$n" TEST_HOOKS_TALLY="$d/tally$n" TMPDIR="$d/tmp$n" \
      "${BASH:-bash}" "$d/part$n.sh" < /dev/null > "$d/out$n" 2> "$d/err$n" &
    HP_PIDS="$HP_PIDS $!"
    set +m
    n=$((n + 1))
  done

  n=1
  for pid in $HP_PIDS; do
    wait "$pid"; rc=$?
    cat "$d/out$n"
    cat "$d/err$n" >&2
    p=""; f=""; s=""
    [ -f "$d/tally$n" ] && read -r p f s < "$d/tally$n"
    if [ -z "$s" ]; then
      hp_miss "part $n printed no tally, exit $rc"
    else
      hp_pass=$((hp_pass + p)); hp_fail=$((hp_fail + f)); hp_skip=$((hp_skip + s))
      [ "$rc" -eq 0 ] || [ "$f" -gt 0 ] || hp_miss "part $n exit $rc with no failed row"
    fi
    bad=$(grep -m1 -E 'unbound variable|command not found' "$d/err$n")
    [ -z "$bad" ] || hp_miss "part $n stderr: $bad"
    n=$((n + 1))
  done

  echo "----------------------------------------------------------------"
  echo "test-hooks.sh: $hp_pass passed, $hp_fail failed, $hp_skip skipped ($((hp_pass + hp_fail + hp_skip)) assertions)"
  [ "$hp_fail" -eq 0 ] || return 1
  echo "ALL HOOK FIXTURES PASSED"
}
