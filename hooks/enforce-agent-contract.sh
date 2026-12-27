#!/usr/bin/env bash
# SubagentStop hook: contract stop-gate for coder/reviewer agents.
# v3.1 (R17): registered with NO settings.json matcher (fires for every
# subagent) -- eligibility, AND its behavior, are derived from the stopping
# agent's own project-level definition: `.claude/agents/<agent_type>.md`
# frontmatter carries a `pipeline:` key with ONE OF TWO VALUES. A settings.json
# matcher used to encode two DIFFERENT sets and this key reproduces both:
#   - pipeline: true    -- PIPELINE echo AND this hook's contract verdict
#                          (coder, code-reviewer, and the five language coders)
#   - pipeline: notify  -- PIPELINE echo ONLY, then exit 0, no verdict
#                          (tester, architect -- architect has no Bash and
#                          cannot always produce a coder report)
# Anything else -- the key absent, an unrecognised value, appearing only in
# the agent file's BODY rather than its frontmatter block, or an agent_type
# containing a path separator or `..` -- is ineligible: no echo, exit 0. A
# consumer's own pipeline agents (e.g. mm-runner, finisher) opt in by adding
# the key to their own agent file; settings.json stays byte-identical
# everywhere.
#
# Blocks (exit 2) a `pipeline: true` agent from ending WITHOUT its required
# deliverable:
#   - coder types:    the SHORT report (v4.5.0): a '- [pass|fail|n/a] <item>' line,
#                     'Commit: <sha>|none', 'Gate: ...', 'Concerns: ...'; the LEGACY
#                     "## Gate Results" + "## Spec Compliance" still passes through v4.x
#   - code-reviewer:  final message must BE the word "clean" (then only a verdict
#                     line and a 'Follow-ups:' block) or contain a severity-tagged
#                     findings list ("**Severity**")
# v7.4.0 (B-43): a reviewer report may state its verdict on one line. 'Approved: <40 hex>'
# writes <gate dir>/review.<change id>, which the merge check looks for; 'Not approved:
# <40 hex>' removes it. Optional and best effort: it never changes who gets prodded.
# The stderr is fed back to the agent, which continues and produces the report.
#
# Loop guard: a marker file bounds enforcement to EXACTLY ONE forced continuation
# per session+agent (Claude's SubagentStop carries no stop_hook_active field — see
# below — so we keep our own state; Codex's carries one (M3), and the marker is
# still what bounds the prods there, keyed by agent_id + rollout file name, as its
# payload has no session_id). The marker is STICKY: once written it is not
# removed by the stop that reads it (only when older than two days, below). Every later stop for that same session+agent
# passes through with a non-blocking CONTRACT-ENFORCER stderr line telling the PO
# to treat the report as incomplete.
#
# v2.2.2: it used to be deleted on BOTH the compliant path and the let-through
# path, which made it bound nothing — the next stop started fresh and prodded
# again, so a coder that kept yielding was prodded on every odd-numbered stop
# forever. Markers have no short json_warn_once-style TTL on purpose: an expiring
# marker re-arms mid-run, which is the same unbounded loop with a slower clock.
# Only two days, longer than any run, keeps the temporary folder from filling up.
#
# SubagentStop terminal detection: investigated in v2.2.2, not available. The
# measured payload (user-level-reference/settings-reference.md, "Measured stdin
# fields") carries agent_id, agent_type, agent_transcript_path and
# last_assistant_message — no stop_hook_active (Claude; Codex's has one, unused)
# and no "this agent will resume"
# flag. A trailing tool_use block is NOT a substitute discriminator: that is the
# same fact this hook already encodes as "empty text => no report". So the hook
# cannot tell a terminal stop from an intermediate yield, and the sticky marker
# is what bounds the cost of not knowing. Do not add a heuristic here.
#
# Deliberately FAIL-OPEN when broken (transcript missing on the Claude path, node
# absent, fields absent, marker dir unwritable): a broken enforcer must never trap
# an agent.
# Do NOT wrap this hook's registration in the exit-127 fail-closed wrapper used
# for PreToolUse guards — a missing enforcer would otherwise block stops forever.

