#!/usr/bin/env bash
# Finished branches and worktrees (B-45, v7.6.0). Sourced by hooks/order-brief.sh and bin/cct-clean. Local git only.
#
# lo_scan <top> <merged pull requests> [fast]: sets LO_TRUNK, LO_REF and LO_OUT, one record per line, fields
# separated by $LO_S:  group(safe|yours) kind(branch|worktree) name path sha how(trunk|pr) why
# <top> is the current work tree; <merged pull requests> is one "head<TAB>sha<TAB>base" line each, or empty.
# fast (the session line): only what can be safe, without the deep part of lo_tree_why.
#
# Safe means nothing is lost: the last commit is in the trunk, or a pull request into the trunk was merged with
# exactly this commit. A worktree on a trunk commit also needs its branch pushed and gone from the remote: a new
# branch without commits is work about to start. Anything that cannot be read is "yours".

LO_S=$'\037'
LO_NL='
'

# lo_trunk <top>: LO_TRUNK, its name, and LO_REF, the one reference that counts: origin's when there is one.
lo_trunk() {
  local head p
  LO_TRUNK=""; LO_REF=""
  head=$(git -C "$1" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
  for p in refs/remotes/origin refs/heads; do
    for LO_TRUNK in ${head#origin/} main master; do
      LO_REF="$p/$LO_TRUNK"
      git -C "$1" show-ref -q --verify "$LO_REF" 2>/dev/null && return 0
    done
  done
  LO_TRUNK=""; LO_REF=""
}

# lo_keep <top>: LO_KEEP, the branches never offered: trunk, main, master and the project's protected list.
lo_keep() {
  local line=""
  [ -r "$1/PROJECT_CONTEXT.md" ] &&
    line=$(sed -n 's/^.*\*\*Protected [Bb]ranches\*\*:\(.*\)$/\1/p' "$1/PROJECT_CONTEXT.md" | head -1 | tr ',`\r' '   ')
  LO_KEEP=" main master $LO_TRUNK $line "
}

# lo_tree_why <worktree> <ref> <sha> [deep]: LO_WHY, the reason to keep it; empty: removing it loses nothing.
# deep adds what `git status` does not show. cct-clean calls it again directly before a removal, so it reads everything
# itself. LO_NOPROC is set when running programs cannot be read.
lo_tree_why() {
  local state real out line n=0 names=""
  LO_WHY="its state cannot be read"
  [ -d "$1" ] || { LO_WHY="its folder is missing; a disk may not be mounted"; return; }
  state=$(git -C "$1" rev-parse --absolute-git-dir HEAD --symbolic-full-name HEAD 2>/dev/null) || return
  if [ -e "${state%%$LO_NL*}/locked" ]; then
    LO_WHY="locked: $(head -n 1 "${state%%$LO_NL*}/locked")"; LO_WHY=${LO_WHY%: }; return
  fi
  [ "${state#*$LO_NL}" = "$3$LO_NL${2:-HEAD}" ] || { LO_WHY="its branch or last commit changed meanwhile"; return; }
  if [ -n "${4:-}" ]; then
    real=$(cd "$1" 2>/dev/null && pwd -P) || return
    out=$(find "$real" -mindepth 2 -name .git -print -quit 2>/dev/null) || return
    if [ -n "$out" ]; then
      out=${out#"$real/"}; LO_WHY="another repository or worktree is inside it: ${out%/.git}"; return
    fi
    out=$(git -C "$1" ls-files -v 2>/dev/null) || return
    if printf '%s\n' "$out" | LC_ALL=C grep '^[a-zS]' >/dev/null; then
      LO_WHY="files marked skip-worktree or assume-unchanged"; return
    fi
    # Not readlink: the uutils one stops at the first process of another user.
    out=$(ls -l /proc/[0-9]*/cwd 2>/dev/null | sed -n 's|^.*/cwd -> ||p')
    [[ -n $out && $OSTYPE == linux* ]] || LO_NOPROC=1   # Git Bash shows only its own programs there
    case "$LO_NL$out$LO_NL" in
      *"$LO_NL$real$LO_NL"* | *"$LO_NL$real/"*) LO_WHY="a program is running in it"; return ;;
    esac
  fi
  # The options are explicit: status.showUntrackedFiles=no would hide untracked files.
  out=$(GIT_OPTIONAL_LOCKS=0 git -C "$1" -c core.quotePath=false status --porcelain --untracked-files=normal \
    --ignore-submodules=none ${4:+--ignored} 2>/dev/null) || return
  LO_WHY=""
  while IFS= read -r line; do
    case $line in
      "") continue ;;
      "!! "*) line=${line#???}; line=${line#\"}; line=${line%\"} ;;   # quoted when it holds a space
      *) LO_WHY="changed or untracked files"; return ;;
    esac
    case /$line in
      */node_modules/ | */__pycache__/ | */.pytest_cache/ | */.ruff_cache/ | */.mypy_cache/ | */.venv/ | */venv/) continue ;;
      */.next/ | */.gradle/ | */.coverage | *.pyc | *.tsbuildinfo) continue ;;
      # Build output only when the folder itself is ignored: git also reports one that merely holds nothing but ignored files.
      */obj/ | */target/ | */dist/ | */build/) ! git -C "$1" check-ignore -q -- "$line" || continue ;;
      */bin/) [ ! -d "$1/${line%bin/}obj" ] || ! git -C "$1" check-ignore -q -- "$line" || continue ;;
    esac
    n=$((n + 1))
    [ "$n" -gt 3 ] || names="$names${names:+, }$line"
  done <<<"$out"
  [ "$n" = 0 ] || LO_WHY="ignored files: $names"
  [ "$n" -le 3 ] || LO_WHY="$LO_WHY and $((n - 3)) more"
}

