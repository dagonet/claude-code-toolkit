#!/usr/bin/env bash
# backlog.sh -- reads a project's backlog from its three places (v7.5.0, B-44; design:
# docs/plans/2026-12-26-backlog-goal-design.md). Sourced: sets no options, never exits, prints only what is asked.
#
#   bl_mode <top>       sets BL_MODE: file (`plan-files`), issue (`github-issues`), brain (`open-brain`) or empty,
#                       from `**Task source**` in <top>/PROJECT_CONTEXT.md
#   bl_project <top>    sets BL_PROJECT: `**Backlog project**`, else the last part of the origin address
#   bl_rows <top>       one line per unfinished item, oldest first (a file: in file order), tab-separated:
#                       id, state (open, in progress, waiting), priority (1-5 or -), last change (YYYY-MM-DD or -),
#                       title (no control characters, at most 80). Returns 1 when the place cannot be read.
#   bl_item <top> <id>  the state of one item (open, in progress, waiting, done); returns 1 when it cannot be read,
#                       2 when there is no such item. Ids: B-12; #12 or 12; T-12, 12 or the full id.
#
# The file is read from the working tree: `- B-12 [p2] [in progress] [2026-12-26] title`, tags in any order. A line
# under `### Ranked` with no [p..] counts as prioritised, its place is its rank: it prints 3. A line with no [p..]
# whose title starts `(parked` prints 5 (parked).
# Network places answer one page (200 issues, 1000 tasks); a full page would give a wrong count, so it is unreadable.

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

bl_project() {
  BL_PROJECT=$(_bl_field "$1" 'Backlog project')
  case $BL_PROJECT in
    ''|*'{{'*)   # unset, or a placeholder nobody filled: a wrong name would count zero items
      BL_PROJECT=$(git -C "$1" remote get-url origin 2>/dev/null)
      BL_PROJECT=${BL_PROJECT%/}
      BL_PROJECT=${BL_PROJECT%.git}
      BL_PROJECT=${BL_PROJECT##*[/:]} ;;
  esac
}

# _bl_file <top>: every item of the file, finished ones with state `done`. 1 when the file or a subsection is missing.
_bl_file() {
  [ -f "$1/PROJECT_STATE.md" ] && [ -r "$1/PROJECT_STATE.md" ] || return 1
  tr -d '\r' < "$1/PROJECT_STATE.md" | awk '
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
      else if (prio == "-" && sec == "Ranked") prio = 3
      if (sec == "Done") state = "done"
      printf "B-%s\t%s\t%s\t%s\t%s\n", id, state, prio, date, t
    }
    END { if (!(seen["Untriaged"] && seen["Ranked"] && seen["Done"])) exit 1 }'
}

# The jq programs gh runs itself. A day is the local one.
_BL_JQ_ROWS='if length >= 200 then error("more than one page") else . end | sort_by(.number) | .[] | [.labels[].name] as $l
  | ["#\(.number)",
     (if $l | index("waiting") then "waiting" elif $l | index("in progress") then "in progress" else "open" end),
     ([$l[] | select(test("^priority:[1-5]$")) | .[9:]] | sort | first // "-"),
     (.updatedAt | fromdateiso8601 | strflocaltime("%Y-%m-%d")),
     (.title | gsub("[[:cntrl:]]"; " "))]
  | join("\t")'
_BL_JQ_ITEM='if (.url | test("/pull/")) then "none" elif .state == "CLOSED" then "done" elif .state != "OPEN" then "?"
  else [.labels[].name] as $l
  | if $l | index("waiting") then "waiting" elif $l | index("in progress") then "in progress" else "open" end end'

# _bl_gh <top> <gh arguments>: one gh call in the project, 3 seconds at most.
_bl_gh() {
  command -v timeout >/dev/null 2>&1 && command -v gh >/dev/null 2>&1 || return 1
  ( cd "$1" 2>/dev/null || exit 1; shift; GH_PROMPT_DISABLED=1 timeout 3 gh "$@" </dev/null )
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
  json=$(cd "$1" 2>/dev/null && timeout 3 brain task list --project "$BL_PROJECT" --status "$2" --limit 1000 --json </dev/null 2>/dev/null) || return 1
  printf '%s' "$json" | node -e "$_BL_JS" 2>/dev/null
}

# _bl_clean: the five public columns of unfinished items; titles lose control characters and are cut to 80.
_bl_clean() {
  awk -F'\t' '
    $2 == "done" { next }
    { t = $5; gsub(/[\001-\037\177]/, "", t); sub(/^ +/, "", t); sub(/ +$/, "", t)
      if (length(t) > 80) t = substr(t, 1, 77) "..."
      printf "%s\t%s\t%s\t%s\t%s\n", $1, $2, $3, $4, t }'
}

bl_rows() {
  local r
  bl_mode "$1"
  case $BL_MODE in
    file) r=$(_bl_file "$1") || return 1 ;;
    issue) r=$(_bl_gh "$1" issue list --state open --limit 200 --json number,title,labels,updatedAt --jq "$_BL_JQ_ROWS" 2>/dev/null) || return 1 ;;
    brain) r=$(_bl_brain "$1" open,in_progress,blocked) || return 1 ;;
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

_bl_issue_item() {
  local n=${2#\#} out
  case $n in ''|*[!0-9]*) return 2 ;; esac
  if ! out=$(_bl_gh "$1" issue view "$n" --json state,labels,url --jq "$_BL_JQ_ITEM" 2>&1); then
    case $out in *'Could not resolve to an issue'*) return 2 ;; esac
    return 1
  fi
  out=$(printf '%s\n' "$out" | sed -n '$p')   # the answer is the last line; warnings come before it
  case $out in
    open|'in progress'|waiting|done) printf '%s\n' "$out" ;;
    none) return 2 ;;
    *) return 1 ;;
  esac
}

_bl_brain_item() {
  local r rc found
  r=$(_bl_brain "$1" open,in_progress,blocked,done); rc=$?
  [ "$rc" = 0 ] || [ "$rc" = 4 ] || return 1
  found=$(printf '%s\n' "$r" | BL_ID=$2 awk -F'\t' '
    BEGIN { id = ENVIRON["BL_ID"]; if (id ~ /^[0-9]+$/) id = "T-" id }
    $1 == id || $6 == id { print $2; exit }')
  if [ -n "$found" ]; then printf '%s\n' "$found"; return 0; fi
  [ "$rc" = 4 ] && return 1
  return 2
}

bl_item() {
  bl_mode "$1"
  case $BL_MODE in
    file) _bl_file_item "$1" "$2" ;;
    issue) _bl_issue_item "$1" "$2" ;;
    brain) _bl_brain_item "$1" "$2" ;;
    *) return 1 ;;
  esac
}
