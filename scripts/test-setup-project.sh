#!/usr/bin/env bash
# test-setup-project.sh
#
# Bootstrap fixtures for setup-project.sh / setup-project.ps1.
#
# WHY THIS FILE EXISTS, specifically:
#
# Both scripts render a file TWICE through two different code paths — one for
# `--dry-run` (report only) and one for the real write — and those two paths
# have now diverged twice, one release apart:
#
#   v2.2.0 PR16  `--dry-run` exited before the "Remaining placeholders" report
#                and the real-run version grepped files on disk. Fixed by
#                computing the report over the RENDERED content in memory.
#   v2.2.1 r5    the protected-branches rewrite was added to render_file (the
#                dry-run path) only. The dry run reported `develop`; the real
#                run wrote `main master`. Caught by running both by hand.
#
# The second one is the point: an adjacent comment saying "do not let these
# diverge" did not prevent the recurrence, because nothing executed both paths
# and compared them. That is what this file does. Anything a consumer's
# bootstrap depends on which is computed on BOTH paths belongs here.
#
# Run from repo root: bash scripts/test-setup-project.sh
# Exit 0 = all cases pass. Exit 1 = at least one FAIL.

set -u
pass=0
fail=0
skipped=0

ROOT=$(pwd)
TMPROOT=$(mktemp -d 2>/dev/null || mktemp -d -t setuptest)
trap 'rm -rf "$TMPROOT"' EXIT

expect() { # <label> <want> <got>
  if [ "$2" = "$3" ]; then
    printf 'PASS  %-52s (%s)\n' "$1" "$3"
    pass=$((pass + 1))
  else
    printf 'FAIL  %-52s (want %s, got %s)\n' "$1" "$2" "$3"
    fail=$((fail + 1))
  fi
}

skip() { # <label> <reason> [count]
  skipped=$((skipped + ${3:-1}))
  printf 'SKIP  %-52s (%s, %s assertion(s))\n' "$1" "$2" "${3:-1}"
}

# --- helpers ---------------------------------------------------------------

# The one line the branch-protection hooks read, from a generated project.
protected_line() { # <project dir>
  grep -E '^- \*\*Protected branches\*\*:' "$1/PROJECT_CONTEXT.md" 2>/dev/null | head -1
}

# The line setup-project PRINTS about branch protection, from either mode.
protected_report() { # <output file>
  grep -E '^Branch protection:' "$1" 2>/dev/null | head -1
}

run_sh() { # <target> <branch> <outfile> [--dry-run]
  mkdir -p "$1"
  bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$1" --default-branch "$2" ${4:+"$4"} > "$3" 2>&1
}

echo "=== setup-project.sh: dry run and real run must agree ==="

# The divergence is only VISIBLE when the resolved trunk is not in the static
# default, so `develop` is the load-bearing case; `main` is the control that
# proves the comparison is not vacuous.
for branch in develop main; do
  DRY="$TMPROOT/$branch-dry"
  REAL="$TMPROOT/$branch-real"
  DRYOUT="$TMPROOT/$branch-dry.out"
  REALOUT="$TMPROOT/$branch-real.out"

  run_sh "$DRY"  "$branch" "$DRYOUT" --dry-run
  run_sh "$REAL" "$branch" "$REALOUT"

  dry_report=$(protected_report "$DRYOUT")
  real_report=$(protected_report "$REALOUT")
  real_line=$(protected_line "$REAL")

  # 1. The report a user reads before committing to the run must be the report
  #    they get from the run. This is the assertion that failed in r5.
  expect "[$branch] dry-run report == real-run report" "$dry_report" "$real_report"

  # 2. ... and the report must describe the file that was actually written.
  #    Report equality alone would still pass if BOTH paths were wrong.
  case "$branch" in
    develop) want_line="- **Protected branches**: develop" ;;
    *)       want_line="- **Protected branches**: main master" ;;
  esac
  expect "[$branch] written line matches the report" "$want_line" "$real_line"

  # 3. No placeholder survives on that line — the v2.2.0 fail-open shape.
  case "$real_line" in
    *'{{'*) got_ph=1 ;;
    *)      got_ph=0 ;;
  esac
  expect "[$branch] no placeholder on the protected line" 0 "$got_ph"
done

# A rerun over an existing PROJECT_CONTEXT.md must SAY the file was kept, not
# claim a protection it did not write.
RERUN_OUT="$TMPROOT/develop-rerun.out"
run_sh "$TMPROOT/develop-real" develop "$RERUN_OUT"
expect "rerun reports that the file was not written" 1 \
  "$(grep -c 'was NOT written' "$RERUN_OUT")"

# --- WORKTREE_BASE: a DEFAULT, not a constant (v2.2.6) ---------------------
#
# The field used to default to empty, which left `{{WORKTREE_BASE}}` in the
# rendered PROJECT_CONTEXT.md of every bootstrap that did not pass the flag.
# Two things have to hold and neither is implied by the other: a plain run
# fills the field, and an explicit flag still overrides it.
#
# v4.1.2 (spec §4): the default moved OUTSIDE the repo -- composed as
# <toplevel>/../.worktrees/<project name> -- so the expectation here is
# COMPOSED the same way the bootstrappers compose it, not restated as a
# literal. WTB_PARENT (the fixed piece) is read from setup-project.sh rather
# than restated here — verify-template-consistency.sh check 26b is what pins
# that value across the .ps1 and the six gitignores. This fixture asserts the
# COMPOSITION reaches the file correctly.
WTB_PARENT=$(grep -E '^WORKTREE_BASE_PARENT="' "$ROOT/setup-project.sh" | head -1 | sed 's/^WORKTREE_BASE_PARENT="//; s/".*$//')

worktree_line() { # <project dir>
  grep -E '^- \*\*Worktree [Bb]ase\*\*:' "$1/PROJECT_CONTEXT.md" 2>/dev/null | head -1
}

# The value only -- strips the label and the v4.1.2 "(convention only ...)"
# clause Step 5 appends, so callers compare against a composed path without
# also restating the clause on every row.
worktree_value() { # <project dir>
  worktree_line "$1" | sed -E 's/^- \*\*Worktree [Bb]ase\*\*: //; s/ \(convention only.*\)$//'
}

# Compose the expected default the way BOTH bootstrappers compose it: resolve
# the parent of <target dir>, strip WTB_PARENT's leading `../`, append it +
# <project name>. On this Windows host, normalise through `cygpath -m` (Win32
# namespace, forward slashes) when available -- the same normalisation
# setup-project.sh applies before writing the value, and the shape
# setup-project.ps1's own composition (.NET GetFullPath + `-replace
# '\\','/'`) produces natively -- so a POSIX-only host and a Windows host each
# get an expectation matching what THAT host's bootstrappers actually write.
wtb_expect() { # <target dir> <project name>
  base="$(cd "$1/.." && pwd -P)"
  if command -v cygpath >/dev/null 2>&1; then
    base="$(cygpath -m "$base" 2>/dev/null || printf '%s' "$base")"
  fi
  printf '%s/%s/%s' "$base" "${WTB_PARENT#../}" "$2"
}

if [ -z "$WTB_PARENT" ]; then
  # Refuse rather than compare against an empty string, which every line matches.
  expect "WORKTREE_BASE_PARENT is readable from setup-project.sh" "non-empty" ""
else
  # Fresh dirs: a rerun over an existing PROJECT_CONTEXT.md is not written at
  # all, and the assertion would read a stale file.
  WTBDIR="$TMPROOT/wtb-default"
  mkdir -p "$WTBDIR"
  bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$WTBDIR" > "$TMPROOT/wtb-default.out" 2>&1
  # The default is <toplevel>/../.worktrees/<project>, resolved. The target dir
  # IS the toplevel this bootstrap knows (setup-project.sh does not `git init`
  # it). Compose the expectation the same way the script does, then resolve
  # both sides.
  WTB_EXPECT=$(wtb_expect "$WTBDIR" SetupFixture)
  expect "default bootstrap fills the worktree base (composed, resolved)" \
    "$WTB_EXPECT" "$(worktree_value "$WTBDIR")"
  # Review Focus 5: bootstrap renders the path; it never creates it.
  expect "default bootstrap does not create the worktree dir" "absent" "$([ -e "$WTB_EXPECT" ] && echo present || echo absent)"

  WTBOVR="$TMPROOT/wtb-override"
  mkdir -p "$WTBOVR"
  bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$WTBOVR" --worktree-base "custom/wt" > "$TMPROOT/wtb-override.out" 2>&1
  expect "--worktree-base still overrides the default" \
    "custom/wt" "$(worktree_value "$WTBOVR")"
fi

# --- the autoMode snippet is GENERIC and USER-scoped (v3.0.3, item 23) -----
#
# `autoMode.environment` applies to every project on the machine.
# A snippet naming ONE repository as THE trusted repo makes the classifier read
# every other repo as outside the trust boundary: 58 denials across 11 sessions
# were measured, 50 of them in one consumer whose commands began with a
# `Set-Location` into a path the live environment had declared untrusted.
#
# The wanted line is READ from the reference, never restated here — the whole
# point of the fix is that the snippet cannot drift from
# user-level-reference/settings.json.
AMDIR="$TMPROOT/automode"
mkdir -p "$AMDIR"
bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
  --target-path "$AMDIR" > "$TMPROOT/automode.out" 2>&1

am_want() { # the generic entry, straight out of the reference
  grep -F '**Trusted repos**' "$ROOT/user-level-reference/settings.json" \
    | head -1 | sed 's/^[[:space:]]*"//; s/",*[[:space:]]*$//'
}
AM_WANT=$(am_want)

if [ -z "$AM_WANT" ]; then
  # Refuse rather than compare against an empty string, which every line matches.
  expect "trusted-repos entry is readable from the reference" "non-empty" ""
else
  expect "sh snippet prints the reference's generic entry" 1 \
    "$(grep -cF -- "$AM_WANT" "$TMPROOT/automode.out")"
