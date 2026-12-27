#!/usr/bin/env bash
# PreToolUse hook: refuse a pull request that names no backlog item (v6.3, backlog discipline), and a merge without
# the user's consent and the state that goes with it (v7.4.0, merge consent).
# Matcher: mcp__MCP_DOCKER__create_pull_request (PR creation) and the MCP merge tools
# mcp__MCP_DOCKER__merge_pull_request|mcp__.*__merge_pull_request (any GitHub server) and the auto-merge tools
# mcp__github-tools__github_pr_auto_merge|mcp__plugin_github-tools_github-tools__github_pr_auto_merge
# (the merge second line), and `gh pr create` / `gh pr merge` in a Bash or PowerShell command (the dispatcher's
# bash and powershell tables, before pre-commit-test; the root .claude/settings.json registers it on Bash|PowerShell).
#
# Fail CLOSED, class project, independent of `**Gate**:` (no Gate line still means the check runs).
# Escape hatch: <cwd>/.claude/git-guard-off opens creates, never a pull request merge (the user can always merge): under
# it a command is refused only when Step A sees the verb merge or a built one and it is no plain create.
# A create uses no state files, and no network except in open-brain mode.
#
# EVERY MERGE, every mode, before the item check: mc_judge (hooks/lib/merge-consent.sh) needs consent, the newest
#   trunk, a passed gate, a review record and no always-ask path; it asks GitHub and the remote. The number and the
#   repository come from tool_input.pullNumber/owner/repo. The auto-merge tools and every merge through the gh command
#   are refused: the one way for an agent is the GitHub MCP tool merge_pull_request.
#
# THE DOCS ANSWER (v7.6.0), creations only, every mode: when <base>...HEAD changes no document (README*, docs/, *.md
#   except PROJECT_STATE.md) and more than PROJECT_STATE.md, the PR body needs a line `Docs: none, <reason>` (two words
#   or more; not in a quote, code or a comment). A refusal of the item check names a missing line too.
#   ISSUE MODE compares only when the line is missing, so it then needs the PR's own checkout, pushed; a refusal for
#   that offers the line.
#
# MODE is `Task source` in the repo root's PROJECT_CONTEXT.md, read by hooks/lib/backlog.sh: exactly `plan-files` = file
#   mode, `github-issues` = issue mode, `open-brain` = brain mode, anything else or missing = refuse.
# ISSUE MODE: the PR body holds a closing keyword plus `#<n>` (close/closes/closed, fix/fixes/fixed,
#   resolve/resolves/resolved; a cross-repo owner/repo#n does not count), or a line that is exactly `Item: none`.
#   A create reads the body it is given. A merge takes the issues it closes from GitHub's own list (mc_judge's gh
#   call), never from words in the body: one of them the goal (label `goal` or title `Goal: ...`) or unreadable =
#   refuse, also next to `Item: none`; else one open issue of this repository, or the line `Item: none`, passes.
#   KNOWN LIMIT: that list holds the body's keywords and the linked issues. A closing keyword in a commit message or in
#   the merge call's own message closes its issue too and is not seen.
# BRAIN MODE (create and merge): the trailers `Item: <id>` (T-12, 12 or the full id) or `Item: none` of the commits in
#   <base>..HEAD. Every id named must be an item of this project that is not finished and not the goal (`Goal: ...`);
#   `none` counts only when no id is named. The backlog cannot be read: a create passes with a note, a merge is refused.
#   hooks/backlog-finish.sh sets the items to done after the merge.
# FILE MODE (create and merge): the checkout's HEAD against refs/remotes/origin/<base>, in this order:
#   1. the diff touches only PROJECT_STATE.md (grooming): allowed;
#   2. a commit in <base>..HEAD carries the trailer `Item: none`: allowed;
#   3. the base's PROJECT_STATE.md lacks `## Backlog` with ### Untriaged / ### Ranked / ### Done: refuse (first PR
#      after the update adds the headings and carries the trailer);
#   4. a B-<n> is in the base's Untriaged or Ranked, not in the base's Done, in HEAD's Done and not in HEAD's
#      Untriaged or Ranked: allowed (a move);
#   5. otherwise refuse. An id that appears only in HEAD's Done, sits in the base's Done too, or stays open in HEAD
#      is not a move.
# BASE is tool_input.base, else the local refs/remotes/origin/HEAD, else refuse "pass --base"; `main` is never
#   assumed. A missing refs/remotes/origin/<base> refuses "fetch first".
# HEAD is tool_input.head (an `owner:` prefix stripped), else the checkout's current branch. A checkout on any
#   other branch refuses "run from the PR's own checkout"; HEAD not equal to refs/remotes/origin/<head> refuses
#   "push first". A create only.
#   Base and head must be plain branch names (git check-ref-format --branch, no `@{`), else refuse.
# MERGE, file and brain mode: the item check reads the cwd checkout's HEAD, whatever its branch; mc_judge refuses unless the pull request's
#   head on the remote is that HEAD, so merge from the PR's own checkout.
#
# THE gh SHAPES (Bash/PowerShell).
#   STRICT: a shape this hook cannot judge is refused with ONE fix text, never parsed.
#   Every Bash call runs this guard, so it copies gate-before-merge's early exit (no git/gh/sh/source/ps1 word, no
#   backslash, `$`, backtick, glob or `(` in the quote-stripped text: exit 0 before git-cmd.sh is sourced).
#   gc_dir_rule (as in gate-before-merge) allows ONE leading `cd <abs dir> &&`, judges in that directory (GC_CWD_E) and
#   reads script bodies into the command text.
#   STEP A, detection: the typed text plus the script bodies, normalized (quotes removed, newlines to spaces, lowercase;
#   one text deletes backslashes and backticks, the other turns them into spaces and `$`). It must hold the word gh,
#   later the word pr, later one of the words create, new (gh's alias for create) or merge; or a `$` word in place of the
#   verb or of gh (-R/--repo <v> may sit between). No match: exit 0, so everyday text ("Fix PR template", `gh pr view`,
#   `for pr in $(gh pr list)`) stays free.
#   STEP B, a match must be the ONE plain shape in the typed command: a single segment (pipes, ;, &&, ||, &, newlines
#   count; the one leading cd && does not), the literal words `gh pr`, optionally -R/--repo <v>, then create, new or
#   merge as a plain unquoted word, then flags; no `&`, `$(`, backtick or process substitution in it. Anything else
#   (a chain, env/sudo/bash -c, a quoted or $ word, a script body that matched) is refused without analysis.
#   KNOWN LIMITS. Accepted: a `git commit -m` or echo whose text holds the words gh, pr and create/new/merge, in any
#   order, or a backticked or `$` word before pr and a verb after it, is refused too (move that text into a file). Unseen: xargs, running ./x.sh directly, PowerShell `& x.ps1`, nested scripts, and
#   interpreters (python, make); `gh alias`; `gh api` on the pulls endpoints (create, merge); other GitHub MCP servers'
#   create tools, such as the official github plugin's (mcp__plugin_github_github__create_pull_request), which the
#   matcher does not name; a command word or verb built so that neither the words gh, pr and a verb
#   nor a `$` next to pr appear (`$G pr create` with G set elsewhere is caught only because a verb follows a `$` word);
#   a glob or brace in the verb (`mer?e` matching a file, `m{e,}rge`).
#   Only these flags are read, from the plain segment: --base/-B and --head/-H (create), --body-file/-F (create); a
#   value flag given twice, or a --title/-t value holding a flag-shaped word, is refused.
#   BASE: --base/-B, else refs/remotes/origin/HEAD, else refuse. HEAD: --head/-H, else the checkout's branch.
#   BODY (create only, BOTH modes): read ONLY from --body-file/-F, by this hook. --body, -b, --fill, --fill-first,
#   --fill-verbose, --template, --editor, --web, or no body file at all: refused, "use --body-file"; the file must
#   exist and be readable. The quote-stripping segment split cannot read a literal body safely. The file's CONTENT is
#   read for the docs line in every mode, and for the item in issue mode only.
#   A plain merge is refused in both modes, whatever its flags, with the MCP tool's name.

