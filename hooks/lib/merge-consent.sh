#!/usr/bin/env bash
# merge-consent.sh -- may an agent merge this pull request alone? (v7.4.0, B-43; design:
# docs/plans/2026-12-26-merge-consent-design.md). Sourced; needs hooks/lib/git-cmd.sh (gc_gate_dir) for mc_judge.
#
# The user's consent is one file per project and machine, ~/.claude/cct/merge-consent/<key>. Its existence is the
# consent; only hooks/merge-consent.sh writes it, on a command the user typed. A guard rail, not a wall.
# Every function that cannot determine its answer returns 1 (no consent, no record, refused).
#
# KNOWN LIMITS. A change of the pull request's base between this check and the merge lands unseen (a push does not:
# the call must name the judged commit as expectedHeadSha, and GitHub refuses when the head has moved). Only tools named merge_pull_request (any GitHub MCP server) and the gh command reach the check: a merge through a tool of
# another kind (gh api, curl, a script in another language, the web page) does not.

# mc_key <dir>: sets MC_KEY (origin address as host+owner+repo, lower case, no scheme, user or .git) and MC_FILE. No
# address part can hold a `+`, so two addresses never share a key. An `@` anywhere but before the host is refused.
mc_key() {
  local u h
  MC_KEY=""; MC_FILE=""
  u=$(git -C "$1" config --get remote.origin.url 2>/dev/null) || return 1
  u=${u%/}; u=${u%.git}
  case $u in
    *://*) u=${u#*://}; h=${u%%/*}; u=${h##*@}${u#"$h"} ;;
    ?:*) ;;   # a Windows drive (C:/x), not an ssh host
    *:*) h=${u%%:*}; case $h in */*) ;; *) u=${h##*@}/${u#*:} ;; esac ;;
  esac
  u=$(printf '%s' "$u" | LC_ALL=C tr 'A-Z\\' 'a-z/')
  case $u in ''|*[!a-z0-9._/~:-]*|*..*) return 1 ;; esac
  u=${u#/}; u=${u//:/_}
  MC_KEY=${u//\//+}
  [ -n "${HOME:-}" ] || return 1
  MC_FILE="$HOME/.claude/cct/merge-consent/$MC_KEY"
}

# mc_change_id <dir> <base> <commit>: prints an id of the change <base>...<commit>. It survives a rebase that leaves
# the diff alone (only blob ids are left out) and differs after any other edit, whitespace included. The line numbers
# and the unchanged lines around a change count, or the same lines added to another of two identical blocks would share
# the id: a rebase that moves a changed block or changes a line next to it needs a new review.
# The root PROJECT_STATE.md is left out unless it is the whole change: every pull request of a plan-files project edits
# it, and a conflict there would void an approval. So an edit of that file after the review lands unreviewed.
mc_change_id() {
  local mb d o='--binary --no-color --no-ext-diff --no-textconv --no-renames --ignore-submodules=none'
  mb=$(git -C "$1" merge-base "$2" "$3" 2>/dev/null) && [ -n "$mb" ] || return 1
  # shellcheck disable=SC2086
  d=$(git -C "$1" diff $o "$mb" "$3" -- ':(top)' ':(top,exclude)PROJECT_STATE.md' 2>/dev/null) || return 1
  # shellcheck disable=SC2086
  [ -n "$d" ] || d=$(git -C "$1" diff $o "$mb" "$3" 2>/dev/null) && [ -n "$d" ] || return 1
  printf '%s\n' "$d" | sed '/^index [0-9a-f]/d' | git -C "$1" hash-object --stdin
}

# mc_base <dir>: prints the trunk's name (origin/HEAD without the remote).
mc_base() {
  local s
  s=$(git -C "$1" symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null) && [ -n "$s" ] && printf '%s\n' "${s#refs/remotes/origin/}"
}

# mc_ask_path <path> <extra>: 0 when a change of <path> always goes to the user. <extra> = the project's own entries
# (mc_extra), each a file or a folder. src/hooks/ and the like are ordinary code.
mc_ask_path() {
  local x
  local any='(^|/)(\.claude/settings[^/]*\.json|\.mcp\.json|VERSION)$|(^|/)\.claude/hooks(/|$)'
  local top='^(hooks|plugins/[^/]+/(hooks|\.claude-plugin)|\.claude-plugin|\.github)(/|$)|^PROJECT_CONTEXT\.md$'
  [[ $1 =~ $any || $1 =~ $top || $1 = \"* ]] && return 0   # a leading quote: a name git had to quote, not judged
  for x in $2; do case $1 in "${x%/}"|"${x%/}"/*) return 0 ;; esac; done
  return 1
}

# mc_extra <top> <commit>: prints the entries of `**Always ask paths**` in that commit's PROJECT_CONTEXT.md, one per
# line; nothing for `none` or an absent field. Returns 1 when the field is there but empty, or an entry is no plain
# relative path (it would match nothing, and the project would think the path is guarded).
mc_extra() {
  local v x
  v=$(git -C "$1" show "$2:PROJECT_CONTEXT.md" 2>/dev/null | tr -d '\r`' | sed -n 's/^[-*[:space:]]*\*\*Always ask paths\*\*:/=/p')
  [ -n "$v" ] || return 0
  v=$(printf '%s\n' "$v" | sed -e 's/^=//' -e 's/<!--[^>]*-->/ /g' | tr ', \t' '\n\n\n' | grep .)
  [ -n "$v" ] || return 1
  [ "$v" != none ] || return 0
  while IFS= read -r x; do
    case "/${x%/}/" in *//*|*/./*|*/../*|*[!A-Za-z0-9._/-]*) return 1 ;; esac
  done <<< "$v"
  printf '%s\n' "$v"
}

# mc_has_gate: 0 when the PROJECT_CONTEXT.md on stdin holds a usable gate command, read as hooks/run-gate.sh reads it.
mc_has_gate() {
  local v
  v=$(grep -E "${GC_KEY_PRE}\*\*Gate( Command)?\*\*:" | sed -E "s/${GC_KEY_PRE}\\*\\*Gate( Command)?\\*\\*:[[:space:]]*//;s/[[:space:]]*\$//;s/^\`//;s/\`\$//" | head -1)
  case $v in ''|*\{\{*\}\}*) return 1 ;; esac
}