fi
# The paired negative: the singular, path-naming form must be gone. Without it
# the row above would pass while the defective line was still printed too.
expect "sh snippet names the key's real place, top-level autoMode" "0 1" \
  "$(grep -c 'permissions.autoMode' "$TMPROOT/automode.out") $(grep -c 'in autoMode.environment in' "$TMPROOT/automode.out")"

# v7.7.0: nothing may be half done. Without node the manifest cannot be written; without --target-path in the toolkit
# checkout the target would be the toolkit itself.
SELF_OUT=$(bash "$ROOT/setup-project.sh" --variant general --project-name Self --dry-run 2>&1); SELF_RC=$?
expect "sh: the toolkit itself as target is refused" "1 yes" \
  "$SELF_RC $(printf '%s' "$SELF_OUT" | grep -q -- '--target-path' && echo yes || echo no)"
if [ "$(uname -s)" = Linux ] && [ -x /usr/bin/node ] || ! [ -x /usr/bin/bash ]; then
  NN="$TMPROOT/no-node"; mkdir -p "$NN/bin"; ln -s /usr/bin/* "$NN/bin/" 2>/dev/null; rm -f "$NN/bin/node" "$NN/bin/nodejs"
  NN_OUT=$(PATH="$NN/bin" bash "$ROOT/setup-project.sh" --variant general --project-name NoNode --target-path "$NN/project" 2>&1); NN_RC=$?
  expect "sh: without node: refused before anything is written" "1 yes no" \
    "$NN_RC $(printf '%s' "$NN_OUT" | grep -q 'node is not on PATH' && echo yes || echo no) $([ -e "$NN/project" ] && echo yes || echo no)"
else
  skip "sh: without node: refused before anything is written" "needs Linux tools in /usr/bin" 1
fi
expect "sh snippet names no single repo as THE trusted repo" 0 \
  "$(grep -cF -- '**Trusted repo**:' "$TMPROOT/automode.out")"

# --- v4.0.1 item 5: the two DERIVED placeholders default to `none` ----------
#
# templates/general/PROJECT_CONTEXT.md now ships `- **Gate-checked
# branches**: none` and `- **Post-edit build**: none` as LITERAL text (no
# `{{...}}` token) -- apply_replacements' plain token substitution has
# nothing left to match for these two keys, so add_derived's value only
# reaches the file through set_derived_defaults' own line rewrite. A general
# bootstrap (no override) must still read `none` on both lines -- the
# no-op branch of that rewrite, which also has to leave the line's trailing
# comment intact. A dotnet bootstrap must read the real dotnet build command
# on Post-edit build -- the branch that rewrites the line.
derived_line() { # <project dir> <key>
  grep -E "^- \*\*$2\*\*:" "$1/PROJECT_CONTEXT.md" 2>/dev/null | head -1
}
# Strip a trailing "<!-- ... -->" HTML comment and surrounding space, so the
# assertion checks the VALUE setup wrote, not whether a comment survived.
derived_value_only() { # <line>
  printf '%s' "$1" | sed -E 's/[[:space:]]*<!--.*-->[[:space:]]*$//'
}

GENDIR="$TMPROOT/derived-general"
mkdir -p "$GENDIR"
bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
  --target-path "$GENDIR" > "$TMPROOT/derived-general.out" 2>&1
expect "general bootstrap: Gate-checked branches defaults to none" \
  "- **Gate-checked branches**: none" \
  "$(derived_value_only "$(derived_line "$GENDIR" 'Gate-checked branches')")"
expect "general bootstrap: Post-edit build defaults to none" \
  "- **Post-edit build**: none" \
  "$(derived_value_only "$(derived_line "$GENDIR" 'Post-edit build')")"

# --- v4.0.2 item 4: LOG_PATH defaults to `none` at bootstrap ---------------
#
# Before this item, add_replacement (sh) / `if ($LogPath)` (ps1) ran only
# when the flag was given, so a default bootstrap left the literal
# `{{LOG_PATH}}` token in PROJECT_CONTEXT.md's **Log location** line. This is
# a plain-placeholder default (templates/*/PROJECT_CONTEXT.md ships
# `{{LOG_PATH}}`, not a literal `none`) -- the same shape as WORKTREE_BASE
# above, not the Gate-checked-branches/Post-edit-build "derived, literal-none
# rewrite" mechanism.
expect "general bootstrap: Log location defaults to none" \
  "- **Log location**: none" \
  "$(derived_value_only "$(derived_line "$GENDIR" 'Log location')")"
expect "general bootstrap: no {{LOG_PATH}} placeholder survives" 0 \
  "$(grep -c '{{LOG_PATH}}' "$GENDIR/PROJECT_CONTEXT.md")"

DOTNETDIR="$TMPROOT/derived-dotnet"
mkdir -p "$DOTNETDIR"
bash "$ROOT/setup-project.sh" --variant dotnet --project-name SetupFixture \
  --target-path "$DOTNETDIR" > "$TMPROOT/derived-dotnet.out" 2>&1
DOTNET_POB_WANT=$(grep -E "add_derived '\{\{POST_EDIT_BUILD\}\}'" "$ROOT/setup-project.sh" \
  | head -1 | sed -E "s/^[[:space:]]*add_derived '\{\{POST_EDIT_BUILD\}\}' \"([^\"]*)\"/\1/")
if [ -z "$DOTNET_POB_WANT" ]; then
  expect "dotnet POST_EDIT_BUILD default is readable from setup-project.sh" "non-empty" ""
else
  expect "dotnet bootstrap: Post-edit build gets the real dotnet build command" \
    "- **Post-edit build**: $DOTNET_POB_WANT" \
    "$(derived_value_only "$(derived_line "$DOTNETDIR" 'Post-edit build')")"
fi
# Control: dotnet does NOT derive Gate-checked branches (no variant does at
# bootstrap time) -- still `none`, proving the general-bootstrap PASS above
# is not vacuously true for every variant regardless of override.
expect "dotnet bootstrap: Gate-checked branches still defaults to none" \
  "- **Gate-checked branches**: none" \
  "$(derived_value_only "$(derived_line "$DOTNETDIR" 'Gate-checked branches')")"

# --- v7.0.0: every language variant's default Gate carries the format check ---
# python and java derive theirs (ruff format --check / spotless:check); dotnet and dotnet-maui ship it in the
# template's Gate line; rust-tauri derives `cargo fmt --check` here. Backend-only, like the derived Test.
DGDIR="$TMPROOT/derived-gate"
for dg in dotnet dotnet-maui rust-tauri; do
  mkdir -p "$DGDIR/$dg"
  bash "$ROOT/setup-project.sh" --variant "$dg" --project-name SetupFixture --solution-file Fixture.sln \
    --target-path "$DGDIR/$dg" > "$TMPROOT/derived-gate-$dg.out" 2>&1
done
expect "dotnet bootstrap: the default Gate carries the format check" \
  "- **Gate**: \`dotnet format Fixture.sln --verify-no-changes && dotnet build Fixture.sln && dotnet test\`" \
  "$(derived_value_only "$(derived_line "$DGDIR/dotnet" 'Gate')")"
expect "dotnet-maui bootstrap: the default Gate carries the format check" \
  "- **Gate**: \`dotnet format Fixture.sln --verify-no-changes && dotnet build Fixture.sln && dotnet test\`" \
  "$(derived_value_only "$(derived_line "$DGDIR/dotnet-maui" 'Gate')")"
expect "rust-tauri bootstrap: the default Gate carries the format check" \
  "- **Gate**: cargo fmt --manifest-path src-tauri/Cargo.toml --check && cargo test --manifest-path src-tauri/Cargo.toml" \
  "$(derived_value_only "$(derived_line "$DGDIR/rust-tauri" 'Gate')")"
expect "rust-tauri bootstrap: no {{GATE_COMMAND}} placeholder survives" 0 \
  "$(grep -c '{{GATE_COMMAND}}' "$DGDIR/rust-tauri/PROJECT_CONTEXT.md")"
mkdir -p "$DGDIR/rust-override"
bash "$ROOT/setup-project.sh" --variant rust-tauri --project-name SetupFixture --gate-cmd 'make check' \
  --target-path "$DGDIR/rust-override" > /dev/null 2>&1
expect "rust-tauri bootstrap: --gate-cmd still overrides the derived Gate" \
  "- **Gate**: make check" \
  "$(derived_value_only "$(derived_line "$DGDIR/rust-override" 'Gate')")"

# --- v4.0: the template-sync registration points at the toolkit's OWN exe --
#
# setup asserted the exe exists BEFORE writing the path -- otherwise the
# registration points at nothing, the failure the release sequencing exists
# to prevent, arriving from the other side. This checkout's server/.venv is
# expected to already be installed (bash server/install.sh, run once per
# checkout -- see CLAUDE.md) so these rows do not themselves trigger a pip
# install.
#
# A genuinely missing venv is not this row's failure to report: check 46
# elsewhere in this repo already makes a missing venv a LOUD, named error
# (never a silent skip that reads as a pass) -- so here, rather than a bare
# assertion failure that looks like a template-sync-tools regression, these
# rows (and their PowerShell/installer counterparts below) are skipped with
# the same "run bash server/install.sh" reason, the same shape as the
# existing $WTB_PARENT/$AM_WANT refusals above.
TS_EXE_EXPECTED="$ROOT/server/.venv/Scripts/mcp-template-sync-tools.exe"
[ -x "$TS_EXE_EXPECTED" ] || TS_EXE_EXPECTED="$ROOT/server/.venv/bin/mcp-template-sync-tools"
TS_VENV_REASON="server/.venv absent -- run 'bash server/install.sh' once per checkout"
if [ -x "$TS_EXE_EXPECTED" ]; then
  TS_VENV_PRESENT=1

  # The registration snippet is written in the Win32 namespace with backslashes
  # doubled for JSON (the consumer is a Win32 process reading ~/.claude.json),
  # not in bash's own MSYS view of the path -- so the needle is built the same
  # way before it is searched for in the sh run's captured stdout.
  TS_WIN_EXPECTED="$TS_EXE_EXPECTED"
  command -v cygpath >/dev/null 2>&1 && TS_WIN_EXPECTED="$(cygpath -w "$TS_EXE_EXPECTED")"
  TS_JSON_NEEDLE="${TS_WIN_EXPECTED//\\/\\\\}"

  # Not "the exe exists" (tautological -- it was just proven by the `if`
  # above and could not fail): the OLD writer (pre-Task-7) never printed a
  # template-sync-tools entry at all, so this exact `"command": "...",` line
  # could not have existed to match against it. Anchored on the FULL line,
  # not just a substring, so this is exact equality with the installer's own
  # published path, not merely "the path appears somewhere in the output".
  TS_COMMAND_LINE_EXPECTED="    \"command\": \"$TS_JSON_NEEDLE\","
  expect "sh: template-sync snippet's command field equals the installer's own output" 1 \
    "$(grep -cF -- "$TS_COMMAND_LINE_EXPECTED" "$TMPROOT/automode.out" 2>/dev/null || echo 0)"
  expect "sh: written template-sync command resolves to the toolkit exe" 1 \
    "$(grep -cF -- "$TS_JSON_NEEDLE" "$TMPROOT/automode.out" 2>/dev/null || echo 0)"
