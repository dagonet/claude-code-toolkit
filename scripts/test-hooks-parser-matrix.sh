#!/usr/bin/env bash
# scripts/test-hooks-parser-matrix.sh
#
# Runs scripts/test-hooks.sh in all THREE parser configurations (node,
# python3-only, jq-only) and refuses to report a result it cannot vouch for.
#
# WHY THIS EXISTS AS A SCRIPT (v2.2.5 round 3). The three-configuration run was
# a remembered procedure, and it was performed wrongly: a shim directory was
# prepended to PATH in WINDOWS spelling (`C:/Users/...`), PATH splits on `:`,
# the drive letter became one bogus entry and the rest another, the shims never
# took effect, and all three "configurations" silently ran the real interpreters.
# They came back a uniform 352/0/0 — and a uniform result is the TELL, not a
# clean bill of health: a restricted configuration reporting ZERO skips is proof
# the restriction did not apply.
#
# Two mechanical consequences, both baked in below so the mistake cannot recur:
#
#   1. MSYS SPELLING ONLY. Every path this script puts on PATH comes out of
#      `command -v`, which returns `/c/...` under Git Bash. Nothing here ever
#      constructs a `C:\` or `C:/` path.
#   2. THE SKIP COUNT IS ASSERTED, NOT REPORTED. A restricted run must skip a
#      non-zero, in-band number of assertions. Zero skips fails the matrix.
#
# It also PRINTS the resolved interpreter path for each configuration, so the
# evidence that the restriction applied is in the transcript rather than in
# somebody's recollection of having applied it.
#
# Usage:  bash scripts/test-hooks-parser-matrix.sh
# Exit:   0 only if all three configurations pass AND their skip counts are in
#         band. Any other outcome is a hard failure.

set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
# MATRIX_SUITE exists so the skip-count assertion below can be CONTROLLED in
# seconds instead of 90 minutes: point it at a stub that prints a summary line
# with 0 skips and confirm this script goes red. A guard nobody has watched fire
# is indistinguishable from one that was deleted, and the assertion right below
# is the whole reason this file exists — so it needs a control of its own.
SUITE="${MATRIX_SUITE:-$ROOT/scripts/test-hooks.sh}"
OUTDIR=$(mktemp -d)
trap 'rm -rf "$OUTDIR"' EXIT

