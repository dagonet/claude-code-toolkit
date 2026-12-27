#!/usr/bin/env bash
# Finished branches and worktrees (B-45, v7.6.0). Sourced by hooks/order-brief.sh and bin/cct-clean. Local git only.
#
# lo_scan <top> <merged pull requests> [fast]: sets LO_TRUNK, LO_REFS and LO_OUT, one record per line, fields
# separated by $LO_S:  group(safe|yours) kind(branch|worktree) name path sha how(trunk|pr) why
# <top> is the current work tree; <merged pull requests> is one "head<TAB>sha<TAB>base" line each, or empty.
# fast: only what can be safe (the session line), so no `git status` for a worktree that is not finished.
#
# Safe means nothing is lost: the last commit is in the trunk, or a pull request into the trunk was merged with
# exactly this commit. A worktree on a trunk commit also needs its branch pushed and gone from the remote: a new
# branch without commits is work about to start. Anything that cannot be read is "yours".

LO_S=$'\037'
LO_NL='
'

# lo_trunk <top>: origin's default branch, else main or master; LO_REFS holds the refs of it that exist.
lo_trunk() {
  local t r
  LO_TRUNK=""; LO_REFS=""
  t=$(git -C "$1" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
  for t in ${t#origin/} main master; do
    for r in "refs/remotes/origin/$t" "refs/heads/$t"; do
      git -C "$1" show-ref -q --verify "$r" 2>/dev/null && LO_REFS="$LO_REFS${LO_REFS:+ }$r"
    done
    [ -z "$LO_REFS" ] || { LO_TRUNK=$t; return 0; }
  done
  return 1
}

# lo_keep <top>: LO_KEEP, the branches never offered: trunk, main, master and the project's protected list.
lo_keep() {
  local line=""
  [ -r "$1/PROJECT_CONTEXT.md" ] &&
    line=$(sed -n 's/^.*\*\*Protected [Bb]ranches\*\*:\(.*\)$/\1/p' "$1/PROJECT_CONTEXT.md" | head -1 | tr ',`\r' '   ')
  LO_KEEP=" main master $LO_TRUNK $line "
}

# lo_clean <worktree>: 0 nothing changed or untracked, 1 something is, 2 cannot be read.
# The options are explicit: status.showUntrackedFiles=no would hide untracked files.
lo_clean() {
  local out
  out=$(GIT_OPTIONAL_LOCKS=0 git -C "$1" status --porcelain --untracked-files=normal --ignore-submodules=none 2>/dev/null) || return 2
  [ -z "$out" ]
}

# lo_old_untracked <top>: the untracked files older than 7 days, one per line.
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

# _lo_how <branch> <sha>: sets _lo_in (in the trunk) and _lo_pr (merged pull request with exactly this commit).
_lo_how() {
  _lo_in=""; _lo_pr=""
  case $_lo_merged in *"${LO_NL}refs/heads/$1${LO_NL}"*) _lo_in=1 ;; esac
  case $_lo_prs in *"${LO_NL}$1	$2	${LO_TRUNK:-?}${LO_NL}"*) _lo_pr=1 ;; esac
}