else
  TS_VENV_PRESENT=0
  TS_WIN_EXPECTED=""
  TS_JSON_NEEDLE=""
  skip "sh: template-sync snippet's command field equals the installer's own output" "$TS_VENV_REASON" 1
  skip "sh: written template-sync command resolves to the toolkit exe" "$TS_VENV_REASON" 1
fi

# --- v4.0.1 item 22: template_verify runs as setup's own last step ---------
#
# Same $TS_VENV_PRESENT/$TS_VENV_REASON split as above: a registered exe
# means the bootstrap's tail is the verify summary line
# ("N PASS, M FAIL, K SKIP, J INFO"); no exe (a checkout with no server/.venv,
# the same population check 46 already treats as a loud, named absence rather
# than a silent skip) means the row SKIPs in-band, not fails.
if [ "$TS_VENV_PRESENT" -eq 1 ]; then
  expect "sh bootstrap ends with the template_verify summary line" 1 \
    "$(grep -cE '^[0-9]+ PASS, [0-9]+ FAIL, [0-9]+ SKIP, [0-9]+ INFO$' "$TMPROOT/automode.out" 2>/dev/null || echo 0)"
else
  skip "sh bootstrap ends with the template_verify summary line" "$TS_VENV_REASON" 1
fi

# --- the PowerShell half, where it can run ---------------------------------
#
# The two scripts are independent implementations of the same contract, and the
# same two-path shape exists in both — so parity is asserted, not assumed.
PSBIN=""
for c in pwsh powershell; do
  command -v "$c" >/dev/null 2>&1 && { PSBIN=$c; break; }
done
if [ -n "$PSBIN" ] && [ -f "$ROOT/setup-project.ps1" ]; then
  PSDIR="$TMPROOT/ps-develop"
  mkdir -p "$PSDIR"
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$PSDIR" \
    -DefaultBranch develop > "$TMPROOT/ps-develop.out" 2>&1
  PS_DEVELOP_RC=$?
  expect "ps1 writes the same protected line as sh" \
    "- **Protected branches**: develop" "$(protected_line "$PSDIR")"
  # No -WorktreeBase passed: the .ps1 parameter default must reach the file
  # through BOTH `if ($WorktreeBase)` sites, composed the same way the .sh
  # default is (check 26b pins $WorktreeBaseParent against WTB_PARENT). This
  # is the row that actually exercises the Win32-vs-MSYS path-namespace
  # mismatch: wtb_expect's `cygpath -m` normalisation is what makes the two
  # bootstrappers' independently-composed absolute paths comparable at all.
  PS_WTB_EXPECT=$(wtb_expect "$PSDIR" SetupFixture)
  expect "ps1 writes the same worktree base as sh (composed, resolved)" \
    "$PS_WTB_EXPECT" "$(worktree_value "$PSDIR")"
  if [ -n "$AM_WANT" ]; then
    expect "ps1 snippet prints the reference's generic entry" 1 \
      "$(grep -cF -- "$AM_WANT" "$TMPROOT/ps-develop.out")"
  else
    expect "trusted-repos entry is readable from the reference (ps1)" "non-empty" ""
  fi
  expect "ps1 snippet names no single repo as THE trusted repo" 0 \
    "$(grep -cF -- '**Trusted repo**:' "$TMPROOT/ps-develop.out")"
  # v3.1 (open-brain): :861 used to run `git -C $PSScriptRoot rev-parse --short
  # HEAD` unguarded under `$ErrorActionPreference = "Stop"`. On this fixture
  # PowerShell IS present and the toolkit tree DOES carry .git, so :861 never
  # throws here and the exit code was always 0 -- this row is the assertion
  # that was MISSING (only the snippet count was checked), not a row that
  # exercises the defect. See the no-.git arm below for the row that does.
  expect "ps1 exits 0 on the develop fixture" 0 "$PS_DEVELOP_RC"

  # v4.0.2 item 4: same LOG_PATH default, ps1 side (PSDIR carries no
  # -LogPath flag, matching the sh GENDIR fixture above).
  expect "ps1 bootstrap: Log location defaults to none" \
    "- **Log location**: none" \
    "$(derived_value_only "$(derived_line "$PSDIR" 'Log location')")"
  expect "ps1 bootstrap: no {{LOG_PATH}} placeholder survives" 0 \
    "$(grep -c '{{LOG_PATH}}' "$PSDIR/PROJECT_CONTEXT.md")"

  # v4.0: ps1's registration must resolve to the SAME toolkit exe as sh's --
  # same needle, built once above from the sh-side resolution.
  if [ "$TS_VENV_PRESENT" -eq 1 ]; then
    expect "ps1: written template-sync command resolves to the same toolkit exe" 1 \
      "$(grep -cF -- "$TS_JSON_NEEDLE" "$TMPROOT/ps-develop.out" 2>/dev/null || echo 0)"
  else
    skip "ps1: written template-sync command resolves to the same toolkit exe" "$TS_VENV_REASON" 1
  fi

  # --- BOM: PS 5.1's `-Encoding UTF8` writes a byte-order mark on every write.
  # The MCP server tolerates it, but the sync skill's own
  # `json.load(encoding="utf-8")` on the manifest raises
  # `JSONDecodeError: Unexpected UTF-8 BOM`, crashing mid-sync on every
  # ps1-bootstrapped consumer (open-brain, measured 2026-09-05).
  bom_files=$(cd "$PSDIR" && find . -type f -exec sh -c 'head -c3 "$1" | od -An -tx1 | tr -d " \n" | grep -q "^efbbbf" && echo "$1"' _ {} \;)
  expect "ps1 bootstrap writes no UTF-8 BOM" "" "$bom_files"
  expect "ps1 manifest has no BOM" "7b" "$(head -c1 "$PSDIR/.claude/template-manifest.json" | od -An -tx1 | tr -d ' ')"

  # --- v4.0.1 item 12's class (Task 9 pre-review round): ConvertTo-Json
  # (PS 5.1) writes `r`n between lines and no trailing newline at all -- a
  # ps1-bootstrapped manifest carried CRLF internally and ZERO trailing
  # newlines (measured: 136 CR bytes, last byte a bare '}' with no LF at
  # all), which is exactly what template_verify's manifest_bytes line
  # (v4.0.1 item 22) exists to catch, and what item 12 already fixed on the
  # server's own finalize/migrate writers. Byte-level, not text-compared --
  # line endings are exactly what is under test. sh's manifest is the
  # CONTROL: it was already correct, so these rows must PASS on sh whether
  # or not ps1 is fixed, proving the check discriminates rather than always
  # passing.
  ps_manifest_for_bytes="$PSDIR/.claude/template-manifest.json"
  sh_manifest_for_bytes="$TMPROOT/develop-real/.claude/template-manifest.json"
  sh_cr_count=$(tr -dc '\r' < "$sh_manifest_for_bytes" | wc -c | tr -d ' ')
  ps_cr_count=$(tr -dc '\r' < "$ps_manifest_for_bytes" | wc -c | tr -d ' ')
  expect "sh manifest has no CR bytes (control)" 0 "$sh_cr_count"
  expect "ps1 manifest has no CR bytes" 0 "$ps_cr_count"
  sh_last2=$(tail -c2 "$sh_manifest_for_bytes" | od -An -tx1 | tr -d ' \n')
  ps_last2=$(tail -c2 "$ps_manifest_for_bytes" | od -An -tx1 | tr -d ' \n')
  # "7d0a" = '}' + LF: the file ends with exactly one trailing LF, not zero
  # (bare '}', ends in "...7d") and not two ("0a0a").
  expect "sh manifest ends with exactly one trailing LF (control)" "7d0a" "$sh_last2"
  expect "ps1 manifest ends with exactly one trailing LF" "7d0a" "$ps_last2"

  SHDIR="$TMPROOT/develop-real"
  sh_list=$(cd "$SHDIR" && find . -type f | sort)
  ps_list=$(cd "$PSDIR" && find . -type f | sort)
  expect "sh and ps1 bootstraps write the same file set" "$sh_list" "$ps_list"

  # --- v3.1 ownership-cutover: manifest v3 contract ---------------------------
  #
  # Both writers now emit a manifest v3 (ownership per file, sha256 for
  # `template` class, variant/templateRepo/placeholders, v-prefixed
  # template_version) instead of the old flat v2 `files{}`. Node does the
  # parsing/comparison (it is already required by the hooks) so this stays a
  # structural check rather than a brittle text diff — ConvertTo-Json's escaping
  # and PS's key order differ from jq's by design and must not fail the row.
  #
  # Fresh directories, not $SHDIR/$PSDIR: those two are reused/mutated later
  # by the rerun-over-an-existing-project fixture, whose manifest legitimately
  # carries only the one file that fixture actually rewrites.
  SHMDIR="$TMPROOT/manifest-sh"
  PSMDIR="$TMPROOT/manifest-ps"
  mkdir -p "$SHMDIR" "$PSMDIR"
  bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$SHMDIR" --default-branch develop > "$TMPROOT/manifest-sh.out" 2>&1
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$PSMDIR" \
    -DefaultBranch develop > "$TMPROOT/manifest-ps.out" 2>&1
  SH_MANIFEST="$SHMDIR/.claude/template-manifest.json"
  PS_MANIFEST="$PSMDIR/.claude/template-manifest.json"
  MANIFEST_CHECK="$TMPROOT/manifest-check.cjs"
  cat > "$MANIFEST_CHECK" <<'NODE_EOF'
