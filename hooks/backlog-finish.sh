#!/usr/bin/env bash
# PostToolUse hook on the MCP merge tools: a merge finishes its open-brain item (v7.5.0, B-44).
# Matcher: mcp__.*__merge_pull_request. Class project, advisory: it always exits 0.
#
# Acts only when Task source is `open-brain`, the pull request is of this checkout's repository and the tool's answer
# says `"merged": true`. An error answer or `"merged": false` does nothing; an answer that says neither gets the one
# line. The items are the `Item:` trailers of the pull request's commits (gh names them, so a stale or freshly fetched
# origin/<trunk> cannot add or lose one; they are read from this checkout). Each unfinished one is set to done with the
# note `merged: <owner/repo>#<n>`; a finished one and the goal are left alone. Issue and file mode need nothing: GitHub
# and the pull request itself finish their items.
# gh lists the first 100 commits only: with 100 or more, what they name is finished and the line says so.
#
# Output: nothing, or one additionalContext line when something is left to do by hand.

case ${BASH_SOURCE[0]} in */*) bf_dir=${BASH_SOURCE[0]%/*} ;; *) bf_dir=. ;; esac
. "$bf_dir/lib/json.sh" 2>/dev/null && . "$bf_dir/lib/backlog.sh" 2>/dev/null && . "$bf_dir/lib/merge-consent.sh" 2>/dev/null || exit 0

# bf_say <text>: the one line. Callers pass only fixed words and values checked against a plain character set.
bf_say() {
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"backlog-finish: %s"}}\n' "$1"
  exit 0
}

BF_JSON=$(cat)
json_fields "$BF_JSON" tool_name tool_input.owner tool_input.repo tool_input.pullNumber cwd || exit 0
case ${JF[0]} in mcp__*__merge_pull_request) ;; *) exit 0 ;; esac
bf_repo="${JF[1]}/${JF[2]}"; bf_pr=${JF[3]}; bf_cwd=${JF[4]:-.}
case $bf_pr in ''|*[!0-9]*) exit 0 ;; esac
case $bf_repo in *[!A-Za-z0-9._/-]*) exit 0 ;; esac

bf_top=$(git -C "$bf_cwd" rev-parse --show-toplevel 2>/dev/null) && [ -n "$bf_top" ] || exit 0
bl_mode "$bf_top"
[ "$BL_MODE" = brain ] || exit 0

# the merged pull request is this checkout's: its project name and its commits are read here
mc_key "$bf_top" || exit 0
bf_low=$(printf '%s' "$bf_repo" | LC_ALL=C tr 'A-Z' 'a-z')
[ "${MC_KEY#*+}" = "${bf_low//\//+}" ] || exit 0

# the answer as measured: a JSON string, or text blocks, one of which holds it. 0 merged, 3 not merged, else unknown.
printf '%s' "$BF_JSON" | node -e '
let s = "";
process.stdin.on("data", c => s += c).on("end", () => {
  let r = JSON.parse(s.replace(/^\uFEFF/, "")).tool_response;
  if (r && (r.isError || r.is_error)) { process.exitCode = 3; return; }
  if (r && !Array.isArray(r) && r.content !== undefined) r = r.content;
  const said = (Array.isArray(r) ? r.map(b => b && b.type === "text" ? b.text : null) : [r]).map(v => {
    try { return (typeof v === "string" ? JSON.parse(v) : v).merged; } catch (e) { return undefined; }
  });
  process.exitCode = said.includes(true) ? 0 : said.includes(false) ? 3 : 1;
});' 2>/dev/null
case $? in
  0) ;;
  3) exit 0 ;;
  *) bf_say "cannot tell whether pull request $bf_pr was merged. If it was, set its item to done with brain task set." ;;
esac

BF_NONE="so no item of pull request $bf_pr was set to done: set it with brain task set."
bf_oids=$(_bl_gh "$bf_top" pr view "$bf_pr" --json commits --jq '.commits[].oid' 2>/dev/null) || bf_say "cannot read its commits from GitHub, $BF_NONE"
bf_oids=${bf_oids//$'\r'/}
case $bf_oids in ''|*[!0-9a-f$'\n']*) bf_say "cannot read its commits from GitHub, $BF_NONE" ;; esac
# shellcheck disable=SC2086
bf_vals=$(git -C "$bf_top" log --no-walk --format='%(trailers:key=Item,valueonly)' $bf_oids 2>/dev/null) || bf_say "its commits are not in this checkout, $BF_NONE"
# values that are no id cannot have passed the merge check; they are left out
bf_ids=$(printf '%s\n' "$bf_vals" | sed -E 's/^[[:space:]]+//;s/[[:space:]]+$//' | grep -E '^[A-Za-z0-9-]+$' | grep -vx none | LC_ALL=C sort -u)
bf_more=""
[ "$(printf '%s\n' "$bf_oids" | grep -c .)" -lt 100 ] ||
  bf_more="pull request $bf_pr has 100 commits or more and later commits were not read: set an item only they name with brain task set."
[ -n "$bf_ids" ] || { [ -z "$bf_more" ] || bf_say "$bf_more"; exit 0; }

bf_rows=$(_bl_brain "$bf_top" open,in_progress,blocked,done); bf_rc=$?
[ "$bf_rc" = 0 ] || [ "$bf_rc" = 4 ] || bf_say "cannot read the open-brain backlog, $BF_NONE"

bf_seen=" "; bf_failed=""
for bf_id in $bf_ids; do
  bf_row=$(printf '%s\n' "$bf_rows" | bl_find "$bf_id")
  if [ -z "$bf_row" ]; then bf_failed="$bf_failed $bf_id"; continue; fi
  IFS=$'\t' read -r bf_full bf_state bf_title <<< "$bf_row"
  case $bf_seen in *" $bf_full "*) continue ;; esac   # T-12, 12 and the full id are one item
  bf_seen="$bf_seen$bf_full "
  [ "$bf_state" != done ] || continue
  case $bf_title in Goal:*) continue ;; esac
  ( cd "$bf_top" && timeout 3 brain task set "$bf_full" --status done --note="merged: $bf_repo#$bf_pr" ) </dev/null >/dev/null 2>&1 ||
    bf_failed="$bf_failed $bf_id"
done
[ -z "$bf_failed" ] || bf_say "could not set to done:$bf_failed (merged: $bf_repo#$bf_pr): set it with brain task set.${bf_more:+ Also, $bf_more}"
[ -z "$bf_more" ] || bf_say "$bf_more"
exit 0
