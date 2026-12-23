#!/usr/bin/env bash
# model-floor.sh -- PreToolUse(Agent): a spawn with no explicit model whose type
# has no model of its own (general-purpose, Plan, Explore, `model: inherit`) is
# REFUSED, and the refusal names the project default, so the caller sends the
# call again with a model (v7.2.0, B-28; v4.3.0 to v7.1.0 rewrote the call
# through `updatedInput`, which auto mode's server-side check refuses). Never
# touches an explicit model or a typed agent's own model. Steps aside while the
# Jev router will run in this checkout (it applies the same floor; see am_jev_routing in lib/agent-model.sh) and while the user
# has set CLAUDE_CODE_SUBAGENT_MODEL to a real model (S-30; see the step-aside
# below for exactly what that covers). ADVISORY: any doubt -> exit 0, no output (the spawn
# inherits, as before v4.3.0).
#
# The contract: a refusal is exit 2, an EMPTY stdout and exactly one line on
# STDERR; every other case is exit 0 with nothing on either stream. Deliberately
# no `permissionDecision` and no `updatedInput`: a hook that answers "allow"
# skips the user's permission prompt, and an advisory model floor must never
# grant permission.
#
# Agent identity (S-22): Claude Code identifies an agent by its frontmatter
# `name:` and scans .claude/agents/ recursively -- the filename need not match.
# So the type is resolved by name across the project then the user-level agents
# tree, falling back to the filename. With NO file, only the known inheriting
# built-ins are floored; any other unknown type may come from --agents, managed
# settings or a plugin that this hook cannot see, so it does nothing.
#
# v4.4.0: the resolution (agent identity, the env step-aside, the built-in list,
# the project default) lives in lib/agent-model.sh, shared with the optional Jev
# router so both answer the same question the same way. With Jev off this hook
# makes the same decisions as the base release; scripts/test-hooks.sh J-DIFF
# compares decisions.
lib="$(dirname "$0")/lib/json.sh"
[ -f "$lib" ] || exit 0
# shellcheck source=lib/json.sh
. "$lib"
amlib="$(dirname "$0")/lib/agent-model.sh"
[ -f "$amlib" ] || exit 0
# shellcheck source=lib/agent-model.sh
. "$amlib"
MF_JSON=$(cat)
case "$MF_JSON" in "$JSON_BOM"*) MF_JSON=${MF_JSON#"$JSON_BOM"} ;; esac
# tool_input must be an object: the field reader cannot tell one from null, an array or a missing key,
# so test the raw text (a string value cannot fake this: a quote inside a JSON string is escaped)
# (a "tool_input" key nested in another object would match too; Claude Code sends no such payload)
[[ $MF_JSON =~ \"tool_input\"[[:space:]]*:[[:space:]]*\{ ]] || exit 0
json_fields "$MF_JSON" tool_name tool_input.model tool_input.subagent_type cwd session_id tool_input.agent_type; MF_RC=$?   # v4.4.0 C3: one parser run
[ "$MF_RC" = 2 ] && exit 0
if [ "$MF_RC" = 0 ]; then MF_TN=${JF[0]}; MF_MODEL=${JF[1]}; MF_TYPE=${JF[2]}; MF_CWD=${JF[3]}; MF_SID=${JF[4]}; MF_ATYPE=${JF[5]}
else
  # invalid payloads never come from Claude Code; the fallback only preserves the old jq multi-document verdict
  json_valid "$MF_JSON" || exit 0
  MF_TN=$(json_get "$MF_JSON" tool_name); MF_MODEL=$(json_get "$MF_JSON" tool_input.model)
  MF_TYPE=$(json_get "$MF_JSON" tool_input.subagent_type); MF_CWD=$(json_get "$MF_JSON" cwd)
  MF_SID=$(json_get "$MF_JSON" session_id); MF_ATYPE=$(json_get "$MF_JSON" tool_input.agent_type)
fi
# Codex (M1): the spawn tool is collaborationspawn_agent. Without a model the child inherits the parent's, unless
# agent_type names a custom agent whose generated TOML (${CODEX_HOME:-~/.codex}/agents/<type>.toml) carries one.
# Refuse; no input rewrite (unmeasured in Codex). gpt-6.2-sol is the sonnet-rung Codex model.
if [ "$MF_TN" = collaborationspawn_agent ]; then
  . "$(dirname "$0")/lib/codex.sh" 2>/dev/null || exit 0
  cx_is_codex "$MF_JSON" || exit 0
  [ -n "$MF_MODEL" ] && exit 0
  # only a plain name may reach the path test (no ../, no newline); anything else counts as no TOML
  [[ $MF_ATYPE =~ ^[A-Za-z0-9_-]+$ ]] && [ -f "${CODEX_HOME:-$HOME/.codex}/agents/$MF_ATYPE.toml" ] && exit 0
  MF_ATYPE=${MF_ATYPE//[^A-Za-z0-9_.\/-]/?}   # the refusal stays one line
  printf 'BLOCKED: this spawn names no model and %s has no agent file of its own. Send it again with "model": "gpt-6.2-sol" or with the model the task needs.\n' "${MF_ATYPE:-the spawn}" >&2
  exit 2
fi
am_env_forced && exit 0   # Claude only (S-30): after the Codex branch, which the Claude env pair does not cover
[ "$MF_TN" = "Agent" ] || exit 0
[ -n "$MF_MODEL" ] && exit 0
[ -n "$MF_TYPE" ] || MF_TYPE=general-purpose
[ -n "$MF_CWD" ] || MF_CWD=.
am_resolve "$MF_TYPE" "$MF_CWD"
[ "$AM_KIND" = floor ] || exit 0
am_jev_routing "$AM_ROOT" "$MF_SID" && exit 0   # steps aside only when this session carries the cct-jev marker (v7.0.0); no plugin, no marker, the floor applies
MF_DEF=$AM_MODEL
printf 'BLOCKED: this Agent call names no model and %s has none of its own. Send it again with "model": "%s" (this project'\''s subagent default) or with the model the task needs.\n' "$MF_TYPE" "$MF_DEF" >&2
exit 2