const fs = require("fs");
const path = require("path");
const [, , shPath, psPath, shDir, psDir, wantVersion] = process.argv;
const sh = JSON.parse(fs.readFileSync(shPath, "utf8"));
const ps = JSON.parse(fs.readFileSync(psPath, "utf8"));

function checkShape(m, label) {
  const errs = [];
  if (m.manifest_version !== 4) errs.push(`manifest_version !== 4 (${m.manifest_version})`);
  if (typeof m.variant !== "string" || !m.variant) errs.push("variant missing/not a string");
  if (typeof m.templateRepo !== "string" || !m.templateRepo) errs.push("templateRepo missing/not a string");
  if (typeof m.placeholders !== "object" || m.placeholders === null) errs.push("placeholders missing/not an object");
  // Asserted against VERSION, never against a literal. The previous literal
  // matched the emitter's literal, so both went stale at the v3.1.1 bump and
  // the fixture stayed green while the manifest named a tag that did not match
  // its own template_commit. An assertion that repeats the emitter's constant
  // tests nothing; this one fails if either writer stops tracking VERSION.
  if (m.template_version !== wantVersion) errs.push(`template_version !== "${wantVersion}" (${m.template_version})`);
  // >=4.1.0 (MIN_SERVER_FOR_V4): the v4.1 manifest floor, replacing the old
  // >=0.3.2 v3 region-splice floor now that CLAUDE.md carries no region.
  if (m.requires_server !== ">=4.1.0") errs.push(`requires_server !== ">=4.1.0" (${m.requires_server})`);
  if (!/^[0-9a-f]{40}$/.test(m.template_commit) && m.template_commit !== "unknown") {
    errs.push(`template_commit not a 40-hex sha or "unknown" (${m.template_commit})`);
  }
  // v4 declaration keys (spec sect 5 header) -- literal paths. agent_grants
  // is still written in v5.0 (4.1-4.6 servers require it; v5.0 ignores it).
  if (m.instructions_file !== ".claude/project-instructions.md") {
    errs.push(`instructions_file !== ".claude/project-instructions.md" (${m.instructions_file})`);
  }
  if (m.agent_grants !== ".claude/agent-grants.json") {
    errs.push(`agent_grants !== ".claude/agent-grants.json" (${m.agent_grants})`);
  }
  console.log(`ROW1_${label}: ${errs.length ? "FAIL " + errs.join("; ") : "PASS"}`);
}
checkShape(sh, "SH");
checkShape(ps, "PS");

function checkFiles(m, label) {
  const errs = [];
  for (const [key, entry] of Object.entries(m.files)) {
    if (entry.ownership !== "template" && entry.ownership !== "once") {
      errs.push(`${key}: ownership is "${entry.ownership}"`);
    }
  }
  console.log(`ROW2_${label}: ${errs.length ? "FAIL " + errs.join("; ") : "PASS"}`);
}
checkFiles(sh, "SH");
checkFiles(ps, "PS");

function checkHashes(m, label) {
  const errs = [];
  for (const [key, entry] of Object.entries(m.files)) {
    if (entry.ownership === "template") {
      if (!/^sha256:[0-9a-f]{64}$/.test(entry.hash || "")) errs.push(`${key}: hash malformed (${entry.hash})`);
    } else if (entry.ownership === "once") {
      if (Object.prototype.hasOwnProperty.call(entry, "hash")) errs.push(`${key}: once entry carries a hash key`);
    }
  }
  console.log(`ROW3_${label}: ${errs.length ? "FAIL " + errs.join("; ") : "PASS"}`);
}
checkHashes(sh, "SH");
checkHashes(ps, "PS");

function checkGitignoreKeys(m, label, dir) {
  const errs = [];
  if (!m.files[".gitignore"]) errs.push("no .gitignore entry under the project-path key");
  if (m.files["gitignore"]) errs.push("a bare 'gitignore' key is present (should be renamed to .gitignore)");
  if (m.files["CLAUDE.local.md"]) errs.push("CLAUDE.local.md is present in the manifest (retired v4.0.1, should be absent)");
  // Stronger than a manifest-only check (v4.0.1 item 16): the template no
  // longer ships CLAUDE.local.md at all, so the file must not exist on disk
  // in the bootstrapped project either -- not just be missing/unclassified
  // in the manifest.
  if (fs.existsSync(path.join(dir, "CLAUDE.local.md"))) errs.push("CLAUDE.local.md exists in the bootstrapped dir (retired v4.0.1, should be absent)");
  console.log(`ROW4_${label}: ${errs.length ? "FAIL " + errs.join("; ") : "PASS"}`);
}
checkGitignoreKeys(sh, "SH", shDir);
checkGitignoreKeys(ps, "PS", psDir);

// Row 5: identical after normalising template_commit, templateRepo, and (if
// present) classifier. Key order is deliberately not part of the comparison
// (sortObj below) -- sh and ps1 build their placeholder maps in different
// orders and that is not drift.
//
// templateRepo needs normalising too, beyond what the brief names: on this
// harness `$PSBIN -File "$ROOT/setup-project.ps1"` is MSYS invoking a native
// (non-MSYS) exe, and MSYS silently rewrites a POSIX-looking argument
// (`$ROOT`, e.g. `/g/git/...`) to its Windows spelling (`G:/git/...`) before
// PowerShell ever sees it -- so `$PSScriptRoot` resolves Windows-style while
// bash's own `$SCRIPT_DIR` stays POSIX-style. Both name the identical
// directory; the difference is the launching shell's argv translation, not
// the two writers disagreeing. Row 1 already asserts both are non-empty
// strings, so the field is not going unchecked -- only the exact spelling
// is exempted here.
function sortObj(o) {
  if (Array.isArray(o)) return o.map(sortObj);
  if (o && typeof o === "object") {
    const out = {};
    for (const k of Object.keys(o).sort()) out[k] = sortObj(o[k]);
    return out;
  }
  return o;
}
const shN = JSON.parse(JSON.stringify(sh));
const psN = JSON.parse(JSON.stringify(ps));
shN.template_commit = "NORM";
psN.template_commit = "NORM";
shN.templateRepo = "NORM";
psN.templateRepo = "NORM";
delete shN.classifier;
delete psN.classifier;
const shStr = JSON.stringify(sortObj(shN));
const psStr = JSON.stringify(sortObj(psN));
if (shStr === psStr) {
  console.log("ROW5: PASS");
} else {
  console.log("ROW5: FAIL manifests differ after normalisation");
}

