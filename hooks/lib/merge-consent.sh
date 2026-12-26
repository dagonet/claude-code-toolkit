#!/usr/bin/env bash
# merge-consent.sh -- may an agent merge this pull request alone? (v7.4.0, B-43; design:
# docs/plans/2026-12-26-merge-consent-design.md). Sourced; needs hooks/lib/git-cmd.sh (gc_gate_dir) for mc_judge.
#
# The user's consent is one file per project and machine, ~/.claude/cct/merge-consent/<key>. Its existence is the
# consent; only hooks/merge-consent.sh writes it, on a command the user typed. A guard rail, not a wall.
# Every function that cannot determine its answer returns 1 (no consent, no record, refused).

# mc_key <dir>: sets MC_KEY (origin address as host__owner__repo, lower case, no scheme, user or .git) and MC_FILE.
mc_key() {
  local u
  MC_KEY=""; MC_FILE=""
  u=$(git -C "$1" config --get remote.origin.url 2>/dev/null) || return 1
  u=${u%/}; u=${u%.git}
  case $u in *://*) u=${u#*://}; u=${u#*@} ;; *@*:*) u=${u#*@}; u=${u/://} ;; esac
  u=$(printf '%s' "$u" | LC_ALL=C tr 'A-Z\\' 'a-z/')
  case $u in ''|*[!a-z0-9._/~:-]*|*..*) return 1 ;; esac
  u=${u#/}; u=${u//:/_}
  MC_KEY=${u//\//__}
  [ -n "${HOME:-}" ] || return 1
  MC_FILE="$HOME/.claude/cct/merge-consent/$MC_KEY"
}

# mc_on <dir>: 0 when the user gave consent for the project <dir> belongs to.
mc_on() { mc_key "$1" && [ -f "$MC_FILE" ]; }

# mc_change_id <dir> <base> <commit>: prints an id of the change <base>...<commit>. It survives a rebase that leaves
# the diff alone (blob ids and line numbers are left out) and differs after any other edit, whitespace included.
mc_change_id() {
  local mb d
  mb=$(git -C "$1" merge-base "$2" "$3" 2>/dev/null) && [ -n "$mb" ] || return 1
  d=$(git -C "$1" diff --binary --no-color --no-ext-diff --no-textconv --no-renames "$mb" "$3" 2>/dev/null) && [ -n "$d" ] || return 1
  printf '%s\n' "$d" | sed -e '/^index [0-9a-f]/d' -e 's/^@@ -[0-9,]* +[0-9,]* @@.*/@@/' | git -C "$1" hash-object --stdin
}

# mc_base <dir>: prints the trunk's name (origin/HEAD without the remote).
mc_base() {
  local s
  s=$(git -C "$1" symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null) && [ -n "$s" ] && printf '%s\n' "${s#refs/remotes/origin/}"
}

# mc_ask_path <path> <extra>: 0 when a change of <path> always goes to the user. <extra> = the project's own prefixes,
# separated by blanks (PROJECT_CONTEXT.md, `**Always ask paths**:`).
mc_ask_path() {
  local x
  case $1 in
    .claude/settings*.json|*/.claude/settings*.json|.mcp.json|*/.mcp.json) return 0 ;;
    hooks/*|*/hooks/*|.github/workflows/*|PROJECT_CONTEXT.md|VERSION|*/VERSION) return 0 ;;
    \"*) return 0 ;;   # a name git had to quote: not judged
  esac
  set -f
  for x in $2; do case $1 in "$x"|"${x%/}"/*) set +f; return 0 ;; esac; done
  set +f
  return 1
}

# mc_judge <top> <pr number> <owner/repo or empty>: 0 = an agent may merge this pull request now. 1 = refused, and
# MC_MSG says why and what to do. The only guard that asks the remote: consent makes a merge unattended, so a stale
# local ref must not decide. Order: consent, trunk and head as the remote has them, tests, review, always-ask paths.
mc_judge() {
  local top=$1 pr=$2 repo=$3 base refs new rhead head tree gate id files f extra t=""
  if ! mc_key "$top"; then MC_MSG="this project has no usable origin address, so it cannot have merge consent: the user merges."; return 1; fi
  if [ ! -f "$MC_FILE" ]; then
    MC_MSG="the user has not given merge consent for this project on this machine. Ask the user to merge the pull request, or to type /cct:merges on once (only the user can)."; return 1
  fi
  case $pr in ''|*[!0-9]*) MC_MSG="no pull request number in the call: name the pull request."; return 1 ;; esac
  if [ -n "$repo" ]; then
    repo=$(printf '%s' "$repo" | LC_ALL=C tr 'A-Z' 'a-z')
    case $MC_KEY in *"__${repo//\//__}") ;; *) MC_MSG="the pull request is in $repo, this checkout belongs to another repository: merge from the pull request's own checkout."; return 1 ;; esac
  fi
  base=$(mc_base "$top") || { MC_MSG="refs/remotes/origin/HEAD is not set: run \`git remote set-head origin -a\`."; return 1; }
  command -v timeout >/dev/null 2>&1 && t="timeout 10"
  refs=$($t git -C "$top" ls-remote origin "refs/heads/$base" "refs/pull/$pr/head" 2>/dev/null)
  new=$(printf '%s\n' "$refs" | awk -v r="refs/heads/$base" '$2 == r { print $1 }')
  rhead=$(printf '%s\n' "$refs" | awk -v r="refs/pull/$pr/head" '$2 == r { print $1 }')
  [ -n "$new" ] && [ -n "$rhead" ] || { MC_MSG="cannot read $base and pull request $pr from origin: try again, or the user merges."; return 1; }
  head=$(git -C "$top" rev-parse --verify -q 'HEAD^{commit}') && tree=$(git -C "$top" rev-parse --verify -q 'HEAD^{tree}') || { MC_MSG="cannot read HEAD."; return 1; }
  [ "$rhead" = "$head" ] || { MC_MSG="pull request $pr is at ${rhead:0:12}, this checkout at ${head:0:12}: merge from the pull request's own checkout, with everything pushed."; return 1; }
  git -C "$top" merge-base --is-ancestor "$new" HEAD 2>/dev/null || { MC_MSG="the branch does not contain the newest $base (${new:0:12}): fetch, rebase, run the gate again and push."; return 1; }
  gate=$(gc_gate_dir "$top") && [ -n "$gate" ] || { MC_MSG="cannot find the gate folder."; return 1; }
  [ -f "$gate/last-pass.$head.json" ] || [ -f "$gate/last-pass.tree-$tree.json" ] || { MC_MSG="no passed gate for exactly this commit: run cct-gate on it, then merge."; return 1; }
  id=$(mc_change_id "$top" "$new" HEAD) && [ -n "$id" ] || { MC_MSG="cannot read the change of this branch against $base."; return 1; }
  [ -f "$gate/review.$id" ] || { MC_MSG="no approving review for this change: have cct:code-reviewer review ${head:0:12} (its report must hold \`Reviewed: <full commit id>\` and no critical or warning finding), then merge."; return 1; }
  files=$(git -C "$top" -c core.quotepath=off diff --no-renames --name-only "$new" HEAD 2>/dev/null) && [ -n "$files" ] || { MC_MSG="cannot read the changed files."; return 1; }
  # the trunk's own list: a pull request cannot shorten it
  extra=$(git -C "$top" show "$new:PROJECT_CONTEXT.md" 2>/dev/null | tr -d '\r`' | sed -n 's/^[-*[:space:]]*\*\*Always ask paths\*\*:[[:space:]]*//p' | sed 's/<!--.*//;s/,/ /g' | head -1)
  [ "${extra%% *}" = none ] && extra=""
  while IFS= read -r f; do
    if mc_ask_path "$f" "$extra"; then MC_MSG="this pull request changes $f, which always goes to the user: ask the user to merge it."; return 1; fi
  done <<< "$files"
  return 0
}