# Expected skip counts per configuration, and the tolerance. These are
# MEASUREMENTS, not guesses: the node run exercises everything, and the two
# restricted runs skip the blocks whose backend is a node program. Update the
# constants deliberately when the suite grows — the band is wide enough to
# absorb ordinary additions and narrow enough that "the restriction silently
# did not apply" (which lands on 0) can never pass.
# v3.1 Phase 2 recalibration (2026-09-09), derived rather than observed-and-
# accepted: the previous 103/119 were set at v2.2.5 and never revisited, so the
# first matrix run of this release failed on both restricted configurations.
# Every additional skip is a node-only block that GREW or was ADDED, and no
# pre-existing block began skipping — which is the failure this check exists to
# catch, so the arithmetic is written down here rather than the numbers simply
# being raised to whatever the run printed:
#   103 (v2.2.5)
#    +7  enforce-delegation git/gh exemption cases 20 -> 27, between v2.2.5 and
#        the v3.1 branch point (the constants were not updated at the time)
#   +11  the same block 27 -> 38 in Phase 2
#   +14  enforce-agent-contract derived eligibility, a new node-only block
#        (Task 2.3, `pipeline: true|notify`)
#  = 135 measured for python3; the same +32 gives 151 measured for jq.
# Both restricted runs reported 0 failures at that tree.
# v4.3.0 recalibration (S-39), again derived: the first matrix run of this
# release reported 177 python3 skips against 135 (+/-20). Every extra skip is
# a node-only (or python3-only, in the jq run) row added after the last
# calibration, counted by name from the `skip` calls in test-hooks.sh:
#    +2  item13 expired-artifact rows "block names the pyvenv / dist
#        contributor" (v4.1.1 #15): skipped when node is absent, because the
#        tree+env extension voids by design without a node contributor
#   +25  v4.3.0 C1 "C1 node parser rows" (model-floor, node backend)
#   +15  v4.3.0 C1 "C1 registration + wrapper rows" (need node to parse the
#        registered hook commands)
#    +1  the jesc self-check "multi-line payload is valid JSON (node)" (S-39:
#        it FAILED without node in the 177 run; it now skips by name)
#  = 178 for python3 (135 + 2 + 25 + 15 + 1; 177 + the jesc row). Blocks A3,
#  B1 and SCAN skip nothing without node (measured with node hidden from
#  PATH); blocks A1 and A2 contain no `skip` call (counted statically, not
#  measured).
# jq also hides python3: 151 + the same 43 + 27 "C1 python3 parser rows"
#  = 221.
#  v4.4.0 J-PY skips 4 by name when python3 is absent (jq-only); J-DIFF, J-LIB and J-MF skip nothing in any configuration.
EXP_NODE_SKIP=0
# v4.4.0 recalibration (2026-10-07), measured not derived. Base = the Windows
# release-host matrix at v4.3.1 (5d3d789): python3 182, jq 225 (CHANGELOG v4.3.1).
# Delta = per-config skipped-assertion difference between tag v4.3.1 and a40f9c6,
# same Linux host, same PATH shape, `bash scripts/test-hooks.sh` run directly:
#   python3 186 -> 234 (+48): C1(f) 9 + C3 (node) 24 + C4 12 + C5(c) 1 = 46
#                             new node-only rows, + V1 chmod-000 push rows 2 [host]
#   jq      233 -> 310 (+77): the same +48, + C3 python3 rows 24, J-PY 4,
#                             (#15) no-python3 guard 1
# 182+48 = 230 (python3), 225+77 = 302 (jq). The Windows python3 run at 878afc8
# skipped 231 (+1 off the sum); the Linux cloud host skipped 234 and 310, both in band.
# v4.5.0: +17 each -- block B2 needs node (the contract hook's transcript scan) and skips its 17 assertions without it.
# v4.5.0 measured on the Linux cloud host at the release tip: python3 250, jq 325 (a Windows host skips 3-4 fewer in python3; the +/-20 band covers both).
# v4.5.0 after merging feat/sync-feedback (its new test-hooks rows add skips in the restricted configs): remeasured python3 255, jq 335.
# v6.0.0: +33 each -- the v6 rows that need node (enforce-delegation): guards (a) 1 + (b) 1, dispatch (x1) 2 + (s) 2 + (E2) 27.
#   Measured at b17d800 on agent-host-1: python3 274 (v5.2.1: 241), jq 370 (v5.2.1: 337), +33 in both.
#   EXP_PY_SKIP is the measured 274, not 255+33: 255 sat 14 above v5.2.1's 241, which left a Windows host
#   (3-4 fewer python3 skips) about 2 inside the band.
# v7.0.0: measured at 7dc124c on agent-host-1: python3 293, jq 401 (v6.2.0 tree: 276, 378).
#   +17 each, rows that need node: g7 read-size-gate 2, g7 bash-output-guard 2, l7 retro 6,
#   v7 table enforce-agent-contract plugin-coder cases 7.
#   +6 more for jq, rows that need python3: DL15 CRLF python3 arm 2, v5 jev registration 21 -> 25.
# v7.2.0: -16 python3 / -33 jq, C1 emitter rows removed (B-28); to be confirmed by the matrix run.
#   "C1 node parser rows" 25 -> 9 (-16, both configs); "C1 python3 parser rows" 27 -> 10 (-17, jq only).
#   The new C1 whitespace row and the four J-DIFF non-object tool_input rows run in every configuration (no skips).
# v7.3.0: python3 +2, jq +193, the Codex rows; measured at ef193eb on agent-host-1: python3 279, jq 480 with 81 failures.
#   +2 both, rows that need node: enforce-delegation through the launcher 1, retro-brief 1.
#   +110 jq, rows that need python3 with tomllib: codex-setup 88, DL-CX drift probe 15, IU --codex 7.
#   +81 jq, the rows that start the launcher (a python3 program): they failed without python3 and skip now (cx_expect).
# v7.4.0 (B-43): +77 in both, the enforce-agent-contract rows (they need node) grew from 12 to 89: hand-backs and the
# review record. Measured on 2026-12-26 before the constants were raised: 356 and 638.
# v7.5.0 (B-44): +161 in both, rows of the backlog's open-brain mode, which need node: 132 (item check, merge, finish),
# 21 (library), 8 (session line). Measured on 2026-12-26 before the constants were raised: 517 and 800
# (jq had been measured at 639, one over its constant).
# v7.7.0 (B-46): +3 in both, the markers of enforce-agent-contract (it needs node). Derived from the skip call.
# v7.7.0 (B-52, B-53): +10 in both, rows of enforce-agent-contract: the review record 2, the short report 8.
EXP_PY_SKIP=530
EXP_JQ_SKIP=813
BAND=20

