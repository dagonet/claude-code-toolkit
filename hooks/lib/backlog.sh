#!/usr/bin/env bash
# backlog.sh -- reads a project's backlog from its three places (v7.5.0, B-44; design:
# docs/plans/2026-12-26-backlog-goal-design.md). Sourced: sets no options, never exits, prints only what is asked.
#
#   bl_mode <top>       sets BL_MODE: file (`plan-files`), issue (`github-issues`), brain (`open-brain`) or empty,
#                       from `**Task source**` in <top>/PROJECT_CONTEXT.md
#   bl_project <top>    sets BL_PROJECT: `**Backlog project**`, else the last part of the origin address
#   bl_rows <top>       one line per unfinished item, oldest first (a file: in file order), tab-separated:
#                       id, state (open, in progress, waiting), priority (1-5, r or -), last change (YYYY-MM-DD or
#                       -), title (made safe by bl_safe, at most 80). Returns 1 when the place cannot be read, 4
#                       when it holds a full page (200 issues, 1000 tasks) or more: a count would be wrong.
#   bl_item <top> <id>  the state of one item (open, in progress, waiting, done); returns 1 when it cannot be read,
#                       2 when there is no such item. Ids: B-12; #12 or 12; T-12, 12 or the full id.
#   bl_find <id>        stdin: rows of _bl_brain. Prints full id, state and title (tab-separated) of the open-brain item
#                       named T-12, 12 or by its full id; nothing when no row has it.
#   bl_safe             stdin to stdout: | and every control, format, line-separator and direction character except
#                       tab and newline becomes a space, so a title cannot forge a field, hide text or turn it.
#
# Issues are read from the repository of the origin address, never from gh's own default or an inherited GH_REPO.
#
# Titles are other people's text: anybody can open an issue in a public repository, only people with triage rights
# can label it. So the goal is an item titled `Goal: ...` WITH priority 1, and a title without a priority is not shown.
#
# The file is read from the working tree: `- B-12 [p2] [in progress] [2026-12-26] title`, tags in any order. A line
# under `### Ranked` with no [p..] is prioritised, its place is its rank: it prints r, which comes after 1 and 2 and
# before items that print -. A line with no [p..] whose title starts `(parked` prints 5 (parked).

# GC_BOM / GC_KEY_PRE: the same text as hooks/lib/git-cmd.sh (the definition census, check 21c-2, pins the copies).
GC_BOM=$(printf '\357\273\277')
GC_KEY_PRE="^(${GC_BOM})?[-*[:space:]]*"

# _bl_field <top> <name>: the field's value, backticks and surrounding spaces trimmed.
_bl_field() {
  grep -E "${GC_KEY_PRE}\*\*$2\*\*:" "$1/PROJECT_CONTEXT.md" 2>/dev/null | head -1 |
    sed -E "s/${GC_KEY_PRE}\\*\\*$2\\*\\*:[[:space:]\`]*//;s/[[:space:]\`]+\$//"
}

bl_mode() {
  case $(_bl_field "$1" 'Task source') in
    plan-files) BL_MODE=file ;;
    github-issues) BL_MODE=issue ;;
    open-brain) BL_MODE=brain ;;
    *) BL_MODE= ;;
  esac
}

# _bl_origin <top>: the last part of the origin address
_bl_origin() {
  local o
  o=$(git -C "$1" remote get-url origin 2>/dev/null)
  o=${o%/}
  o=${o%.git}
  printf '%s' "${o##*[/:]}"
}

bl_project() {
  BL_PROJECT=$(_bl_field "$1" 'Backlog project')
  case $BL_PROJECT in
    ''|*'{{'*)   # unset, or a placeholder nobody filled: a wrong name would count zero items
      BL_PROJECT=$(_bl_origin "$1") ;;
  esac
}