// Row 6: recompute sha256 over the file on disk for one `template` entry and
// compare to the manifest value — catches a hash computed pre-replacement.
const crypto = require("crypto");
const [pickKey] = Object.entries(sh.files).find(([, v]) => v.ownership === "template") || [];
if (!pickKey) {
  console.log("ROW6: FAIL no template entry found to check");
} else {
  const onDisk = fs.readFileSync(path.join(shDir, pickKey));
  const want = "sha256:" + crypto.createHash("sha256").update(onDisk).digest("hex");
  if (want === sh.files[pickKey].hash) {
    console.log(`ROW6: PASS (${pickKey})`);
  } else {
    console.log(`ROW6: FAIL ${pickKey} manifest=${sh.files[pickKey].hash} disk=${want}`);
  }
}
NODE_EOF

  WANT_TEMPLATE_VERSION="v$(head -1 "$ROOT/VERSION" | tr -d '\r\n')"
  MANIFEST_RESULTS="$(node "$MANIFEST_CHECK" "$SH_MANIFEST" "$PS_MANIFEST" "$SHMDIR" "$PSMDIR" "$WANT_TEMPLATE_VERSION" 2>&1)"
  row_result() { echo "$MANIFEST_RESULTS" | grep "^$1:" | head -1; }

  expect "sh manifest: shape/required fields (row 1)" "ROW1_SH: PASS" "$(row_result ROW1_SH)"
  expect "ps1 manifest: shape/required fields (row 1)" "ROW1_PS: PASS" "$(row_result ROW1_PS)"
  expect "sh manifest: every files entry ownership template|once (row 2)" "ROW2_SH: PASS" "$(row_result ROW2_SH)"
  expect "ps1 manifest: every files entry ownership template|once (row 2)" "ROW2_PS: PASS" "$(row_result ROW2_PS)"
  expect "sh manifest: hash shape, once carries no hash key (row 3)" "ROW3_SH: PASS" "$(row_result ROW3_SH)"
  expect "ps1 manifest: hash shape, once carries no hash key (row 3)" "ROW3_PS: PASS" "$(row_result ROW3_PS)"
  expect "sh manifest/disk: .gitignore key, no gitignore key, CLAUDE.local.md absent (row 4)" "ROW4_SH: PASS" "$(row_result ROW4_SH)"
  expect "ps1 manifest/disk: .gitignore key, no gitignore key, CLAUDE.local.md absent (row 4)" "ROW4_PS: PASS" "$(row_result ROW4_PS)"
  expect "sh and ps1 manifests agree after normalisation (row 5)" "ROW5: PASS" "$(row_result ROW5)"
  # row 6's PASS line carries the picked filename; compare on the PASS/FAIL word only.
  row6_word=$(row_result ROW6 | sed -E 's/^ROW6: (PASS|FAIL).*/\1/')
  expect "manifest hash matches sha256 of the file as written (row 6)" "PASS" "$row6_word"

  # --- v4.1 Task 3: CLAUDE.md is template-class (no region); the two seeds are
  # once-class ------------------------------------------------------------
  #
  # Under manifest v3 (and v4) a file absent from `files` is project-owned BY
  # DEFINITION, so rebuilding the manifest from only this run's writes would
  # silently reclassify every file the run did not touch as project-owned,
  # and sync stops updating them for good -- that hazard is exercised here
  # against the seeds instead of the (now retired) region wrap: CLAUDE.md no
  # longer carries a PROJECT-CUSTOM region (spec sect 1-2, rulings R-F/R-H)
  # and must be byte-identical to the variant template after placeholder
  # substitution (templates/general/CLAUDE.md has none today, so this reduces
  # to a direct byte compare), ending in the `@` import line; the once-class
  # seed (`.claude/project-instructions.md`, spec sect 3-4) must exist with
  # its exact seeded bytes. A second, plain rerun over the SAME target must
  # change NONE of the two (CLAUDE.md and that seed): CLAUDE.md is
  # template-class but already matches, and the seed is once-class and never
  # regenerated. v5.0 retired `.claude/agent-grants.json`; the v5 layout rows
  # below assert it is absent.
  RERUN_SH="$TMPROOT/rerun-sh"
  RERUN_PS="$TMPROOT/rerun-ps"
  mkdir -p "$RERUN_SH" "$RERUN_PS"
  bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$RERUN_SH" --default-branch develop > "$TMPROOT/rerun-sh-1.out" 2>&1
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$RERUN_PS" \
    -DefaultBranch develop > "$TMPROOT/rerun-ps-1.out" 2>&1
  cp "$RERUN_SH/.claude/template-manifest.json" "$TMPROOT/rerun-sh-manifest-1.json"
  cp "$RERUN_PS/.claude/template-manifest.json" "$TMPROOT/rerun-ps-manifest-1.json"

  # After the first run: CLAUDE.md matches the shipped template byte-for-byte
  # (no placeholders live in CLAUDE.md today, so a direct cmp is the honest
  # form of "after placeholders"), its last line is the `@` import, and the
  # seed exists with exactly the seeded bytes.
  expect "sh: CLAUDE.md is byte-identical to templates/general/CLAUDE.md" 0 \
    "$(cmp -s "$RERUN_SH/CLAUDE.md" "$ROOT/templates/general/CLAUDE.md"; echo $?)"
  expect "ps1: CLAUDE.md is byte-identical to templates/general/CLAUDE.md" 0 \
    "$(cmp -s "$RERUN_PS/CLAUDE.md" "$ROOT/templates/general/CLAUDE.md"; echo $?)"
  expect "sh: CLAUDE.md's last line is the @ import" "@.claude/project-instructions.md" "$(tail -n 1 "$RERUN_SH/CLAUDE.md")"
  expect "ps1: CLAUDE.md's last line is the @ import" "@.claude/project-instructions.md" "$(tail -n 1 "$RERUN_PS/CLAUDE.md")"
  expect "sh: .claude/project-instructions.md seeded" 0 \
    "$(cmp -s "$RERUN_SH/.claude/project-instructions.md" "$ROOT/templates/general/.claude/project-instructions.md"; echo $?)"
  expect "ps1: .claude/project-instructions.md seeded" 0 \
    "$(cmp -s "$RERUN_PS/.claude/project-instructions.md" "$ROOT/templates/general/.claude/project-instructions.md"; echo $?)"

  # A plain second run, no flags: nothing above may change.
  bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$RERUN_SH" --default-branch develop > "$TMPROOT/rerun-sh-2.out" 2>&1
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$RERUN_PS" \
    -DefaultBranch develop > "$TMPROOT/rerun-ps-2.out" 2>&1
  cp "$RERUN_SH/.claude/template-manifest.json" "$TMPROOT/rerun-sh-manifest-2.json"
  cp "$RERUN_PS/.claude/template-manifest.json" "$TMPROOT/rerun-ps-manifest-2.json"

  RERUN_CHECK="$TMPROOT/rerun-check.cjs"
  cat > "$RERUN_CHECK" <<'NODE_EOF'
const fs = require("fs");
const [, , m1Path, m2Path] = process.argv;
const m1 = JSON.parse(fs.readFileSync(m1Path, "utf8"));
const m2 = JSON.parse(fs.readFileSync(m2Path, "utf8"));
const k1 = Object.keys(m1.files);
const k2 = new Set(Object.keys(m2.files));

// Row 1: the second manifest's keys must be a SUPERSET of the first's --
// nothing this run left untouched may disappear from `files`.
const lost = k1.filter((k) => !k2.has(k));
console.log(`ROW1: ${lost.length ? "FAIL lost keys: " + lost.join(", ") : "PASS"}`);

// Row 2: EVERY entry is byte-identical (same ownership, same hash where a
// hash applies) across the two runs -- a plain rerun changes nothing.
const changed = k1.filter((k) => JSON.stringify(m1.files[k]) !== JSON.stringify(m2.files[k]));
console.log(`ROW2: ${changed.length ? "FAIL changed: " + changed.join(", ") : "PASS"}`);

// Row 3: CLAUDE.md specifically did not change hash (it is template-class,
// with no region to touch -- a hash change here would mean the "plain
// rerun" path silently rewrote a file that should have been skipped).
const c1 = m1.files["CLAUDE.md"];
const c2 = m2.files["CLAUDE.md"];
if (!c1 || !c2) {
  console.log("ROW3: FAIL CLAUDE.md entry missing from one of the manifests");
} else if (c1.hash !== c2.hash) {
  console.log("ROW3: FAIL hash changed across the plain rerun");
} else {
  console.log("ROW3: PASS");
}
NODE_EOF

  RERUN_SH_RESULTS="$(node "$RERUN_CHECK" "$TMPROOT/rerun-sh-manifest-1.json" "$TMPROOT/rerun-sh-manifest-2.json" 2>&1)"
  RERUN_PS_RESULTS="$(node "$RERUN_CHECK" "$TMPROOT/rerun-ps-manifest-1.json" "$TMPROOT/rerun-ps-manifest-2.json" 2>&1)"
  rerun_row() { echo "$1" | grep "^$2:" | head -1; }

  expect "sh rerun: second manifest is a superset of the first (row 1)" "ROW1: PASS" "$(rerun_row "$RERUN_SH_RESULTS" ROW1)"
  expect "sh rerun: every entry is unchanged (row 2)" "ROW2: PASS" "$(rerun_row "$RERUN_SH_RESULTS" ROW2)"
  expect "sh rerun: CLAUDE.md's hash did not change (row 3)" "ROW3: PASS" "$(rerun_row "$RERUN_SH_RESULTS" ROW3)"
  expect "ps1 rerun: second manifest is a superset of the first (row 1)" "ROW1: PASS" "$(rerun_row "$RERUN_PS_RESULTS" ROW1)"
  expect "ps1 rerun: every entry is unchanged (row 2)" "ROW2: PASS" "$(rerun_row "$RERUN_PS_RESULTS" ROW2)"
  expect "ps1 rerun: CLAUDE.md's hash did not change (row 3)" "ROW3: PASS" "$(rerun_row "$RERUN_PS_RESULTS" ROW3)"

  # The seed, specifically, is untouched bytes on disk too (once-class:
  # the manifest rows above prove the metadata; this proves the file itself).
  expect "sh: .claude/project-instructions.md untouched by the rerun" 0 \
    "$(cmp -s "$RERUN_SH/.claude/project-instructions.md" "$ROOT/templates/general/.claude/project-instructions.md"; echo $?)"
  expect "ps1: .claude/project-instructions.md untouched by the rerun" 0 \
    "$(cmp -s "$RERUN_PS/.claude/project-instructions.md" "$ROOT/templates/general/.claude/project-instructions.md"; echo $?)"

  # --- v3.1 Phase 3: .claude/rules/project.md is seeded once, then left alone ---
  #
  # `once` ownership, no hash key at all (it is never rewritten so there is
  # nothing to hash against), and a rerun over the same target must not touch
  # it even where the rerun DOES touch other files (the CLAUDE.md wrap above).
  RULES_SH="$RERUN_SH/.claude/rules/project.md"
  RULES_PS="$RERUN_PS/.claude/rules/project.md"
  expect "sh: .claude/rules/project.md created" 1 "$([ -f "$RULES_SH" ] && echo 1 || echo 0)"
  expect "ps1: .claude/rules/project.md created" 1 "$([ -f "$RULES_PS" ] && echo 1 || echo 0)"
  SH_M2="$TMPROOT/rerun-sh-manifest-2.json"
  PS_M2="$TMPROOT/rerun-ps-manifest-2.json"
  RULES_CHECK="$TMPROOT/rules-check.cjs"
  cat > "$RULES_CHECK" <<'NODE_EOF'