matrix_fail=0

note() { printf '%s\n' "$*"; }

# Assertions skipped as declared host facts: SKIP lines ENDING in the fixed
# " [host]" suffix (skip_host in test-hooks.sh). Anchored at the end of the line
# so a label or reason cannot forge it. Prints their sum.
host_skips() { # <suite output file>
  grep '^SKIP  .*assertion(s))  *\[host\]$' "$1" 2>/dev/null \
    | sed -n 's/.*, \([0-9][0-9]*\) assertion(s)) *\[host\]$/\1/p' | awk '{ n += $1 } END { print n + 0 }'
}

# Two-sided self-check of the node band, with fixture lines built by the same
# printf format skip() uses: a tagged skip is tolerated, an untagged one is
# counted, and a label that merely contains "([host] " does not forge the tag.
hs_tmp="$OUTDIR/selfcheck.out"
hs_line() { printf 'SKIP  %-42s (%s, %s assertion(s))%s\n' "$1" "$2" "$3" "$4"; } # label reason n tag
{ hs_line a r 1 ""; hs_line b root 2 " [host]"; hs_line "x ([host] y" r 4 ""; } > "$hs_tmp"
if [ "$(host_skips "$hs_tmp")" = 2 ]; then
  note "host-skip band self-check: tagged tolerated, untagged and forged-label counted"
else
  note "MATRIX FAIL: host-skip band self-check (got $(host_skips "$hs_tmp") tagged, want 2)"
  matrix_fail=1
fi

# EVERY PATH directory that provides <tool>, not just the first (MSYS spelling).
#
# `command -v` alone is not enough and this is measured, not defensive: hiding
# the directory `command -v python3` reports still left `python3` resolvable
# through Windows' App-Installer stub in
# `.../WindowsApps/Microsoft.DesktopAppInstaller_.../python3`. That is the same
# stub this repository already documents as "the name resolves, the program is
# not the one you meant" — and a configuration that still sees the interpreter
# it was told to hide is the exact void measurement this script exists to stop.
dirs_of() { # <tool> -> prints one dir per line
  do_old_ifs=$IFS
  IFS=:
  for entry in $PATH; do
    IFS=$do_old_ifs
    [ -n "$entry" ] || continue
    for ext in "" ".exe" ".EXE" ".cmd" ".bat"; do
      if [ -x "$entry/$1$ext" ] && [ ! -d "$entry/$1$ext" ]; then
        printf '%s\n' "$entry"
        break
      fi
    done
    IFS=:
  done
  IFS=$do_old_ifs
}

# Build a PATH with the given directories removed. Splitting on ':' is correct
# here and only here BECAUSE every entry is MSYS-spelled; this is the exact
# operation that silently did nothing when the entries carried drive letters.
# Directories to drop arrive as ONE newline-separated string, never as separate
# words: `/c/Program Files/nodejs` contains a space, so word-splitting the list
# would drop nothing and the configuration would silently not apply.
path_without() { # <newline-separated dirs> [<newline-separated dirs> ...]
  pw_drop_list=$(printf '%s\n' "$@")
  pw_out=""
  pw_old_ifs=$IFS
  IFS=:
  for entry in $PATH; do
    IFS=$pw_old_ifs
    if [ -n "$entry" ] && printf '%s\n' "$pw_drop_list" | grep -qxF -- "$entry"; then
      IFS=:
      continue
    fi
    if [ -z "$pw_out" ]; then pw_out="$entry"; else pw_out="$pw_out:$entry"; fi
    IFS=:
  done
  IFS=$pw_old_ifs
  printf '%s' "$pw_out"
}

NODE_DIRS=$(dirs_of node)
PY_DIRS=$(dirs_of python3)
JQ_DIRS=$(dirs_of jq)