# _bl_file <top>: every item of the file, finished ones with state `done`. 1 when the file or a subsection is missing.
_bl_file() {
  [ -f "$1/PROJECT_STATE.md" ] && [ -r "$1/PROJECT_STATE.md" ] || return 1
  awk '
    { sub(/\r$/, "") }
    /^## / { inb = ($0 ~ /^## Backlog[[:space:]]*$/); sec = ""; next }
    inb && /^### / { sec = $0; sub(/^### /, "", sec); sub(/[[:space:]]+$/, "", sec); seen[sec] = 1; next }
    inb && (sec == "Untriaged" || sec == "Ranked" || sec == "Done") && /^[[:space:]]*[-*][[:space:]]+B-[0-9]+([^0-9]|$)/ {
      t = $0; sub(/^[[:space:]]*[-*][[:space:]]+B-/, "", t)
      id = t; sub(/[^0-9].*$/, "", id); t = substr(t, length(id) + 1)
      gsub(/\t/, " ", t)
      state = "open"; prio = "-"; date = "-"
      while (match(t, /^[[:space:]]*\[(p[1-5]|in progress|waiting|dropped|[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9])\]/)) {
        tag = substr(t, 1, RLENGTH); t = substr(t, RLENGTH + 1)
        sub(/^[[:space:]]*\[/, "", tag); sub(/\]$/, "", tag)
        if (tag ~ /^p[1-5]$/) prio = substr(tag, 2)
        else if (tag == "in progress" || tag == "waiting") state = tag
        else if (tag != "dropped") date = tag
      }
      sub(/^[[:space:]]+/, "", t)
      if (prio == "-" && t ~ /^\(parked/) prio = 5
      else if (prio == "-" && sec == "Ranked") prio = "r"
      if (sec == "Done") state = "done"
      printf "B-%s\t%s\t%s\t%s\t%s\n", id, state, prio, date, t
    }
    END { if (!(seen["Untriaged"] && seen["Ranked"] && seen["Done"])) exit 1 }' "$1/PROJECT_STATE.md"
}

# The jq programs gh runs itself. A day is the local one. A full page prints the one word `full`. An issue's author can
# change its title at any time, so a title counts as a goal only with the label `goal`, which needs rights to set.
_BL_JQ_ROWS='if length >= 200 then "full" else sort_by(.number) | .[] | [.labels[].name] as $l
  | ["#\(.number)",
     (if $l | index("waiting") then "waiting" elif $l | index("in progress") then "in progress" else "open" end),
     ([$l[] | select(test("^priority:[1-5]$")) | .[9:]] | sort | first // "-"),
     (.updatedAt | fromdateiso8601 | strflocaltime("%Y-%m-%d")),
     (.title | gsub("[[:cntrl:]]"; " ") | if test("Goal:") and ($l | index("goal") | not) then "(no goal label) " + . else . end)]
  | join("\t") end'
_BL_JQ_ITEM='. as $i | if (.url | test("/pull/")) then "none" elif .state == "CLOSED" then "done" elif .state != "OPEN" then "?"
  else [.labels[].name] as $l
  | if $l | index("waiting") then "waiting" elif $l | index("in progress") then "in progress" else "open" end end
  | . + (if ($i.labels | any(.name == "goal")) or ($i.title // "" | startswith("Goal:")) then "\tgoal" else "" end)'

# _bl_timed <command...>: 3 seconds at most; one second later the hard kill, where this timeout knows -k.
_bl_timed() {
  if timeout -k 1 1 true >/dev/null 2>&1; then timeout -k 1 3 "$@"; else timeout 3 "$@"; fi
}

# _bl_repo <top>: sets BL_REPO, host/owner/repo of the origin address (mc_key reads it). 1 when it is no such address.
case ${BASH_SOURCE[0]} in */*) _BL_DIR=${BASH_SOURCE[0]%/*} ;; *) _BL_DIR=. ;; esac
_bl_repo() {
  local MC_KEY MC_FILE
  command -v mc_key >/dev/null 2>&1 || . "$_BL_DIR/merge-consent.sh" 2>/dev/null || return 1
  mc_key "$1"
  BL_REPO=${MC_KEY//+//}
  case $BL_REPO in */*/*/*|/*|*/|*//*) return 1 ;; */*/*) return 0 ;; *) return 1 ;; esac
}

# _bl_gh <top> <gh arguments>: one gh call on the origin's repository, 3 seconds at most.
_bl_gh() {
  local BL_REPO
  command -v timeout >/dev/null 2>&1 && command -v gh >/dev/null 2>&1 && _bl_repo "$1" || return 1
  ( cd "$1" 2>/dev/null || exit 1; shift; GH_PROMPT_DISABLED=1 _bl_timed gh "$@" -R "$BL_REPO" </dev/null )
}

# node turns brain's JSON into rows (6th column: the full id). Exit 1: unusable. Exit 4: a full page.
_BL_JS='
let s = "";
process.stdin.on("data", c => s += c).on("end", () => {
  const states = { open: "open", in_progress: "in progress", blocked: "waiting", done: "done" };
  let a;
  try { a = JSON.parse(s); } catch (e) { process.exit(1); }
  if (!Array.isArray(a) || !a.every(x => x && typeof x.id === "string" && typeof x.title === "string" && Object.hasOwn(states, x.status))) process.exit(1);
  const clean = v => v.replace(/[\x00-\x1f\x7f]/g, " ");
  const two = n => String(n).padStart(2, "0");
  const day = (v, d = new Date(v || NaN)) =>
    isNaN(d) ? "-" : d.getFullYear() + "-" + two(d.getMonth() + 1) + "-" + two(d.getDate());
  a.sort((x, y) => String(x.created_at).localeCompare(String(y.created_at)));
  for (const x of a) {
    const id = Number.isInteger(x.number) ? "T-" + x.number : clean(x.id);
    const prio = [1, 2, 3, 4, 5].includes(x.priority) ? x.priority : "-";
    console.log([id, states[x.status], prio, day(x.updated_at), clean(x.title), clean(x.id)].join("\t"));
  }
  process.exitCode = a.length >= 1000 ? 4 : 0;
});'

# _bl_brain <top> <statuses>: rows of this project's tasks. Without a project name brain would list all projects.
_bl_brain() {
  local json
  bl_project "$1"
  [ -n "$BL_PROJECT" ] || return 1
  command -v timeout >/dev/null 2>&1 && command -v brain >/dev/null 2>&1 && command -v node >/dev/null 2>&1 || return 1
  json=$(cd "$1" 2>/dev/null && _bl_timed brain task list --project "$BL_PROJECT" --status "$2" --limit 1000 --json </dev/null 2>/dev/null) || return 1
  printf '%s' "$json" | node -e "$_BL_JS" 2>/dev/null
}

# Bytes, not characters, so the answer is the same in every locale. In order: | with the ASCII controls; U+0080-9F and
# U+00AD; Arabic and Syriac marks; U+180E; U+200B-200F and U+2028-202E; U+2060-206F; U+FEFF; U+FFF9-FFFB; Kaithi,
# hieroglyph, shorthand and music marks; the tag characters U+E0000-E007F.
_BL_SED=$(printf 's/[|\001-\010\013-\037\177]/ /g
s/\302[\200-\237\255]/ /g
s/\330[\200-\205\234]/ /g;s/\333\235/ /g;s/\334\217/ /g;s/\340\242[\220\221]/ /g;s/\340\243\242/ /g
s/\341\240\216/ /g
s/\342\200[\213-\217\250-\256]/ /g
s/\342\201[\240-\257]/ /g
s/\357\273\277/ /g
s/\357\277[\271-\273]/ /g
s/\360\221\202\275/ /g;s/\360\221\203\215/ /g;s/\360\223\220[\260-\277]/ /g;s/\360\233\262[\240-\243]/ /g;s/\360\235\205[\263-\272]/ /g
s/\363\240[\200\201][\200-\277]/ /g')
bl_safe() { LC_ALL=C sed "$_BL_SED"; }

# _bl_clean: the five public columns of unfinished items; titles are made safe, then cut to 80.
_bl_clean() {
  bl_safe | awk -F'\t' '
    $2 == "done" { next }
    { t = $5; sub(/^ +/, "", t); sub(/ +$/, "", t)
      if (length(t) > 80) t = substr(t, 1, 77) "..."
      printf "%s\t%s\t%s\t%s\t%s\n", $1, $2, $3, $4, t }'
}

bl_rows() {
  local r
  bl_mode "$1"
  case $BL_MODE in
    file) r=$(_bl_file "$1") || return 1 ;;
    issue) r=$(_bl_gh "$1" issue list --state open --limit 200 --json number,title,labels,updatedAt --jq "$_BL_JQ_ROWS" 2>/dev/null) || return 1
      [ "$r" != full ] || return 4 ;;
    brain) r=$(_bl_brain "$1" open,in_progress,blocked) || { [ $? != 4 ] || return 4; return 1; } ;;
    *) return 1 ;;
  esac
  [ -z "$r" ] || printf '%s\n' "$r" | _bl_clean
}