const fs = require("fs");
const m = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
const e = m.files[".claude/rules/project.md"];
if (!e) { console.log("FAIL entry missing"); }
else if (e.ownership !== "once") { console.log(`FAIL ownership is "${e.ownership}"`); }
else if (Object.prototype.hasOwnProperty.call(e, "hash")) { console.log("FAIL once entry carries a hash key"); }
else { console.log("PASS"); }
NODE_EOF
  expect "sh: .claude/rules/project.md is once/no-hash in the manifest" "PASS" "$(node "$RULES_CHECK" "$SH_M2")"
  expect "ps1: .claude/rules/project.md is once/no-hash in the manifest" "PASS" "$(node "$RULES_CHECK" "$PS_M2")"

  # A user edit is the real test of "seed once, then leave alone" -- an
  # unchanged file would pass a naive comparison even if the script silently
  # regenerated it from the template. Edit it, rerun with
  # --wrap-existing-claude-md/-WrapExistingClaudeMd (CLAUDE.md exists, so this
  # run DOES write it -- with identical bytes, since it is template-class and
  # already current -- while the once-class seeds and project.md sit
  # untouched), and the edit must survive verbatim.
  printf '\nMY CUSTOM RULE\n' >> "$RULES_SH"
  printf '\nMY CUSTOM RULE\n' >> "$RULES_PS"
  RULES_SH_BEFORE="$(cat "$RULES_SH")"
  RULES_PS_BEFORE="$(cat "$RULES_PS")"
  bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$RERUN_SH" --default-branch develop --wrap-existing-claude-md \
    > "$TMPROOT/rerun-sh-3.out" 2>&1
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$RERUN_PS" \
    -DefaultBranch develop -WrapExistingClaudeMd > "$TMPROOT/rerun-ps-3.out" 2>&1
  expect "sh: user edit to project.md survives a rerun that touches other files" "$RULES_SH_BEFORE" "$(cat "$RULES_SH")"
  expect "ps1: user edit to project.md survives a rerun that touches other files" "$RULES_PS_BEFORE" "$(cat "$RULES_PS")"

  # --- v4.0: both installers publish the SAME path (ruling R21: gate-time only) ---
  #
  # setup-project.sh and setup-project.ps1 must agree byte-for-byte on what
  # they hand the registration snippet. Ask the installers directly and
  # compare their raw stdout, then tie that value back to the exact string
  # already proven to appear, JSON-escaped, in both writers' output above.
  # This re-invokes both installers (network + a live-venv reinstall, ~22s
  # measured) so it runs ONLY at merge time, never on the per-commit **Test**
  # path -- hooks/run-gate.sh exports RUN_GATE_ACTIVE=1 to its children, the
  # same signal this suite's own recursion guard already keys off of.
  if [ "${RUN_GATE_ACTIVE:-}" != "1" ]; then
    skip "sh and ps1 installers publish the same path" \
      "installer parity rows run at gate time (RUN_GATE_ACTIVE=1)" 1
    skip "installer stdout matches the exe already registered in the snippet" \
      "installer parity rows run at gate time (RUN_GATE_ACTIVE=1)" 1
  else
    # No skip-not-fail inside the gate arm -- a red here is a red. Gate time
    # is expected to already have a working, networked checkout (the venv
    # precondition the rest of this fixture treats as a skip reason above is
    # not honored here: a missing venv or a failed installer both surface as
    # an ordinary assertion mismatch, not a shrug).
    TS_SH_INSTALL_OUT="$(bash "$ROOT/server/install.sh" 2>"$TMPROOT/ts-install-sh.err")"
    TS_PS_INSTALL_OUT="$("$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/server/install.ps1" 2>"$TMPROOT/ts-install-ps.err")"
    expect "sh and ps1 installers publish the same path" "$TS_SH_INSTALL_OUT" "$TS_PS_INSTALL_OUT"
    expect "installer stdout matches the exe already registered in the snippet" \
      "$TS_WIN_EXPECTED" "$TS_SH_INSTALL_OUT"
  fi

  # --- v4.0: hostile-input probe -- an apostrophe in the checkout path (ruling R28, gate-time only) ---
  #
  # Measured defect: an apostrophe in the checkout path defeats MSYS's argv
  # auto-conversion for install.sh's own `"$PY" -m venv "$HERE/.venv"`
  # argument the same way a `[dev]` suffix defeats it for pip's requirement
  # argument -- Windows Python then creates the venv relative to the CURRENT
  # DRIVE instead of under $HERE, returns rc=0, and the next line's
  # Scripts/python.exe check then fails, exit 127. Copies server/ (minus
  # .venv, like the no-.git arm's own copy) into a scratch dir whose path
  # contains a literal apostrophe and runs the REAL installer there -- a
  # fresh venv build + network, so gate-time only, same as the
  # installer-parity rows just above.
  if [ "${RUN_GATE_ACTIVE:-}" != "1" ]; then
    skip "install.sh survives an apostrophe in the checkout path (exit 0)" \
      "hostile-input probe runs at gate time (RUN_GATE_ACTIVE=1)" 1
    skip "install.sh survives an apostrophe in the checkout path (one stdout line)" \
      "hostile-input probe runs at gate time (RUN_GATE_ACTIVE=1)" 1
    skip "install.sh survives an apostrophe in the checkout path (exe resolves from PowerShell)" \
      "hostile-input probe runs at gate time (RUN_GATE_ACTIVE=1)" 1
  else
    APOSSRC="$TMPROOT/o'brien/toolkit"
    mkdir -p "$APOSSRC"
    cp -r "$ROOT/server" "$APOSSRC/server"
    rm -rf "$APOSSRC/server/.venv"
    APOS_OUT="$(bash "$APOSSRC/server/install.sh" 2>"$TMPROOT/apos-install.err")"
    APOS_RC=$?
    expect "install.sh survives an apostrophe in the checkout path (exit 0)" 0 "$APOS_RC"
    APOS_LINES="$(printf '%s\n' "$APOS_OUT" | wc -l | tr -d ' ')"
    expect "install.sh survives an apostrophe in the checkout path (one stdout line)" 1 "$APOS_LINES"
    # Same PowerShell single-quote escaping setup-project.sh uses for its own
    # Test-Path probe: a doubled quote, not a backslash.
    apos_esc="${APOS_OUT//\'/\'\'}"
    apos_probe="$("$PSBIN" -NoProfile -Command "Test-Path -LiteralPath '$apos_esc'" 2>/dev/null | tr -d '\r')"
    expect "install.sh survives an apostrophe in the checkout path (exe resolves from PowerShell)" \
      "True" "$apos_probe"
  fi

  # --- the no-.git arm: the actual regression test for :861 -----------------
  #
  # A toolkit extracted without .git (a ZIP download, not a clone) is the
  # measured trigger: PS 5.1 turns git's stderr for "not a git repository"
  # into a terminating error under `Stop`, and the script exits 1 after most
  # files are already written but before the manifest and the auto-mode
  # snippet -- a bootstrap that LOOKS complete and can never sync.
  #
  # `setup-project.sh`'s own :844 already tolerates this
  # (`2>/dev/null || echo "unknown"`) and is the paired control: same
  # no-.git source tree, same target shape, asserted to exit 0 with a
  # manifest and the same file count as the .ps1 arm.
  NOGITSRC="$TMPROOT/nogit-src"
  mkdir -p "$NOGITSRC"
  # Copy the toolkit tree the two scripts actually ship from (setup-project.sh,
  # setup-project.ps1, templates/, scripts/, user-level-reference/), never the
  # harness's own temp/worktree scaffolding -- and drop `.git` so the fixture
  # models the ZIP-download shape the defect was measured against.
  cp "$ROOT/setup-project.sh" "$ROOT/setup-project.ps1" "$NOGITSRC/"
  cp -r "$ROOT/templates" "$ROOT/scripts" "$ROOT/user-level-reference" "$NOGITSRC/"
  rm -rf "$NOGITSRC/.git"

  NOGITSH="$TMPROOT/nogit-sh"
  NOGITPS="$TMPROOT/nogit-ps"
  mkdir -p "$NOGITSH" "$NOGITPS"
  bash "$NOGITSRC/setup-project.sh" --variant general --project-name SetupFixture \
    --target-path "$NOGITSH" > "$TMPROOT/nogit-sh.out" 2>&1
  NOGIT_SH_RC=$?
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$NOGITSRC/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$NOGITPS" \
    > "$TMPROOT/nogit-ps.out" 2>&1
  NOGIT_PS_RC=$?

  expect "sh control: exits 0 on a no-.git toolkit" 0 "$NOGIT_SH_RC"
  expect "ps1: exits 0 on a no-.git toolkit (was 1)" 0 "$NOGIT_PS_RC"

  NOGIT_SH_MANIFEST="$NOGITSH/.claude/template-manifest.json"
  NOGIT_PS_MANIFEST="$NOGITPS/.claude/template-manifest.json"
  [ -f "$NOGIT_SH_MANIFEST" ] && got_sh_manifest=1 || got_sh_manifest=0
  [ -f "$NOGIT_PS_MANIFEST" ] && got_ps_manifest=1 || got_ps_manifest=0
  expect "sh control: manifest written on a no-.git toolkit" 1 "$got_sh_manifest"
  expect "ps1: manifest written on a no-.git toolkit (was absent)" 1 "$got_ps_manifest"

  NOGIT_SH_COUNT=$(find "$NOGITSH" -type f | wc -l | tr -d ' ')
  NOGIT_PS_COUNT=$(find "$NOGITPS" -type f | wc -l | tr -d ' ')
  expect "ps1 file count matches sh on a no-.git toolkit" "$NOGIT_SH_COUNT" "$NOGIT_PS_COUNT"

  # v4.0: a tree without server/ must WARN and register nothing -- both sides
  # of that claim, unconditionally (no venv needed): the "not registered"
  # warning is present, and the JSON snippet itself never appears (the warning
  # text itself contains the literal substring "template-sync-tools", so the
  # absence check greps for the JSON key shape, not the bare substring).
  # No `|| echo 0` fallback: `grep -c` exits 1 (not 0) when it finds zero
  # matches, even though it still correctly prints "0" -- with the fallback,
  # the zero-matches case runs BOTH grep's own "0" and the `|| echo 0`,
  # producing a bogus two-line "0\n0". The files are already known to exist
  # (written unconditionally above), so no missing-file fallback is needed.
  expect "sh: no-.git toolkit warns template-sync-tools not registered" 1 \
    "$(grep -c "template-sync-tools not registered" "$TMPROOT/nogit-sh.out" 2>/dev/null)"
  expect "ps1: no-.git toolkit warns template-sync-tools not registered" 1 \
    "$(grep -c "template-sync-tools not registered" "$TMPROOT/nogit-ps.out" 2>/dev/null)"
  expect "sh: no-.git toolkit generates no template-sync-tools snippet" 0 \
    "$(grep -c '"template-sync-tools":' "$TMPROOT/nogit-sh.out" 2>/dev/null)"
  expect "ps1: no-.git toolkit generates no template-sync-tools snippet" 0 \
    "$(grep -c '"template-sync-tools":' "$TMPROOT/nogit-ps.out" 2>/dev/null)"

  # template_version when it CANNOT be determined. This source tree carries no
  # VERSION file (the copy above takes the scripts, templates and reference
  # trees, not VERSION), so both writers take the fallback branch -- the branch
  # that shipped a truthy "unknown" string past every previous run because
  # nothing asserted on it. The v3 contract says null here, and the sync server
  # emits null from the same condition, so a consumer testing `is None` must
  # see null from BOTH writers. Asserted as a JSON type, not a string compare:
  # "null" and null are the failure this row exists to tell apart.
  NOGIT_TV_CHECK="$TMPROOT/nogit-tv.js"
  cat > "$NOGIT_TV_CHECK" <<'TV_EOF'
