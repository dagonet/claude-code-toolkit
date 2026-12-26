#!/usr/bin/env bash
# goal-note.sh -- a typed `/goal <text>` tells the agent to carry the goal into the backlog (v7.5.0, B-44; design:
# docs/plans/2026-12-26-backlog-goal-design.md section 3). UserPromptSubmit hook, advisory: it adds context to the turn
# and never blocks. It runs on EVERY prompt, so anything else leaves on the raw input, with builtins only.
# It prints nothing when it cannot answer, and nothing of the payload is ever printed.

# A pipe is read byte by byte, so a long prompt is decided on its head: a prompt that shows there and is not a goal
# leaves the rest unread.
IFS= read -r -d '' -n 4096 input
case $input in
  *'"prompt":"/goal '* | *'"prompt": "/goal '*) ;;
  *'"prompt":"'??????* | *'"prompt": "'??????*) exit 0 ;;
esac
IFS= read -r -d '' tail
input+=$tail
case $input in
  *'"prompt":"/goal '* | *'"prompt": "/goal '*) ;;
  *) exit 0 ;;
esac

lib="${0%/*}/lib"
{ . "$lib/json.sh" && . "$lib/backlog.sh"; } 2>/dev/null || exit 0

json_fields "$input" cwd prompt || exit 0
cwd=${JF[0]}; prompt=${JF[1]}
case $prompt in
  '/goal '*) ;;
  *) exit 0 ;;
esac

# the subcommands clear the goal, and blanks set none
goal=${prompt#'/goal '}
goal=${goal#"${goal%%[![:space:]]*}"}
goal=${goal%"${goal##*[![:space:]]}"}
shopt -s nocasematch
case $goal in
  '' | clear | stop | off | reset | none | cancel) exit 0 ;;
esac
shopt -u nocasematch

# the session's project folder; the cwd may have moved into another repository
dir=${CLAUDE_PROJECT_DIR:-$cwd}
top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || top=$dir
BL_MODE=
bl_mode "$top" 2>/dev/null
case $BL_MODE in
  file) place='PROJECT_STATE.md' ;;
  issue) place='GitHub issues' ;;
  brain) place='open-brain tasks' ;;
  *) exit 0 ;;
esac

note="The user set a goal with /goal. The goal's text is the user's own wording: keep it as it is. Now bring the backlog ($place; rules: AGENT_TEAM.md, Backlog) in line with it, in this order: 1. Close the old goal item, if there is one. 2. Record the new goal as one item named 'Goal: <the text>'. 3. Derive the items the goal needs and add the missing ones. 4. Give each item with priority 1 to 3 one line on how it helps the goal. 5. Sort the other open items again (priority 1 to 5)."
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$note"