note "=== interpreters on this host (MSYS spelling — a 'C:\\' here is the bug) ==="
note "  node    -> $(command -v node 2>/dev/null || echo '<absent>')"
note "  python3 -> $(command -v python3 2>/dev/null || echo '<absent>')"
note "  jq      -> $(command -v jq 2>/dev/null || echo '<absent>')"
note "  PATH dirs providing node:    $(printf '%s' "$NODE_DIRS" | tr '\n' ' ')"
note "  PATH dirs providing python3: $(printf '%s' "$PY_DIRS" | tr '\n' ' ')"
note "  PATH dirs providing jq:      $(printf '%s' "$JQ_DIRS" | tr '\n' ' ')"
note ""

# <label> <PATH to run under> <expected-skip> <must-see tool> <must-not-see tools...>
run_config() {
  cfg_label="$1"; cfg_path="$2"; cfg_exp="$3"; cfg_want="$4"; shift 4

  note "=== configuration: $cfg_label ==="
  # SHADOW DIR. When the configuration's own parser lives in a directory that
  # path_without had to drop (Linux: node, python3 and jq are all in /usr/bin,
  # and /bin -> usr/bin), the parser vanishes together with bash, coreutils and
  # git. Rebuild just those tools in a private dir of symlinks: everything the
  # dropped dirs provide EXCEPT the hidden parsers, which keeps the suite
  # runnable and the wanted parser the only one visible. The self-check below
  # then proves the other parsers are still hidden on the final PATH.
  # Only when the wanted parser exists at all: a missing one must reach the
  # "not installed" message below, not a shadow dir built around nothing.
  want_src=$(command -v "$cfg_want" 2>/dev/null || true)
  if [ -n "$cfg_want" ] && [ -n "$want_src" ] && [ -z "$(PATH="$cfg_path" command -v "$cfg_want" 2>/dev/null || true)" ]; then
    shadow="$OUTDIR/shadow-$cfg_label"
    mkdir -p "$shadow"
    ln -sf "$want_src" "$shadow/$cfg_want"
    sh_old_ifs=$IFS
    IFS=:
    for entry in $PATH; do
      IFS=$sh_old_ifs
      if [ -n "$entry" ] && [ -d "$entry" ] && ! printf '%s\n' ":$cfg_path:" | grep -qF -- ":$entry:"; then
        for f in "$entry"/*; do
          [ -x "$f" ] && [ ! -d "$f" ] || continue
          base=${f##*/}
          case " $* " in *" $base "*) continue ;; esac
          [ -e "$shadow/$base" ] || ln -s "$f" "$shadow/$base"
        done
      fi
      IFS=:
    done
    IFS=$sh_old_ifs
    cfg_path="$cfg_path:$shadow"
    note "  shadow PATH dir $shadow provides only $cfg_want among the parsers"
  fi
  # SELF-CHECK FIRST. A configuration that still sees the interpreter it was
  # supposed to hide passes green and proves nothing — that is the exact failure
  # this script was written after.
  for t in "$@"; do
    seen=$(PATH="$cfg_path" command -v "$t" 2>/dev/null || true)
    if [ -n "$seen" ]; then
      note "  MATRIX FAIL: '$t' is still visible at $seen — the restriction did not apply"
      matrix_fail=$((matrix_fail + 1))
      return 0
    fi
    note "  hidden:   $t"
  done
  if [ -n "$cfg_want" ]; then
    wseen=$(PATH="$cfg_path" command -v "$cfg_want" 2>/dev/null || true)
    if [ -z "$wseen" ]; then
      note "  MATRIX FAIL: '$cfg_want' is not installed on this host — cannot run $cfg_label (a skipped configuration proves nothing)"
      note ""
      matrix_fail=$((matrix_fail + 1))
      return 0
    fi
    note "  resolved: $cfg_want -> $wseen"
  fi

  cfg_out="$OUTDIR/$cfg_label.out"
  PATH="$cfg_path" bash "$SUITE" > "$cfg_out" 2>&1
  cfg_rc=$?
  # The summary line, NOT `tail -1`: the suite prints a verdict banner after it.
  cfg_tail=$(grep '^test-hooks\.sh: ' "$cfg_out" | tail -1)
  note "  $cfg_tail"
  note "  $(tail -1 "$cfg_out")"

  cfg_skip=$(printf '%s' "$cfg_tail" | sed -n 's/.*failed, \([0-9]*\) skipped.*/\1/p')
  cfg_failed=$(printf '%s' "$cfg_tail" | sed -n 's/.*passed, \([0-9]*\) failed.*/\1/p')

  if [ "$cfg_rc" -ne 0 ] || [ "${cfg_failed:-1}" != "0" ]; then
    note "  MATRIX FAIL: $cfg_label suite is RED (rc=$cfg_rc)"
    grep '^FAIL' "$cfg_out" | sed 's/^/    /'
    matrix_fail=$((matrix_fail + 1))
  fi

  if [ -z "$cfg_skip" ]; then
    note "  MATRIX FAIL: could not parse a skip count out of the summary line"
    matrix_fail=$((matrix_fail + 1))
    note ""
    return 0
  fi

  # THE ASSERTION THIS SCRIPT EXISTS FOR. A restricted configuration that skips
  # NOTHING ran the real interpreters; it is not an improvement, it is a void
  # measurement. Asserted separately from the band so the message names the
  # actual failure rather than an off-by-N.
  if [ "$cfg_exp" -eq 0 ]; then
    # The unrestricted configuration: 0 is the ONLY correct answer, so it is
    # asserted EXACTLY. A band here would accept 15 skips as "in band (~0)",
    # which is precisely where a silently-skipping new fixture would hide.
    # Skips tagged "[host] " by test-hooks.sh's skip_host are declared host
    # facts (root, fs case/mode, locale, symlink, platform): reported, not
    # counted. Only UNTAGGED skips must be 0.
    cfg_host=$(host_skips "$cfg_out")
    cfg_untagged=$((cfg_skip - cfg_host))
    [ "$cfg_host" -eq 0 ] || note "  info: $cfg_host skipped assertion(s) are declared host facts ([host]), not counted against the band"
    if [ "$cfg_untagged" -ne 0 ]; then
      note "  MATRIX FAIL: $cfg_label skipped $cfg_untagged untagged ($cfg_skip total, $cfg_host [host]), expected exactly 0 — with every"
      note "               parser present nothing may skip but declared host facts; an untagged"
      note "               skip here is a fixture that never runs anywhere."
      matrix_fail=$((matrix_fail + 1))
    else
      note "  untagged skip count 0 — exact, as required with every parser present"
    fi
  elif [ "$cfg_skip" -eq 0 ]; then
    note "  MATRIX FAIL: $cfg_label skipped 0 assertions — a restricted run that"
    note "               skips nothing is proof the restriction did not apply."
    matrix_fail=$((matrix_fail + 1))
  elif [ "$cfg_skip" -lt $((cfg_exp - BAND)) ] || [ "$cfg_skip" -gt $((cfg_exp + BAND)) ]; then
    note "  MATRIX FAIL: $cfg_label skipped $cfg_skip, expected ~$cfg_exp (+/-$BAND)."
    note "               Either the restriction half-applied, or the suite grew and"
    note "               EXP_*_SKIP in this script needs a deliberate update."
    matrix_fail=$((matrix_fail + 1))
  else
    note "  skip count $cfg_skip is in band (~$cfg_exp +/-$BAND)"
  fi
  note ""
}