# lo_old_untracked <top>: the untracked files not changed for more than 7 days, one per line.
lo_old_untracked() {
  (
    cd "$1" 2>/dev/null || exit 0
    git ls-files -o --exclude-standard -z 2>/dev/null |
      while IFS= read -r -d '' f; do
        case $f in */) ;; *) printf './%s\0' "$f" ;; esac   # */ is a repository of its own
      done |
      xargs -0 sh -c '[ $# -eq 0 ] || find "$@" -maxdepth 0 -mmin +10080' _ 2>/dev/null |
      sed 's|^\./||'
  )
}

_lo_add() { LO_OUT="$LO_OUT$1$LO_S$2$LO_S$3$LO_S$4$LO_S$5$LO_S$6$LO_S$7$LO_NL"; }

# _lo_how <branch> <sha>: sets _lo_in (in the trunk), _lo_pr (merged pull request with exactly this commit) and
# _lo_on (its name exists on origin).
_lo_how() {
  _lo_in=""; _lo_pr=""; _lo_on=""
  case $_lo_remotes in *"${LO_NL}refs/remotes/origin/$1${LO_NL}"*) _lo_on=1 ;; esac
  case $_lo_merged in *"${LO_NL}refs/heads/$1${LO_NL}"*) _lo_in=trunk ;; esac
  case $_lo_prs in *"${LO_NL}$1	$2	${LO_TRUNK:-?}${LO_NL}"*) _lo_pr=pr ;; esac
}