lo_scan() {
  local top=$1 fast=${3:-} trees refs r path ref sha lock gone_dir name how why n=0 used="$LO_NL" paths="$LO_NL"
  local b obj remote rref up remotes gone="$LO_NL"
  LO_OUT=""
  _lo_prs="$LO_NL$2$LO_NL"
  lo_trunk "$top"
  lo_keep "$top"
  _lo_merged="$LO_NL"
  for r in $LO_REFS; do
    _lo_merged="$_lo_merged$(git -C "$top" for-each-ref --merged="$r" --format='%(refname)' refs/heads 2>/dev/null)$LO_NL"
  done
  refs=$(git -C "$top" for-each-ref --format='%(refname)%1f%(objectname)%1f%(upstream:remotename)%1f%(upstream:remoteref)%1f%(upstream)' refs/heads 2>/dev/null)
  # "gone": pushed under its own name, and that remote branch is no longer there. One listing of the remote refs:
  # %(upstream:track) would count commits ahead and behind for every branch, which costs too much at session start.
  remotes="$LO_NL$(git -C "$top" for-each-ref --format='%(refname)' refs/remotes 2>/dev/null)$LO_NL"
  while IFS=$LO_S read -r b obj remote rref up; do
    [ -n "$remote" ] && [ "$remote" != . ] && [ "$rref" = "$b" ] && [ -n "$up" ] || continue
    case $remotes in *"$LO_NL$up$LO_NL"*) ;; *) gone="$gone$b$LO_NL" ;; esac
  done <<<"$refs"

  trees=$(git -C "$top" worktree list --porcelain 2>/dev/null | awk -v s="$LO_S" '
    function out() { if (p != "") print p s b s h s l s g }
    /^worktree / { out(); p = substr($0, 10); b = h = l = g = "" }
    /^HEAD /     { h = $2 }
    /^branch /   { b = substr($0, 8) }
    /^locked/    { l = "locked" (length($0) > 7 ? ": " substr($0, 8) : "") }
    /^prunable/  { g = 1 }
    END { out() }')
  while IFS=$LO_S read -r path ref sha lock gone_dir; do paths="$paths$path$LO_NL"; used="$used$ref$LO_NL"; done <<<"$trees"

  # Worktrees. The first one listed is the main checkout.
  while IFS=$LO_S read -r path ref sha lock gone_dir; do
    n=$((n + 1))
    [ "$n" -gt 1 ] && [ -n "$path" ] && ! [ "$path" -ef "$top" ] || continue
    name=${ref#refs/heads/}
    if [ -n "$ref" ]; then
      case $LO_KEEP in *" $name "*) continue ;; esac
      _lo_how "$name" "$sha"
    else
      name="(no branch)"; _lo_in=""; _lo_pr=""
    fi
    how=""
    if [ -n "$_lo_in" ]; then case $gone in *"$LO_NL$ref$LO_NL"*) how=trunk ;; esac; fi
    [ -n "$how" ] || { [ -n "$_lo_pr" ] && how=pr; }
    [ -n "$how" ] && [ -n "$_lo_in" ] && how=trunk
    [ -z "$fast" ] || [ -n "$how" ] || continue
    why=""
    if [ -n "$lock" ]; then why=$lock
    elif [ -n "$gone_dir" ] || [ ! -d "$path" ]; then why="its directory is missing (git worktree prune)"
    else
      case $paths in *"$LO_NL$path/"*) why="another worktree is inside it" ;; esac
      if [ -z "$why" ]; then
        lo_clean "$path"
        case $? in 1) why="changed or untracked files" ;; 2) why="its state cannot be read" ;; esac
      fi
    fi
    if [ -z "$why" ] && [ -n "$how" ]; then
      _lo_add safe worktree "$name" "$path" "$sha" "$how" ""
      continue
    fi
    if [ -z "$why" ]; then
      if [ -z "$ref" ]; then why="no branch is checked out"
      elif [ -z "$_lo_in" ]; then why="commits not in the trunk"
      else continue   # no own commits: work about to start
      fi
    fi
    _lo_add yours worktree "$name" "$path" "$sha" "" "$why"
  done <<<"$trees"

  # Branches without a worktree.
  while IFS=$LO_S read -r ref sha _; do
    name=${ref#refs/heads/}
    [ -n "$ref" ] || continue
    case $used in *"$LO_NL$ref$LO_NL"*) continue ;; esac
    case $LO_KEEP in *" $name "*) continue ;; esac
    _lo_how "$name" "$sha"
    # The harness's own branch of a worktree that switched to another branch: its agent may still be at work.
    case $name in
      worktree-agent-*)
        case $paths in *"/${name#worktree-}$LO_NL"*)
          _lo_add yours branch "$name" "" "$sha" "" "its agent worktree still exists"; continue ;;
        esac ;;
    esac
    if [ -n "$_lo_in" ]; then _lo_add safe branch "$name" "" "$sha" trunk ""
    elif [ -n "$_lo_pr" ]; then _lo_add safe branch "$name" "" "$sha" pr ""
    else _lo_add yours branch "$name" "" "$sha" "" "commits not in the trunk"
    fi
  done <<<"$refs"
}
