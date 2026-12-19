#!/usr/bin/env bash
# enforce-delegation.sh — PreToolUse hook: the PO (main thread) never does
# hands-on work; sub-agents do all coding/building/testing.
#
# Registration (the cct plugin's hooks/hooks.json):
#   Edit|Write|NotebookEdit  — its own entry: deny main-thread edits outside the PO write surface
#   Bash                     — the dispatcher table (hooks/dispatch.sh bash; v6.0): deny main-thread build/test-runner commands
#
# Discriminator: the hook stdin JSON contains `agent_id` ONLY when the call
# originates inside a subagent. agent_id present -> allow (subagents do the
# work). Absent -> main thread -> enforce.
#
# PO write surface (main-thread Edit/Write allowed): docs/plans/,
# PROJECT_STATE.md, PROJECT_CONTEXT.md, .claude/, CLAUDE.md (pre-v4 manifests
# only; under manifest v4 write .claude/project-instructions.md --
# the deny-claude-md-writes hook enforces it), CLAUDE.local.md, AGENT_TEAM.md, and
# any path OUTSIDE the repo root (scratchpad, ~/.claude memory). Everything
# else (source code, tests, docs content) is agent work.
#
# v3.1: a project may extend this list without editing the hook -- the
# PROJECT_CONTEXT.md **PO write surface** key names extra path prefixes,
# space/comma-separated (docs/ tools/). `none` or an absent key adds nothing;
# an unfilled {{...}} placeholder is reported on stderr once and treated as
# none.
#
# Main-thread Bash: build/test runners (npm test, dotnet build, pytest,
# cargo test, playwright, mvn, gradle, go test) and hooks/run-gate.sh or cct-gate are
# denied — the coder runs the gate, the tester verifies, ops handles env
# work. The PO verifies via the <common git dir>/gate/last-pass.<sha>.json
# artifact (v4.0.1, item 17), never by
# running the suite. Evaluated per SEGMENT (split on && || ; & | newline);
# a segment whose first token is `git` or `gh` is EXEMPT — git/GitHub I/O is
# the PO's documented role (AGENT_TEAM.md), so `git add hooks/run-gate.sh`
# and `git commit -m "run pytest first"` pass, while `git add x && bash
# hooks/run-gate.sh` still denies on its second segment.
#
# Known limitations (both deliberate — this hook is fail-OPEN by contract):
#   * the split is quote-blind, so a separator INSIDE a quoted message
#     (`git commit -m "a; pytest -q"`) still splits and the tail is judged on
#     its own. Errs CLOSED, at parity with the pre-v2.1.5 whole-string match.
#     Pinned by a fixture.
#   * only `cd X` and `VAR=value` prefixes are stripped. Command wrappers —
#     `env VAR=x pytest`, `time pytest`, `nice pytest`, `xargs …` — are not,
#     so they pass. Errs OPEN, matching this hook's failure polarity: a
#     determined bypass is not the threat model, an accidental main-thread
#     `pytest` is.
#   * HEREDOC BODIES ARE STRIPPED before the split (v2.3.0), because a body is
#     data with an explicit terminator — `cat > plan.md <<EOF … npm test … EOF`
#     is authoring, not running. Quoted literals are NOT stripped: `bash -c
#     "npm test"` and `echo "npm test"` are the same syntactic shape, and
#     separating them needs a maintained wrapper allowlist whose every gap is a
#     new evasion channel. So `echo "npm test"` stays judged as written.
#
# THIS HOOK DOES NOT SOURCE hooks/lib/git-cmd.sh, AND THAT IS THE DESIGN. The
# three git gates there are fail-CLOSED and scan the whole command string on
# purpose, so `bash -c "git push origin main"` cannot evade them and a false
# positive on `echo "git push origin main"` costs one retry. Opposite polarity,
# opposite trade — do not "unify" the two by giving git-cmd.sh this stripping.
#
# Escape hatch: create `.claude/delegation-off` at the repo root to disable
# (also the fix if a pre-agent_id CLI ever denies subagent calls).
#
# FAILURE POLARITY — deliberately fail-OPEN:
#   * Do NOT wrap this hook with the exit-2-on-127 pattern. A missing script
#     would then block ALL Edit/Write INCLUDING subagents' — total paralysis
#     (same class as the SubagentStop stop-gate rule).
#   * Registration uses a WARN-wrapper instead: on 127 it prints a stderr
#     diagnostic ("delegation enforcement offline — run /cct:sync-template") and
#     exits 0, so absence is visible but never blocking.
#   * Internal parse failures exit 0 (pass-through) — never block a subagent
#     on malformed stdin.