lo_scan() {
  local top=$1 fast=${3:-} trees refs path ref sha name how deep here n=0 used="$LO_NL"
  LO_OUT=""; LO_NOPROC=""
  _lo_prs="$LO_NL$2$LO_NL"
  lo_trunk "$top"
  lo_keep "$top"
  _lo_merged="$LO_NL"
  [ -z "$LO_REF" ] ||
    _lo_merged="$LO_NL$(git -C "$top" for-each-ref --merged="$LO_REF" --format='%(refname)' refs/heads 2>/dev/null)$LO_NL"
  # Not %(upstream:track): it counts commits ahead and behind for every branch, too slow at session start.
  _lo_remotes="$LO_NL$(git -C "$top" for-each-ref --format='%(refname)' refs/remotes/origin 2>/dev/null)$LO_NL"
  refs=$(git -C "$top" for-each-ref --format='%(refname)%1f%(objectname)%1f%(upstream:remotename)%1f%(upstream:remoteref)' refs/heads 2>/dev/null)

  trees=$(git -C "$top" worktree list --porcelain 2>/dev/null | awk -v s="$LO_S" '
    function out() { if (p != "") print p s b s h }
    /^worktree / { out(); p = substr($0, 10); b = h = "" }
    /^HEAD /     { h = $2 }
    /^branch /   { b = substr($0, 8) }
    END { out() }')

  # Worktrees. The first one listed is the main checkout.
  while IFS=$LO_S read -r path ref sha; do
    used="$used$ref$LO_NL"; n=$((n + 1)); here=""
    [ -n "$path" ] || continue
    ! [ "$path" -ef "$top" ] || here=1
    [ "$n" -gt 1 ] || [ -n "$here" ] || continue
    name="(no branch)"; _lo_in=""; how=""
    if [ -n "$ref" ]; then
      name=${ref#refs/heads/}
      case $LO_KEEP in *" $name "*) continue ;; esac
      _lo_how "$name" "$sha"
      # Pushed to origin under its own name, and no longer there.
      [ -n "$_lo_on" ] || case "$LO_NL$refs$LO_NL" in
        *"$LO_NL$ref$LO_S$sha${LO_S}origin$LO_S$ref$LO_NL"*) how=$_lo_in ;;
      esac
      how=${_lo_pr:-$how}
    fi
    [ -z "$fast" ] || [ -n "$how" ] || continue
    if [ -n "$here" ]; then   # never the folder somebody stands in
      LO_WHY="finished, but you are in it: run cct-clean from another checkout"
      [ "$n" -gt 1 ] || LO_WHY="finished: switch to $LO_TRUNK, then run cct-clean again"
      [ -z "$how" ] || [ -n "$fast" ] || _lo_add yours worktree "$name" "$path" "$sha" "" "$LO_WHY"
      continue
    fi
    deep=$how; [ -z "$fast" ] || deep=""
    lo_tree_why "$path" "$ref" "$sha" "$deep"
    if [ -n "$LO_WHY" ]; then _lo_add yours worktree "$name" "$path" "$sha" "" "$LO_WHY"
    elif [ -n "$how" ]; then _lo_add safe worktree "$name" "$path" "$sha" "$how" ""
    elif [ -z "$ref" ]; then _lo_add yours worktree "$name" "$path" "$sha" "" "no branch is checked out"
    elif [ -z "$_lo_in" ]; then _lo_add yours worktree "$name" "$path" "$sha" "" "commits not in the trunk"
    fi   # else no own commits: work about to start
  done <<<"$trees"

  # Branches without a worktree.
  while IFS=$LO_S read -r ref sha _; do
    name=${ref#refs/heads/}
    [ -n "$ref" ] || continue
    case $used in *"$LO_NL$ref$LO_NL"*) continue ;; esac
    case $LO_KEEP in *" $name "*) continue ;; esac
    # The branch of a harness worktree that still exists: its agent may be at work, so no word at session start.
    [ -z "$fast" ] || case "$name$LO_NL$trees" in worktree-agent-*"/${name#worktree-}$LO_S"*) continue ;; esac
    _lo_how "$name" "$sha"
    if [ -n "$_lo_pr" ]; then _lo_add safe branch "$name" "" "$sha" pr ""
    elif [ -z "$_lo_in" ]; then _lo_add yours branch "$name" "" "$sha" "" "commits not in the trunk"
    elif [ -n "$_lo_on" ]; then _lo_add yours branch "$name" "" "$sha" "" "already in $LO_TRUNK, still on origin"
    else _lo_add safe branch "$name" "" "$sha" trunk ""
    fi
  done <<<"$refs"
}