INPUT=$(cat)

# v2.2.0: fields go through hooks/lib/json.sh, but the transcript scan below is
# an embedded node program — so this hook still needs node specifically, and
# says so once (fail-open) when it is missing.
jlib="$(dirname "$0")/lib/json.sh"
[ -f "$jlib" ] || {
  echo "WARN: enforce-agent-contract: hooks/lib/json.sh missing — enforcement inactive" >&2
  exit 0
}
. "$jlib"
json_require_node enforce-agent-contract "$(json_session "$INPUT")" || exit 0

AGENT_TYPE=$(json_get "$INPUT" agent_type)

# Codex (M3): the payload names the agent by its bare file name (`coder`, as
# <codex-home>/agents/<name>.toml) and carries the final answer in
# last_assistant_message; the transcript is Codex's rollout format and is not
# read. A bare name is a plugin agent here: `<lang>-coder` is the language
# plugin's `<lang>-tools:<lang>-coder` (an agent type table row), any other is
# cct:<name>; a name with no file or row has no contract (exit 0), as an unknown
# Claude type does.
CODEX=""
codexlib="$(dirname "$0")/lib/codex.sh"
if [ -f "$codexlib" ]; then
  . "$codexlib"
  if cx_is_codex "$INPUT"; then
    CODEX=1
    case "$AGENT_TYPE" in *:*) ;; *-coder) AGENT_TYPE="${AGENT_TYPE%-coder}-tools:$AGENT_TYPE" ;; *) AGENT_TYPE="cct:$AGENT_TYPE" ;; esac
  fi
fi

# v3.1 (R17): reject any agent_type containing a path separator or `..`
# before building the path so this can never read outside .claude/agents/.
case "$AGENT_TYPE" in
  *"/"*|*"\\"*|*".."*) exit 0 ;;
esac
# v5.0: cct:<name> is a plugin agent, read from the plugin's agents/ (spec §2);
# another plugin's x:y is a toolkit agent only when it is a row of the agent type table (v7.0.0:
# the language plugins' coders, hooks/lib/agent-model.sh), whose pipeline flag comes from that row --
# no sibling plugin's file is read. The verdict below keys on the bare name.
PIPELINE_MODE=""
case "$AGENT_TYPE" in
  cct:*) AGENT_TYPE=${AGENT_TYPE#cct:}
         def="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}/agents/${AGENT_TYPE}.md" ;;
  *:*)   amlib="$(dirname "$0")/lib/agent-model.sh"
         [ -f "$amlib" ] || { echo "WARN: enforce-agent-contract: hooks/lib/agent-model.sh missing — plugin coders unenforced" >&2; exit 0; }
         . "$amlib"
         am_table "$AGENT_TYPE" || exit 0
         PIPELINE_MODE=$AM_T_PIPE; def="" ;;
  *)     def="${CLAUDE_PROJECT_DIR:-.}/.claude/agents/${AGENT_TYPE}.md" ;;
esac
if [ -n "$PIPELINE_MODE" ]; then
  :   # a table row: the flag is already set
elif [ -f "$def" ]; then
  # Confine the match to the frontmatter block (between the first two `---`
  # lines) so a `pipeline:` line appearing only in the agent's body text does
  # not make it eligible.
  frontmatter=$(awk '/^---$/{n++; next} n==1' "$def")
  PIPELINE_MODE=""
  printf '%s\n' "$frontmatter" | grep -qE '^pipeline:[[:space:]]*true[[:space:]]*$'   && PIPELINE_MODE="true"
  printf '%s\n' "$frontmatter" | grep -qE '^pipeline:[[:space:]]*notify[[:space:]]*$' && PIPELINE_MODE="notify"
  [ -n "$PIPELINE_MODE" ] || exit 0
else
  exit 0
fi
echo 'PIPELINE: Agent finished. Review workstream status and advance if ready.'
[ "$PIPELINE_MODE" = "true" ] || exit 0