if [ "${1:-}" = "--help" ]; then
  cat <<'EOF'
Usage: registered as a Claude Code PreToolUse hook (settings.json).
  Matcher "Edit|Write|NotebookEdit": denies main-thread edits outside the PO
  write surface (docs/plans/, PROJECT_STATE.md, PROJECT_CONTEXT.md, .claude/,
  CLAUDE.md (pre-v4 manifests only; under manifest v4 write
  .claude/project-instructions.md -- the deny-claude-md-writes hook enforces it),
  CLAUDE.local.md, AGENT_TEAM.md, paths outside the repo, plus any
  prefixes named by PROJECT_CONTEXT.md's **PO write surface** key).
  Matcher "Bash": denies main-thread build/test-runner commands and
  hooks/run-gate.sh or cct-gate.
Subagent calls (stdin contains agent_id) always pass. Disable by creating
.claude/delegation-off at the repo root.
EOF
  exit 0
fi

case ${BASH_SOURCE[0]} in */*) cctg_dir=${BASH_SOURCE[0]%/*} ;; *) cctg_dir=. ;; esac
if [ "${CCTD_MEMO[1]+set}" = set ]; then INPUT=${CCTD_MEMO[1]}; else INPUT=$(cat); fi

# v2.2.0: the classifier below is an embedded node program, so this hook needs
# node specifically. Without it it stays fail-open, but says so once.
jlib="$cctg_dir/lib/json.sh"
if [ -f "$jlib" ]; then
  . "$jlib"
  # v6.0 E2: dispatched (the memo is set), a Bash or PowerShell command with no backslash and none of these ten
  # substrings cannot match any runner pattern below, so the program would only print PASS: skip it. The backslash
  # is there because the program joins backslash-newline first (py\<newline>test); `test` is a substring, not
  # `go test`, because the JS \s is wider than a bash pattern's whitespace. The superset is over the tool names
  # the harness produces ('Bash' / 'PowerShell'); a tool_name such as 'Bash\n' is not produced.
  # Not dispatched: nothing changes.
  if [ "${CCTD_MEMO[1]+set}" = set ] && json_fields "$INPUT" tool_name tool_input.command; then
    case ${JF[0]} in
      Bash|PowerShell)
        case ${JF[1]} in
          *\\*|*npm*|*npx*|*pytest*|*cargo*|*dotnet*|*mvn*|*gradle*|*run-gate*|*cct-gate*|*test*) ;;
          *) exit 0 ;;
        esac ;;
    esac
  fi
  json_require_node enforce-delegation "$(json_session "$INPUT")" || exit 0
fi
command -v node >/dev/null 2>&1 || exit 0

# Codex: an apply_patch call names its files inside the patch text. The paths are
# read by hooks/lib/codex.sh and handed to the program below, which judges each one
# like an Edit path. An unreadable patch stays fail-open (this hook's posture), with a WARN line.
# The substring test keeps Claude payloads off this path entirely.
CCTD_CX_PATHS=""
case $INPUT in
  *apply_patch*)
    if [ -f "$cctg_dir/lib/codex.sh" ]; then
      . "$cctg_dir/lib/codex.sh"
      if json_fields "$INPUT" tool_name agent_id && [ "${JF[0]}" = apply_patch ] && [ -z "${JF[1]}" ] && cx_is_codex "$INPUT"; then
        CCTD_CX_PATHS=$(cx_patch_paths "$INPUT") || {
          echo "WARN: enforce-delegation: cannot read the apply_patch patch -- not checked (fail-open)" >&2
          exit 0
        }
      fi
    fi ;;
esac
export CCTD_CX_PATHS

DECISION=$(node -e '
let raw = "";
process.stdin.on("data", d => raw += d);
process.stdin.on("end", () => {
  let j;
  try { j = JSON.parse(raw); } catch (e) { console.log("PASS"); return; }

  // Subagent calls always pass — agent_id is present only inside subagents.
  if (j.agent_id) { console.log("PASS"); return; }

  const tool = j.tool_name || "";
  const input = j.tool_input || {};
  const cwd = (j.cwd || process.cwd()).replace(/\\/g, "/");

  // v3.1 Task 2.2: the PROJECT_CONTEXT.md **PO write surface** key names
  // extra path prefixes for THIS project. `none` or an absent key -- no
  // extras. An unfilled {{...}} placeholder is reported once on stderr (via
  // the WARN sentinel line below) and treated as none -- fail-open, never a
  // block on a project that has not filled in its template yet.
  const fs = require("fs");
  const path = require("path");
  let extra = [];
  let warn = "";
  try {
    const pc = fs.readFileSync(
      path.join(process.env.CLAUDE_PROJECT_DIR || cwd, "PROJECT_CONTEXT.md"),
      "utf8"
    );
    const m = /^[-*\s]*\*\*PO write surface\*\*:\s*(.*)$/m.exec(pc);
    if (m) {
      const v = m[1].trim();
      if (/\{\{/.test(v)) {
        warn = "WARN\tenforce-delegation: unfilled placeholder in **PO write surface** — treated as none\n";
      } else if (v !== "none" && v !== "") {
        extra = v.replace(/^`|`$/g, "").split(/[\s,]+/).filter(Boolean);
      }
    }
  } catch (e) { /* no PROJECT_CONTEXT.md -- no extras */ }

  if (tool === "Bash" || tool === "PowerShell") {
    // v2.3.0: strip HEREDOC BODIES before anything else looks at the string.
    // A heredoc body is DATA being written to a file, not a command list, and
    // it is the only quoting form with an EXPLICIT TERMINATOR -- so it can be
    // removed without guessing where it ends. Measured: the whole of this
    // false-deny traffic here in the sampled window was authoring a document
    // that happens to CONTAIN "pytest -q" or "npm test" on a line of its own.
    // The opening line is KEPT (the redirection and anything after it on that
    // line are real command text); only the body and its terminator go.
    // Deliberately NOT extended to quoted literals -- see the header: telling
    // bash -c "..." from echo "..." needs a maintained wrapper allowlist, and
    // every wrapper missing from it becomes an evasion channel that is closed
    // today. An UNTERMINATED heredoc matches nothing and is judged as before.
    // (No apostrophes in this block: the program is a single-quoted shell
    // argument. \x27 is the quote character where a regex needs one.)
    // The leading (^|[^<]) is NOT decoration: without it `cat f <<<EOF` matches
    // starting at the SECOND `<`, so a here-STRING reads as a heredoc opener and
    // the real commands after it are swallowed. Caught by the fixture arm that
    // puts a runner after a here-string, not by reading the regex.
    const stripHeredocs = (c) => c.replace(
      /(^|[^<])(<<-?[ \t]*(["\x27]?)([A-Za-z_][A-Za-z0-9_]*)\3[^\n]*\n)[\s\S]*?\n[ \t]*\4[ \t]*(?=\n|$)/g,
      "$1$2");
    // v4.1.2 spec §1: join backslash-newline continuations (odd run only,
    // optional CR) to EMPTY, as the shell does, after heredoc bodies are gone
    // and before the split -- a continued `git add` list put hooks/run-gate.sh
    // at a segment start and was falsely denied (yutraffic, measured).
    // (No apostrophes here: the program is a single-quoted shell argument.)
    const cmd = stripHeredocs(input.command || "").replace(/(^|[^\\])((?:\\\\)*)\\\r?\n/g, "$1$2");

    // v2.1.5: evaluate per SEGMENT, not against the whole command string.
    // A segment whose first token is git or gh is exempt (see header).
    // NOTE: this block is a single-quoted shell string -- no apostrophes.
    const denySegment = (seg) => {
      // strip leading VAR=value assignments, so CI=1 pytest is a pytest segment

      const s = seg.replace(/^\s+/, "").replace(/^(\w+=\S*\s+)+/, "").trim();
      if (!s) return false;
      if (/^(git|gh)\b/.test(s)) return false;
      return (
        /^npm\s+test\b/.test(s) ||
        /^npm\s+run\s+(test|build|e2e|coverage)\b/.test(s) ||
        /^npx\s+(vitest|jest|playwright)\b/.test(s) ||
        /^pytest\b/.test(s) ||
        /^cargo\s+(test|build|run)\b/.test(s) ||
        /^dotnet\s+(build|test|run)\b/.test(s) ||
        /^mvn\s/.test(s) ||
        /^(\.\/)?gradlew?\b/.test(s) ||
        /^go\s+test\b/.test(s) ||
        // v2.2.1: anchored like every sibling above. Unanchored, this matched
        // the STRING "hooks/run-gate.sh" anywhere in the command -- including
        // inside the applied_files JSON that /cct:sync-template step 7 assembles,
        // which necessarily names that very file. The more faithfully the skill
        // was followed, the more certainly the sync command itself was denied.
        // (No apostrophes in this block: the whole program is a single-quoted
        // shell argument, so one would end the string and disable the hook.)
        // This hook is fail-OPEN workflow policy: a false DENY costs real work,
        // so patterns match command position only. The three git gates are
        // fail-CLOSED and deliberately do the opposite -- see hooks/lib/git-cmd.sh.
        // The leading class is PATH characters only, not \S*: with \S* a
        // pretty-printed JSON line whose first token merely ENDS in the path
        // (a quote, a brace, a colon before it) still matched, which is the
        // hole this anchor was closing.
        /^(bash\s+|sh\s+)?[\w./\\-]*hooks\/run-gate\.sh\b/.test(s) ||
        // v5.0: the consumer gate command (bin/cct-gate on PATH), with or
        // without a path prefix, at command position only.
        /^(bash\s+|sh\s+)?([\w.\\-]*\/)*cct-gate(\s|$)/.test(s)
      );
    };

    const deny = cmd
      .split(/&&|\|\||[;&|\n]/)
      .map(seg => seg.replace(/^\s*cd\s+\S+\s*/, ""))
      .some(denySegment);
    console.log(deny ? "DENY_BASH\t" + cwd : "PASS");
    return;
  }

  // Edit | Write | NotebookEdit, and each file of a Codex apply_patch (paths from
  // the shell wrapper, one per line). One decision line per file.
  const decide = (p) => {
  if (!p) { return "PASS"; }
  p = p.replace(/\\/g, "/");

  const allowPatterns = [
    /(^|\/)docs\/plans\//,
    /(^|\/)PROJECT_STATE\.md$/,
    /(^|\/)PROJECT_CONTEXT\.md$/,
    /(^|\/)\.claude\//,
    /(^|\/)CLAUDE\.md$/,
    /(^|\/)CLAUDE\.local\.md$/,
    /(^|\/)AGENT_TEAM\.md$/,
  ];
  if (allowPatterns.some(re => re.test(p))) { return warn + "PASS"; }

  // v3.1 Task 2.2 fix rounds 1-2 (review probes A, B): **PO write surface**
  // extras are anchored to the REPO ROOT, not to any path-segment boundary
  // -- "docs/" means the repo-root docs/ tree, never a nested directory also
  // named docs, and a `..` segment cannot walk back out of it either. `p` is
  // normalized (path.posix semantics: collapses `.`/`..` segments) BEFORE
  // relativizing against CLAUDE_PROJECT_DIR (or cwd if unset); the resulting
  // relative path is normalized again, and if it is `..`, starts with
  // `../`, or is still absolute, extras never match (falls through to the
  // existing CHECK_ROOT path) -- a path outside the repo root, before or
  // after normalization, cannot match an extra. Each extra is matched with
  // `^` against the normalized relative path. A leading `./` is normalized
  // away like any other dot-segment, so "./docs/x.md" resolves to
  // "docs/x.md" and IS allowed. A prefix without a trailing slash is still a
  // plain string prefix -- "tools" also matches "toolsx"; write "tools/" to
  // bind it to a directory. If the key appears more than once in
  // PROJECT_CONTEXT.md, the first occurrence wins (the regex above has no
  // `g` flag).
  p = path.posix.normalize(p);
  let root = (process.env.CLAUDE_PROJECT_DIR || cwd).replace(/\\/g, "/").replace(/\/+$/, "");
  // Codex paths carry a lower-case drive letter (hooks/lib/codex.sh): the root must too.
  if (tool === "apply_patch") root = root.replace(/^[A-Z]:/, (d) => d.toLowerCase());
  let rel = p;
  if (/^(\/|[A-Za-z]:\/)/.test(p)) {
    if (p === root || p.startsWith(root + "/")) {
      rel = p.slice(root.length).replace(/^\//, "");
    } else {
      rel = null; // absolute and outside the repo root -- extras never match
    }
  }
  if (rel !== null) {
    rel = path.posix.normalize(rel);
    if (rel === ".." || rel.startsWith("../") || /^(\/|[A-Za-z]:\/)/.test(rel)) rel = null;
  }
  if (rel !== null && extra.some((prefix) => {
    const esc = prefix.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    return new RegExp("^" + esc).test(rel);
  })) { return warn + "PASS"; }

  // Paths outside the repo root (scratchpad, ~/.claude memory) are PO-legal.
  // Repo root detection happens in the shell wrapper (git); here we only
  // handle the relative-path case: a relative path is inside the repo.
  return warn + "CHECK_ROOT\t" + p + "\t" + cwd;
  };
  const files = tool === "apply_patch"
    ? (process.env.CCTD_CX_PATHS || "").split("\n").filter(Boolean)
    : [input.file_path || input.notebook_path || ""];
  console.log(files.length ? files.map(decide).join("\n") : "PASS");
});
' <<<"$INPUT" 2>/dev/null) || exit 0

# v3.1 Task 2.2: a WARN sentinel line (unfilled **PO write surface**
# placeholder) rides along in $DECISION ahead of the real decision line --
# node -e's own stderr is discarded above, so this is how the diagnostic
# reaches the hook's actual stderr instead.
WARN_LINE=$(printf '%s\n' "$DECISION" | grep '^WARN	' | head -1)
if [ -n "$WARN_LINE" ]; then
  printf '%s\n' "$WARN_LINE" | cut -f2- >&2
  DECISION=$(printf '%s\n' "$DECISION" | grep -v '^WARN	')
fi
# A Codex patch yields one decision line per file; the PASS ones need no further look.
DECISION=$(printf '%s\n' "$DECISION" | grep -v '^PASS$')

case "$DECISION" in
  DENY_BASH*)
    HOOK_CWD=$(printf '%s' "$DECISION" | cut -f2)
    FILE_PATHS=""
    ;;
  CHECK_ROOT*)
    FILE_PATHS=$(printf '%s\n' "$DECISION" | cut -f2)
    HOOK_CWD=$(printf '%s\n' "$DECISION" | head -1 | cut -f3)
    ;;
  *)
    exit 0
    ;;