# An id in an open section and in Done is still open, as the pull request check counts it.
_bl_file_item() {
  local r
  r=$(_bl_file "$1") || return 1
  printf '%s\n' "$r" | BL_ID=$2 awk -F'\t' '
    $1 == ENVIRON["BL_ID"] { if ($2 != "done") open = $2; else done = 1 }
    END { if (open != "") print open; else if (done) print "done"; else exit 2 }'
}

# _bl_issue_item <top> <id>: the state, then a tab and `goal` when the issue has the label goal or a title `Goal: ...`.
_bl_issue_item() {
  local n=${2#\#} out
  case $n in ''|*[!0-9]*) return 2 ;; esac
  if ! out=$(_bl_gh "$1" issue view "$n" --json state,title,labels,url --jq "$_BL_JQ_ITEM" 2>&1); then
    case $out in *'Could not resolve to an issue'*) return 2 ;; esac
    return 1
  fi
  out=$(printf '%s\n' "$out" | sed -n '$p')   # the answer is the last line; warnings come before it
  case ${out%$'\t'goal} in
    open|'in progress'|waiting|done) printf '%s\n' "$out" ;;
    none) return 2 ;;
    *) return 1 ;;
  esac
}

bl_find() {
  BL_ID=$1 awk -F'\t' '
    BEGIN { id = ENVIRON["BL_ID"]; if (id ~ /^[0-9]+$/) id = "T-" id }
    $1 == id || $6 == id { sub(/^ +/, "", $5); print $6 "\t" $2 "\t" $5; exit }'
}

_bl_brain_item() {
  local r rc found
  r=$(_bl_brain "$1" open,in_progress,blocked,done); rc=$?
  [ "$rc" = 0 ] || [ "$rc" = 4 ] || return 1
  found=$(printf '%s\n' "$r" | bl_find "$2" | cut -f2)
  if [ -n "$found" ]; then printf '%s\n' "$found"; return 0; fi
  [ "$rc" = 4 ] && return 1
  return 2
}

bl_item() {
  local r
  bl_mode "$1"
  case $BL_MODE in
    file) _bl_file_item "$1" "$2" ;;
    issue) r=$(_bl_issue_item "$1" "$2") || return; printf '%s\n' "${r%%$'\t'*}" ;;
    brain) _bl_brain_item "$1" "$2" ;;
    *) return 1 ;;
  esac
}