# v2.2.2: the measured SubagentStop payload lists agent_transcript_path -- this
# subagent's own JSONL, not the session's -- and the retro-ledger hook, the other
# consumer of this event, reads it. This hook read transcript_path. Prefer the
# documented field; keep transcript_path as a fallback for a payload lacking it.
TRANSCRIPT=$(json_get "$INPUT" agent_transcript_path)
[ -n "$TRANSCRIPT" ] || TRANSCRIPT=$(json_get "$INPUT" transcript_path)
AGENT_ID=$(json_get "$INPUT" agent_id)
SESSION_ID=$(json_get "$INPUT" session_id)

# Fail-open: not enough information to enforce.
if [ -z "$AGENT_TYPE" ]; then
  exit 0
fi
if [ -z "$CODEX" ] && { [ -z "$TRANSCRIPT" ] || [ ! -f "$TRANSCRIPT" ]; }; then
  exit 0
fi

# Last assistant entry's text blocks (empty when the final entry is tool_use-only —
# that counts as non-compliant: the agent ended without a report).
if [ -n "$CODEX" ]; then
  # An absent key is not enough information (fail-open); null or "" is no report.
  printf '%s' "$INPUT" | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{let o;try{o=JSON.parse(d)}catch(e){process.exit(1)}process.exit(o&&typeof o==="object"&&Object.prototype.hasOwnProperty.call(o,"last_assistant_message")?0:1)})' 2>/dev/null || exit 0
  LAST_TEXT=$(json_get "$INPUT" last_assistant_message)
