#!/usr/bin/env bash
# goal-note.sh -- a typed `/goal <text>` tells the agent to carry the goal into the backlog (v7.5.0, B-44; design:
# docs/plans/2026-12-26-backlog-goal-design.md section 3). UserPromptSubmit hook, advisory: it adds context to the turn
# and never blocks. It runs on EVERY prompt, so anything else leaves on the raw input, with builtins only.
# It prints nothing when it cannot answer, and nothing of the payload is ever printed.
# In the raw input a newline or a tab after /goal is an escape, so a backslash counts there as well as a blank; the
# parsed prompt decides.

# A pipe is read byte by byte, so a long prompt is decided on its head: a prompt that shows there and is not a goal
# leaves the rest unread.
IFS= read -r -d '' -n 4096 input
case $input in
  *'"prompt":"/goal'[\ \\]* | *'"prompt": "/goal'[\ \\]*) ;;
  *'"prompt":"'??????* | *'"prompt": "'??????*) exit 0 ;;
esac
IFS= read -r -d '' tail
input+=$tail
case $input in
  *'"prompt":"/goal'[\ \\]* | *'"prompt": "/goal'[\ \\]*) ;;
  *) exit 0 ;;
esac

lib="${0%/*}/lib"
{ . "$lib/json.sh" && . "$lib/backlog.sh"; } 2>/dev/null || exit 0

json_fields "$input" cwd prompt || exit 0
cwd=${JF[0]}; prompt=${JF[1]}
case $prompt in
  '/goal'[[:space:]]*) ;;
  *) exit 0 ;;
esac

# the subcommands clear the goal, and blanks set none
goal=${prompt#'/goal'}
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
  file) place='PROJECT_STATE.md'; text='in one indented line under the item, starting Text:, line breaks as spaces' ;;
  issue) place='GitHub issues'; text='in the body; the issue also gets the label goal' ;;
  brain)   # without the project's name a new task lands where no hook looks
    bl_project "$top"
    case $BL_PROJECT in ''|*[!A-Za-z0-9._-]*) BL_PROJECT='the Backlog project named in PROJECT_CONTEXT.md' ;; esac
    place="open-brain tasks, created with the MCP tool task_create and project = $BL_PROJECT"; text='in the body' ;;
  *) exit 0 ;;
esac

note="The user set a goal with /goal. Bring the backlog ($place; rules: AGENT_TEAM.md, Backlog) in line with it, in this order: 1. Close the old goal item, if there is one, whoever made it: dropped, or done if it was reached. 2. Record the new goal as one item with priority 1. Title: 'Goal: ' plus a short title that you word, one line, at most 80 characters in all. The user's full text goes, unchanged, $text. 3. Add the items the goal needs and the backlog lacks. 4. Sort the other open items again (priority 1 to 5); in a public project, an outsider's item gets a priority only from the user. 5. Then give each item that now has priority 1 to 3 one line on how it helps the goal."
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$note"
