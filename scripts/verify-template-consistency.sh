#!/usr/bin/env bash
# verify-template-consistency.sh
#
# Cross-variant verification suite for the wire-superpowers-skills change set.
# Runs greps from docs/plans/2026-04-12-wire-superpowers-skills.md §Verification
# plus drift checks added by the 2026-04-15 revival plan.
#
# Exit 0 = all checks pass. Exit 1 = at least one check failed.
# Run from repo root: bash scripts/verify-template-consistency.sh

set -u
fail=0
skip_count=0
note() { printf "  %s\n" "$*"; }
ok() { printf "PASS  %s\n" "$*"; }
ko() { printf "FAIL  %s\n" "$*"; fail=1; }
skip() { printf "SKIP  %s\n" "$*"; skip_count=$((skip_count + 1)); }

VARIANTS="general dotnet dotnet-maui rust-tauri java python"

# ---------------------------------------------------------------------------
# 1. (removed in v2.1 PR7) The "# Plan Challenge Protocol heading is gone from
#    CLAUDE.md" assertion is strictly subsumed by check 6, which now asserts the
#    absence of the whole plan-gate vocabulary in CLAUDE.md and AGENT_TEAM.md.
# ---------------------------------------------------------------------------
# 2. Skill references present in every variant CLAUDE.md and AGENT_TEAM.md
# ---------------------------------------------------------------------------
for v in $VARIANTS; do
  if grep -q "superpowers:" "templates/$v/CLAUDE.md"; then
    ok "templates/$v/CLAUDE.md: contains superpowers references"
  else
    ko "templates/$v/CLAUDE.md: missing superpowers references"
  fi
  if grep -q "superpowers:" "templates/$v/AGENT_TEAM.md"; then
    ok "templates/$v/AGENT_TEAM.md: contains superpowers references"
  else
    ko "templates/$v/AGENT_TEAM.md: missing superpowers references"
  fi
done
if grep -q "superpowers:" user-level-reference/CLAUDE.md; then
  ok "user-level-reference/CLAUDE.md: contains superpowers references"
else
  ko "user-level-reference/CLAUDE.md: missing superpowers references"
fi

# ---------------------------------------------------------------------------
# 3. New Superpowers-skills header present in every CLAUDE.md
# ---------------------------------------------------------------------------
for v in $VARIANTS; do
  if grep -q "^## Superpowers Skills — MUST Invoke Before Responding$" "templates/$v/CLAUDE.md"; then
    ok "templates/$v/CLAUDE.md: Superpowers-skills header present"
  else
    ko "templates/$v/CLAUDE.md: Superpowers-skills header missing"
  fi
done
if grep -q "^## Superpowers Skills — MUST Invoke Before Responding$" user-level-reference/CLAUDE.md; then
  ok "user-level-reference/CLAUDE.md: Superpowers-skills header present"
else
  ko "user-level-reference/CLAUDE.md: Superpowers-skills header missing"
fi

# ---------------------------------------------------------------------------
# 6. The plan gate is gone (v2.1 PR7). Boris Cherny, Jun 2026: "I don't use plan
#    mode anymore … it just doesn't need it." Plans are optional artifacts now
#    and every spawn carries its brief instead, so no workflow doc may
#    reintroduce the mandate or name the deleted hook. One alternation per file
#    so a partial revival fails on the file it lives in.
#    v6.3: the plan CHALLENGE is a T3/T4 step again -- not a gate: no hook parses it,
#    and the deleted literals above stay banned. It lives in two places of
#    AGENT_TEAM.md (the Workflow sentence and the Definition-of-Done row `Plan
#    challenged`); both are asserted below, so neither can be dropped silently.
# ---------------------------------------------------------------------------
GATE_LITERALS='Plan Challenge Protocol|EnterPlanMode|Challenge 1|Challenge 2|tier-before-coder'
for v in $VARIANTS; do
  for f in "templates/$v/AGENT_TEAM.md" "templates/$v/CLAUDE.md"; do
    # An absence grep passes vacuously on a missing file — guard first.
    [ -f "$f" ] || { ko "$f: missing"; continue; }
    if grep -qE "$GATE_LITERALS" "$f"; then
      ko "$f: plan-gate mandate is back — $(grep -oE "$GATE_LITERALS" "$f" | sort -u | tr '\n' ' ')"
    else
      ok "$f: carries no plan-gate mandate"
    fi
  done
  f="templates/$v/AGENT_TEAM.md"
  if [ -f "$f" ] && grep -qxF '| Plan challenged | — | — | Yes | Yes |' "$f" \
     && grep -qF 'T3 and T4: the plan is challenged (`challenge` skill) before coding starts' "$f"; then
    ok "$f: the plan challenge is a T3/T4 step (sentence + checkpoint row)"
  else
    ko "$f: the T3/T4 plan-challenge sentence or the 'Plan challenged' checkpoint row is missing"
  fi
done

# ---------------------------------------------------------------------------
# 7. R4 byte-identity: all 6 AGENT_TEAM.md files identical
# ---------------------------------------------------------------------------
agent_team_hashes=$(md5sum templates/*/AGENT_TEAM.md | awk '{print $1}' | sort -u | wc -l)
if [ "$agent_team_hashes" = "1" ]; then
  ok "AGENT_TEAM.md byte-identical across all 6 variants"
else
  ko "AGENT_TEAM.md drift detected — variants are NOT byte-identical"
  md5sum templates/*/AGENT_TEAM.md
fi

# ---------------------------------------------------------------------------
# 11. Gate + contract lock-in (PR #38 / session-mining round 2)
# ---------------------------------------------------------------------------
#     v5.0: the registrations moved from every variant settings.json into the plugin's
#     hooks/hooks.json (the templates register only the plugin-off guard).
#     v6.0: the Bash and PowerShell guards run inside one dispatcher (hooks/dispatch.sh <table>), whose
#     tables are the `cctd_tab='...'` case lines in cctd_main -- the ONE place they are written. c71_dtab
#     prints them as `<table> <guard>` lines; hk_reg accepts a guard registered under run-hook.sh or listed
#     in a table (check 71 pins the exact set, check 74 that every table guard exists and is classed).
c71_dtab() { awk -v q="'" '/^[[:space:]]*(bash|powershell)\)[[:space:]]+cctd_tab=/ { t=$1; sub(/\).*/, "", t); l=substr($0, index($0, q) + 1); l=substr(l, 1, index(l, q) - 1); n=split(l, a, " "); for (i=1; i<=n; i++) print t, a[i] }' "$1"; }
hk_reg() { # <guard>
  grep -qE '(run-hook\.sh|\$f)\\" '"$1"'"' hooks/hooks.json && return 0
  grep -q 'hooks/dispatch\.sh' hooks/hooks.json && c71_dtab hooks/dispatch.sh | grep -qx "[a-z]* $1"
}
for h in gate-before-merge enforce-agent-contract; do
  hk_reg "$h" \
    && ok "hooks/hooks.json: $h registered" \
    || ko "hooks/hooks.json: $h NOT registered"
done

settings_hashes=$(md5sum templates/*/.claude/settings.json | awk '{print $1}' | sort -u | wc -l)
if [ "$settings_hashes" = "1" ]; then
  ok "settings.json byte-identical across all 6 variants"
else
  ko "settings.json drift detected — variants are NOT byte-identical"
  md5sum templates/*/.claude/settings.json
fi

# v5.0: the shipped agents are the plugin's agents/ (templates ship none); the coder
# count is computed by glob, and an empty glob is a failure, not a vacuous pass.
plugin_coders=$(ls agents/coder.md plugins/*/agents/*-coder.md 2>/dev/null)
plugin_coder_n=$(printf '%s\n' "$plugin_coders" | grep -c .)
coder_contract=$(grep -lF "## Report (HARD REQUIREMENT)" $plugin_coders /dev/null 2>/dev/null | wc -l)
if [ "$plugin_coder_n" -gt 0 ] && [ "$coder_contract" = "$plugin_coder_n" ]; then
  ok "Report section present in all $plugin_coder_n plugin coder files"
else
  ko "Report section present in only $coder_contract/$plugin_coder_n plugin coder files"
fi

coder_update_pr=$(grep -l "mcp__MCP_DOCKER__update_pull_request" $plugin_coders /dev/null 2>/dev/null | wc -l)
if [ "$plugin_coder_n" -gt 0 ] && [ "$coder_update_pr" = "$plugin_coder_n" ]; then
  ok "update_pull_request tool present in all $plugin_coder_n plugin coder files"
else
  ko "update_pull_request tool present in only $coder_update_pr/$plugin_coder_n plugin coder files"
fi

if grep -q "^model: opus$" agents/code-reviewer.md 2>/dev/null; then
  ok "agents/code-reviewer.md pinned to opus"
else
  ko "agents/code-reviewer.md opus pin missing"
fi

# ---------------------------------------------------------------------------
# 12. Delegate-everything lock-in (round 4)
# ---------------------------------------------------------------------------
#     v5.0: registration read from hooks/hooks.json; one plugin ops.md replaces the six
#     template copies, so their byte-identity assertion is retired with them.
hk_reg enforce-delegation \
  && ok "hooks/hooks.json: enforce-delegation registered" \
  || ko "hooks/hooks.json: enforce-delegation NOT registered"
[ -f agents/ops.md ] \
  && ok "agents/ops.md present" \
  || ko "agents/ops.md MISSING"

# ---------------------------------------------------------------------------
# 12b. Task 3 addendum item D / ruling R8: .claude/rules/project.md is seeded
#      identically in all six variants (cp from templates/general/, v4.0.2
#      item 12) -- nothing asserted this until now. Same md5sum-across-glob
#      shape as AGENT_TEAM.md / settings.json / ops.md above (check 36's
#      C36_PENDING_RULES allowlist mentions this file for an unrelated
#      purpose -- it exempts project.md from the "every ownership.json rule
#      pattern matches something" check, not a byte-identity check).
# ---------------------------------------------------------------------------
project_md_hashes=$(md5sum templates/*/.claude/rules/project.md 2>/dev/null | awk '{print $1}' | sort -u | wc -l)
if [ "$project_md_hashes" = "1" ]; then
  ok "project.md byte-identical across all 6 variants"
else
  ko "project.md drift detected — variants are NOT byte-identical"
  md5sum templates/*/.claude/rules/project.md
fi

# Expected counts are computed by glob, not hard-coded, so adding an agent type
# does not silently invalidate the assertion.
#   report agents = every template agent file EXCEPT the coders (coder.md and the
#   language variants); the coders carry the Report section instead.
report_agents=$(ls agents/*.md 2>/dev/null | grep -vE 'coder\.md$' | wc -l)
mandate_count=$(grep -l "Subagent reporting" agents/*.md 2>/dev/null | wc -l)
if [ "$mandate_count" = "$report_agents" ]; then
  ok "Subagent reporting mandate present in all $report_agents non-coder agent files"
else
  ko "Subagent reporting mandate present in only $mandate_count/$report_agents non-coder agent files"
fi

# Liveness & Scope block: every agents/*.md file.
# Guards the final-message reporting contract and the scope-abort clause.
all_agents=$(ls agents/*.md plugins/*/agents/*.md 2>/dev/null | wc -l)
liveness_count=$(grep -lF "## Liveness & Scope (HARD REQUIREMENT)" agents/*.md plugins/*/agents/*.md 2>/dev/null | wc -l)
if [ "$liveness_count" = "$all_agents" ]; then
  ok "Liveness & Scope block present in all $all_agents agent files"
else
  ko "Liveness & Scope block present in only $liveness_count/$all_agents agent files"
fi

scope_abort=$(grep -lF "Scope abort:" agents/*.md plugins/*/agents/*.md 2>/dev/null | wc -l)
if [ "$scope_abort" = "$all_agents" ]; then
  ok "Scope-abort clause present in all $all_agents agent files"
else
  ko "Scope-abort clause present in only $scope_abort/$all_agents agent files"
fi

# v2.0: subagents report in their FINAL MESSAGE. SendMessage was the named-teammate
# channel and must not creep back into an agent definition — a partial sweep of the
# 61 files would otherwise pass every assertion above.
sendmsg=$(grep -lF "SendMessage" agents/*.md plugins/*/agents/*.md 2>/dev/null | wc -l)
if [ "$sendmsg" = "0" ]; then
  ok "No agent definition instructs SendMessage reporting (agent teams retired)"
else
  ko "SendMessage reporting survives in $sendmsg agent files:"
  grep -lF "SendMessage" agents/*.md plugins/*/agents/*.md 2>/dev/null
fi

banned='fixes code directly|PO only|PO fixes directly|PO reviews directly|PO verifies directly|may be committed directly'
banned_hits=$(grep -rEl "$banned" templates/*/AGENT_TEAM.md templates/*/CLAUDE.md 2>/dev/null | wc -l)
if [ "$banned_hits" = "0" ]; then
  ok "No PO-inline-work phrases remain in any AGENT_TEAM.md/CLAUDE.md"
else
  ko "PO-inline-work phrases still present in $banned_hits files:"
  grep -rEln "$banned" templates/*/AGENT_TEAM.md templates/*/CLAUDE.md
fi

# ---------------------------------------------------------------------------
# 13. Hook-ref invariant (downstream sync findings 2026-07-19, finding #1)
#     Every hooks/<name>.sh referenced by any variant settings.json or by an
#     agent's YAML frontmatter hooks: block (command: lines) MUST exist and be
#     non-empty at the toolkit ROOT hooks/ (root-tracked design — variants do
#     NOT ship hooks/). Prose mentions are excluded (execution refs only).
# ---------------------------------------------------------------------------
#     v5.0: rewritten. The templates register only the inline plugin-off guard and
#     projects ship only the pre-push set, so a variant settings.json command naming
#     ANY hooks/<name>.sh would run a file the project no longer has. The registered
#     hooks moved to hooks/hooks.json; check 74 asserts each of those exists in hooks/.
c13_refs=$(grep -h '"command":' templates/*/.claude/settings.json 2>/dev/null | grep -o 'hooks/[A-Za-z0-9_-]*\.sh' | sort -u)
c13_cmds=$(grep -h '"command":' templates/*/.claude/settings.json 2>/dev/null | grep -c .)
if [ "$c13_cmds" -eq 0 ]; then
  ko "hook-ref invariant: no \"command\": line in any variant settings.json (the guard is missing, or the extraction is broken)"
elif [ -n "$c13_refs" ]; then
  ko "hook-ref invariant: a variant settings.json command names a hook projects no longer ship: $(printf '%s ' $c13_refs)"
else
  ok "hook-ref invariant: no variant settings.json command names a hooks/<name>.sh ($c13_cmds command line(s) read)"
fi
# run-gate.sh is the gate the plugin's bin/cct-gate runs; assert it explicitly.
if [ -s hooks/run-gate.sh ]; then
  ok "hook-ref: hooks/run-gate.sh exists and is non-empty at repo root"
else
  ko "hook-ref: hooks/run-gate.sh MISSING/empty at repo root (cct-gate has nothing to run)"
fi
# v7.7.0: the plugin's bin/cct-data runs hooks/lib/data.sh and data-archive.sh; on PATH it needs the exec bit in the index.
if [ -s hooks/lib/data.sh ] && [ -s hooks/lib/data-archive.sh ] && git ls-files -s bin/cct-data | grep -q '^100755'; then
  ok "hook-ref: bin/cct-data is 100755, hooks/lib/data.sh and data-archive.sh exist"
else
  ko "hook-ref: bin/cct-data is not tracked as 100755, or hooks/lib/data.sh or data-archive.sh is missing or empty"
fi

# ---------------------------------------------------------------------------
# 14. v1.2 liveness sizing invariants.
#     These encode decisions that were reverted-into-existence by production
#     data; a future edit that reintroduces them should fail loudly here.
# ---------------------------------------------------------------------------
echo
# v2.0: the TeammateIdle gate is retired (agent teams are gone), so the
# MAX_BLOCKS assertion moved to the hook that still throttles: agent-budget-warn.
# The history it encodes — a session-wide cap exhausts itself and leaves the rest
# of a long session ungated — applies to any future cap, so keep asserting it.
if grep -v '^[[:space:]]*#' plugins/cct-guards/hooks/agent-budget-warn.sh 2>/dev/null | grep -q 'MAX_BLOCKS'; then
  ko "liveness: a MAX_BLOCKS session cap is back — it exhausted itself in 21 h on real data (3 blocks vs 41)"
else
  ok "liveness: no session-wide block cap (per-agent thresholds are the only throttle)"
fi

# v2.1: the deprecated TeammateIdle stub is deleted (it was kept non-empty for
# exactly one release so a downstream settings.json naming it would not fail
# closed on a 127). Its two assertions are gone with it.

# The retro ledger pair (v2.0 PR2) must exist and stay fail-open: both are
# registered UNWRAPPED, so a non-zero exit would break every stop / session start.
for f in plugins/cct-learning/hooks/retro-ledger.sh plugins/cct-learning/hooks/retro-brief.sh; do
  if [ -s "$f" ]; then
    ok "retro: $f present"
  else
    ko "retro: $f MISSING — the subagent-failure ledger is not shipped"
  fi
done
if printf '%s' '{not json' | bash plugins/cct-learning/hooks/retro-ledger.sh >/dev/null 2>&1; then
  ok "retro-ledger.sh exits 0 on an unusable payload"
else
  ko "retro-ledger.sh exits non-zero on an unusable payload — it would block subagent stops"
fi

if grep -qE '\-ge +"?\$(BLOCK_AT|WARN_AT)' plugins/cct-guards/hooks/agent-budget-warn.sh 2>/dev/null; then
  ko "budget: a threshold uses -ge — that re-blocks every call past the threshold and traps the agent"
else
  ok "budget: thresholds are crossing-only (-eq), so blocked agents can still report"
fi

if grep -q 'BLOCK_EVERY' plugins/cct-guards/hooks/agent-budget-warn.sh 2>/dev/null; then
  ok "budget: blocks escalate past BLOCK_AT"
else
  ko "budget: BLOCK_EVERY missing — a single block does not stop a runaway (worst measured: 417 calls)"
fi

for f in plugins/cct-guards/hooks/agent-budget-warn.sh; do
  if grep -q 'liveness.log' "$f" 2>/dev/null && ! grep -q '\$ROOT/\.claude/liveness\.log' "$f" 2>/dev/null; then
    ok "audit trail: $f writes liveness.log under the common git dir (not the working tree)"
  else
    ko "audit trail: $f does not log — activation becomes unverifiable"
  fi
done

for v in general dotnet dotnet-maui rust-tauri java python; do
  if grep -q '^\.claude/liveness\.log$' "templates/$v/gitignore" 2>/dev/null; then
    ok "templates/$v/gitignore: ignores .claude/liveness.log"
  else
    ko "templates/$v/gitignore: missing .claude/liveness.log"
  fi
done

if [ -s scripts/check-activation.sh ]; then
  ok "scripts/check-activation.sh present"
else
  ko "scripts/check-activation.sh missing — no one-command activation answer"
fi


# ---------------------------------------------------------------------------
# 15b. A copyable user-level settings.json ships, and carries no machine paths.
#      Hook commands must use ~ (verified to expand inside a hook command
#      string), never an absolute /Users/<name> or C:/Users/<name> path.
# ---------------------------------------------------------------------------
ULS=user-level-reference/settings.json
if [ ! -s "$ULS" ]; then
  ko "$ULS missing — the reference cannot be copied to ~/.claude/settings.json"
else
  if command -v node >/dev/null 2>&1 && node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"))' "$ULS" 2>/dev/null; then
    ok "$ULS is valid JSON"
  else
    ko "$ULS is not valid JSON"
  fi
  if grep -qiE '"command":[^"]*"[^"]*(C:/Users/|C:\\\\+Users\\\\+|/home/[a-z]|/Users/[a-z])' "$ULS"; then
    ko "$ULS hook command uses an absolute home path — the user level registers no toolkit hooks (the cct plugin does); keep only machine-independent commands"
  else
    ok "$ULS hook commands use ~ rather than an absolute home path"
  fi
fi

# ---------------------------------------------------------------------------
# 16. Project MCP goes to the REPO ROOT.
#     Claude Code reads project-scope servers only from <project-root>/.mcp.json.
#     Setup scripts wrote <project>/.claude/.mcp.json until 2026-07-29, so those
#     servers never loaded. Guard both the write path and the gitignore.
# ---------------------------------------------------------------------------
for s in setup-project.sh setup-project.ps1; do
  [ -f "$s" ] || continue
  # Match the WRITE path only. The legacy-detection lines (legacy_mcp_path /
  # $legacyMcpPath) also name .claude/.mcp.json and must not trip this.
  bad=$(grep -c 'mcp_json_path="\$TARGET_DIR/\.claude/\.mcp\.json"\|\$mcpJsonPath = Join-Path (Join-Path \$TargetDir "\.claude")' "$s" 2>/dev/null || true)
  case "$bad" in ''|*[!0-9]*) bad=0 ;; esac
  if [ "$bad" -eq 0 ]; then
    ok "$s writes project MCP to the repo root"
  else
    ko "$s still writes <target>/.claude/.mcp.json — those servers will never load"
  fi
  if grep -q 'legacy_mcp\|legacyMcpPath' "$s" 2>/dev/null; then
    ok "$s warns about a legacy .claude/.mcp.json"
  else
    ko "$s does not warn about a legacy .claude/.mcp.json"
  fi
done

for v in general dotnet dotnet-maui rust-tauri java python; do
  if grep -q '^/\.mcp\.json' "templates/$v/gitignore" 2>/dev/null; then
    ok "templates/$v/gitignore: ignores root /.mcp.json"
  else
    ko "templates/$v/gitignore: missing /.mcp.json (generated file carries machine-specific paths)"
  fi
done

# v5.0: the "template coders keep the merge gate in frontmatter" half is retired --
# templates ship no agents, and the plugin registers gate-before-merge plugin-wide
# (hooks/hooks.json; check 11 asserts it, check 75 that no agents/*.md carries hooks:).

# ---------------------------------------------------------------------------
# 17. Tool-allowlist invariant (v2.0 PR3).
#     ~400 tool calls in the mined sessions hit tools the calling agent did not
#     have — dotnet-tools failed 87 of 87 times because the body told the agent
#     to use it and `tools:` did not list it. Rule: every mcp__server__tool
#     named in an agent BODY must appear in that agent's `tools:` line. A file
#     with no `tools:` line inherits everything and is exempt.
#     Frontmatter is excluded on purpose: a `hooks:` matcher legitimately names
#     tools the agent itself cannot call. The token class is case-SENSITIVE but
#     includes upper case — a lower-case-only pattern is blind to
#     mcp__MCP_DOCKER__*, the most-used server, and would pass vacuously.
# ---------------------------------------------------------------------------
echo
allow_fail=0
for f in agents/*.md plugins/*/agents/*.md; do
  [ -f "$f" ] || continue
  tools_line=$(awk 'NR==1&&/^---/{inb=1;next} inb&&/^---/{exit} inb&&/^tools:/{print}' "$f")
  [ -z "$tools_line" ] && continue
  body=$(awk 'NR==1&&/^---/{inb=1;next} inb&&/^---/{inb=0;body=1;next} body{print}' "$f")
  for t in $(printf '%s' "$body" | grep -oE 'mcp__[a-zA-Z0-9_-]+__[a-zA-Z0-9_]+' | sort -u); do
    case "$tools_line" in
      *"$t"*) ;;
      *) ko "allowlist: $f body uses $t, which is not in its tools: line"; allow_fail=1 ;;
    esac
  done
done
[ "$allow_fail" -eq 0 ] && ok "every mcp__ tool named in an agent body is in that agent's tools: allowlist"

# ---------------------------------------------------------------------------
# 18. Model / effort routing (v2.0 PR3).
#     Aliases only: the user reroutes `sonnet` to a cheaper provider through a
#     proxy, so a pinned claude-* id silently bypasses that routing. `mode:` is
#     not a documented subagent field and was ignored wherever it appeared.
#     The custom Explore agent must ship in every variant, or the built-in one
#     inherits the session model (219 exploration spawns at Opus cost).
# ---------------------------------------------------------------------------
echo
if [ -f agents/Explore.md ]; then
  ok "custom Explore agent present in the plugin agents/"
else
  ko "custom Explore agent missing from agents/ (built-in Explore inherits the session model)"
fi

if grep -q "^model: haiku$" agents/Explore.md 2>/dev/null; then
  ok "Explore pinned to haiku"
else
  ko "Explore not pinned to haiku (agents/Explore.md)"
fi

pinned_ids=$(grep -l "^model: claude-" agents/*.md plugins/*/agents/*.md 2>/dev/null | wc -l)
if [ "$pinned_ids" = "0" ]; then
  ok "no agent pins a full claude-* model id (aliases only — a proxy may reroute them)"
else
  ko "$pinned_ids agent files pin a full claude-* model id instead of an alias"
  grep -l "^model: claude-" agents/*.md plugins/*/agents/*.md 2>/dev/null
fi

# The CLI does not validate `effort:`/`model:` — a v2.1 PR8 probe ran an agent
# carrying `effort: banana` with no warning and `claude plugin validate` passed.
# So a typo ships silently unless something here pins the documented value lists.
# Count the raw lines first: with no `effort:` anywhere, "0 offenders" is a
# vacuous pass and the whole check silently stops meaning anything.
all_effort=$(grep -h "^effort: " agents/*.md plugins/*/agents/*.md 2>/dev/null | grep -c .)
[ "$all_effort" -gt 0 ] || ko "no agent file carries an 'effort:' line — the level-list check would pass vacuously"
bad_effort=$(grep -h "^effort: " agents/*.md plugins/*/agents/*.md 2>/dev/null | grep -vcE "^effort: (low|medium|high|xhigh)$")
if [ "$bad_effort" = "0" ]; then
  ok "every agent 'effort:' value is one of low/medium/high/xhigh"
else
  ko "$bad_effort agent 'effort:' values are outside low/medium/high/xhigh (the CLI does not validate this field)"
  grep -n "^effort: " agents/*.md plugins/*/agents/*.md 2>/dev/null | grep -vE "effort: (low|medium|high|xhigh)$"
fi

all_model=$(grep -h "^model: " agents/*.md plugins/*/agents/*.md 2>/dev/null | grep -c .)
[ "$all_model" -gt 0 ] || ko "no agent file carries a 'model:' line — the alias-list check would pass vacuously"
bad_model=$(grep -h "^model: " agents/*.md plugins/*/agents/*.md 2>/dev/null | grep -vcE "^model: (sonnet|opus|haiku|fable|inherit)$")
if [ "$bad_model" = "0" ]; then
  ok "every agent 'model:' value is one of sonnet/opus/haiku/fable/inherit"
else
  ko "$bad_model agent 'model:' values are outside the alias list (the CLI does not validate this field)"
  grep -n "^model: " agents/*.md plugins/*/agents/*.md 2>/dev/null | grep -vE "model: (sonnet|opus|haiku|fable|inherit)$"
fi

mode_field=$(grep -l "^mode: " agents/*.md plugins/*/agents/*.md 2>/dev/null | wc -l)
if [ "$mode_field" = "0" ]; then
  ok "no agent carries the undocumented 'mode:' frontmatter field"
else
  ko "$mode_field agent files still carry 'mode:' (not a documented subagent field)"
fi

# Agents that are told to invoke skills need the Skill tool: a subagent whose
# tools: omits it cannot open the skills its `## Skills` table names.
# Counted over the SAME file list, so adding Skill to one of the excluded
# agents later is a passing change, not a spurious count mismatch.
skill_list=$(ls agents/*.md plugins/*/agents/*.md 2>/dev/null | grep -vE '(Explore)\.md$')
skill_users=$(printf '%s\n' "$skill_list" | grep -c .)
skill_tool=$(printf '%s\n' "$skill_list" | xargs grep -lE "^tools:.*(^|[ ,])Skill([,]|$)" 2>/dev/null | wc -l)
if [ "$skill_tool" = "$skill_users" ]; then
  ok "Skill tool present in all $skill_users agent files that are told to invoke skills"
else
  ko "Skill tool present in only $skill_tool/$skill_users skill-invoking agent files"
fi

# v4.5.0 (A1/A4): no agent preloads a skill. `skills:` frontmatter injects the
# whole skill text into every spawn ("The full content of each listed skill is
# injected into the subagent's context at startup", sub-agents reference) --
# exactly the up-front cost v4.5.0 removed. Each agent opens skills on demand
# from its own `## Skills` table; the coders carry the karpathy preferences as
# the `## Working rules` digest (check 67).
skill_preload=$(grep -lE '^skills:' agents/*.md plugins/*/agents/*.md 2>/dev/null)
if [ -z "$skill_preload" ]; then
  ok "no agent file preloads a skill via skills: frontmatter"
else
  ko "agent file(s) preload a skill via skills: frontmatter -- the up-front cost v4.5.0 removed is back: $(printf '%s ' $skill_preload)"
fi

# A coder that cannot create a file is not a coder: 44 Write calls died on the
# tool allowlist in the mined sessions.
coder_files=$(ls agents/coder.md plugins/*/agents/*-coder.md 2>/dev/null | wc -l)
coder_write=$(grep -lE "^tools:.*(^|[ ,])Write([,]|$)" agents/coder.md plugins/*/agents/*-coder.md 2>/dev/null | wc -l)
if [ "$coder_files" -gt 0 ] && [ "$coder_write" = "$coder_files" ]; then
  ok "Write tool present in all $coder_files coder files (agents/coder.md, plugins/*/agents/*-coder.md)"
else
  ko "Write tool present in only $coder_write/$coder_files coder files"
fi

# ---------------------------------------------------------------------------
# 19. Path-scoped rules (v2.0 PR4).
#     Language conventions moved out of the always-loaded CLAUDE.md into
#     .claude/rules/*.md. A rule WITHOUT a `paths:` frontmatter list loads at
#     launch at CLAUDE.md cost, which defeats the whole point of the move — so
#     every shipped rule must be path-scoped. `general` has no language of its
#     own and is expected to ship no rules; every other variant ships >= 1.
#     Counts are derived from the variant list, not hard-coded, so adding a
#     seventh variant does not silently pass with zero rules.
# ---------------------------------------------------------------------------
echo
rules_expected=0
rules_present=0
for v in $VARIANTS; do
  [ "$v" = "general" ] && continue
  rules_expected=$((rules_expected + 1))
  n=$(ls "templates/$v/.claude/rules/"*.md 2>/dev/null | wc -l)
  if [ "$n" -ge 1 ]; then
    rules_present=$((rules_present + 1))
    ok "templates/$v: $n path-scoped rule file(s) in .claude/rules/"
  else
    ko "templates/$v: no .claude/rules/*.md — language conventions have nowhere to live"
  fi
done
if [ "$rules_present" = "$rules_expected" ]; then
  ok "all $rules_expected non-general variants ship at least one rules file"
fi

# Every rule that ships MUST carry a `paths:` frontmatter list -- EXCEPT
# `project.md`, which is deliberately unscoped (v3.1 Phase 3, task 3.2): it is
# the project-owned seed a consumer fills in themselves, not a shipped
# language convention. Measured: an unscoped rules file reaches nobody at
# session start (nor a subagent spawn), so it earns none of the "always-loaded
# context wearing a rules/ filename" cost this check exists to catch -- the
# concern this loop guards against does not apply to it.
rules_files=$(ls templates/*/.claude/rules/*.md 2>/dev/null | grep -v '/project\.md$' | wc -l)
scoped=0
for f in templates/*/.claude/rules/*.md; do
  [ -f "$f" ] || continue
  case "$f" in */project.md) continue ;; esac
  fm=$(awk 'NR==1&&/^---/{inb=1;next} inb&&/^---/{exit} inb{print}' "$f")
  if printf '%s\n' "$fm" | grep -q '^paths:' && printf '%s\n' "$fm" | grep -qE '^[[:space:]]+- '; then
    scoped=$((scoped + 1))
  else
    ko "rules: $f has no 'paths:' glob list in its frontmatter (it would load at launch, at CLAUDE.md cost)"
  fi
done
if [ "$rules_files" -gt 0 ] && [ "$scoped" = "$rules_files" ]; then
  ok "all $rules_files non-seed rules files are paths-scoped (project.md exempt, see above)"
elif [ "$rules_files" -eq 0 ]; then
  ko "rules: no .claude/rules/*.md found anywhere (extraction broken?)"
fi

# The CLAUDE.md diet is only safe if the moved text is still reachable: each
# variant that ships rules must point at them from CLAUDE.md.
for v in $VARIANTS; do
  [ "$v" = "general" ] && continue
  if grep -q '\.claude/rules/' "templates/$v/CLAUDE.md"; then
    ok "templates/$v/CLAUDE.md: points at .claude/rules/"
  else
    ko "templates/$v/CLAUDE.md: no pointer to .claude/rules/ — the moved conventions are orphaned"
  fi
done

# ---------------------------------------------------------------------------
# 20. Working-preferences custody (v2.0 PR4 round 2).
#     The 11 developer-agent preferences left every CLAUDE.md and now live ONLY
#     in the karpathy-guidelines skill (the main thread's copy; the coders carry
#     the `## Working rules` digest, check 67). Nothing else references them, so a careless edit to that one
#     file silently deletes behaviour from every coder in every variant with no
#     other check going red. Guard the heading and the bullet count.
#
#     The floor is the v1.5 post-trim count (18 bullets -> 11), which is the
#     set this PR relocated -- NOT the current length of the file. Adding a
#     preference is therefore a passing change; losing one is not. The count is
#     parsed from the section itself (heading to next `## ` or EOF), so no line
#     number and no bullet's literal text is baked into the assertion.
# ---------------------------------------------------------------------------
echo
KG=plugins/cct-helpers/skills/karpathy-guidelines/SKILL.md
WP_HEADING='## Toolkit working preferences'
WP_MIN=11
if [ ! -s "$KG" ]; then
  ko "prefs: $KG missing — the developer-agent preferences have no home (CLAUDE.md no longer carries them)"
elif ! grep -qF "$WP_HEADING" "$KG"; then
  ko "prefs: $KG has no '$WP_HEADING' section — the preferences moved out of CLAUDE.md and must land here"
else
  ok "prefs: $KG carries the '$WP_HEADING' section"
  wp_bullets=$(
    awk -v h="$WP_HEADING" '
      index($0, h) == 1 { inb = 1; next }
      inb && /^## / { exit }
      inb && /^- / { n++ }
      END { print n + 0 }
    ' "$KG"
  )
  if [ "$wp_bullets" -ge "$WP_MIN" ]; then
    ok "prefs: $wp_bullets preference bullets present (>= $WP_MIN, the v1.5 post-trim set this PR relocated)"
  else
    ko "prefs: only $wp_bullets preference bullets in $KG (expected >= $WP_MIN) — preferences were lost in the move, and no other check would notice"
  fi
fi

# The pointer left behind in CLAUDE.md has to resolve. `## Required Skills` was
# the original target and it no longer exists in CLAUDE.md (PR4 cut the table
# that defined it). v4.5.0: the preferences reach coders as the digest in each
# coder's `## Working rules` (check 67), so the pointer names that section.
for v in $VARIANTS; do
  if grep -q 'Working rules' "templates/$v/CLAUDE.md"; then
    ok "templates/$v/CLAUDE.md: points at each coder's Working rules for developer preferences"
  else
    ko "templates/$v/CLAUDE.md: no pointer to the coders' Working rules — the moved preferences are orphaned"
  fi
done

# ---------------------------------------------------------------------------
# 21b. hooks/lib/json.sh must EXIST (v2.2.0; v5.0: the user-level mirror is gone).
#
#      Every git gate refuses to run without
#      hooks/lib/json.sh (fail closed), and the fail-open hooks disable
#      themselves — so its absence is a silent enforcement outage, not a
#      cosmetic drift.
for f in hooks/lib/json.sh; do
  if [ -f "$f" ]; then
    ok "$f present (the shared node/python3/jq reader)"
  else
    ko "$f MISSING — the git gates fail closed and the fail-open hooks disable themselves without it"
  fi
done
if grep -q 'lib/json\.sh' hooks/lib/git-cmd.sh; then
  ok "hooks/lib/git-cmd.sh sources lib/json.sh"
else
  ko "hooks/lib/git-cmd.sh no longer sources lib/json.sh — the gates are back to node-only"
fi

# ===========================================================================
# THE 21c-* CENSUS FAMILY — WHAT THESE CHECKS CAN AND CANNOT SEE.
#
#   A CENSUS OVER SOURCE TEXT CANNOT SEE BEHAVIOUR THAT ARRIVES THROUGH DATA.
#
# Every check below reads FILES IN THIS REPOSITORY and asserts a property of
# their text. That is the whole point of the family — a structural property
# holds for every future edit, where a fixture only holds for the inputs someone
# thought to write. But it fixes the surface: a hook's control flow has a SECOND
# source that no grep over this repo can reach, namely every config value the
# hook `eval`s. Those values are CONSUMER-authored, they do not exist here, and
# a census over source text is green for all of them.
#
# 21c-2f is the worked example and it is not a curiosity. It asserts "no
# `exit 1` in a registered hook" and was green at 9baa446 while
# pre-commit-test.sh exited 1 in practice, because the `exit 1` arrived as a
# consumer's `**Test**` value and was eval'd in the hook's own shell. The claim
# was true of the text and false of the process. Round 6 then found the same
# eval is reached by a SECOND key (`**Gate**`, via the mirror-fallback path at
# pre-commit-test.sh:175) — one statement, two value sources, and the census
# saw neither.
#
# pre-commit-test.sh will not be the last hook to eval a consumer-authored
# string, and this family will be green for every one of them. So:
#
#   - The question that finds this class: WHAT WOULD HAVE TO BE TRUE FOR THIS
#     NUMBER TO BE GREEN WHILE THE THING I CARE ABOUT IS BROKEN?
#   - An eval boundary needs a BEHAVIOURAL counterpart in scripts/test-hooks.sh
#     driving real config values, and that counterpart must cover EVERY key
#     that reaches the eval, not just the obvious one.
#   - Neither kind subsumes the other. Do not delete a census because its
#     behavioural partner is green, or the reverse.
# ===========================================================================

# 21c-2. Every PROJECT_CONTEXT.md field anchor is BOM-tolerant (v2.2.4).
#
#      A UTF-8 BOM sits at byte 0, INSIDE line 1, so a `^`-anchored `**Key**:`
#      grep silently finds nothing when a key sits at the top of the file — and
#      "no field found" is the fail-OPEN arm in pre-commit-test.sh. This bug
#      class has been patched one instance at a time three times in this repo;
#      the census is what makes the NEXT anchor fail loudly instead. Every
#      `grep -E` over PROJECT_CONTEXT.md must go through GC_KEY_PRE.
bom_anchors=$(grep -n 'PROJECT_CONTEXT\.md' hooks/*.sh hooks/lib/*.sh plugins/*/hooks/*.sh plugins/*/hooks/lib/*.sh 2>/dev/null | grep 'grep -E')
bom_total=$(printf '%s\n' "$bom_anchors" | grep -c .)
bom_bad=$(printf '%s\n' "$bom_anchors" | grep -v 'GC_KEY_PRE' | grep -c .)
if [ "$bom_total" -eq 0 ]; then
  ko "BOM census matched NO field anchors (glob or grep broken?) — passing vacuously"
elif [ "$bom_bad" -eq 0 ]; then
  ok "BOM census: all $bom_total PROJECT_CONTEXT.md field anchors use GC_KEY_PRE"
else
  ko "BOM census: $bom_bad of $bom_total field anchors bypass GC_KEY_PRE (a BOM hides a key on line 1)"
  printf '%s\n' "$bom_anchors" | grep -v 'GC_KEY_PRE' | sed 's/^/      /'
fi
# run-gate.sh is standalone (it must run with no JSON parser on PATH, which
# sourcing git-cmd.sh forbids), so it REPEATS the definition. lib/agent-model.sh
# repeats it too (one sourced git call per Agent spawn is the cost it avoids), and so does hooks/lib/backlog.sh
# (the session-start line must not source the 1800-line git-cmd.sh for one grep).
# Assert the four copies are the same literal — a duplicated constant that
# drifts is how the fixed instance and the unfixed one end up in the same release.
GC_KEY_PRE_DEF='GC_KEY_PRE="^(${GC_BOM})?[-*[:space:]]*"'
gkp_have=0
for gkf in hooks/lib/git-cmd.sh hooks/run-gate.sh hooks/lib/agent-model.sh hooks/lib/backlog.sh; do
  grep -qF "$GC_KEY_PRE_DEF" "$gkf" && gkp_have=$((gkp_have + 1))
done
if [ "$gkp_have" -eq 4 ]; then
  ok "GC_KEY_PRE defined identically in git-cmd.sh, the standalone run-gate.sh, agent-model.sh and lib/backlog.sh"
else
  ko "GC_KEY_PRE definition drifted: found in $gkp_have of 4 files (git-cmd.sh, run-gate.sh, agent-model.sh, lib/backlog.sh)"
fi

# 21c-2b. GC_TERMINAL_RC, same census for the same reason (v2.2.5).
#
#      run-gate.sh EXITS this code and pre-commit-test.sh TESTS for it, from two
#      independent definitions. If they ever drift, the terminal failure quietly
#      becomes an ordinary one again and the circular "re-run it" advice is back
#      — with nothing red to show for it. That is the whole failure mode this
#      constant exists to prevent, so it is asserted rather than trusted.
GC_TERMINAL_RC_DEF='GC_TERMINAL_RC=78'
gtr_have=0
for gtf in hooks/lib/git-cmd.sh hooks/run-gate.sh; do
  grep -qF "$GC_TERMINAL_RC_DEF" "$gtf" && gtr_have=$((gtr_have + 1))
done
if [ "$gtr_have" -eq 2 ]; then
  ok "GC_TERMINAL_RC defined identically in git-cmd.sh and the standalone run-gate.sh"
else
  ko "GC_TERMINAL_RC definition drifted: found in $gtr_have of 2 files (git-cmd.sh, run-gate.sh)"
fi

# 21c-2i. GC_GATE_TTL_S and gc_gate_dir, same census for the same reason
# (v4.0.1, item 17): run-gate.sh cannot source git-cmd.sh (it must run with no
# JSON parser on PATH), so it repeats both the constant and the function.
GC_GATE_TTL_S_DEF='GC_GATE_TTL_S=3600'
gts_have=0
for gtsf in hooks/lib/git-cmd.sh hooks/run-gate.sh; do
  grep -qF "$GC_GATE_TTL_S_DEF" "$gtsf" && gts_have=$((gts_have + 1))
done
if [ "$gts_have" -eq 2 ]; then
  ok "GC_GATE_TTL_S defined identically in git-cmd.sh and the standalone run-gate.sh"
else
  ko "GC_GATE_TTL_S definition drifted: found in $gts_have of 2 files (git-cmd.sh, run-gate.sh)"
fi

# The gc_gate_dir FUNCTION BODY, not just a one-line constant -- extracted by
# its opening/closing braces from each file and compared verbatim. A textual
# grep -qF of one distinctive line would miss a drift inside the body that
# leaves that one line untouched; the whole function is what must agree.
ggd_lib=$(awk '/^gc_gate_dir\(\) \{/,/^}/' hooks/lib/git-cmd.sh)
ggd_run=$(awk '/^gc_gate_dir\(\) \{/,/^}/' hooks/run-gate.sh)
if [ -n "$ggd_lib" ] && [ "$ggd_lib" = "$ggd_run" ]; then
  ok "gc_gate_dir defined identically in git-cmd.sh and the standalone run-gate.sh"
else
  ko "gc_gate_dir definition drifted or missing between git-cmd.sh and run-gate.sh"
fi

# v5.0 (Task 6): gc_gate_cmd (the gate command named in block messages) is repeated in the standalone run-gate.sh
ggc_lib=$(awk '/^gc_gate_cmd\(\) \{/,/^}/' hooks/lib/git-cmd.sh)
ggc_run=$(awk '/^gc_gate_cmd\(\) \{/,/^}/' hooks/run-gate.sh)
if [ -n "$ggc_lib" ] && [ "$ggc_lib" = "$ggc_run" ]; then
  ok "gc_gate_cmd defined identically in git-cmd.sh and the standalone run-gate.sh"
else
  ko "gc_gate_cmd definition drifted or missing between git-cmd.sh and run-gate.sh"
fi

# v4.0.3 item 13 -- GC_GATE_PRUNE_S, gc_sha256 and gc_gate_env grew the same
# standalone-copy problem GC_GATE_TTL_S/gc_gate_dir already have (run-gate.sh
# cannot source git-cmd.sh). Same census shapes: a one-line constant compared
# textually, two function BODIES compared verbatim by their opening/closing
# braces (a textual grep of one distinctive line would miss a drift that
# leaves that line untouched).
GC_GATE_PRUNE_S_DEF='GC_GATE_PRUNE_S=$(( GC_GATE_TTL_S * 24 ))'
gps_have=0
for gpsf in hooks/lib/git-cmd.sh hooks/run-gate.sh; do
  grep -qF "$GC_GATE_PRUNE_S_DEF" "$gpsf" && gps_have=$((gps_have + 1))
done
if [ "$gps_have" -eq 2 ]; then
  ok "GC_GATE_PRUNE_S defined identically in git-cmd.sh and the standalone run-gate.sh"
else
  ko "GC_GATE_PRUNE_S definition drifted: found in $gps_have of 2 files (git-cmd.sh, run-gate.sh)"
fi

gs256_lib=$(awk '/^gc_sha256\(\) \{/,/^}/' hooks/lib/git-cmd.sh)
gs256_run=$(awk '/^gc_sha256\(\) \{/,/^}/' hooks/run-gate.sh)
if [ -n "$gs256_lib" ] && [ "$gs256_lib" = "$gs256_run" ]; then
  ok "gc_sha256 defined identically in git-cmd.sh and the standalone run-gate.sh"
else
  ko "gc_sha256 definition drifted or missing between git-cmd.sh and run-gate.sh"
fi

gge_lib=$(awk '/^gc_gate_env\(\) \{/,/^}/' hooks/lib/git-cmd.sh)
gge_run=$(awk '/^gc_gate_env\(\) \{/,/^}/' hooks/run-gate.sh)
if [ -n "$gge_lib" ] && [ "$gge_lib" = "$gge_run" ]; then
  ok "gc_gate_env defined identically in git-cmd.sh and the standalone run-gate.sh"
else
  ko "gc_gate_env definition drifted or missing between git-cmd.sh and run-gate.sh"
fi

# 21c-2g. The retro base-dir helper, same census for the same reason (v3.0.4,
# item A6b, a consequence of mirroring retro-brief.sh in check 21a above).
#
#      retro-ledger.sh and retro-brief.sh are TWO HALVES OF ONE FEATURE, not
#      two hooks that happen to touch the same directory: retro-ledger.sh
#      WRITES `$HOME/.claude/projects/<slug>/memory/retro.md`; retro-brief.sh
#      READS that same data back. Sharing a directory would not require a
#      shared helper; sharing a WRITE/READ contract on the same file does. If
#      the base-dir helper (the win32 HOME
#      normalisation plus the CLAUDE_MEMORY_HOME/HOME/os.homedir() fallback
#      chain) ever diverges between the two, the brief silently reads an
#      EMPTY file and reports "no retro entries" — a null result
#      indistinguishable from a clean run, which is exactly the failure mode
#      this whole census family exists to catch. NOTE FOR ANY FUTURE
#      "IMPROVEMENT": both hooks embed this helper inside a NODE PROGRAM
#      wrapped in shell, so a shell-pattern grep over the file finds nothing
#      here — this check greps the EMBEDDED JS TEXT (both files are read as
#      plain text, not executed), never file presence or bytes alone.
RETRO_HELPER_DEF='const winify = s => (process.platform === "win32" ? s.replace(/^\/([A-Za-z])\//, "$1:/") : s);
  const home = process.env.CLAUDE_MEMORY_HOME
    || (process.env.HOME && winify(process.env.HOME))
    || os.homedir();'
rh_have=0
for rhf in plugins/cct-learning/hooks/retro-ledger.sh plugins/cct-learning/hooks/retro-brief.sh; do
  grep -qF "$RETRO_HELPER_DEF" "$rhf" && rh_have=$((rh_have + 1))
done
if [ "$rh_have" -eq 2 ]; then
  ok "retro base-dir helper defined identically in retro-ledger.sh and retro-brief.sh"
else
  ko "retro base-dir helper drifted: found in $rh_have of 2 files (retro-ledger.sh, retro-brief.sh) — the ledger writer and the brief reader must resolve the SAME path, or the brief silently reads an empty file"
fi

# 21c-2c. The placeholder sweep passes its OPTIONS BEFORE its PATHS (v2.2.5).
#
#      `grep -rn -- '…' .claude hooks --include='*.sh'` parses the --include as
#      another PATH: the *.sh restriction never applies, the sweep recurses
#      markdown and JSON too, and its shell-comment filter then silently eats a
#      genuine markdown placeholder (`# {{FOO}}` reads as a comment). Measured
#      on GNU grep 3.0 and reproduced independently by a consumer. This is the
#      only part of that fix with any executable surface in this repo, so the
#      ordering is pinned here — prose alone would drift back.
sweepf="skills/sync-template/SKILL.md"
if [ ! -f "$sweepf" ]; then
  ko "sweep ordering: $sweepf is missing"
else
  # Only the runnable sweep lines (a fenced command starts the line); prose
  # ABOUT the broken ordering deliberately quotes it and must not be flagged.
  sweep_cmds=$(grep -n '^grep -rn ' "$sweepf" | grep -F -- '--include')
  sweep_total=$(printf '%s\n' "$sweep_cmds" | grep -c .)
  sweep_bad=$(printf '%s\n' "$sweep_cmds" | grep -cv '^[0-9]*:grep -rn --include=')
  if [ "$sweep_total" -eq 0 ]; then
    ko "sweep ordering: no --include sweep command found in $sweepf (arm 2 lost its file filter?)"
  elif [ "$sweep_bad" -eq 0 ]; then
    ok "sweep ordering: all $sweep_total --include sweep commands pass options before paths"
  else
    ko "sweep ordering: $sweep_bad of $sweep_total sweep commands put --include AFTER the paths (the filter is then inert)"
    printf '%s\n' "$sweep_cmds" | grep -v '^[0-9]*:grep -rn --include=' | sed 's/^/      /'
  fi
fi

# 21c-3. The toolkit gates ITSELF (v2.2.5).
#
#      Without a root PROJECT_CONTEXT.md, pre-commit-test.sh and
#      gate-before-merge.sh no-op in this repository — which is how every
#      toolkit PR up to v2.2.4 merged through the artifact path as a silent
#      no-op. Deleting the file would restore that silence with no other
#      symptom, so it is asserted here. The Test/Gate SPLIT is asserted too:
#      Test runs on every commit and must stay fast, so the ~600s test-hooks.sh
#      belongs in Gate only.
rpc="PROJECT_CONTEXT.md"
if [ ! -f "$rpc" ]; then
  ko "self-gating: root PROJECT_CONTEXT.md is MISSING — the commit and merge gates no-op in this repo"
elif grep -q '{{[A-Z_]\{2,\}}}' "$rpc"; then
  ko "self-gating: root PROJECT_CONTEXT.md still carries an unfilled {{PLACEHOLDER}}"
else
  ok "self-gating: root PROJECT_CONTEXT.md present and placeholder-free"
fi
rpc_test=$(grep -E "^[-*[:space:]]*\*\*Test\*\*:" "$rpc" 2>/dev/null | head -1)
rpc_gate=$(grep -E "^[-*[:space:]]*\*\*Gate\*\*:" "$rpc" 2>/dev/null | head -1)
case "$rpc_test" in
  *verify-template-consistency.sh*) tsplit=1 ;;
  *) tsplit=0 ;;
esac
case "$rpc_test" in *test-hooks.sh*) tsplit=0 ;; esac
if [ "$tsplit" -eq 1 ]; then
  ok "self-gating: **Test** is the ~20s consistency script only (test-hooks.sh stays out of the per-commit path)"
else
  ko "self-gating: **Test** must be verify-template-consistency.sh WITHOUT test-hooks.sh — got: ${rpc_test:-<none>}"
fi
case "$rpc_gate" in
  *verify-template-consistency.sh*test-hooks.sh*test-server.sh*) ok "self-gating: **Gate** runs all three commands in order (consistency, test-hooks, test-server)" ;;
  *) ko "self-gating: **Gate** must run all three scripts in order (consistency, test-hooks, test-server) — got: ${rpc_gate:-<none>}" ;;
esac
# Self-gating makes test-hooks.sh a CHILD of run-gate.sh, which exports
# RUN_GATE_ACTIVE=1 — inherited, it trips the recursion guard in every fixture
# that nests run-gate.sh, which then skip instead of running. The suite must not
# answer differently depending on who invoked it. (v2.2.5 round 6: the standalone
# and under-the-gate counts that used to sit here were stale two releases running
# — the CHANGELOG is the one place that carries them.)
if grep -q '^unset RUN_GATE_ACTIVE' scripts/test-hooks.sh; then
  ok "self-gating: test-hooks.sh unsets inherited RUN_GATE_ACTIVE (it runs as a child of run-gate.sh)"
else
  ko "self-gating: test-hooks.sh must 'unset RUN_GATE_ACTIVE' at the top — inherited, it fails 19 nested-gate fixtures"
fi
# Companion pin (v2.2.5 round 4). RUN_GATE_TERMINAL leaks by the same route and
# in the worse direction: an inherited marker path points at the REAL outer run's
# marker, a fixture's nested recursion guard touches it, and the outer clamp then
# reads a retryable 78 as terminal. Same class, opposite polarity, so it gets its
# own assertion rather than riding on the one above.
if grep -q '^unset RUN_GATE_TERMINAL' scripts/test-hooks.sh; then
  ok "self-gating: test-hooks.sh unsets inherited RUN_GATE_TERMINAL (a fixture must not touch the outer run's marker)"
else
  ko "self-gating: test-hooks.sh must 'unset RUN_GATE_TERMINAL' at the top — inherited, a fixture's nested guard marks the OUTER run terminal"
fi

# 21c-3e. The gates are REGISTERED, not merely configured (v2.2.6).
#
#      v2.2.5 shipped the file the gates READ (root PROJECT_CONTEXT.md, asserted
#      above) and called the toolkit self-gating. It was one-third true. There
#      was no project `.claude/settings.json` at all, and user-level wires only
#      no-push-main.sh — so pre-commit-test.sh and gate-before-merge.sh were
#      registered NOWHERE and `git commit` completed in 0s against a 58-117s
#      **Test** command. Every assertion above was green throughout: a census
#      over CONFIG cannot see whether the config is REGISTERED.
#
#      So this asserts the wiring, in the file that does the wiring, and it
#      asserts the fail-CLOSED wrapper too — a git gate registered with the
#      exit-0 WARN wrapper is a gate that waves through its own absence.
rsettings=".claude/settings.json"
if [ ! -f "$rsettings" ]; then
  ko "self-gating: root $rsettings is MISSING — pre-commit-test.sh and gate-before-merge.sh are registered nowhere (commits complete in 0s)"
else
  wired_bad=0
  for gh in pre-commit-test no-push-main gate-before-merge; do
    ghline=$(grep -c "hooks/$gh\.sh" "$rsettings")
    if [ "$ghline" -eq 0 ]; then
      ko "self-gating: hooks/$gh.sh is not registered in $rsettings — it never RUNS in this repo"
      wired_bad=1
    elif [ "$(grep -c "hooks/$gh\.sh.*HOOK SCRIPT MISSING.*exit 2" "$rsettings")" -eq 0 ]; then
      ko "self-gating: hooks/$gh.sh in $rsettings lacks the fail-CLOSED 127 wrapper (must echo 'HOOK SCRIPT MISSING' and exit 2)"
      wired_bad=1
    fi
  done
  [ "$wired_bad" -eq 0 ] && ok "self-gating: all three git gates registered in $rsettings with the fail-closed 127 wrapper"
  # And the file has to be TRACKABLE — the root .gitignore excluded /.claude/
  # wholesale until v2.2.6, and git never descends into an excluded DIRECTORY,
  # so a re-include under `/.claude/` is unreachable and the wiring would be
  # present on the author's disk and absent from every clone.
  if git check-ignore -q "$rsettings" 2>/dev/null; then
    ko "self-gating: $rsettings is GITIGNORED — the wiring exists locally and ships to nobody (use '/.claude/*' + '!/.claude/settings.json')"
  else
    ok "self-gating: $rsettings is trackable (root .gitignore re-includes it)"
  fi
fi

# Shared by 21c-3f (6b collector control) and check 71 (registration polarity):
# the registration extractor and the frozen registration table. Row shape:
# label;event;matcher;script;form  (label: general | root | user | agent:<variant>/<file>;
# forms: F fail-closed, W fail-open WARN, O fail-open silent, U unwrapped, UF/UO/UU user-level exec forms).
# A removed or added matcher group, or a changed form, turns check 71 red (R-5).
C71_JS='const fs = require("fs");
const file = process.argv[process.argv.length - 2], label = process.argv[process.argv.length - 1];
const Q = "\"";
const esc = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
function projform(cmd) {
  const m0 = /(plugins\/[A-Za-z0-9_-]+\/)?hooks\/([A-Za-z0-9_-]+)\.sh/.exec(cmd);
  if (!m0) return null;
  const m = [m0[0], m0[2]];
  const P = "${CLAUDE_PROJECT_DIR:-.}/hooks/" + m[1] + ".sh";
  // v7.0.0: the unwrapped form U may name a script an optional plugin ships (the root registration of post-edit-build)
  const PU = "${CLAUDE_PROJECT_DIR:-.}/" + (m0[1] || "") + "hooks/" + m[1] + ".sh";
  const pf = "f=" + Q + P + Q + "; [ -r " + Q + "$f" + Q + " ] || ";
  const tailF = ". Check that hooks/ exists at the project root." + Q + " >&2; exit 2; }; command -v bash >/dev/null 2>&1 || { echo " + Q + "HOOK BLOCKED: bash not found on PATH -- $f cannot run" + Q + " >&2; exit 2; }; exec bash " + Q + "$f" + Q;
  const tailW = ". Check that hooks/ exists at the project root." + Q + " >&2; exit 0; }; exec bash " + Q + "$f" + Q;
  const forms = {
    F: new RegExp("^" + esc(pf + "{ echo " + Q + "HOOK SCRIPT MISSING: $f -- ") + "[^\"]+" + esc(tailF) + "$"),
    W: new RegExp("^" + esc(pf + "{ echo " + Q + "WARN: $f missing -- ") + "[^\"]+" + esc(tailW) + "$"),
    O: new RegExp("^" + esc(pf + "exit 0; exec bash " + Q + "$f" + Q) + "$"),
    U: new RegExp("^" + esc("exec bash " + Q + PU + Q) + "$"),
  };
  for (const k of Object.keys(forms)) if (forms[k].test(cmd)) return [m[1], k];
  return [m[1], "OTHER"];
}
function userform(h) {
  const a = h.args;
  if (!Array.isArray(a) || a.length < 3) return null;
  const m = /([A-Za-z0-9_-]+)\.sh$/.exec(a[a.length - 1]);
  if (!m) return null;
  const t = String(a[1]);
  let k = "OTHER";
  if (/HOOK SCRIPT MISSING/.test(t) && /exit 2; \}; \. "\$0"$/.test(t)) k = "UF";
  else if (/\|\| exit 0; \. "\$0"$/.test(t)) k = "UO";
  else if (/(^|; )\. "\$0"$/.test(t) && !/exit/.test(t.split("unset p s;").pop())) k = "UU";
  return [m[1], k];
}
const out = [];
if (label.startsWith("agent:")) {
  let ev = "", mt = "";
  for (const l of fs.readFileSync(file, "utf8").split("\n")) {
    let m;
    if ((m = /^  ([A-Za-z]+):\s*$/.exec(l))) { ev = m[1]; mt = ""; }
    else if ((m = /^\s*- matcher: "(.*)"\s*$/.exec(l))) mt = m[1];
    else if ((m = /^\s*command: "(.*)"\s*$/.exec(l)) && /hooks\//.test(m[1])) {
      const r = projform(m[1].replace(/\\"/g, Q));
      if (r) out.push([label, ev, mt, r[0], r[1]].join(";"));
    }
  }
} else {
  const d = JSON.parse(fs.readFileSync(file, "utf8"));
  for (const ev of Object.keys(d.hooks || {}))
    for (const g of d.hooks[ev])
      for (const h of g.hooks) {
        const r = h.args ? userform(h) : projform(String(h.command));
        if (r) out.push([label, ev, g.matcher || "", r[0], r[1]].join(";"));
      }
}
if (out.length) console.log(out.join("\n"));'
c71_x() { node -e "$C71_JS" "$1" "$2"; }
# The frozen table lives in ONE fixture, shared with the sync server's test
# (server/tests/test_template_sync_settings_hooks.py). FAIL-CLOSED: an unreadable
# or empty fixture leaves C71_TABLE empty, which check 71 and the 6b control
# both report red (never a silent pass on an empty table).
C71_FIXTURE="server/tests/fixtures/hook-registrations-v4.4.0.json"
C71_TABLE=$(node -e 'const r=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).rows;if(!Array.isArray(r)||!r.every(x=>typeof x==="string"))process.exit(1);console.log(r.join("\n"))' "$C71_FIXTURE" 2>/dev/null) || C71_TABLE=""

# 21c-3f. CONTROL for the sync skill's hook-reference collector (v2.2.6).
#
#      Step 6b is the ONLY check a consumer runs to confirm their hooks are
#      wired. Until v2.2.6 it said to collect the reference "on a `command:`
#      line" — but the hook path sits AFTER an escaped quote inside that value,
#      so the obvious implementation truncates at the escape and recovered ZERO
#      from settings.json. A consumer printed `Hooks verified: 5 referenced,
#      5 present` with seven hooks unchecked; their 5 came entirely from the
#      step's two UNANCHORED greps. A PARTIAL result is what let it survive a
#      release — a zero would have looked broken.
#
#      This runs the pattern AS WRITTEN IN SKILL.md (not a copy of it) against a
#      real shipped settings.json, and compares the result against an
#      INDEPENDENTLY SOURCED set: the hook paths in the registration strings'
#      own path assignments (`f=\"...hooks/X.sh\"` and `exec bash \"...hooks/X.sh\"`,
#      v4.4.0; the F/W messages print $f, so the old message-sourced set would be
#      EMPTY and the check would pass on 0 of 0). The collector must also return AT
#      LEAST one reference per F+W+O+U entry of templates/general (the frozen table
#      of check 71), and a copy with the paths blanked must fall below that floor.
#      Re-anchoring the skill turns this red.
#      v5.0: the templates register no hooks/ script any more (only the inline
#      plugin-off guard), so the control reads the frozen v4.6.1 template settings
#      (scripts/fixtures/v461-template-settings.json): the shape a v4 consumer still
#      carries when step 6b runs against it.
skf="skills/sync-template/SKILL.md"
sksettings="scripts/fixtures/v461-template-settings.json"
if [ ! -f "$skf" ] || [ ! -f "$sksettings" ]; then
  ko "6b collector control: $skf or $sksettings missing"
else
  sk_pat=$(grep -o "grep -o 'hooks/[^']*'" "$skf" | head -1 | sed "s/^grep -o '//; s/'$//")
  if [ -z "$sk_pat" ]; then
    ko "6b collector control: no \`grep -o 'hooks/...'\` collector found in $skf step 6b — the step lost its path-shaped extractor"
  else
    sk_got=$(grep -o "$sk_pat" "$sksettings" | sort -u)
    sk_exp=$(grep -oE '(f=|exec bash )\\"[^ ]*hooks/[A-Za-z0-9_.-]+\.sh' "$sksettings" | sed 's|.*/hooks/|hooks/|' | sort -u)
    sk_all=$(grep '"command":' "$sksettings" | grep -o "$sk_pat" | grep -c .)
    sk_min=$(printf '%s\n' "$C71_TABLE" | grep -c '^general;.*;[FWOU]$')
    sk_ctl=$(sed 's|hooks/|hoox/|g' "$sksettings" | grep '"command":' | grep -o "$sk_pat" | grep -c .)
    sk_missing=$(printf '%s\n' "$sk_exp" | grep -Fxv -f <(printf '%s\n' "$sk_got") 2>/dev/null)
    sk_n=$(printf '%s\n' "$sk_got" | grep -c .)
    sk_m=$(printf '%s\n' "$sk_exp" | grep -c .)
    if [ -n "$sk_missing" ]; then
      ko "6b collector control: the skill's collector recovered $sk_n path(s) but MISSED $(printf '%s\n' "$sk_missing" | grep -c .) of the $sk_m independently-sourced ones — it is anchoring and under-collecting"
      printf '%s\n' "$sk_missing" | sed 's/^/      /'
    elif [ "$sk_n" -lt "$sk_m" ]; then
      ko "6b collector control: collector returned $sk_n < $sk_m independently-sourced references"
    elif [ "$sk_m" -eq 0 ] || [ "$sk_min" -eq 0 ] || [ "$sk_all" -lt "$sk_min" ]; then
      ko "6b collector control: the collector found $sk_all reference(s) (independent set $sk_m), fewer than the $sk_min F+W+O+U registrations of templates/general -- or the independent set is empty and the check would pass on 0 of 0"
    elif [ "$sk_ctl" -ge "$sk_min" ]; then
      ko "6b collector control: the collector still returned $sk_ctl >= $sk_min references on a copy with the hooks/ paths blanked -- the minimum-count assertion cannot go red"
    else
      ok "6b collector control: the skill's own collector recovers $sk_all reference(s) ($sk_n distinct), covering all $sk_m independently sourced from the registration strings, at least the $sk_min registrations of the frozen table; a blanked copy returns $sk_ctl and goes red"
    fi
  fi
fi

# 21c-2f. NO `exit 1` IN A REGISTERED HOOK — it is warn-and-ALLOW (v2.2.5 r4).
#
#         The harness treats every non-zero, non-2 PreToolUse exit as a
#         NON-BLOCKING error and lets the tool call proceed. So `|| exit 1` in a
#         GATE reads as "could not determine, carry on" — cannot-determine
#         permits, the shape this release keeps closing. pre-commit-test.sh had
#         two (`cd "$REPO_PATH" || exit 1`); a failing cd let the commit through
#         ungated.
#
#         Reaching those sites needs the directory to vanish between the
#         PROJECT_CONTEXT.md grep and the cd — a race no fixture can honestly
#         drive — so the property is asserted structurally here instead.
#         run-gate.sh is excluded on purpose: it is a RUNNER, not a registered
#         hook, and its `cd "$REPO_TOP" || exit 1` is documented to stay 1.
hook_exit1=$(grep -nE 'exit 1( |;|$)' hooks/pre-commit-test.sh hooks/gate-before-merge.sh hooks/no-push-main.sh 2>/dev/null \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' || true)
if [ -z "$hook_exit1" ]; then
  ok "no 'exit 1' in the registered git gates — a non-2 PreToolUse exit is warn-and-allow"
else
  ko "warn-and-allow: 'exit 1' in a registered hook lets the tool call PROCEED — use exit 2: $(printf '%s' "$hook_exit1" | head -3 | tr '\n' ' ')"
fi
#
#         THIS CENSUS READS SOURCE AND CANNOT REACH CONFIG DATA (v2.2.5 round 5).
#         It was green at 9baa446 while pre-commit-test.sh exited 1 in practice:
#         the `exit 1` arrived as a consumer's `**Test**` VALUE and was eval'd in
#         the hook's own shell. "This hook never exits anything but 0 or 2" was
#         true of the text and false of the process. A source census cannot
#         enumerate what a consumer may write, so the behavioural counterpart is
#         R5g in scripts/test-hooks.sh — it drives the hook with `exit`- and
#         `exec`-bearing **Test** values. Neither one subsumes the other; do not
#         delete either on the strength of the other being green.

# 21c-2h. THE `eval "$TEST_CMD"` BOUNDARY HAS NO TERMINAL ARM (v2.2.5 round 5).
#
#         Round 4 declined to clamp 78 at that boundary and the reasoning stands:
#         with no terminal arm there, a clamp assignment is UNOBSERVABLE — delete
#         it and every assertion stays green, which is the decorative-guard shape
#         this release forbids. But what makes the absence safe is a fact about
#         TODAY, and a comment defends against a reader, not against a refactor.
#         The person who adds a terminal arm is exactly the person not reading the
#         note about hypothetical terminal arms.
#
#         So the ABSENCE is asserted mechanically, and this census guards a
#         NEGATIVE: it is green while nothing keys on the terminal code below the
#         eval, and red the day someone adds one. The failure message names the
#         prerequisite rather than the symptom — a terminal arm there needs a
#         provenance channel FIRST, because a 78 arriving from an arbitrary
#         consumer command is a child's number with nothing behind it.
#
#         Positional by necessity, like 21c-2d: the same test on line ~153 is the
#         run-gate.sh branch and is LEGITIMATE (run-gate.sh clamps its own 78
#         keyed on the marker it created, so a 78 emerging from it carries
#         provenance). Whole-file grepping would be red on day one. Comment lines
#         are excluded — the prose below the eval discusses 78 at length.
#
#         Not the same guard as R5f/R5g in test-hooks.sh: this file is the
#         toolkit's own per-commit `**Test**`, test-hooks.sh is not (it runs only
#         under the full `**Gate**`). Same property, two cadences.
PCT_HOOK="hooks/pre-commit-test.sh"
pct_eval_ln=$(grep -n 'eval "\$TEST_CMD"' "$PCT_HOOK" | head -1 | cut -d: -f1)
if [ -z "$pct_eval_ln" ]; then
  ko "eval-boundary census: cannot locate 'eval \"\$TEST_CMD\"' in $PCT_HOOK — the boundary moved or was renamed; re-point this census before trusting it"
else
  pct_term=$(tail -n +"$pct_eval_ln" "$PCT_HOOK" \
    | grep -nE 'GC_TERMINAL_RC|-(eq|ne)[[:space:]]+78' \
    | grep -vE '^[0-9]+:[[:space:]]*#' || true)
  if [ -z "$pct_term" ]; then
    ok "$PCT_HOOK: no terminal arm below the eval boundary (line $pct_eval_ln) — a child's 78 has no provenance and must stay retryable"
  else
    ko "$PCT_HOOK: a TERMINAL ARM appeared below the eval boundary (line $pct_eval_ln). \$TEST_CMD is an arbitrary consumer command, so a 78 there is a CHILD's number with no provenance — branching on it hands a plain test failure the 'cannot succeed as configured' remedy, which is inverted advice. PREREQUISITE: give this boundary a provenance channel (as run-gate.sh has, keyed on the marker it writes) BEFORE adding the arm; the number alone cannot earn it. Offending line(s), offset from $pct_eval_ln: $(printf '%s' "$pct_term" | head -3 | tr '\n' ' ')"
  fi
fi

# 21c-2d. The RUN_GATE_ACTIVE test must PRECEDE the not-a-git-repository guard
#         in hooks/run-gate.sh (v2.2.5 round 4).
#
#         The second terminal guard (`:74`) does NOT touch the provenance marker,
#         which is safe ONLY because a nested invocation always exits at the
#         recursion guard first and can never reach it. That makes `:74`
#         top-level-only, where no outer clamp exists to mislead. Reorder the two
#         and a nested run-gate.sh in a non-repo cwd starts exiting 78 with no
#         marker — clamped to 1, the self-reference diagnosis lost.
#
#         A COMMENT CANNOT ENFORCE AN ORDERING; this can, and it fails on the
#         edit that breaks it. It is honest about being positional: the safety
#         here genuinely IS positional, so a positional assertion is not a proxy
#         for the property — it is the property. The comment in run-gate.sh stays
#         too: it carries the WHY, which a line-number census cannot. Same
#         pairing as GC_KEY_PRE.
rg_active_ln=$(grep -n 'RUN_GATE_ACTIVE:-' hooks/run-gate.sh | head -1 | cut -d: -f1)
rg_norepo_ln=$(grep -n 'not inside a git repository' hooks/run-gate.sh | head -1 | cut -d: -f1)
if [ -z "$rg_active_ln" ] || [ -z "$rg_norepo_ln" ]; then
  ko "run-gate.sh guard ordering: could not locate both guards (RUN_GATE_ACTIVE=${rg_active_ln:-<none>}, not-a-repo=${rg_norepo_ln:-<none>})"
elif [ "$rg_active_ln" -lt "$rg_norepo_ln" ]; then
  ok "run-gate.sh: the RUN_GATE_ACTIVE guard precedes the not-a-git-repository guard (line $rg_active_ln < $rg_norepo_ln)"
else
  ko "run-gate.sh guard ordering INVERTED: RUN_GATE_ACTIVE at line $rg_active_ln must come BEFORE the not-a-git-repository guard at line $rg_norepo_ln — otherwise a nested run exits 78 without the provenance marker and the outer clamp swallows it"
fi

# 21c-2e. NO BARE `78` in hooks/ (v2.2.5 round 4).
#
#         GC_TERMINAL_RC has a drift census (21c-2b) but nothing asserted that a
#         THIRD site could not appear spelled as a literal, bypassing the
#         constant entirely and drifting silently the next time the value moves.
#         None exists today; this keeps it that way. The target is the literal
#         USED as the value — `exit 78`, `-eq 78`, `-ne 78`, `<VAR>=78` — so the
#         constant's own two definitions and the prose that explains the number
#         (comments, the --help text) are not matched. A doc string cannot make
#         a caller test the wrong code; a bare literal can.
bare78=$(grep -nE '(exit[[:space:]]+78|-(eq|ne)[[:space:]]+78|[A-Za-z_][A-Za-z0-9_]*=78)([^0-9]|$)' hooks/*.sh hooks/lib/*.sh plugins/*/hooks/*.sh plugins/*/hooks/lib/*.sh 2>/dev/null \
  | grep -v 'GC_TERMINAL_RC=78' \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' || true)
if [ -z "$bare78" ]; then
  ok "no bare 78 in hooks/ — the terminal code is only ever GC_TERMINAL_RC"
else
  ko "bare 78 literal in hooks/ (use GC_TERMINAL_RC): $(printf '%s' "$bare78" | head -3 | tr '\n' ' ')"
fi

# 21c-2f. RUN_GATE_TERMINAL is exported BEFORE the gate command runs (v2.3.0).
#
#         v2.3.0 documented the terminal contract for consumer `**Gate**`
#         commands (docs/verification.md): print the remedy, touch
#         $RUN_GATE_TERMINAL, exit 78. That promotes the variable from an
#         internal provenance detail to a PUBLIC NAME. A refactor that moved the
#         export below `bash -c "$GATE_CMD"` — or dropped the `export` and left
#         a plain assignment — would leave every consumer preflight seeing an
#         empty value, skipping the touch, and having its 78 clamped to 1: the
#         exact silent failure the contract exists to prevent, and green
#         everywhere because the fallback IS the pre-contract behaviour.
#
#         Positional by necessity and by nature, like 21c-2d: "before the gate
#         runs" IS an ordering property, so a line-number comparison is not a
#         proxy for it. The R5h fixture in test-hooks.sh catches the same
#         reorder at RUNTIME; this file is the toolkit's own per-commit
#         `**Test**` and test-hooks.sh is not — same property, two cadences.
rgt_exp_ln=$(grep -n '^export RUN_GATE_TERMINAL$' hooks/run-gate.sh | head -1 | cut -d: -f1)
rgt_cmd_ln=$(grep -n 'bash -c "\$GATE_CMD"' hooks/run-gate.sh | head -1 | cut -d: -f1)
if [ -z "$rgt_exp_ln" ] || [ -z "$rgt_cmd_ln" ]; then
  ko "run-gate.sh terminal contract: could not locate both anchors (export RUN_GATE_TERMINAL=${rgt_exp_ln:-<none>}, bash -c \"\$GATE_CMD\"=${rgt_cmd_ln:-<none>}) — the PUBLIC contract in docs/verification.md tells consumers to touch \$RUN_GATE_TERMINAL, so re-point this assertion before trusting it"
elif [ "$rgt_exp_ln" -lt "$rgt_cmd_ln" ]; then
  ok "run-gate.sh: RUN_GATE_TERMINAL is exported before the gate command runs (line $rgt_exp_ln < $rgt_cmd_ln)"
else
  ko "run-gate.sh: RUN_GATE_TERMINAL is exported at line $rgt_exp_ln, AFTER the gate command at line $rgt_cmd_ln — a consumer preflight following the documented contract (docs/verification.md) would see an empty value, skip the touch, and have its terminal 78 clamped to 1. Silent, and green"
fi

# 21c-2g. The sync-template SKILL body carries a version marker, and it matches
#         VERSION (v2.2.5 round 4).
#
#         A running session obeys the body it LOADED, not the file on disk —
#         measured: an installed SKILL.md identical to the release while live
#         sessions still executed the previous version's steps, with the drift
#         check reporting clean throughout. The marker is what lets step 1 catch
#         that on the NEXT invocation and lets a session state which body it is
#         running. A marker that silently stops tracking VERSION is worse than
#         none: it would assert equality between two stale strings.
SKILL_MD="skills/sync-template/SKILL.md"
want_marker="v$(head -1 VERSION 2>/dev/null | tr -d '\r')"
got_marker=$(grep -m1 -o 'SYNC-TEMPLATE-SKILL-VERSION: [^ ]*' "$SKILL_MD" 2>/dev/null | sed 's/.*: //')
if [ "$got_marker" = "$want_marker" ]; then
  ok "sync-template SKILL.md carries the body version marker ($got_marker, matches VERSION)"
else
  ko "sync-template SKILL.md marker '${got_marker:-<none>}' does not match VERSION '$want_marker' — a stale session could not be detected"
fi
# ...and step 1 must actually USE it. A marker nothing reads is decoration.
# v5.0: under the plugin ~/.claude/skills/sync-template is missing or a stale v4 copy, so
# step 1 no longer greps it; it states the marker and passes it to template_load_manifest
# as skill_version=, and the server's refusal is the stale-body check.
if [ "$(grep -c 'SYNC-TEMPLATE-SKILL-VERSION' "$SKILL_MD" 2>/dev/null)" -ge 2 ] \
   && grep -qF 'template_load_manifest(project_path=".", skill_version=' "$SKILL_MD" 2>/dev/null; then
  ok "sync-template SKILL.md step 1 states the marker and passes it to the server as skill_version"
else
  ko "sync-template SKILL.md defines the version marker but nothing reads it — step 1 must state it and pass skill_version= to template_load_manifest"
fi

# 21c-3. The sync-template placeholder sweep is BOM-tolerant too (v2.2.4).
#
#        Same class as 21c-2, one layer out: the sweep is the skill's own
#        detector for unfilled placeholders and it runs on CONSUMER files, where
#        BOMs actually occur. Arm 1 (`^`-anchored markdown) fails CLEAN — a
#        placeholder on line 1 behind a BOM is missed silently; arm 2's comment
#        filter fails NOISY — a BOM'd comment stops reading as a comment. Both
#        arms carry `\(${BOM}\)\?`; this asserts neither loses it. The JSON arm
#        added in round 7 is deliberately NOT counted here — it has neither a
#        `^` anchor nor a comment filter, which are the only two things a BOM
#        breaks, so BOM tolerance is not a property it can have or lose.
SWEEP_SKILL="skills/sync-template/SKILL.md"
sweep_arms=$(grep -c '{{\[A-Z_\]\\{2,\\}}}' "$SWEEP_SKILL" 2>/dev/null)
sweep_bom=$(grep -c 'BOM}\\)\\?' "$SWEEP_SKILL" 2>/dev/null)
if [ ! -f "$SWEEP_SKILL" ]; then
  ko "$SWEEP_SKILL missing — the placeholder sweep census cannot run"
elif [ "$sweep_bom" -ge 2 ]; then
  ok "placeholder sweep: the markdown and shell arms in $SWEEP_SKILL are BOM-tolerant"
else
  ko "placeholder sweep: only $sweep_bom of the markdown+shell arms in $SWEEP_SKILL carry the optional BOM prefix (the markdown arm would fail CLEAN, the shell arm noisy) — $sweep_arms sweep lines seen"
fi

# 21c-3b. NO PLACEHOLDER IN AN EXECUTABLE POSITION under user-level-reference/
#         (v2.2.5 round 5). THE HOOKS' CORRECTNESS — not the drift check's.
#
#         The user-level install is VERBATIM: nothing substitutes `{{...}}` at
#         user level, unlike the project bootstrap. That property is what makes
#         verify-user-level-drift.sh's blob-versus-tag comparison a legitimate
#         baseline, and it is asserted over there. It says NOTHING about whether
#         the files WORK, and the two come apart exactly where it matters:
#
#           A placeholder added in a shell VALUE position keeps verbatim-install
#           true, keeps the blob comparison green, and makes the hook execute a
#           literal `{{...}}`. Drift reports 0 and the hook is broken.
#
#         That is v2.2.0's `- **Protected branches**: {{DEFAULT_BRANCH}}` — a
#         config value read as data — one directory over. Only this assertion
#         catches the failure worth catching.
#
#         USE THE REFINED SWEEP ARMS, NOT A PLAIN GREP. A naive
#         `grep -rn '{{[A-Z_]\{2,\}}}' user-level-reference` returns 29 hits, not
#         one of them actionable: .mcp.json.template 12 (a never-installed
#         template whose placeholders are SUPPOSED to be unfilled), README.md 8,
#         SKILL.md 6 and git-cmd.sh 2 + pre-commit-test.sh 1 (comments) — and the
#         SKILL.md set includes the passage documenting this exact false
#         positive. Shipped that way the assertion is red on day one,
#         permanently, and gets disabled by someone whose reasoning looks sound.
#         Measured with the refined arms: shell 0, markdown 0 — the number pinned
#         below. Prose ABOUT a placeholder is not a placeholder.
#
#         SCANNED SURFACE, STATED BECAUSE 0 IS OTHERWISE OVERREAD: `*.sh` and
#         `*.md` ONLY. JSON is NOT scanned here — it is scanned by 21c-3c
#         immediately below, which closed round 6's residual. Do not widen these
#         two arms to `*.json`: their refinements (comment-line exclusion, the
#         `- **Key**: value` shape) exist because shell and markdown carry prose
#         that legitimately mentions placeholders, and JSON needs none of it.
#
#         BORN WITH ITS CONTROL, IN BAND. A sweep that matches nothing also
#         reports 0, so before trusting the number the detector is driven against
#         a planted fixture every run: a placeholder in a shell VALUE line must
#         be found, and the same placeholder in a BOM'd comment must not. If
#         either self-test fails, the 0 below means the detector is inert and is
#         reported as such rather than as a pass.
ULR_BOM=$(printf '\357\273\277')
ulr_sweep_sh() {   # <dir>... -> executable-position placeholder hits in *.sh
  grep -rn --include='*.sh' -- '{{[A-Z_]\{2,\}}}' "$@" 2>/dev/null \
    | grep -v ":[0-9]*:\(${ULR_BOM}\)\?[[:space:]]*#"
}
ulr_sweep_md() {   # <dir>... -> placeholders on a `- **Key**: value` config line
  grep -rn --include='*.md' -- \
    "^\(${ULR_BOM}\)\?[-*[:space:]]*\*\*[^*]\+\*\*:.*{{[A-Z_]\{2,\}}}" "$@" 2>/dev/null
}
ULRFIX=$(mktemp -d)
# The planted placeholder is ASSEMBLED, never spelled literally in an executable
# line of this file: a fixture that trips a future sweep pointed at scripts/ is
# how a detector acquires its first false positive.
ULR_PH=$(printf '{{%s}}' TEST_COMMAND)
printf 'TEST_CMD="%s"\n'              "$ULR_PH"             > "$ULRFIX/value.sh"
printf '%s# note: %s goes here\n'     "$ULR_BOM" "$ULR_PH"  > "$ULRFIX/comment.sh"
printf -- '- **Test**: %s\n'          "$ULR_PH"             > "$ULRFIX/value.md"
printf 'Prose mentioning %s inline.\n' "$ULR_PH"            > "$ULRFIX/prose.md"
ulr_pos_sh=$(ulr_sweep_sh "$ULRFIX" | grep -c 'value\.sh')
ulr_neg_sh=$(ulr_sweep_sh "$ULRFIX" | grep -c 'comment\.sh')
ulr_pos_md=$(ulr_sweep_md "$ULRFIX" | grep -c 'value\.md')
ulr_neg_md=$(ulr_sweep_md "$ULRFIX" | grep -c 'prose\.md')
if [ "$ulr_pos_sh" -eq 1 ] && [ "$ulr_neg_sh" -eq 0 ] && [ "$ulr_pos_md" -eq 1 ] && [ "$ulr_neg_md" -eq 0 ]; then
  ok "executable-position sweep: detector verified live (shell value hit / BOM'd comment ignored, md value hit / prose ignored)"
  ulr_hits=$( { ulr_sweep_sh user-level-reference skills output-styles; ulr_sweep_md user-level-reference skills output-styles; } | grep -c . )
  if [ "$ulr_hits" -eq 0 ]; then
    ok "user-level-reference/ + skills/ + output-styles/ (*.sh + *.md only): 0 placeholders in an EXECUTABLE position (a hook would run a literal {{...}})"
  else
    ko "user-level-reference/ + skills/ + output-styles/ (*.sh + *.md only): $ulr_hits placeholder(s) in an EXECUTABLE position — the user-level install substitutes NOTHING, so a shipped hook will run the literal {{...}}: $( { ulr_sweep_sh user-level-reference skills output-styles; ulr_sweep_md user-level-reference skills output-styles; } | head -3 | tr '\n' ' ')"
  fi
else
  ko "executable-position sweep is INERT — its own self-test failed (shell hit=$ulr_pos_sh want 1, shell comment=$ulr_neg_sh want 0, md hit=$ulr_pos_md want 1, md prose=$ulr_neg_md want 0). A detector that matches nothing also reports 0; do NOT read the count below as a pass."
fi
rm -rf "$ULRFIX"

# 21c-3c. NO PLACEHOLDER IN A SHIPPED *.json (v2.2.5 round 7). Closes the
#         residual 21c-3b recorded in round 6 rather than re-dating it.
#
#         WHY JSON IS THE CHEAPEST ARM, NOT THE MOST EXPENSIVE. The `*.sh` and
#         `*.md` arms above needed careful refinement — comment-line exclusion,
#         the `- **Key**: value` shape — precisely because those formats carry
#         prose and comments that LEGITIMATELY mention placeholders (which is
#         why a plain grep flags the skill passage documenting that fact).
#         JSON has no comments. Any `{{...}}` in a .json file is in a VALUE by
#         construction, so this is a bare grep: no exclusions, no shape
#         requirement, no false-positive class to tune. The excluded surface was
#         the one needing the least work to include, which inverts the usual
#         reason for excluding something and is probably why nobody noticed.
#
#         AND IT IS THIS RELEASE'S OWN CLASS. A `.claude/settings.json` hook
#         `command` is an EXECUTABLE position: a literal `{{...}}` there is a
#         path that does not resolve -> 127 -> fail-open. Measured on
#         templates/general/.claude/settings.json and reproduced byte-identical
#         on a live consumer: 30 `command` strings, 9 of them mentioning a 127
#         guard. Not a claim of 21 live holes — it depends which hook each wires
#         — but the ratio is the point: the surface no sweep covered is the
#         surface where a missing path fails open BY DEFAULT, and the 127
#         wrapper is the exception rather than the rule.
#
#         SCOPE BY OWNERSHIP, NEVER A FILESYSTEM WALK. JSON needs no
#         content-shape tuning; it DOES need scope discipline — two different
#         things, and conflating them is what makes a JSON arm look naive.
#         Measured on a real machine: `find ~/.claude -name '*.json'` is 3430
#         files with ONE hit, in a dated backup nothing reads, carrying
#         `{{GUIDE_TEMPLATE}}`/`{{USAGE_DATA}}`/`{{WINDOW_DAYS}}` — ANOTHER
#         TOOL's keys. Red on its first run for a benign reason: the exact
#         "reports a problem forever, gets disabled within a week by someone
#         whose reasoning looks sound" failure, reappearing inside the arm
#         designed from the argument against it. So this census scopes to the
#         two trees we OWN and never touches $HOME. And do NOT scope by
#         filtering on known toolkit key names: that rots the first time a key
#         is added, and it would hide a genuine unfilled placeholder under the
#         new one. Scope is the right axis; the key set is not.
#
#         WHY user-level-reference/ RATHER THAN THE LIVE ~/.claude TREE, AND THE
#         DEPENDENCY THAT MAKES THAT SUFFICIENT — READ BOTH HALVES. The only
#         user-level JSON the toolkit ships is user-level-reference/settings.json
#         (ONE file, versus 3430 in a walk), and verify-user-level-drift.sh
#         deliberately excludes settings.json as USER-OWNED — so a live-tree
#         check would be inspecting the user's own file. Our obligation is that
#         what we SHIP carries no unfilled placeholder in an executable
#         position. That repo-side census is SUFFICIENT for the user-level tree
#         ONLY BECAUSE THE USER-LEVEL INSTALL IS VERBATIM: reference clean +
#         verbatim install => live copy clean, by construction. That verbatim
#         property is asserted separately, in verify-user-level-drift.sh's
#         header (round 5). **These two look like independent checks and are one
#         argument with two halves** — if the verbatim-install assertion ever
#         goes red, this census stops implying anything at all about installed
#         copies. Do not let a cleanup drop either one as overlapping with the
#         other.
#
#         v5.0: the `hooks` block of user-level-reference/settings.json is plain
#         (the render script is retired; the plugin's hooks.json registers the
#         toolkit hooks), so the census has no allowlisted path any more, and
#         verify-hooks reports a leftover `@X@` in a live settings file.

#         AND FOR THE PROJECT TREE THIS CENSUS IS NECESSARY BUT NOT SUFFICIENT,
#         WHICH CUTS THE OPPOSITE WAY. The project install is NOT verbatim: it
#         substitutes, and per sync-template SKILL.md `template_apply_file`
#         substitutes only placeholders present in THE PROJECT's manifest, so a
#         key the manifest predates lands as a literal in the consumer's file
#         while the template it came from is clean. That is the v2.2.0 chain
#         exactly — template correct -> substitution incomplete -> consumer
#         carries `- **Protected branches**: {{DEFAULT_BRANCH}}` -> trunk
#         silently unprotected — with a template-side census GREEN THROUGHOUT.
#         An install defect, not a shipping defect. The skill's consumer-side
#         JSON arm is the only detector for that class; this census cannot see
#         it. The two are asymmetric in construction (that arm can use
#         `git ls-files`, this one cannot for its user-level half) though
#         symmetric in intent — do not harmonise them into one walk.
#
#         BORN WITH ITS CONTROLS, IN BAND, AND THE NEGATIVE IS THE POINT. A
#         sweep that matches nothing also reports 0, so the detector is driven
#         against planted fixtures every run. The POSITIVE (in-scope value ->
#         found) proves it detects; the NEGATIVE (same placeholder OUTSIDE the
#         scoped set -> not found) is what makes the SCOPING testable — without
#         it the next person widens this back to a filesystem walk and nothing
#         goes red. The second negative pins the `--include='*.json'` extension
#         carve-out for `.mcp.json.template`, which is never installed and whose
#         placeholders are SUPPOSED to be unfilled.
JSONFIX=$(mktemp -d)
# Assembled, never spelled literally in an executable line — a fixture that
# trips a future sweep pointed at scripts/ is how a detector acquires its first
# false positive.
JSON_PH=$(printf '{{%s}}' GATE_COMMAND)
# v4.4.0 C1: widened from `{{X}}` to `{{X}}` OR `@X@` (@[A-Z]+@). Since v5.0 no shipped JSON carries a
# placeholder (the user-level hooks block is plain, the plugin registers the rest): every hit is a defect.
# A hand-copied `@BASH@` command would be a non-blocking spawn error, i.e. a user protection failing open.
json_census() {   # <root>... -> placeholder hits in *.json under those roots
  grep -rn --include='*.json' -e '{{[A-Z_]\{2,\}}}' -e '@[A-Z][A-Z]*@' "$@" 2>/dev/null
}
mkdir -p "$JSONFIX/scoped" "$JSONFIX/unscoped"
printf '{ "command": "%s" }\n' "$JSON_PH" > "$JSONFIX/scoped/in.json"
printf '{ "command": "%s" }\n' "$JSON_PH" > "$JSONFIX/unscoped/out.json"
printf '{ "command": "%s" }\n' "$JSON_PH" > "$JSONFIX/scoped/mcp.json.template"
json_pos=$(json_census "$JSONFIX/scoped" | grep -c 'in\.json')
json_neg_scope=$(json_census "$JSONFIX/scoped" | grep -c 'out\.json')
json_neg_ext=$(json_census "$JSONFIX/scoped" | grep -c 'json\.template')
# the @X@ form: a hit anywhere, user-level-reference/settings.json included
mkdir -p "$JSONFIX/at/templates/x" "$JSONFIX/at/user-level-reference"
AT_PH=$(printf '@%s@' BASH)
printf '{ "command": "%s" }\n' "$AT_PH" > "$JSONFIX/at/templates/x/s.json"
printf '{ "command": "%s" }\n' "$AT_PH" > "$JSONFIX/at/user-level-reference/settings.json"
printf '{ "command": "%s" }\n' "$AT_PH" > "$JSONFIX/at/user-level-reference/other.json"
json_at_hits=$( (cd "$JSONFIX/at" && json_census templates user-level-reference) | cut -d: -f1 | LC_ALL=C sort | tr '\n' ' ')
if [ "$json_pos" -eq 1 ] && [ "$json_neg_scope" -eq 0 ] && [ "$json_neg_ext" -eq 0 ] && [ "$json_at_hits" = "templates/x/s.json user-level-reference/other.json user-level-reference/settings.json " ]; then
  ok "JSON placeholder census: detector verified live (in-scope value hit / out-of-scope ignored / *.json.template ignored / @X@ hit everywhere, including user-level-reference/settings.json)"
  json_hits=$(json_census templates user-level-reference | grep -c .)
  if [ "$json_hits" -eq 0 ]; then
    ok "templates/ + user-level-reference/ (*.json): 0 placeholders — a settings.json hook command is an executable position, so a literal {{...}} there is a 127 fail-open"
  else
    ko "templates/ + user-level-reference/ (*.json): $json_hits placeholder(s) in a shipped JSON file — JSON has no comments, so every one of these is in a VALUE: $(json_census templates user-level-reference | head -3 | tr '\n' ' ')"
  fi
else
  ko "JSON placeholder census is INERT — its own self-test failed (in-scope hit=$json_pos want 1, out-of-scope=$json_neg_scope want 0, *.json.template=$json_neg_ext want 0, @X@ hits='$json_at_hits' want 'templates/x/s.json user-level-reference/other.json user-level-reference/settings.json '). A detector that matches nothing also reports 0; do NOT read the count below as a pass."
fi
rm -rf "$JSONFIX"

# 21c-3d. The skill's CONSUMER-SIDE json arm still exists (v2.2.5 round 7).
#
#         Same house rule as 21c-2c: prose alone would drift back. 21c-3c above
#         covers what we SHIP; it is blind to the install-introduced class,
#         because the project bootstrap substitutes and a key the consumer's
#         manifest predates lands as a literal in THEIR file with our template
#         clean. The skill's json arm is the only detector for that, and it is
#         exactly the arm a tidy-up deletes as "redundant with the census".
#         Pinned on `git grep` specifically: a `git ls-files … | xargs grep`
#         rewrite would map both the clean case and a malformed one to xargs'
#         123, collapsing the two states the exit contract exists to separate.
if [ ! -f "$SWEEP_SKILL" ]; then
  ko "$SWEEP_SKILL missing — the consumer-side json arm census cannot run"
elif grep -q "^git grep .* -- '\*\.json'" "$SWEEP_SKILL"; then
  ok "placeholder sweep: the consumer-side json arm is present in $SWEEP_SKILL (git grep, tracked-files scope)"
else
  ko "placeholder sweep: $SWEEP_SKILL has NO runnable json arm — .claude/settings.json is then undetected at the consumer end, which is the only end that sees the install-introduced class (v2.2.0's {{DEFAULT_BRANCH}} chain)"
fi

# 21d. Every shipped shell script PARSES (v2.2.1).
#
#      Not hypothetical: `enforce-delegation.sh`, `read-size-gate.sh` and the
#      other node-program hooks embed their engine as a SINGLE-QUOTED shell
#      argument (`node -e '…'`). One apostrophe in that body — in a comment, in
#      prose, in "the PO's own command" — ends the shell string early, and the
#      whole hook stops working. `bash -n` catches it in one pass; nothing else
#      in this suite would, and on a node-less host the fixtures that noticed it
#      are skipped. Parser-free, so it runs everywhere.
for sf in hooks/*.sh hooks/lib/*.sh plugins/*/hooks/*.sh plugins/*/hooks/lib/*.sh scripts/*.sh; do
  [ -f "$sf" ] || continue
  if bash -n "$sf" 2>/dev/null; then
    ok "$sf parses"
  else
    ko "$sf has a SYNTAX ERROR — run: bash -n $sf (an apostrophe inside a node -e '…' body does this)"
  fi
done

# ---------------------------------------------------------------------------
# 22. The git-tools MCP write ops are denied (v2.1.1, consumer feedback).
#
#     v2.0 moved the git gates onto Bash|PowerShell. The git-tools MCP server is
#     registered at USER level, so it stays reachable in every project — and
#     under "defaultMode": "auto" an MCP git_push to main runs with no hook on
#     it. The deny list is what keeps the gates from being bypassable.
#
#     CORRECTED (v4.0.1, Task 8 fix rounds 2-3, ruling R23/R25): this
#     check's own comment used to read "denying a tool the server does not
#     expose is a harmless no-op." Measured false: check 50 (item 23)
#     established that a stale deny FAILS OPEN, not closed -- a denied
#     name the server doesn't export protects nothing, and an upstream
#     rename of a REAL denied tool would silently reopen it while this
#     check stayed green regardless, since it only checks the deny list's
#     own TEXT, never the server's actual tool set. `git_merge` and
#     `git_push_tags` were exactly this: denied names that never existed
#     in mcp-dev-servers (git_push already covers tag pushes via its own
#     `tags: bool` parameter). Removed from the deny list (check 50 is now
#     the check that verifies the remaining 5 against the real server);
#     this check's job stays narrower and unchanged -- the 5 names that
#     ARE real stay denied in every variant.
#
#     R26: this check's own hard-coded `GIT_MCP_DENY` list stays hard-coded
#     ON PURPOSE -- it IS the specification of intent (which write ops MUST
#     be denied), settings.json is the artifact it audits against that
#     spec, and check 50 is the separate check that verifies those names
#     still exist upstream in the real server. Deriving this list FROM
#     settings.json or from the server's own export list would make the
#     check a tautology (a file compared against a copy of itself); nobody
#     should "fix" that asymmetry.
# ---------------------------------------------------------------------------
echo
GIT_MCP_DENY="git_push git_commit git_revert git_rebase git_reset"
GIT_MCP_DENY_N=5
for v in $VARIANTS; do
  s="templates/$v/.claude/settings.json"
  missing=""
  for t in $GIT_MCP_DENY; do
    grep -q "\"mcp__git-tools__$t\"" "$s" || missing="$missing $t"
  done
  if [ -z "$missing" ]; then
    ok "$s: denies all $GIT_MCP_DENY_N git-tools write ops"
  else
    ko "$s: git-tools deny list missing:$missing"
  fi
  # The deny list is a scalpel, not a ban: the read ops must stay reachable, and
  # the gate's own preflight command must survive every settings.json rewrite.
  if grep -q '"mcp__git-tools__\*"' "$s"; then
    ok "$s: mcp__git-tools__* still allowed (read ops reachable)"
  else
    ko "$s: mcp__git-tools__* missing from allow — the read ops were banned too"
  fi
  # v5.0: projects run the gate as the plugin's cct-gate (spec §3.4).
  if grep -qF '"Bash(cct-gate*)"' "$s"; then
    ok "$s: Bash(cct-gate*) survives in allow"
  else
    ko "$s: Bash(cct-gate*) dropped from allow — the gate needs a prompt"
  fi
done
missing=""
for t in $GIT_MCP_DENY; do
  grep -q "\"mcp__git-tools__$t\"" user-level-reference/settings.json || missing="$missing $t"
done
if [ -z "$missing" ]; then
  ok "user-level-reference/settings.json: denies all $GIT_MCP_DENY_N git-tools write ops"
else
  ko "user-level-reference/settings.json: git-tools deny list missing:$missing"
fi
if grep -q '"mcp__git-tools__\*"' user-level-reference/settings.json; then
  ok "user-level-reference/settings.json: mcp__git-tools__* still allowed"
else
  ko "user-level-reference/settings.json: mcp__git-tools__* missing from allow"
fi

# ---------------------------------------------------------------------------
# 22b. The .env protection is a HOOK, not a deny rule (v3.0.3, queue item 28;
#      supersedes v2.2.0's BUG-6 enumeration, which this check used to assert).
#
#      The six `Read(.env…)` deny rules protected the right files and cost every
#      consumer their auto mode: Claude Code evaluates deny rules BEFORE the
#      classifier, and a read-only command with a RELATIVE path after a `cd`
#      cannot be statically proven not to hit one — so the harness prompted, and
#      auto mode could not approve. Subagents in worktrees do that on nearly
#      every read. The polarity of this check is therefore INVERTED on purpose:
#      the rules must be ABSENT and `hooks/deny-secret-reads.sh` must be
#      registered. Asserting only the absence would be half a check — that state
#      is also what "somebody deleted the protection" looks like.
# ---------------------------------------------------------------------------
echo
ENV_DENY='Read(.env) Read(.env.local) Read(.env.*.local) Read(.env.production) Read(.env.staging) Read(.env.development)'
for s in $(for v in $VARIANTS; do echo "templates/$v/.claude/settings.json"; done) user-level-reference/settings.json; do
  present=""
  for t in $ENV_DENY; do
    grep -qF "\"$t\"" "$s" && present="$present $t"
  done
  if [ -z "$present" ]; then
    ok "$s: no Read(.env…) deny rules (they prompted on every relative-path read)"
  else
    ko "$s: Read(.env…) deny rule(s) back:$present — they cost auto mode; the hook is the replacement"
  fi
  # Any Read() glob has the same static-path problem, so it must not return by
  # another spelling either.
  if grep -qE '"Read\([^"]*\)"' "$s"; then
    ko "$s: a Read(...) deny rule is present — every one of them triggers the static path check"
  else
    ok "$s: no Read(...) deny rule of any spelling"
  fi
  # v5.0: neither a variant nor the user-level reference registers it; the plugin
  # does, machine-wide (hooks/hooks.json, asserted below).
done
if hk_reg deny-secret-reads; then
  ok "hooks/hooks.json: registers deny-secret-reads (the protection every variant gets from the plugin)"
else
  ko "hooks/hooks.json: deny-secret-reads NOT registered — the .env files of every v5 project are unprotected"
fi
if [ -s hooks/deny-secret-reads.sh ]; then
  ok "hooks/deny-secret-reads.sh exists at the repo root"
else
  ko "hooks/deny-secret-reads.sh missing/empty — every settings.json above references a hook that is not there"
fi

# ---------------------------------------------------------------------------
# 23. SubagentStop matchers cover project-added language coders (v2.1.1).
#
#     An enumerated matcher ("^(coder|code-reviewer|tester|architect)$") reverts
#     a project's own `cpp-coder` wiring on every accept-template. The regex
#     below owns the shape instead of the list, so the template never has to
#     know a project's coder names.
#
#     R17 (v3.1): the regex itself is RETIRED. enforce-agent-contract.sh's
#     SubagentStop entry now carries NO matcher at all (fires unconditionally
#     for every subagent), and eligibility lives in the agent file's own
#     `pipeline:` frontmatter -- so a project's own <lang>-coder is covered by
#     adding the flag to ITS OWN agent file, never by editing settings.json.
#     The invariant this check protects (a project's language coder is never
#     silently unhooked) still holds; check 29 arms C/D/E now assert it via
#     the frontmatter flag instead of this regex.
# ---------------------------------------------------------------------------
echo
CODER_RE='"matcher": "^([a-z0-9]+-)?coder$'
for v in $VARIANTS; do
  s="templates/$v/.claude/settings.json"
  n=$(grep -cF "$CODER_RE" "$s")
  if [ "$n" -eq 0 ]; then
    ok "$s: no <lang>-coder-shaped SubagentStop matcher (retired under R17)"
  else
    ko "$s: still carries $n <lang>-coder-shaped SubagentStop matcher(s) -- should have been retired under R17"
  fi
  if grep -q '"matcher": "coder|dotnet-coder' "$s"; then
    ko "$s: still carries the enumerated coder matcher"
  else
    ok "$s: no enumerated coder matcher left"
  fi
done

# ---------------------------------------------------------------------------
# 24. Hook commands are cwd-independent (v2.1.2, consumer report #3).
#
#     `bash hooks/x.sh` resolves against the SHELL's cwd, not the project root.
#     A `cd` inside any earlier Bash call persists for the rest of the session,
#     so every later hook exits 127 and the 127-wrapper reports HOOK SCRIPT
#     MISSING for a file that is right there. The documented fix is the
#     `$CLAUDE_PROJECT_DIR` placeholder, which command hooks always get. It is
#     spelled `${CLAUDE_PROJECT_DIR:-.}` so a host that does not export the
#     variable degrades to the old cwd-relative behaviour rather than hard-
#     blocking every tool call on a 127.
#     NB: the permissions entry "Bash(bash hooks/run-gate.sh*)" is a prompt
#     pattern, not a hook command, and must survive — hence the command:-anchor.
# ---------------------------------------------------------------------------
echo
relhook=$(
  {
    grep -h '"command": "bash hooks/' templates/*/.claude/settings.json 2>/dev/null
    grep -h 'command: "bash hooks/' agents/*.md plugins/*/agents/*.md 2>/dev/null
  } | grep -c .
)
if [ "$relhook" -eq 0 ]; then
  ok "no hook command uses the cwd-relative 'bash hooks/' form"
else
  ko "$relhook hook command(s) still cwd-relative ('bash hooks/...') — they 127 after any cd"
  grep -n '"command": "bash hooks/' templates/*/.claude/settings.json 2>/dev/null
  grep -n 'command: "bash hooks/' agents/*.md plugins/*/agents/*.md 2>/dev/null
fi
#     The intermediate no-fallback form `bash "$CLAUDE_PROJECT_DIR/hooks/` is rejected by name.
NOFALLBACK_FORM='bash \"$CLAUDE_PROJECT_DIR/hooks/'
nofallback=$(
  {
    grep -hF "$NOFALLBACK_FORM" templates/*/.claude/settings.json 2>/dev/null
    grep -hF "$NOFALLBACK_FORM" agents/*.md plugins/*/agents/*.md 2>/dev/null
  } | grep -c .
)
if [ "$nofallback" -eq 0 ]; then
  ok "no hook command uses the no-fallback \$CLAUDE_PROJECT_DIR form"
else
  ko "$nofallback hook command(s) use \$CLAUDE_PROJECT_DIR without the :-. default — they hard-block if the host does not export it"
  grep -nF "$NOFALLBACK_FORM" templates/*/.claude/settings.json 2>/dev/null
  grep -nF "$NOFALLBACK_FORM" agents/*.md plugins/*/agents/*.md 2>/dev/null
fi
#     v5.0: the ${CLAUDE_PROJECT_DIR:-.} census (every hook command line naming a hooks/
#     script uses the fallback form) is retired: the templates and agents/ carry no hook
#     command naming a hooks/ script any more (check 13 asserts it for the templates,
#     check 75 for agents/), and the plugin's hooks/hooks.json runs its scripts from
#     ${CLAUDE_PLUGIN_ROOT}. The two rejections above still stop either old form returning.

# ---------------------------------------------------------------------------
# 25. PROJECT-CUSTOM region in agent definitions and AGENT_TEAM.md (v2.1.2,
#     consumer report #5). Mature downstreams accumulate hard-won lines in
#     their agent files; accept-template deleted them because only CLAUDE.md
#     carried the markers. The server's region split is file-agnostic, so
#     shipping the marker pair is the whole fix.
# ---------------------------------------------------------------------------
echo
# v5.0: the agents moved into the plugin (agents/), which no sync writes into a project,
# so only the synced AGENT_TEAM.md copies still need the region.
region_files=$(ls templates/*/AGENT_TEAM.md 2>/dev/null)
region_total=$(printf '%s\n' "$region_files" | grep -c .)
region_missing=""
for f in $region_files; do
  if [ "$(tail -n 1 "$f")" = "<!-- PROJECT-CUSTOM:END -->" ] \
     && grep -qF "<!-- PROJECT-CUSTOM:BEGIN" "$f"; then
    :
  else
    region_missing="$region_missing $f"
  fi
done
if [ "$region_total" -eq 0 ]; then
  ko "PROJECT-CUSTOM region check matched NO files (glob broken?) — passing vacuously"
elif [ -z "$region_missing" ]; then
  ok "all $region_total AGENT_TEAM.md files end with a PROJECT-CUSTOM region"
else
  ko "PROJECT-CUSTOM region missing/not-last in:$region_missing"
fi

# ---------------------------------------------------------------------------
# 26. templates/*/CLAUDE.md context-mode sentinel (v2.1.3 fix round 2, derived
#     over variants; retargeted in the v4.1 plan, Task 3 -- R-F). The region
#     this check originally anchored on (`PROJECT-CUSTOM:BEGIN`) is gone from
#     CLAUDE.md (spec sect 2); the sentinel's carrier line now sits directly
#     above the tail block's precedence sentence instead, per ruling R-F, so
#     the anchor moves with it. check 37's whole-file grep is the surviving
#     coarse instrument; this one still pins the sentinel's POSITION, not just
#     its presence.
# ---------------------------------------------------------------------------
echo
sentinel_missing=""
for v in $VARIANTS; do
  f="templates/$v/CLAUDE.md"
  [ -f "$f" ] || { sentinel_missing="$sentinel_missing $f(missing)"; continue; }
  line=$(grep -n -F 'Project-specific instructions live in the imported file below' "$f" | head -1 | cut -d: -f1)
  if [ -z "$line" ]; then
    sentinel_missing="$sentinel_missing $f(no-tail-block)"
    continue
  fi
  prev=$((line - 1))
  prevline=$(sed -n "${prev}p" "$f")
  case "$prevline" in
    *context-mode*) : ;;
    *) sentinel_missing="$sentinel_missing $f(line-$prev)" ;;
  esac
done
if [ -z "$sentinel_missing" ]; then
  ok "all $(printf '%s\n' "$VARIANTS" | wc -w) variant CLAUDE.md files carry the context-mode sentinel line above the tail block's precedence sentence"
else
  ko "CLAUDE.md context-mode sentinel missing/wrong line in:$sentinel_missing"
fi

# ---------------------------------------------------------------------------
# 26b. The WORKTREE_BASE default is ignored by every variant (v2.2.6),
#      re-shaped for v4.1.2 (spec §4): the default moved OUTSIDE the repo
#      (<toplevel>/../.worktrees/<project name>), so arm (c) below is now
#      CONDITIONAL, keyed on where the composed default actually RESOLVES --
#      not on the leading `../` in the literal, which a repo nested under its
#      own worktree base (`../<own-repo>/.wt` resolving back inside) would
#      make lie.
#
#      ONE authoritative value: setup-project.sh's WORKTREE_BASE_PARENT. The
#      .ps1 default, docs/templates.md, and all six gitignores are checked
#      AGAINST it rather than against a second copy of the literal -- three
#      independent copies is how they drift apart. If the value cannot be
#      determined the check REFUSES; an empty needle would make every arm
#      below vacuously green.
# ---------------------------------------------------------------------------
echo
wtb=$(grep -E '^WORKTREE_BASE_PARENT="' setup-project.sh 2>/dev/null | head -1 | sed 's/^WORKTREE_BASE_PARENT="//; s/".*$//')
case "$wtb" in
  ''|*'{{'*)
    ko "WORKTREE_BASE_PARENT: cannot determine it from setup-project.sh (got '$wtb') — every arm below would pass vacuously"
    ;;
  *)
    ok "WORKTREE_BASE_PARENT: setup-project.sh is authoritative at '$wtb'"
    # ONE named normalisation for the cross-file comparison: backslashes to
    # forward slashes, nothing else -- `..\.worktrees` in the ps1 agrees,
    # `../worktrees` does not.
    wtb_n=$(printf '%s' "$wtb" | tr '\\' '/')
    wtb_ps=$(grep -E '^\s*\$WorktreeBaseParent\s*=\s*"' setup-project.ps1 2>/dev/null | head -1 | sed 's/^[^"]*"//; s/".*$//' | tr '\\' '/')
    if [ "$wtb_ps" = "$wtb_n" ]; then ok "WORKTREE_BASE_PARENT: setup-project.ps1 agrees ('$wtb_ps')"; else ko "WORKTREE_BASE_PARENT: setup-project.ps1 carries '$wtb_ps', not '$wtb_n'"; fi
    if grep -qF -- "defaults to \`$wtb/<project name>\`" docs/templates.md 2>/dev/null; then ok "WORKTREE_BASE_PARENT: docs/templates.md states the composed default"; else ko "WORKTREE_BASE_PARENT: docs/templates.md does not state 'defaults to \`$wtb/<project name>\`'"; fi
    # (b) ALWAYS: EnterWorktree's fixed, repo-internal location is ignored,
    #     independent of the default (the built-in tool has no setting).
    for v in $VARIANTS; do
      if grep -qxF -- ".claude/worktrees/" "templates/$v/gitignore" 2>/dev/null; then ok "templates/$v/gitignore: ignores .claude/worktrees/ (EnterWorktree's fixed location)"; else ko "templates/$v/gitignore: missing '.claude/worktrees/' — EnterWorktree always creates there"; fi
    done
    # (c) CONDITIONAL, keyed on the RESOLVED location, not on a leading `../`
    #     (`../<own-repo>/.wt` resolves back inside): compose the default
    #     against this repo's toplevel exactly as the bootstrappers do, resolve
    #     the deepest existing ancestor, re-append, and prefix-compare.
    #     `git rev-parse --show-toplevel` on this platform can print the Win32
    #     namespace (`G:/...`) while bash's own `pwd -P` prints the MSYS
    #     namespace (`/g/...`) for the identical directory -- normalise
    #     through `cd ... && pwd -P`, the same idiom setup-project.sh:160
    #     already uses to compare a git toplevel against its own resolution,
    #     so the prefix test below compares like with like.
    wtb_top_raw=$(git rev-parse --show-toplevel 2>/dev/null | tr '\\' '/')
    wtb_top=$(cd "$wtb_top_raw" 2>/dev/null && pwd -P | tr '\\' '/')
    wtb_cand="$wtb_top/$wtb_n/probe"
    wtb_dir="$wtb_cand"; wtb_tail=""
    while [ ! -d "$wtb_dir" ]; do wtb_tail="/$(basename "$wtb_dir")$wtb_tail"; wtb_dir=$(dirname "$wtb_dir"); done
    wtb_res="$(cd "$wtb_dir" && pwd -P | tr '\\' '/')$wtb_tail"
    case "$wtb_res" in
      "$wtb_top"/*)
        wtb_rel=${wtb_res#"$wtb_top"/}; wtb_rel=${wtb_rel%/probe}
        for v in $VARIANTS; do
          if grep -qxF -- "$wtb_rel/" "templates/$v/gitignore" 2>/dev/null; then ok "templates/$v/gitignore: ignores the repo-internal default $wtb_rel/"; else ko "templates/$v/gitignore: default resolves INSIDE the repo ($wtb_rel/) and is not ignored"; fi
        done ;;
      *) ok "WORKTREE_BASE_PARENT: default resolves outside the repo ($wtb_res) — nothing to ignore for it" ;;
    esac
    # (d) the PROJECT_CONTEXT key carries the convention-only clause, verbatim, in all six.
    for v in $VARIANTS; do
      if grep -qF -- "convention only — read by nothing mechanical; Claude Code's own EnterWorktree always uses \`<repo>/.claude/worktrees/\` and cannot be redirected" "templates/$v/PROJECT_CONTEXT.md"; then ok "templates/$v/PROJECT_CONTEXT.md: worktree key carries the EnterWorktree clause"; else ko "templates/$v/PROJECT_CONTEXT.md: worktree key lacks the EnterWorktree clause"; fi
    done
    ;;
esac

# 27. The bootstrap fixtures (v2.2.1).
#
#     scripts/test-setup-project.sh runs setup-project.{sh,ps1} in BOTH modes
#     and asserts the dry run and the real run agree. It is invoked from here,
#     not left as a third gate command, so that the documented gate
#     (verify-template-consistency.sh + test-hooks.sh) executes it without any
#     consumer, doc, routine or CI wiring having to learn a new name — a test
#     nothing runs is worth exactly as much as the comment it replaced.
#
#     Folded in as ONE assertion; its own per-case output is printed above the
#     verdict so a failure is diagnosable from this script's log alone.
# ---------------------------------------------------------------------------
echo
if [ -f scripts/test-setup-project.sh ]; then
  setup_out=$(bash scripts/test-setup-project.sh 2>&1)
  if [ $? -eq 0 ]; then
    ok "bootstrap fixtures: $(printf '%s' "$setup_out" | grep -E '^test-setup-project' | head -1)"
  else
    printf '%s\n' "$setup_out" | sed 's/^/    /'
    ko "bootstrap fixtures FAILED — run: bash scripts/test-setup-project.sh"
  fi
else
  ko "scripts/test-setup-project.sh missing — the dry-run/real-run divergence is unguarded"
fi

# ---------------------------------------------------------------------------
# 28. The PROJECT-CUSTOM region EXTRACTOR ships, and answers both arms (v2.4.0,
#     item A1).
#
#     Step 4's accept-template disqualifier and step 6's deletion precondition
#     both turn on "is this file's region empty?", and TWO independent
#     consumers implemented that from prose and both got the REASSURING answer
#     wrongly: `PROJECT-CUSTOM:BEGIN\s*-->` matches nothing (the shipped marker
#     carries trailing prose), and a language-level `glob('**/*.md')` does not
#     descend into dot-directories, so it skips all of `.claude/`. One measured
#     "zero regions" across a repo with ELEVEN, at which point accept-template
#     or `git rm` destroys the region with the disqualifier cleared.
#
#     So the extractor is SHIPPED CODE, not a paragraph, and this is its
#     control. BOTH ARMS ARE REQUIRED and neither is decorative:
#       * a planted region WITH CONTENT, inside a dot-directory, must be found
#         and reported CONTENT — this arm goes red if the regex is narrowed to
#         the naive `\s*-->` form, or if the walk stops at dot-directories;
#       * a placeholder-only region must NOT be reported as content — this arm
#         goes red if the extractor is widened to "any body is content", which
#         would make the guard fire on all eleven shipped files and be turned
#         off within a release.
#     Deleting region.sh turns the whole check red.
#
#     VALIDATED AGAINST PLANTED CONTENT, NEVER FOUND CONTENT: a census across
#     three consumer repos found ZERO real region content (11, 10 and 1
#     region-bearing files, all placeholder-only). A green run on found content
#     proves nothing, because the guard cannot fail there.
# ---------------------------------------------------------------------------
echo
REGION_SH="skills/sync-template/region.sh"
if [ ! -f "$REGION_SH" ]; then
  ko "$REGION_SH missing — step 4's disqualifier and step 6's precondition have no extractor, and prose is what both consumers got wrong"
elif ! bash -n "$REGION_SH" 2>/dev/null; then
  ko "$REGION_SH does not parse"
else
  ok "$REGION_SH: present and parses"

  r28=$(mktemp -d)
  mkdir -p "$r28/.claude/agents"
  {
    printf '# planted\n'
    printf '<!-- PROJECT-CUSTOM:BEGIN — sync-template preserves everything between these markers -->\n'
    printf 'REGION-SENTINEL-CONTENT: project routing that must survive.\n'
    printf '<!-- PROJECT-CUSTOM:END -->\n'
  } > "$r28/.claude/agents/planted.md"
  {
    printf '# placeholder\n'
    printf '<!-- PROJECT-CUSTOM:BEGIN — sync-template preserves everything between these markers -->\n'
    printf '<!-- Project-specific rules, routing blocks, and extensions go here. -->\n'
    printf '<!-- PROJECT-CUSTOM:END -->\n'
  } > "$r28/.claude/agents/placeholder.md"
  printf '# plain\n' > "$r28/.claude/agents/plain.md"

  # Arm 1 (positive): content in a DOT-DIRECTORY is found and named CONTENT.
  r28_scan=$(bash "$REGION_SH" --scan "$r28" 2>/dev/null)
  if printf '%s\n' "$r28_scan" | grep -q "^CONTENT	.*\.claude/agents/planted\.md$"; then
    ok "region extractor: planted content inside a dot-directory is found (CONTENT)"
  else
    note "scan output was: $(printf '%s' "$r28_scan" | tr '\n' '|')"
    ko "region extractor: planted content inside .claude/ NOT reported as CONTENT — the false clean that destroys regions"
  fi

  # Arm 2 (negative): the shipped placeholder is NOT content.
  if printf '%s\n' "$r28_scan" | grep -q "^EMPTY	.*placeholder\.md$"; then
    ok "region extractor: a placeholder-only region is EMPTY, not content"
  else
    ko "region extractor: placeholder-only region misreported — a guard that fires on all eleven shipped files gets switched off"
  fi

  # Arm 3 (v3.0.3, REVERSED ON PURPOSE): a marker-less AGENT file is now
  # REPORTED as NOMARKERS rather than skipped. It used to be asserted absent,
  # which is what made `--scan` blind to set (c) — the hand-authored,
  # project-owned agent nobody can regenerate, and the one class step 6's
  # unattended default refuses to delete. `--scan` is the only enumeration the
  # skill documents, so a class it omits has nowhere else to be seen.
  if printf '%s\n' "$r28_scan" | grep -q "^NOMARKERS	.*plain\.md$"; then
    ok "region extractor: a marker-less agent file is reported NOMARKERS"
  else
    note "scan output was: $(printf '%s' "$r28_scan" | tr '\n' '|')"
    ko "region extractor: a marker-less agent file is missing from --scan — the set (c) blind spot"
  fi

  # Arm 3b: and the label is SCOPED. Labelling every marker-less file in the
  # tree NOMARKERS is one line per file (553 measured on a real repo), which
  # buries the finding it exists to surface, so the scope is
  # `.claude/agents/*.md`. This arm is what keeps arm 3 from becoming "print
  # everything".
  printf '# not an agent\n' > "$r28/README.md"
  r28_scan2=$(bash "$REGION_SH" --scan "$r28" 2>/dev/null)
  if printf '%s\n' "$r28_scan2" | grep -q "README\.md"; then
    ko "region extractor: NOMARKERS is unscoped — a marker-less non-agent file was enumerated"
  else
    ok "region extractor: NOMARKERS is scoped to .claude/agents"
  fi

  # Arm 4: --body is byte-exact. Step 6's post-relocate byte-compare is what
  # makes "the content is provably elsewhere" mechanical rather than asserted,
  # and it is only as good as this.
  r28_body=$(bash "$REGION_SH" --body "$r28/.claude/agents/planted.md" 2>/dev/null)
  if [ "$r28_body" = "REGION-SENTINEL-CONTENT: project routing that must survive." ]; then
    ok "region extractor: --body returns the region verbatim"
  else
    note "--body returned: [$r28_body]"
    ko "region extractor: --body did not return the region verbatim — the post-relocate byte-compare cannot work"
  fi

  # Arm 5: the SHIPPED files. Every agent file in templates/general carries a
  # region (check 25 asserts that separately); the extractor must SEE all of
  # them through the dot-directory, which is the exact walk that returned zero.
  # v5.0: retired -- the templates ship no agents (they moved to the plugin's agents/,
  # which carry no region), so there are no shipped agent regions to enumerate. The
  # dot-directory walk stays covered by arm 1 and by arm 5b's v4-consumer-shaped tree.

  # Arm 6: MATCH THE MARKER'S SHAPE, NOT ITS NAME — six rows, asserted BY
  # CLASSIFICATION STRING (v3.0.0).
  #
  # v2.4.0's matcher was a bare substring while this file's documented
  # specification anchors on the comment opener, so PROSE ABOUT THE MARKERS
  # matched. Both false shapes were measured on live consumer repos, and they
  # fail in OPPOSITE directions:
  #
  #   row 1 (BEGIN named in prose)  -> was UNCLOSED : DEADLOCK. Step 6a offers
  #         only "relocate the region" or "defer" for CONTENT/UNCLOSED, and a
  #         false positive has NO region to relocate, so the prescribed remedy
  #         is unreachable — and A2 is built so no acknowledgement overrides it.
  #   row 2 (BOTH named in prose)   -> was EMPTY    : THE DANGEROUS ONE. Step 6a
  #         reaches the ORDINARY deletion flow for EMPTY, so a documentation
  #         file sails through the precondition into the delete prompt. A2's
  #         premise is that the prompt never SHOWED what was being destroyed;
  #         here the guard affirmatively CERTIFIES the file as empty. `--body`
  #         shares it, so 6a's post-relocate byte-compare compares two empty
  #         bodies, they match, and the mechanical proof passes for a
  #         relocation that never happened.
  #
  # ROWS 1, 2 AND 6 MUST ALL LAND ON NOMARKERS, and rows 1 and 5 must be
  # DISTINGUISHABLE — a documentation file and a genuinely broken region printed
  # the same verdict, so an operator could not tell them apart without opening
  # the file.
  #
  # RESIDUAL, STATED RATHER THAN HIDDEN: a file that quotes the FULL marker
  # comment verbatim (`<!-- PROJECT-CUSTOM:BEGIN ... -->`) is still classified as
  # carrying a marker, and by construction must be — it contains bytes
  # indistinguishable from a real marker. That fails toward PRESERVATION, which
  # is the safe direction, and it is why no `^` line-anchor was added: a
  # blockquoted or list-indented real marker would then be MISSED, and a missed
  # region is the destructive reading.
  r28b=$(mktemp -d)
  printf 'The region sits between `PROJECT-CUSTOM:BEGIN` markers.\n' > "$r28b/r1.md"
  printf 'It sits between `PROJECT-CUSTOM:BEGIN` and `PROJECT-CUSTOM:END` markers.\n' > "$r28b/r2.md"
  printf '<!-- PROJECT-CUSTOM:BEGIN — x -->\nreal content\n<!-- PROJECT-CUSTOM:END -->\n' > "$r28b/r3.md"
  printf '<!-- PROJECT-CUSTOM:BEGIN — x -->\n<!-- Project-specific rules, routing blocks, and extensions go here. -->\n<!-- PROJECT-CUSTOM:END -->\n' > "$r28b/r4.md"
  printf '<!-- PROJECT-CUSTOM:BEGIN — x -->\nreal content, no end marker\n' > "$r28b/r5.md"
  printf 'nothing to see here\n' > "$r28b/r6.md"
  # Row 7: REVERSED-ORDER PROSE — the END marker named BEFORE the BEGIN marker.
  # Taken from a real consumer file (`PROJECT_STATE.md:276-277`), where it
  # classified EMPTY with a 0-byte body under the v2.4.0 substring matcher.
  # It is here because A NAIVE REPAIR WOULD STILL GET IT WRONG: "find BEGIN,
  # then find END" reads correctly and fails this row. The shape matcher is
  # order-independent — neither prose mention carries the `<!--` opener, so
  # neither is a marker at all — and this row is what stops a future
  # order-based rewrite from regressing it silently.
  printf 'Status notes.\n\nThe `PROJECT-CUSTOM:END` marker closes what `PROJECT-CUSTOM:BEGIN` opens.\n' > "$r28b/r7.md"
  # Rows 8-10 (v5.2): the `#`-prefixed marker lines the shipped .gitattributes carries.
  # The `# ` before the END marker must neither make an empty region CONTENT (row 8, and
  # row 9 with CRLF line ends) nor hide a real line (row 10).
  printf '# <!-- PROJECT-CUSTOM:BEGIN -->\n# <!-- PROJECT-CUSTOM:END -->\n' > "$r28b/r8.md"
  printf '# <!-- PROJECT-CUSTOM:BEGIN -->\r\n# <!-- PROJECT-CUSTOM:END -->\r\n' > "$r28b/r9.md"
  printf '# <!-- PROJECT-CUSTOM:BEGIN -->\ndocs/game-data/** -text\n# <!-- PROJECT-CUSTOM:END -->\n' > "$r28b/r10.md"
  r28b_bad=""
  r28b_row() { # <file> <expected>
    r28br=$(bash "$REGION_SH" "$r28b/$1" 2>/dev/null | cut -f1)
    [ "$r28br" = "$2" ] || r28b_bad="$r28b_bad $1(got=$r28br want=$2)"
  }
  r28b_row r1.md NOMARKERS
  r28b_row r2.md NOMARKERS
  r28b_row r3.md CONTENT
  r28b_row r4.md EMPTY
  r28b_row r5.md UNCLOSED
  r28b_row r6.md NOMARKERS
  r28b_row r7.md NOMARKERS
  r28b_row r8.md EMPTY
  r28b_row r9.md EMPTY
  r28b_row r10.md CONTENT
  if [ -z "$r28b_bad" ]; then
    ok "region extractor: all ten marker-shape rows classify correctly (prose about the markers is NOMARKERS — in either order — not EMPTY and not UNCLOSED; a \`#\`-prefixed empty region is EMPTY, with one line CONTENT)"
  else
    ko "region extractor: marker-shape row(s) misclassified —$r28b_bad. EMPTY on prose UNLOCKS the delete path; UNCLOSED on prose DEADLOCKS step 6a with no region to relocate."
  fi

  # Arm 6b: --body must share the classifier's matcher. Two matchers is how the
  # scan path and the body path came to disagree with the spec in DIFFERENT
  # ways, and 6a's byte-compare rides on --body.
  if [ -z "$(bash "$REGION_SH" --body "$r28b/r2.md" 2>/dev/null)" ] &&
     [ "$(bash "$REGION_SH" --body "$r28b/r3.md" 2>/dev/null)" = "real content" ] &&
     [ -z "$(bash "$REGION_SH" --body "$r28b/r8.md" 2>/dev/null)" ] &&
     [ "$(bash "$REGION_SH" --body "$r28b/r10.md" 2>/dev/null)" = "docs/game-data/** -text" ]; then
    ok "region extractor: --body and the classifier share one matcher (prose yields nothing, a real region yields its body, a \`#\`-prefixed END line adds no stray \`# \`)"
  else
    ko "region extractor: --body disagrees with the classifier — 6a's post-relocate byte-compare inherits the disagreement"
  fi

  # Arm 6c: --scan must PRUNE vendor/build trees. Measured: 40,445 files on a
  # node repo (killed after two minutes) and 10,246 of 10,524 in `.venv` on a
  # python repo (~15 minutes). SKILL.md documents --scan as THE enumeration and
  # warns against hand-rolling a walker, so a scan that appears to hang leaves a
  # consumer with no sanctioned alternative — and the hand-rolled walker is the
  # failure this file exists to prevent. Pruned by DIRECTORY NAME, never by
  # git's tracked-file list: `git ls-files` would skip untracked files, and the
  # untracked hand-authored agent is exactly what A3 protects.
  mkdir -p "$r28b/tree/node_modules/deep" "$r28b/tree/.venv/lib" "$r28b/tree/.claude"
  i=0; while [ "$i" -lt 40 ]; do echo x > "$r28b/tree/node_modules/deep/f$i"; i=$((i+1)); done
  i=0; while [ "$i" -lt 40 ]; do echo x > "$r28b/tree/.venv/lib/f$i"; i=$((i+1)); done
  cp "$r28b/r3.md" "$r28b/tree/.claude/agent.md"
  r28b_scanned=$(bash "$REGION_SH" --scan "$r28b/tree" 2>&1 >/dev/null | sed -n 's/.*scanned \([0-9]*\) files under.*/\1/p')
  r28b_found=$(bash "$REGION_SH" --scan "$r28b/tree" 2>/dev/null | grep -c '^CONTENT')
  if [ "${r28b_scanned:-0}" -le 5 ] && [ "$r28b_found" = "1" ]; then
    ok "region extractor: --scan prunes vendor/build trees (visited ${r28b_scanned:-?} of 81 files) and still finds the region in .claude/"
  else
    ko "region extractor: --scan visited ${r28b_scanned:-?} files of 81 and found $r28b_found region(s) — either the prune list is gone (the only sanctioned enumeration is unusable on a real tree) or it pruned the dot-directory it exists to walk"
  fi
  rm -rf "$r28b"

  rm -rf "$r28"

  # Arm 5b: THE REAL PLANTED FIXTURE. Arms 1–4 use a one-line synthetic region,
  # which is enough to catch the naive regex and the dot-directory walk but NOT
  # enough to catch a TRUNCATING preserve — a 40-byte region and a 900-byte one
  # are not equally good at that. scripts/fixtures/project-custom-regions/
  # holds three regions of real consumer project knowledge (767 B, 965 B,
  # 929 B), the only known source of real region content anywhere: a census of
  # three consumer repos found ZERO, so a guard validated on found content
  # cannot fail and proves nothing.
  #
  # Planted into a COPY of templates/general, against the shipped placeholder
  # block, with both marker lines left verbatim — the BEGIN marker's em-dash
  # and trailing prose are exactly what a naive `BEGIN\s*-->` extractor chokes
  # on, so normalising them would destroy the property under test.
  #
  # v4.1: CLAUDE.md is no longer one of the planted files (it carries no
  # region, R-F/R-H) — plant.sh now plants two (AGENT_TEAM.md, coder.md), not
  # three; the region count below is updated to match.
  r28f="scripts/fixtures/project-custom-regions"
  if [ ! -f "$r28f/plant.sh" ]; then
    ko "$r28f/plant.sh missing — the region guards have no planted fixture, and found content cannot fail them"
  else
    r28p=$(mktemp -d)
    cp -r templates/general/. "$r28p/" 2>/dev/null
    # v5.0: templates ship no agents, but a v4 consumer still carries
    # .claude/agents/coder.md with the placeholder region (the TEMPLATE_DELETED x
    # region-bearing case a v5 sync meets). Rebuild that shape: the plugin coder (and
    # tester, whose region stays unplanted) plus the placeholder block AGENT_TEAM.md
    # ships (check 25: it ends the file).
    mkdir -p "$r28p/.claude/agents"
    for r28a in coder tester; do
      { cat "agents/$r28a.md"; printf '\n'; sed -n '/^<!-- PROJECT-CUSTOM:BEGIN/,$p' templates/general/AGENT_TEAM.md; } > "$r28p/.claude/agents/$r28a.md"
    done
    if bash "$r28f/plant.sh" "$r28p" >/dev/null 2>&1; then
      r28pscan=$(bash "$REGION_SH" --scan "$r28p" 2>/dev/null)
      r28pc=$(printf '%s\n' "$r28pscan" | grep -c '^CONTENT	')
      if [ "$r28pc" = "2" ]; then
        ok "region extractor: both planted real regions are reported CONTENT"
      else
        ko "region extractor: $r28pc of 2 planted real regions reported CONTENT — the false clean that destroys regions"
      fi
      # The other regions in the same tree (agents CLAUDE.md was never one of)
      # are still placeholder-only and must stay EMPTY. A guard that fires on
      # every one of them gets switched off.
      r28pe=$(printf '%s\n' "$r28pscan" | grep -c '^EMPTY	')
      if [ "$r28pe" -ge 1 ]; then
        ok "region extractor: $r28pe untouched regions in the same tree remain EMPTY"
      else
        ko "region extractor: planting turned every region in the tree into CONTENT"
      fi
      # TRUNCATING-PRESERVE ARM: --body must return the planted region BYTE FOR
      # BYTE. This is the arm the one-line synthetic fixture cannot provide.
      if bash "$REGION_SH" --body "$r28p/.claude/agents/coder.md" 2>/dev/null \
           | cmp -s - "$r28f/coder.md.region"; then
        ok "region extractor: --body returns the $(wc -c < "$r28f/coder.md.region" | tr -d ' ') B planted region byte-for-byte"
      else
        ko "region extractor: --body did not round-trip the planted region byte-for-byte — a truncating preserve would go unnoticed"
      fi
    else
      ko "$r28f/plant.sh failed against a copy of templates/general — the placeholder block it keys on has changed"
    fi
    rm -rf "$r28p"
  fi

  # Arm 6: the extractor must be WIRED INTO the instructions. An extractor no
  # step names is prose with extra steps — the failure A1 exists to prevent.
  if grep -q 'region\.sh' skills/sync-template/SKILL.md; then
    ok "sync-template SKILL.md: references region.sh"
  else
    ko "sync-template SKILL.md: never names region.sh — the extractor ships but no step uses it"
  fi
fi

# ---------------------------------------------------------------------------
# 29. `pipeline: true` is exactly the coder family + code-reviewer
# (v2.4.0 item A5; trimmed in v4.5.0). Until v4.5.0 this check also evaluated
# the case arms of hooks/require-skills-block.sh (arms A, B, D and the
# case-arm half of E); v4.5.0 retired that hook to a no-op stub with no arms,
# so those arms went with it. What stays never depended on that hook: the
# eligibility hooks/enforce-agent-contract.sh reads, matched with the hook's
# OWN regex. A <lang>-coder that loses the flag, or a report agent that gains
# it, fails OPEN and silent at the stop-gate -- nothing else reports it.
# SCOPED TO THE TOOLKIT'S OWN SHIPPED AGENT SET: a consumer's own agent stays
# legitimately unflagged with no gate failure in their repo.
# ---------------------------------------------------------------------------
echo
a5_names=$( { ls agents/*.md plugins/*/agents/*.md 2>/dev/null; } \
  | sed 's@.*/@@;s@\.md$@@' | sort -u )
a5_true_names=$(
  for a5f in agents/*.md plugins/*/agents/*.md; do
    [ -f "$a5f" ] || continue
    awk '/^---$/{n++; next} n==1' "$a5f" \
      | grep -qE '^pipeline:[[:space:]]*true[[:space:]]*$' \
      && basename "$a5f" .md
  done | sort -u
)
if [ -z "$a5_true_names" ]; then
  ko "check 29: no agent file under agents/ carries pipeline: true"
else
  # Coverage: every shipped coder-shaped name carries the flag (a new
  # <lang>-coder is covered without editing this list).
  a5_disagree=""
  for a5n in $a5_names; do
    case "$a5n" in
      coder|*-coder)
        printf '%s\n' "$a5_true_names" | grep -qx "$a5n" || a5_disagree="$a5_disagree $a5n" ;;
    esac
  done
  # Fixed expectations, keyed by the hook's own regex, never by this file's text.
  a5_e_bad=""
  for a5n in coder dotnet-coder rust-coder java-coder python-coder code-reviewer; do
    printf '%s\n' "$a5_true_names" | grep -qx "$a5n" || a5_e_bad="$a5_e_bad ${a5n}-NO-MATCH"
  done
  for a5n in tester architect ops Explore zz-unbound-probe; do
    printf '%s\n' "$a5_true_names" | grep -qx "$a5n" && a5_e_bad="$a5_e_bad ${a5n}-MATCHES-but-must-not"
  done
  if [ -z "$a5_disagree" ] && [ -z "$a5_e_bad" ]; then
    ok "check 29: pipeline: true is exactly the coder family + code-reviewer ($(printf '%s\n' "$a5_true_names" | wc -l | tr -d ' ') names); tester/architect/ops/Explore and a probe name carry no flag"
  else
    ko "check 29: pipeline: true set is wrong --${a5_disagree:+ coder-shaped without the flag:$a5_disagree;}${a5_e_bad:+ binding mismatch:$a5_e_bad}. A name that stops matching fails OPEN and SILENT at hooks/enforce-agent-contract.sh."
  fi
fi

# ---------------------------------------------------------------------------
# 30. CITED HEADINGS MUST RESOLVE, AND THE REPORT MUST SELF-DIAGNOSE (v3.0.0,
#     item B1).
#
#     THIS IS A STRING CHECK, NOT A LINK CHECK, AND THAT IS THE WHOLE POINT.
#     Two consumers independently censused it and it was verified in source:
#     there is not ONE `AGENT_TEAM.md#anchor` fragment link in this repo. Zero.
#     Every cross-reference is prose, in several syntaxes. A link checker finds
#     none of them, which is why nothing detected the defect below for the
#     entire life of the file.
#
#     ⚠ RESOLVE REPO-WIDE BEFORE REPORTING — "dangling" INVITES THE WRONG FIX.
#     Measured, not hypothesised: the consumer who FOUND the defect this check
#     debuts against proposed two remedies and BOTH were wrong — "add the
#     heading to CLAUDE.md" would have duplicated a section already present 916
#     lines down the same file, and "drop the citation" would have deleted a
#     pointer to real, reachable guidance. Their detection was right; their
#     prescription was not, and the cause is the CHECK'S SHAPE, not their
#     judgement. A check asking only "does the cited heading exist in the cited
#     FILE?" returns a true answer that cannot separate two cases with OPPOSITE
#     remedies:
#
#       CITED <file> "<heading>" -> not in <file>; FOUND in <other> : wrong
#                                   filename — a one-word edit
#       CITED <file> "<heading>" -> not found anywhere              : missing
#                                   section — write it, or drop the citation
#
#     One extra lookup buys a self-diagnosing failure, the same property that
#     makes a retired-subagent_type error useful. This arrives load-bearing
#     rather than theoretical: THE FIRST DEFECT IT CAUGHT WAS A WRONG-FILENAME
#     ONE, shipped in all six variants — `AGENT_TEAM.md:76` cited
#     `CLAUDE.md "Open Brain Context for Agents"` while the heading sat at
#     `AGENT_TEAM.md:992`. The failure mode B1 exists to prevent had ALREADY
#     OCCURRED, in the opposite direction, with no shrink involved. So this is
#     a STANDING gate assertion, not a shrink-only acceptance criterion.
#
#     THE COLLECTOR IS WHERE A CHECK LIKE THIS DIES QUIETLY. A regex keyed on
#     one citation syntax finds a subset and reports green, which is the
#     `command:`-anchored collector's failure one noun over. So: four shapes are
#     collected, arm C asserts a FLOOR on the count, and the shapes are
#     DELIMITED on purpose. The bare `-> Heading` shape terminates at the first
#     punctuation, so a citation trailing into prose ("-> MCP Layering for the
#     one-line migration") over-captures and goes RED as a missing section
#     rather than silently passing. That is fail-closed in the right direction:
#     the remedy is to delimit the citation (`-> *MCP Layering*`), and the check
#     teaches the canonical syntax by going red.
#
#     SCOPE. CHANGELOG.md is excluded — it is an append-only historical record
#     whose prose deliberately quotes headings as they were at the time. And a
#     citation whose FILE does not resolve inside this repo is skipped, not
#     failed: `~/.claude/CLAUDE.md` is a prose reference across the repo
#     boundary into user-level config that no repo-scoped check can verify and
#     no project sync touches. Do not gate it; do not add more of them.
# ---------------------------------------------------------------------------
echo
b1_files=$( { ls ./*.md 2>/dev/null
              ls docs/*.md 2>/dev/null
              find templates user-level-reference skills output-styles -name '*.md' 2>/dev/null
              ls hooks/*.sh plugins/*/hooks/*.sh 2>/dev/null
            } | sed 's@^\./@@' | grep -v '^CHANGELOG\.md$' | sort -u )

b1_FILEPAT='`?[A-Za-z0-9_.-]+\.md`?'
b1_ARROW='[[:space:]]*(->|→)[[:space:]]*'
b1_SEC='[[:space:]]*§[[:space:]]*'
b1_WORDS="[A-Z][A-Za-z0-9 &'/-]*"

b1_tmp=$(mktemp -d)

# Heading index, one `basename|heading` per line. Indexed by BASENAME because a
# citation names a file, not a path, and the same basename legitimately exists
# once per variant.
for b1_f in $b1_files; do
  case "$b1_f" in *.md) ;; *) continue ;; esac
  sed -n 's/^#\{1,6\}[[:space:]]\{1,\}\(.*\)$/\1/p' "$b1_f" \
    | sed 's/[[:space:]]*#*[[:space:]]*$//' \
    | sed "s@^@${b1_f##*/}|@" >> "$b1_tmp/headings"
done
sort -u -o "$b1_tmp/headings" "$b1_tmp/headings"

{ grep -rnoE "${b1_FILEPAT}${b1_ARROW}\*[^*]+\*"  $b1_files 2>/dev/null
  grep -rnoE "${b1_FILEPAT}${b1_ARROW}\"[^\"]+\"" $b1_files 2>/dev/null
  grep -rnoE "${b1_FILEPAT}${b1_ARROW}${b1_WORDS}" $b1_files 2>/dev/null
  grep -rnoE "${b1_FILEPAT}${b1_SEC}${b1_WORDS}"   $b1_files 2>/dev/null
  grep -rnoE "${b1_FILEPAT}[[:space:]]+\"[^\"]+\"" \
    $(printf '%s\n' $b1_files | grep '\.md$') 2>/dev/null
} | sort -u > "$b1_tmp/raw"

b1_total=$(grep -c . "$b1_tmp/raw" 2>/dev/null || echo 0)

# b1_resolve — prints nothing and returns 0 when the citation resolves;
# otherwise prints the SELF-DIAGNOSING line and returns 1.
b1_resolve() {
  b1r_where="$1"; b1r_cf="$2"; b1r_hd="$3"
  if grep -qxF "${b1r_cf}|${b1r_hd}" "$b1_tmp/headings"; then
    return 0
  fi
  b1r_other=$(awk -v h="$b1r_hd" \
    '{i=index($0,"|"); if (i>0 && substr($0,i+1)==h) print substr($0,1,i-1)}' \
    "$b1_tmp/headings" | sort -u | tr '\n' ' ')
  if [ -n "$b1r_other" ]; then
    printf '  %s  CITED %s "%s" -> not in %s; FOUND in %s: WRONG FILENAME (one-word edit)\n' \
      "$b1r_where" "$b1r_cf" "$b1r_hd" "$b1r_cf" "${b1r_other% }"
  else
    printf '  %s  CITED %s "%s" -> not found anywhere: MISSING SECTION (write it, drop the citation, or delimit it as -> *Heading*)\n' \
      "$b1r_where" "$b1r_cf" "$b1r_hd"
  fi
  return 1
}

b1_bad=0
b1_ok=0
while IFS= read -r b1_rec; do
  [ -n "$b1_rec" ] || continue
  b1_where=${b1_rec%%:*}; b1_rest=${b1_rec#*:}
  b1_lineno=${b1_rest%%:*}; b1_cite=${b1_rest#*:}
  b1_cf=$(printf '%s' "$b1_cite" | sed -E 's/^`?([A-Za-z0-9_.-]+\.md).*/\1/')
  b1_hd=$(printf '%s' "$b1_cite" \
    | sed -E 's@^`?[A-Za-z0-9_.-]+\.md`?@@' \
    | sed -E 's/^[[:space:]]*(->|→|§)?[[:space:]]*//' \
    | sed -E 's/^\*(.*)\*$/\1/; s/^"(.*)"$/\1/' \
    | sed -E 's/[[:space:]]+$//')
  [ -n "$b1_hd" ] || continue
  # Out of scope by design: a cited file that does not exist in this repo is a
  # cross-boundary reference (`~/.claude/CLAUDE.md`), unverifiable here.
  printf '%s\n' $b1_files \
    | grep -q "\(^\|/\)$(printf '%s' "$b1_cf" | sed 's/\./\\./g')$" || continue
  if b1_resolve "$b1_where:$b1_lineno" "$b1_cf" "$b1_hd"; then
    b1_ok=$((b1_ok + 1))
  else
    b1_bad=$((b1_bad + 1))
  fi
done < "$b1_tmp/raw"

if [ "$b1_bad" -eq 0 ]; then
  ok "check 30 (arm A): all $b1_ok in-repo cited headings resolve to a live heading"
else
  ko "check 30 (arm A): $b1_bad cited heading(s) do not resolve — see the self-diagnosing lines above; wrong-filename and missing-section have OPPOSITE remedies"
fi

# Arm B (NEGATIVE SELF-TEST): a heading nobody wrote must be reported. Without
# it, a resolver that always returned 0 — or a heading index that accidentally
# matched everything — would make arm A green for the wrong reason. A check that
# cannot report a miss has not reported a hit.
if b1_resolve "synthetic" "AGENT_TEAM.md" "zz-nonexistent-heading-probe" >/dev/null; then
  ko "check 30 (arm B): a synthetic non-existent heading RESOLVED — arm A is passing vacuously"
else
  ok "check 30 (arm B): a synthetic non-existent heading is correctly reported unresolved"
fi

# Arm C (COLLECTOR FLOOR): the way this check dies quietly is a collector that
# stops matching and reports zero unresolved out of zero collected. 62 citations
# were collected when this shipped; the floor is set well below that so ordinary
# prose edits do not trip it, and well above zero so a broken collector does.
# v4.5.0 retired 8 citations (six CLAUDE.md -> *Spawn-Prompt Binding Table* lines, two in the retired hook): 45 -> 37 at the v4.3.0 base, so the floor is 30 -- still far above the zero a broken collector returns.
if [ "$b1_total" -ge 30 ]; then
  ok "check 30 (arm C): collector recovered $b1_total citations (floor 30)"
else
  ko "check 30 (arm C): collector recovered only $b1_total citations (floor 30) — the citation syntax has drifted away from the collected shapes, or the collector is broken. A zero here would otherwise report as ZERO UNRESOLVED."
fi

rm -rf "$b1_tmp"

# ---------------------------------------------------------------------------
# 31. REGION PRESERVATION MUST SURVIVE A NEAR-TOTAL DELETION OF THE TEMPLATE
#     PART (v3.0.0, item B1).
#
#     v3.0.0 shrinks AGENT_TEAM.md from 1026 lines to 556 — a 46% deletion of
#     the template part, far outside anything the region machinery has ever been
#     exercised against. This check runs the property at ~97%, which is stricter
#     than what ships, because the property is supposed to be independent of how
#     much was deleted and a fixture pinned to today's figure stops testing that
#     the moment the figure changes.
#
#     ⚠ PLANTED CONTENT, NEVER FOUND CONTENT. A census across three consumer
#     repos found ZERO real PROJECT-CUSTOM content (11, 10 and 1 region-bearing
#     files, all placeholder-only), so a green run on any of them proves
#     nothing — the guard CANNOT FAIL there. The content comes from the
#     committed fixture at scripts/fixtures/project-custom-regions/, which is
#     the only known source of real region content anywhere.
#
#     BOTH ARMS. A planted region must be classified CONTENT and must survive
#     the splice BYTE-EXACTLY; a placeholder-only region must be classified
#     EMPTY. A check that only ever asserts the reassuring answer is the
#     extractor defect this whole programme exists to stop.
#
#     v4.1 (Task 3, appendix D): CLAUDE.md no longer carries a region at all
#     (R-F/R-H), so it is dropped from the two-file scratch set arms B-D plant
#     into (AGENT_TEAM.md and coder.md still carry theirs -- the 47 files stay
#     LIVE, R-H). Arm A is RETARGETED from "classify EMPTY before planting" (a
#     precondition, now folded into the both-arms-precondition check below
#     instead of consuming the arm-A label) to "no PROJECT-CUSTOM marker in any
#     variant CLAUDE.md" -- exercising region.sh's own NOMARKERS verdict,
#     independently of check 52's plain grep on the same fact.
# ---------------------------------------------------------------------------
echo
B1_REGION_SH="skills/sync-template/region.sh"
B1_PLANT="scripts/fixtures/project-custom-regions/plant.sh"
if [ ! -f "$B1_REGION_SH" ] || [ ! -f "$B1_PLANT" ]; then
  ko "check 31: $B1_REGION_SH or $B1_PLANT missing — region preservation is unexercised"
else
  # Arm A (retargeted, v4.1): region.sh must classify NOMARKERS for every
  # variant CLAUDE.md -- the region truly left the file, per the extractor
  # itself, not merely per a substring grep (check 52 is the coarser sibling).
  b2_claude_bad=""
  for v in $VARIANTS; do
    f="templates/$v/CLAUDE.md"
    cls=$(bash "$B1_REGION_SH" "$f" 2>/dev/null | cut -f1)
    [ "$cls" = "NOMARKERS" ] || b2_claude_bad="$b2_claude_bad $f($cls)"
  done
  if [ -z "$b2_claude_bad" ]; then
    ok "check 31 (arm A): region.sh classifies every variant CLAUDE.md as NOMARKERS"
  else
    ko "check 31 (arm A): expected NOMARKERS for every variant CLAUDE.md, got:$b2_claude_bad"
  fi

  b2_tmp=$(mktemp -d)
  mkdir -p "$b2_tmp/consumer/.claude/agents"
  cp templates/general/AGENT_TEAM.md "$b2_tmp/consumer/"
  # v5.0: templates ship no agents; rebuild the v4 consumer's coder.md shape (the plugin
  # coder plus the placeholder block AGENT_TEAM.md ships), as check 28 arm 5b does.
  { cat agents/coder.md; printf '\n'; sed -n '/^<!-- PROJECT-CUSTOM:BEGIN/,$p' templates/general/AGENT_TEAM.md; } > "$b2_tmp/consumer/.claude/agents/coder.md"

  # BOTH-ARMS PRECONDITION (was arm A pre-v4.1): before planting, the two
  # remaining shipped region-bearing files here (AGENT_TEAM.md and the rebuilt v4
  # coder.md; CLAUDE.md is no longer one, and .gitattributes has its own rows in
  # check 28) must classify EMPTY. If they did not, the CONTENT
  # result below would prove nothing about the planting.
  b2_pre=$(bash "$B1_REGION_SH" "$b2_tmp/consumer/AGENT_TEAM.md" \
    "$b2_tmp/consumer/.claude/agents/coder.md" \
    2>/dev/null | cut -f1 | sort -u | tr '\n' ' ')
  if [ "$b2_pre" = "EMPTY " ]; then
    ok "check 31 (precondition): AGENT_TEAM.md and the rebuilt v4 coder.md classify EMPTY before planting"
  else
    ko "check 31 (precondition): expected both shipped files to classify EMPTY before planting, got: $b2_pre"
  fi

  if ! bash "$B1_PLANT" "$b2_tmp/consumer" >/dev/null 2>&1; then
    ko "check 31: plant.sh failed against a freshly copied template tree — the shipped placeholder block has changed shape"
  else
    b2_post=$(bash "$B1_REGION_SH" "$b2_tmp/consumer/AGENT_TEAM.md" \
      "$b2_tmp/consumer/.claude/agents/coder.md" \
      2>/dev/null | cut -f1 | sort -u | tr '\n' ' ')
    if [ "$b2_post" = "CONTENT " ]; then
      ok "check 31 (arm B): both classify CONTENT once real region content is planted"
    else
      ko "check 31 (arm B): expected both to classify CONTENT after planting, got: $b2_post"
    fi

    # Arm C: THE SHRINK ITSELF. Build a new template part that is a ~97%
    # deletion — the first 12 lines and nothing else — then splice the
    # consumer's extracted region onto it, exactly as a sync preserves.
    b2_keep=12
    b2_body_lines=$(wc -l < "$b2_tmp/consumer/AGENT_TEAM.md")
    head -n "$b2_keep" templates/general/AGENT_TEAM.md > "$b2_tmp/shrunk.md"
    tail -n 3 templates/general/AGENT_TEAM.md >> "$b2_tmp/shrunk.md"
    b2_pct=$(( 100 - (b2_keep + 3) * 100 / b2_body_lines ))

    bash "$B1_REGION_SH" --body "$b2_tmp/consumer/AGENT_TEAM.md" > "$b2_tmp/planted.body" 2>/dev/null
    # Splice: replace the shrunk file's placeholder body with the planted body.
    awk -v ph='<!-- Project-specific rules, routing blocks, and extensions go here. -->' \
        -v rf="$b2_tmp/planted.body" '
      index($0, ph) > 0 && !done {
        while ((getline line < rf) > 0) print line
        close(rf); done = 1; next
      }
      { print }
    ' "$b2_tmp/shrunk.md" > "$b2_tmp/spliced.md"

    bash "$B1_REGION_SH" --body "$b2_tmp/spliced.md" > "$b2_tmp/spliced.body" 2>/dev/null
    b2_class=$(bash "$B1_REGION_SH" "$b2_tmp/spliced.md" 2>/dev/null | cut -f1)
    if cmp -s "$b2_tmp/planted.body" "$b2_tmp/spliced.body" && [ "$b2_class" = "CONTENT" ]; then
      ok "check 31 (arm C): a planted region ($(wc -c < "$b2_tmp/planted.body" | tr -d ' ') B) survives a ${b2_pct}% deletion of the template part BYTE-EXACTLY, and still classifies CONTENT"
    else
      ko "check 31 (arm C): the planted region did NOT survive a ${b2_pct}% deletion byte-exactly (classified '$b2_class') — region preservation breaks at shrink magnitudes v3.0.0 actually performs"
    fi

    # Arm D (NEGATIVE CONTROL): splice the PLACEHOLDER instead of the planted
    # body. It must classify EMPTY. Without this, an extractor that returned
    # CONTENT unconditionally would make arms B and C green for the wrong
    # reason — the exact false-clean this programme was bitten by, inverted.
    b2_ph_class=$(bash "$B1_REGION_SH" "$b2_tmp/shrunk.md" 2>/dev/null | cut -f1)
    if [ "$b2_ph_class" = "EMPTY" ]; then
      ok "check 31 (arm D): the same shrunk file with only the placeholder classifies EMPTY — the CONTENT result in arm C is discriminating, not unconditional"
    else
      ko "check 31 (arm D): a placeholder-only region classified '$b2_ph_class', not EMPTY — arms B and C are passing vacuously"
    fi
  fi
  rm -rf "$b2_tmp"
fi

# ===========================================================================
# 32. NO LIVE DOC NAMES A RETIRED AGENT (v3.0.1)
#
#     THIS IS 6d POINTED AT THE REPOSITORY THAT SHIPS 6d.
#
#     Every stale reference v3.0.1 found is 6d's own FORM 3 — prose naming an
#     agent that no longer exists — one tree over. 6d scopes to a CONSUMER's
#     project tree; nothing scoped to the toolkit's own `docs/`, which is why
#     three of them shipped in v3.0.0 and were found by a reader, not a check.
#
#     ⚠ POLARITY IS DELIBERATE: THIS CHECK FAILS TOWARD FLAGGING.
#     A false positive costs a human one look. A false clean ships a document
#     that routes someone to a deleted agent. If this check gets noisy, the fix
#     is to add a retirement marker to the offending line — NOT to loosen the
#     matcher. Loosening it is how a guard becomes decorative.
#
#     ⚠ AND IT IS NOT A BARE-NAME SCAN. `AGENT_TEAM.md`, the CHANGELOG and the
#     sync skill all name retired agents LEGITIMATELY, to document the
#     retirement. A bare-name scan flags every one of them and reproduces the
#     28:1 noise that killed the bare-name approach in 6d — a check consumers
#     learn to ignore is worse than no check. So: a line naming a retired agent
#     PASSES when it also carries a retirement MARKER (`retired`, `absorbed`,
#     `formerly`, or a version string), and is flagged otherwise.
#
#     THE RETIRED SET IS EXPLICIT AND MAINTAINED HERE, never inferred from a
#     git diff. An inferred set is a second thing that can silently go empty,
#     and an empty retired set makes every row pass — the check reports green
#     having measured nothing. Arm D asserts it is non-empty for that reason.
#
#     SCOPE is `docs/**.md` AND `user-level-reference/**.md`, minus the DATED
#     HISTORICAL RECORDS: `docs/plans/**` and `docs/<YYYY-MM-DD>-*.md`. Both are
#     records of what was true on a date; rewriting them falsifies the history,
#     so they are excluded BY SHAPE rather than by a list that rots. Excluded by
#     path, not by content, so a new dated record needs no edit here.
#
#     ⚠ `user-level-reference/` IS IN SCOPE BECAUSE THAT IS WHERE THE MOTIVATING
#     CASE LIVED. The reference that proved this gap existed was step 9 of
#     `skills/sync-template/SKILL.md`, which shipped v3.0.0 still naming
#     `test-writer`. A check scoped so it cannot see its own motivating case is
#     the "adjacent question" defect one more time — so the scope is the tree
#     the instance was found in, not the tree that was convenient.
#
#     FENCED CODE BLOCKS ARE EXCLUDED, and on their own merits rather than as a
#     workaround. A line inside ``` or ~~~ is a sample, a transcript, or a
#     MEASUREMENT — never live routing prose. This skill's own noise census
#     (`doc-generator 10 | test-writer 4`) is a recorded measurement inside a
#     fence: flagging it would demand falsifying a number that was true when
#     measured. Prose one line outside the fence is still flagged.
#
#     ⚠ FENCE TRACKING FAILS THE WRONG WAY IF IT DESYNCS. An odd number of
#     delimiters leaves the tail of a file permanently "inside a fence", which
#     silently swallows live prose and returns the CLEAN answer. Arm F asserts
#     the delimiter count is even in every scanned file, so the desync cannot
#     happen quietly. Arm E is the two-sided control on the extractor itself.
# ===========================================================================
echo
b3_retired="test-writer requirements-engineer doc-generator"
# A line naming a retired agent is legitimate when it says so. Version strings
# count because "absorbed into `tester` (v3.0.0)" is the shape migration notes
# actually use.
b3_marker='retired|absorbed|formerly|v[0-9]+\.[0-9]+\.[0-9]+'
b3_re=$(printf '%s' "$b3_retired" | tr ' ' '|')

# The matcher, as ONE function, so the two control arms below exercise the same
# code the real scan does rather than a re-typed approximation of it.
# Returns 0 (true) when the line SHOULD be flagged.
b3_should_flag() {
  case "$1" in
    *test-writer*|*requirements-engineer*|*doc-generator*)
      printf '%s' "$1" | grep -qiE "$b3_marker" && return 1
      return 0 ;;
  esac
  return 1
}

# Candidate extractor: `<lineno>:<text>` for every line matching a retired name
# OUTSIDE a fenced code block. ONE function, so arm E exercises the code the
# real scan runs rather than a re-typed approximation of it.
b3_extract() { # <file>
  awk -v re="$b3_re" '
    /^[[:space:]]*(```|~~~)/ { fence = 1 - fence; next }
    !fence && $0 ~ re { print NR ":" $0 }
  ' "$1" 2>/dev/null
}

b3_bad=0
b3_scanned=0
b3_oddfence=0
while IFS= read -r b3_f; do
  [ -n "$b3_f" ] || continue
  case "$b3_f" in
    docs/plans/*) continue ;;
    docs/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-*) continue ;;
  esac
  b3_scanned=$((b3_scanned + 1))
  # Arm F input: an odd delimiter count means fence state desyncs and the tail
  # of the file is treated as fenced — a silent CLEAN on live prose.
  # `grep -c` PRINTS 0 and EXITS 1 on no match, so a `|| echo 0` fallback
  # appends a SECOND line and the arithmetic below dies on "0\n0". The count is
  # always printed; there is nothing to fall back to.
  b3_fc=$(grep -cE '^[[:space:]]*(```|~~~)' "$b3_f" 2>/dev/null)
  if [ $(( ${b3_fc:-0} % 2 )) -ne 0 ]; then
    echo "    $b3_f has $b3_fc fence delimiters (odd) — fence state desyncs and the tail of the file would be scanned as if fenced"
    b3_oddfence=$((b3_oddfence + 1))
  fi
  while IFS= read -r b3_hit; do
    [ -n "$b3_hit" ] || continue
    b3_lno=${b3_hit%%:*}
    b3_txt=${b3_hit#*:}
    if b3_should_flag "$b3_txt"; then
      echo "    $b3_f:$b3_lno NAMES A RETIRED AGENT with no retirement marker"
      echo "      ${b3_txt}" | cut -c1-160
      b3_bad=$((b3_bad + 1))
    fi
  done < <(b3_extract "$b3_f")
done < <(git ls-files -- 'docs/*.md' 'docs/*/*.md' 'user-level-reference/*.md' 'user-level-reference/*/*.md' 'user-level-reference/*/*/*.md' 'skills/*.md' 'output-styles/*.md' 2>/dev/null)

# Arm A — the assertion itself.
if [ "$b3_bad" -eq 0 ]; then
  ok "check 32 (arm A): no live doc names a retired agent without a retirement marker ($b3_scanned docs scanned)"
else
  ko "check 32 (arm A): $b3_bad line(s) name a RETIRED agent as if it were live — see above. Fix by naming the survivor (test-writer -> tester, requirements-engineer -> architect, doc-generator -> coder), or, if the line is a record of what was true then, ANNOTATE it with the retirement rather than rewriting it"
fi

# Arm B (POSITIVE CONTROL) — a synthetic unmarked line MUST be flagged. Without
# this, a matcher that never fires makes arm A green having measured nothing.
if b3_should_flag "spawn a doc-generator to write the release notes"; then
  ok "check 32 (arm B): a synthetic unmarked retired-agent line IS flagged — arm A is not passing vacuously"
else
  ko "check 32 (arm B): a synthetic unmarked retired-agent line was NOT flagged — the matcher is dead and arm A means nothing"
fi

# Arm C (NEGATIVE CONTROL) — the SAME name WITH a marker must NOT be flagged.
# Positives alone cannot distinguish a working guard from one that fires on
# everything, and a guard that fires on everything is the one that gets deleted.
if b3_should_flag "tester absorbed test-writer in v3.0.0"; then
  ko "check 32 (arm C): a properly MARKED retirement note was flagged — this check fires on everything, including the migration notes that document the retirement"
else
  ok "check 32 (arm C): a properly marked retirement note is NOT flagged — arm B is discriminating, not unconditional"
fi

# Arm D — the retired set and the scope must both be non-empty. An empty
# retired list makes every line pass; an empty file list makes every file pass.
# Either one reports green having measured nothing.
b3_n=0
for b3_name in $b3_retired; do b3_n=$((b3_n + 1)); done
if [ "$b3_n" -ge 1 ] && [ "$b3_scanned" -ge 10 ]; then
  ok "check 32 (arm D): $b3_n retired name(s) checked against $b3_scanned live docs — neither input is empty"
else
  ko "check 32 (arm D): retired names=$b3_n, docs scanned=$b3_scanned (floor 10) — an empty input makes arm A green having measured NOTHING"
fi

# Arm E (TWO-SIDED CONTROL on the FENCE EXTRACTOR). A fence-aware scan can fail
# in two opposite directions and only one of them is loud: extracting nothing at
# all is the CLEAN answer. So assert both sides against one synthetic file —
# the fenced hit must be invisible, the prose hit one line later must not be.
b3_tmp=$(mktemp -d 2>/dev/null || echo "/tmp/b3-$$")
mkdir -p "$b3_tmp"
{
  printf '%s\n' 'intro prose with no names'
  printf '%s\n' '```'
  printf '%s\n' 'doc-generator 10 | test-writer 4'
  printf '%s\n' '```'
  printf '%s\n' 'spawn a doc-generator to write the release notes'
} > "$b3_tmp/fence.md"
b3_got=$(b3_extract "$b3_tmp/fence.md")
if printf '%s' "$b3_got" | grep -q '^5:' && ! printf '%s' "$b3_got" | grep -q '^3:'; then
  ok "check 32 (arm E): the fence extractor skips a FENCED retired-name line and still returns the PROSE one — exclusion is discriminating, not blanket"
else
  ko "check 32 (arm E): fence extractor returned [$b3_got]; expected line 5 (prose) and NOT line 3 (fenced). Returning neither is the CLEAN-looking failure — arm A would be green having extracted nothing"
fi
rm -rf "$b3_tmp"

# NOTE: check 33 (EOL) is appended after arm F below — it is a file-level census
# with no relation to the retired-name scan and simply lands at the end.

# Arm F — fence delimiters must be balanced in every scanned file. An odd count
# leaves the tail of a file permanently "inside a fence", so live prose after it
# is never scanned and arm A returns clean. This is the one way the exclusion
# above can turn into a silent false negative.
if [ "$b3_oddfence" -eq 0 ]; then
  ok "check 32 (arm F): fence delimiters are balanced in all $b3_scanned scanned docs — fence state cannot desync and swallow live prose"
else
  ko "check 32 (arm F): $b3_oddfence scanned doc(s) have an ODD fence-delimiter count — see above. Everything after the unmatched delimiter is scanned as if fenced, so arm A is clean for that region whatever it contains"
fi

# ---------------------------------------------------------------------------
# 33. NO TRACKED FILE CARRIES A CARRIAGE RETURN (v3.0.3).
#
#     "Every file is LF" has been an invariant since v1 and nothing executed it.
#     `scripts/template_propagate_to_variants` can emit CRLF, and a census that
#     cannot see line endings is the same class of blind spot as one that cannot
#     see whether a hook is REGISTERED.
#
#     READ THE BLOBS, NOT THE WORKING TREE. On a consumer checkout with
#     `core.autocrlf=true` every text file in the working tree has CRLF by
#     design, and a working-tree scan would go red on a repository that is
#     perfectly clean. `git show :<path>` reads the staged/committed bytes,
#     which are what other consumers receive.
#
#     Binary files are skipped by the same extension list `.gitattributes`
#     marks binary; a CR inside one of those is content, not an EOL.
# ---------------------------------------------------------------------------
echo
eol_bad=0
eol_scanned=0
eol_names=""
# NUL-delimited: a `for f in $(git ls-files)` word-splits on a filename with a
# space in it and silently under-scans, which is the same clean-looking failure
# the scanned-count floor below exists to catch.
eol_cr=$(printf '\r')
while IFS= read -r -d '' f; do
  case "$f" in
    *.png|*.jpg|*.jpeg|*.gif|*.ico|*.icns|*.webp|*.woff|*.woff2|*.ttf|*.otf|*.eot|*.gz|*.zip|*.pdf|*.jar|*.class|*.dll|*.exe) continue ;;
  esac
  eol_scanned=$((eol_scanned + 1))
  if git show ":$f" 2>/dev/null | grep -qU "$eol_cr"; then
    eol_bad=$((eol_bad + 1))
    eol_names="$eol_names $f"
  fi
done < <(git ls-files -z 2>/dev/null)
if [ "$eol_scanned" -lt 50 ]; then
  # A census that scanned almost nothing reports clean for the wrong reason.
  ko "check 33: only $eol_scanned tracked text files enumerated — the file list is broken, not the repository clean"
elif [ "$eol_bad" -eq 0 ]; then
  ok "check 33: all $eol_scanned tracked text blobs are LF-only (no CR)"
else
  ko "check 33: $eol_bad tracked blob(s) contain CR:$eol_names — normalize to LF (sed -i 's/\r\$//', never PowerShell) and re-add"
fi

# ---------------------------------------------------------------------------
# 34. HEADING-ANCHORED PLACEMENT CHECK, against a real fixture (v3.0.4, item
#     B3). A merge can be clean by has_conflicts/dropped_lines and still splice
#     the template's new content into the wrong section — see
#     scripts/fixtures/b3-placement/README.md for the real three-way sync this
#     was measured from. scripts/check-b3-placement.sh implements the
#     heading-anchored algorithm from SKILL.md step 4; this row runs it against
#     BOTH arms of the fixture and asserts each lands on its documented
#     verdict — RED on the misplaced merge, GREEN on the correct splice. A
#     check that only ever prints RED (or only ever GREEN) is not a working
#     check; both arms must be seen to fire correctly, on every run.
# ---------------------------------------------------------------------------
echo
B3D=scripts/fixtures/b3-placement
B3C=scripts/check-b3-placement.sh
if [ ! -f "$B3C" ] || [ ! -d "$B3D" ]; then
  ko "check 34: $B3C or $B3D missing — the placement check has no fixture to run against"
else
  if bash "$B3C" "$B3D/base.md" "$B3D/template.md" "$B3D/merged.md" >/dev/null 2>&1; then
    ko "check 34: placement check reported GREEN on $B3D/merged.md — expected RED (known-misplaced fixture); the check is not detecting misplacement"
  else
    ok "check 34: placement check correctly reports RED on $B3D/merged.md (added block under the wrong heading)"
  fi
  if bash "$B3C" "$B3D/base.md" "$B3D/template.md" "$B3D/spliced-negative-control.md" >/dev/null 2>&1; then
    ok "check 34: placement check correctly reports GREEN on $B3D/spliced-negative-control.md (added block under the correct heading)"
  else
    ko "check 34: placement check reported RED on $B3D/spliced-negative-control.md — expected GREEN (known-correct fixture); the check fires on every added block regardless of placement"
  fi
fi

# ---------------------------------------------------------------------------
# Check 35 — BYTE BUDGET on the three per-project template files.
#
# v3.0.0 subtracted (AGENT_TEAM.md 54.5 KB -> 33.3 KB); v3.0.1 and v3.0.2 added
# back, because every fix shipped with its rationale written into the operative
# file, and no check measured bytes. The v2.0 plan set project CLAUDE.md at
# <= 6 KB and always-loaded at <= 20 KB; at v3.0.2 CLAUDE.md was 11.6 KB.
#
# RATCHET: these budgets only ever go DOWN. A diet task lowers the budget and
# cuts content in the SAME commit, so this check is never red at a commit.
# Anyone raising a budget is making a release decision and must say so in the
# CHANGELOG.
#
# TWO-SIDED: the control arm proves the comparison executes. A check that
# cannot fail looks exactly like one that passed.
#
# v4.5.0 (spec C1): v4.0.3 -> v4.3.0 grew the bootstrap surface by 6,847 B, all
# of it in files no budget covered, so every always-loaded file is capped now.
# A new cap = the file's size at the v4.5.0 release commit + 128 B (under 2 KB)
# or 256 B, rounded up to 16. Caps bind the TEMPLATE SEEDS only:
# PROJECT_CONTEXT.md and rules/project.md are once-class, so a consumer's own
# copy is never measured here.
# ---------------------------------------------------------------------------
note "Check 35: byte budget on every always-loaded template file (CLAUDE.md, AGENT_TEAM.md, rules/project.md, project-instructions.md, PROJECT_CONTEXT.md per variant; the user-level CLAUDE.md and pm-report)"
BUDGET_CLAUDE_MD=6144
BUDGET_AGENT_TEAM_MD=20480
BUDGET_RULES_PROJECT_MD=880
BUDGET_PROJECT_INSTRUCTIONS_MD=960
BUDGET_USER_CLAUDE_MD=7856
BUDGET_PM_REPORT_MD=2944
# PROJECT_CONTEXT.md is capped PER VARIANT: the variants differ by more than
# the margin. An unknown variant gets 0, which fails loudly.
c35_ctx_budget() { # <variant>
  case "$1" in
    general) echo 5392 ;;
    dotnet) echo 5568 ;;
    dotnet-maui) echo 5920 ;;
    rust-tauri) echo 5744 ;;
    java) echo 5552 ;;
    python) echo 5520 ;;
    *) echo 0 ;;
  esac
}
c33_pairs=("CLAUDE.md:$BUDGET_CLAUDE_MD" "AGENT_TEAM.md:$BUDGET_AGENT_TEAM_MD" ".claude/rules/project.md:$BUDGET_RULES_PROJECT_MD" ".claude/project-instructions.md:$BUDGET_PROJECT_INSTRUCTIONS_MD" "PROJECT_CONTEXT.md:per-variant")
c35_single=("user-level-reference/CLAUDE.md:$BUDGET_USER_CLAUDE_MD" "output-styles/pm-report.md:$BUDGET_PM_REPORT_MD")
c33_fail=0
c33_rows=0
c35_row() { # <file> <budget>
  [ -f "$1" ] || { ko "check 35: $1 missing — the budget cannot be measured"; c33_fail=1; return; }
  sz=$(wc -c < "$1" | tr -d '[:space:]')
  c33_rows=$((c33_rows + 1))
  if [ "$sz" -gt "$2" ]; then
    ko "check 35: $1 is $sz bytes, budget $2 (+$((sz - $2)))"
    c33_fail=1
  fi
}
for v in $VARIANTS; do
  for pair in "${c33_pairs[@]}"; do
    b="${pair##*:}"
    [ "$b" = per-variant ] && b=$(c35_ctx_budget "$v")
    c35_row "templates/$v/${pair%%:*}" "$b"
  done
done
for pair in "${c35_single[@]}"; do
  c35_row "${pair%%:*}" "${pair##*:}"
done
# Expected row count is derived from the loop shape (pairs x variants +
# singles), not hard-coded, so dropping/adding a budgeted file never needs a
# manual count update here.
c33_variant_count=$(printf '%s\n' "$VARIANTS" | wc -w)
c33_expected_rows=$(( ${#c33_pairs[@]} * c33_variant_count + ${#c35_single[@]} ))
# Control arm: the comparison above must be able to fire.
c33_ctrl_sz=$(wc -c < templates/general/CLAUDE.md | tr -d '[:space:]')
if [ "$c33_ctrl_sz" -gt 0 ] && [ "$c33_rows" -eq "$c33_expected_rows" ]; then
  [ "$c33_fail" -eq 0 ] && ok "check 35: $c33_rows/$c33_expected_rows files within budget; control arm fires"
else
  ko "check 35: CONTROL FAILED — rows=$c33_rows (want $c33_expected_rows), control size=$c33_ctrl_sz; the budget comparison did not run over every file"
fi
ok "check 35 (info): the harness-injected surface is capped at $((BUDGET_CLAUDE_MD + BUDGET_RULES_PROJECT_MD + BUDGET_PROJECT_INSTRUCTIONS_MD + BUDGET_USER_CLAUDE_MD + BUDGET_PM_REPORT_MD)) B in every variant (CLAUDE.md + rules/project.md + project-instructions.md + user-level CLAUDE.md + pm-report)"

# ---------------------------------------------------------------------------
# Check 36 — OWNERSHIP TABLE COVERAGE (v3.1, spec §6).
#
# Every file a consumer actually receives — templates/<variant>/** plus the
# repo-root hooks/** tree setup-project.sh copies verbatim — must match a rule in
# templates/ownership.json (first match wins). A file with no class is a red
# gate, not an implicit `template`.
#
# Reverse arm: every rule pattern must match at least one file in that same
# enumeration, counted PER RULE INDEX from the classifier's 4th column — a
# stale or over-broad rule (a bare `*.sh` that would clobber a consumer's root
# preflight.sh) cannot sit unnoticed. This is the toolkit half of the "absent
# from the manifest is project" guarantee; the server tests the other half.
#
# Known pending exception: .claude/rules/project.md is seeded by Phase 3
# Task 3.2 — until then it matches nothing in the shipped templates, so it is
# allowlisted below rather than turning the check red. Remove the allowlist
# entry when Task 3.2 lands.
# ---------------------------------------------------------------------------
note "Check 36: templates/ownership.json covers every template file, and no rule is dead"
# v5.0: PERMANENT legacy-classification rows. The templates ship no .claude/agents/*.md
# and no .claude/agent-grants.json, but those two rules stay in ownership.json so a v4.x
# consumer's existing copies classify (TEMPLATE_DELETED / a defined status), never as
# "unknown" (design §4, Task 10 ruling 1). They match no template file by design.
C36_PENDING_RULES=".claude/rules/project.md .claude/agents/*.md .claude/agent-grants.json"
c36_fail=0
# Two parallel lists, same line count and order: the display path (what a
# human sees in a failure message) and the classify path (relative to the
# tree root a rule pattern is written against — templates/<v>/ for template
# files, repo root for hooks/**).
c36_full_file=$(mktemp)
c36_rel_file=$(mktemp)
for v in general dotnet dotnet-maui rust-tauri java python; do
  c36_v_rels=$(cd "templates/$v" && find . -type f | sed 's#^\./##' | grep -v '^CLAUDE\.local\.md$')
  echo "$c36_v_rels" | sed "s#^#$v/#" >> "$c36_full_file"
  echo "$c36_v_rels" >> "$c36_rel_file"
done
c36_hooks_rels=$(cd hooks && find . -type f | sed 's#^\./##')
echo "$c36_hooks_rels" | sed 's#^#hooks/#' >> "$c36_full_file"
echo "$c36_hooks_rels" | sed 's#^#hooks/#' >> "$c36_rel_file"
c36_files=$(wc -l < "$c36_full_file" | tr -d '[:space:]')

c36_class_file=$(mktemp)
node -e 'require("./templates/ownership.json")' 2>/dev/null \
  || { ko "check 36: templates/ownership.json is unreadable (missing, bad JSON, no node, or cwd is not the repo root) — the coverage arms measured nothing"; c36_fail=1; }
node scripts/lib/ownership-classify.mjs templates/ownership.json $(cat "$c36_rel_file") > "$c36_class_file"
c36_class_rows=$(wc -l < "$c36_class_file" | tr -d '[:space:]')
[ "$c36_class_rows" = "$c36_files" ] \
  || { ko "check 36: classifier emitted $c36_class_rows rows for $c36_files files — the join is misaligned and the coverage arm measured nothing"; c36_fail=1; }
paste "$c36_full_file" "$c36_class_file" > "${c36_class_file}.joined"

c36_unclassified=""
while IFS=$'\t' read -r full rel cls tgt idx; do
  [ "$cls" = "UNCLASSIFIED" ] && { c36_unclassified="$c36_unclassified $full"; c36_fail=1; }
done < "${c36_class_file}.joined"

# reverse arm: every rule index must appear at least once in column 4
c36_rule_count=$(node -e 'console.log(require("./templates/ownership.json").rules.length)')
c36_dead=""
c36_pending_hit=0
i=0
while [ "$i" -lt "$c36_rule_count" ]; do
  pat=$(node -e "console.log(require('./templates/ownership.json').rules[$i].pattern)")
  if awk -F'\t' -v idx="$i" '$4==idx{c++} END{exit !(c>0)}' "$c36_class_file"; then
    :
  else
    is_pending=0
    for p in $C36_PENDING_RULES; do [ "$p" = "$pat" ] && is_pending=1; done
    if [ "$is_pending" = 1 ]; then
      c36_pending_hit=$((c36_pending_hit+1))
    else
      c36_dead="$c36_dead $pat"; c36_fail=1
    fi
  fi
  i=$((i+1))
done

# also refuse a bare root wildcard pattern (would classify consumer-owned root files)
if node -e 'process.exit(require("./templates/ownership.json").rules.some(r=>/^\*{1,2}(\.[A-Za-z0-9]+)?$/.test(r.pattern))?1:0)'; then :; else
  ko "check 36: a bare root wildcard rule (*, ** or *.ext) is present — it would classify consumer-owned root files"; c36_fail=1
fi
if [ "$c36_files" -lt 60 ]; then ko "check 36: CONTROL FAILED — only $c36_files template files enumerated (want >= 60)"; c36_fail=1; fi
[ -z "$c36_unclassified" ] || ko "check 36: unclassified template files:$c36_unclassified"
[ -z "$c36_dead" ] || { ko "check 36: rule patterns matching no template file:$c36_dead"; c36_fail=1; }
rm -f "$c36_full_file" "$c36_rel_file" "$c36_class_file" "${c36_class_file}.joined"
[ "$c36_fail" -eq 0 ] && ok "check 36: $c36_files template files classified; every rule live; no bare root wildcard; $c36_pending_hit pending rule(s) allowed"

# ---------------------------------------------------------------------------
# Check 37 — CONTEXT-MODE SENTINEL (v3.1, spec §5; measured 2026-09-05;
# extended v3.1.5).
# The context-mode plugin has TWO writers with the same guard: the MCP server
# bundle's writeRoutingInstructions() (server.bundle.mjs) and the launcher
# start.mjs, which runs on EVERY server spawn -- session start and every /mcp
# reconnect. Each appends the routing block to <project>/CLAUDE.md unless the
# file already includes("context-mode"). Under template ownership that is a
# permanent unauthored out-of-region edit for every consumer running the
# plugin: discarded on sync, re-appended on the next spawn, forever. Keep one
# line containing the literal in every variant AND in this repo's own root
# CLAUDE.md (measured 2026-09-12: the root lacked it and was re-injected on
# every spawn while the six variants were fine), and re-read the predicate
# from BOTH writers wherever the plugin is installed, so a change to either
# turns red rather than silent.
#
# The root is "not a seventh variant" for hooks and settings; it IS a project
# CLAUDE.md that Claude Code opens, which is the only property this check
# cares about.
# ---------------------------------------------------------------------------
note "Check 37: the context-mode sentinel is in every templates/*/CLAUDE.md and the root CLAUDE.md; both plugin writers re-measured where installed"
c37_fail=0
c37_files=0
for f in templates/*/CLAUDE.md CLAUDE.md; do
  c37_files=$((c37_files + 1))
  grep -q 'context-mode' "$f" || { ko "check 37: $f lacks the context-mode sentinel -- the plugin's launcher will append its routing block on the next server spawn"; c37_fail=1; }
done
# Predicate arms: every installed copy of either writer. An unmatched glob
# stays literal and fails the -f test, so an uninstalled plugin yields zero
# measured files and a NOTE, never a false pass.
c37_measured=0
for c37_src in "${C37_BUNDLE:-$HOME/.claude/plugins/marketplaces/context-mode/server.bundle.mjs}" \
               "$HOME"/.claude/plugins/cache/context-mode/context-mode/*/server.bundle.mjs \
               "$HOME"/.claude/plugins/cache/context-mode/context-mode/*/start.mjs; do
  [ -f "$c37_src" ] || continue
  c37_measured=$((c37_measured + 1))
  grep -q 'includes("context-mode")' "$c37_src" \
    || { ko "check 37: installed writer $c37_src no longer uses includes(\"context-mode\") -- re-measure the predicate before trusting the sentinel"; c37_fail=1; }
done
if [ "$c37_measured" -eq 0 ]; then
  note "check 37: context-mode plugin not installed here -- writer predicate not re-measured (sentinel still asserted in $c37_files files)"
fi
[ "$c37_fail" -eq 0 ] && ok "check 37: sentinel present in $c37_files files ($((c37_files - 1)) variants + root); $c37_measured installed writer(s) still gate on includes(\"context-mode\")"

# ---------------------------------------------------------------------------
# Check 55 — the declared $VARIANTS list (:17) equals the set of templates/*/
# directories actually on disk. Check 37's glob (above) absorbs an undeclared
# directory silently; this check is what turns that silence red. The
# declaration at :17 STAYS -- it is a statement of intent this check verifies
# reality against. Compared as SETS: the declaration is not sorted and must
# not be reordered to satisfy the comparator.
# ---------------------------------------------------------------------------
note "Check 55: the declared VARIANTS list equals the set of templates/*/ directories on disk"
c55_declared=$(printf '%s\n' $VARIANTS | LC_ALL=C sort)
c55_disk=$(for d in templates/*/; do d=${d%/}; printf '%s\n' "${d#templates/}"; done | LC_ALL=C sort)
if [ "$c55_declared" = "$c55_disk" ]; then
  ok "check 55: VARIANTS ($(printf '%s\n' "$VARIANTS" | wc -w)) == templates/*/ on disk"
else
  ko "check 55: declared VARIANTS and templates/*/ differ -- declared: [$(printf '%s ' $c55_declared)] disk: [$(printf '%s ' $c55_disk)]; a variant not on line 17 is invisible to every 'for v in \$VARIANTS' check"
fi

# ---------------------------------------------------------------------------
# Check 38 — VERSION two-line convention (v3.1). Line 1 = semver, line 2 = this
# release's summary. v3.0.4's first squash bumped line 1 and left v3.0.3's summary.
# ---------------------------------------------------------------------------
note "Check 38: VERSION line 2 changes whenever line 1 does"
c38_v_now=$(head -1 VERSION | tr -d '\r'); c38_s_now=$(sed -n 2p VERSION | tr -d '\r')
c38_last_tag=$(git tag --list 'v*' --sort=-v:refname | grep -v "^v${c38_v_now}\$" | head -1)
if [ -n "$c38_last_tag" ] && git cat-file -e "$c38_last_tag:VERSION" 2>/dev/null; then
  c38_v_tag=$(git show "$c38_last_tag:VERSION" | head -1 | tr -d '\r'); c38_s_tag=$(git show "$c38_last_tag:VERSION" | sed -n 2p | tr -d '\r')
  if [ "$c38_v_now" != "$c38_v_tag" ] && [ "$c38_s_now" = "$c38_s_tag" ]; then
    ko "check 38: VERSION line 1 moved ($c38_v_tag -> $c38_v_now) but line 2 still carries $c38_last_tag's summary"
  else
    ok "check 38: VERSION $c38_v_now; summary differs from $c38_last_tag's (or version unchanged)"
  fi
  c38_lines=$(awk 'END{print NR}' VERSION)
  [ "$c38_lines" -eq 2 ] || ko "check 38: VERSION must have exactly two lines (has $c38_lines)"
else
  note "check 38: no previous tag with a VERSION file — skipped"
fi

# ---------------------------------------------------------------------------
# Check 39 — SUPERSEDED BY v4.1 (spec 2026-09-18, rulings R-F/R-H; retargeted
# in Task 3 of the v4.1 plan). This check was v3.1 Phase 3's reversal of an
# earlier plan to make CLAUDE.md fully template-owned: it existed BECAUSE (a)
# an unscoped or session-start-absent rules file reaches nobody, so the
# PROJECT-CUSTOM region was the only always-on channel, and (b) the sync
# server's splice only round-trips a consumer's region when BOTH sides carry
# the markers — removing them from the template would have silently discarded
# every consumer's region on their next sync.
#
# v4.1 resolves both reasons the check was guarding against, by changing the
# server's splice rule first (the exact escape this check's own header names):
# (a) `.claude/project-instructions.md` is imported by a plain `@` line at the
# end of CLAUDE.md, so it is always loaded at session start — the "reaches
# nobody" failure this check was raised against does not apply to an imported
# file; (b) the data-loss path is closed by construction, not by assumption —
# `template_apply_file` REFUSES to apply a region-less CLAUDE.md over a v3
# manifest (`MIGRATION_REQUIRED`, detected against the CURRENT checkout's
# template, spec §7 / plan ruling R-J) until `template_migrate_manifest` has
# moved the region body verbatim into `project-instructions.md`; only then does
# CLAUDE.md become a template-class file with no region to splice, overwritten
# outright by `claude_md_identical`, with `deny-claude-md-writes.sh` (Task 2)
# refusing a project edit to it under the resulting v4 manifest. No consumer
# reaches a region-less template without the migration having already moved
# their content out. So the CLAUDE.md-region half of this check is
# retired (checks 51/52 assert the new invariant: last line is the `@` import,
# no PROJECT-CUSTOM marker survives); the pointer-to-conventions half survives
# under a narrower assertion, since removing that line is still a real
# regression. The 47 `AGENT_TEAM.md`/agent regions are UNCHANGED (R-H) and
# this check never touched them.
# ---------------------------------------------------------------------------
echo
note "Check 39: every variant CLAUDE.md points at .claude/rules/ conventions (v4.1: PROJECT-CUSTOM assertions retired, see checks 51/52)"
c39_fail=0
for v in $VARIANTS; do
  f="templates/$v/CLAUDE.md"
  if [ ! -f "$f" ]; then
    ko "check 39: $f missing"; c39_fail=1; continue
  fi
  grep -qF '.claude/rules/' "$f" || { ko "check 39: $f has no pointer line naming .claude/rules/"; c39_fail=1; }
done
[ "$c39_fail" -eq 0 ] && ok "check 39: 6/6 variant CLAUDE.md files carry a .claude/rules/ pointer line"

# ---------------------------------------------------------------------------
# Check 40 — no variant may ship a PROJECT_CONTEXT.md key spelling that our OWN
# ownership.json audit config marks deprecated (v3.1.3).
#
# FOUND BY A CONSUMER, not by us: templates/ownership.json audits
# PROJECT_CONTEXT.md with deprecated_keys {"Gate Command": "Gate",
# "Test Command": "Test"}, while templates/java and templates/python shipped
# exactly those two spellings. A fresh adoption of either variant was BORN
# DEPRECATED against the toolkit's own table -- the config and the artifact it
# describes disagreed, and nothing compared them.
#
# This is the same class as check 39's real rationale and as the v3.1.2
# template_version literal: a constant repeated in two places with no check
# joining them drifts, and the drift is invisible because each side looks
# right on its own.
#
# TWO-SIDED: the control arm proves the scan can fire. A check that cannot
# fail looks exactly like one that passed.
# ---------------------------------------------------------------------------
note "Check 40: no variant ships a PROJECT_CONTEXT.md key spelling ownership.json calls deprecated"
c40_fail=0
c40_rows=0
c40_dep=$(sed -n 's/.*"deprecated_keys"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p' templates/ownership.json \
          | grep -o '"[^"]*"[[:space:]]*:' | tr -d '":' | sed 's/[[:space:]]*$//')
if [ -z "$c40_dep" ]; then
  ko "check 40: could not read deprecated_keys out of templates/ownership.json -- the scan would be vacuous"
  c40_fail=1
fi
for v in $VARIANTS; do
  f="templates/$v/PROJECT_CONTEXT.md"
  [ -f "$f" ] || { ko "check 40: $f missing"; c40_fail=1; continue; }
  while IFS= read -r dk; do
    [ -n "$dk" ] || continue
    c40_rows=$((c40_rows + 1))
    if grep -q "^- \*\*$dk\*\*:" "$f"; then
      ko "check 40: $f ships '- **$dk**:', which ownership.json marks deprecated"
      c40_fail=1
    fi
  done <<EOF
$c40_dep
EOF
done
# Control arm: the same grep against a spelling every variant DOES ship must
# fire, or the loop above proves nothing about the files it read.
c40_ctl=0
for v in $VARIANTS; do
  grep -q "^- \*\*Gate\*\*:" "templates/$v/PROJECT_CONTEXT.md" 2>/dev/null && c40_ctl=$((c40_ctl + 1))
done
if [ "$c40_ctl" -ne 6 ]; then
  ko "check 40 CONTROL: '- **Gate**:' found in $c40_ctl/6 variants -- the scan cannot be trusted (or a variant lost its Gate key)"
  c40_fail=1
fi
[ "$c40_fail" -eq 0 ] && ok "check 40: $c40_rows variant/deprecated-key pairs clean; control found **Gate** in 6/6"

# ---------------------------------------------------------------------------
# Check 41 — the declared-key readers MUST keep the `( Command)?` tolerance
# (v3.1.4). This is check 40's own exposure, found by the consumer with the
# most to lose from it.
#
# Check 40 normalised the templates to `**Gate**` / `**Test**`. That is right
# for new adoptions -- and it means NO TEMPLATE EXERCISES THE OLD SPELLING ANY
# MORE. But `PROJECT_CONTEXT.md` is a `once` file, so every existing consumer
# who was seeded with `**Gate Command**` keeps it FOREVER; the normalised
# template never reaches them. The regex tolerance in these readers is now the
# only thing standing between such a consumer and a gate that resolves to the
# empty string.
#
# AND AN EMPTY GATE_CMD IS NOT AN ERROR -- it is a no-op that exits 0. So
# removing the tolerance would present to those consumers as "the gate passes",
# not as a failure. Silent, and in the direction of less enforcement.
#
# Nothing else in this repo would go red if someone deleted `( Command)?` as
# dead code, because after check 40 it has no template-side user. This check IS
# that user. Do not remove it without also proving no consumer carries the old
# spelling, which is not a thing this repo can observe.
#
# TWO-SIDED: the control proves the scan reads real reader lines.
# ---------------------------------------------------------------------------
note "Check 41: declared-key readers keep the ( Command)? tolerance for once-seeded consumers"
c41_fail=0
c41_hits=0
c41_bad=0
# ENUMERATE the readers; do not assert a KNOWN LIST. A fixed list passes when
# someone adds a FIFTH reader without the tolerance -- and that is now the
# likeliest way this regresses, because after check 40 the pattern has no
# template-side user: a new reader written against the normalised `**Gate**`
# spelling is correct by every template in this repo and silently wrong for
# every once-seeded consumer.
#
# A fixed COUNT (exactly 4) would catch that, but it also goes red for a
# CORRECTLY written fifth reader, which is a false alarm on a good change.
# Enumerating and requiring the tolerance on each is strictly better: it fails
# on a new reader that lacks it, passes one that has it, and the floor below
# still notices readers disappearing.
#
# The predicate wants a real reader line -- a `grep -E` against
# PROJECT_CONTEXT.md naming the EXACT **Gate**/**Test** key (bare, or with the
# `( Command)?` tolerance) -- not the prose around it, which mentions both file
# and key freely, and not a DIFFERENT key that merely starts with the same
# word, e.g. v4.3.0's `**Test paths**:` (hooks/pre-commit-test.sh) or
# `**Gate extra**:` (a later reader) -- neither ever had an old "... Command"
# spelling to tolerate, so requiring the tolerance on them would be
# meaningless, and without this anchor they were caught by the old substring
# match and flagged as false positives (v4.3.0 A1, tree 502bbbb). Anchoring on
# the key's closing `\*\*:` -- immediately after the bare name or after the
# optional `( Command)?` -- keeps the four known readers matched and excludes
# every other `Gate `.../`Test `... key.
c41_readers=$(grep -n 'grep -E' hooks/*.sh plugins/*/hooks/*.sh 2>/dev/null \
              | grep 'PROJECT_CONTEXT\.md' \
              | grep -E '\\\*\\\*(Gate|Test)(\( Command\)\?)?\\\*\\\*:')
if [ -z "$c41_readers" ]; then
  ko "check 41: found NO declared-key reader lines at all -- the enumerator is broken, or every reader was removed; either way this check is vacuous"
  c41_fail=1
fi
while IFS= read -r c41_line; do
  [ -n "$c41_line" ] || continue
  c41_hits=$((c41_hits + 1))
  c41_where=${c41_line%%:*}:$(printf '%s' "$c41_line" | cut -d: -f2)
  # -F on a distinctive literal substring: the reader lines carry the pattern
  # as `\*\*Gate( Command)?\*\*:` -- backslashes and all -- so a regex written
  # to look like the pattern does not match the source that contains it. The
  # first version of this check did exactly that and reported all four sites
  # missing while the tolerance was present in every one.
  case "$c41_line" in
    *"( Command)?"*) ;;
    *) ko "check 41: $c41_where reads a declared key WITHOUT the ( Command)? tolerance -- every once-seeded consumer carrying the old spelling resolves an EMPTY command there, which exits 0 and reads as a pass"
       c41_bad=$((c41_bad + 1)); c41_fail=1 ;;
  esac
done <<EOF
$c41_readers
EOF
# Floor: the four known readers at the time of writing. Fewer means a reader
# was deleted rather than fixed, which the per-line scan above cannot see.
if [ "$c41_hits" -lt 4 ]; then
  ko "check 41: only $c41_hits declared-key reader sites found, expected at least 4 -- a reader was removed, or the enumerator stopped matching one"
  c41_fail=1
fi
# Control: the same grep for a spelling no reader has must NOT match, or the
# pattern above is matching something other than what it names.
if grep -qF 'Gruntle( Command)?' hooks/gate-before-merge.sh 2>/dev/null; then
  ko "check 41 CONTROL: matched a key no reader defines -- the scan is not reading what it claims"
  c41_fail=1
fi
[ "$c41_fail" -eq 0 ] && ok "check 41: $c41_hits enumerated reader sites all keep the tolerance ($c41_bad without); control did not match a fabricated key"

# ---------------------------------------------------------------------------
# Check 42 — `requires_skill` in templates/ownership.json can never exceed the
# toolkit's own VERSION, and must be tag-shaped (v3.1.4 follow-up).
#
# `requires_skill` is read by the sync server AT CALL TIME from whatever
# checkout the consumer has, with no review on the server side and no
# monotonicity: unlike `requires_server`, which can only move toward more
# protection, this field can be wrong in the HARMFUL direction. A well-formed
# but wrong value -- `">=v9.0.0"` -- refuses every consumer's write-mode
# migration with no server release and no error on our side. The server's
# unparseable->warn rule catches garbage; it does not catch a plausible
# mistake. Raised by the server session as its second objection to the guard.
#
# Two properties, each two-sided:
#   (a) SHAPE: exactly `>=vX.Y.Z`. A bare `3.1.3` or `>=3.1.3` is unparseable
#       to a tag-comparing server, which proceeds-and-warns -- the guard is
#       then silently disarmed rather than loudly wrong.
#   (b) BOUND: floor <= "v" + VERSION line 1. A floor above the version that
#       ships it is a floor no consumer can meet. Equality is fine (this
#       release IS the floor); lower is fine (less protection, never lockout).
#
# ABSENCE IS RED, not skipped: the field has been load-bearing since v3.1.3
# and dropping it disarms 0.3.6's guard for every consumer without any other
# check noticing.
#
# LIMIT, stated so nobody over-trusts this: it constrains the file at commit
# time in THIS repo. A consumer's old checkout can still declare an old floor.
# That direction is strictly less protection and never a lockout, so the
# asymmetry is the right way round.
# ---------------------------------------------------------------------------
note "Check 42: requires_skill is tag-shaped and never above this VERSION"
c42_fail=0
c42_floor=$(sed -n 's/.*"requires_skill"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' templates/ownership.json | head -1)
c42_ours="v$(head -1 VERSION | tr -d '\r\n')"
if [ -z "$c42_floor" ]; then
  ko "check 42: templates/ownership.json declares NO requires_skill -- the field has been load-bearing since v3.1.3; its absence disarms the server-side skill guard for every consumer"
  c42_fail=1
else
  case "$c42_floor" in
    '>=v'[0-9]*.[0-9]*.[0-9]*) ;;
    *) ko "check 42: requires_skill '$c42_floor' is not tag-shaped ('>=vX.Y.Z') -- a tag-comparing server cannot parse it, warns, and proceeds, so the guard is silently disarmed"
       c42_fail=1 ;;
  esac
  c42_bare=${c42_floor#>=}
  # sort -V puts the lower version first; the floor must sort first-or-equal.
  c42_low=$(printf '%s\n%s\n' "$c42_bare" "$c42_ours" | sort -V | head -1)
  if [ "$c42_low" != "$c42_bare" ]; then
    ko "check 42: requires_skill '$c42_floor' is ABOVE this toolkit's own VERSION ($c42_ours) -- no consumer can meet it, so every write-mode migration would be refused with no server release involved"
    c42_fail=1
  fi
fi
# Arm 2 -- requires_skill is non-decreasing since the previous release. Arm 1
# above only catches a floor ABOVE VERSION; a stale-low floor is invisible to
# it (measured: everything-but-the-floor moved -> 420/0 at v4.1.0). The
# previous release's NAME comes from the CHANGELOG, and which heading names it
# depends on the phase this commit is in: heading 1 is the previous release
# whenever it is ALREADY a released (tagged) commit -- development phase,
# where heading 1 hasn't moved on to the new release yet, so comparing
# against it catches a lowering immediately; otherwise heading 1 is the
# unreleased version this commit is building toward, so heading 2 -- the
# release commit itself -- is the true previous release. After the tag,
# heading 1 IS the release just cut, so this arm is comparing the working
# tree's own floor against the floor that release shipped with -- the
# comparison that protects the entire next development cycle against the
# floor quietly slipping back down; it reads exactly equal only at the
# tagged commit itself, and moves apart the moment either floor does. Never
# `git describe --tags --abbrev=0`, which answers "nearest reachable tag" and
# moves with reachability and with any non-release tag.
c42_bare=${c42_bare:-}
c42_h1=$(grep -m1 -o '^## v[0-9][0-9.]*' CHANGELOG.md | sed 's/^## //')
if git rev-parse --verify --quiet "${c42_h1}^{commit}" >/dev/null 2>&1; then
  c42_prev=$c42_h1
else
  c42_prev=$(grep -m2 -o '^## v[0-9][0-9.]*' CHANGELOG.md | sed -n '2p' | sed 's/^## //')
fi
if [ -z "$c42_prev" ]; then
  ko "check 42 arm 2: CHANGELOG.md has no second '## v' heading -- the previous release cannot be named"; c42_fail=1
elif ! c42_prev_commit=$(git rev-parse --verify --quiet "${c42_prev}^{commit}"); then
  # DETECTION, not permission: a tag absent locally does not make a decrease likelier; SKIP by name.
  # (#15's extension is a PERMISSION and fails closed on absent data -- opposite polarity, on purpose.)
  skip "check 42 arm 2: previous release tag ${c42_prev} not present locally -- fetch tags (git fetch --tags) to enable the non-decreasing check"
else
  c42_prev_floor=$(git show "${c42_prev_commit}:templates/ownership.json" | sed -n 's/.*"requires_skill"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
  c42_prev_bare=${c42_prev_floor#>=}
  if [ -z "$c42_prev_bare" ]; then
    skip "check 42 arm 2: ${c42_prev}'s templates/ownership.json has no readable requires_skill -- cannot compare"
  else
    c42_low2=$(printf '%s\n%s\n' "$c42_prev_bare" "$c42_bare" | sort -V | head -1)
    if [ "$c42_low2" != "$c42_prev_bare" ]; then
      ko "check 42 arm 2: requires_skill '$c42_floor' is BELOW the previous release's '$c42_prev_floor' (${c42_prev}) -- a lowered floor re-admits skill bodies that release deliberately excluded"; c42_fail=1
    else
      ok "check 42 arm 2: requires_skill '$c42_floor' >= previous release ${c42_prev}'s '$c42_prev_floor'"
    fi
  fi
fi
# Control arm: the same comparison must be able to fire. Evaluate it against a
# floor that is certainly above us; if that reads as "not above", the sort is
# not doing what the check claims.
c42_ctl=$(printf '%s\n%s\n' "v99.0.0" "$c42_ours" | sort -V | head -1)
if [ "$c42_ctl" != "$c42_ours" ]; then
  ko "check 42 CONTROL: v99.0.0 did not sort above $c42_ours -- the bound comparison is inert"
  c42_fail=1
fi
[ "$c42_fail" -eq 0 ] && ok "check 42: requires_skill '$c42_floor' is tag-shaped and <= $c42_ours; control detected v99.0.0 as above"

# ---------------------------------------------------------------------------
# Check 56 -- the floor is a compatibility judgement a person signs, not a
# value check 42 can derive (arm 3, a declared-floor-equality check, was
# considered and not built -- both releases' floors staying stale together is
# exactly the green case it would exist to catch). PRESENCE of a signed
# 'Floor reviewed:' line is not enough on its own: nothing else in this
# script ties a CHANGELOG heading to VERSION -- check 42 arm 2 reads a
# heading too, but only to find the PREVIOUS release, and passes on an
# unbumped VERSION by comparing a tag to itself -- so a release that bumps
# VERSION without adding its own CHANGELOG section would otherwise pass on
# the section still sitting from the release before it. This check asserts
# TWO things in one counted line: the newest '## v' heading names THIS
# release (its version equals VERSION line 1), and that section carries the
# signed line -- kept as one PASS/FAIL rather than two, since a release with
# no matching section has no floor judgement of its own to read either way.
# Either extraction (VERSION, the heading) being unreadable is checked FIRST,
# before the comparison, so an empty value can never compare equal to
# another empty value and pass by accident. The `ko` message names exactly
# which of the three conditions failed.
# ---------------------------------------------------------------------------
note "Check 56: the newest CHANGELOG section is this release's own, and signs a 'Floor reviewed:' line"
c56_hv=$(grep -m1 -o '^## v[0-9][0-9.]*' CHANGELOG.md | sed 's/^## v//')
c56_fv=$(head -1 VERSION 2>/dev/null | tr -d '\r\n')
c56_section=$(awk '/^## v[0-9]/{n++} n==1{print} n==2{exit}' CHANGELOG.md)
if [ -z "$c56_hv" ] || [ -z "$c56_fv" ]; then
  ko "check 56: VERSION or the newest '## v' heading is unreadable -- VERSION='${c56_fv:-<empty>}' heading='${c56_hv:-<empty>}'"
elif [ "$c56_hv" != "$c56_fv" ]; then
  ko "check 56: newest CHANGELOG section is v$c56_hv, VERSION is $c56_fv"
else
  case "$c56_section" in
    *"Floor reviewed: unchanged"*|*"Floor reviewed: raised to >=v"*) ok "check 56: newest CHANGELOG section (v$c56_hv) is this release's own and states its floor judgement" ;;
    *) ko "check 56: newest CHANGELOG section (v$c56_hv) carries no signed 'Floor reviewed:' line" ;;
  esac
fi

# ---------------------------------------------------------------------------
# Check 57 -- CHANGELOG.md is ordered newest-first (v4.1.2 #6). Two checks
# already REST on that premise without stating it: check 42 arm 2 reads the
# second `## v` heading as "the previous release", check 56 reads the first as
# "this release". A reordering would fail both silently; this makes it one
# loud failure. Empty extraction fails by name (both-absent rule, v4.1.1).
# ---------------------------------------------------------------------------
echo
note "Check 57: CHANGELOG.md heading 1 sorts >= heading 2 (newest-first, the premise checks 42/56 share)"
c57_h1=$(grep -m1 -o '^## v[0-9][0-9.]*' CHANGELOG.md | sed 's/^## v//')
c57_h2=$(grep -m2 -o '^## v[0-9][0-9.]*' CHANGELOG.md | sed -n '2p' | sed 's/^## v//')
if [ -z "$c57_h1" ] || [ -z "$c57_h2" ]; then
  ko "check 57: fewer than two '## v' headings readable -- h1='${c57_h1:-<empty>}' h2='${c57_h2:-<empty>}'"
elif [ "$(printf '%s\n%s\n' "$c57_h2" "$c57_h1" | sort -V | tail -1)" = "$c57_h1" ]; then
  ok "check 57: CHANGELOG.md newest-first (v$c57_h1 >= v$c57_h2)"
else
  ko "check 57: CHANGELOG.md heading 1 is v$c57_h1 but heading 2 is v$c57_h2 -- not newest-first; checks 42 arm 2 and 56 read the wrong sections"
fi

# ---------------------------------------------------------------------------
# Check 58 -- the sync-template skill's documented verify line count equals
# the code's (v4.1.2 #2). SKILL.md states `LINES = <n>`; verify.py's LINES
# tuple is the single source of truth. The doc was true when written and
# would drift silently when LINES moves. Empty read on either side refuses.
#
# Fix round 1: the awk count's STATED ASSUMPTION is one tuple entry per
# line -- it counts LINES matching `^[[:space:]]*\("` (line-level, not
# occurrence-level), so a comment line, a `LINES: tuple = (` type
# annotation, and a wrapped entry all count correctly (a comment line
# never starts with `("`; a wrapped entry's continuation lines don't
# either; a mistyped header never sets `f` at all, and 0 is caught by the
# empty-read arm below) -- but TWO entries hand-collapsed onto one line
# (`("a", X), ("b", Y),`) undercount by exactly the number of extra
# entries on that line, silently, and could pass a doc figure that is
# itself stale by the same amount. Self-check in the SAME awk pass: count
# `("` OCCURRENCES per line (via gsub on a copy of the line, not $0) and
# flag if any line in the tuple window carries more than one -- the
# approximation is then honest about when it cannot be trusted, rather
# than trusting a shape it was never designed to count.
# ---------------------------------------------------------------------------
echo
note "Check 58: SKILL.md's stated LINES count == len(verify.LINES)"
c58_doc=$(grep -o 'LINES = [0-9][0-9]*' skills/sync-template/SKILL.md | head -1 | sed 's/LINES = //')
c58_stats=$(awk '/^LINES = \(/{f=1;next} f&&/^\)/{exit} f&&/^[[:space:]]*\("/{n++; line=$0; cnt=gsub(/\("/,"&",line); if(cnt>1){multi=1}} END{print (n+0)" "(multi+0)}' server/src/template_sync/verify.py)
# Split "N M" without `set --` -- this script takes no CLI args itself, but
# functions called later in the file with no explicit args would otherwise
# inherit these as their own $1/$2.
c58_code="${c58_stats%% *}"
c58_multi="${c58_stats##* }"
if [ "$c58_multi" = "1" ]; then
  ko "check 58: LINES tuple has more than one entry on a line — the one-per-line count cannot be trusted"
elif [ -z "$c58_doc" ] || [ "${c58_code:-0}" = "0" ]; then
  ko "check 58: cannot read the count -- SKILL.md says '${c58_doc:-<empty>}', verify.py LINES tuple counted '${c58_code:-<empty>}' entries"
elif [ "$c58_doc" = "$c58_code" ]; then
  ok "check 58: SKILL.md LINES = $c58_doc == verify.LINES ($c58_code entries)"
else
  ko "check 58: SKILL.md says LINES = $c58_doc but verify.LINES has $c58_code entries"
fi

# ---------------------------------------------------------------------------
# Check 59 -- the pm-report output style keeps Claude Code's engineering
# instructions (v4.2.0). A custom output style DROPS the built-in software-
# engineering instructions unless its frontmatter says
# `keep-coding-instructions: true` (Claude Code output-styles docs). Losing
# the line is silent at runtime, so it must be loud here. Only the exact bare
# line passes; a missing file, an unclosed frontmatter fence (the extractor
# would otherwise print to EOF), or empty frontmatter all refuse.
# ---------------------------------------------------------------------------
echo
note "Check 59: output style pm-report.md keeps 'keep-coding-instructions: true'"
c59_f=output-styles/pm-report.md
c59_fm=""
c59_rc=1
if [ -f "$c59_f" ]; then
  c59_fm=$(awk 'NR==1&&/^---/{inb=1;next} inb&&/^---/{c=1;exit} inb{print} END{if(!c)exit 3}' "$c59_f")
  c59_rc=$?
fi
c59_nkey=0
if [ -n "$c59_fm" ]; then
  c59_nkey=$(printf '%s\n' "$c59_fm" | grep -c '^keep-coding-instructions:')
fi
if [ ! -f "$c59_f" ]; then
  ko "check 59: $c59_f missing"
elif [ "$c59_rc" -ne 0 ]; then
  ko "check 59: $c59_f frontmatter fence is never closed with a second '---' -- cannot read it"
elif [ -z "$c59_fm" ]; then
  ko "check 59: $c59_f has no frontmatter"
elif [ "$c59_nkey" -ne 1 ]; then
  ko "check 59: $c59_f frontmatter has $c59_nkey 'keep-coding-instructions:' lines, expected exactly 1 -- a duplicate key's effective value is ambiguous"
elif printf '%s\n' "$c59_fm" | grep -qx 'keep-coding-instructions: true'; then
  ok "check 59: $c59_f keeps keep-coding-instructions: true (exactly one key)"
else
  ko "check 59: $c59_f frontmatter lacks the exact line 'keep-coding-instructions: true' -- the style would drop Claude Code's engineering instructions"
fi

# ---------------------------------------------------------------------------
# Check 60 -- the reference default output style is one this repo ships
# (v4.2.0). Claude Code falls back silently when `outputStyle` names a style
# it cannot find, so a rename or typo would switch the default off unnoticed.
# The file must exist, its frontmatter fence must close (the extractor would
# otherwise print to EOF), AND its frontmatter `name:` must equal the setting.
# ---------------------------------------------------------------------------
echo
note "Check 60: user-level-reference/settings.json outputStyle names a shipped style, as cct:<name>"
c60_sel=$(grep -o '"outputStyle": *"[^"]*"' user-level-reference/settings.json | head -1 | sed 's/^"outputStyle": *"//; s/"$//')
# v5.0: the style ships in the cct plugin, and a plugin style loads only under the plugin
# prefix (probed 2026-10-13), so the setting is cct:<name> and <name> is the file's name:.
c60_name=""
case "$c60_sel" in cct:?*) c60_name=${c60_sel#cct:} ;; esac
c60_f="output-styles/$c60_name.md"
c60_fm=""
c60_rc=1
if [ -n "$c60_name" ] && [ -f "$c60_f" ]; then
  c60_fm=$(awk 'NR==1&&/^---/{inb=1;next} inb&&/^---/{c=1;exit} inb{print} END{if(!c)exit 3}' "$c60_f")
  c60_rc=$?
fi
if [ -z "$c60_name" ]; then
  ko "check 60: user-level-reference/settings.json sets no outputStyle of the form cct:<name> (found '$c60_sel'; a bare plugin style name does not load)"
elif [ ! -f "$c60_f" ]; then
  ko "check 60: outputStyle is '$c60_name' but $c60_f does not exist"
elif [ "$c60_rc" -ne 0 ]; then
  ko "check 60: $c60_f frontmatter fence is never closed with a second '---' -- cannot read its name:"
elif printf '%s\n' "$c60_fm" | grep -Fqx "name: $c60_name"; then
  ok "check 60: outputStyle '$c60_name' -> $c60_f (name: matches)"
else
  ko "check 60: $c60_f exists but its frontmatter 'name:' is not '$c60_name'"
fi

# Check 61 -- retired in v4.5.0 with the backlog-board skill (rule 9 became generic).

# ---------------------------------------------------------------------------
# Check 62 -- the reference UserPromptSubmit time hook is the exact inline
# command the v4.2.0 spec names. Inline on purpose: no script file means no
# stale-path noise (the context-mode incident, 2026-09-26) and nothing for
# check 21's mirror walk to orphan. `LC_ALL=C` keeps `%a` English on a
# non-English machine, so the line's shape never depends on the locale.
# SCOPED, not whole-file: an earlier cut grepped '"UserPromptSubmit"' and the
# command literal independently over the whole file, so the exact command
# sitting under an unrelated hook (e.g. PreToolUse) while UserPromptSubmit
# held something else read as a false PASS -- reproduced and fixed here
# (v4.2.0, Task 5 fix round 1). The command must now be found INSIDE the
# UserPromptSubmit array itself. Extraction assumes this file's own
# formatting: a hooks.* array closes with EITHER a bare `]` (the array is
# the LAST key under `hooks`) OR `],` (a trailing comma -- every array that
# is NOT the last key), at the SAME indentation as its own key line. A first
# cut of this fix recognised only the bare `]`, which happened to work only
# because UserPromptSubmit is the last key in the reference file today -- an
# array that closes with `],` (PreToolUse, PostToolUse) was never matched,
# so the extract silently overran past its own terminator into the NEXT
# sibling array and stopped at ITS closing bracket instead; if
# UserPromptSubmit held the wrong command and a later sibling held the exact
# one, that read as a false PASS (fixture 5, Task 5 fix round 2 -- reproduced
# on a scratch file before this fix landed). Both terminator shapes are now
# accepted. A still-earlier cut of this fix only checked for an EMPTY
# extract, which can never happen once the key line itself matches (awk
# always prints at least that one line) -- that failure mode was a reformat
# that removes the terminator entirely, which made awk read to end-of-file;
# the awk program sets `done` only when it finds a real terminator (either
# shape) and exits non-zero from END otherwise, so a missing terminator
# still fails on the awk exit code (fix round 1b). An overrun into a
# sibling array is closed by a SEPARATE guard, not by recognising `],` alone:
# a misindented `UserPromptSubmit` terminator (neither `]` nor `],` at its
# own indentation) can still be followed by a sibling key line that DOES sit
# at that same indentation -- fixture 6 (Task 5 fix round 2, second pass)
# reproduced exactly this and got a false PASS from the `],`-only fix, since
# nothing stopped the walk before it reached the sibling's own closing
# bracket. The awk program now also exits 3 the moment it sees ANY line,
# before a terminator is found, whose first `length(indent)+1` characters
# are `indent` followed by a double quote -- a new key at UserPromptSubmit's
# own nesting level, which can only mean UserPromptSubmit's own terminator
# was already missed (nothing at a deeper nesting level starts a line that
# way, since every value line here is indented further than its key).
# ---------------------------------------------------------------------------
echo
note "Check 62: user-level-reference/settings.json's UserPromptSubmit block has exactly one command, equal to the exact time command"
c62_want="LC_ALL=C date '+Current local time: %H:%M (%Y-%m-%d %a)'"
if ! grep -q '"UserPromptSubmit"' user-level-reference/settings.json; then
  ko "check 62: user-level-reference/settings.json has no UserPromptSubmit hook"
else
  c62_block=$(awk '
    /"UserPromptSubmit"/ {
      match($0, /^[ \t]*/); indent = substr($0, RSTART, RLENGTH)
      inb = 1
      print
      next
    }
    inb {
      if (index($0, indent "\"") == 1) { exit 3 }
      print
      if ($0 == indent "]" || $0 == indent "],") { done = 1; exit }
    }
    END { if (!done) exit 3 }
  ' user-level-reference/settings.json)
  c62_rc=$?
  if [ "$c62_rc" -ne 0 ] || [ -z "$c62_block" ]; then
    ko "check 62: found a UserPromptSubmit key but its array has no closing ']' or '],' at the key's own indentation before either a sibling key or end of file -- cannot determine what command it runs"
  else
    c62_ncmd=$(printf '%s\n' "$c62_block" | grep -c '"command":')
    if [ "$c62_ncmd" -ne 1 ]; then
      ko "check 62: expected exactly one \"command\": line in the UserPromptSubmit block, found $c62_ncmd"
    elif printf '%s\n' "$c62_block" | grep -qF "\"command\": \"$c62_want\""; then
      ok "check 62: UserPromptSubmit runs exactly one command, equal to: $c62_want"
    else
      ko "check 62: the UserPromptSubmit block's command is not exactly: $c62_want"
    fi
  fi
fi

# ---------------------------------------------------------------------------
# Check 63 -- the four opt-in PROJECT_CONTEXT.md keys (the three v4.3.0 ones plus
# v4.3.1's `**Test timeout**`) ship only as commented,
# unset examples (v4.3.0 spec "Checks and tests"; final review I-4/I-5, ruling
# S-27). `**Test paths**` makes pre-commit-test skip **Test** for a commit that
# touches none of its paths, `**Gate extra**` splits the Gate line, and
# `**Subagent default model**` sets the model-floor default. A LIVE line in a
# template would switch that behaviour on in every consumer at bootstrap -- and
# because the readers take the FIRST matching line, a live prose bullet also
# shadows the consumer's own later setting. The readers (pre-commit-test.sh,
# run-gate.sh rg_field, lib/agent-model.sh) match a LINE anchored at GC_KEY_PRE and
# know nothing of HTML comments (ruling S-35), so the check asks the readers'
# own question: c63_scan fails on any line matching
# `${GC_KEY_PRE}\*\*<key>\*\*:` -- a line inside a multi-line <!-- ... --> block
# is live to the hooks, while a one-line `<!-- - **Key**: ... -->` example is
# safe only because `<!--` breaks the anchor. Each key must also be documented
# (occur at all). Shared by the real scan and the 63c controls, which plant
# lines in scratch copies -- never in a real template.
# ---------------------------------------------------------------------------
note "Check 63: **Test paths**, **Gate extra**, **Subagent default model**, **Test timeout** appear in every variant's PROJECT_CONTEXT.md on no line the hooks' key pattern matches (documented in a one-line comment, never set)"
C63_KEYS='Test paths|Gate extra( Command)?|Subagent default model|Test timeout'
# GC_BOM / GC_KEY_PRE: the same text as hooks/lib/git-cmd.sh, run-gate.sh and
# lib/agent-model.sh (the definition census, check 21c-2, pins the three copies together).
GC_BOM=$(printf '\357\273\277')
GC_KEY_PRE="^(${GC_BOM})?[-*[:space:]]*"

# c63_scan <file> -- prints "file:line: text" for each line the readers' own
# pattern matches for one of the three keys.
c63_scan() {
  grep -nE "${GC_KEY_PRE}\*\*(${C63_KEYS})\*\*:" "$1" 2>/dev/null | sed "s|^|$1:|"
}

c63_bad=""
for v in $VARIANTS; do
  c63_f="templates/$v/PROJECT_CONTEXT.md"
  if [ ! -f "$c63_f" ]; then c63_bad="$c63_bad $c63_f(missing)"; continue; fi
  c63_hit=$(c63_scan "$c63_f")
  [ -n "$c63_hit" ] && c63_bad="$c63_bad [live: $(printf '%s' "$c63_hit" | tr '\n' ';')]"
  for c63_k in "Test paths" "Gate extra" "Subagent default model" "Test timeout"; do
    grep -qF "**$c63_k**" "$c63_f" || c63_bad="$c63_bad $c63_f(no commented example of $c63_k)"
  done
done
if [ -z "$c63_bad" ]; then
  ok "check 63: no line of any variant's PROJECT_CONTEXT.md matches the hooks' key pattern for the four keys; each is documented in a one-line comment"
else
  ko "check 63: a key is set live or undocumented (a live line switches the behaviour on in every consumer):$c63_bad"
fi

# 63c controls: scratch copies of a real template. RED side -- a line the
# readers' pattern matches, for each key, plain or inside a multi-line comment
# (ruling S-35: the readers ignore comments) or an unclosed one, must be flagged;
# GREEN side -- single-line `<!-- - **Key**: ... -->` examples (`<!--` breaks the
# anchor, so no reader sees them) and the untouched real template must not be.
C63C_TMP=$(mktemp -d 2>/dev/null || mktemp -d -t c63c)
c63c_real="templates/general/PROJECT_CONTEXT.md"
c63c_fail=""
for c63c_case in \
  "live-test-paths|- **Test paths**: src/" \
  "live-gate-extra|- **Gate extra**: bash scripts/lint.sh" \
  "live-gate-extra-command|- **Gate extra Command**: x" \
  "live-model|- **Subagent default model**: haiku" \
  "live-test-timeout|- **Test timeout**: 600"; do
  c63c_name=${c63c_case%%|*}; c63c_line=${c63c_case#*|}
  cp "$c63c_real" "$C63C_TMP/$c63c_name.md"
  printf '%s\n' "$c63c_line" >> "$C63C_TMP/$c63c_name.md"
  [ -n "$(c63_scan "$C63C_TMP/$c63c_name.md")" ] || c63c_fail="$c63c_fail $c63c_name(not flagged)"
done
cp "$c63c_real" "$C63C_TMP/unclosed.md"
printf '%s\n' '<!-- never closed' '- **Gate extra**: x' >> "$C63C_TMP/unclosed.md"
[ -n "$(c63_scan "$C63C_TMP/unclosed.md")" ] || c63c_fail="$c63c_fail unclosed(not flagged)"
for c63c_key in "Test paths|src/" "Gate extra|x" "Subagent default model|haiku" "Test timeout|600"; do
  c63c_kn=${c63c_key%%|*}; c63c_kv=${c63c_key#*|}
  cp "$c63c_real" "$C63C_TMP/multiline.md"
  printf '%s\n' '<!--' "- **$c63c_kn**: $c63c_kv" '-->' >> "$C63C_TMP/multiline.md"
  [ -n "$(c63_scan "$C63C_TMP/multiline.md")" ] || c63c_fail="$c63c_fail multiline-comment-$c63c_kn(not flagged)"
done
printf '%s\n' '<!-- - **Test paths**: src/ -->' '<!-- - **Gate extra**: x -->' '<!-- - **Subagent default model**: haiku -->' '<!-- - **Test timeout**: 600 -->' '<!-- note --> - **Test paths**: src/' > "$C63C_TMP/oneline.md"
[ -z "$(c63_scan "$C63C_TMP/oneline.md")" ] || c63c_fail="$c63c_fail oneline-comment(falsely flagged)"
[ -z "$(c63_scan "$c63c_real")" ] || c63c_fail="$c63c_fail real-template(falsely flagged)"
rm -rf "$C63C_TMP"
if [ -z "$c63c_fail" ]; then
  ok "check 63c: control -- planted key lines (plain, inside a multi-line comment, unclosed comment) are flagged; one-line commented examples and real templates are not"
else
  ko "check 63c: control failed:$c63c_fail -- check 63 is vacuous or over-strict"
fi

# ---------------------------------------------------------------------------
# Check 64 -- every registration of hooks/pre-commit-test.sh carries
# "timeout": PCT_TIMEOUT_MAX + 60 (v4.3.1 G1, R-4). The hook stops its own run
# at its budget (at most PCT_TIMEOUT_MAX s); the harness kills a hook at the
# registration's timeout (600 s when absent) and treats that as a NON-blocking
# error -- the commit proceeds. So the registration must sit above the largest
# budget. The value is read from the hook, never typed twice. Two-sided: the
# control strips the field from a scratch copy and expects a finding.
# ---------------------------------------------------------------------------
note "Check 64: every pre-commit-test.sh registration carries \"timeout\": PCT_TIMEOUT_MAX + 60"
c64_max=$(sed -n 's/^PCT_TIMEOUT_MAX=\([0-9][0-9]*\)$/\1/p' hooks/pre-commit-test.sh | head -1)
c64_scan() { # <settings.json> <want> -> prints "<file>: <regs> registration(s), <ok> with the timeout" when they differ or none exist
  c64_regs=$(grep -c 'hooks/pre-commit-test\.sh' "$1" 2>/dev/null)
  c64_ok=$(grep -A1 'hooks/pre-commit-test\.sh' "$1" 2>/dev/null | grep -cE "^[[:space:]]*\"timeout\": $2[[:space:]]*,?\$")
  if [ "${c64_regs:-0}" -eq 0 ] || [ "${c64_ok:-0}" -ne "${c64_regs:-0}" ]; then
    printf '%s: %s registration(s), %s with "timeout": %s\n' "$1" "${c64_regs:-0}" "${c64_ok:-0}" "$2"
  fi
}
if [ -z "$c64_max" ]; then
  ko "check 64: cannot read PCT_TIMEOUT_MAX from hooks/pre-commit-test.sh -- re-point this check before trusting it"
else
  # v5.0: the templates register no pre-commit-test.sh (projects get it from the plugin),
  # so the scan reads the plugin's hooks/hooks.json (one line per registration) and the
  # repo-root .claude/settings.json (self-hosting, the v4 form); the controls mutate each.
  c64_want=$((c64_max + 60))
  # v6.0: pre-commit-test runs inside the two dispatcher registrations (hooks/dispatch.sh bash / powershell), so
  # THOSE lines carry the timeout; a registration of its own (run-hook.sh) would need it too. Check 71 pins that
  # the dispatcher is registered exactly twice, with the exact closed preamble.
  C64_PAT='(run-hook\.sh|\$f)\\" pre-commit-test"|hooks/dispatch\.sh'
  c64_json() { # <hooks.json> <want> -> prints a finding when a pre-commit-test registration lacks the timeout, or none exists
    c64_regs=$(grep -cE "$C64_PAT" "$1" 2>/dev/null)
    c64_ok=$(grep -E "$C64_PAT" "$1" 2>/dev/null | grep -cE "\"timeout\": $2[[:space:]]*}")
    if [ "${c64_regs:-0}" -eq 0 ] || [ "${c64_ok:-0}" -ne "${c64_regs:-0}" ]; then
      printf '%s: %s registration(s), %s with "timeout": %s\n' "$1" "${c64_regs:-0}" "${c64_ok:-0}" "$2"
    fi
  }
  c64_bad=""
  c64_hit=$(c64_json hooks/hooks.json "$c64_want"); [ -n "$c64_hit" ] && c64_bad="$c64_bad [$c64_hit]"
  c64_hit=$(c64_scan .claude/settings.json "$c64_want"); [ -n "$c64_hit" ] && c64_bad="$c64_bad [$c64_hit]"
  C64_TMP=$(mktemp -d 2>/dev/null || mktemp -d -t c64)
  grep -v '"timeout": ' .claude/settings.json > "$C64_TMP/nofield.json"
  sed 's/, "timeout": [0-9]*//' hooks/hooks.json > "$C64_TMP/nofield-hooks.json"
  c64_ctrl=$(c64_scan "$C64_TMP/nofield.json" "$c64_want")
  c64_ctrl2=$(c64_scan .claude/settings.json "$((c64_want - 1))")
  c64_ctrl3=$(c64_json "$C64_TMP/nofield-hooks.json" "$c64_want")
  c64_ctrl4=$(c64_json hooks/hooks.json "$((c64_want - 1))")
  # (c) a dispatcher registration at the harness's default-ish 600 s (the control must change a dispatcher line AND be flagged)
  sed '/hooks\/dispatch\.sh/ s/"timeout": [0-9]*/"timeout": 600/' hooks/hooks.json > "$C64_TMP/short-hooks.json"
  c64_ctrl5=""; cmp -s hooks/hooks.json "$C64_TMP/short-hooks.json" || c64_ctrl5=$(c64_json "$C64_TMP/short-hooks.json" "$c64_want")
  rm -rf "$C64_TMP"
  if [ -z "$c64_ctrl" ] || [ -z "$c64_ctrl2" ] || [ -z "$c64_ctrl3" ] || [ -z "$c64_ctrl4" ] || [ -z "$c64_ctrl5" ]; then
    ko "check 64: CONTROL FAILED -- a copy without the field or a wrong value was not flagged; the check is vacuous"
  elif [ -n "$c64_bad" ]; then
    ko "check 64: a pre-commit-test.sh registration lacks \"timeout\": $c64_want -- the harness would kill the hook at its default (600 s) and let the commit through:$c64_bad"
  else
    ok "check 64: hooks/hooks.json (both dispatcher registrations) and .claude/settings.json register pre-commit-test.sh with \"timeout\": $c64_want (PCT_TIMEOUT_MAX $c64_max + 60); controls fire"
  fi
fi
# ---------------------------------------------------------------------------
# Check 65 -- Jev is opt-in per clone and ships no registration (v4.4.0, spec
# D1 "zero footprint when off"). (a) No shipped settings file registers the
# router -- only the v4 `/jev on` wrote it, into one checkout's settings.local.json
# (v5 `/cct-jev:jev on` writes only <git common dir>/jev/config.json).
# (b) /cct-jev:jev can never be model-invoked (the model must not switch egress on).
# (c) The registration jev_ctl.py writes is the spec's literal and contains
# the marker agent-model.sh's am_jev_routing greps for: if those two drift
# apart, model-floor never steps aside for a live router (the floor refuses
# what the router would route) or steps aside for a dead one (neither answers).
# ---------------------------------------------------------------------------
note "Check 65: no shipped settings registers the Jev router; /cct-jev:jev is user-invoked only; the registration and the step-aside marker agree"
C65_SPEC_REG='f="$HOME/.claude/skills/jev/jev_route.py"; [ -f "$f" ] && python3 "$f"; exit 0'
c65_scan_settings() { # <settings file> -> prints the file when it registers the router
  grep -lF 'jev_route.py' "$1" 2>/dev/null
}
c65_bad=""
for c65_f in templates/*/.claude/settings.json .claude/settings.json user-level-reference/settings.json; do
  [ -n "$(c65_scan_settings "$c65_f")" ] && c65_bad="$c65_bad $c65_f(registers jev_route.py)"
done
c65_skill=plugins/cct-jev/skills/jev/SKILL.md   # v7.0.0: Jev lives in the optional cct-jev plugin
grep -qx 'disable-model-invocation: true' "$c65_skill" 2>/dev/null || c65_bad="$c65_bad $c65_skill(no 'disable-model-invocation: true' line)"
c65_marker=$(sed -n "s/^AM_JEV_MARKER='\(.*\)'\$/\1/p" hooks/lib/agent-model.sh | head -1)
c65_reg=$(sed -n "s/^REG_COMMAND = '\(.*\)'\$/\1/p" plugins/cct-jev/skills/jev/jev_ctl.py | head -1)
[ -n "$c65_marker" ] || c65_bad="$c65_bad agent-model.sh(no AM_JEV_MARKER line)"
[ "$c65_reg" = "$C65_SPEC_REG" ] || c65_bad="$c65_bad jev_ctl.py(REG_COMMAND is not the spec literal: '${c65_reg:-<none>}')"
case "$c65_reg" in *"$c65_marker"*) ;; *) c65_bad="$c65_bad REG_COMMAND does not contain AM_JEV_MARKER '$c65_marker'" ;; esac
# U-1: the orchestrator is told to omit `model` while on. Since the cheap-first
# ladder (v7.0.0) the exception lives in plugins/cct-jev/skills/jev/SKILL.md ONLY; the user-level
# rule no longer carries it. The session-start notice must still exist, or Jev
# routes nothing.
c65_has_exception() { grep -qF 'unless Jev routing is on in this repo' "$1" 2>/dev/null; }
c65_has_exception user-level-reference/CLAUDE.md && c65_bad="$c65_bad user-level-reference/CLAUDE.md(still carries the U-1 exception)"
grep -qF 'While Jev routing is on in this repo, do NOT pass `model`' "$c65_skill" 2>/dev/null || c65_bad="$c65_bad $c65_skill(lost the omit-model-while-on rule)"
grep -q 'omit model on Agent spawns' plugins/cct-jev/hooks/jev-notice.sh 2>/dev/null || c65_bad="$c65_bad plugins/cct-jev/hooks/jev-notice.sh(no session notice telling the orchestrator to omit model)"
# v7.0.0: nothing of Jev is left in the cct root (the skill, its Python, the two hooks), and cct's registrations name none of it
for c65_gone in skills/jev hooks/jev-route.sh hooks/jev-notice.sh; do
  [ -e "$c65_gone" ] && c65_bad="$c65_bad $c65_gone(still in the cct root: Jev moved to plugins/cct-jev)"
done
grep -q 'jev-route\|jev-notice' hooks/hooks.json hooks/lib/hook-class.sh 2>/dev/null && c65_bad="$c65_bad cct's hooks.json or hook-class.sh still names a Jev hook"
if [ -z "$c65_bad" ]; then
  ok "check 65: no template, root or user-level settings registers jev_route.py; /cct-jev:jev is disable-model-invocation; REG_COMMAND is the spec literal and contains AM_JEV_MARKER; nothing of Jev is left in the cct root"
else
  ko "check 65:$c65_bad"
fi
# 65c control: a planted registration in a scratch settings copy is flagged,
# and the untouched real template is not.
C65C_TMP=$(mktemp -d 2>/dev/null || mktemp -d -t c65c)
cp templates/general/.claude/settings.json "$C65C_TMP/planted.json"
printf '%s\n' "$C65_SPEC_REG" >> "$C65C_TMP/planted.json"
if [ -n "$(c65_scan_settings "$C65C_TMP/planted.json")" ] && [ -z "$(c65_scan_settings templates/general/.claude/settings.json)" ]; then
  ok "check 65c: control -- a planted router registration is flagged; the real template is not"
else
  ko "check 65c: control failed -- check 65's settings scan is vacuous or over-strict"
fi
printf '%s\n' '- Every Agent spawn names its model -- unless Jev routing is on in this repo, then omit it.' > "$C65C_TMP/planted.md"
if c65_has_exception "$C65C_TMP/planted.md" && ! c65_has_exception user-level-reference/CLAUDE.md; then
  ok "check 65d: control -- a planted U-1 exception sentence is flagged; the real user-level file is clean"
else
  ko "check 65d: control failed -- the U-1 absence probe is vacuous"
fi
rm -rf "$C65C_TMP"

# ---------------------------------------------------------------------------
# Check 69 -- v4.3.2 P2/P3: the native pre-push hook reads the protected set
# through gc_protected_branches (the function hooks/no-push-main.sh uses), never
# through a grep of its own -- two readers of one field is how they drift -- and
# both bootstrappers install it. (Next free number: v4.4 took 65, v4.5 plans
# 66-68.) Control: a copy without the call, a copy with its own grep, and
# setup copies without the install line must each be flagged.
# ---------------------------------------------------------------------------
echo
c69_pred() { # <hook> <setup.sh> <setup.ps1> -> prints each failure; empty when sound
  grep -q 'gc_protected_branches "' "$1" 2>/dev/null || printf ' %s does not call gc_protected_branches;' "$1"
  grep -v '^[[:space:]]*#' "$1" 2>/dev/null | grep -q Protected && printf ' %s reads **Protected branches** itself;' "$1"
  grep -qF 'bash "$TARGET_DIR/hooks/git-pre-push.sh" --install' "$2" 2>/dev/null || printf ' %s does not install the pre-push shim;' "$2"
  grep -qF 'alias.cct-pre-push=!bash hooks/git-pre-push.sh --install' "$3" 2>/dev/null || printf ' %s does not install the pre-push shim;' "$3"
}
c69_tmp=$(mktemp -d)
grep -v 'gc_protected_branches "' hooks/git-pre-push.sh > "$c69_tmp/nocall.sh" 2>/dev/null
{ cat hooks/git-pre-push.sh; printf 'x=$(grep -E "Protected branches" PROJECT_CONTEXT.md)\n'; } > "$c69_tmp/owngrep.sh"
grep -vF 'bash "$TARGET_DIR/hooks/git-pre-push.sh" --install' setup-project.sh > "$c69_tmp/setup.sh" 2>/dev/null
grep -vF 'alias.cct-pre-push=!bash hooks/git-pre-push.sh --install' setup-project.ps1 > "$c69_tmp/setup.ps1" 2>/dev/null
c69_ctl=0
[ -n "$(c69_pred "$c69_tmp/nocall.sh" setup-project.sh setup-project.ps1)" ] || c69_ctl=1
[ -n "$(c69_pred "$c69_tmp/owngrep.sh" setup-project.sh setup-project.ps1)" ] || c69_ctl=1
[ -n "$(c69_pred hooks/git-pre-push.sh "$c69_tmp/setup.sh" setup-project.ps1)" ] || c69_ctl=1
[ -n "$(c69_pred hooks/git-pre-push.sh setup-project.sh "$c69_tmp/setup.ps1")" ] || c69_ctl=1
rm -rf "$c69_tmp"
c69_bad=$(c69_pred hooks/git-pre-push.sh setup-project.sh setup-project.ps1)
if [ "$c69_ctl" -ne 0 ]; then
  ko "check 69: CONTROL FAILED -- a copy without the call, with its own grep, or a setup without the install line was not flagged; the check is vacuous"
elif [ -n "$c69_bad" ]; then
  ko "check 69:$c69_bad"
else
  ok "check 69: hooks/git-pre-push.sh calls gc_protected_branches and names **Protected branches** only in comments, and both setup scripts call the installer; control fires"
fi

# ---------------------------------------------------------------------------
# Check 43 — VERSION line 1 is bare X.Y.Z (v4.0). The server reports it as
# server_version; parse_version at every consumer accepts EXACTLY three dotted
# integers. A `v` or a `-rc1` here makes requires_server_satisfied return False
# for every consumer carrying any floor, at template_load_manifest -- a
# machine-wide load outage from a version-string format choice. The `v` lives
# in the tag and the skill marker only.
# ---------------------------------------------------------------------------
note "Check 43: VERSION line 1 is bare X.Y.Z"
c43_v=$(head -1 VERSION | tr -d '\r\n')
case "$c43_v" in
  [0-9]*.[0-9]*.[0-9]*)
    if printf '%s' "$c43_v" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
      ok "check 43: VERSION line 1 '$c43_v' is bare X.Y.Z"
    else
      ko "check 43: VERSION line 1 '$c43_v' is not bare X.Y.Z -- every consumer's template_load_manifest would refuse"
    fi ;;
  *) ko "check 43: VERSION line 1 '$c43_v' is not bare X.Y.Z -- every consumer's template_load_manifest would refuse" ;;
esac
# Control: a value that must fail the same test.
printf '%s' "v9.9.9" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$' && ko "check 43c CONTROL: 'v9.9.9' passed the shape test -- the test is inert"

# ---------------------------------------------------------------------------
# Check 44 — the package VERSION is byte-identical to the repo-root VERSION
# (v4.0). Two sources, one check: __version__ is read from the package copy so
# non-editable installs work; the root is what tags and templates derive from.
# ---------------------------------------------------------------------------
note "Check 44: server/src/template_sync/VERSION is byte-identical to VERSION"
if [ ! -f server/src/template_sync/VERSION ]; then
  ko "check 44: server/src/template_sync/VERSION missing -- the server would refuse to start"
elif cmp -s VERSION server/src/template_sync/VERSION; then
  ok "check 44: package VERSION == root VERSION"
else
  ko "check 44: package VERSION differs from root VERSION -- server_version would disagree with template_version"
fi

# ---------------------------------------------------------------------------
# Check 45 — MIN_SERVER_FOR_V3 stays a 0.3.x string (v4.0). A bound whose job
# is to catch a good intention, not a typo: see the comment above the constant.
# ---------------------------------------------------------------------------
note "Check 45: MIN_SERVER_FOR_V3 is a 0.3.x string, not the current version"
c45=$(grep -oE '^MIN_SERVER_FOR_V3 = "[^"]+"' server/src/template_sync/v3.py | sed 's/.*"\(.*\)"/\1/')
case "$c45" in
  0.3.[0-9]*) ok "check 45: MIN_SERVER_FOR_V3 = $c45" ;;
  "") ko "check 45: MIN_SERVER_FOR_V3 not found in server/src/template_sync/v3.py" ;;
  *)  ko "check 45: MIN_SERVER_FOR_V3 = '$c45' -- raising it is a contract change that re-floors every consumer on their next finalize; if that is intended, this check is what you change, with a CHANGELOG entry" ;;
esac

# ---------------------------------------------------------------------------
# Check 46 — the Gate line names test-server.sh, and test-server.sh itself
# never turns a missing install into a skip (v4.0). Two-sided:
#   (a) the **Gate** line literally names the third command (RED: remove it);
#   (b) the script's own behavior with the venv ABSENT is an ERROR (exit 2,
#       naming 'server/install.sh'), never a silent/soft skip -- a gate that
#       skips is a gate that passed vacuously.
# v4.0.1 item 11: arm (b) used to prove the no-venv path by MOVING the real
# server/.venv aside for the single invocation and moving it back after. On
# the live checkout, an MCP server process can hold that directory open
# (Windows file locking), so the move failed and every per-commit **Test**
# went red for a reason with nothing to do with the code being committed --
# this script blocked commits to itself. FIX: test-server.sh now honours
# TS_VENV_DIR, an env override for where it looks for the venv (default
# server/.venv, unchanged for every normal invocation). This arm points it at
# a freshly created EMPTY temp directory instead -- no python is found there
# by construction, so the no-venv arm is proven without ever touching the
# real venv, and there is nothing to move back, so nothing to recover if the
# process dies mid-check. The fixture-error branch below (mktemp failing) is
# a tooling problem, not a red result, and is reported as `ko` with a
# distinct FIXTURE ERROR message so it is never mistaken for a real failure.
# ---------------------------------------------------------------------------
note "Check 46: **Gate** names test-server.sh; test-server.sh exits 2 (never skips) with no venv"
c46_gate=$(grep -E "^[-*[:space:]]*\*\*Gate\*\*:" PROJECT_CONTEXT.md 2>/dev/null | head -1)
case "$c46_gate" in
  *test-server.sh*) ok "check 46: **Gate** line names scripts/test-server.sh" ;;
  *) ko "check 46: **Gate** line does not name scripts/test-server.sh -- got: ${c46_gate:-<none>}" ;;
esac

if [ ! -x scripts/test-server.sh ]; then
  ko "check 46: scripts/test-server.sh missing or not executable"
else
  c46_empty=$(mktemp -d 2>/dev/null || mktemp -d -t c46)
  if [ -z "$c46_empty" ] || [ ! -d "$c46_empty" ]; then
    ko "check 46: FIXTURE ERROR -- could not create an empty temp dir for the no-venv arm (not a red result; fix the fixture)"
  else
    c46_out=$(TS_VENV_DIR="$c46_empty" bash scripts/test-server.sh 2>&1)
    c46_rc=$?
    rmdir "$c46_empty" 2>/dev/null
    if [ "$c46_rc" -eq 2 ] && printf '%s' "$c46_out" | grep -q "server/install.sh" && printf '%s' "$c46_out" | grep -qF "$c46_empty" && ! printf '%s' "$c46_out" | grep -qi "skip"; then
      ok "check 46: scripts/test-server.sh exits 2 naming the probed dir and server/install.sh (never 'skip') with no venv"
    else
      ko "check 46: scripts/test-server.sh must exit 2 naming the probed dir and server/install.sh (never 'skip') when the venv is absent -- got rc=$c46_rc, output: $c46_out"
    fi
  fi
fi

# ---------------------------------------------------------------------------
# Check 47 -- skill bodies carry no positional tokens (v4.0.1; tightened
# v4.0.1 fix round 1). The Skill tool substitutes $0-$9 / ${N} / $ARGUMENTS
# textually across the whole body before any shell snippet runs -- textually
# meaning inside a fenced shell snippet too, so a skill invoked with an
# argument has any of these tokens replaced in-place with raw, unescaped
# user text. Inside a fence that is worse than mangling: a shape like
# `grep -r "$ARGUMENTS" .` becomes a shell-injection point, not just a
# broken command (reviewer-planted case, fix round 1 -- the argument-hint
# exemption below used to be unconditional and let this through).
#
# $0-$9 / ${N} have no legitimate use in ANY skill body, prose or fence (a
# shell snippet needing a positional-looking name should use a NAMED
# variable instead), and are banned unconditionally everywhere.
#
# $ARGUMENTS is different: it is the documented substitution point for a
# skill that declares `argument-hint` in its own frontmatter (challenge,
# retro-review, sprint all do). In PROSE that is exactly the intended use,
# so banning it unconditionally would make this check permanently red on
# working, by-design skills. INSIDE a fenced code block it is the
# shell-injection shape above, so it is banned there even when
# argument-hint is declared. A skill that does NOT declare argument-hint has
# no legitimate use for $ARGUMENTS anywhere, fence or prose.
#
# The fence toggle matches an INDENTED fence too (a fence opened under a
# list item, e.g. "   ```sh"), not just one starting at column 0 -- an
# anchor of bare /^```/ never toggles on an indented fence, so content
# inside it reads as prose and a fenced $ARGUMENTS there passes uncaught
# (fix round 2; the shipped sync-template SKILL.md has 4 such fences today).
#
# The scan lives in one function, c47_scan, so 47c can exercise the SAME
# code the real check runs rather than a parallel literal -- the fix-round-1
# finding was that the prior 47c probed a pattern that appeared nowhere in
# check 47 itself, so it stayed green even when check 47's own greps broke.
# 47c now builds a throwaway skills tree and asserts c47_scan flags a bare
# $1, a fenced $ARGUMENTS under a declared argument-hint, and the SAME thing
# inside an INDENTED fence (fix round 2) -- and does NOT flag the same
# $ARGUMENTS used in prose right next to it -- exercising the loop, the
# glob, and every branch of the condition.
# ---------------------------------------------------------------------------
c47_scan() {   # <skills-root-dir> -> "path:line:content" hits, one per line, empty when clean
  c47_dir="$1"
  c47_out=""
  while IFS= read -r c47_f; do
    [ -f "$c47_f" ] || continue
    c47_h=$(grep -HnE '\$[0-9]|\$\{[0-9]\}' "$c47_f" 2>/dev/null)
    [ -n "$c47_h" ] && c47_out="$c47_out
$c47_h"
    if grep -qE '^argument-hint:' "$c47_f" 2>/dev/null; then
      # argument-hint declared: $ARGUMENTS is the documented placeholder in
      # PROSE (allowed); banned only INSIDE a fenced code block (``` ... ```),
      # indented or not (a fence opened under a list item still counts).
      c47_h=$(awk -v fn="$c47_f" '
        /^[[:space:]]*```/ { infence = !infence; next }
        infence && /\$ARGUMENTS/ { print fn ":" NR ":" $0 }
      ' "$c47_f")
    else
      # no argument-hint declared: $ARGUMENTS has no legitimate use anywhere.
      c47_h=$(grep -HnF '$ARGUMENTS' "$c47_f" 2>/dev/null)
    fi
    [ -n "$c47_h" ] && c47_out="$c47_out
$c47_h"
  done <<EOF
$(find "$c47_dir" -type f -name 'SKILL.md' 2>/dev/null)
EOF
  printf '%s\n' "$c47_out" | sed '/^$/d'
}

note "Check 47: skill bodies carry no positional tokens (\$0-\$9/\${N} always; \$ARGUMENTS inside a fence, or anywhere without argument-hint)"
c47_hits=$(c47_scan "skills")
if [ -n "$c47_hits" ]; then
  ko "check 47: positional token(s) in a skill body -- any argument corrupts the shell snippets: $(printf '%s' "$c47_hits" | head -5 | tr '\n' ';')"
else
  ok "check 47: no \$0-\$9/\${N} in any skill body; no \$ARGUMENTS in a fence, or anywhere in a skill without argument-hint"
fi

# 47c control: exercises c47_scan itself, not a parallel probe (fix round 1).
c47_scratch="${TMPDIR:-/tmp}/c47-control-$$"
rm -rf "$c47_scratch"
mkdir -p "$c47_scratch/plain-skill" "$c47_scratch/argword-skill" "$c47_scratch/indented-fence-skill"
printf -- '---\nname: plain-skill\n---\nbody with a stray positional: "$1"\n' > "$c47_scratch/plain-skill/SKILL.md"
printf -- '---\nname: argword-skill\nargument-hint: "[x]"\n---\nProse use is fine: $ARGUMENTS\n\n```sh\necho "$ARGUMENTS"\n```\n' > "$c47_scratch/argword-skill/SKILL.md"
# fix round 2 (F7): an INDENTED fence (opened under a list item) must toggle
# the same as a column-0 one, so $ARGUMENTS inside it is still caught.
printf -- '---\nname: indented-fence-skill\nargument-hint: "[x]"\n---\n1. a step\n   ```sh\n   echo "$ARGUMENTS"\n   ```\n' > "$c47_scratch/indented-fence-skill/SKILL.md"
c47_probe=$(c47_scan "$c47_scratch")
c47_probe_n=$(printf '%s\n' "$c47_probe" | sed '/^$/d' | wc -l | tr -d ' ')
if printf '%s' "$c47_probe" | grep -qF "plain-skill/SKILL.md" \
   && printf '%s' "$c47_probe" | grep -qF "argword-skill/SKILL.md" \
   && printf '%s' "$c47_probe" | grep -qF "indented-fence-skill/SKILL.md" \
   && [ "$c47_probe_n" -eq 3 ]; then
  ok "check 47c: control -- c47_scan flags the planted \$1 (plain-skill), the fenced \$ARGUMENTS under argument-hint (argword-skill), and the INDENTED-fenced \$ARGUMENTS (indented-fence-skill), and nothing else -- $c47_probe_n hit(s), prose \$ARGUMENTS correctly unflagged"
else
  ko "check 47c: control -- c47_scan did not flag exactly the three planted cases (bare \$1; fenced \$ARGUMENTS under argument-hint; indented-fenced \$ARGUMENTS) -- got $c47_probe_n hit(s): $(printf '%s' "$c47_probe" | tr '\n' ';')"
fi
rm -rf "$c47_scratch"

# ---------------------------------------------------------------------------
# Check 48 -- no variant ships CLAUDE.local.md (retired v4.0.1, item 16). The
# file is no longer part of the template; an existing consumer's own copy is
# project-owned (gitignored, never manifest-tracked) and untouched by a sync
# -- this check only guards against the template growing one back.
#
# RECURSIVE (fix round 1): setup-project.sh copies templates/<variant>/**
# recursively, so a reappearance nested below the variant root (e.g.
# general/sub/CLAUDE.local.md) would still ship. A depth-1 glob
# (*/CLAUDE.local.md) misses that; find does not.
#
# TWO-SIDED: 48c plants a CLAUDE.local.md under a scratch base -- one at
# depth 1 and one nested deeper -- and calls the SAME function the real
# check uses, so the control exercises the identical scan rather than a
# separately-written literal grep, and proves depth is not a blind spot.
# ---------------------------------------------------------------------------
note "Check 48: no variant ships CLAUDE.local.md (retired v4.0.1; consumer copies are theirs and untouched)"

# c48_scan <base-dir> -- prints one path per CLAUDE.local.md found anywhere
# under <base-dir>, at any depth.
c48_scan() { find "$1" -type f -name CLAUDE.local.md 2>/dev/null || true; }

c48_hit=$(c48_scan templates)
if [ -z "$c48_hit" ]; then
  ok "check 48: no CLAUDE.local.md anywhere under templates/"
else
  ko "check 48: CLAUDE.local.md reappeared: $(printf '%s' "$c48_hit" | tr '\n' ';')"
fi

# 48c control: plant one at depth 1 AND one nested deeper under a throwaway
# base, and confirm c48_scan finds BOTH -- a depth-1-only scan would find
# just the first and pass this control too, so require count == 2.
C48C_TMP=$(mktemp -d 2>/dev/null || mktemp -d -t c48c)
mkdir -p "$C48C_TMP/x" "$C48C_TMP/general/sub"
: > "$C48C_TMP/x/CLAUDE.local.md"
: > "$C48C_TMP/general/sub/CLAUDE.local.md"
c48c_hit=$(c48_scan "$C48C_TMP")
c48c_n=$(printf '%s\n' "$c48c_hit" | grep -c .)
rm -rf "$C48C_TMP"
if [ "$c48c_n" -eq 2 ]; then
  ok "check 48c: control -- both a depth-1 (x/) and a nested (general/sub/) planted CLAUDE.local.md are detected"
else
  ko "check 48c: control -- expected 2 planted CLAUDE.local.md hits, got $c48c_n: check 48 is vacuous or depth-limited"
fi

# ---------------------------------------------------------------------------
# Check 49 -- PROJECT_CONTEXT.md key strings appear only at line start
# (v4.0.1 item 21). The declared-key readers (hooks/lib/git-cmd.sh,
# hooks/pre-commit-test.sh, v3.py's KEY_LINE_RE) all grep `**Key**:`
# ANCHORED at the start of a (list-marker-stripped) line -- they would
# happily match the same string sitting mid-sentence too, so a decoy like
# templates/general/PROJECT_CONTEXT.md's old line 8 ("...the branch named
# on the `**Protected branches**:` line directly below...") was safe only
# as long as every reader stayed line-anchored.
#
# THE OBVIOUS VERSION OF THIS CHECK IS VACUOUS (measured against the
# unmodified tree, v4.0.1 review): excluding every grep hit whose OWN line
# starts with `**` discards every list-item line wholesale -- which is
# every line capable of carrying a decoy, line 8 included, since line 8
# ITSELF starts with `- **Branch strategy**:`. That version reported zero
# bad lines on the tree containing the defect it exists to catch. The fix
# below strips only the ONE legitimate, line-anchored `**Key**:` token a
# real reader matches (a leading list marker plus the first key, and only
# when it sits at column 0) and then searches what is LEFT on that line for
# a second occurrence -- the actual decoy.
# ---------------------------------------------------------------------------
note "Check 49: PROJECT_CONTEXT.md key strings appear only at line start (line-anchored readers)"
C49_KEYS="Protected branches|Gate|Test|Build|Format|Lint|Gate-checked branches|Post-edit build"

# c49_scan <file> -- prints one "file:line: content" row per mid-line decoy
# found in <file>. Shared by the real scan below and the 49c control so
# both exercise the identical logic.
c49_scan() {
  local c49_f="$1" c49_row c49_loc c49_content c49_rest
  while IFS= read -r c49_row; do
    [ -n "$c49_row" ] || continue
    c49_loc=$(printf '%s' "$c49_row" | cut -d: -f1-2)
    c49_content=$(printf '%s' "$c49_row" | cut -d: -f3-)
    # Strip ONLY the leading, line-anchored "- **Key**:" (list marker +
    # the FIRST key token, if and only if it starts the content) -- a
    # decoy line's own key (e.g. "Branch strategy") is not in $C49_KEYS,
    # so the substitution does not match and c49_rest == c49_content,
    # which still contains the decoy for the grep below to find.
    c49_rest=$(printf '%s' "$c49_content" | sed -E "s/^[-*[:space:]]*\*\*($C49_KEYS)\*\*://")
    if printf '%s' "$c49_rest" | grep -qE "\*\*($C49_KEYS)\*\*:"; then
      printf '%s: %s\n' "$c49_loc" "$c49_content"
    fi
  done < <(grep -nE "\*\*($C49_KEYS)\*\*:" "$c49_f" 2>/dev/null)
}

c49_bad=""
for c49_f in templates/*/PROJECT_CONTEXT.md; do
  [ -f "$c49_f" ] || continue
  c49_hit=$(c49_scan "$c49_f")
  [ -n "$c49_hit" ] && c49_bad="$c49_bad
$c49_hit"
done
c49_bad=$(printf '%s' "$c49_bad" | sed '/^$/d')
if [ -z "$c49_bad" ]; then
  ok "check 49: no mid-line key decoys"
else
  ko "check 49: key string mid-line (a non-anchored reader would match it first): $(printf '%s' "$c49_bad" | tr '\n' ';')"
fi

# 49c control, planted in the SHAPE of the real defect (v4.0.1 review): a
# list item whose OWN key sits at column 0 (the legitimate anchor) AND a
# SECOND, different key token mid-line -- not a bare "text **Gate**: x",
# which the vacuous check above also "catches" and would certify a scan
# that misses the actual defect shape.
C49C_TMP=$(mktemp -d 2>/dev/null || mktemp -d -t c49c)
mkdir -p "$C49C_TMP/templates/controlvariant"
cat > "$C49C_TMP/templates/controlvariant/PROJECT_CONTEXT.md" <<'C49C_EOF'
- **Gate**: bash gate.sh (see the `**Test**:` field below for the fast path)
- **Test**: none
C49C_EOF
c49c_hit=$(c49_scan "$C49C_TMP/templates/controlvariant/PROJECT_CONTEXT.md")
rm -rf "$C49C_TMP"
if [ -n "$c49c_hit" ]; then
  ok "check 49c: control -- a planted mid-line decoy (Gate line naming Test) is caught"
else
  ko "check 49c: control -- planted mid-line decoy NOT caught: check 49 is vacuous"
fi

# ---------------------------------------------------------------------------
# Check 50 -- item 23. Every mcp__<alias>__<tool> token named EXPLICITLY in
# an agent's `tools:` line, OR in templates/*/.claude/settings.json /
# user-level-reference/settings.json (permissions allow/deny and hook
# matchers -- fix round 1, F1), must name a tool that alias's OWN MCP
# server actually exports today. A tool renamed or removed in
# mcp-dev-servers silently turns the allowlist entry into a dead token
# (measured: 87 of 87 dotnet-tools calls once failed this way), and a
# settings.json entry is the ENFORCEMENT layer -- a stale name there
# silently DENIES a tool or disarms a gate hook's matcher, which is at
# least as real a defect as a dead allowlist entry. A wildcard grant
# (`mcp__<alias>__*`) has no name to go stale, so it is not a token.
#
# Two independent censuses, via scripts/lib/list-mcp-tools.py (system
# `python`, never server/.venv): a STATIC scan of the source tree, and an
# IMPORT census (`asyncio.run(mcp.list_tools())`) run in mcp-dev-servers'
# own venv -- possible only for a REGISTERED alias. Disagreement between
# them, or an allowlisted tool absent from the static census, is the red.
#
# Source tree: MCP_DEV_SERVERS_DIR (env), else derived from any REGISTERED
# mcp-dev-servers-family alias's venv path in ~/.claude.json
# (mcpServers.<alias>.command ending in .venv/Scripts/<exe> or
# .venv/bin/<exe> -> repo root is everything before the .venv segment) --
# never a hardcoded path: this is a public template repo, and
# setup-project.sh's own --mcp-dev-servers-path already takes the same
# value from its caller. If neither yields an existing directory, the
# WHOLE check is one SKIP line naming the variable -- never a silent green
# (constraint 9).
# ---------------------------------------------------------------------------
note "Check 50: agent-allowlisted mcp__<alias>__<tool> tokens exist in the installed MCP servers (item 23)"

C50_LIB="${MCP_TOOLS_LIB:-scripts/lib/list-mcp-tools.py}"
C50_FAMILY="git-tools github-tools dotnet-tools ollama-tools rust-tools python-tools"
C50_REGISTRATION="${MCP_TOOLS_REGISTRATION:-$HOME/.claude.json}"

# Fix round 2, R23(a): a deny entry naming no tool in its alias's static
# census FAILS OPEN if left unverified -- a rename upstream (e.g.
# `git_push` -> `git_push_ref`) makes a deliberately-blocked destructive
# tool silently reachable again in every variant while check 50 stayed
# green under fix round 1's report-only treatment. A deny-absent name is
# now `ko`, exactly like a grant-absent name, UNLESS it is listed here as
# a deliberately forward-looking deny for a name that does not exist yet.
# Deliberately forward-looking denies for names that do not exist yet --
# none. (Fix round 2 found `git_merge` and `git_push_tags` absent from
# git_mcp.py's static census in git-tools' deny list; ruling R25 (fix
# round 3) confirmed both STALE, not forward-looking, and removed them
# from the deny list in templates/*/.claude/settings.json (x6) and
# user-level-reference/settings.json instead of listing them here --
# listing a stale name would misuse this exception to silence a real
# finding rather than fix it. See the report for the resolution.)
C50_SPECULATIVE_DENY=()

# c50_decide <json> <csv-tokens> -- prints 8 lines: status(ko|skip|ok),
# module, comma-missing, comma-disagreement, skip_reason, static_n,
# imported_n(-1 if null), comma-static-names. Single source of the
# comparison logic, shared by the real check below and the 50c control, so
# both exercise the SAME decision, not two independently-written greps
# (the 47c/48c lesson).
c50_decide() {
  # tr -d '\r': system `python` on this platform writes CRLF even to a
  # pipe: a stray \r survives into the captured variable and into any
  # comparison that isn't routed through `sed` (which happens to strip it)
  # -- found via check 50d, whose direct string equality failed against a
  # visually-identical value for exactly this reason (fix round 1).
  python - "$1" "$2" <<'C50_DECIDE_PY' | tr -d '\r'
import json, sys
d = json.loads(sys.argv[1])
tokens = [t for t in sys.argv[2].split(",") if t]
static = set(d.get("static") or [])
imported = d.get("imported")
skip_reason = d.get("skip_reason")
missing = sorted(t for t in tokens if t not in static)
disagreement = None
if imported is not None:
    si, ii = static, set(imported)
    if si != ii:
        disagreement = sorted(si.symmetric_difference(ii))
if missing or disagreement:
    status = "ko"
elif skip_reason:
    status = "skip"
else:
    status = "ok"
print(status)
print(d.get("module") or "")
print(",".join(missing))
print(",".join(disagreement) if disagreement else "")
print(skip_reason or "")
print(len(static))
print(len(imported) if imported is not None else -1)
print(",".join(sorted(static)))
C50_DECIDE_PY
}

# c50_deny_check <comma-static-names> <comma-deny-names> -- prints the
# comma-joined subset of deny-names that are absent from static-names AND
# not in C50_SPECULATIVE_DENY (fix round 2, R23(a)). Single source of the
# deny-verification logic, shared by the real check below and the 50c
# deny-rename control, so both exercise the SAME decision.
c50_deny_check() {
  python - "$1" "$2" "$(printf '%s\n' "${C50_SPECULATIVE_DENY[@]:-}" | tr '\n' ',')" <<'C50_DENY_PY' | tr -d '\r'
import sys
static = set(s for s in sys.argv[1].split(",") if s)
deny = [s for s in sys.argv[2].split(",") if s]
speculative = set(s for s in sys.argv[3].split(",") if s)
ko = sorted(d for d in deny if d not in static and d not in speculative)
print(",".join(ko))
C50_DENY_PY
}

# c50_parse_settings <settings.json path>... -- prints one "KIND<TAB>token"
# line per explicit mcp__<alias>__<tool> name found in each file's
# permissions.allow, permissions.deny, or any hooks.*[].matcher (KIND is
# ALLOW, DENY or MATCHER; a wildcard grant like mcp__<alias>__* has no
# name and prints nothing). Single source of the settings.json parsing
# logic, shared by the real check below and the 50d control (fix round 1),
# so both exercise the SAME split, not two independently-written parsers.
c50_parse_settings() {
  python - "$@" <<'C50_SETTINGS_PY' | tr -d '\r'
import json, re, sys
TOKEN_RE = re.compile(r'^mcp__[A-Za-z0-9_-]+__[a-z0-9_]+$')
for path in sys.argv[1:]:
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        continue
    perms = data.get("permissions", {}) or {}
    for t in perms.get("allow", []) or []:
        if TOKEN_RE.match(t):
            print(f"ALLOW\t{t}")
    for t in perms.get("deny", []) or []:
        if TOKEN_RE.match(t):
            print(f"DENY\t{t}")
    for phase in (data.get("hooks", {}) or {}).values():
        for group in phase or []:
            matcher = (group or {}).get("matcher", "") or ""
            for part in matcher.split("|"):
                if TOKEN_RE.match(part):
                    print(f"MATCHER\t{part}")
C50_SETTINGS_PY
}

c50_source_dir="${MCP_DEV_SERVERS_DIR:-}"
if [ -z "$c50_source_dir" ] && [ -f "$C50_REGISTRATION" ]; then
  c50_source_dir=$(python - "$C50_REGISTRATION" "$C50_FAMILY" <<'C50_DERIVE_PY'
import json, sys
reg_path, family = sys.argv[1], sys.argv[2].split()
try:
    data = json.load(open(reg_path, encoding="utf-8"))
except (OSError, ValueError):
    sys.exit(0)
servers = data.get("mcpServers", {})
for alias in family:
    cmd = servers.get(alias, {}).get("command", "")
    norm = cmd.replace("\\", "/")
    for marker in ("/.venv/Scripts/", "/.venv/bin/"):
        idx = norm.find(marker)
        if idx != -1:
            print(norm[:idx])
            sys.exit(0)
C50_DERIVE_PY
    )
  c50_source_dir=$(printf '%s' "$c50_source_dir" | tr -d '\r')
fi

if ! command -v python >/dev/null 2>&1; then
  ok "check 50: SKIP -- no system 'python' on PATH; check 50 did not run (0 assertions)"
elif [ -z "$c50_source_dir" ]; then
  ok "check 50: SKIP -- MCP_DEV_SERVERS_DIR not set and no registered mcp-dev-servers-family alias found in $C50_REGISTRATION; check 50 did not run (0 assertions; set MCP_DEV_SERVERS_DIR to enable it)"
elif [ ! -d "$c50_source_dir" ]; then
  ok "check 50: SKIP -- MCP_DEV_SERVERS_DIR='$c50_source_dir' is not a directory; check 50 did not run (0 assertions)"
else
  # Token sources: agent `tools:` lines, AND
  # templates/*/.claude/settings.json + user-level-reference/settings.json
  # (fix round 1, F1). settings.json is parsed by KEY, not by a blind
  # regex over the file, because ALLOW/MATCHER and DENY name different
  # KINDS of tokens even though both are now ko-eligible: an ALLOW entry
  # or a hook `matcher` naming a nonexistent tool is a dead grant / a
  # disarmed gate (fails CLOSED -- someone notices a denied operation).
  # A DENY entry naming a nonexistent tool denies nothing TODAY, and FAILS
  # OPEN if left unverified: a rename upstream makes a deliberately
  # blocked tool silently reachable again while this check stays green
  # (fix round 2, R23(a) -- measured on git-tools' own deny list, see
  # C50_SPECULATIVE_DENY above and the report). A deny-absent name is
  # therefore `ko`, exactly like a grant-absent name, unless listed in
  # C50_SPECULATIVE_DENY as a deliberate forward-looking entry. (Fix round
  # 1 review, still true in round 2: rewriting templates/*/settings.json
  # content is out of this task's scope -- that tree is read-only here, so
  # a stale deny is reported as a defect for its owner, not silently
  # fixed.) Either array's tool-name class ([a-z0-9_]+, no `*`) already
  # excludes a wildcard grant (`mcp__<alias>__*`) on its own -- nothing to
  # go stale about a name
  # that isn't there.
  c50_agent_tokens=$(grep -h '^tools:' agents/*.md plugins/*/agents/*.md 2>/dev/null \
    | grep -oE 'mcp__[A-Za-z0-9_-]+__[a-z0-9_]+')
  c50_settings_parsed=$(c50_parse_settings templates/*/.claude/settings.json user-level-reference/settings.json)
  c50_settings_grant_tokens=$(printf '%s\n' "$c50_settings_parsed" | awk -F'\t' '$1=="ALLOW"||$1=="MATCHER"{print $2}' | sed '/^$/d' | sort -u)
  c50_settings_deny_tokens=$(printf '%s\n' "$c50_settings_parsed" | awk -F'\t' '$1=="DENY"{print $2}' | sed '/^$/d' | sort -u)
  c50_all_tokens=$(printf '%s\n%s\n' "$c50_agent_tokens" "$c50_settings_grant_tokens" | sed '/^$/d' | sort -u)

  c50_skipped=0
  c50_total=0
  for c50_alias in $C50_FAMILY; do
    c50_total=$((c50_total + 1))
    c50_tokens_csv=$(printf '%s\n' "$c50_all_tokens" | awk -F'__' -v a="$c50_alias" '$2==a {print $3}' | tr '\n' ',')
    c50_json=$(python "$C50_LIB" --source-dir "$c50_source_dir" --registration "$C50_REGISTRATION" --alias "$c50_alias" 2>&1)
    c50_json_rc=$?
    c50_json=$(printf '%s' "$c50_json" | tr -d '\r')
    if [ "$c50_json_rc" -ne 0 ]; then
      ko "check 50: $c50_alias: list-mcp-tools.py failed (rc=$c50_json_rc): $c50_json"
      continue
    fi
    c50_out=$(c50_decide "$c50_json" "$c50_tokens_csv")
    c50_status=$(printf '%s\n' "$c50_out" | sed -n '1p')
    c50_module=$(printf '%s\n' "$c50_out" | sed -n '2p')
    c50_missing=$(printf '%s\n' "$c50_out" | sed -n '3p')
    c50_disagree=$(printf '%s\n' "$c50_out" | sed -n '4p')
    c50_skip_reason=$(printf '%s\n' "$c50_out" | sed -n '5p')
    c50_static_n=$(printf '%s\n' "$c50_out" | sed -n '6p')
    c50_static_csv=$(printf '%s\n' "$c50_out" | sed -n '8p')

    [ -n "$c50_skip_reason" ] && c50_skipped=$((c50_skipped + 1))

    # Deny-side verification (fix round 2, R23(a)): a deny entry naming no
    # tool in this alias's static census FAILS OPEN if left unverified --
    # ko, exactly like a grant-absent name, unless C50_SPECULATIVE_DENY
    # names it as deliberately forward-looking. Computed via the SAME
    # c50_deny_check function the 50c deny-rename control below uses.
    c50_deny_alias_csv=$(printf '%s\n' "$c50_settings_deny_tokens" | awk -F'__' -v a="$c50_alias" '$2==a {print $3}' | sed '/^$/d' | tr '\n' ',')
    c50_deny_ko=""
    [ -n "$c50_deny_alias_csv" ] && c50_deny_ko=$(c50_deny_check "$c50_static_csv" "$c50_deny_alias_csv")

    c50_reason=""
    if [ "$c50_status" = "ko" ]; then
      [ -n "$c50_missing" ] && c50_reason="allowlisted tool(s) absent from $c50_alias's static census: $c50_missing"
      if [ -n "$c50_disagree" ]; then
        [ -n "$c50_reason" ] && c50_reason="$c50_reason; "
        c50_reason="${c50_reason}static and import censuses disagree: $c50_disagree"
      fi
    fi
    if [ -n "$c50_deny_ko" ]; then
      [ -n "$c50_reason" ] && c50_reason="$c50_reason; "
      c50_reason="${c50_reason}deny entries naming no tool in $c50_alias's static census: $c50_deny_ko -- a stale deny FAILS OPEN (the block silently stops applying if upstream renames the target); fix the deny list in templates/*/.claude/settings.json + user-level-reference/settings.json, or add a deliberate forward-looking name to C50_SPECULATIVE_DENY"
    fi

    if [ -n "$c50_reason" ]; then
      ko "check 50: $c50_alias${c50_module:+ ($c50_module)}: $c50_reason"
    else
      case "$c50_status" in
        skip)
          ok "check 50: $c50_alias: import census skipped ($c50_skip_reason); static census only ($c50_static_n tools)"
          ;;
        ok)
          ok "check 50: $c50_alias ($c50_module): static and import censuses agree ($c50_static_n tools)"
          ;;
        *)
          ko "check 50: $c50_alias: c50_decide returned no status (census output unparseable): $c50_json"
          ;;
      esac
    fi
  done
  ok "check 50: $c50_skipped of $c50_total import censuses skipped"

  # Aliases actually referenced by an agent but outside the mcp-dev-servers
  # family -- reported once with their token count, never silently ignored.
  c50_used_aliases=$(printf '%s\n' "$c50_all_tokens" | awk -F'__' '{print $2}' | sort -u)
  for c50_alias in $c50_used_aliases; do
    [ -n "$c50_alias" ] || continue
    case " $C50_FAMILY " in
      *" $c50_alias "*) continue ;;
    esac
    c50_n=$(printf '%s\n' "$c50_all_tokens" | awk -F'__' -v a="$c50_alias" '$2==a' | wc -l | tr -d ' ')
    ok "check 50: not censused: $c50_alias ($c50_n tokens)"
  done

  # 50c control (v4.0.1 review; arm B added fix round 2): a scratch copy
  # of one server module with ONE tool function renamed, run through the
  # SAME static scanner and the SAME comparison the real check above uses
  # -- never a separately-written grep. Registration is a scratch fixture
  # with the alias deliberately absent, so this control never touches the
  # real ~/.claude.json and never needs a real venv.
  note "Check 50c (arm A): control -- a renamed ALLOW-side tool function is flagged"
  c50c_src="$c50_source_dir/src/mcp_dev_servers/github_mcp.py"
  if [ ! -f "$c50c_src" ]; then
    ko "check 50c (arm A): control -- github_mcp.py not found under $c50_source_dir/src/mcp_dev_servers; cannot exercise the control"
  else
    C50C_TMP=$(mktemp -d 2>/dev/null || mktemp -d -t c50c)
    mkdir -p "$C50C_TMP/src/mcp_dev_servers"
    sed 's/\bgh_repo_from_origin\b/gh_repo_from_origin_renamed/' "$c50c_src" > "$C50C_TMP/src/mcp_dev_servers/github_mcp.py"
    printf '{"mcpServers":{}}' > "$C50C_TMP/registration.json"
    c50c_json=$(python "$C50_LIB" --source-dir "$C50C_TMP" --registration "$C50C_TMP/registration.json" --alias github-tools 2>&1)
    c50c_json=$(printf '%s' "$c50c_json" | tr -d '\r')
    c50c_out=$(c50_decide "$c50c_json" "gh_repo_from_origin")
    c50c_status=$(printf '%s\n' "$c50c_out" | sed -n '1p')
    c50c_missing=$(printf '%s\n' "$c50c_out" | sed -n '3p')
    rm -rf "$C50C_TMP"
    if [ "$c50c_status" = "ko" ] && [ "$c50c_missing" = "gh_repo_from_origin" ]; then
      ok "check 50c (arm A): control -- renaming gh_repo_from_origin in a scratch copy of github_mcp.py is flagged: $c50c_missing"
    else
      ko "check 50c (arm A): control -- renamed gh_repo_from_origin NOT flagged (status=$c50c_status, missing=$c50c_missing): check 50 is vacuous"
    fi
  fi

  # 50c arm B (fix round 2, R23(a)): rename one of git-tools' seven real
  # DENY targets (git_push -- a genuine tool, genuinely denied) in a
  # scratch copy of git_mcp.py, and assert c50_deny_check flags it --
  # proves the deny-side ko path is real, not just the grant-side path
  # arm A already covered. Same shared c50_deny_check function the real
  # loop above uses; git-tools is unregistered in this scratch fixture
  # too (empty mcpServers), consistent with the real (unregistered) run.
  note "Check 50c (arm B): control -- a renamed DENY-target tool function is flagged"
  c50c2_src="$c50_source_dir/src/mcp_dev_servers/git_mcp.py"
  if [ ! -f "$c50c2_src" ]; then
    ko "check 50c (arm B): control -- git_mcp.py not found under $c50_source_dir/src/mcp_dev_servers; cannot exercise the control"
  else
    C50C2_TMP=$(mktemp -d 2>/dev/null || mktemp -d -t c50c2)
    mkdir -p "$C50C2_TMP/src/mcp_dev_servers"
    sed 's/\bgit_push\b/git_push_renamed/g' "$c50c2_src" > "$C50C2_TMP/src/mcp_dev_servers/git_mcp.py"
    printf '{"mcpServers":{}}' > "$C50C2_TMP/registration.json"
    c50c2_json=$(python "$C50_LIB" --source-dir "$C50C2_TMP" --registration "$C50C2_TMP/registration.json" --alias git-tools 2>&1)
    c50c2_json=$(printf '%s' "$c50c2_json" | tr -d '\r')
    c50c2_static_csv=$(printf '%s\n' "$c50c2_json" | python -c 'import json,sys; print(",".join(sorted(json.loads(sys.stdin.read()).get("static") or [])))' 2>/dev/null | tr -d '\r')
    c50c2_deny_ko=$(c50_deny_check "$c50c2_static_csv" "git_push")
    rm -rf "$C50C2_TMP"
    if [ "$c50c2_deny_ko" = "git_push" ]; then
      ok "check 50c (arm B): control -- renaming git_push in a scratch copy of git_mcp.py is flagged: $c50c2_deny_ko"
    else
      ko "check 50c (arm B): control -- renamed git_push (a genuine deny target) NOT flagged (deny_ko=$c50c2_deny_ko): the deny-side ko path is vacuous"
    fi
  fi

  # 50d control (fix round 1, F1 review): a scratch settings.json fixture
  # with one name in EACH of allow/deny/a hook matcher, plus one wildcard,
  # run through the SAME c50_parse_settings function the real extraction
  # above uses -- proves the ALLOW/DENY/MATCHER split (and the wildcard
  # exclusion) is real, not merely true of today's tree happening to have
  # only git-tools denies.
  note "Check 50d: control -- settings.json allow/deny/matcher split is real"
  C50D_TMP=$(mktemp 2>/dev/null || mktemp -t c50d)
  cat > "$C50D_TMP" <<'C50D_FIXTURE'
{
  "permissions": {
    "allow": ["mcp__fixture-tools__allowed_one", "mcp__fixture-tools__*"],
    "deny": ["mcp__fixture-tools__denied_one"]
  },
  "hooks": {
    "PreToolUse": [
      {"matcher": "mcp__fixture-tools__matcher_one|Bash", "hooks": []}
    ]
  }
}
C50D_FIXTURE
  c50d_actual=$(c50_parse_settings "$C50D_TMP" | sort)
  rm -f "$C50D_TMP"
  c50d_expected=$(printf 'ALLOW\tmcp__fixture-tools__allowed_one\nDENY\tmcp__fixture-tools__denied_one\nMATCHER\tmcp__fixture-tools__matcher_one' | sort)
  if [ "$c50d_actual" = "$c50d_expected" ]; then
    ok "check 50d: control -- allow/deny/matcher split correctly on a fixture; wildcard (mcp__fixture-tools__*) excluded"
  else
    ko "check 50d: control -- settings.json parser mismatch: expected [$(printf '%s' "$c50d_expected" | tr '\n' ';')] got [$(printf '%s' "$c50d_actual" | tr '\n' ';')]: check 50's settings.json source is unverified"
  fi
fi

# ---------------------------------------------------------------------------
# 51. TEMPLATE CLAUDE.md ENDS WITH THE @ IMPORT; THE TAIL BLOCK IS
#     BYTE-IDENTICAL ACROSS VARIANTS (v4.1, spec sect 2, Task 3).
#
#     The whole point of the tail block is that the harness's import
#     mechanism finds it -- an import line that is not the literal last line,
#     or a tail that drifted between variants, defeats the "always loaded"
#     property section 2 depends on. `tail -n 4 | sha256sum` is the same
#     instrument the plan's report uses (constraint 10: `wc -c`/`sha256sum`,
#     never a locale-dependent length()).
# ---------------------------------------------------------------------------
echo
note "Check 51: every variant CLAUDE.md ends with the @ import; the last four lines are byte-identical across all six"
c51_bad=""
c51_hashes=""
for v in $VARIANTS; do
  f="templates/$v/CLAUDE.md"
  if [ ! -f "$f" ]; then
    c51_bad="$c51_bad $f(missing)"
    continue
  fi
  c51_last=$(tail -n 1 "$f")
  if [ "$c51_last" != "@.claude/project-instructions.md" ]; then
    c51_bad="$c51_bad $f(last-line=[$c51_last])"
  fi
  c51_h=$(tail -n 4 "$f" | sha256sum | cut -d' ' -f1)
  c51_hashes="$c51_hashes $c51_h"
done
c51_uniq=$(printf '%s\n' $c51_hashes | sort -u | wc -l | tr -d ' ')
if [ -z "$c51_bad" ] && [ "$c51_uniq" = "1" ]; then
  ok "check 51: all six variant CLAUDE.md files end with @.claude/project-instructions.md and share one tail-4-lines hash"
else
  ko "check 51: last-line problems:[$c51_bad] tail-hash-uniques=$c51_uniq (want 1)"
fi

# ---------------------------------------------------------------------------
# 52. NO PROJECT-CUSTOM MARKER SURVIVES IN ANY VARIANT CLAUDE.md (v4.1,
#     rulings R-F/R-H, Task 3).
#
#     Scoped deliberately to `templates/*/CLAUDE.md`, NOT `templates/**` --
#     the 47 AGENT_TEAM.md/agent regions are UNCHANGED this release (R-H) and
#     an unscoped grep here would read as an instruction to strip them. This
#     is the coarse, whole-file-text sibling of check 31 arm A's
#     region.sh-classifier version; the two are independent instruments over
#     the same fact.
# ---------------------------------------------------------------------------
echo
note "Check 52: no PROJECT-CUSTOM marker in any variant CLAUDE.md (scope: templates/*/CLAUDE.md only, R-H)"
c52_hits=$(grep -l PROJECT-CUSTOM templates/*/CLAUDE.md 2>/dev/null || true)
if [ -z "$c52_hits" ]; then
  ok "check 52: grep -l PROJECT-CUSTOM templates/*/CLAUDE.md is empty"
else
  ko "check 52: PROJECT-CUSTOM marker survives in:$(printf ' %s' $c52_hits)"
fi

# ---------------------------------------------------------------------------
# 53. EVERY SHIPPED AGENT HAS EXACTLY ONE ONE-LINE `tools:` (v4.1, spec sect
#     4/5, ruling R-E, plan constraint 12).
#
#     An agent with no `tools:` line inherits every tool including MCP and
#     the merge/PR tools the template withholds from coders -- the splice's
#     grant-refusal rule (spec sect 5) is defence-in-depth behind THIS check.
#     No "OR none" arm: R-E's whole point is that the missing-line shape is a
#     FAIL, not a tolerated alternative that would wave a future agent
#     through. Measured today: 41/41 shipped agents already have exactly one
#     one-line `tools:` (D1's original "five coders ship none" premise was an
#     instrument error -- a 20-line sed window that missed line 26/etc.,
#     corrected before this plan). Because every shipped agent already
#     passes, the acceptance arm (appendix C) is exercised on a SCRATCH COPY,
#     never on a shipped file (plan constraint 12): delete the line, add a
#     second, reshape to a YAML list, or add a wildcard, and each must flip
#     the classifier to non-OK, naming the file.
# ---------------------------------------------------------------------------
echo
note "Check 53: every shipped agent has exactly one one-line tools: line (no list form, no wildcard)"

# c53_classify <path> -- prints OK, MISSING, MULTIPLE, WILDCARD or LISTFORM.
# A free function (not inlined) so the acceptance-arm flips below call the
# EXACT SAME logic the census uses -- two copies of this predicate is how a
# check and its own acceptance test would silently drift apart.
c53_classify() {
  f="$1"
  n=$(grep -c '^tools:' "$f")
  if [ "$n" -eq 0 ]; then printf 'MISSING'; return; fi
  if [ "$n" -gt 1 ]; then printf 'MULTIPLE'; return; fi
  lineno=$(grep -n '^tools:' "$f" | head -1 | cut -d: -f1)
  line=$(sed -n "${lineno}p" "$f")
  case "$line" in
    *'*'*) printf 'WILDCARD'; return ;;
  esac
  nextline=$(sed -n "$((lineno + 1))p" "$f")
  if printf '%s\n' "$nextline" | grep -qE '^[[:space:]]*-([[:space:]]|$)'; then
    printf 'LISTFORM'; return
  fi
  printf 'OK'
}

c53_agents=0
c53_one_line=0
c53_bad=""
for f in agents/*.md plugins/*/agents/*.md; do
  [ -f "$f" ] || continue
  c53_agents=$((c53_agents + 1))
  c53_r=$(c53_classify "$f")
  if [ "$c53_r" = "OK" ]; then
    c53_one_line=$((c53_one_line + 1))
  else
    c53_bad="$c53_bad $f($c53_r)"
  fi
done
if [ -z "$c53_bad" ] && [ "$c53_agents" -gt 0 ]; then
  ok "check 53: agents=$c53_agents one_line=$c53_one_line -- every shipped agent has exactly one one-line tools: line"
else
  ko "check 53: agents=$c53_agents one_line=$c53_one_line -- bad:$c53_bad"
fi

# Acceptance arm (appendix C): four flips on a SCRATCH COPY of one shipped
# agent, never on the shipped file itself (constraint 12).
c53_scratch=$(mktemp -d)
cp agents/coder.md "$c53_scratch/coder.md"

sed '/^tools:/d' "$c53_scratch/coder.md" > "$c53_scratch/no-tools.md"
c53_f1=$(c53_classify "$c53_scratch/no-tools.md")
if [ "$c53_f1" != "OK" ]; then
  ok "check 53 (flip 1 -- delete the tools: line): classifier flips to $c53_f1, naming the file"
else
  ko "check 53 (flip 1): deleting the tools: line did NOT flip the classifier -- the acceptance rule fails"
fi

{ cat "$c53_scratch/coder.md"; printf 'tools: Read\n'; } > "$c53_scratch/dup-tools.md"
c53_f2=$(c53_classify "$c53_scratch/dup-tools.md")
if [ "$c53_f2" != "OK" ]; then
  ok "check 53 (flip 2 -- add a second tools: line): classifier flips to $c53_f2, naming the file"
else
  ko "check 53 (flip 2): a second tools: line did NOT flip the classifier -- the acceptance rule fails"
fi

awk '/^tools:/ && !done { print "tools:"; print "  - Read"; done = 1; next } { print }' \
  "$c53_scratch/coder.md" > "$c53_scratch/list-tools.md"
c53_f3=$(c53_classify "$c53_scratch/list-tools.md")
if [ "$c53_f3" != "OK" ]; then
  ok "check 53 (flip 3 -- YAML list form): classifier flips to $c53_f3, naming the file"
else
  ko "check 53 (flip 3): a list-form tools: did NOT flip the classifier -- the acceptance rule fails"
fi

sed 's/^tools:.*/tools: */' "$c53_scratch/coder.md" > "$c53_scratch/wild-tools.md"
c53_f4=$(c53_classify "$c53_scratch/wild-tools.md")
if [ "$c53_f4" != "OK" ]; then
  ok "check 53 (flip 4 -- wildcard): classifier flips to $c53_f4, naming the file"
else
  ko "check 53 (flip 4): a wildcard tools: did NOT flip the classifier -- the acceptance rule fails"
fi
rm -rf "$c53_scratch"

# ---------------------------------------------------------------------------
# 54. THE project-instructions.md SEED IS BYTE-IDENTICAL ACROSS VARIANTS (v4.1,
#     spec sect 3/4, Task 3). v5.0: the agent-grants.json half is retired -- the
#     templates no longer ship that seed (the server's grants mechanism is removed
#     with the template agents, v5.0 spec §2).
# ---------------------------------------------------------------------------
echo
note "Check 54: the project-instructions.md seed is byte-identical across all six variants"
c54_bad=""
c54_pi_hashes=""
for v in $VARIANTS; do
  c54_pi="templates/$v/.claude/project-instructions.md"
  if [ ! -f "$c54_pi" ]; then c54_bad="$c54_bad $c54_pi(missing)"; continue; fi
  c54_pi_hashes="$c54_pi_hashes $(sha256sum "$c54_pi" | cut -d' ' -f1)"
done
c54_pi_uniq=$(printf '%s\n' $c54_pi_hashes | sort -u | wc -l | tr -d ' ')
if [ -z "$c54_bad" ] && [ "$c54_pi_uniq" = "1" ]; then
  ok "check 54: project-instructions.md byte-identical across all six variants"
else
  ko "check 54: bad:[$c54_bad] project-instructions.md uniques=$c54_pi_uniq (want 1)"
fi

# ---------------------------------------------------------------------------
# Check 70 (doctor, repo side; v4.4.0 C2) -- every hook this repo REGISTERS
# names a script that exists and passes `bash -n`, and every exec-form
# registration names a program that can be spawned.
#
# Scope: the six variant .claude/settings.json, the root .claude/settings.json,
# every agents/*.md frontmatter. The settings files are read by hooks/verify-hooks.sh
# --report itself, in a fixture project holding a copy of hooks/ (the reader the user
# runs at every session start is the reader this check exercises). v5.0: the user-level
# reference registers no hook script (only the inline date hook), so its rendered arm
# is retired; control 2 keeps the exec-form program test.
#
# TWO-SIDED: a control deletes one registered hook from a scratch project and
# expects the report to list it and exit 1, and a second names a nonexistent exec
# program and expects MISSING PROGRAM -- otherwise a reader that finds nothing
# would make this check green by construction.
# ---------------------------------------------------------------------------
echo
note "Check 70: every registered hook script exists and passes bash -n; every exec-form program is spawnable"
c70_tmp=$(mktemp -d)
c70_h0="$c70_tmp/home0"; mkdir -p "$c70_h0"
c70_proj="$c70_tmp/proj"; mkdir -p "$c70_proj/.claude"; cp -R hooks "$c70_proj/hooks"
mkdir -p "$c70_proj/plugins"; cp -R plugins/cct-guards "$c70_proj/plugins/cct-guards"   # v7.0.0: the root registration of post-edit-build names plugins/cct-guards/hooks/
c70_bad=""
c70_scanned=0
for c70_f in $(for v in $VARIANTS; do printf 'templates/%s/.claude/settings.json\n' "$v"; done) .claude/settings.json; do
  if [ ! -f "$c70_f" ]; then c70_bad="$c70_bad [$c70_f missing]"; continue; fi
  cp "$c70_f" "$c70_proj/.claude/settings.json"
  c70_out=$(env HOME="$c70_h0" CLAUDE_PROJECT_DIR="$c70_proj" bash hooks/verify-hooks.sh --report </dev/null 2>&1); c70_rc=$?
  c70_scanned=$((c70_scanned + 1))
  if [ "$c70_rc" -ne 0 ] || [ -n "$c70_out" ]; then c70_bad="$c70_bad [$c70_f: rc=$c70_rc $(printf '%s' "$c70_out" | tr '\n' ' ')]"; fi
done
# v5.0: the agent-frontmatter scan is retired -- templates ship no agents, and no
# agents/*.md carries frontmatter hooks: (check 75), so there is nothing left to scan.
if [ -z "$c70_bad" ]; then
  ok "check 70: $c70_scanned settings files: every script exists and passes bash -n"
else
  ko "check 70: $c70_bad"
fi
# control 1: a deleted registered hook is listed, exit 1 (v5.0: on the frozen v4.6.1 template
# settings -- the v5 templates register only the inline guard, which names no hook script)
cp scripts/fixtures/v461-template-settings.json "$c70_proj/.claude/settings.json"
rm -f "$c70_proj/hooks/no-push-main.sh"
c70_out=$(env HOME="$c70_h0" CLAUDE_PROJECT_DIR="$c70_proj" bash hooks/verify-hooks.sh --report </dev/null 2>&1); c70_rc=$?
if [ "$c70_rc" -eq 1 ] && printf '%s\n' "$c70_out" | grep -q 'MISSING: .*hooks/no-push-main\.sh'; then
  ok "check 70 control: verify-hooks.sh --report lists a deleted registered hook and exits 1"
else
  ko "check 70 control: a deleted registered hook was NOT reported (rc=$c70_rc out=[$(printf '%s' "$c70_out" | tr '\n' ' ')]) -- the check is green by construction"
fi
# control 2: a nonexistent exec-form program is reported (D2)
printf '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"%s/nowhere/bash","args":["-c",". \\"$0\\"","%s/hooks/retro-brief.sh"]}]}]}}\n' "$c70_tmp" "$c70_proj" > "$c70_proj/.claude/settings.json"
c70_out=$(env HOME="$c70_h0" CLAUDE_PROJECT_DIR="$c70_proj" bash hooks/verify-hooks.sh --report </dev/null 2>&1); c70_rc=$?
if [ "$c70_rc" -eq 1 ] && printf '%s\n' "$c70_out" | grep -q '^MISSING PROGRAM: .*nowhere/bash'; then
  ok "check 70 control: an exec-form command that cannot be spawned is reported MISSING PROGRAM and exits 1"
else
  ko "check 70 control: a nonexistent exec-form program was NOT reported (rc=$c70_rc out=[$(printf '%s' "$c70_out" | tr '\n' ' ')])"
fi
rm -rf "$c70_tmp"

# ---------------------------------------------------------------------------
# Check 71 (registration polarity, frozen set; v4.4.0 C1+C5, review focus 1-4) --
# every hook registration (six variants, root, agent frontmatter, user-level
# reference) is extracted into event;matcher;script;form and compared with the
# frozen table above. The forms are the polarity table's: F fail-closed (a missing
# script exits 2), W fail-open WARN, O fail-open silent, U unwrapped, and the
# user-level UF/UO/UU. The sync server replaces settings.json wholesale (R-5), so a
# template that DROPS a matcher group silently removes that gate from every
# consumer: the table makes a removal, an addition or a changed form red.
# Also: (2) the F/UF hooks carry the in-hook 127->2 trap and no other registered
# hook (nor any lib) traps EXIT; (3) no allow-capable hook is F/UF; (4) the stop
# gate is U; (5) retired in v5.0 with the user-level registrations it compared;
# (6) the sourced hooks have no top-level return;
# (7) controls: a mutated copy (one F turned W; a dropped group) must go red.
# (v5.0) hooks/hooks.json arm: one (event, matcher, script) row per entry, both command
# shapes anchored, anything else OTHER, compared with the frozen general rows plus the
# plugin-only allowlist; (8) controls: a narrowed matcher, a dropped group and an
# inline extra group on a scratch copy must each go red.
# (v5.0 fix round) run-hook.sh's class table must equal the frozen general forms name for name (1c), and a
# closed-class entry must carry the inline plugin-missing check while the others stay bare (1d, two-sided).
# ---------------------------------------------------------------------------
echo
note "Check 71: registration polarity -- the frozen (event, matcher, script, form) set; trap, allow, stop-gate, matcher-superset and return audits"
c71_bad=""
# v5.0: the v5 templates register only the inline plugin-off guard (no hooks/ script) and
# no agents/*.md carries frontmatter hooks: (check 75), so the `general` rows are read from
# the frozen v4.6.1 template settings (the polarity the plugin's run-hook.sh classes copy,
# and the shape a v4 consumer still carries); the agent-frontmatter comparison and the
# per-variant set comparison are retired (no registrations left; check 11 keeps the
# settings.json byte-identity).
C71_GENERAL="scripts/fixtures/v461-template-settings.json"
c71_cmp() { # <label> <got> <want>
  if [ -z "$2" ]; then c71_bad="$c71_bad [$1: the extraction found NO registration]"
  elif [ "$2" != "$3" ]; then c71_bad="$c71_bad [$1 differs from the frozen table: $(printf '%s\n' "$2" | LC_ALL=C sort > "$c71_tmp/got"; printf '%s\n' "$3" | LC_ALL=C sort > "$c71_tmp/want"; diff "$c71_tmp/want" "$c71_tmp/got" | grep '^[<>]' | tr '\n' ' ')]"; fi
}
# Plugin registrations (v5.0): ONE event;matcher;script row per hooks/hooks.json entry. Both accepted shapes are
# anchored: `bash "${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.sh" <name>` maps to <name>, and the cct-session fallback and cct-jev's
# own marker writer cct-jev-session (optionally with ` end`; check 74 pins the argument) map to their own names. Anything else (an appended `; exit 0`,
# a direct hooks/<name>.sh call, an inline command, a non-command type) maps to OTHER and so never matches the set.
# The plugin-only rows have no frozen-table counterpart.
C71_PJS='const fs=require("fs");const d=JSON.parse(fs.readFileSync(process.argv[process.argv.length-1],"utf8"));const out=[];
const RH=/^bash "\$\{CLAUDE_PLUGIN_ROOT\}\/hooks\/run-hook\.sh" ([a-z-]+)$/, CS=/^bash "\$\{CLAUDE_PLUGIN_ROOT\}\/hooks\/(cct-session|cct-jev-session)\.sh"( end)?$/;
const GP="f=\"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.sh\"; [ -r \"$f\" ] || { echo \"BLOCKED: cct plugin files are missing (the plugin was upgraded or removed while this session ran) -- restart this session.\" >&2; exit 2; }; exec \"${BASH:-bash}\" \"$f\" ";
const DP=GP.replace("run-hook.sh","dispatch.sh");
for(const ev of Object.keys(d.hooks||{}))for(const g of d.hooks[ev])for(const h of g.hooks){const c=h.type==="command"?String(h.command):"";const dm=c.startsWith(DP)&&/^(bash|powershell)$/.test(c.slice(DP.length))?"dispatch:"+c.slice(DP.length):null;const gm=dm||(c.startsWith(GP)&&/^[a-z-]+$/.test(c.slice(GP.length))?c.slice(GP.length):null);const r=gm?null:(RH.exec(c)||CS.exec(c));out.push([ev,g.matcher||"",gm||(r?r[1]:"OTHER"),gm?"G":"B"].join(";"));}
if(out.length)console.log(out.join("\n"))'
c71_px() { node -e "$C71_PJS" "$1"; }
# v6.0: a dispatcher registration (the closed preamble, then `bash` or `powershell` as the table argument -- any other
# spelling is OTHER) maps to `dispatch:<table>`. Both sides are compared PER TOOL: c71_flat <dispatch.sh> splits a
# matcher on `|` and expands a dispatch:<table> row into one row per guard in that table (read by c71_dtab from the
# dispatcher itself, so there is no second copy of the tables); an unknown or empty table yields a row nothing expects.
c71_flat() { awk -F';' -v dt="$(c71_dtab "$1" | tr '\n' '|')" 'BEGIN { n=split(dt, L, "|"); for (i=1; i<=n; i++) { split(L[i], a, " "); if (a[1] != "") T[a[1]]=T[a[1]] " " a[2] } }
  { m=($2 == "") ? 0 : split($2, M, "|"); if (m == 0) { M[1]=""; m=1 }
    if ($3 ~ /^dispatch:/) { t=substr($3, 10); g=split(T[t], G, " "); if (g == 0) { print $1 ";" $2 ";EMPTY-TABLE:" t; next }
      for (j=1; j<=m; j++) for (i=1; i<=g; i++) print $1 ";" M[j] ";" G[i] }
    else for (j=1; j<=m; j++) print $1 ";" M[j] ";" $3 }'; }
c71_rows() { c71_px "$1" | cut -d';' -f1-3 | c71_flat "${2:-hooks/dispatch.sh}" | LC_ALL=C sort; } # <hooks.json> [dispatch.sh]
# v7.0.0: the hooks of every plugin that ships any are audited as ONE set: cct itself plus plugins/*/hooks/. The union is
# what is compared with the frozen table, so moving a hook between plugins changes nothing here, while a hook in neither
# (or in both) goes red.
c71_hjs() { ls hooks/hooks.json plugins/*/hooks/hooks.json 2>/dev/null; }
c71_hcs() { ls hooks/lib/hook-class.sh plugins/*/hooks/lib/hook-class.sh 2>/dev/null; }
c71_urows() { { c71_rows "$1" "${2:-hooks/dispatch.sh}"; for c71_uf in plugins/*/hooks/hooks.json; do [ -f "$c71_uf" ] && c71_rows "$c71_uf"; done; } | LC_ALL=C sort; } # <cct hooks.json> [dispatch.sh]: its rows plus every plugin's
c71_script() { # <name> -> the ONE path holding <name>.sh under hooks/ or plugins/*/hooks/; prints nothing on zero or several
  c71_sn=0; c71_sp=""
  for c71_sf in "hooks/$1.sh" plugins/*/hooks/"$1".sh; do [ -f "$c71_sf" ] && { c71_sp=$c71_sf; c71_sn=$((c71_sn + 1)); }; done
  [ "$c71_sn" -eq 1 ] && printf '%s' "$c71_sp"
  return 0
}
C71_PLUGIN_ONLY='SessionStart;;cct-session
SessionEnd;;cct-session
SessionStart;;cct-jev-session
SessionEnd;;cct-jev-session
SessionStart;;jev-notice
PreToolUse;Agent;jev-route
PreToolUse;mcp__plugin_github-tools_github-tools__github_pr_auto_merge;gate-before-merge
PostToolUse;Agent;agent-result-notes
PostToolUse;mcp__.*__merge_pull_request;backlog-finish
PreToolUse;Bash;backlog-item-check
PreToolUse;PowerShell;backlog-item-check
PreToolUse;mcp__MCP_DOCKER__create_pull_request;backlog-item-check
PreToolUse;mcp__MCP_DOCKER__merge_pull_request;backlog-item-check
PreToolUse;mcp__.*__merge_pull_request;gate-before-merge
PreToolUse;mcp__.*__merge_pull_request;backlog-item-check
PreToolUse;mcp__.*__push_files;no-push-main
PreToolUse;mcp__.*__create_or_update_file;no-push-main
PreToolUse;mcp__.*__delete_file;no-push-main
PreToolUse;mcp__github-tools__github_pr_auto_merge;backlog-item-check
PreToolUse;mcp__plugin_github-tools_github-tools__github_pr_auto_merge;backlog-item-check
SessionStart;;backlog-brief
SessionStart;;order-brief
UserPromptSubmit;;goal-note
UserPromptExpansion;cct:merges;merge-consent
SessionStart;;codex-context'
c71_tmp=$(mktemp -d)
if ! command -v node >/dev/null 2>&1; then
  ko "check 71: node is not available -- the registration extractor cannot run"
elif [ -z "$C71_TABLE" ]; then
  ko "check 71: the frozen table fixture $C71_FIXTURE is missing, unreadable or empty -- fail closed"
else
  # (1) the frozen set
  c71_cmp "$C71_GENERAL" "$(c71_x "$C71_GENERAL" general)" "$(printf '%s\n' "$C71_TABLE" | grep '^general;')"
  c71_cmp ".claude/settings.json" "$(c71_x .claude/settings.json root)" "$(printf '%s\n' "$C71_TABLE" | grep '^root;')"
  # (1b) the plugin's hooks/hooks.json: its (event, matcher, script) set equals the frozen `general` rows
  # (form dropped: polarity lives in hooks/lib/hook-class.sh's class table) plus the plugin-only allowlist.
  # v6.0: compared PER TOOL (matchers split on `|`, a dispatcher registration expanded to one row per table guard).
  c71_want_p=$(printf '%s\n%s\n' "$(printf '%s\n' "$C71_TABLE" | grep '^general;' | awk -F';' '{print $2";"$3";"$4}')" "$C71_PLUGIN_ONLY" | c71_flat hooks/dispatch.sh | LC_ALL=C sort)
  c71_real_p=$(c71_urows hooks/hooks.json)
  c71_cmp "hooks.json of cct + every plugin" "$c71_real_p" "$c71_want_p"
  # (1a) the dispatcher shape is MANDATORY: the per-tool comparison above is blind to HOW a guard is registered, so a
  # PreToolUse registration of its own whose matcher names Bash or PowerShell (any guard, any spelling) is refused --
  # such a guard would run outside the dispatcher (a second process, and it could run twice). agent-budget-warn has
  # no matcher and the Read, Edit and Agent groups name neither tool, so they stay.
  c71_loose() { c71_px "$1" | awk -F';' '$1=="PreToolUse" && $3 !~ /^dispatch:/ { n=split($2, M, "|"); for (i=1; i<=n; i++) if (M[i]=="Bash" || M[i]=="PowerShell") printf "%s(%s) ", $3, $2 }'; }
  c71_loose_real=$(for c71_jf in $(c71_hjs); do c71_loose "$c71_jf"; done)
  [ -z "$c71_loose_real" ] || c71_bad="$c71_bad [hooks/hooks.json registers a Bash/PowerShell guard outside the dispatcher: $c71_loose_real]"
  # (1c) polarity (v5.0 fix round M4): hooks/lib/hook-class.sh's class table must equal the frozen general forms (F closed,
  # W warn, O/U open; the two plugin-only jev hooks open), name for name; flipping no-push-main to open goes red.
  c71_rhtab() { awk '/pol=/ { l=$0; sub(/\).*/, "", l); gsub(/^ +/, "", l); p=$0; sub(/.*pol=/, "", p); sub(/ .*/, "", p); n=split(l, a, "|"); for (i=1; i<=n; i++) print a[i], p }' "$1" | LC_ALL=C sort -u; }
  c71_shapes() { c71_px "$1" | awk -F';' -v pol="$2" 'BEGIN { n=split(pol, L, "\n"); for (i=1; i<=n; i++) { split(L[i], a, " "); P[a[1]]=a[2] } } $3=="cct-session" || $3=="cct-jev-session" || $3 ~ /^dispatch:/ { next } { want=(P[$3]=="closed") ? "G" : "B"; if ($4 != want) printf "%s(%s) ", $3, $4 }'; }
  c71_rhall() { for c71_hf in $(c71_hcs); do c71_rhtab "$c71_hf"; done | LC_ALL=C sort; } # the union of cct's table and every plugin's; NOT deduped, so a hook listed in two tables stays a duplicate line and goes red against the frozen forms
  c71_rh=$(c71_rhall)
  c71_rh_want=$(printf '%s\n' "$C71_TABLE" | awk -F';' '$1=="general" { print $4, ($5=="F" ? "closed" : $5=="W" ? "warn" : "open") }'; printf 'jev-route open\njev-notice open\nagent-result-notes open\nbacklog-item-check closed\nbacklog-brief open\nbacklog-finish open\ncodex-context open\nmerge-consent open\ngoal-note open\norder-brief open\n')
  c71_rh_want=$(printf '%s\n' "$c71_rh_want" | LC_ALL=C sort -u)
  [ -n "$c71_rh" ] && [ "$c71_rh" = "$c71_rh_want" ] || c71_bad="$c71_bad [the hook-class.sh class/polarity tables (cct + every plugin) differ from the frozen forms: $(printf '%s\n' "$c71_rh_want" > "$c71_tmp/want"; printf '%s\n' "$c71_rh" > "$c71_tmp/got"; diff "$c71_tmp/want" "$c71_tmp/got" | grep '^[<>]' | tr '\n' ' ')]"
  # (1d) two-sided registration shape: a closed-class hook carries the inline existence check (G), every other one stays bare (B)
  c71_shape=$(for c71_jf in $(c71_hjs); do c71_shapes "$c71_jf" "$c71_rh"; done)
  [ -z "$c71_shape" ] || c71_bad="$c71_bad [a hooks.json registration shape wrong (closed needs the inline plugin-missing check G, others bare B): $c71_shape]"
  c71_nrows=$(printf '%s\n' "$C71_TABLE" | grep -v '^agent:' | grep -v '^user;' | grep -c .)  # v5.0: the agent: and user; rows are no longer compared
  c71_nsc=$(printf '%s\n' "$C71_TABLE" | awk -F';' '{print $4}' | sort -u | grep -c .)

  # (2) the trap audit. Definitions come from test-hooks.sh block C2a: one each.
  if [ "$(grep -c '^C2ATRAPRE=' scripts/test-hooks.sh)" -ne 1 ] || [ "$(grep -c '^C2AAWK=' scripts/test-hooks.sh)" -ne 1 ]; then
    c71_bad="$c71_bad [scripts/test-hooks.sh does not define C2ATRAPRE and C2AAWK exactly once each]"
  else
    eval "$(grep '^C2ATRAPRE=' scripts/test-hooks.sh)"; eval "$(grep '^C2AAWK=' scripts/test-hooks.sh)"
  fi
  c71_ntrap=0
  for c71_s in $(printf '%s\n' "$C71_TABLE" | awk -F';' '{print $4}' | sort -u); do
    c71_want=0
    printf '%s\n' "$C71_TABLE" | awk -F';' -v s="$c71_s" '$4==s && ($5=="F"||$5=="UF"){f=1} END{exit f?0:1}' && c71_want=1
    c71_path=$(c71_script "$c71_s")
    [ -n "$c71_path" ] || { c71_bad="$c71_bad [$c71_s.sh is not in exactly one of hooks/ and plugins/*/hooks/]"; continue; }
    c71_got=$(grep -ciE "$C2ATRAPRE" "$c71_path")
    if [ "$c71_got" != "$c71_want" ]; then c71_bad="$c71_bad [$c71_path has $c71_got EXIT/0 trap(s), expected $c71_want]"; fi
    if [ "$c71_want" = 1 ]; then
      c71_ntrap=$((c71_ntrap + 1))
      [ "$(grep -c '^trap .\[ "\$?" = 127 \] && exit 2. EXIT' "$c71_path")" = 1 ] || c71_bad="$c71_bad [$c71_path (F/UF) lacks the 127->2 trap line]"
    fi
  done
  [ "$c71_ntrap" -ge 5 ] || c71_bad="$c71_bad [only $c71_ntrap F/UF hooks found, expected at least 5: the audit is inert]"
  [ "$(cat hooks/lib/*.sh plugins/*/hooks/lib/*.sh | grep -ciE "$C2ATRAPRE")" = 0 ] || c71_bad="$c71_bad [a hooks/lib/*.sh or plugins/*/hooks/lib/*.sh file sets an EXIT/0 trap]"
  printf 'trap -- "x" EXIT\n' > "$c71_tmp/t1.sh"; printf "trap 'x'\t0\n" > "$c71_tmp/t2.sh"; printf "trap 'echo exit 2' INT\n" > "$c71_tmp/t3.sh"
  [ "$(grep -ciE "$C2ATRAPRE" "$c71_tmp/t1.sh")$(grep -ciE "$C2ATRAPRE" "$c71_tmp/t2.sh")$(grep -ciE "$C2ATRAPRE" "$c71_tmp/t3.sh")" = 110 ] || c71_bad="$c71_bad [the trap regex CONTROL failed: 'trap -- ... EXIT' and a TAB-separated 'trap ... 0' must match, 'trap ... INT' must not]"

  # (3) no allow-capable hook is F/UF; the grep must match read-size-gate (positive control)
  C71_ALLOW='permissionDecision"?[[:space:]]*:[[:space:]]*"allow"'
  c71_rsg=$(c71_script read-size-gate)
  { [ -n "$c71_rsg" ] && grep -qE "$C71_ALLOW" "$c71_rsg"; } || c71_bad="$c71_bad [the allow grep does not match read-size-gate.sh (hooks/ or plugins/*/hooks/): it is inert]"
  for c71_s in $(printf '%s\n' "$C71_TABLE" | awk -F';' '($5=="F"||$5=="UF"){print $4}' | sort -u); do
    c71_path=$(c71_script "$c71_s")
    [ -n "$c71_path" ] || { c71_bad="$c71_bad [$c71_s.sh is not in exactly one of hooks/ and plugins/*/hooks/]"; continue; }
    ! grep -qE "$C71_ALLOW" "$c71_path" || c71_bad="$c71_bad [$c71_path can emit an allow but is registered F/UF]"
  done
  # (4) the stop gate is U everywhere it is registered
  c71_sg=$(printf '%s\n' "$C71_TABLE" | awk -F';' '$4=="enforce-agent-contract"{print $5}')
  [ -n "$c71_sg" ] && [ "$(printf '%s\n' "$c71_sg" | sort -u)" = "U" ] || c71_bad="$c71_bad [enforce-agent-contract is not registered U (the stop gate is never wrapped): $(printf '%s' "$c71_sg" | tr '\n' ' ')]"
  # (6) no top-level return in a sourced (UF/UO/UU) hook or any lib
  c71_rf=""
  for c71_s in $(printf '%s\n' "$C71_TABLE" | awk -F';' '$5 ~ /^U[FOU]$/ {print $4}' | sort -u); do
    c71_path=$(c71_script "$c71_s")
    [ -n "$c71_path" ] && c71_rf="$c71_rf $c71_path" || c71_bad="$c71_bad [$c71_s.sh (sourced) is not in exactly one of hooks/ and plugins/*/hooks/]"
  done
  [ -n "$c71_rf" ] || c71_bad="$c71_bad [no sourced hook found: the return audit is inert]"
  c71_ret=$(awk "$C2AAWK" $c71_rf hooks/lib/*.sh plugins/*/hooks/lib/*.sh)
  [ -z "$c71_ret" ] || c71_bad="$c71_bad [top-level return in a sourced hook or lib: $(printf '%s' "$c71_ret" | tr '\n' ' ')]"
  printf 'return 5\n' > "$c71_tmp/r1.sh"
  [ "$(awk "$C2AAWK" "$c71_tmp/r1.sh" | wc -l | tr -d ' ')" = 1 ] || c71_bad="$c71_bad [the return-audit CONTROL failed: a top-level return was not reported]"

  if [ -z "$c71_bad" ]; then
    ok "check 71: $c71_nrows registrations equal the frozen table (the v4.6.1 template, root); hooks/hooks.json's $(printf '%s\n' "$c71_want_p" | grep -c .) per-tool rows (the two dispatcher registrations expanded from the tables in hooks/dispatch.sh) equal the frozen general rows plus the plugin-only allowlist; $c71_ntrap F/UF hooks over $c71_nsc frozen scripts trap 127->2, no allow-capable hook is F/UF, the stop gate is U, no top-level return"
  else
    ko "check 71: $c71_bad"
  fi

  # (7) control: the same extraction on mutated copies must differ from the table
  c71_mut='const fs=require("fs");const a=process.argv.slice(-3);const d=JSON.parse(fs.readFileSync(a[0],"utf8"));const g=d.hooks.PreToolUse;if(a[2]==="f2w"){for(const x of g)for(const h of x.hooks)if(/deny-secret-reads/.test(h.command))h.command=h.command.replace("HOOK SCRIPT MISSING: $f -- ","WARN: $f missing -- ").replace(/exit 2; \}; command -v bash .*cannot run" >&2; exit 2; \}; /,"exit 0; }; ");}else{for(let i=0;i<g.length;i++)if(g[i].hooks.some(h=>/deny-secret-reads/.test(h.command))){g.splice(i,1);break;}}fs.writeFileSync(a[1],JSON.stringify(d,null,2));'
  c71_want=$(printf '%s\n' "$C71_TABLE" | grep '^general;')
  for c71_mode in f2w dropgroup; do
    node -e "$c71_mut" "$C71_GENERAL" "$c71_tmp/mut-$c71_mode.json" "$c71_mode" 2>/dev/null
    c71_got=$(c71_x "$c71_tmp/mut-$c71_mode.json" general 2>/dev/null)
    if [ -n "$c71_got" ] && [ "$c71_got" != "$c71_want" ]; then
      ok "check 71 control ($c71_mode): the extraction on a mutated copy differs from the frozen table"
    else
      ko "check 71 control ($c71_mode): a mutated copy was NOT detected -- the frozen-set comparison is vacuous"
    fi
  done
  # (8) control: hooks/hooks.json with one matcher narrowed, one group dropped, or an inline group added, must differ from the expected set
  c71_pmut='const fs=require("fs");const a=process.argv.slice(-3);const d=JSON.parse(fs.readFileSync(a[0],"utf8"));const g=d.hooks.PreToolUse;if(a[2]==="narrow"){const t=g.find(x=>x.matcher==="Edit|Write|MultiEdit|NotebookEdit");if(!t)process.exit(1);t.matcher="Edit|Write|NotebookEdit";}else if(a[2]==="inline"){g.push({hooks:[{type:"command",command:"true"}]});}else if(a[2]==="dropgroup"){let n=0;for(let i=0;i<g.length;i++)if(/^mcp__MCP_DOCKER__merge_pull_request/.test(g[i].matcher||"")){g.splice(i,1);n++;break;}if(!n)process.exit(1);}else{const D=g.find(x=>x.matcher==="Bash"&&x.hooks.some(h=>/hooks\/dispatch\.sh/.test(h.command)));if(!D)process.exit(1);const h=D.hooks[0];if(a[2]==="nopreamble")h.command="bash \"${CLAUDE_PLUGIN_ROOT}/hooks/dispatch.sh\" bash";else if(a[2]==="badarg")h.command=h.command.replace(/ bash$/," zsh");else if(a[2]==="twice")g.push({matcher:"Bash",hooks:[{type:"command",command:"bash \"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.sh\" deny-hang-shapes"}]});else process.exit(1);}fs.writeFileSync(a[1],JSON.stringify(d,null,2));'
  # A control is honest only when its mutation APPLIED (the mutator exits 1 when its target is not in the file, so a
  # file without the dispatcher shape cannot pass vacuously) and the mutated rows differ from the real rows AND from the expected set.
  c71_ctl() { # <label> <mutated rows>
    if [ -n "$2" ] && [ "$2" != "$c71_real_p" ] && [ "$2" != "$c71_want_p" ]; then
      ok "check 71 control ($1): the extraction on a mutated copy differs from the expected set"
    else
      ko "check 71 control ($1): the mutation was NOT applied or NOT detected -- the plugin comparison is vacuous"
    fi
  }
  # narrow: a matcher loses a tool; dropgroup: a registration group is gone; inline: an unknown group is added;
  # nopreamble (b): the Bash dispatcher without the closed preamble; badarg (e): a table argument other than bash/powershell;
  # twice (d): deny-hang-shapes also registered on its own under Bash (it would run twice)
  for c71_mode in narrow dropgroup inline nopreamble badarg twice; do
    rm -f "$c71_tmp/pmut-$c71_mode.json"
    node -e "$c71_pmut" hooks/hooks.json "$c71_tmp/pmut-$c71_mode.json" "$c71_mode" 2>/dev/null
    c71_got=""; [ -s "$c71_tmp/pmut-$c71_mode.json" ] && c71_got=$(c71_urows "$c71_tmp/pmut-$c71_mode.json" 2>/dev/null)
    c71_ctl "hooks.json $c71_mode" "$c71_got"
  done
  # (1a) control: the `twice` copy (deny-hang-shapes also registered on its own under Bash) must be refused by the shape rule
  [ -n "$(c71_loose "$c71_tmp/pmut-twice.json" 2>/dev/null)" ] \
    && ok "check 71 control (guard outside the dispatcher): a Bash registration of its own is refused" \
    || ko "check 71 control (guard outside the dispatcher): NOT refused -- the dispatcher-shape rule is vacuous"
  # (a) a dispatcher table missing pre-commit-test: a scratch copy of dispatch.sh (the tables are read from there)
  sed 's/ pre-commit-test / /' hooks/dispatch.sh > "$c71_tmp/dispatch-notab.sh"
  c71_ctl "dispatch.sh table without pre-commit-test" "$(c71_urows hooks/hooks.json "$c71_tmp/dispatch-notab.sh" 2>/dev/null)"
  # v7.0.0 (union controls, so a plugin's rows are in every mutated set and the comparison cannot differ merely for lack of them):
  # a plugin's registration group dropped, and a plugin's matcher narrowed, must each leave the union differing from the expected set.
  c71_pg=plugins/cct-guards/hooks/hooks.json
  c71_pgmut='const fs=require("fs");const d=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));const g=d.hooks.PostToolUse;const i=g.findIndex(x=>x.matcher==="Edit|Write");if(i<0)process.exit(1);if(process.argv[3]==="drop")g.splice(i,1);else g[i].matcher="Edit";fs.writeFileSync(process.argv[2],JSON.stringify(d,null,2));'
  for c71_mode in drop narrow; do
    rm -f "$c71_tmp/pg-$c71_mode.json"
    node -e "$c71_pgmut" "$c71_pg" "$c71_tmp/pg-$c71_mode.json" "$c71_mode" 2>/dev/null
    c71_got=""; [ -s "$c71_tmp/pg-$c71_mode.json" ] && c71_got=$({ c71_rows hooks/hooks.json; c71_rows "$c71_tmp/pg-$c71_mode.json"; } | LC_ALL=C sort)
    c71_ctl "plugin hooks.json $c71_mode" "$c71_got"
  done
  # (8b) controls for (1c)/(1d): no-push-main flipped to open in a hook-class.sh copy (cct's table; the union is rebuilt with
  # every plugin's real table); a plugin's table flipped (read-size-gate warn -> open); a closed hook registered bare
  sed 's/^\( *no-push-main|deny-secret-reads).*pol=\)closed/\1open/' hooks/lib/hook-class.sh > "$c71_tmp/rh-flip.sh"
  c71_got=$({ c71_rhtab "$c71_tmp/rh-flip.sh"; for c71_hf in plugins/*/hooks/lib/hook-class.sh; do c71_rhtab "$c71_hf"; done; } | LC_ALL=C sort)
  if [ -n "$c71_got" ] && [ "$c71_got" != "$c71_rh_want" ]; then
    ok "check 71 control (hook-class.sh polarity flip): no-push-main turned open differs from the frozen forms"
  else
    ko "check 71 control (hook-class.sh polarity flip): the flip was NOT detected -- the polarity comparison is vacuous"
  fi
  sed 's/^\( *read-size-gate|agent-budget-warn).*pol=\)warn/\1open/' plugins/cct-guards/hooks/lib/hook-class.sh > "$c71_tmp/rh-pflip.sh"
  c71_got=$({ c71_rhtab hooks/lib/hook-class.sh; c71_rhtab "$c71_tmp/rh-pflip.sh"; } | LC_ALL=C sort)
  if ! cmp -s "$c71_tmp/rh-pflip.sh" plugins/cct-guards/hooks/lib/hook-class.sh && [ -n "$c71_got" ] && [ "$c71_got" != "$c71_rh_want" ]; then
    ok "check 71 control (plugin hook-class.sh polarity flip): read-size-gate turned open differs from the frozen forms"
  else
    ko "check 71 control (plugin hook-class.sh polarity flip): the flip was NOT detected -- the plugin table is not compared"
  fi
  # a hook listed in BOTH cct's table and a plugin's (enforce-delegation, same polarity as cct's) must not be absorbed by the union
  sed 's/^\( *read-size-gate|agent-budget-warn)\)/    enforce-delegation)  cls=project; pol=warn ;;\n\1/' plugins/cct-guards/hooks/lib/hook-class.sh > "$c71_tmp/rh-dup.sh"
  c71_got=$({ c71_rhtab hooks/lib/hook-class.sh; c71_rhtab "$c71_tmp/rh-dup.sh"; } | LC_ALL=C sort)
  if ! cmp -s "$c71_tmp/rh-dup.sh" plugins/cct-guards/hooks/lib/hook-class.sh && [ -n "$c71_got" ] && [ "$c71_got" != "$c71_rh_want" ]; then
    ok "check 71 control (a hook in two class tables): enforce-delegation listed by cct and a plugin differs from the frozen forms"
  else
    ko "check 71 control (a hook in two class tables): NOT detected -- the union is deduplicated"
  fi
  node -e 'const fs=require("fs");const GP="f=\"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.sh\"; [ -r \"$f\" ] || { echo \"BLOCKED: cct plugin files are missing (the plugin was upgraded or removed while this session ran) -- restart this session.\" >&2; exit 2; }; exec \"${BASH:-bash}\" \"$f\" ";const d=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));for(const g of d.hooks.PreToolUse)for(const h of g.hooks)if(h.command.startsWith(GP+"deny-secret-reads"))h.command="bash \"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.sh\" deny-secret-reads";fs.writeFileSync(process.argv[2],JSON.stringify(d))' hooks/hooks.json "$c71_tmp/bare-closed.json" 2>/dev/null
  if [ -n "$(c71_shapes "$c71_tmp/bare-closed.json" "$c71_rh")" ]; then
    ok "check 71 control (closed hook registered bare): the shape comparison flags deny-secret-reads (a run-hook registration; the dispatcher's preamble is pinned by the row comparison)"
  else
    ko "check 71 control (closed hook registered bare): NOT detected -- the shape comparison is vacuous"
  fi
fi
rm -rf "$c71_tmp"

# ---------------------------------------------------------------------------
# Check 66 -- scripts/measure-process.py's self-test passes (v4.5.0 Part F4):
# exact bucket totals and shares on scripts/fixtures/measure-process/, plus a
# control that a wrong expectation is reported. A missing python3 is a
# failure, never a skip (the scripts/test-server.sh posture).
# ---------------------------------------------------------------------------
note "Check 66: scripts/measure-process.py --self-test"
if ! python3 -c 'import sys' >/dev/null 2>&1; then
  ko "check 66: python3 is not usable here -- the measurement self-test cannot run (python3 is a toolkit prerequisite, see server/install.sh)"
elif c66_out=$(python3 scripts/measure-process.py --self-test 2>&1); then
  ok "check 66: $c66_out"
else
  ko "check 66: scripts/measure-process.py --self-test failed: $(printf '%s' "$c66_out" | head -3 | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# Check 67 -- the coder's `## Working rules`, `## Skills (...)` and `## Report
# (HARD REQUIREMENT)` sections are byte-identical in every coder file
# (v4.5.0 A1/A2/B1; v5.0: the plugin's agents/coder.md and plugins/*/agents/*-coder.md, reference
# agents/coder.md -- the template and user-level copies are gone). The digest replaced the karpathy-guidelines preload and
# the Report is what hooks/enforce-agent-contract.sh checks, so one drifted
# copy silently changes one coder. Each section runs from its heading to the
# next `## `. Control: a section that extracts 0 B from the reference copy is
# a failure, never a pass.
# ---------------------------------------------------------------------------
note "Check 67: the coder's Working rules / Skills / Report sections are byte-identical across agents/coder.md and plugins/*/agents/*-coder.md"
c67_files=$(ls agents/coder.md plugins/*/agents/*-coder.md 2>/dev/null)
c67_count=$(printf '%s\n' "$c67_files" | grep -c .)
c67_sec() { # <file> <heading line> -> the section, heading included
  awk -v h="$2" 'index($0, h) == 1 { f = 1; print; next } f && /^## / { exit } f { print }' "$1"
}
for c67_h in '## Working rules' '## Skills (open one only when its trigger fires)' '## Report (HARD REQUIREMENT)'; do
  c67_ref=$(c67_sec agents/coder.md "$c67_h")
  if [ -z "$c67_ref" ]; then
    ko "check 67: '$c67_h' extracts 0 B from agents/coder.md -- the section is missing or the extractor is broken"
    continue
  fi
  c67_bad=""
  for c67_f in $c67_files; do
    [ "$(c67_sec "$c67_f" "$c67_h")" = "$c67_ref" ] || c67_bad="$c67_bad $c67_f"
  done
  c67_want=$(( $(ls plugins/*/agents/*-coder.md 2>/dev/null | wc -l) + 1 ))
  if [ "$c67_count" -lt 2 ] || [ "$c67_count" -ne "$c67_want" ]; then
    ko "check 67: found $c67_count coder files, expected $c67_want (agents/coder.md, plugins/*/agents/*-coder.md)"
  elif [ -n "$c67_bad" ]; then
    ko "check 67: '$c67_h' differs from agents/coder.md's copy in:$c67_bad"
  else
    ok "check 67: '$c67_h' byte-identical in all $c67_count coder files ($(printf '%s\n' "$c67_ref" | wc -c | tr -d ' ') B)"
  fi
done

# ---------------------------------------------------------------------------
# Check 68 -- the skills spawn mandate is gone and stays gone (v4.5.0 A4,
# modelled on check 6). Each agent opens its skills on demand from the
# `## Skills` table in its own definition; no workflow file may bring back
# the "## Required Skills" block, name the retired hook, or point at the
# pre-v4.3.1 gate artifact `.gate/last-pass`; no variant's settings.json may
# register the retired hook. One alternation per file, so a partial revival
# fails on the file it lives in. An absence grep passes vacuously on a missing
# file: each file is guarded, and a control proves the grep fires.
# ---------------------------------------------------------------------------
note "Check 68: no workflow file carries '## Required Skills', require-skills-block or .gate/last-pass"
C68_LITERALS='## Required Skills|require-skills-block|\.gate/last-pass'
c68_n=0
c68_bad=""
for c68_f in $(for v in $VARIANTS; do printf '%s\n' "templates/$v/AGENT_TEAM.md" "templates/$v/CLAUDE.md" "templates/$v/.claude/settings.json"; done) agents/*.md plugins/*/agents/*.md; do
  [ -f "$c68_f" ] || { ko "check 68: $c68_f missing"; continue; }
  c68_n=$((c68_n + 1))
  if grep -qE "$C68_LITERALS" "$c68_f"; then
    c68_bad="$c68_bad $c68_f[$(grep -oE "$C68_LITERALS" "$c68_f" | sort -u | tr '\n' ',' | sed 's/,$//')]"
  fi
done
c68_tmp=$(mktemp)
{ cat templates/general/AGENT_TEAM.md; printf '\n## Required Skills\n'; } > "$c68_tmp"
if ! grep -qE "$C68_LITERALS" "$c68_tmp"; then
  ko "check 68: CONTROL FAILED -- a copy with '## Required Skills' appended was not flagged; the check is vacuous"
elif [ -n "$c68_bad" ]; then
  ko "check 68: the retired skills mandate is back in:$c68_bad"
else
  ok "check 68: $c68_n files carry no '## Required Skills', no require-skills-block, no .gate/last-pass; control fires"
fi
rm -f "$c68_tmp"

# ---------------------------------------------------------------------------
# Check 72 (v5.0): plugin.json version equals VERSION (F5: a machine updates only on a version change)
# ---------------------------------------------------------------------------
c72_want=$(head -1 VERSION | tr -d '\r')
# prints "<manifest count>|<count whose version is wrong>" for the tree rooted at $1
c72_eval() {
  node -e 'const fs=require("fs"),path=require("path");const r=process.argv[1],want=process.argv[2];
const files=[path.join(r,".claude-plugin/plugin.json")];
const pd=path.join(r,"plugins");
if(fs.existsSync(pd))for(const d of fs.readdirSync(pd).sort()){const f=path.join(pd,d,".claude-plugin/plugin.json");if(fs.existsSync(f))files.push(f);}
let bad=0;
for(const f of files){try{const j=JSON.parse(fs.readFileSync(f,"utf8"));if(j.version!==want)bad++;}catch(e){bad++;}}
process.stdout.write(files.length+"|"+bad);' "$1" "$c72_want" 2>/dev/null
}
c72_tmp=$(mktemp -d)
mkdir -p "$c72_tmp/.claude-plugin"
cp .claude-plugin/plugin.json "$c72_tmp/.claude-plugin/"
[ -d plugins ] && cp -r plugins "$c72_tmp/"
c72_first=$(ls "$c72_tmp"/plugins/*/.claude-plugin/plugin.json 2>/dev/null | head -1)
[ -n "$c72_first" ] && sed -i 's/"version": *"[^"]*"/"version": "0.0.0-fixture"/' "$c72_first"
c72_ctl=$(c72_eval "$c72_tmp")
rm -rf "$c72_tmp"
c72_real=$(c72_eval .)
c72_name=$(node -e 'process.stdout.write(String(require("./.claude-plugin/plugin.json").name||""))' 2>/dev/null)
c72_missing=$(for n in git-tools github-tools dotnet-tools ollama-tools rust-tools python-tools java-tools cct-guards cct-learning cct-helpers cct-jev; do [ -f "plugins/$n/.claude-plugin/plugin.json" ] || printf " %s" "$n"; grep -q "\"name\": \"$n\", \"source\": \"./plugins/$n\"" .claude-plugin/marketplace.json || printf " %s(marketplace)" "$n"; done)
if [ -z "$c72_first" ] || [ "${c72_ctl#*|}" = "0" ]; then
  ko "72: CONTROL failed (one sub-plugin at a version other than VERSION was not flagged; fixture '$c72_ctl')"
elif [ -n "$c72_want" ] && [ "$c72_real" = "12|0" ] && [ "$c72_name" = "cct" ] && [ -z "$c72_missing" ]; then
  ok "72: cct plus 11 sub-plugin (the six MCP plugins, java-tools, cct-guards, cct-learning, cct-helpers and cct-jev) plugin.json files all carry version $c72_want (= VERSION); control fires"
else
  ko "72: expected 12 plugin.json (cct + 11 sub-plugins: git-tools github-tools dotnet-tools ollama-tools rust-tools python-tools java-tools cct-guards cct-learning cct-helpers cct-jev) at version '$c72_want' (VERSION); got count|bad '$c72_real', cct name '$c72_name', missing:$c72_missing"
fi

# ---------------------------------------------------------------------------
# Check 73 (v5.0): marketplace.json parses, is named dagonet, lists cct with source ./
# ---------------------------------------------------------------------------
c73=$(node -e 'const m=require("./.claude-plugin/marketplace.json");const p=(m.plugins||[]).filter(x=>x.name==="cct");process.stdout.write(m.name+"|"+p.length+"|"+(p[0]&&p[0].source))' 2>/dev/null)
if [ "$c73" = "dagonet|1|./" ]; then
  ok "73: .claude-plugin/marketplace.json is marketplace dagonet listing cct at ./"
else
  ko "73: .claude-plugin/marketplace.json must be {name: dagonet, plugins: [{name: cct, source: ./}]}; got '$c73'"
fi

# ---------------------------------------------------------------------------
# Check 74 (v5.0): every hook hooks.json names exists in hooks/ and is classed in hooks/lib/hook-class.sh, and vice versa
# ---------------------------------------------------------------------------
# v6.0: a dispatcher registration (hooks/dispatch.sh <table>) names no guard itself -- its `$f\" bash` argument is a
# table -- so those lines are skipped and the guards come from the tables in hooks/dispatch.sh instead; the union
# must equal the class table, every table guard must exist (below), and dispatch.sh itself must exist.
c74_names=$({ grep -v 'hooks/dispatch\.sh' hooks/hooks.json | grep -oE '(run-hook\.sh|\$f)\\" [a-z-]+' | awk '{print $2}'; c71_dtab hooks/dispatch.sh | awk '{print $2}'; } | sort -u)
c74_classed=$(sed -n '/^ *case "\$1" in/,/^ *esac/p' hooks/lib/hook-class.sh | grep -o '^ *[a-z|-][a-z|-]*)' | tr -d ' )' | tr '|' '\n' | sort -u)
c74_bad=""
for n in $c74_names; do [ -f "hooks/$n.sh" ] || c74_bad="$c74_bad missing:$n"; done
[ "$c74_names" = "$c74_classed" ] || c74_bad="$c74_bad hooks.json-vs-hook-class.sh-class-table-differ"
# The marker pair, pinned by EVENT: SessionStart writes (no argument), SessionEnd removes (`end`). A dropped or typo'd
# `end` must go red: the writer would re-create the marker at SessionEnd and a resumed session would find it stale.
c74_sess=$(node -e '
const h=require(require("path").resolve(process.argv[1])).hooks||{};
const cmds=e=>[].concat(...(h[e]||[]).map(g=>(g.hooks||[]).map(x=>x.command||""))).filter(c=>c.includes("cct-session.sh"));
const all=Object.keys(h).reduce((n,e)=>n+cmds(e).length,0);
const s=cmds("SessionStart"), d=cmds("SessionEnd");
const w="bash \"${CLAUDE_PLUGIN_ROOT}/hooks/cct-session.sh\"";
const t=[].concat(...(h.SessionEnd||[]).map(g=>g.hooks||[])).filter(x=>(x.command||"").includes("cct-session.sh"));
process.stdout.write((s.length===1&&s[0]===w&&d.length===1&&d[0]===w+" end"&&all===2?"ok":"bad")+" "+(t.length===1&&t[0].timeout>=2&&t[0].timeout<=60?"ok":"bad"));
' "${C74_HOOKS_JSON:-hooks/hooks.json}" 2>/dev/null)
case "$c74_sess" in "ok "*) ;; *) c74_bad="$c74_bad cct-session.sh-not-registered-as-SessionStart(no-arg)+SessionEnd(end)" ;; esac
# v5.2.1: SessionEnd hooks get 1.5 s in total unless one declares a `timeout` (Claude Code caps it at 60 s); without
# it a loaded machine cancels the marker removal ("Hook cancelled" on exit).
case "$c74_sess" in *" ok") ;; *) c74_bad="$c74_bad cct-session.sh-SessionEnd-timeout-missing-or-outside-2..60s" ;; esac
[ -f hooks/cct-session.sh ] || c74_bad="$c74_bad missing:cct-session"
if grep -q 'hooks/dispatch\.sh' hooks/hooks.json; then
  [ -f hooks/dispatch.sh ] || c74_bad="$c74_bad missing:dispatch"
  [ "$(c71_dtab hooks/dispatch.sh | awk '{print $1}' | sort -u | tr '\n' ' ')" = "bash powershell " ] || c74_bad="$c74_bad dispatch.sh-lacks-the-bash-and-powershell-tables"
  # v6.0 D2: the ORDER of the tables is pinned (the closed git gates run first, so an open guard can never keep one from running).
  # The lists below are the expectation the tables are held to, not a second source: the tables are still read from dispatch.sh.
  c74_d2_bash='no-push-main deny-secret-reads gate-before-merge backlog-item-check pre-commit-test deny-hang-shapes enforce-delegation'
  c74_d2_ps='no-push-main gate-before-merge backlog-item-check pre-commit-test'
  c74_tab() { c71_dtab "$1" | awk -v t="$2" '$1==t { printf "%s%s", (n++ ? " " : ""), $2 }'; } # <dispatch.sh> <table>
  c74_d2_ok() { [ "$(c74_tab "$1" bash)" = "$c74_d2_bash" ] && [ "$(c74_tab "$1" powershell)" = "$c74_d2_ps" ]; }
  c74_d2_ok hooks/dispatch.sh || c74_bad="$c74_bad dispatch.sh-tables-differ-from-D2(bash:$(c74_tab hooks/dispatch.sh bash);powershell:$(c74_tab hooks/dispatch.sh powershell))"
  c74_tmp=$(mktemp -d)
  sed "s/cctd_tab='no-push-main deny-secret-reads /cctd_tab='deny-secret-reads no-push-main /" hooks/dispatch.sh > "$c74_tmp/swapped.sh"
  if cmp -s hooks/dispatch.sh "$c74_tmp/swapped.sh" || c74_d2_ok "$c74_tmp/swapped.sh"; then
    c74_bad="$c74_bad D2-order-CONTROL-failed(two-guards-swapped-in-a-copy-were-not-flagged)"
  fi
  rm -rf "$c74_tmp"
fi
if [ -z "$c74_bad" ]; then ok "74: hooks.json names $(echo $c74_names | wc -w) hooks, all present and classed"; else ko "74: hooks.json/run-hook.sh:$c74_bad"; fi

# Check 74, per plugin (v7.0.0): every plugin that ships hooks (plugins/*/hooks/hooks.json) is held to the same rule on its OWN
# files: each hook its hooks.json names exists next to it, its run-hook.sh and lib/hook-class.sh are there, and the hooks
# named equal the hooks its own class table lists, both ways. Two-sided: a copy whose table lacks one hook, and a copy missing
# one script, are flagged.
# A plugin that writes its own session marker (cct-jev: cct-jev-session.sh) is held to the pin the cct marker has above: SessionStart
# (no argument) writes, SessionEnd (`end`, with a 2..60 s timeout) removes, and each is registered exactly once.
c74_sesspin() { # <hooks.json> <script name, e.g. cct-jev-session.sh> -> "ok ok" when the pair and the timeout are right
  node -e '
const h=require(require("path").resolve(process.argv[1])).hooks||{}, sc=process.argv[2];
const cmds=e=>[].concat(...(h[e]||[]).map(g=>(g.hooks||[]).map(x=>x.command||""))).filter(c=>c.includes(sc));
const all=Object.keys(h).reduce((n,e)=>n+cmds(e).length,0);
const s=cmds("SessionStart"), d=cmds("SessionEnd");
const w="bash \"${CLAUDE_PLUGIN_ROOT}/hooks/"+sc+"\"";
const t=[].concat(...(h.SessionEnd||[]).map(g=>g.hooks||[])).filter(x=>(x.command||"").includes(sc));
process.stdout.write((s.length===1&&s[0]===w&&d.length===1&&d[0]===w+" end"&&all===2?"ok":"bad")+" "+(t.length===1&&t[0].timeout>=2&&t[0].timeout<=60?"ok":"bad"));
' "$1" "$2" 2>/dev/null
}
c74_plug() { # <plugin root> -> the problems found, nothing when clean
  c74_pb=""
  if grep -q 'cct-jev-session\.sh' "$1/hooks/hooks.json" 2>/dev/null; then
    c74_ps=$(c74_sesspin "$1/hooks/hooks.json" cct-jev-session.sh)
    case "$c74_ps" in "ok "*) ;; *) c74_pb="$c74_pb cct-jev-session.sh-not-registered-as-SessionStart(no-arg)+SessionEnd(end)" ;; esac
    case "$c74_ps" in *" ok") ;; *) c74_pb="$c74_pb cct-jev-session.sh-SessionEnd-timeout-missing-or-outside-2..60s" ;; esac
    [ -f "$1/hooks/cct-jev-session.sh" ] || c74_pb="$c74_pb missing:cct-jev-session"
  fi
  c74_pnm=$(grep -oE 'run-hook\.sh\\" [a-z-]+' "$1/hooks/hooks.json" 2>/dev/null | awk '{print $2}' | sort -u)
  c74_pcl=$(sed -n '/^ *case "\$1" in/,/^ *esac/p' "$1/hooks/lib/hook-class.sh" 2>/dev/null | grep -o '^ *[a-z|-][a-z|-]*)' | tr -d ' )' | tr '|' '\n' | sort -u)
  [ -n "$c74_pnm" ] || c74_pb="$c74_pb no-hook-named"
  for c74_pk in $c74_pnm; do [ -f "$1/hooks/$c74_pk.sh" ] || c74_pb="$c74_pb missing:$c74_pk"; done
  [ -f "$1/hooks/run-hook.sh" ] || c74_pb="$c74_pb missing:run-hook"
  [ "$c74_pnm" = "$c74_pcl" ] || c74_pb="$c74_pb hooks.json-vs-hook-class.sh-class-table-differ"
  printf '%s' "$c74_pb"
}
c74_pbad=""; c74_pcount=0; c74_pnames=0
for c74_pj in plugins/*/hooks/hooks.json; do
  [ -f "$c74_pj" ] || continue
  c74_pr=${c74_pj%/hooks/hooks.json}; c74_pcount=$((c74_pcount + 1))
  c74_one=$(c74_plug "$c74_pr")
  [ -z "$c74_one" ] || c74_pbad="$c74_pbad [$c74_pr:$c74_one]"
  c74_pnames=$((c74_pnames + $(grep -oE 'run-hook\.sh\\" [a-z-]+' "$c74_pj" | sort -u | grep -c .)))
done
c74_ptmp=$(mktemp -d)
if [ -d plugins/cct-guards ]; then
  cp -R plugins/cct-guards "$c74_ptmp/a"; sed -i '/^ *bash-output-guard)/d' "$c74_ptmp/a/hooks/lib/hook-class.sh"
  cp -R plugins/cct-guards "$c74_ptmp/b"; rm -f "$c74_ptmp/b/hooks/post-edit-build.sh"
  cp -R plugins/cct-guards "$c74_ptmp/c"; rm -f "$c74_ptmp/c/hooks/run-hook.sh"
fi
# cct-jev's marker pair: a SessionEnd without its `end` argument (the writer would re-create the marker at SessionEnd), a
# SessionEnd without a timeout, and a deleted writer must each be flagged
if [ -d plugins/cct-jev ]; then
  cp -R plugins/cct-jev "$c74_ptmp/d"; sed -i 's#cct-jev-session.sh\\" end#cct-jev-session.sh\\"#' "$c74_ptmp/d/hooks/hooks.json"
  cp -R plugins/cct-jev "$c74_ptmp/e"; sed -i 's#, "timeout": 5 }$# }#' "$c74_ptmp/e/hooks/hooks.json"
  cp -R plugins/cct-jev "$c74_ptmp/f"; rm -f "$c74_ptmp/f/hooks/cct-jev-session.sh"
fi
c74_ctl_a=$(c74_plug "$c74_ptmp/a"); c74_ctl_b=$(c74_plug "$c74_ptmp/b"); c74_ctl_c=$(c74_plug "$c74_ptmp/c")
c74_ctl_d=$(c74_plug "$c74_ptmp/d"); c74_ctl_e=$(c74_plug "$c74_ptmp/e"); c74_ctl_f=$(c74_plug "$c74_ptmp/f")
rm -rf "$c74_ptmp"
if [ "$c74_pcount" -lt 1 ]; then
  ko "74 (per plugin): no plugins/*/hooks/hooks.json found -- the per-plugin rule is inert"
elif [ -z "$c74_ctl_a" ] || [ -z "$c74_ctl_b" ] || [ -z "$c74_ctl_c" ] || [ -z "$c74_ctl_d" ] || [ -z "$c74_ctl_e" ] || [ -z "$c74_ctl_f" ]; then
  ko "74 (per plugin): CONTROL failed (a table missing one hook, a missing script, a missing run-hook.sh, a SessionEnd without its end argument, a SessionEnd without a timeout and a missing marker writer must each be flagged; got '$c74_ctl_a' | '$c74_ctl_b' | '$c74_ctl_c' | '$c74_ctl_d' | '$c74_ctl_e' | '$c74_ctl_f')"
elif [ -z "$c74_pbad" ]; then
  ok "74 (per plugin): $c74_pcount plugin(s) with hooks name $c74_pnames hook(s), all present next to their own run-hook.sh and classed in their own table; controls fire"
else
  ko "74 (per plugin):$c74_pbad"
fi

# ---------------------------------------------------------------------------
# Check 75 (v5.0, spec §5): no plugin agent carries frontmatter hooks: (F4: silently ignored)
# v7.0.0: the language plugins' agents (plugins/*/agents/*.md) are plugin agents too. Control: a copy of one
# of them with a `hooks:` frontmatter line must be flagged.
# ---------------------------------------------------------------------------
c75_scan() { for f in "$@"; do awk 'NR==1&&/^---$/{fm=1;next} fm&&/^---$/{exit} fm&&/^hooks:/{print FILENAME}' "$f"; done; }
c75=$(c75_scan agents/*.md plugins/*/agents/*.md)
c75_tmp=$(mktemp -d)
c75_first=$(ls plugins/*/agents/*.md 2>/dev/null | head -1)
[ -n "$c75_first" ] && sed '1a hooks:' "$c75_first" > "$c75_tmp/planted.md"
c75_ctl=$(c75_scan "$c75_tmp/planted.md" 2>/dev/null)
rm -rf "$c75_tmp"
if [ -z "$(ls agents/*.md 2>/dev/null)" ]; then ko "75: agents/ has no *.md (the check would pass vacuously)"
elif [ -z "$c75_first" ]; then ko "75: no plugins/*/agents/*.md (the language coders moved there; the check would pass vacuously)"
elif [ -z "$c75_ctl" ]; then ko "75: CONTROL failed (a plugin agent copy with a hooks: frontmatter line was not flagged)"
elif [ -z "$c75" ]; then ok "75: no agents/*.md or plugins/*/agents/*.md carries frontmatter hooks:; control fires"
else ko "75: frontmatter hooks: in $c75"; fi

# ---------------------------------------------------------------------------
# Check 76 (v5.0, spec §2): every cct:<agent>, cct:<skill> and <plugin>:<skill> the docs mention exists
# ---------------------------------------------------------------------------
#
# The files scanned are the shipped ones plus the docs: templates, user-level-reference, skills, agents, plugins, docs,
# mcp-servers, .claude/skills, README.md and AGENTS.md. History (docs/history.md), reports (docs/self-review/), plans
# (docs/plans/) and fixtures are excluded: they name parts under the names they had then. One more file is exempt, by its
# exact path: skills/sync-template/old-names.sh, the table of pre-v7 names the sync warns about (its whole job is to name
# them). SKILL.md and every other file stay scanned; the controls below pin both arms.
c76_mentions() { # <root> <ERE> -> the distinct matches in the scanned files under <root>
  ( cd "$1" && find templates user-level-reference skills agents plugins docs mcp-servers .claude/skills README.md AGENTS.md -type f -print0 2>/dev/null \
      | grep -zvE '^(docs/history\.md|docs/self-review/|docs/plans/|scripts/fixtures/|server/tests/fixtures/|skills/sync-template/old-names\.sh$)' \
      | xargs -0 -r grep -hoE "$2" 2>/dev/null | sort -u )
}
c76_scan() { # <root> -> one line per mention that names nothing under <root>
  local r=$1 n p pn
  for n in $(c76_mentions "$r" 'cct:[A-Za-z][A-Za-z-]*'); do
    # skill names (cct:<skill>) are the directories under skills/, output styles (outputStyle "cct:<style>") the files
    # under output-styles/, agents the files under agents/
    [ -d "$r/skills/${n#cct:}" ] || [ -f "$r/output-styles/${n#cct:}.md" ] || [ -f "$r/agents/${n#cct:}.md" ] || echo "$n"
  done
  # v7.0.0: the language coders left agents/. A stale `cct:<lang>-coder` mention is flagged by the loop above (no
  # agents/<lang>-coder.md); a `<lang>-tools:<lang>-coder` mention must name a file under plugins/<lang>-tools/agents/.
  for n in $(c76_mentions "$r" '[a-z]+-tools:[a-z]+-coder'); do
    [ -f "$r/plugins/${n%%:*}/agents/${n#*:}.md" ] || echo "$n"
  done
  # v6.3: skills moved to optional plugins (cct-helpers, cct-learning). A stale `cct:<skill>` mention is flagged by the
  # first loop (no skills/<skill>); a `<plugin>:<skill>` mention must name a directory under plugins/<plugin>/skills/.
  for p in "$r"/plugins/*/skills; do
    [ -d "$p" ] || continue
    pn=$(basename "$(dirname "$p")")
    for n in $(c76_mentions "$r" "$pn:[A-Za-z][A-Za-z-]*"); do
      [ -d "$p/${n#*:}" ] || echo "$n"
    done
  done
}
c76_vacuous() { # <root> -> the plugins under <root>/plugins with at least one skill that no scanned file mentions as <plugin>:<skill>
  local r=$1 p pn
  for p in "$r"/plugins/*/skills; do
    [ -d "$p" ] || continue
    [ -n "$(find "$p" -mindepth 1 -maxdepth 1 -type d)" ] || continue
    pn=$(basename "$(dirname "$p")")
    [ -n "$(c76_mentions "$r" "$pn:[A-Za-z][A-Za-z-]*")" ] || echo "$pn"
  done
}
c76_few() { # <root> -> one line when fewer than 3 plugins under <root>/plugins have a skill: the vacuity guard then guards too little
  local p n=0
  for p in "$1"/plugins/*/skills; do
    [ -n "$(find "$p" -mindepth 1 -maxdepth 1 -type d 2>/dev/null)" ] && n=$((n + 1))
  done
  [ "$n" -ge 3 ] || echo "only $n plugins with skills found, expected at least 3 (cct-helpers, cct-learning, cct-jev)"
}
c76_ctl() { # <relative path> <text> -> c76_scan of a root whose only mention is <text> in <path>
  local t; t=$(mktemp -d)
  mkdir -p "$t/skills/sprint" "$t/agents" "$t/output-styles" "$t/plugins/cct-helpers/skills/commit" "$(dirname "$t/$1")"
  printf '%s\n' "$2" > "$t/$1"
  c76_scan "$t" | tr '\n' ' '; rm -rf "$t"
}
c76_ctl_bad=""
# stale mentions must be flagged wherever a doc, a repo skill or a plugin can carry them ...
for c76_p in docs/guide.md mcp-servers/HOWTO.md .claude/skills/x/SKILL.md plugins/cct-helpers/skills/commit/SKILL.md skills/sprint/SKILL.md skills/sync-template/SKILL.md templates/general/CLAUDE.md; do
  [ "$(c76_ctl "$c76_p" 'run /cct:commit')" = "cct:commit " ] || c76_ctl_bad="$c76_ctl_bad $c76_p"
done
[ "$(c76_ctl docs/guide.md 'run /cct-helpers:ghost')" = "cct-helpers:ghost " ] || c76_ctl_bad="$c76_ctl_bad cct-helpers:ghost"
[ -z "$(c76_ctl docs/guide.md 'run /cct-helpers:commit')" ] || c76_ctl_bad="$c76_ctl_bad cct-helpers:commit(false positive)"
# ... and left alone in history, reports, plans and fixtures
for c76_p in docs/history.md docs/self-review/r.md docs/plans/p.md skills/sync-template/old-names.sh; do
  [ -z "$(c76_ctl "$c76_p" 'run /cct:commit')" ] || c76_ctl_bad="$c76_ctl_bad $c76_p(excluded)"
done
# ... and a plugin with skills that no scanned file mentions is flagged by name (the vacuity guard), a mentioned one is not
c76_vac_ctl() { # <text> -> c76_vacuous of a root with plugins cct-helpers and foo (both with a skill) and <text> as its only doc
  local t; t=$(mktemp -d)
  mkdir -p "$t/plugins/cct-helpers/skills/commit" "$t/plugins/foo/skills/x" "$t/docs"
  printf '%s\n' "$1" > "$t/docs/guide.md"
  c76_vacuous "$t" | tr '\n' ' '; rm -rf "$t"
}
[ "$(c76_vac_ctl 'run /cct-helpers:commit')" = "foo " ] || c76_ctl_bad="$c76_ctl_bad vacuity(foo unmentioned)"
[ -z "$(c76_vac_ctl 'run /cct-helpers:commit and /foo:x')" ] || c76_ctl_bad="$c76_ctl_bad vacuity(false positive)"
# ... and the guard fails when fewer than 3 plugins have a skill (an empty skills/ and a plugin without one do not count)
c76_t=$(mktemp -d); mkdir -p "$c76_t/plugins/cct-helpers/skills/commit" "$c76_t/plugins/foo/skills/x" "$c76_t/plugins/empty/skills" "$c76_t/plugins/bare"
[ -n "$(c76_few "$c76_t")" ] || c76_ctl_bad="$c76_ctl_bad few(2 plugins with skills passed)"
mkdir -p "$c76_t/plugins/bar/skills/y"
[ -z "$(c76_few "$c76_t")" ] || c76_ctl_bad="$c76_ctl_bad few(3 plugins with skills flagged)"
rm -rf "$c76_t"
c76_bad=$(c76_scan . | tr '\n' ' ')
c76_n=$(c76_mentions . 'cct:[A-Za-z][A-Za-z-]*' | wc -l)
c76_pn=$(c76_mentions . '[a-z]+-tools:[a-z]+-coder' | wc -l)
c76_hn=$(for c76_p in plugins/*/skills; do c76_mentions . "$(basename "$(dirname "$c76_p")"):[A-Za-z][A-Za-z-]*"; done | wc -l)
[ "$c76_pn" -gt 0 ] || c76_bad="$c76_bad (no <lang>-tools:<lang>-coder mention found: the plugin-name scan is vacuous)"
c76_f=$(c76_few .); [ -z "$c76_f" ] || c76_bad="$c76_bad ($c76_f: the plugin-skill vacuity guard guards too little)"
for c76_v in $(c76_vacuous .); do
  c76_bad="$c76_bad (no $c76_v:<skill> mention found: the plugin-skill scan is vacuous for $c76_v)"
done
if [ -n "$c76_ctl_bad" ]; then
  ko "76: CONTROL failed (a stale cct:commit must be flagged in a doc, repo skill, plugin or template and ignored in history, reports, plans and skills/sync-template/old-names.sh only):$c76_ctl_bad"
elif [ -z "$c76_bad" ]; then
  ok "76: every cct:<agent> mentioned exists in agents/ ($c76_n distinct cct: mentions seen), every <lang>-tools:<lang>-coder in plugins/ ($c76_pn), every <plugin>:<skill> in plugins/<plugin>/skills/ ($c76_hn distinct, every plugin with skills); docs, mcp-servers, .claude/skills and plugins scanned; control fires"
else
  ko "76: unknown agents or skills: $c76_bad"
fi

# ---------------------------------------------------------------------------
# Check 77 (v5.0 fix round 1): every `claude-code-toolkit#vX.Y.Z` pin literal in the user-facing docs
# equals v + VERSION line 1 (a stale pin installs the previous release). docs/plans and CHANGELOG are
# history and are not scanned. At least one pin must be found, else the scan is vacuous.
# ---------------------------------------------------------------------------
c77_want="v$(head -1 VERSION | tr -d '\r')"
c77_pins=$(grep -rhoE 'claude-code-toolkit#v[0-9][0-9A-Za-z.+-]*' README.md docs/*.md user-level-reference/README.md scripts/install-user-level-linux.sh 2>/dev/null)
c77_n=$(printf '%s\n' "$c77_pins" | grep -c .)
c77_bad=$(printf '%s\n' "$c77_pins" | grep . | sort -u | grep -vxF "claude-code-toolkit#$c77_want")
if [ "$c77_n" -lt 1 ]; then ko "77: no claude-code-toolkit#v pin literal found in README.md/docs (the check would pass vacuously)"
elif [ -n "$c77_bad" ]; then ko "77: pin literal(s) not equal to $c77_want: $(printf '%s' "$c77_bad" | tr '\n' ' ')"
else ok "77: all $c77_n pin literal(s) in README.md/docs equal $c77_want (= VERSION)"; fi

# ---------------------------------------------------------------------------
# Check 78 (v5.2): every variant's .gitattributes ends with the PROJECT-CUSTOM region as the
# last two lines (`# <!-- PROJECT-CUSTOM:BEGIN -->`, `# <!-- PROJECT-CUSTOM:END -->`, nothing
# between), and the six files are byte-identical. Check 25 covers AGENT_TEAM.md only.
# ---------------------------------------------------------------------------
c78_files=$(ls templates/*/.gitattributes 2>/dev/null)
c78_n=$(printf '%s\n' "$c78_files" | grep -c .)
c78_bad=""
for f in $c78_files; do
  if [ "$(tail -n 2 "$f" | head -n 1)" != "# <!-- PROJECT-CUSTOM:BEGIN -->" ] \
     || [ "$(tail -n 1 "$f")" != "# <!-- PROJECT-CUSTOM:END -->" ]; then
    c78_bad="$c78_bad $f"
  fi
done
c78_uniq=$(for f in $c78_files; do cksum < "$f"; done | sort -u | grep -c .)
if [ "$c78_n" -ne 6 ]; then ko "78: expected 6 variant .gitattributes, found $c78_n"
elif [ -n "$c78_bad" ]; then ko "78: .gitattributes does not end with the BEGIN/END marker pair in:$c78_bad"
elif [ "$c78_uniq" -ne 1 ]; then ko "78: the six variant .gitattributes are not byte-identical"
else ok "78: all 6 variant .gitattributes end with the PROJECT-CUSTOM marker pair and are byte-identical"; fi

# ---------------------------------------------------------------------------
# Check 79 (v6.1 S3): no hooks.json registration starts a bare
# 'exec bash ' (it must be exec "${BASH:-bash}": the bash that is running the hook, not a PATH lookup).
# Two-sided: a copy of hooks.json with one bare 'exec bash' must be flagged; the real file must not be.
# ---------------------------------------------------------------------------
c79_tmp=$(mktemp -d)
{ cat hooks/hooks.json; echo '"command": "f=x; exec bash \"$f\" y"'; } > "$c79_tmp/hooks.json"
c79_ctl=$(grep -c 'exec bash ' "$c79_tmp/hooks.json")
c79_real=$(grep -c 'exec bash ' hooks/hooks.json)
rm -rf "$c79_tmp"
if [ "$c79_ctl" -lt 1 ]; then ko "79: CONTROL failed (a copy with a bare 'exec bash' was not flagged)"
elif [ "$c79_real" -ne 0 ]; then ko "79: $c79_real hooks.json registration(s) start a bare 'exec bash '"
else ok "79: no hooks.json registration starts a bare 'exec bash '"; fi

# ---------------------------------------------------------------------------
# Check 80 (v6.1): every plugins/*/.mcp.json pins ONE tagged mcp-dev-servers commit (v0.4.0), runs it with uvx,
# names its own script, is listed in the marketplace at ./plugins/<dir>, and its plugin.json description names uv.
# Two-sided: fixtures with a wrong SHA, a wrong script name and a description without uv must each be flagged.
# v7.0.0: only the plugin folders that hold a .mcp.json are MCP plugins (java-tools ships an agent and no server);
# the control mutates the first of those, and the expected count stays 6.
# ---------------------------------------------------------------------------
C80_SHA=0a20b97dd42733c629e369e16f4e79af81f93d47
# prints the plugin count, then one line per problem, for the tree rooted at $1
c80_eval() {
  node -e 'const fs=require("fs"),path=require("path");const r=process.argv[1],sha=process.argv[2];
const pd=path.join(r,"plugins");const dirs=fs.existsSync(pd)?fs.readdirSync(pd).sort().filter(d=>fs.existsSync(path.join(pd,d,".mcp.json"))):[];
let mk={plugins:[]};try{mk=JSON.parse(fs.readFileSync(path.join(r,".claude-plugin/marketplace.json"),"utf8"));}catch(e){}
const out=[];
for(const d of dirs){
  try{
    const m=JSON.parse(fs.readFileSync(path.join(pd,d,".mcp.json"),"utf8")).mcpServers[d];
    if(!m||m.command!=="uvx")out.push(d+": command is not uvx");
    else{const a=m.args||[];
      if(!String(a[1]||"").endsWith("@"+sha))out.push(d+": args[1] does not end @"+sha);
      if(a[2]!=="mcp-"+d)out.push(d+": args[2] is not mcp-"+d);}
    const desc=JSON.parse(fs.readFileSync(path.join(pd,d,".claude-plugin/plugin.json"),"utf8")).description||"";
    if(!/\buv\b/.test(desc))out.push(d+": plugin.json description does not name uv");
  }catch(e){out.push(d+": unreadable ("+e.message+")");}
  const e=(mk.plugins||[]).filter(x=>x.name===d&&x.source==="./plugins/"+d);
  if(e.length!==1)out.push(d+": marketplace lacks source ./plugins/"+d);
}
process.stdout.write(dirs.length+"\n"+out.join("\n"));' "$1" "$C80_SHA" 2>/dev/null
}
c80_real=$(c80_eval .)
c80_n=$(printf '%s\n' "$c80_real" | head -1)
c80_probs=$(printf '%s\n' "$c80_real" | tail -n +2)
c80_tmp=$(mktemp -d)
c80_ctl_ok=1
c80_first=$(for c80_d in plugins/*/; do [ -f "${c80_d}.mcp.json" ] && basename "$c80_d"; done | head -1)
if [ -z "$c80_first" ]; then c80_ctl_ok=0; else
  for c80_mut in sha name desc; do
    rm -rf "$c80_tmp/t"; mkdir -p "$c80_tmp/t/.claude-plugin"
    cp .claude-plugin/marketplace.json "$c80_tmp/t/.claude-plugin/"; cp -r plugins "$c80_tmp/t/"
    case $c80_mut in
      sha)  sed -i "s/$C80_SHA/ffffffffffffffffffffffffffffffffffffffff/" "$c80_tmp/t/plugins/$c80_first/.mcp.json" ;;
      name) sed -i "s/\"mcp-$c80_first\"/\"mcp-wrong\"/" "$c80_tmp/t/plugins/$c80_first/.mcp.json" ;;
      desc) sed -i 's/"description": *"[^"]*"/"description": "no package runner named here"/' "$c80_tmp/t/plugins/$c80_first/.claude-plugin/plugin.json" ;;
    esac
    [ -n "$(c80_eval "$c80_tmp/t" | tail -n +2)" ] || c80_ctl_ok=0
  done
fi
rm -rf "$c80_tmp"
if [ "$c80_ctl_ok" -ne 1 ]; then ko "80: CONTROL failed (a wrong SHA, a wrong script name or a description without uv was not flagged, or no plugins exist)"
elif [ "$c80_n" -ne 6 ]; then ko "80: expected 6 plugins/*, found $c80_n"
elif [ -n "$c80_probs" ]; then ko "80: sub-plugin pin problems: $(printf '%s' "$c80_probs" | tr '\n' ';')"
else ok "80: all 6 sub-plugins run uvx pinned to mcp-dev-servers@${C80_SHA:0:7}, own script, listed in the marketplace, description names uv; controls fire"; fi

# ---------------------------------------------------------------------------
# 81: every mcp-dev-servers tool rule has its plugin-form twin. The six servers also ship as plugins
# whose tools are named mcp__plugin_<n>_<n>__X; a rule that names only one form silently misses the other.
# Unit = one matcher string | one permissions list (allow, deny separately) | one agent `tools:` line.
# In each unit the old-form and plugin-form names occur together, or neither does.
# Two-sided: an allow-only twin, a deny-only twin, a matcher and a tools: line without the twin must each be flagged.
# ---------------------------------------------------------------------------
c81_eval() {
  node -e 'const fs=require("fs"),path=require("path");const r=process.argv[1];const out=[];
const N="(git|github|dotnet|ollama|rust|python)";
const oldRe=new RegExp("^mcp__"+N+"-tools__(.+)$"),newRe=new RegExp("^mcp__plugin_"+N+"-tools_"+N+"-tools__(.+)$");
function unit(label,items){const o=new Set(),n=new Set();
  for(const raw of items){const s=String(raw).trim();let m=s.match(oldRe);if(m)o.add(m[1]+"/"+m[2]);
    m=s.match(newRe);if(m&&m[1]===m[2])n.add(m[1]+"/"+m[3]);}
  for(const k of o)if(!n.has(k))out.push(label+": "+k+" lacks its plugin-form twin");
  for(const k of n)if(!o.has(k))out.push(label+": "+k+" lacks its old-form twin");}
function rd(f){try{return JSON.parse(fs.readFileSync(path.join(r,f),"utf8"));}catch(e){out.push(f+": unreadable");return null;}}
function settings(f){const j=rd(f);if(!j)return;
  for(const k of ["allow","deny"])if(j.permissions&&j.permissions[k])unit(f+" "+k,j.permissions[k]);
  for(const ev of Object.values(j.hooks||{}))for(const e of ev)if(e.matcher)unit(f+" matcher",e.matcher.split("|"));}
settings(".claude/settings.json");settings("user-level-reference/settings.json");
const td=path.join(r,"templates");if(fs.existsSync(td))for(const v of fs.readdirSync(td).sort())if(fs.existsSync(path.join(td,v,".claude/settings.json")))settings("templates/"+v+"/.claude/settings.json");
const hj=rd("hooks/hooks.json");
if(hj)for(const ev of Object.values(hj.hooks||{}))for(const e of ev)if(e.matcher)unit("hooks/hooks.json matcher",e.matcher.split("|"));
const ad=path.join(r,"agents");if(fs.existsSync(ad))for(const f of fs.readdirSync(ad).sort()){
  const m=fs.readFileSync(path.join(ad,f),"utf8").match(/^tools:(.*)$/m);if(m)unit("agents/"+f+" tools",m[1].split(","));}
process.stdout.write(out.join("\n"));' "$1" 2>/dev/null
}
c81_real=$(c81_eval .)
c81_tmp=$(mktemp -d)
c81_ctl_ok=1
for c81_mut in none allow deny matcher tools; do
  rm -rf "$c81_tmp/t"; mkdir -p "$c81_tmp/t/.claude" "$c81_tmp/t/hooks" "$c81_tmp/t/agents"
  cp .claude/settings.json "$c81_tmp/t/.claude/"; cp hooks/hooks.json "$c81_tmp/t/hooks/"; cp agents/coder.md "$c81_tmp/t/agents/"
  mkdir -p "$c81_tmp/t/user-level-reference"; cp user-level-reference/settings.json "$c81_tmp/t/user-level-reference/"
  mkdir -p "$c81_tmp/t/templates/general/.claude"; cp templates/general/.claude/settings.json "$c81_tmp/t/templates/general/.claude/"
  case $c81_mut in
    allow)   sed -i '/"mcp__plugin_github-tools_github-tools__\*"/d' "$c81_tmp/t/user-level-reference/settings.json" ;;
    deny)    sed -i '/"mcp__plugin_git-tools_git-tools__git_push"/d' "$c81_tmp/t/templates/general/.claude/settings.json" ;;
    matcher) sed -i 's/|mcp__plugin_github-tools_github-tools__github_pr_auto_merge//' "$c81_tmp/t/hooks/hooks.json" ;;
    tools)   sed -i '/^tools:/s/, mcp__plugin_github-tools_github-tools__gh_repo_from_origin//' "$c81_tmp/t/agents/coder.md" ;;
  esac
  c81_out=$(c81_eval "$c81_tmp/t")
  if [ "$c81_mut" = none ]; then
    [ -z "$c81_out" ] || { c81_ctl_ok=0; echo "  81: the unmutated fixture reported: $c81_out" >&2; }
  else
    case $c81_out in *"lacks its"*) ;; *) c81_ctl_ok=0; echo "  81: control '$c81_mut' was not flagged for the right reason: $c81_out" >&2 ;; esac
  fi
done
rm -rf "$c81_tmp"
if [ "$c81_ctl_ok" -ne 1 ]; then ko "81: CONTROL failed (an allow-only, deny-only, matcher or tools: mutation was not flagged)"
elif [ -n "$c81_real" ]; then ko "81: rules without their twin: $(printf '%s' "$c81_real" | tr '\n' ';')"
else ok "81: every mcp-dev-servers tool rule has its plugin-form twin; controls fire"; fi

# ---------------------------------------------------------------------------
# Check 82 -- the repo-local /self-review command (design 2026-11-19):
#   (a) scripts/self-review-count.py --self-test passes (a missing python3 is a
#       failure, never a skip -- check 66's posture);
#   (b) .claude/skills/self-review/SKILL.md is TRACKED (the .gitignore
#       re-include is what lets it be) and carries `disable-model-invocation: true`;
#   (c) skills/self-review does not exist -- the command must never ship in the
#       plugin;
#   (d) the command's SKILL.md, its docs and the counter's fixtures name no real
#       machine or path (the public-repo rule).
# Each predicate is a small function the real run and its control both call;
# the control builds a violating copy in a temp dir and requires the predicate
# to report it, so a predicate that matches nothing goes red instead of green.
# ---------------------------------------------------------------------------
note "Check 82: /self-review command (self-test, tracked + not model-invocable, not shipped, generic)"
c82_untracked()    { [ -z "$(git ls-files "$1" 2>/dev/null)" ]; }                   # 0 = violation
c82_flag_missing() { ! grep -qx 'disable-model-invocation: true' "$1" 2>/dev/null; } # 0 = violation
c82_ships()        { [ -e "$1/skills/self-review" ]; }                               # 0 = violation
c82_banned()       { grep -rIlF -e 'G:/' -e '/home/darknite' -e 'agent-host' -e 'cc-toolkit-windows' "$@" 2>/dev/null; }  # prints violators
c82_skill=.claude/skills/self-review/SKILL.md
if ! python3 -c 'import sys' >/dev/null 2>&1; then
  ko "check 82 (a): python3 is not usable here -- the self-review counter's self-test cannot run (python3 is a toolkit prerequisite, see server/install.sh)"
elif c82_out=$(python3 scripts/self-review-count.py --self-test 2>&1); then
  ok "check 82 (a): $(printf '%s' "$c82_out" | tail -1)"
else
  ko "check 82 (a): scripts/self-review-count.py --self-test failed: $(printf '%s' "$c82_out" | head -3 | tr '\n' ' ')"
fi
c82_tmp=$(mktemp -d)
# (b)
printf -- '---\nname: self-review\n---\n' > "$c82_tmp/SKILL.md"
if c82_untracked "$c82_skill"; then
  ko "check 82 (b): $c82_skill is not tracked (is the three-line re-include in .gitignore: !/.claude/skills/, /.claude/skills/*, !/.claude/skills/self-review/?)"
elif c82_flag_missing "$c82_skill"; then
  ko "check 82 (b): $c82_skill lacks 'disable-model-invocation: true'"
elif ! c82_flag_missing "$c82_tmp/SKILL.md" || ! c82_untracked .claude/skills/self-review/NO-SUCH-FILE.md; then
  ko "check 82 (b) control: a SKILL.md without the flag, or an untracked path inside the repo, was NOT reported -- the predicate is vacuous"
else
  ok "check 82 (b): the command is tracked and not model-invocable; control fires"
fi
# (c)
mkdir -p "$c82_tmp/c/skills/self-review"
if c82_ships .; then
  ko "check 82 (c): skills/self-review exists -- the repo-local command must not ship in the plugin"
elif ! c82_ships "$c82_tmp/c"; then
  ko "check 82 (c) control: a skills/self-review directory was NOT reported -- the predicate is vacuous"
else
  ok "check 82 (c): skills/self-review does not exist; control fires"
fi
# (d)
c82_targets="$c82_skill docs/self-review/README.md scripts/fixtures/self-review scripts/self-review-count.py"
mkdir -p "$c82_tmp/d"; c82_n=0
for c82_s in 'G:/' '/home/darknite' 'agent-host' 'cc-toolkit-windows'; do
  c82_n=$((c82_n + 1)); printf 'see %s here\n' "$c82_s" > "$c82_tmp/d/f$c82_n.md"
done
c82_missing=""
for c82_t in $c82_targets; do [ -e "$c82_t" ] || c82_missing="$c82_missing $c82_t"; done
if [ -n "$c82_missing" ]; then
  ko "check 82 (d): scan target(s) missing, nothing was scanned:$c82_missing"
else
  # shellcheck disable=SC2086
  c82_hits=$(c82_banned $c82_targets)
  if [ -n "$c82_hits" ]; then
    ko "check 82 (d): a real machine or path is named in: $(printf '%s' "$c82_hits" | tr '\n' ' ')"
  elif [ "$(c82_banned "$c82_tmp/d" | wc -l | tr -d ' ')" -ne 4 ]; then
    ko "check 82 (d) control: the four planted banned strings (one file each) were NOT all reported -- a pattern is vacuous"
  else
    ok "check 82 (d): the command, its docs and fixtures name no real machine or path; control fires on all four patterns"
  fi
fi
rm -rf "${c82_tmp:?}"

# ---------------------------------------------------------------------------
# Check 83 -- onFailure on the fail-closed guard registrations (self-review item 2;
# Claude Code 2.1.295 / 2.1.329): a hook that fails to start, exits other than 0
# or 2, or times out lets the action go ahead unless the handler says
# "onFailure": "block". Polarity is per hook: the fail-closed guards must carry
# it, every other handler (advisory, fail-open by design, SessionStart,
# PostToolUse, Stop, SubagentStop) must not. The guard set is keyed by the name
# found in the command string; the expected counts stop a removed handler from
# passing vacuously. Scanned: the plugin hooks/hooks.json, the repo
# .claude/settings.json, and templates/general/.claude/settings.json, whose one
# guard is the inline plugin-off guard (keyed by its refusal text; the other five
# variants are byte-identical to it, which another check asserts). Controls: a copy
# with the key removed from gate-before-merge, a copy with it added to
# deny-hang-shapes, and a template copy with it removed from the plugin-off guard,
# must each be flagged.
# ---------------------------------------------------------------------------
note "Check 83: onFailure block on the fail-closed guard registrations (and only those)"
C83_JS='const fs = require("fs");
const [mode, file, out, target, op] = process.argv.slice(1);
const d = JSON.parse(fs.readFileSync(file, "utf8"));
const G = /(dispatch\.sh|deny-secret-reads|deny-claude-md-writes|gate-before-merge|pre-commit-test|no-push-main|backlog-item-check|the cct plugin is not active)/;
let guards = 0; const bad = [];
for (const ev of Object.keys(d.hooks || {}))
  for (const g of d.hooks[ev])
    for (const h of g.hooks) {
      const cmd = String(h.command || "");
      if (mode === "mutate") {
        if (cmd.includes(target)) { if (op === "add") h.onFailure = "block"; else delete h.onFailure; }
        continue;
      }
      const isG = G.test(cmd);
      if (isG) guards++;
      if (isG && ev !== "PreToolUse") bad.push(ev + ": guard outside PreToolUse: " + cmd.slice(0, 60));
      else if (isG && h.onFailure !== "block") bad.push(ev + "/" + (g.matcher || "") + ": guard without onFailure block: " + G.exec(cmd)[1]);
      else if (!isG && h.onFailure !== undefined) bad.push(ev + "/" + (g.matcher || "") + ": non-guard handler carries onFailure: " + cmd.slice(0, 60));
    }
if (mode === "mutate") { fs.writeFileSync(out, JSON.stringify(d, null, 2)); }
else { console.log(guards); for (const b of bad) console.log(b); }'
c83_scan() { node -e "$C83_JS" scan "$1"; }                    # line 1 = guard count, then one line per violation
c83_mut()  { node -e "$C83_JS" mutate "$1" "$2" "$3" "$4"; }   # file out target add|del
c83_tmp=$(mktemp -d)
if ! command -v node >/dev/null 2>&1; then
  ko "check 83: node is not available -- the onFailure scan cannot run"
else
  c83_fail=0
  for c83_pair in "hooks/hooks.json 8" ".claude/settings.json 8" "templates/general/.claude/settings.json 1"; do
    c83_f=${c83_pair% *}; c83_want=${c83_pair#* }
    c83_res=$(c83_scan "$c83_f" 2>&1)
    c83_n=$(printf '%s\n' "$c83_res" | head -1)
    c83_v=$(printf '%s\n' "$c83_res" | tail -n +2)
    if [ "$c83_n" != "$c83_want" ]; then
      ko "check 83: $c83_f has $c83_n fail-closed guard handlers, expected $c83_want (a guard was added, removed or renamed)"; c83_fail=1
    elif [ -n "$c83_v" ]; then
      ko "check 83: $c83_f: $(printf '%s' "$c83_v" | tr '\n' ' ')"; c83_fail=1
    fi
  done
  c83_mut .claude/settings.json "$c83_tmp/a.json" gate-before-merge del
  c83_mut .claude/settings.json "$c83_tmp/b.json" deny-hang-shapes add
  if ! c83_scan "$c83_tmp/a.json" | tail -n +2 | grep -q 'gate-before-merge'; then
    ko "check 83 control: a copy without onFailure on gate-before-merge was NOT flagged -- the predicate is vacuous"; c83_fail=1
  fi
  if ! c83_scan "$c83_tmp/b.json" | tail -n +2 | grep -q 'non-guard handler'; then
    ko "check 83 control: a copy with onFailure on deny-hang-shapes was NOT flagged -- the predicate is vacuous"; c83_fail=1
  fi
  c83_mut templates/general/.claude/settings.json "$c83_tmp/c.json" "the cct plugin is not active" del
  if ! c83_scan "$c83_tmp/c.json" | tail -n +2 | grep -q 'guard without onFailure block: the cct plugin is not active'; then
    ko "check 83 control: a template copy without onFailure on the plugin-off guard was NOT flagged -- the predicate is vacuous"; c83_fail=1
  fi
  if [ "$c83_fail" -eq 0 ]; then
    ok "check 83: the 8 plugin, the 8 repo and the template plugin-off fail-closed guard handlers carry onFailure block, no other handler does; all three controls fire"
  fi
fi
rm -rf "${c83_tmp:?}"

# ---------------------------------------------------------------------------
# Check 84 (v7.0.0, model ladder): hooks/agent-result-notes.sh -- the step-up note -- is registered exactly once, as
# PostToolUse with matcher Agent, through run-hook.sh, and carries NO onFailure. It is advisory (class project,
# polarity open): a hook that failed to start must let the spawn's result through, and onFailure block would turn a
# broken note into a blocked Agent result. Check 83 flags a non-guard onFailure too; this one also pins WHERE the
# hook is registered, which no other check does (check 71 pins the name, not the event). Control: a copy with
# "onFailure": "block" added to that handler is flagged.
# ---------------------------------------------------------------------------
note "Check 84: agent-result-notes is registered as PostToolUse Agent, once, without onFailure"
C84_JS='const d = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
const R = /^bash "\$\{CLAUDE_PLUGIN_ROOT\}\/hooks\/run-hook\.sh" agent-result-notes$/;
let n = 0; const bad = [];
for (const ev of Object.keys(d.hooks || {}))
  for (const g of d.hooks[ev])
    for (const h of g.hooks) {
      if (!R.test(String(h.command || ""))) continue;
      n++;
      if (ev !== "PostToolUse" || g.matcher !== "Agent") bad.push("registered under " + ev + "/" + (g.matcher || "") + ", not PostToolUse/Agent");
      if (h.onFailure !== undefined) bad.push("carries onFailure " + JSON.stringify(h.onFailure));
    }
if (n !== 1) bad.push("registered " + n + " times, expected 1");
console.log(bad.join("; "));'
c84_tmp=$(mktemp -d)
if ! command -v node >/dev/null 2>&1; then
  ko "check 84: node is not available -- the registration scan cannot run"
else
  c84_v=$(node -e "$C84_JS" hooks/hooks.json 2>&1)
  c83_mut hooks/hooks.json "$c84_tmp/a.json" agent-result-notes add
  c84_ctl=$(node -e "$C84_JS" "$c84_tmp/a.json" 2>&1)
  if [ -n "$c84_v" ]; then
    ko "check 84: hooks/hooks.json: $c84_v"
  elif ! printf '%s' "$c84_ctl" | grep -q 'carries onFailure'; then
    ko "check 84 control: a copy with onFailure block added to agent-result-notes was NOT flagged -- the predicate is vacuous"
  else
    ok "check 84: agent-result-notes is registered once as PostToolUse Agent with no onFailure; the control (onFailure block added) is flagged"
  fi
fi
rm -rf "${c84_tmp:?}"

# ---------------------------------------------------------------------------
# Check 85 (v7.0.0, backlog discipline): the backlog shape ships.
#   (a) the six templates' PROJECT_STATE.md and this repo's root PROJECT_STATE.md carry, under "## Backlog", the
#       three subsections "### Untriaged", "### Ranked", "### Done", in that order and nothing else at ### level;
#   (b) templates/general/AGENT_TEAM.md carries the "## Backlog" heading, the rules the item check
#       (hooks/backlog-item-check.sh) enforces (items, the docs line), the clean-up after a merge, and the goal item, done-needs-evidence and website-merge rules (B-44);
#   (d) skills/sync-template/SKILL.md does not tell a sync to create its PR with "gh pr create --fill" -- a
#       generated body has no "Item: none" line, so the item check would refuse every sync PR; and its
#       "gh pr create" lines name at least one --body-file, none of whose arguments holds a $ or a ~ (the item check
#       refuses a body-file path it cannot resolve, so a "${TMPDIR:-/tmp}/..." path is refused on every sync PR);
#       and it gives the sync PR the line "Docs: none, template sync" (v7.6.0, the docs answer);
#   (e) controls: a temp copy of a template without "### Ranked" is reported, so (a) cannot pass vacuously; a temp
#       copy of the skill with a "$TMPDIR" body-file path is reported, so the (d) path test cannot either.
# ---------------------------------------------------------------------------
note "Check 85: backlog shape -- PROJECT_STATE.md subsections, AGENT_TEAM.md rules, sync PR without --fill, plain --body-file"
c85_bfs() { # <file> -> the --body-file arguments on its "gh pr create" lines, one per line
  grep 'gh pr create' "$1" | grep -o -e '--body-file[= ][^ ]*'
}
c85_shape() { # <file> -> prints the ### headings under "## Backlog", joined by "|"
  awk '/^## /{in_b = ($0 == "## Backlog"); next} in_b && /^### /{printf "%s%s", sep, $0; sep="|"}' "$1"
}
c85_want="### Untriaged|### Ranked|### Done"
c85_fail=0
for c85_f in $(for v in $VARIANTS; do echo "templates/$v/PROJECT_STATE.md"; done) PROJECT_STATE.md; do
  if [ ! -f "$c85_f" ]; then
    ko "check 85 (a): $c85_f is missing"; c85_fail=1
  elif [ "$(c85_shape "$c85_f")" != "$c85_want" ]; then
    ko "check 85 (a): $c85_f has Backlog subsections '$(c85_shape "$c85_f")', expected '$c85_want'"; c85_fail=1
  fi
done
for c85_s in '^## Backlog$' 'Before picking the next task, groom the backlog' 'One item = one pull request' 'Grooming lands on the trunk before any helper starts' 'Goal: <short title>' 'Done needs evidence' 'merge made on the website' 'cct-clean --do' 'Docs: none, <reason>'; do
  if ! grep -q -- "$c85_s" templates/general/AGENT_TEAM.md; then
    ko "check 85 (b): templates/general/AGENT_TEAM.md lacks '$c85_s'"; c85_fail=1
  fi
done
if grep -q 'gh pr create --fill' skills/sync-template/SKILL.md; then
  ko "check 85 (d): skills/sync-template/SKILL.md still creates the sync PR with 'gh pr create --fill' (use --body-file with an 'Item: none' line)"; c85_fail=1
fi
if ! grep -q 'Docs: none, template sync' skills/sync-template/SKILL.md; then
  ko "check 85 (d): skills/sync-template/SKILL.md gives the sync PR no 'Docs: none, template sync' line"; c85_fail=1
fi
if [ -z "$(c85_bfs skills/sync-template/SKILL.md)" ]; then
  ko "check 85 (d): skills/sync-template/SKILL.md has no 'gh pr create ... --body-file' line"; c85_fail=1
elif c85_bfs skills/sync-template/SKILL.md | grep -q '[$~]'; then
  ko "check 85 (d): skills/sync-template/SKILL.md passes --body-file a path holding a \$ or ~ ($(c85_bfs skills/sync-template/SKILL.md | grep '[$~]' | head -1)); the item check refuses it: pass a plain absolute path"; c85_fail=1
fi
c85_tmp=$(mktemp -d)
grep -v '^### Ranked' templates/general/PROJECT_STATE.md > "$c85_tmp/PROJECT_STATE.md"
if [ "$(c85_shape "$c85_tmp/PROJECT_STATE.md")" = "$c85_want" ]; then
  ko "check 85 control: a copy without '### Ranked' was NOT reported -- the shape predicate is vacuous"; c85_fail=1
fi
{ cat skills/sync-template/SKILL.md; printf '%s\n' 'gh pr create --body-file "$TMPDIR/sync-pr-body.md"'; } > "$c85_tmp/SKILL.md"
if ! c85_bfs "$c85_tmp/SKILL.md" | grep -q '[$~]'; then
  ko "check 85 control: a skill copy with a \$TMPDIR body-file path was NOT reported -- the (d) path test is vacuous"; c85_fail=1
fi
rm -rf "${c85_tmp:?}"
[ "$c85_fail" -eq 0 ] && ok "check 85: 7 PROJECT_STATE.md carry Untriaged/Ranked/Done in order, AGENT_TEAM.md carries the backlog rules, the sync skill does not use --fill and passes --body-file plain paths; both controls fire"

# ---------------------------------------------------------------------------
# Check 87 (v7.0.0, agent type table): the table in hooks/lib/agent-model.sh (am_table) is pinned, both ways, to the
# agent files' frontmatter. Every agent file (agents/*.md as cct:<name>, plugins/<plugin>/agents/*.md as
# <plugin>:<name>) must be a row whose model, effort and pipeline equal its frontmatter, and every row must name a
# file. A row that drifts from its file would make the model floor, the step-up note and the contract gate answer
# for an agent that is not the one that runs; an agent without a row is silent on all three. Control: a copy of the
# agent tree with one frontmatter value edited (model, effort, then pipeline) must be flagged each time.
# ---------------------------------------------------------------------------
c87_eval() { # <root> -> one PROBLEM line per disagreement, then "COUNT <files>|<rows>"; the table is always the real lib
  ( . hooks/lib/agent-model.sh
    r=$1; nf=0; nr=0; seen=" "
    for f in "$r"/agents/*.md "$r"/plugins/*/agents/*.md; do
      [ -f "$f" ] || continue
      nf=$((nf + 1))
      case "$f" in "$r"/plugins/*) p=${f#"$r"/plugins/}; p=${p%%/*} ;; *) p=cct ;; esac
      t="$p:$(am_fm "$f" name)"; seen="$seen$t "
      if ! am_table "$t"; then printf 'PROBLEM %s: no row in the table\n' "$t"; continue; fi
      [ "$AM_T_MODEL" = "$(am_fm "$f" model)" ]    || printf 'PROBLEM %s: model %s != file %s\n' "$t" "$AM_T_MODEL" "$(am_fm "$f" model)"
      [ "$AM_T_EFFORT" = "$(am_fm "$f" effort)" ]  || printf 'PROBLEM %s: effort %s != file %s\n' "$t" "$AM_T_EFFORT" "$(am_fm "$f" effort)"
      [ "$AM_T_PIPE" = "$(am_fm "$f" pipeline)" ]  || printf 'PROBLEM %s: pipeline %s != file %s\n' "$t" "$AM_T_PIPE" "$(am_fm "$f" pipeline)"
    done
    for t in $(grep -oE '^    [A-Za-z][A-Za-z0-9-]*:[A-Za-z][A-Za-z0-9-]*\)' hooks/lib/agent-model.sh | tr -d ' )'); do
      nr=$((nr + 1))
      case "$seen" in *" $t "*) ;; *) printf 'PROBLEM %s: a row with no agent file\n' "$t" ;; esac
    done
    printf 'COUNT %s|%s\n' "$nf" "$nr"
  )
}
c87_real=$(c87_eval .)
c87_probs=$(printf '%s\n' "$c87_real" | grep '^PROBLEM' | sed 's/^PROBLEM //' | tr '\n' ';')
c87_counts=$(printf '%s\n' "$c87_real" | sed -n 's/^COUNT //p')
c87_tmp=$(mktemp -d)
c87_ctl_ok=1
for c87_mut in model effort pipeline delete extra; do
  rm -rf "$c87_tmp/t"; mkdir -p "$c87_tmp/t"; cp -r agents "$c87_tmp/t/"; cp -r plugins "$c87_tmp/t/"
  case $c87_mut in
    model)    sed -i 's/^model: sonnet$/model: opus/' "$c87_tmp/t/plugins/dotnet-tools/agents/dotnet-coder.md" ;;
    effort)   sed -i 's/^effort: medium$/effort: high/' "$c87_tmp/t/agents/coder.md" ;;
    pipeline) sed -i 's/^pipeline: true$/pipeline: notify/' "$c87_tmp/t/plugins/java-tools/agents/java-coder.md" ;;
    delete)   rm "$c87_tmp/t/plugins/rust-tools/agents/rust-coder.md" ;;
    extra)    sed "s/^name: java-coder$/name: java-extra/" "$c87_tmp/t/plugins/java-tools/agents/java-coder.md" > "$c87_tmp/t/plugins/java-tools/agents/java-extra.md" ;;
  esac
  c87_one=$(c87_eval "$c87_tmp/t" | grep -c '^PROBLEM')
  [ "$c87_one" -ge 1 ] || c87_ctl_ok=0
done
rm -rf "$c87_tmp"
if [ "$c87_ctl_ok" -ne 1 ]; then ko "check 87: CONTROL failed (an edited model, effort or pipeline value, a deleted agent file, or an agent file with no row was not flagged)"
elif [ "$c87_counts" != "10|10" ]; then ko "check 87: expected 10 agent files and 10 table rows, got files|rows '$c87_counts' (a new agent needs a row in am_table, and this count)"
elif [ -n "$c87_probs" ]; then ko "check 87: the agent type table and the agent files disagree: $c87_probs"
else ok "check 87: all 10 agent type table rows equal their agent file's model, effort and pipeline, and every agent file is a row; control fires on model, effort, pipeline, a deleted file and a file without a row"; fi

# ---------------------------------------------------------------------------
# Check 88 (v7.0.0, slim core): pinned plugin copies. A plugin's hooks can only rely on files inside that plugin, so every
# plugin that ships hooks (plugins/*/hooks/hooks.json) carries its OWN copy of cct's run-hook.sh and of the hooks/lib files its
# hooks use. Each copy must be byte-identical to the original in hooks/ -- the way the six templates are pinned -- so a fix to
# the original cannot leave a stale copy behind. The one exception is lib/hook-class.sh, whose class-table DATA lines
# (`name|name)  cls=...; pol=... ;;`; each plugin lists only its own hooks, and check 74 pins that table to the plugin's hooks.json)
# are left out of the comparison: the rest -- `case`, the `*) return 1 ;;` default arm, `esac`, hc_skip -- must be identical.
# Every plugin with hooks must also carry, on its own, run-hook.sh, lib/hook-class.sh, lib/json.sh and every lib its scripts name.
# TWO-SIDED: a copy with one changed byte, a hook-class.sh copy with a changed hc_skip line, a default arm changed to
# `return 0` or an added `*) cls=machine; pol=open` arm, and a plugin without lib/json.sh, are flagged; a plugin without
# run-hook.sh prints exactly one PROBLEM line; a hook-class.sh copy with a changed TABLE line is not flagged.
# ---------------------------------------------------------------------------
echo
note "Check 88: pinned plugin copies (run-hook.sh and hooks/lib/*.sh in every plugin with hooks equal cct's; hook-class.sh outside its table)"
c88_strip() { sed -E '/^[[:space:]]*[a-z0-9-]+(\|[a-z0-9-]+)*\)[[:space:]]+cls=[a-z]+; pol=[a-z]+ ;;$/d' "$1" > "$2"; } # <hook-class.sh> <out>: the file without its class-table DATA lines; `case`, the `*) return 1 ;;` default arm and `esac` stay compared, so a copy that fails open on unknown names is flagged
c88_eval() { # <tree root> -> one PROBLEM line per copy that differs, then "COUNT <plugins>|<files compared>"
  c88_np=0; c88_nf=0
  for c88_d in "$1"/plugins/*/hooks; do
    [ -f "$c88_d/hooks.json" ] || continue
    c88_np=$((c88_np + 1))
    # per plugin (not a global floor): run-hook.sh, hook-class.sh and json.sh at least, plus every lib a script of the plugin names
    for c88_r in $( { printf '%s\n' run-hook.sh lib/hook-class.sh lib/json.sh; grep -ohE 'lib/[A-Za-z0-9_-]+\.sh' "$c88_d"/*.sh 2>/dev/null; } | sort -u); do
      [ -f "$c88_d/$c88_r" ] || echo "PROBLEM ${c88_d#$1/}/$c88_r is missing (every plugin with hooks carries it)"
    done
    for c88_f in "$c88_d/run-hook.sh" "$c88_d"/lib/*.sh; do
      [ -f "$c88_f" ] || continue # a missing file was flagged once by the loop above
      c88_rel=${c88_f#$c88_d/}; c88_nf=$((c88_nf + 1))
      if [ "$c88_rel" = lib/hook-class.sh ]; then
        c88_strip "$c88_f" "$c88_tmp/cp.txt"; c88_strip "$1/hooks/$c88_rel" "$c88_tmp/orig.txt"
        cmp -s "$c88_tmp/cp.txt" "$c88_tmp/orig.txt" || echo "PROBLEM ${c88_f#$1/} differs from hooks/$c88_rel outside its class table"
      else
        cmp -s "$c88_f" "$1/hooks/$c88_rel" || echo "PROBLEM ${c88_f#$1/} differs from hooks/$c88_rel"
      fi
    done
  done
  echo "COUNT $c88_np|$c88_nf"
}
c88_tmp=$(mktemp -d)
c88_real=$(c88_eval .)
c88_probs=$(printf '%s\n' "$c88_real" | grep '^PROBLEM' | sed 's/^PROBLEM //' | tr '\n' ';')
c88_counts=$(printf '%s\n' "$c88_real" | sed -n 's/^COUNT //p')
c88_ctl_ok=1; c88_ctl_why=""
c88_mk() { rm -rf "$c88_tmp/t"; mkdir -p "$c88_tmp/t"; cp -R hooks "$c88_tmp/t/hooks"; cp -R plugins "$c88_tmp/t/plugins"; } # a scratch tree: cct's hooks/ and every plugin
c88_P=plugins/cct-guards/hooks
c88_mk; printf 'x' >> "$c88_tmp/t/$c88_P/lib/json.sh"
[ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [one changed byte in a lib copy]"; }
c88_mk; printf 'x' >> "$c88_tmp/t/$c88_P/run-hook.sh"
[ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [one changed byte in run-hook.sh]"; }
c88_mk; sed -i 's/"\$HC_CLS" = project/"$HC_CLS" = machine/' "$c88_tmp/t/$c88_P/lib/hook-class.sh"
[ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [a changed hc_skip line in hook-class.sh]"; }
c88_mk; sed -i 's/^\( *\*) return \)1 ;;/\10 ;;/' "$c88_tmp/t/$c88_P/lib/hook-class.sh"
grep -q '\*) return 0 ;;' "$c88_tmp/t/$c88_P/lib/hook-class.sh" && [ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [the default arm *) return 1 changed to return 0 in hook-class.sh]"; }
c88_mk; rm -f "$c88_tmp/t/$c88_P/lib/json.sh"
[ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [lib/json.sh deleted from a plugin]"; }
c88_mk; sed -i 's/pol=open ;;/pol=warn ;;/' "$c88_tmp/t/$c88_P/lib/hook-class.sh"
[ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -eq 0 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [a changed TABLE line in hook-class.sh was flagged: the table is data]"; }
c88_mk; printf '    *) cls=machine; pol=open ;;\n' >> "$c88_tmp/t/$c88_P/lib/hook-class.sh"
[ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [an added *) cls=machine; pol=open default arm in hook-class.sh was not flagged]"; }
c88_mk; rm -f "$c88_tmp/t/$c88_P/run-hook.sh"
[ "$(c88_eval "$c88_tmp/t" | grep -c '^PROBLEM')" -eq 1 ] || { c88_ctl_ok=0; c88_ctl_why="$c88_ctl_why [run-hook.sh deleted from a plugin did not print exactly one PROBLEM line]"; }
rm -rf "$c88_tmp"
if [ "$c88_ctl_ok" -ne 1 ]; then ko "check 88: CONTROL failed:$c88_ctl_why"
elif [ "${c88_counts%%|*}" -lt 3 ] || [ "${c88_counts##*|}" -lt 11 ]; then ko "check 88: expected at least 3 plugins with hooks (cct-guards, cct-learning, cct-jev) and 11 pinned copies (run-hook.sh, json.sh and hook-class.sh in each, git-cmd.sh in cct-guards, agent-model.sh in cct-jev), got plugins|files '$c88_counts'"
elif [ -n "$c88_probs" ]; then ko "check 88: a pinned plugin copy differs from cct's original: $c88_probs"
else ok "check 88: $c88_counts (plugins|files): every pinned copy equals cct's original (hook-class.sh outside its class table); controls fire on a changed byte, a changed hc_skip line, a changed default arm, an added *) arm and a deleted lib, flag a deleted run-hook.sh exactly once, and stay quiet on a changed table line"
fi

# ---------------------------------------------------------------------------
# 89: a user-only skill stays user-only under Codex. Claude's `disable-model-invocation: true` means nothing to Codex,
# which offers every skill to the model; a sibling agents/openai.yaml with `allow_implicit_invocation: false` says it.
# Only the shipped skills are scanned (skills/ and plugins/*/skills/); the repo-local .claude/skills never reach Codex.
# TWO-SIDED: a copy with one openai.yaml removed is flagged, and the unmutated copy is not.
c89_eval() { # <root> -> one PROBLEM line per user-only skill without the yaml, then "COUNT <user-only skills>"
  local r=$1 f y n=0
  for f in "$r"/skills/*/SKILL.md "$r"/plugins/*/skills/*/SKILL.md; do
    [ -f "$f" ] || continue
    grep -q '^disable-model-invocation: true' "$f" || continue
    n=$((n + 1)); y="$(dirname "$f")/agents/openai.yaml"
    { grep -qx 'policy:' "$y" && grep -qx '  allow_implicit_invocation: false' "$y"; } 2>/dev/null \
      || printf 'PROBLEM %s: no agents/openai.yaml with policy: / allow_implicit_invocation: false\n' "${f#"$r"/}"
  done
  printf 'COUNT %s\n' "$n"
}
c89_out=$(c89_eval .); c89_n=$(printf '%s\n' "$c89_out" | sed -n 's/^COUNT //p'); c89_probs=$(printf '%s\n' "$c89_out" | grep '^PROBLEM' | tr '\n' ';')
c89_tmp=$(mktemp -d); mkdir -p "$c89_tmp/t"; cp -R skills plugins "$c89_tmp/t/"
c89_ctl_ok=1; [ "$(c89_eval "$c89_tmp/t" | grep -c '^PROBLEM')" -eq 0 ] || c89_ctl_ok=0 # the unmutated copy is clean
rm -f "$c89_tmp/t/skills/sprint/agents/openai.yaml"
[ "$(c89_eval "$c89_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || c89_ctl_ok=0
rm -rf "$c89_tmp"
if [ "$c89_ctl_ok" -ne 1 ]; then ko "check 89: CONTROL failed (the unmutated copy was flagged, or a copy without skills/sprint/agents/openai.yaml was not)"
elif [ "$c89_n" -lt 6 ]; then ko "check 89: expected at least 6 user-only skills (sync-template, sprint, jev, commit, contribute-upstream, retro-review), found $c89_n"
elif [ -n "$c89_probs" ]; then ko "check 89: a user-only skill is not user-only under Codex: $c89_probs"
else ok "check 89: all $c89_n user-only skills carry agents/openai.yaml with allow_implicit_invocation: false; control fires on a removed yaml"
fi

# ---------------------------------------------------------------------------
# 90: every hook script a tracked hooks.json registers has exactly one line in scripts/lib/codex-guards.txt (`applies`
# or `n/a: <reason>`), and every `applies` script has at least one test-hooks.sh assertion row (expect, check, check_msg,
# check_nomsg at the start of a line; a skip or a comment does not count) labelled `codex: <script> ...`.
# Registered = named after run-hook.sh or the "$f" launcher, a bare hooks/<x>.sh, or in the dispatch.sh tables (read by
# c71_dtab). A "command" that yields no script name is itself a PROBLEM: the scrape must not lose a registration.
# TWO-SIDED: the unmutated copy is clean, and each of these is flagged: every codex: label of one applies script broken,
# one codex-guards.txt line deleted, one stale line added.
c90_eval() { # <root> -> one PROBLEM line per disagreement, then "COUNT <registered scripts>"
  local r=$1 all reg s n=0 l w f c m
  all=$(for f in "$r"/hooks/hooks.json "$r"/plugins/*/hooks/hooks.json; do
      [ -f "$f" ] || continue
      grep '"command"' "$f" | while IFS= read -r c; do
        m=$( { printf '%s\n' "$c" | grep -oE '(run-hook\.sh|\$f)\\" [a-z][a-z-]*' | sed 's/.* //'
               printf '%s\n' "$c" | grep -oE 'hooks/[a-z-]+\.sh' | sed 's|hooks/||; s|\.sh$||' | grep -vE '^(run-hook|dispatch)$'
             } | grep -vxE 'bash|powershell') # bash|powershell after "$f" are the dispatch.sh table names
        if [ -n "$m" ]; then printf '%s\n' "$m"
        elif printf '%s' "$c" | grep -q 'hooks/dispatch\.sh'; then c71_dtab "$r/hooks/dispatch.sh" | awk '{print $2}'
        else printf 'PROBLEM %s: a "command" yields no hook script name: %s\n' "${f#"$r"/}" "$c"; fi
      done
    done)
  printf '%s\n' "$all" | grep '^PROBLEM'
  reg=$(printf '%s\n' "$all" | grep -v '^PROBLEM' | grep . | sort -u)
  for s in $reg; do
    n=$((n + 1))
    l=$(grep -E "^$s " "$r/scripts/lib/codex-guards.txt" | wc -l | tr -d ' ')
    [ "$l" = 1 ] || { printf 'PROBLEM %s: %s lines in codex-guards.txt, want 1\n' "$s" "$l"; continue; }
    w=$(grep -E "^$s " "$r/scripts/lib/codex-guards.txt" | cut -d' ' -f2-)
    case $w in
      applies) grep -qE "^[[:space:]]*(expect|cx_expect|check|check_msg|check_nomsg) \"codex: $s[ :]" "$r/scripts/test-hooks.sh" \
                 || printf 'PROBLEM %s: applies, but no test-hooks.sh assertion row is labelled "codex: %s ..."\n' "$s" "$s" ;;
      'n/a: '?*) : ;;
      *) printf 'PROBLEM %s: the line must say "applies" or "n/a: <reason>"\n' "$s" ;;
    esac
  done
  for s in $(grep -vE '^(#|$)' "$r/scripts/lib/codex-guards.txt" | cut -d' ' -f1); do
    printf '%s\n' "$reg" | grep -qx "$s" || printf 'PROBLEM %s: in codex-guards.txt but registered in no hooks.json\n' "$s"
  done
  printf 'COUNT %s\n' "$n"
}
c90_out=$(c90_eval .); c90_n=$(printf '%s\n' "$c90_out" | sed -n 's/^COUNT //p'); c90_probs=$(printf '%s\n' "$c90_out" | grep '^PROBLEM' | tr '\n' ';')
c90_tmp=$(mktemp -d); c90_ctl_ok=1; c90_ctl_why=""
c90_mk() { rm -rf "$c90_tmp/t"; mkdir -p "$c90_tmp/t/scripts/lib"; cp -R hooks plugins "$c90_tmp/t/"; cp scripts/test-hooks.sh "$c90_tmp/t/scripts/"; cp scripts/lib/codex-guards.txt "$c90_tmp/t/scripts/lib/"; }
c90_mk; [ "$(c90_eval "$c90_tmp/t" | grep -c '^PROBLEM')" -eq 0 ] || { c90_ctl_ok=0; c90_ctl_why="$c90_ctl_why [the unmutated copy was flagged]"; }
c90_mk; sed -i 's/"codex: model-floor /"codex model-floor /g' "$c90_tmp/t/scripts/test-hooks.sh"
[ "$(c90_eval "$c90_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c90_ctl_ok=0; c90_ctl_why="$c90_ctl_why [every codex: model-floor label broken]"; }
c90_mk; sed -i '/^jev-route /d' "$c90_tmp/t/scripts/lib/codex-guards.txt"
[ "$(c90_eval "$c90_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c90_ctl_ok=0; c90_ctl_why="$c90_ctl_why [the jev-route line deleted]"; }
c90_mk; printf 'no-such-hook applies\n' >> "$c90_tmp/t/scripts/lib/codex-guards.txt"
[ "$(c90_eval "$c90_tmp/t" | grep -c '^PROBLEM')" -ge 1 ] || { c90_ctl_ok=0; c90_ctl_why="$c90_ctl_why [a stale no-such-hook line added]"; }
rm -rf "$c90_tmp"
if [ "$c90_ctl_ok" -ne 1 ]; then ko "check 90: CONTROL failed:$c90_ctl_why"
elif [ "$c90_n" -lt 20 ]; then ko "check 90: expected at least 20 registered hook scripts, found $c90_n (did the registration shape change?)"
elif [ -n "$c90_probs" ]; then ko "check 90: Codex coverage is incomplete: $c90_probs"
else ok "check 90: all $c90_n registered hook scripts have one line in codex-guards.txt; every applies script has a codex: assertion row in test-hooks.sh; controls fire on broken labels, a deleted line and a stale line"
fi

# ---------------------------------------------------------------------------
# Check 91 (v7.7.0): no walls of text. A paragraph, bullet or table row is one line, so a line over 400 bytes is one
# that nobody reads. Every tracked *.md counts, except the records of the past: docs/plans/, docs/self-review/,
# docs/history.md and CHANGELOG.md. The number per file may only go down; a file that is not listed has 0.
# Too long? Split it into steps, a table or bullets. Never raise a number and never add a line here.
# Controls: 400 passes, 401 is flagged; at the number passes, one more is flagged; the excluded paths are not read.
# ---------------------------------------------------------------------------
echo
note "Check 91: documents hold no more lines over 400 characters than their fixed number (0 for a file not listed)"
C91_CAPS='
7 .claude/skills/self-review/SKILL.md
7 PROJECT_STATE.md
2 agents/coder.md
4 plugins/cct-jev/skills/jev/SKILL.md
2 plugins/dotnet-tools/agents/dotnet-coder.md
2 plugins/java-tools/agents/java-coder.md
2 plugins/python-tools/agents/python-coder.md
2 plugins/rust-tools/agents/rust-coder.md
1 scripts/fixtures/b3-placement/base.md
2 scripts/fixtures/b3-placement/merged.md
1 scripts/fixtures/b3-placement/project.md
2 scripts/fixtures/b3-placement/spliced-negative-control.md
2 scripts/fixtures/b3-placement/template.md
1 skills/sprint/SKILL.md
232 skills/sync-template/SKILL.md
1 templates/dotnet-maui/.claude/project-instructions.md
3 templates/dotnet-maui/PROJECT_CONTEXT.md
1 templates/dotnet/.claude/project-instructions.md
3 templates/dotnet/PROJECT_CONTEXT.md
1 templates/general/.claude/project-instructions.md
3 templates/general/PROJECT_CONTEXT.md
1 templates/java/.claude/project-instructions.md
3 templates/java/PROJECT_CONTEXT.md
1 templates/python/.claude/project-instructions.md
3 templates/python/PROJECT_CONTEXT.md
1 templates/rust-tauri/.claude/project-instructions.md
3 templates/rust-tauri/PROJECT_CONTEXT.md
1 user-level-reference/CLAUDE.md
'
c91_eval() { # <root> <caps: "number path" pairs>; paths on stdin -> "OVER|UNDER <path> <count> <cap>" lines, then "FILES <read>"
  ( cd "$1" && grep '\.md$' | grep -vE '^(docs/plans/|docs/self-review/|docs/history\.md$|CHANGELOG\.md$)' \
      | while IFS= read -r f; do [ -s "$f" ] && printf '%s\0' "$f"; done \
      | C91_IN=$(printf '%s' "$2" | tr '\n' ' ') LC_ALL=C xargs -0 awk '
          BEGIN { n = split(ENVIRON["C91_IN"], a, " "); for (i = 1; i < n; i += 2) cap[a[i + 1]] = a[i] }
          FNR == 1 { files++ }
          length($0) > 400 { long[FILENAME]++ }
          END { for (f in long) if (long[f] > cap[f] + 0) print "OVER", f, long[f], cap[f] + 0
                for (f in cap) if (long[f] + 0 < cap[f]) print "UNDER", f, long[f] + 0, cap[f]
                print "FILES", files + 0 }' )
}
c91_tmp=$(mktemp -d); c91_why=""
c91_l400=$(printf '%400s' '' | tr ' ' x)
mkdir -p "$c91_tmp/docs/plans" "$c91_tmp/docs/self-review"
c91_ctl() { # <file> <caps> <want: OVER lines> <label> <text>
  printf '%s\n' "$5" > "$c91_tmp/$1"
  [ "$(printf '%s\n' "$1" | c91_eval "$c91_tmp" "$2" | grep -c '^OVER')" = "$3" ] || c91_why="$c91_why [$4]"
}
c91_l401=${c91_l400}x; c91_two="$c91_l401
$c91_l401"
c91_ctl a.md '' 0 "a line of 400 was flagged" "$c91_l400"
c91_ctl a.md '' 1 "a line of 401 in a file without a number passed" "$c91_l401"
c91_ctl a.md '2 a.md' 0 "a file at its number was flagged" "$c91_two"
c91_ctl a.md '1 a.md' 1 "one line over the number passed" "$c91_two"
for c91_f in docs/plans/p.md docs/self-review/r.md docs/history.md CHANGELOG.md; do
  c91_ctl "$c91_f" '' 0 "$c91_f was read" "$c91_l401"
done
rm -rf "$c91_tmp"
c91_out=$(git -c core.quotePath=false ls-files -- '*.md' | c91_eval . "$C91_CAPS")
c91_n=$(printf '%s\n' "$c91_out" | sed -n 's/^FILES //p')
c91_over=$(printf '%s\n' "$c91_out" | sed -n 's/^OVER \(.*\) \([0-9]*\) \([0-9]*\)$/\1 has \2, at most \3;/p' | tr '\n' ' ')
c91_under=$(printf '%s\n' "$c91_out" | sed -n 's/^UNDER \(.*\) \([0-9]*\) \([0-9]*\)$/\1 to \2,/p' | tr '\n' ' ')
[ -z "$c91_under" ] || note "check 91: these numbers can go down: $c91_under"
if [ -n "$c91_why" ]; then ko "check 91: CONTROL failed:$c91_why"
elif [ "${c91_n:-0}" -lt 50 ]; then ko "check 91: only ${c91_n:-0} documents read, expected at least 50"
elif [ -n "$c91_over" ]; then ko "check 91: lines over 400 bytes, split them into steps, a table or bullets: $c91_over find them with: LC_ALL=C awk 'length > 400 { print FNR }' <file>"
else ok "check 91: $c91_n documents hold no more lines over 400 bytes than their number; controls fire"; fi

# ---------------------------------------------------------------------------
# Check 92 (v7.7.0, B-52): the plugin's project hooks run only beside a template manifest. This repository has none and
# registers them itself, so a new one is silent here until somebody notices: v7.4.0's review record and v7.5.0's goal
# note were. Every project hook is registered in .claude/settings.json, or left out below with its reason.
# Controls: a missing registration, a hook that is both, a name that is no project hook and a line without a reason.
# ---------------------------------------------------------------------------
echo
note "Check 92: every project hook of the plugin is registered in this repository or left out with a reason"
C92_OUT='
agent-result-notes its event comes before a background agent reports, so it has never fired (self-review 2026-12-27, item 8)
backlog-finish finishes open-brain items only; the backlog here is PROJECT_STATE.md
deny-claude-md-writes guards a CLAUDE.md that the next sync overwrites; this repository has no sync
enforce-delegation the main session edits the hooks here itself
now-brief backlog-brief and order-brief run after a compaction; that the section Now is not shown again is accepted
'
c92_eval() { # <settings.json> <left out: "name reason" lines> -> one line per fault, then "HOOKS <number>"
  c92_all=$(grep 'cls=project;' hooks/lib/hook-class.sh | sed 's/).*//' | tr '|' '\n' | tr -d ' ')
  for c92_h in $c92_all; do
    c92_reg=0; grep -qF "}/hooks/$c92_h.sh" "$1" && c92_reg=1
    c92_left=0; printf '%s\n' "$2" | grep -q "^$c92_h [^ ]" && c92_left=1
    case $c92_reg$c92_left in 00) echo "$c92_h is neither registered nor left out with a reason" ;; 11) echo "$c92_h is registered and left out" ;; esac
  done
  printf '%s\n' "$2" | while read -r c92_h c92_why; do
    [ -z "$c92_h" ] || printf '%s\n' "$c92_all" | grep -qx "$c92_h" || echo "$c92_h is no project hook"
  done
  echo "HOOKS $(printf '%s\n' "$c92_all" | grep -c .)"
}
c92_tmp=$(mktemp -d); c92_bad=""
grep -v 'hooks/goal-note\.sh' .claude/settings.json > "$c92_tmp/s.json"
c92_ctl() { c92_eval "$1" "$2" | grep -qx "$3" || c92_bad="$c92_bad [$3]"; } # <settings.json> <left out> <the fault it must name>
c92_ctl "$c92_tmp/s.json" "$C92_OUT" "goal-note is neither registered nor left out with a reason"
c92_ctl .claude/settings.json "$C92_OUT
goal-note control" "goal-note is registered and left out"
c92_ctl .claude/settings.json "$C92_OUT
no-such-hook control" "no-such-hook is no project hook"
c92_ctl "$c92_tmp/s.json" "$C92_OUT
goal-note" "goal-note is neither registered nor left out with a reason"
rm -rf "$c92_tmp"
c92_out=$(c92_eval .claude/settings.json "$C92_OUT")
c92_n=$(printf '%s\n' "$c92_out" | sed -n 's/^HOOKS //p')
c92_why=$(printf '%s\n' "$c92_out" | grep -v '^HOOKS ' | tr '\n' ';')
# the fault first: the controls read the live settings, so a missing goal-note breaks one of them too
if [ "${c92_n:-0}" -lt 8 ]; then ko "check 92: only ${c92_n:-0} project hooks read from hooks/lib/hook-class.sh, expected at least 8"
elif [ -n "$c92_bad" ] && [ -z "$c92_why" ]; then ko "check 92: CONTROL failed:$c92_bad"
elif [ -n "$c92_why" ]; then ko "check 92: $c92_why register it in .claude/settings.json and in $C71_FIXTURE, or add it to C92_OUT with the reason"
else ok "check 92: $c92_n project hooks, each registered here or left out with a reason; controls fire"; fi


# ---------------------------------------------------------------------------
echo
if [ "$skip_count" -gt 0 ]; then
  echo "$skip_count check(s) skipped"
fi
if [ "$fail" -eq 0 ]; then
  echo "ALL CHECKS PASSED"
  exit 0
else
  echo "ONE OR MORE CHECKS FAILED"
  exit 1
fi