else
LAST_TEXT=$(tail -c 300000 "$TRANSCRIPT" | node -e '
let d="";
process.stdin.on("data",c=>d+=c);
process.stdin.on("end",()=>{
  const lines=d.split("\n").filter(Boolean);
  let txt="", handed=false;
  for (const l of lines){
    let j; try { j=JSON.parse(l); } catch(e) { continue; } // first line may be cut by tail
    if (!j || !j.message) continue;
    // A SubagentHandback message is the report, and text after it ("Report sent.") is ignored until a new prompt.
    if (j.type==="user"){
      const u=j.message.content;
      if (!(Array.isArray(u) && u.some(b=>b&&b.type==="tool_result"))) handed=false;
      continue;
    }
    if (j.type!=="assistant") continue;
    // v2.2.2: message.content is an ARRAY only for turns that mix text with
    // tool calls. A plain text-only assistant turn -- which is exactly what a
    // compliant final report is -- serializes content as a STRING. Reading
    // only the array shape skipped every compliant report and left txt holding
    // an earlier, non-compliant, mid-run turn, so the agent could never satisfy
    // the contract. Both shapes now, string first.
    const c=j.message.content;
    const hand=Array.isArray(c) && c.filter(b=>b&&b.type==="tool_use"&&b.name==="SubagentHandback").pop();
    if (hand) { const m=hand.input&&hand.input.message; txt=typeof m==="string"?m:""; handed=true; }
    else if (handed) continue;
    else if (typeof c==="string") txt=c;
    else if (Array.isArray(c)) txt=c.filter(b=>b&&b.type==="text").map(b=>b.text||"").join("\n");
  }
  process.stdout.write(txt);
});' 2>/dev/null)
fi

# The reviewer states its verdict; it is never read out of the prose. A verdict line starts, after blanks, list
# markers, `#`, `*` and backticks, with `Approved:` or `Not approved:` (a rejection in any letter case).
VERDICT_RE='^([-+*#`[:space:]]|[0-9]+[.)])*([Nn][Oo][Tt] [Aa][Pp][Pp][Rr][Oo][Vv][Ee][Dd]|Approved)[*`]*:'

# review_record <1 when the contract holds>. A subshell: the libraries it sources cannot touch the hook. Exactly one
# verdict line with one full id counts, anything else changes nothing. A rejection counts in a report that breaks the
# contract too: a stale approval must not outlive it. Known limit: an older report quoted as plain lines is read as
# this report's own verdict.
review_record() (
  line=$(printf '%s\n' "$LAST_TEXT" | tr -d '\r' | grep -E "$VERDICT_RE")
  full="$VERDICT_RE"'[*`[:space:]]*([0-9a-f]{40})[*`[:space:]]*$'
  [[ $line =~ $full ]] || exit 0   # none, several or malformed: the pattern spans the whole text
  verdict=${BASH_REMATCH[2]} sha=${BASH_REMATCH[3]}
  [ "$verdict" = Approved ] || verdict="Not approved"
  # an approval with a critical or warning finding contradicts itself: a rejection
  printf '%s\n' "$LAST_TEXT" | grep -qiE '\*\*severity[^a-z0-9]*(critical|warning)' && verdict="Not approved"
  [ "$1" = 1 ] || [ "$verdict" = "Not approved" ] || exit 0
  lib="$(dirname "$0")/lib"
  [ -f "$lib/git-cmd.sh" ] && [ -f "$lib/merge-consent.sh" ] || exit 0
  . "$lib/git-cmd.sh"
  . "$lib/merge-consent.sh"
  # the change comes from the commit id, not HEAD: cwd may be another worktree of the repository
  cwd=$(json_get "$INPUT" cwd)
  [ -n "$cwd" ] || exit 0
  git -C "$cwd" rev-parse --verify -q "$sha^{commit}" || exit 0
  base=$(mc_base "$cwd") && [ -n "$base" ] || exit 0
  id=$(mc_change_id "$cwd" "origin/$base" "$sha") && [ -n "$id" ] || exit 0
  gate=$(gc_gate_dir "$cwd") && [ -n "$gate" ] || exit 0
  if [ "$verdict" = Approved ]; then
    mkdir -p "$gate" && printf '%s %s\n' "$sha" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$gate/review.$id"
  else
    rm -f "$gate/review.$id"
  fi
)

# Verdict per agent type.
ok=0
missing=""
case "$AGENT_TYPE" in
  code-reviewer)
    trimmed=$(printf '%s' "$LAST_TEXT" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    # v6.3: the first non-blank line is `clean`; after it only one optional `Follow-ups:` block of `- ` items
    # (at least one). v7.4.0: verdict lines are left out first, well-formed or not (review_record judges them).
    fu_clean=$(printf '%s\n' "$LAST_TEXT" | tr -d '\r' | grep -vE "$VERDICT_RE" | awk '
      { l = $0; gsub(/^[ \t]+|[ \t]+$/, "", l) }
      l == "" { next }
      n == 0 { if (l != "clean") bad = 1; n = 1; next }
      l == "Follow-ups:" && !fu { fu = 1; next }
      { if (!fu || substr(l, 1, 2) != "- ") bad = 1; items++ }
      END { print (!bad && n == 1 && (!fu || items > 0)) ? "yes" : "no" }')
    if [ "$trimmed" = "clean" ] || [ "$fu_clean" = yes ] || printf '%s' "$LAST_TEXT" | grep -q '\*\*Severity\*\*'; then
      ok=1
    else
      missing="a severity-tagged findings list (each finding with **Severity** and file:line) or the single word 'clean'"
    fi
    ;;
  *)
    # v4.5 B2: the SHORT form -- four line kinds, case-insensitive, with list
    # markers, **bold** keys and backticks tolerated (the gate-field-grep
    # lesson). The LEGACY form -- both section headings -- still passes without
    # a prod through v4.x: consumer-owned pipeline agents (mm-runner) report in
    # it and are never synced. LEGACY acceptance ends at v5.0.
    gaps=""
    b2_has() { printf '%s\n' "$LAST_TEXT" | grep -qiE "$1"; }
    b2_key='^[[:space:]]*([-*][[:space:]]+)?(\*\*)?'
    b2_has '^[[:space:]]*[-*][[:space:]]+\[(pass|fail|n/a)\][[:space:]]+[^[:space:]]' \
      || gaps="a '- [pass|fail|n/a] <n>. <item>' line"
    b2_has "${b2_key}Commit(\*\*)?:(\*\*)?[[:space:]]*(\`?[0-9a-f]{7,40}\`?|none)" \
      || gaps="${gaps:+$gaps, }a 'Commit: <sha>|none' line"
    b2_has "${b2_key}Gate(\*\*)?:(\*\*)?[[:space:]]*[^[:space:]]" \
      || gaps="${gaps:+$gaps, }a 'Gate:' line"
    # v7.7.0 (B-53): the concerns stand behind the word or below it, one line each. Below it, a line of marks only is
    # skipped, and another field or a checklist line is no concern.
    printf '%s\n' "$LAST_TEXT" | tr -d '\r' | awk '
        { l = tolower($0); gsub(/[*`]/, "", l); sub(/^[ \t]*(-[ \t]+)?/, "", l) }
        l ~ /^concerns:/ { open = (l ~ /^concerns:[ \t]*$/); if (!open) found = 1; next }
        open && l ~ /[^- \t]/ { if (l !~ /^((commit|gate|pr):|\[(pass|fail|n\/a)\])/) found = 1; open = 0 }
        END { exit !found }' \
      || gaps="${gaps:+$gaps, }a 'Concerns:' line"
    if [ -z "$gaps" ]; then
      ok=1
    elif printf '%s' "$LAST_TEXT" | grep -q '## Gate Results' \
         && printf '%s' "$LAST_TEXT" | grep -q '## Spec Compliance'; then
      ok=1
    else
      missing="$gaps"
    fi
    ;;
esac

TMPBASE="${TMPDIR:-${TMP:-${TEMP:-/tmp}}}"
MARKER="$TMPBASE/.contract-prod-${SESSION_ID}-${AGENT_ID}"
[ -z "$CODEX" ] || MARKER="$MARKER-${TRANSCRIPT##*[/\\]}"  # Codex: no session_id; the rollout file names the session

[ "$AGENT_TYPE" != "code-reviewer" ] || review_record "$ok" >/dev/null 2>&1
[ "$ok" != "1" ] || exit 0

# Already prodded once this session for this agent: let every later stop through,
# but signal the PO. The marker is NOT removed here -- see the loop-guard note.
if [ -f "$MARKER" ]; then
  echo "CONTRACT-ENFORCER: $AGENT_TYPE/$AGENT_ID ended without $missing after one prod — treat the report as incomplete and re-dispatch per the stall runbook." >&2
  exit 0
fi

# First non-compliant stop: record the prod, block the stop, tell the agent exactly what to do.
if ! touch "$MARKER" 2>/dev/null; then
  # Cannot persist the loop guard — fail open rather than risk an unbounded block loop.
  echo "CONTRACT-ENFORCER: marker dir unwritable ($TMPBASE); letting $AGENT_TYPE/$AGENT_ID stop unenforced." >&2
  exit 0
fi
# v7.7.0: the markers do not pile up. Only this hook's own files, older than two days; no agent runs that long.
find "$TMPBASE/." -name . -o -type d -prune -o -type f -name '.contract-prod-*' -mmin +2880 -exec rm -f {} + 2>/dev/null

if [ "$AGENT_TYPE" = "code-reviewer" ]; then
  echo "CONTRACT VIOLATION: your final message must be either a severity-tagged findings list (each finding: **Severity**: critical|warning|suggestion + file:line locator) or the single word: clean. Either may state the verdict on one line: Approved: <40 hex> or Not approved: <40 hex>. Post your review result now — do not end without it." >&2
else
  echo "CONTRACT VIOLATION: your final report is missing $missing. End with the short report: one '- [pass|fail|n/a] <n>. <item>' line per brief item, then 'Commit: <sha>|none — <why>', 'Gate: <GATE PASS line>|none — <why>', 'Concerns: none|<lines>'. Do not paste test or gate output and do not re-run the gate to report." >&2
fi
exit 2