const fs = require("fs");
const [, , shPath, psPath] = process.argv;
for (const [label, p] of [["sh", shPath], ["ps1", psPath]]) {
  let verdict;
  try {
    const v = JSON.parse(fs.readFileSync(p, "utf8")).template_version;
    verdict = v === null ? "null" : `${typeof v}:${JSON.stringify(v)}`;
  } catch (e) {
    verdict = `unreadable:${e.message}`;
  }
  console.log(`${label} ${verdict}`);
}
TV_EOF
  NOGIT_TV_OUT="$(node "$NOGIT_TV_CHECK" "$NOGIT_SH_MANIFEST" "$NOGIT_PS_MANIFEST" 2>&1)"
  expect "sh: template_version is JSON null when VERSION is absent" \
    "null" "$(printf '%s\n' "$NOGIT_TV_OUT" | awk '$1=="sh"{print $2}')"
  expect "ps1: template_version is JSON null when VERSION is absent" \
    "null" "$(printf '%s\n' "$NOGIT_TV_OUT" | awk '$1=="ps1"{print $2}')"
else
  skip "setup-project.ps1 parity" "no PowerShell on this host" 14
  skip "setup-project.ps1 no-.git bootstrap" "no PowerShell on this host" 7
fi

# --- v4.3.2 V1 (bootstrap): setup installs the native pre-push shim -----------
# A git-initialised target gets <common dir>/hooks/pre-push; a target that is
# not a repository yet still bootstraps (exit 0) and prints the Next step line.
PPDIR="$TMPROOT/pp-repo"; mkdir -p "$PPDIR"; git -C "$PPDIR" init -q
GIT_CONFIG_GLOBAL=/dev/null bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
  --target-path "$PPDIR" > "$TMPROOT/pp-repo.out" 2>&1
expect "sh: setup into a repository exits 0"            0 "$?"
expect "sh: the pre-push shim is installed"             1 "$(grep -c 'claude-code-toolkit pre-push shim' "$PPDIR/.git/hooks/pre-push" 2>/dev/null || echo 0)"
PPNO="$TMPROOT/pp-plain"; mkdir -p "$PPNO"
bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
  --target-path "$PPNO" > "$TMPROOT/pp-plain.out" 2>&1
expect "sh: setup into a non-repository still exits 0"  0 "$?"
expect "sh: the Next step line names the installer"     1 "$(grep -c "^Next step: run 'bash hooks/git-pre-push.sh --install'" "$TMPROOT/pp-plain.out")"
if [ -n "$PSBIN" ] && [ -f "$ROOT/setup-project.ps1" ]; then
  PSPP="$TMPROOT/ps-pp-repo"; mkdir -p "$PSPP"; git -C "$PSPP" init -q
  GIT_CONFIG_GLOBAL=/dev/null "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$PSPP" > "$TMPROOT/ps-pp-repo.out" 2>&1
  expect "ps1: the pre-push shim is installed"          1 "$(grep -c 'claude-code-toolkit pre-push shim' "$PSPP/.git/hooks/pre-push" 2>/dev/null || echo 0)"
  PSPN="$TMPROOT/ps-pp-plain"; mkdir -p "$PSPN"
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$PSPN" > "$TMPROOT/ps-pp-plain.out" 2>&1
  expect "ps1: setup into a non-repository still exits 0" 0 "$?"
  expect "ps1: the Next step line names the installer"  1 "$(grep -c "^Next step: run 'bash hooks/git-pre-push.sh --install'" "$TMPROOT/ps-pp-plain.out")"
else
  skip "setup-project.ps1 pre-push install" "no PowerShell on this host" 3
fi

# --- v5.0 (spec §3.3, §3.4): the project ships the plugin layout ------------------
# No agents, only the pre-push hook set under hooks/, the inline plugin-off guard in
# settings.json, and the plugin install lines printed. HOME is a temp dir: nothing here
# may depend on the real one.
V5HOME="$TMPROOT/v5-home"; mkdir -p "$V5HOME"
v5_layout() { # <label prefix> <project dir> <setup output file>
  expect "$1: no .claude/agents/"                        no "$([ -e "$2/.claude/agents" ] && echo yes || echo no)"
  expect "$1: no .claude/agent-grants.json"              no "$([ -e "$2/.claude/agent-grants.json" ] && echo yes || echo no)"
  expect "$1: hooks/ holds exactly the pre-push set" \
    "hooks/git-pre-push.sh hooks/lib/git-cmd.sh hooks/lib/json.sh" \
    "$( (cd "$2" && find hooks -type f | sort | tr '\n' ' ' | sed 's/ $//') )"
  expect "$1: the empty-matcher PreToolUse guard reads cct-\$(id -u)" yes \
    "$(node -e 'const s=require(process.argv[1]);const g=(s.hooks.PreToolUse||[]).filter(g=>!g.matcher);process.stdout.write(g.length===1&&g[0].hooks.length===1&&g[0].hooks[0].command.includes("cct-$(id -u)")?"yes":"no")' "$2/.claude/settings.json" 2>/dev/null || echo no)"
  expect "$1: the guard is the only hook registration"  1 \
    "$(node -e 'const s=require(process.argv[1]);let n=0;for(const e of Object.values(s.hooks||{}))for(const g of e)n+=g.hooks.length;process.stdout.write(String(n))' "$2/.claude/settings.json" 2>/dev/null || echo err)"
  expect "$1: the pre-push shim is installed"           1 "$(grep -c 'claude-code-toolkit pre-push shim' "$2/.git/hooks/pre-push" 2>/dev/null || echo 0)"
  expect "$1: prints the plugin marketplace line"       1 "$(grep -c '/plugin marketplace add dagonet/claude-code-toolkit' "$3")"
  expect "$1: prints the plugin install line"           1 "$(grep -c '/plugin install cct@dagonet' "$3")"
  expect "$1: no longer prints the user-level hook snippet" 0 "$(grep -c 'render-user-hooks' "$3")"
}
V5P="$TMPROOT/v5-layout"; mkdir -p "$V5P"; git -C "$V5P" init -q
HOME="$V5HOME" GIT_CONFIG_GLOBAL=/dev/null bash "$ROOT/setup-project.sh" --variant general --project-name SetupFixture \
  --target-path "$V5P" --default-branch main > "$TMPROOT/v5-layout.out" 2>&1
expect "sh: v5 bootstrap exits 0"                       0 "$?"
v5_layout "sh v5" "$V5P" "$TMPROOT/v5-layout.out"
# Two-sided: with only those three files, git itself refuses a push to main and allows feat/x.
# git-pre-push.sh -> git-cmd.sh -> json.sh must call nothing the project no longer ships.
V5R="$TMPROOT/v5-remote.git"; git init -q --bare "$V5R"
v5git() { HOME="$V5HOME" GIT_CONFIG_GLOBAL=/dev/null git -C "$V5P" -c user.email=t@t.t -c user.name=t -c commit.gpgsign=false "$@"; }
v5git add -A >/dev/null 2>&1; v5git commit -q -m seed >/dev/null 2>&1; v5git remote add origin "$V5R"
v5git push -q origin HEAD:refs/heads/main > "$TMPROOT/v5-push-main.out" 2>&1; V5RC=$?
expect "sh v5: pre-push refuses a push to main"         "refused absent" "$([ "$V5RC" -ne 0 ] && echo refused || echo pushed) $(git -C "$V5R" rev-parse -q --verify refs/heads/main >/dev/null && echo present || echo absent)"
expect "sh v5: ... and says why"                        1 "$(grep -c 'BLOCKED' "$TMPROOT/v5-push-main.out")"
v5git push -q origin HEAD:refs/heads/feat/x > "$TMPROOT/v5-push-feat.out" 2>&1; V5RC=$?
expect "sh v5: pre-push allows a push to feat/x"        "pushed present" "$([ "$V5RC" -eq 0 ] && echo pushed || echo refused) $(git -C "$V5R" rev-parse -q --verify refs/heads/feat/x >/dev/null && echo present || echo absent)"
if [ -n "$PSBIN" ] && [ -f "$ROOT/setup-project.ps1" ]; then
  V5PS="$TMPROOT/v5-layout-ps"; mkdir -p "$V5PS"; git -C "$V5PS" init -q
  HOME="$V5HOME" GIT_CONFIG_GLOBAL=/dev/null "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
    -Variant general -ProjectName SetupFixture -TargetPath "$V5PS" -DefaultBranch main > "$TMPROOT/v5-layout-ps.out" 2>&1
  expect "ps1: v5 bootstrap exits 0"                    0 "$?"
  v5_layout "ps1 v5" "$V5PS" "$TMPROOT/v5-layout-ps.out"
else
  skip "setup-project.ps1 v5 plugin layout" "no PowerShell on this host" 10
fi

# --- v6.1: dotnet-tools / rust-tools are plugins, enabled per clone when installed ---
# A `claude` stub on PATH logs its argv and answers `plugin list`; the real CLI
# is never called. STUB_LIST is the text `plugin list` prints.
STUBDIR="$TMPROOT/claude-stub"; mkdir -p "$STUBDIR"
cat > "$STUBDIR/claude" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$STUB_LOG"
# The pause after each line reproduces the pipefail + `grep -q` SIGPIPE race deterministically.
if [ "${1:-}" = plugin ] && [ "${2:-}" = list ]; then
  while IFS= read -r l; do printf '%s\n' "$l"; sleep 0.2; done <<<"${STUB_LIST:-}"