trap '[ "$?" = 127 ] && exit 2' EXIT   # the registration wrapper's 127->2, in-hook (same as gate-before-merge.sh)

# Read and parse the payload BEFORE sourcing git-cmd.sh (1800 lines), so a call that cannot hold a refusal exits
# without loading it. ONE parse: gc_read_stdin --preparsed takes the result over.
case ${BASH_SOURCE[0]} in */*) cctg_dir=${BASH_SOURCE[0]%/*} ;; *) cctg_dir=. ;; esac
jlib="$cctg_dir/lib/json.sh"
[ -f "$jlib" ] || { echo "BLOCKED: backlog-item-check: $jlib missing -- run /cct:sync-template step 6b (hooks/lib/json.sh)" >&2; exit 2; }
. "$jlib"
if [ "${CCTD_MEMO[1]+set}" = set ]; then GC_PRE_JSON=${CCTD_MEMO[1]}; else GC_PRE_JSON=$(cat); fi
json_payload "$GC_PRE_JSON"; GC_PREPARSED=$?
if [ "$GC_PREPARSED" = 0 ] && [ -n "$JP_CMD" ]; then
  case "$JP_TOOL" in
    Bash|PowerShell)
      # gate-before-merge's early exit, verbatim in effect (see its comment): a word that could be gh, git or a shell,
      # or a character that can build one, keeps the call; everything else exits before git-cmd.sh (1800 lines) is
      # sourced. An unparseable payload, an empty command and every other tool fall through to the checks below.
      _np_q=${JP_CMD//[\"\']/}
      _np_dot='\.([[:space:]]|$)'
      if [[ $_np_q == *[Gg][Ii][Tt]* || $_np_q == *[Gg][Hh]* || $_np_q == *[Ss][Hh]* ||
            $_np_q == *[Ss][Oo][Uu][Rr][Cc][Ee]* || $_np_q == *[Pp][Ss]1* ||
            $_np_q == *'\'* || $_np_q == *'$'* || $_np_q == *'`'* || $_np_q == *[*?[]* ||
            $_np_q == *'('* || $_np_q =~ $_np_dot ]]; then
        :
      else
        exit 0
      fi ;;
  esac
fi

lib="$cctg_dir/lib/git-cmd.sh"
[ -f "$lib" ] || { echo "BLOCKED: backlog-item-check: $lib missing -- run /cct:sync-template step 6b (hooks/lib/git-cmd.sh)" >&2; exit 2; }
_np_jp=$JSON_PARSER   # git-cmd.sh re-sources json.sh, which resets the parser memo
. "$lib"
JSON_PARSER=$_np_jp
command -v gc_current_branch >/dev/null 2>&1 || { echo "BLOCKED: backlog-item-check: $lib is present but corrupt (gc_current_branch undefined) -- refusing" >&2; exit 2; }

# bic_refuse <text>: the one refusal shape. exit 2, stderr starts with the hook name, the text names the fix.
# BIC_DOCS holds the missing docs line of a create (see bic_docs_check), so that one refusal names both.
# BIC_WHY follows every refusal while it is set (see bic_issue_create).
BIC_DOCS=""; BIC_WHY=""
BIC_NOTE=""   # what a create that passes says to the agent (bic_notes)
bic_refuse() {
  printf 'BLOCKED: backlog-item-check: %s%s%s\n' "$1" "${BIC_WHY:+ $BIC_WHY}" "${BIC_DOCS:+ Also: $BIC_DOCS}" >&2
  exit 2
}

# bic_raw_merge: 0 when the raw payload names a pull request merge. Only for a call that could not be read: the kill
# switch does not open a merge there either.
bic_raw_merge() {
  case $GC_PRE_JSON in *merge_pull_request*|*pr_auto_merge*) return 0 ;; esac
  gc_has_ghpr_merge "$GC_PRE_JSON"
}

# A payload that did not parse (or no JSON parser) is refused here, with this hook's own prefix, before gc_read_stdin
# would refuse it under the generic one. The kill switch is read from the process cwd, as gc_read_stdin does.
if [ "$GC_PREPARSED" != 0 ]; then
  GC_CWD=$(pwd)
  gc_guard_off && ! bic_raw_merge && exit 0
  bic_refuse "the hook payload did not parse, or no JSON parser (node, python3 or jq) is on PATH, so this check cannot judge the call: re-run it, or install a parser."
fi
gc_read_stdin --preparsed
BIC_OFF=0   # 1 = the kill switch is there: from here on only a pull request merge is judged
if gc_guard_off; then
  BIC_OFF=1
  case $GC_TOOL in Bash|PowerShell|mcp__*__merge_pull_request|mcp__*__github_pr_auto_merge) ;; *) exit 0 ;; esac
fi

CWD="$GC_CWD"

# bic_branch_name <name>: 0 when <name> is a plain branch name. `~1`, `^`, `@{0}` and `@{-1}` would widen what
# rev-parse resolves, so `@{` is refused outright on top of git check-ref-format --branch.
bic_branch_name() {
  case "$1" in *'@{'*) return 1 ;; esac
  git check-ref-format --branch "$1" >/dev/null 2>&1
}

# bic_refs <create|merge> <base> <head>: sets BIC_BASE_REF (refs/remotes/origin/<base>) and, for a create, BIC_HEAD, or
# refuses. Empty arguments mean "not given": the base falls back to the local origin/HEAD, the head to the checkout's
# current branch. A merge needs no branch and no push check: mc_judge has proved that HEAD is the pull request's head.
bic_refs() {
  local base=$2 head=$3 cur sym bsha hsha
  if [ -z "$base" ]; then
    sym=$(git -C "$CWD" symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null)
    base=${sym#refs/remotes/origin/}
    [ -n "$sym" ] && [ "$base" != "$sym" ] && [ -n "$base" ] ||
      bic_refuse "no base branch given and refs/remotes/origin/HEAD is not set: pass --base <branch> (MCP: the base argument), or run \`git remote set-head origin -a\`."
  fi
  bic_branch_name "$base" || bic_refuse "base '$base' is not a branch name (no revision expressions such as ~ or @{}): pass --base <branch>."
  BIC_BASE_REF="refs/remotes/origin/$base"
  bsha=$(git -C "$CWD" rev-parse --verify -q "$BIC_BASE_REF^{commit}" 2>/dev/null)
  [ -n "$bsha" ] || bic_refuse "$BIC_BASE_REF does not exist locally: fetch first (\`git fetch origin $base\`), this check uses no network."
  [ "$1" != merge ] || return 0
  cur=$(gc_current_branch "$CWD")
  head=${head#*:}   # an owner:branch prefix
  if [ -z "$head" ]; then
    [ -n "$cur" ] || bic_refuse "the checkout is on a detached HEAD and no head branch was given: run from the PR's own checkout, on the PR's branch."
    head=$cur
  fi
  bic_branch_name "$head" || bic_refuse "head '$head' is not a branch name (no revision expressions such as ~ or @{}): run from the PR's own checkout."
  BIC_HEAD=$head
  [ "$cur" = "$head" ] || bic_refuse "this checkout is on '${cur:-detached HEAD}', the PR's head is '$head': run from the PR's own checkout."
  hsha=$(git -C "$CWD" rev-parse --verify -q "HEAD^{commit}" 2>/dev/null)
  [ -n "$hsha" ] && [ "$hsha" = "$(git -C "$CWD" rev-parse --verify -q "refs/remotes/origin/$head^{commit}" 2>/dev/null)" ] ||
    bic_refuse "HEAD is not equal to refs/remotes/origin/$head: push first (\`git push -u origin $head\`), this check uses no network."
  return 0
}

# bic_ids <ref> <state-regex>: B-<n> numbers listed under the `### <state>` subsections of `## Backlog` in
# <ref>:PROJECT_STATE.md, one per line. state-regex is an awk regex over the subsection name (Untriaged|Ranked, Done).
bic_ids() {
  git -C "$CWD" show "$1:PROJECT_STATE.md" 2>/dev/null | awk -v want="$2" '
    /^## / { inb = ($0 ~ /^## Backlog[[:space:]]*$/); sec = ""; next }
    inb && /^### / { s = $0; sub(/^### /, "", s); sub(/[[:space:]]+$/, "", s); sec = s; next }
    inb && sec != "" && sec ~ ("^(" want ")$") && /^[[:space:]]*[-*][[:space:]]+B-[0-9]+([^0-9]|$)/ {
      l = $0; sub(/^[[:space:]]*[-*][[:space:]]+B-/, "", l); sub(/[^0-9].*$/, "", l); print l }'
}

# bic_has_shape <ref>: 0 when <ref>:PROJECT_STATE.md holds `## Backlog` with the three subsections.
bic_has_shape() {
  local n
  n=$(git -C "$CWD" show "$1:PROJECT_STATE.md" 2>/dev/null | awk '
    /^## / { inb = ($0 ~ /^## Backlog[[:space:]]*$/); next }
    inb && /^### Untriaged[[:space:]]*$/ { u = 1 }
    inb && /^### Ranked[[:space:]]*$/ { r = 1 }
    inb && /^### Done[[:space:]]*$/ { d = 1 }
    END { print u + r + d }')
  [ "$n" = 3 ]
}

# bic_trailers: the `Item:` values of the commits in <base>..HEAD (each commit's last trailer block), trimmed.
bic_trailers() {
  local v
  v=$(git -C "$CWD" log --format='%(trailers:key=Item,valueonly)' "$BIC_BASE_REF..HEAD" 2>/dev/null) || return 1
  printf '%s\n' "$v" | sed -E 's/^[[:space:]]+//;s/[[:space:]]+$//'
}

# bic_file_ok: file mode, after bic_refs. Returns 0 on an exempt diff, an `Item: none` trailer or a move. Otherwise
# returns 1 and sets BIC_MSG to the refusal text. Order: exempt, trailer, base shape, move, refuse.
bic_file_ok() {
  local names trailers moved bdone hopen id
  if ! names=$(git -C "$CWD" diff --no-renames --name-only "$BIC_BASE_REF...HEAD" 2>/dev/null); then
    BIC_MSG="cannot read the diff of HEAD against $BIC_BASE_REF: run from the PR's own checkout."; return 1
  fi
  [ "$names" = PROJECT_STATE.md ] && return 0
  if ! trailers=$(bic_trailers); then
    BIC_MSG="cannot read the commits of $BIC_BASE_REF..HEAD: run from the PR's own checkout."; return 1
  fi
  printf '%s\n' "$trailers" | grep -qx 'none' && return 0
  if ! bic_has_shape "$BIC_BASE_REF"; then
    BIC_MSG="$BIC_BASE_REF has no \`## Backlog\` with the subsections ### Untriaged, ### Ranked and ### Done in PROJECT_STATE.md: add the three headings in this PR and commit with trailer \`Item: none\`. The trailer must sit in the last paragraph of the commit message."
    return 1
  fi
  # A move: open in the base (Untriaged or Ranked, and not already in the base's Done), in HEAD's Done, and no longer
  # open in HEAD. An id in both lists of the base is stale state, never a move; an id left open in HEAD was copied.
  moved=$(bic_ids "$BIC_BASE_REF" 'Untriaged|Ranked')
  bdone=$(bic_ids "$BIC_BASE_REF" 'Done')
  hopen=$(bic_ids HEAD 'Untriaged|Ranked')
  for id in $(bic_ids HEAD 'Done'); do
    printf '%s\n' "$moved" | grep -qx "$id" || continue
    printf '%s\n' "$bdone" | grep -qx "$id" && continue
    printf '%s\n' "$hopen" | grep -qx "$id" && continue
    return 0
  done
  BIC_MSG="this PR moves no backlog item out of Untriaged/Ranked into \`### Done\` (an id only in HEAD's Done, already in the base's Done, or still open in HEAD is not a move): move the item into \`### Done\` in this PR, or commit with trailer \`Item: none\` (T1 only). The trailer must sit in the last paragraph of the commit message."
  return 1
}

BIC_KW='([Cc][Ll][Oo][Ss][Ee][SsDd]?|[Ff][Ii][Xx]([Ee][SsDd])?|[Rr][Ee][Ss][Oo][Ll][Vv][Ee][SsDd]?)'

# bic_body_ok <body>: issue mode. Returns 0 on a closing keyword plus #<n> (same repo) or a line that is exactly
# `Item: none`; otherwise returns 1 and sets BIC_MSG. Explicit character classes, not -i: no locale folding.
bic_body_ok() {
  local body
  body=$(printf '%s\n' "$1" | tr -d '\r')
  printf '%s\n' "$body" | grep -Eq "(^|[^[:alnum:]_])${BIC_KW}[[:space:]]+#[0-9]+([^[:alnum:]_]|\$)" && return 0
  printf '%s\n' "$body" | grep -qx 'Item: none' && return 0
  BIC_MSG="the PR body names no item: put a closing keyword and the issue in the body (\`Closes #<n>\`, \`Fixes #<n>\` or \`Resolves #<n>\`; a cross-repo owner/repo#<n> does not count), or a line that is exactly \`Item: none\` (T1 only)."
  return 1
}


# bic_docs_line <body>: 0 when the body has a line `Docs: none, <reason>` of two words or more. Fenced code and HTML
# comments are dropped first; a quote, inline code and an indented block fail the line's own start. Only a `<!--` at the
# start of a line opens a comment over several lines: one in the text would hide the rest of the body.
# A word is a part between blanks with a letter or digit of any script: bytes above 127 count (LC_ALL=C), after the
# UTF-8 punctuation U+0080-00BF and U+2000-207F (dashes, quotes, the ellipsis) is taken out.
bic_docs_line() {
  printf '%s\n' "$1" | tr -d '\r' | LC_ALL=C awk '
    fence != "" { s = $0; sub(/^ ? ? ?/, "", s); if (index(s, fence) == 1 && s ~ /^(````*|~~~~*)[ \t]*$/) fence = ""; next }
    com { i = index($0, "-->"); if (!i) next; $0 = "x" substr($0, i + 3); com = 0 }   # "x": not at a line start
    /^ ? ? ?(```[^`]*$|~~~)/ { match($0, /(````*|~~~~*)/); fence = substr($0, RSTART, RLENGTH); next }
    { while (i = index($0, "<!--")) {
        rest = substr($0, i + 4); j = index(rest, "-->")
        if (!j) { if (substr($0, 1, i - 1) ~ /^ ? ? ?$/) { com = 1; next }; break }
        $0 = substr($0, 1, i - 1) substr(rest, j + 3) } }
    /^ ? ? ?[Dd][Oo][Cc][Ss]:[ \t]*[Nn][Oo][Nn][Ee][ \t]*,/ {
      sub(/^[^,]*,/, ""); gsub(/\302[\200-\277]|\342[\200\201][\200-\277]/, "")
      n = split($0, w, " "); c = 0
      for (i = 1; i <= n; i++) if (w[i] ~ /[0-9A-Za-z\200-\377]/) c++
      if (c >= 2) ok = 1 }
    END { exit !ok }'
}

# bic_docs_check <body>: a create, after bic_refs. Sets BIC_DOCS when the diff needs a docs line and the body has none.
# --no-renames: a moved or deleted document counts as a change.
bic_docs_check() {
  local names
  bic_docs_line "$1" && return 0
  names=$(git -C "$CWD" -c core.quotepath=false diff --no-renames --name-only "$BIC_BASE_REF...HEAD" 2>/dev/null) ||
    bic_refuse "cannot list the changed files of HEAD against $BIC_BASE_REF: run from the PR's own checkout."
  [ "$names" != PROJECT_STATE.md ] || return 0
  printf '%s\n' "$names" | grep -vx 'PROJECT_STATE.md' | grep -qE '(^|/)README[^/]*$|(^|/)docs/|\.md$' && return 0
  BIC_DOCS="this PR changes no document (README*, docs/, *.md other than PROJECT_STATE.md): update the document it affects, or give the PR body a line of its own \`Docs: none, <reason>\`, the reason two words or more, for example \`Docs: none, tests only\` (not in a quote, code block or comment)."
}

# bic_docs_done: the item check has passed, so a missing docs line is now the refusal.
bic_docs_done() {
  [ -n "$BIC_DOCS" ] || return 0
  local BIC_MSG=$BIC_DOCS
  BIC_DOCS=""
  bic_refuse "$BIC_MSG"
}

# bic_issue_create <base> <head> <body>: issue mode. The body answers the item check by itself; the docs answer needs
# the local comparison only without its line. A comparison that cannot be made is refused with the reason for it, the
# line as the way out, and the missing item.
bic_issue_create() {
  local item=""
  bic_body_ok "$3" || item=1   # BIC_MSG keeps its text
  if ! bic_docs_line "$3"; then
    BIC_WHY="This is needed to see whether this pull request changes a document; if it changes none, add the line \`Docs: none, <reason>\` (two words or more) to its body.${item:+ Also: $BIC_MSG}"
    bic_refs create "$1" "$2"
    bic_docs_check "$3"
    BIC_WHY=""
  fi
  [ -z "$item" ] || bic_refuse "$BIC_MSG"
  bic_docs_done
}

# bic_issue_merge: issue mode, after bic_consent. MC_CLOSES holds the issues of this repository that GitHub closes with
# the merge, MC_BODY the body GitHub has. An unreadable issue may be the goal, so it refuses.
bic_issue_merge() {
  local n state open=0
  for n in $MC_CLOSES; do
    state=$(_bl_issue_item "$BIC_TOP" "$n") ||
      bic_refuse "cannot read issue #$n, which this merge closes, with gh: try again, or the user merges."
    case $state in
      *$'\t'goal) bic_refuse "this merge would close issue #$n, the goal: take its closing keyword or its link out of the pull request and name the issue this work belongs to." ;;
      done) ;;
      *) open=1 ;;
    esac
  done
  [ "$open" = 0 ] || return 0
  printf '%s\n' "$MC_BODY" | tr -d '\r' | grep -qx 'Item: none' && return 0
  bic_refuse "this merge closes no open issue of this repository (GitHub's own list; a keyword in code, or an issue that is closed or elsewhere, does not count): put \`Closes #<n>\` with an open issue in the PR body, or a line that is exactly \`Item: none\` (T1 only)."
}

# bic_unread <create|merge>: brain mode, the backlog cannot be read. A merge waits; a create passes with one note.
bic_unread() {
  [ "$1" != merge ] || bic_refuse "cannot read the open-brain backlog, so a merge waits: check \`brain task list\` and try again, or the user merges."
  BIC_NOTE=" cannot read the open-brain backlog, so the item of this pull request was not checked."
}

# bic_notes <body>: after a create has passed, one line for the agent when there is something to say. Plain ASCII without
# quotes, so that it needs no JSON escaping.
bic_notes() {
  local n
  n=$(printf '%s' "$1" | wc -w); n=$((n))
  [ "$n" -le 300 ] || BIC_NOTE="$BIC_NOTE this pull request's text has $n words, and the rule is at most about 200. Shorten it when it is open, but keep failed or skipped checks, risks and decisions."
  [ -z "$BIC_NOTE" ] || printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"backlog-item-check:%s"}}\n' "$BIC_NOTE"
}

# bic_brain <create|merge>: brain mode, after bic_refs.
bic_brain() {
  local vals ids id rows rc row state title
  vals=$(bic_trailers) || bic_refuse "cannot read the trailers of $BIC_BASE_REF..HEAD: run from the PR's own checkout."
  ids=$(printf '%s\n' "$vals" | grep -vx -e none -e '')
  if [ -z "$ids" ]; then
    printf '%s\n' "$vals" | grep -qx none && return 0
    bic_refuse "no commit of the pull request names its open-brain item: add the trailer \`Item: <id>\` (T-12, 12 or the full id), or \`Item: none\` (T1 only), in the last paragraph of a commit message."
  fi
  case $(printf '%s' "$ids" | tr -d '\n') in
    *[!A-Za-z0-9-]*) bic_refuse "an Item trailer holds something that is not an item id: one id per \`Item:\` line (T-12, 12 or the full id)." ;;
  esac
  # one call for all ids
  rows=$(_bl_brain "$BIC_TOP" open,in_progress,blocked,done); rc=$?
  [ "$rc" = 0 ] || [ "$rc" = 4 ] || { bic_unread "$1"; return 0; }
  for id in $ids; do
    row=$(printf '%s\n' "$rows" | bl_find "$id")
    if [ -z "$row" ]; then
      [ "$rc" != 4 ] || { bic_unread "$1"; return 0; }   # a full page: the item may be on the next one
      bic_refuse "no open-brain item $id in this project: name an item that exists (\`brain task list\`)."
    fi
    row=${row#*$'\t'}; state=${row%%$'\t'*}; title=${row#*$'\t'}
    [ "$state" != done ] || bic_refuse "open-brain item $id is finished: name an unfinished item, or open a new one."
    case $title in Goal:*) bic_refuse "open-brain item $id is the goal, not an item for a pull request: name the item this work belongs to." ;; esac
  done
}

# bic_auto: an auto-merge is never consented.
bic_auto() {
  bic_refuse "an auto-merge lands whatever is pushed later, unseen: once the pull request is ready, merge it with the GitHub MCP tool merge_pull_request, or ask the user."
}

# bic_consent: mc_judge for one merge (BIC_TOP, BIC_PR, BIC_REPO and BIC_SHA are set). The library is loaded for a merge only.
bic_consent() {
  local mclib="$cctg_dir/lib/merge-consent.sh"
  [ -f "$mclib" ] || bic_refuse "$mclib missing -- run /cct:sync-template step 6b (hooks/lib/merge-consent.sh)"
  . "$mclib"
  command -v mc_judge >/dev/null 2>&1 || bic_refuse "$mclib is present but corrupt (mc_judge undefined) -- refusing"
  mc_judge "$BIC_TOP" "$BIC_PR" "$BIC_REPO" "$BIC_SHA" || bic_refuse "$MC_MSG"
}

# bic_judge <create|merge> <base> <head> <body>: the verdict for one PR operation (BIC_MODE and BIC_TOP are set).
# A merge needs bic_consent first. <body> is a create's: read for the docs line in every mode, for the item in issue mode.
bic_judge() {
  [ "$1" != merge ] || bic_consent
  if [ "$BIC_MODE" = issue ]; then
    if [ "$1" = merge ]; then bic_issue_merge; else bic_issue_create "$2" "$3" "$4"; fi
    return 0
  fi
  bic_refs "$1" "$2" "$3"
  [ "$1" != merge ] || BIC_BASE_REF=$MC_TRUNK   # a stale origin/<trunk> would count another pull request's item as this one's
  [ "$1" != create ] || bic_docs_check "$4"
  if [ "$BIC_MODE" = brain ]; then bic_brain "$1"
  else bic_file_ok || bic_refuse "$BIC_MSG"; fi
  bic_docs_done
}

# bic_plain <segments>: Step B. Succeeds only for the ONE plain shape: exactly one segment, the literal words
# `gh pr`, optionally `-R <v>`, `-R<v>`, `--repo <v>` or `--repo=<v>`, then create, new (gh's alias) or merge as a plain
# unquoted word, then flags. Sets BIC_OP and BIC_ARGS (the words after the verb). Anything else fails: no analysis.
bic_plain() {
  local s=$1
  [ "$(printf '%s\n' "$s" | grep -c .)" = 1 ] || return 1
  s=${s%"${s##*[![:space:]]}"}   # trailing blanks off, then exactly one trailing `2>&1` token is allowed
  case $s in *[[:space:]]2'>&'1) s=${s%2'>&'1} ;; esac
  case $s in *'&'*|*'$('*|*\`*|*'<('*|*'>('*) return 1 ;; esac
  set -f   # word splitting without pathname expansion
  # shellcheck disable=SC2086
  set -- $s
  set +f
  case ${1-} in gh|gh.exe) ;; *) return 1 ;; esac
  [ "${2-}" = pr ] || return 1
  shift 2
  case ${1-} in
    -R|--repo) shift 2 ;;
    -R?*|--repo=*) shift ;;
  esac
  case ${1-} in
    create|new) BIC_OP=create ;;
    merge) BIC_OP=merge ;;
    *) return 1 ;;
  esac
  shift
  BIC_ARGS=("$@")
}

# bic_create_args <raw segment>: reads BIC_ARGS of a create. Sets BIC_BASE, BIC_HEAD and BIC_BFILE, or refuses. Only
# --base/-B, --head/-H, --body-file/-F and --title/-t take a value here; any other body form is refused, and so is a
# value flag given twice or a --title/-t value that holds a flag-shaped word (it would be read as a flag).
bic_create_args() {
  local t fam val other=0 nb=0 nh=0 nf=0 nt=0
  BIC_BASE=""; BIC_HEAD=""; BIC_BFILE=""
  # a quoted title with a word that starts with a dash, or an unquoted title that does: flag-shaped
  if printf '%s\n' "$1" | grep -qE "(^|[[:space:]])(--title|-t)[[:space:]=]+([\"'][^\"']*[[:space:]]-|[\"']?-)"; then
    bic_refuse "the title holds a flag-shaped word (a word that starts with -): reword the title (write \"to\" instead of \"->\")."
  fi
  set -- "${BIC_ARGS[@]}"
  while [ $# -gt 0 ]; do
    t=${1//[\"\']/}; fam=""; val=""
    case $t in
      --base|-B)      fam=base; val=${2-}; shift ;;
      --base=*)       fam=base; val=${t#--base=} ;;
      -B?*)           fam=base; val=${t#-B} ;;
      --head|-H)      fam=head; val=${2-}; shift ;;
      --head=*)       fam=head; val=${t#--head=} ;;
      -H?*)           fam=head; val=${t#-H} ;;
      --body-file|-F) fam=file; val=${2-}; shift ;;
      --body-file=*)  fam=file; val=${t#--body-file=} ;;
      -F?*)           fam=file; val=${t#-F} ;;
      --title|-t)     fam=title; val=${2-}; shift ;;
      --title=*)      fam=title; val=${t#--title=} ;;
      -t?*)           fam=title; val=${t#-t} ;;
      --body|--body=*|-b|-b?*|--fill|-f|--fill-first|--fill-verbose|--template|--template=*|-T|-T?*|--editor|-e|--web|-w) other=1 ;;
    esac
    if [ -n "$fam" ]; then
      val=${val//[\"\']/}
      [ -n "$val" ] || bic_refuse "$t has no value: pass --base <branch>, --head <branch>, use --body-file <file>, or --title <words>."
      case $fam in
        base) nb=$((nb + 1)); BIC_BASE=$val ;;
        head) nh=$((nh + 1)); BIC_HEAD=$val ;;
        file) nf=$((nf + 1)); BIC_BFILE=$val ;;
        title) nt=$((nt + 1)) ;;
      esac
    fi
    [ $# -gt 0 ] && shift
  done
  [ "$nb" -le 1 ] && [ "$nh" -le 1 ] && [ "$nf" -le 1 ] && [ "$nt" -le 1 ] ||
    bic_refuse "a value flag (--base, --head, --body-file, --title) is given more than once, so this check cannot tell which value counts: give each once."
  [ "$other" = 0 ] && [ -n "$BIC_BFILE" ] ||
    bic_refuse "the body of this gh pr create cannot be read from the command (--body, -b, --fill, --fill-first, --fill-verbose, --template, --editor, --web, or no body file): use --body-file <file> (issue mode: with a closing keyword and #<n> in the file, \`Closes #<n>\`, or a line that is exactly \`Item: none\`, T1 only). If the words gh pr create sit in another command's text or in a title, move that text into a file."
}

# ---- the tool shapes -------------------------------------------------------
# THE 14th FAIL-OPEN (as in the other git gates): a command key that is present but unreadable cannot be ruled out.
if gc_cmd_unreadable; then
  [ "$BIC_OFF" = 1 ] && ! bic_raw_merge && exit 0
  bic_refuse "the payload carries a command this guard could not read, so it cannot rule out a gh pr create or gh pr merge: re-run the command."
fi

case "$GC_TOOL" in
  Bash|PowerShell) bic_op=shell ;;
  mcp__MCP_DOCKER__create_pull_request) bic_op=create ;;
  # mcp__github_tools (underscore): how Codex spells the github-tools server in its hook payloads (measured: M16)
  mcp__*__merge_pull_request) bic_op=merge ;;
  mcp__github-tools__github_pr_auto_merge|mcp__github_tools__github_pr_auto_merge|mcp__plugin_github-tools_github-tools__github_pr_auto_merge) bic_auto ;;
  *) bic_refuse "tool '${GC_TOOL:-<none>}' is not one this guard knows (a Bash or PowerShell command, create_pull_request or an MCP merge): refusing, since it cannot judge the call." ;;
esac

# Step A (words, lowercase, on normalized text) and the one refusal text of Step B. Three alternatives: the words gh,
# pr and a verb in order; the word after `gh pr` holding a `$` that is not at its end or before ; | & ) < > (a built
# verb; a closing backtick turned into `$`, as in `gh pr list`;, is not one); a `$` word before the word `pr` with a
# verb after it (a built command word). In the last two, any number of -R/--repo <v> (BIC_A_RP: `-r v`, `-rv`,
# `--repo v`, `--repo=v`; the text is lowercase) may sit between the words, as Step B accepts after `gh pr`.
BIC_A_V='(create|new|merge)'; [ "$BIC_OFF" = 0 ] || BIC_A_V='merge'
BIC_A_RP='((-r|--repo)([[:space:]]+|=)?[^[:space:]]+[[:space:]]+)*'
BIC_A_RE='(^|[^a-z0-9_-])gh(\.exe)?([^a-z0-9_-].*)?[^a-z0-9_-]pr([^a-z0-9_-].*)?[^a-z0-9_-]'"$BIC_A_V"'([^a-z0-9_-]|$)'
BIC_A_RE_V='(^|[^a-z0-9_-])gh(\.exe)?[[:space:]]+'"$BIC_A_RP"'pr[[:space:]]+'"$BIC_A_RP"'[^[:space:]]*\$[^[:space:];|&)<>]'
BIC_A_RE_W='\$[^[:space:]]*[[:space:]]+'"$BIC_A_RP"'pr([^a-z0-9_-].*)?[^a-z0-9_-]'"$BIC_A_V"'([^a-z0-9_-]|$)'
BIC_FIX="this command mentions gh pr together with create/new/merge; run gh pr create alone as one plain command (gh pr create --body-file F ...), merge with the GitHub MCP tool merge_pull_request, and split any other part or move text holding these words into a file; use --body-file for the PR body."

if [ "$bic_op" = shell ]; then
  [ -n "$GC_CMD" ] || exit 0   # a payload with no command at all: nothing to inspect
  bic_typed=$GC_CMD
  # gate-before-merge's rule: ONE leading `cd <abs dir> &&` is allowed and sets GC_CWD_E; script bodies are read into
  # GC_CMD (after the typed text); another directory change next to a gated verb is refused there.
  # Under the kill switch its own refusals do not count: every script body is read, and only a merge is judged.
  if [ "$BIC_OFF" = 0 ]; then gc_dir_rule backlog-item-check "$CWD" || exit 2
  else
    gc_dir_rule backlog-item-check "$CWD" 2>/dev/null
    GC_CMD=$(printf '%s\n' "$bic_typed" "${GC_BODIES[@]}")
  fi
  # STEP A, detection: the typed text plus the script bodies, normalized (quotes removed, newlines to spaces, lowercase;
  # `$` kept). Two texts, any match counts: backslashes and backticks deleted (`g\h`, PowerShell g`h), or backslashes
  # turned into spaces (a Windows path `cli\gh.exe`) and backticks into `$` (a built word mer`x`ge). Each holds the typed
  # text and the bodies three times over: gh can come from the first copy, pr from the second and the verb from the
  # third, so the three words match in any order across a wrapper script and its arguments (`gh "$@"` run as
  # `bash s.sh pr merge 5`, `gh "$2" "$1" "$3"` run as `bash s.sh merge pr 5`, `"$3" "$2" "$1"` run as
  # `bash s.sh merge pr gh`). No match: not this hook's shape, exit 0 (everyday text such as "Fix PR template" or
  # `gh pr view` never reaches Step B).
  bic_x="$GC_CMD $GC_CMD $GC_CMD"   # typed and bodies, three times, as one text
  bic_n1=$(printf '%s' "$bic_x" | tr -d "\"'\\\\\`" | LC_ALL=C tr 'A-Z\n' 'a-z ')
  bic_n2=$(printf '%s' "$bic_x" | tr -d "\"'" | LC_ALL=C tr 'A-Z\n\\`' 'a-z  $')
  printf '%s\n%s\n' "$bic_n1" "$bic_n2" | LC_ALL=C grep -qE -e "$BIC_A_RE" -e "$BIC_A_RE_V" -e "$BIC_A_RE_W" || exit 0
  # STEP B: a match must be the one plain shape, in the typed command. Everything else is refused without analysis.
  bic_segs=$(printf '%s\n' "$bic_typed" | gc_split_ops | grep -v '^[[:space:]]*$')
  if [ "$GC_CWD_E" != "$CWD" ]; then bic_segs=$(printf '%s\n' "$bic_segs" | sed 1d); CWD=$GC_CWD_E; fi
  bic_plain "$bic_segs" || bic_refuse "$BIC_FIX"
  [ "$BIC_OP" != merge ] || bic_refuse "a pull request is never merged with the gh command: use the GitHub MCP tool merge_pull_request (owner, repo, pullNumber), or ask the user."
  [ "$BIC_OFF" = 0 ] || exit 0
  bic_gseg=$bic_segs
fi

BIC_TOP=$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null)
[ -n "$BIC_TOP" ] || bic_refuse "$CWD is not inside a git checkout: run from the PR's own checkout."

blib="$cctg_dir/lib/backlog.sh"
[ -f "$blib" ] || bic_refuse "$blib missing -- run /cct:sync-template step 6b (hooks/lib/backlog.sh)"
. "$blib"
command -v bl_mode >/dev/null 2>&1 || bic_refuse "$blib is present but corrupt (bl_mode undefined) -- refusing"
bl_mode "$BIC_TOP"
BIC_MODE=$BL_MODE
case "$BIC_MODE" in
  file|issue|brain) ;;
  *) bic_refuse "PROJECT_CONTEXT.md has no usable \`Task source\` (needs exactly \`plan-files\`, \`github-issues\` or \`open-brain\`): set \`- **Task source**: \`plan-files\`\` (or one of the others) in $BIC_TOP/PROJECT_CONTEXT.md." ;;
esac

if [ "$bic_op" = shell ]; then
  bic_body=""
  bic_create_args "$bic_gseg"
  bic_bfile=$BIC_BFILE
  case $bic_bfile in *[\$\`\*\?\[]*|\~*) bic_refuse "the body file '$bic_bfile' holds a \$, a backtick, a glob character or a leading ~, so this check cannot tell which file it is: use --body-file <plain path>." ;; esac
  case $bic_bfile in /*|[A-Za-z]:[/\\]*) ;; *) bic_bfile="$CWD/$bic_bfile" ;; esac
  [ -f "$bic_bfile" ] && [ -r "$bic_bfile" ] || bic_refuse "cannot read the body file '$bic_bfile': write the PR body to a file and pass its path to --body-file."
  bic_body=$(head -c 65536 "$bic_bfile")
  bic_judge create "$BIC_BASE" "$BIC_HEAD" "$bic_body"
  bic_notes "$bic_body"
  exit 0
fi

if [ "$bic_op" = merge ]; then
  json_fields "$GC_JSON" tool_input.pullNumber tool_input.owner tool_input.repo tool_input.expectedHeadSha
  [ "$?" = 0 ] || bic_refuse "the tool input did not parse: cannot read the pull request's number and repository."
  [ -n "${JF[1]}" ] && [ -n "${JF[2]}" ] || bic_refuse "the call names no repository: give owner and repo."
  BIC_PR=${JF[0]}; BIC_REPO="${JF[1]}/${JF[2]}"; BIC_SHA=${JF[3]}
  bic_judge merge "" "" ""
  exit 0
fi
json_fields "$GC_JSON" tool_input.head tool_input.base tool_input.body
[ "$?" = 0 ] || bic_refuse "the tool input did not parse: cannot read the PR's head, base and body."
bic_body=${JF[2]}
bic_judge "$bic_op" "${JF[1]}" "${JF[0]}" "$bic_body"
bic_notes "$bic_body"
exit 0