esac

# Kill-switch at the repo root of the session cwd (gates BOTH deny paths).
REPO_ROOT=$(git -C "$HOOK_CWD" rev-parse --show-toplevel 2>/dev/null | tr '\\' '/')
# Codex paths carry a lower-case drive letter (codex.sh); compare the root the same way.
if [ -n "$CCTD_CX_PATHS" ]; then _cx_lcdrive "$REPO_ROOT"; REPO_ROOT=$_CX_D; fi
if [ -n "$REPO_ROOT" ] && [ -f "$REPO_ROOT/.claude/delegation-off" ]; then
  exit 0
fi

if [ -z "$FILE_PATHS" ]; then
  # Bash deny path
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"DELEGATE: builds/tests run inside agents — cct:coder runs the gate, cct:tester verifies, cct:ops handles env/tool work. The PO verifies via the shared gate artifact (<common git dir>/gate/last-pass.<sha>.json). Escape hatch: create .claude/delegation-off."}}\n'
  exit 0
fi

# Absolute path outside the repo root -> PO-legal (scratchpad, memory). One path
# inside the repo (or relative) is enough to deny; a Codex patch may list several.
FILE_DENIED=0
while IFS= read -r FILE_PATH; do
  case "$FILE_PATH" in
    /*|[A-Za-z]:/*)
      if [ -n "$REPO_ROOT" ]; then
        case "$FILE_PATH" in
          "$REPO_ROOT"/*) FILE_DENIED=1 ;;       # inside repo -> deny
        esac
      else
        FILE_DENIED=1
      fi
      ;;
    *) FILE_DENIED=1 ;;
  esac
done <<< "$FILE_PATHS"
[ "$FILE_DENIED" = 1 ] || exit 0

printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"DELEGATE: PO never edits code. Spawn cct:coder (code and docs), cct:ops (env/files), cct:tester (verification). PO write surface: docs/plans/, PROJECT_STATE.md, PROJECT_CONTEXT.md, .claude/, CLAUDE.md (pre-v4 manifests only; under manifest v4 write .claude/project-instructions.md -- the deny-claude-md-writes hook enforces it), AGENT_TEAM.md. Escape hatch: create .claude/delegation-off."}}\n'
exit 0
