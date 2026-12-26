#!/usr/bin/env bash
# merge-consent.sh -- the switch behind `/cct:merges on|off|status` (v7.4.0, B-43; design:
# docs/plans/2026-12-26-merge-consent-design.md section 1). UserPromptExpansion hook, matcher cct:merges.
# It answers the typed command itself (decision block: shown to the user, no model call) and is the only writer of
# the consent file (hooks/lib/merge-consent.sh). Consent is given only by a command typed in an attended terminal
# session; `off` and `status` work in any session, since they give nothing. A sub-agent, a command that is not the
# plugin's, or anything that cannot be determined is refused and changes nothing.
#
# No answer may carry raw input (argument, path, origin address): every text put into the JSON is fixed, or a name
# holding no quote, backslash or control character.

say() { printf '{"decision":"block","reason":"%s"}\n' "$1"; exit 0; }
refuse() { say "Refused, nothing changed: $1"; }

lib="$(dirname "$0")/lib"
{ . "$lib/json.sh" && . "$lib/merge-consent.sh"; } 2>/dev/null || refuse "the hook's library files are missing -- reinstall the plugin."

input=$(cat 2>/dev/null)
json_fields "$input" cwd command_name command_args command_source agent_id
case $? in
  0) ;;
  2) refuse "no working JSON parser (node, python3 or jq) on PATH." ;;
  *) refuse "the hook's input is not readable." ;;
esac
cwd=${JF[0]}; name=${JF[1]}; args=${JF[2]}; source=${JF[3]}; agent=${JF[4]}
[ "$name" = cct:merges ] || exit 0

[ "$source" = plugin ] || refuse "this is not the plugin's command /cct:merges."
[ -z "$agent" ] || refuse "a sub-agent cannot switch merge consent; only you can."

arg=${args#"${args%%[![:space:]]*}"}
arg=${arg%"${arg##*[![:space:]]}"}
case $arg in
  on|off|status|'') ;;
  *) refuse "/cct:merges takes on, off or status." ;;
esac
# Both are needed: a background session (claude --bg) reports cli too, and claude -p inherits the attended marker.
[ "$arg" != on ] || [ "${CLAUDE_CODE_ENTRYPOINT:-}:${CLAUDE_CODE_SESSION_ATTENDED:-}" = cli:1 ] \
  || refuse "only you can switch merge consent on: type /cct:merges on yourself in a terminal session."

[ -n "${HOME:-}" ] || refuse "HOME is not set, so there is no place for merge consent."

# the session's project folder; the cwd may have moved into another repository
dir=${CLAUDE_PROJECT_DIR:-$cwd}
[ -n "$dir" ] && [ -d "$dir" ] || refuse "cannot tell which project this is."
if ! mc_key "$dir"; then
  folder=${dir%/}; folder=${folder##*/}
  refuse "the project in folder ${folder//[!A-Za-z0-9._-]/_} has no usable origin address, so it cannot have merge consent."
fi
project=${MC_KEY//+//}

# store_consent: writes MC_FILE whole or not at all. Content: UTC time, then the origin address without credentials.
store_consent() {
  local folder url addr tmp
  folder=${MC_FILE%/*}
  [ ! -e "$MC_FILE" ] || [ -f "$MC_FILE" ] || return 1   # mv would move the file INTO a folder of that name
  umask 077
  mkdir -p "$folder" 2>/dev/null && chmod 700 "$folder" 2>/dev/null || return 1
  url=$(git -C "$dir" config --get remote.origin.url 2>/dev/null) || return 1
  case $url in
    *://*) addr=${url#*://}; addr="${url%%://*}://${addr##*@}" ;;
    *) addr=${url##*@} ;;
  esac
  tmp=$(mktemp "$folder/.new.XXXXXX" 2>/dev/null) || return 1
  if printf '%s\n%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$addr" > "$tmp" && mv -f "$tmp" "$MC_FILE"; then return 0; fi
  rm -f "$tmp"
  return 1
}

case $arg in
  on)
    if ! store_consent || [ ! -f "$MC_FILE" ]; then
      still=""; [ -f "$MC_FILE" ] && still=" It was given earlier, so merge consent is still on for $project."
      refuse "cannot write the consent file for $project under ~/.claude/cct/merge-consent.$still"
    fi
    say "Merge consent is on for $project on this machine: agents may merge its pull requests when the merge checks pass." ;;
  off)
    [ -f "$MC_FILE" ] || say "Merge consent was not on for $project on this machine; nothing to remove."
    rm -f "$MC_FILE" 2>/dev/null
    [ ! -e "$MC_FILE" ] || refuse "cannot remove the consent file, so merge consent is still on for $project."
    say "Merge consent is off for $project on this machine: you merge its pull requests." ;;
  *)
    [ -f "$MC_FILE" ] && say "Merge consent is on for $project on this machine."
    say "Merge consent is off for $project on this machine." ;;
esac