# WHAT EACH CONFIGURATION HIDES, and why it is not "hide everything else".
# hooks/lib/json.sh picks the first WORKING backend of node -> python3 -> jq, so
# hiding node alone is what forces the python3 backend. jq is left VISIBLE in
# that configuration deliberately: test-hooks.sh builds its own jq-only stub
# PATH internally and needs the real jq to exist to do it, so hiding jq here
# turns the suite red for a harness reason rather than a hook reason (measured:
# `FAIL stub PATH minimum tool set (missing: jq)`). The jq configuration hides
# node AND python3, which is what makes jq the first working backend.
run_config "node"    "$PATH"                                            "$EXP_NODE_SKIP" node
run_config "python3" "$(path_without "$NODE_DIRS")"                     "$EXP_PY_SKIP"   python3 node
# `python` (python-is-python3) is the fallback name run-gate.sh and git-cmd.sh try.
run_config "jq"      "$(path_without "$NODE_DIRS" "$PY_DIRS" "$(dirs_of python)")" "$EXP_JQ_SKIP"   jq      node python3 python

if [ "$matrix_fail" -eq 0 ]; then
  note "PARSER MATRIX PASSED (3 configurations)"
  exit 0
fi
note "PARSER MATRIX FAILED ($matrix_fail problem(s))"
exit 1