fi
exit 0
STUB
chmod +x "$STUBDIR/claude"
mcp_fixture() { # <label> <variant> <plugin> <installed:yes|no>
  local t="$TMPROOT/mcp-$1"; mkdir -p "$t"
  : > "$TMPROOT/mcp-$1.log"
  local list=""; [ "$4" = yes ] && list="  > $3@dagonet
    Version: 0.4.0
    Scope: user
    Status: enabled"
  PATH="$STUBDIR:$PATH" STUB_LOG="$TMPROOT/mcp-$1.log" STUB_LIST="$list" \
    bash "$ROOT/setup-project.sh" --variant "$2" --project-name SetupFixture \
    --target-path "$t" --default-branch main > "$TMPROOT/mcp-$1.out" 2>&1
  expect "sh $1: bootstrap exits 0" 0 "$?"
  local tip="Tip: claude plugin install $3@dagonet"
  if [ "$4" = yes ]; then
    expect "sh $1: enable argv logged"       1 "$(grep -c "^plugin enable $3@dagonet --scope local\$" "$TMPROOT/mcp-$1.log")"
    expect "sh $1: no tip when installed"    0 "$(grep -c "$tip" "$TMPROOT/mcp-$1.out")"
  else
    expect "sh $1: tip printed"              1 "$(grep -c "^$tip adds .* tools (needs uv)\.\$" "$TMPROOT/mcp-$1.out")"
    expect "sh $1: no enable call"           0 "$(grep -c '^plugin enable' "$TMPROOT/mcp-$1.log")"
  fi
  expect "sh $1: .mcp.json has no $3 key"    0 "$(cat "$t/.mcp.json" 2>/dev/null | grep -c "\"$3\"")"
}
mcp_fixture dotnet-in   dotnet      dotnet-tools yes
mcp_fixture dotnet-out  dotnet      dotnet-tools no
mcp_fixture maui-in     dotnet-maui dotnet-tools yes
mcp_fixture rust-in     rust-tauri  rust-tools   yes
mcp_fixture rust-out    rust-tauri  rust-tools   no
FLAGT="$TMPROOT/mcp-flag"; mkdir -p "$FLAGT"; : > "$TMPROOT/mcp-flag.log"
PATH="$STUBDIR:$PATH" STUB_LOG="$TMPROOT/mcp-flag.log" bash "$ROOT/setup-project.sh" --variant dotnet --project-name SetupFixture \
  --target-path "$FLAGT" --default-branch main --mcp-dev-servers-path "$TMPROOT/nowhere" > "$TMPROOT/mcp-flag.out" 2>&1
expect "sh: old flag accepted (exit 0)" 0 "$?"
expect "sh: old flag warns" 1 "$(grep -c -F -- '--mcp-dev-servers-path is ignored since v6.1: the .NET and Rust servers are plugins now' "$TMPROOT/mcp-flag.out")"
expect "sh: old flag writes no dotnet-tools entry" 0 "$(cat "$FLAGT/.mcp.json" 2>/dev/null | grep -c '"dotnet-tools"')"
# ps1 twin of the rows above. PowerShell's `Get-Command claude` / `& claude` never run
# the extensionless bash stub, so a claude.ps1 stub in its own dir logs argv (LF, no BOM)
# and answers `plugin list`; the -in rows' enable line proves this stub is the one called.
if [ -n "$PSBIN" ] && [ -f "$ROOT/setup-project.ps1" ]; then
  PSSTUBDIR="$TMPROOT/claude-stub-ps"; mkdir -p "$PSSTUBDIR"
  cat > "$PSSTUBDIR/claude.ps1" <<'STUB'
[IO.File]::AppendAllText($env:STUB_LOG, ($args -join ' ') + "`n")
if ($args.Count -ge 2 -and $args[0] -eq 'plugin' -and $args[1] -eq 'list') { $env:STUB_LIST }
exit 0
STUB
  ps_mcp_fixture() { # <label> <variant> <plugin> <installed:yes|no>
    local t="$TMPROOT/ps-mcp-$1" log="$TMPROOT/ps-mcp-$1.log"; mkdir -p "$t"; : > "$log"
    local list=""; [ "$4" = yes ] && list="  > $3@dagonet
    Version: 0.4.0
    Scope: user
    Status: enabled"
    PATH="$PSSTUBDIR:$PATH" STUB_LOG="$(cygpath -w "$log" 2>/dev/null || printf '%s' "$log")" STUB_LIST="$list" \
      "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" \
      -Variant "$2" -ProjectName SetupFixture -TargetPath "$t" -DefaultBranch main > "$TMPROOT/ps-mcp-$1.out" 2>&1
    expect "ps1 $1: bootstrap exits 0" 0 "$?"
    local tip="Tip: claude plugin install $3@dagonet"
    if [ "$4" = yes ]; then
      expect "ps1 $1: enable argv logged"       1 "$(grep -c "^plugin enable $3@dagonet --scope local\$" "$log")"
      expect "ps1 $1: no tip when installed"    0 "$(grep -c "$tip" "$TMPROOT/ps-mcp-$1.out")"
    else
      expect "ps1 $1: tip printed"              1 "$(grep -c "^$tip adds .* tools (needs uv)\.\$" "$TMPROOT/ps-mcp-$1.out")"
      expect "ps1 $1: no enable call"           0 "$(grep -c '^plugin enable' "$log")"
    fi
    expect "ps1 $1: .mcp.json has no $3 key"    0 "$(cat "$t/.mcp.json" 2>/dev/null | grep -c "\"$3\"")"
  }
  ps_mcp_fixture dotnet-in   dotnet      dotnet-tools yes
  ps_mcp_fixture dotnet-out  dotnet      dotnet-tools no
  ps_mcp_fixture maui-in     dotnet-maui dotnet-tools yes
  ps_mcp_fixture rust-in     rust-tauri  rust-tools   yes
  ps_mcp_fixture rust-out    rust-tauri  rust-tools   no
  # The old flag points at a path that does not exist: Resolve-CallerPath is Join-Path only.
  PSFLAGT="$TMPROOT/ps-mcp-flag"; mkdir -p "$PSFLAGT"; : > "$TMPROOT/ps-mcp-flag.log"
  PATH="$PSSTUBDIR:$PATH" STUB_LOG="$(cygpath -w "$TMPROOT/ps-mcp-flag.log" 2>/dev/null || printf '%s' "$TMPROOT/ps-mcp-flag.log")" \
    "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" -Variant dotnet -ProjectName SetupFixture \
    -TargetPath "$PSFLAGT" -DefaultBranch main -McpDevServersPath "$TMPROOT/nowhere" > "$TMPROOT/ps-mcp-flag.out" 2>&1
  expect "ps1: old flag accepted (exit 0)" 0 "$?"
  expect "ps1: old flag warns" 1 "$(grep -c -F -- '--mcp-dev-servers-path is ignored since v6.1: the .NET and Rust servers are plugins now' "$TMPROOT/ps-mcp-flag.out")"
  expect "ps1: old flag writes no dotnet-tools entry" 0 "$(cat "$PSFLAGT/.mcp.json" 2>/dev/null | grep -c '"dotnet-tools"')"
else
  skip "setup-project.ps1 v6.1 server plugins" "no PowerShell on this host" 23
fi

# --- v7.0.0: the ps1 twin of the default-Gate rows above (every language variant's Gate carries the format check) ---
if [ -n "$PSBIN" ] && [ -f "$ROOT/setup-project.ps1" ]; then
  PSDGDIR="$TMPROOT/ps-derived-gate"
  for dg in dotnet dotnet-maui rust-tauri; do
    mkdir -p "$PSDGDIR/$dg"
    "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" -Variant "$dg" -ProjectName SetupFixture \
      -SolutionFile Fixture.sln -TargetPath "$PSDGDIR/$dg" -DefaultBranch main > "$TMPROOT/ps-derived-gate-$dg.out" 2>&1
  done
  expect "ps1 dotnet bootstrap: the default Gate carries the format check" \
    "- **Gate**: \`dotnet format Fixture.sln --verify-no-changes && dotnet build Fixture.sln && dotnet test\`" \
    "$(derived_value_only "$(derived_line "$PSDGDIR/dotnet" 'Gate')")"
  expect "ps1 dotnet-maui bootstrap: the default Gate carries the format check" \
    "- **Gate**: \`dotnet format Fixture.sln --verify-no-changes && dotnet build Fixture.sln && dotnet test\`" \
    "$(derived_value_only "$(derived_line "$PSDGDIR/dotnet-maui" 'Gate')")"
  expect "ps1 rust-tauri bootstrap: the default Gate carries the format check" \
    "- **Gate**: cargo fmt --manifest-path src-tauri/Cargo.toml --check && cargo test --manifest-path src-tauri/Cargo.toml" \
    "$(derived_value_only "$(derived_line "$PSDGDIR/rust-tauri" 'Gate')")"
  expect "ps1 rust-tauri bootstrap: no {{GATE_COMMAND}} placeholder survives" 0 \
    "$(grep -c '{{GATE_COMMAND}}' "$PSDGDIR/rust-tauri/PROJECT_CONTEXT.md")"
  mkdir -p "$PSDGDIR/rust-override"
  "$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" -Variant rust-tauri -ProjectName SetupFixture \
    -GateCmd 'make check' -TargetPath "$PSDGDIR/rust-override" -DefaultBranch main > /dev/null 2>&1
  expect "ps1 rust-tauri bootstrap: -GateCmd still overrides the derived Gate" \
    "- **Gate**: make check" \
    "$(derived_value_only "$(derived_line "$PSDGDIR/rust-override" 'Gate')")"
else
  skip "setup-project.ps1 default Gate rows" "no PowerShell on this host" 5
fi

# v7.7.0: the same refusal in the PowerShell script; without PowerShell its text is all this host can look at.
if [ -n "$PSBIN" ]; then
  SELF_OUT=$("$PSBIN" -NoProfile -ExecutionPolicy Bypass -File "$ROOT/setup-project.ps1" -Variant general -ProjectName Self -DryRun 2>&1); SELF_RC=$?
  expect "ps1: the toolkit itself as target is refused" "1 yes" \
    "$SELF_RC $(printf '%s' "$SELF_OUT" | grep -q -- '-TargetPath' && echo yes || echo no)"
else
  skip "ps1: the toolkit itself as target is refused" "no PowerShell on this host" 1
fi

echo "----------------------------------------------------------------"
echo "test-setup-project.sh: $pass passed, $fail failed, $skipped skipped ($((pass + fail + skipped)) assertions)"
[ "$fail" -eq 0 ] || exit 1
echo "ALL SETUP FIXTURES PASSED"
exit 0