# The jq program gh runs on the pull request. closes: the numbers of the issues of this repository that GitHub closes
# with the merge (compared by address, so letter case does not matter), as one text: json_fields reads no arrays.
_MC_JQ='(.url | sub("/pull/[0-9]+$"; "/issues/")) as $own
  | {baseRefName, headRefOid, body, closes: ([.closingIssuesReferences[] | select(.url | startswith($own)) | "\(.number)"] | join(" "))}'

# mc_judge <top> <pr number> <owner/repo> <expected head>: 0 = an agent may merge this pull request now. 1 = refused, and MC_MSG says
# why and what to do. MC_BODY is the pull request's body as GitHub has it, MC_CLOSES the issues the merge closes. The only guard that asks the remote: consent makes a merge unattended, so a stale local ref must
# not decide. Order: consent, base and head as GitHub has them, the newest trunk, a gate command, tests, review,
# always-ask paths. MC_TRUNK is the trunk's newest commit as the remote has it.
mc_judge() {
  local top=$1 pr=$2 repo base new prj rc rhead head tree gate id files f extra t=""
  if ! mc_key "$top"; then MC_MSG="this project has no usable origin address, so it cannot have merge consent: the user merges."; return 1; fi
  if [ ! -f "$MC_FILE" ]; then
    MC_MSG="the user has not given merge consent for this project on this machine. Ask the user to merge the pull request, or to type /cct:merges on once (only the user can)."; return 1
  fi
  case $pr in ''|*[!0-9]*) MC_MSG="no pull request number in the call: name the pull request."; return 1 ;; esac
  repo=$(printf '%s' "$3" | LC_ALL=C tr 'A-Z' 'a-z')
  [ "${MC_KEY#*+}" = "${repo//\//+}" ] || { MC_MSG="the pull request is in $repo, this checkout belongs to another repository: merge from the pull request's own checkout."; return 1; }
  base=$(mc_base "$top") || { MC_MSG="refs/remotes/origin/HEAD is not set: run \`git remote set-head origin -a\`."; return 1; }
  command -v timeout >/dev/null 2>&1 && t="timeout 10"
  prj=$($t gh pr view "$pr" -R "${MC_KEY//+//}" --json baseRefName,headRefOid,body,url,closingIssuesReferences --jq "$_MC_JQ" </dev/null 2>/dev/null); rc=$?
  case $rc in 126|127) MC_MSG="the merge check needs the gh command to read the pull request, and it cannot run: install it, or the user merges."; return 1 ;; esac
  [ "$rc" = 0 ] && json_fields "$prj" baseRefName headRefOid body closes && [ -n "${JF[0]}" ] && [ -n "${JF[1]}" ] ||
    { MC_MSG="cannot read pull request $pr with gh (does it exist, is gh signed in to ${MC_KEY%%+*}?): try again, or the user merges."; return 1; }
  rhead=${JF[1]}
  MC_BODY=${JF[2]}; MC_CLOSES=${JF[3]}
  [ "${JF[0]}" = "$base" ] || { MC_MSG="pull request $pr targets ${JF[0]}, not $base: only the user merges into another branch."; return 1; }
  new=$($t git -C "$top" ls-remote origin "refs/heads/$base" 2>/dev/null | awk -v r="refs/heads/$base" '$2 == r { print $1 }')
  [ -n "$new" ] || { MC_MSG="cannot read $base from origin: try again, or the user merges."; return 1; }
  MC_TRUNK=$new
  head=$(git -C "$top" rev-parse --verify -q 'HEAD^{commit}') && tree=$(git -C "$top" rev-parse --verify -q 'HEAD^{tree}') || { MC_MSG="cannot read HEAD."; return 1; }
  [ "$rhead" = "$head" ] || { MC_MSG="pull request $pr is at ${rhead:0:12}, this checkout at ${head:0:12}: merge from the pull request's own checkout, with everything pushed."; return 1; }
  git -C "$top" merge-base --is-ancestor "$new" HEAD 2>/dev/null || { MC_MSG="the branch does not contain the newest $base (${new:0:12}): fetch, rebase, run the gate again and push."; return 1; }
  git -C "$top" show "$new:PROJECT_CONTEXT.md" 2>/dev/null | mc_has_gate && mc_has_gate 2>/dev/null < "$top/PROJECT_CONTEXT.md" ||
    { MC_MSG="merge consent needs a \`**Gate**\` command in PROJECT_CONTEXT.md, on $base and in this checkout: until there is one, the user merges."; return 1; }
  gate=$(gc_gate_dir "$top") && [ -n "$gate" ] || { MC_MSG="cannot find the gate folder."; return 1; }
  [ -f "$gate/last-pass.$head.json" ] || [ -f "$gate/last-pass.tree-$tree.json" ] || { MC_MSG="no passed gate for exactly this commit: run cct-gate on it, then merge."; return 1; }
  id=$(mc_change_id "$top" "$new" HEAD) && [ -n "$id" ] || { MC_MSG="cannot read the change of this branch against $base."; return 1; }
  [ -f "$gate/review.$id" ] || { MC_MSG="no approving review for this change: fetch first, then have cct:code-reviewer review the pushed commit ${head:0:12} (its report must hold the line \`Approved: <full commit id>\`), then merge."; return 1; }
  files=$(git -C "$top" -c core.quotepath=off diff --no-renames --ignore-submodules=none --name-only "$new" HEAD 2>/dev/null) && [ -n "$files" ] || { MC_MSG="cannot read the changed files."; return 1; }
  # the trunk's own list: a pull request cannot shorten it
  extra=$(mc_extra "$top" "$new") || { MC_MSG="\`**Always ask paths**\` in PROJECT_CONTEXT.md on $base is empty or holds an entry that is not a plain relative path (letters, digits, . _ / -): the user corrects it (\`none\` = no extra paths), or merges."; return 1; }
  while IFS= read -r f; do
    if mc_ask_path "$f" "$extra"; then MC_MSG="this pull request changes $f, which always goes to the user: ask the user to merge it."; return 1; fi
  done <<< "$files"
  [ "$4" = "$head" ] || { MC_MSG="everything else is fine; name the commit you merge, so that a later push cannot slip in: call merge_pull_request again with expectedHeadSha $head."; return 1; }
  return 0
}
