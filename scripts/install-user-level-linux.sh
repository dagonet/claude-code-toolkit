#!/usr/bin/env bash
# scripts/install-user-level-linux.sh -- install the user-level setup (~/.claude) on a Linux host
# from this checkout. Since v5.0 the agents, skills, output style and hooks come from the cct
# plugin; the user level is only CLAUDE.md and settings.json.
#
# Never touches ~/.claude.json (MCP servers are registered separately with `claude mcp add`).
# CLAUDE.md is backed up before it is overwritten, as <file>.bak-<UTC>; settings.json is backed up AFTER step 1 (the
# plugin CLI writes its own keys during step 1). Re-running it is safe.
# A failure in steps 2-3 restores settings.json byte for byte to its state after step 1. A failure inside step 1
# restores nothing: the plugin CLI owns its keys there, and putting an older settings.json back would undo them.
# Any failure once step 1 has begun puts back the enabledPlugins entries the user had at false (the CLI switches
# plugins on); it touches no other key.
#
# The order is safety-critical: the plugin is installed and checked BEFORE anything is removed,
# so a failed install (network, a bad tag) leaves the old user-level copies in place and a NEW
# session never has no hooks, agents or skills. Sessions already running lose the toolkit hooks
# when step 3 rewrites settings.json (settings hot-reload, plugins load at session start): restart
# them.
#
#   1. plugins        cct@dagonet (marketplace: $CCT_MARKETPLACE, default this release's tag on
#                     GitHub), then superpowers, skill-creator, frontend-design from
#                     claude-plugins-official. An existing dagonet marketplace is removed first
#                     (a pinned one never advances on `plugin update`); the tag is checked reachable
#                     before that. Stops non-zero unless `claude plugin list --json` shows
#                     cct@dagonet enabled at this checkout's VERSION. The remove also uninstalls the
#                     other dagonet plugins and deletes their saved options, so the installed
#                     sub-plugins (git-tools, ...) are recorded first with their enabled state and saved
#                     values (a mode-600 temp file, deleted on exit, never printed) and put back after
#                     the cct install: install, restore values, disable if they were off. Never one that
#                     was not installed. Since v7.0.0 the optional plugins (cct-guards, cct-learning,
#                     cct-helpers, cct-jev, the language plugins) are installed only when named with
#                     --with <plugin,...>; they are checked against marketplace.json before anything is removed
#                     and are enabled afterwards even if the user had one at false.
#   2. CLAUDE.md      the reference, with its Windows "Platform" section replaced by
#                     scripts/linux/CLAUDE-platform-linux.md and G:/git/ paths written as ~/git/
#   3. settings.json  the existing file with the reference merged in, minus the Windows-only entries
#                     (CLAUDE_CODE_SHELL, CLAUDE_CODE_USE_POWERSHELL_TOOL, windows-mcp).
#                     permissions.allow/deny/ask: the union of both. Every other key keeps the user's
#                     value; the reference only adds missing keys. The toolkit owns outputStyle,
#                     enabledPlugins["cct@dagonet"], autoMode.environment and the hooks: hook entries
#                     naming /.claude/hooks/<toolkit hook>.sh (v4.x registrations) are dropped,
#                     every other hook is kept, the reference's hooks are added once
#   4. leftovers      every path in scripts/lib/v4-user-leftovers.txt that exists is moved to
#                     ~/.claude/v4-leftovers.bak-<UTC>/ (outside agents/ and skills/, where a
#                     backup copy would still load)
#
#   5. Codex          only with --codex, after steps 1-4: scripts/codex-setup.py (the Codex home: agent types,
#                     AGENTS.md, the toolkit's two config.toml tables, the hook launcher, and through the codex CLI
#                     the marketplace and plugins). A failure there exits non-zero and leaves steps 1-4 as they are.
#                     Then, when /etc/codex/hooks.json is absent or differs, it prints the one sudo line that installs
#                     it and stops: sudo needs a real terminal, so this script never runs it. Without --codex no
#                     Codex path is read or written.
#
# Usage: bash scripts/install-user-level-linux.sh [--with <plugin,...>] [--codex]
#   e.g. --with cct-guards,cct-learning,cct-helpers  (names as in .claude-plugin/marketplace.json, minus cct;
#   the flag may repeat; a re-run without it leaves the optional plugins that are already installed as they were)
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
REF=$ROOT/user-level-reference
PLAT=$ROOT/scripts/linux/CLAUDE-platform-linux.md
LEFTOVERS=$ROOT/scripts/lib/v4-user-leftovers.txt
. "$ROOT/scripts/linux/linux-render.sh"   # the Linux rewrites, shared with verify-user-level-drift.sh
L=$HOME/.claude
TS=$(date -u +%Y%m%dT%H%M%SZ)
PLUGINS="superpowers skill-creator frontend-design"
MARKET=claude-plugins-official

plugins_started=""   # set when step 1 is done: from then on this script edits settings.json, so a failure restores the backup.
                     # During step 1 the plugin CLI owns its own keys (extraKnownMarketplaces): a die there never restores.
removed=""           # set by the marketplace remove, cleared once add + install succeeded
subs_pending=""      # set by the marketplace remove (it uninstalls every sub-plugin), cleared once all were put back
old_src=""           # the source the old dagonet entry had, for the second recovery recipe
step1=""             # set when step 1 begins: the CLI may then flip enabledPlugins entries the user had at false
pre_ep='{}'          # enabledPlugins as they were before step 1
NR="this run removed no v4 user-level copy"
die() {
  echo "install-user-level-linux: $*" >&2
  if [ -n "$removed" ]; then
    echo "install-user-level-linux: the dagonet marketplace was removed and cct@dagonet is not installed; until it is, the plugin is off and every synced project refuses every tool. Recover with one recipe (the remove may say not found; that is harmless):" >&2
    echo "install-user-level-linux:   with the new source:  claude plugin marketplace remove dagonet; claude plugin marketplace add $CCT_SRC && claude plugin install cct@dagonet" >&2
    [ -z "$old_src" ] || echo "install-user-level-linux:   with the old source:  claude plugin marketplace remove dagonet; claude plugin marketplace add $old_src && claude plugin install cct@dagonet" >&2
  fi
  if [ -n "$subs_pending" ] && [ -n "${SUBS:-}" ]; then
    # the EXIT trap deletes the saved values: name every recorded sub-plugin (ids only, never a value)
    echo "install-user-level-linux: the marketplace remove uninstalled these sub-plugins; put each back (the saved options are gone and must be re-entered with: claude plugin configure <id>):" >&2
    while read -r d_id d_on; do
      [ -n "$d_id" ] || continue
      echo "install-user-level-linux:   claude plugin install $d_id$([ "$d_on" = false ] && echo "; claude plugin disable $d_id")" >&2
    done <<EOF2
$SUBS
EOF2
  fi
  if [ -n "$plugins_started" ]; then
    if [ -e "$L/settings.json.bak-$TS" ]; then cp -p "$L/settings.json.bak-$TS" "$L/settings.json"; else rm -f "$L/settings.json"; fi
    echo "install-user-level-linux: settings.json restored to its state after step 1" >&2
  fi
  # a die once step 1 has begun: the CLI may have switched on plugins the user had off, and the next run would snapshot
  # that. Put back only the entries that were false; never touch the CLI's other keys (extraKnownMarketplaces)
  if [ -n "$step1" ] && [ -s "$L/settings.json" ]; then
    jq --argjson pre "$pre_ep" '.enabledPlugins = ((.enabledPlugins // {}) + ($pre | with_entries(select(.value == false))))' "$L/settings.json" > "$L/settings.json.t" 2>/dev/null \
      && mv "$L/settings.json.t" "$L/settings.json" || rm -f "$L/settings.json.t"
  fi
  exit 1
}
[ "$(uname -s)" = Linux ] || die "Linux only (on Windows follow docs/plugin-migration-windows.md)"
for t in bash git jq claude; do command -v "$t" >/dev/null 2>&1 || die "missing tool: $t (claude: log in with a login shell, bash -lc)"; done
[ -f "$REF/CLAUDE.md" ] && [ -f "$REF/settings.json" ] && [ -f "$PLAT" ] && [ -f "$LEFTOVERS" ] && [ -f "$ROOT/VERSION" ] \
  || die "run from a claude-code-toolkit checkout"
# --with <plugin,...> (repeatable, also --with=<list>): the optional plugins to install next to cct. Read and checked against
# this checkout's marketplace.json BEFORE anything is removed, so a bad argument changes nothing. A name may carry @dagonet.
WITH_IDS=""
DO_CODEX=""
while [ $# -gt 0 ]; do
  case "$1" in
    --with) [ $# -ge 2 ] || die "--with needs a plugin list (usage: $0 [--with <plugin,...>] [--codex])"; with_list=$2; shift 2 ;;
    --with=*) with_list=${1#--with=}; shift ;;
    --codex) DO_CODEX=1; shift; continue ;;
    *) die "unknown argument: $1 (usage: $0 [--with <plugin,...>] [--codex])" ;;
  esac
  # no globbing in the word split below (a `*` is a name, and an unknown one), and at least one name per --with
  set -f; with_n=0
  for w in $(printf '%s' "$with_list" | tr ',' ' '); do
    with_n=$((with_n + 1))
    w=${w%@dagonet}
    jq -e --arg n "$w" 'any(.plugins[]; .name == $n and .name != "cct")' "$ROOT/.claude-plugin/marketplace.json" >/dev/null 2>&1 \
      || die "unknown optional plugin: $w (known: $(jq -r '[.plugins[].name | select(. != "cct")] | join(" ")' "$ROOT/.claude-plugin/marketplace.json" 2>/dev/null))"
    case " $WITH_IDS " in *" $w@dagonet "*) ;; *) WITH_IDS="$WITH_IDS${WITH_IDS:+ }$w@dagonet" ;; esac
  done
  set +f
  [ "$with_n" -gt 0 ] || die "--with needs at least one plugin name"
done
if [ -n "$DO_CODEX" ]; then   # checked before anything is removed, like --with
  [ -f "$ROOT/scripts/codex-setup.py" ] || die "--codex needs scripts/codex-setup.py: $NR"
  python3 -c 'import tomllib' >/dev/null 2>&1 || die "Codex setup needs Python 3.11+ (python3 -c 'import tomllib' failed): $NR"
fi
CCT_SRC=${CCT_MARKETPLACE:-dagonet/claude-code-toolkit#v$(head -1 "$ROOT/VERSION")}
# The default source is a release tag. Check it exists BEFORE anything is removed (an upgrade removes the old
# marketplace entry). A CCT_MARKETPLACE override (a path, a fork) is not checked here.
if [ -z "${CCT_MARKETPLACE:-}" ]; then
  tag_ref=$(git ls-remote --tags https://github.com/dagonet/claude-code-toolkit "refs/tags/v$(head -1 "$ROOT/VERSION" | tr -d '\r')" 2>/dev/null || true)
  [ -n "$tag_ref" ] || die "tag v$(head -1 "$ROOT/VERSION" | tr -d '\r') is not reachable on github.com/dagonet/claude-code-toolkit (not pushed yet, or no network): $NR"
fi
backup() { [ -e "$1" ] && cp -p "$1" "$1.bak-$TS" && echo "  backup: $1.bak-$TS" || true; }

mkdir -p "$L"

# `claude plugin install` switches a plugin on in settings.json even when the user had it off:
# remember its enabledPlugins BEFORE the CLI touches it (step 3 puts them back)
[ -s "$L/settings.json" ] && pre_ep=$(jq -c '.enabledPlugins // {}' "$L/settings.json")
step1=1

echo "1. plugins (cct@dagonet from $CCT_SRC; $PLUGINS)"
# An upgrade: a #tag-pinned marketplace never advances on `plugin update` / `marketplace update` and `marketplace add`
# over an existing entry is refused (measured, claude 2.1.299), so remove the old entry (this uninstalls the plugin),
# then add the new source and install. From here a failure leaves the plugin off: die prints the recovery commands.
mp_json=$(claude plugin marketplace list --json 2>/dev/null || true)
# The remove also uninstalls every other dagonet plugin and deletes its saved userConfig (measured). Record the
# sub-plugins installed at user scope (cct excepted) with their enabled state, and each one's saved values, into a
# mode-600 file in a mode-700 directory that every exit path deletes. The values are never printed.
SUBS=$(claude plugin list --json 2>/dev/null | jq -r '.[] | select((.id | endswith("@dagonet")) and .id != "cct@dagonet" and .scope == "user") | "\(.id) \(.enabled)"' 2>/dev/null || true)
SUBDIR=""
if [ -n "$SUBS" ]; then
  SUBDIR=$(mktemp -d "${TMPDIR:-/tmp}/cct-subcfg.XXXXXX") || die "cannot create a temp directory for the sub-plugin settings: $NR"
  chmod 700 "$SUBDIR"
  trap 'rm -rf "$SUBDIR"' EXIT
  while read -r sp_id sp_on; do
    [ -n "$sp_id" ] || continue
    ( umask 077; claude plugin configure "$sp_id" --json </dev/null 2>/dev/null | jq -c '.inputs // {} | with_entries(select(.value != ""))' 2>/dev/null > "$SUBDIR/$sp_id.json" ) || true
  done <<EOF
$SUBS
EOF
fi
if printf '%s' "$mp_json" | jq -e 'any(.[]; .name == "dagonet")' >/dev/null 2>&1; then
  # capture the old source first: a die after the remove offers it as the rollback
  old_src=$(printf '%s' "$mp_json" | jq -r '.[] | select(.name == "dagonet")
    | (if .source == "git" then .url elif .source == "github" then .repo elif .source == "directory" then .path else (.url // .repo // .path // "") end) as $s
    | if (.ref // "") != "" and (.source == "git" or .source == "github") then "\($s)#\(.ref)" else $s end' 2>/dev/null | head -1 || true)
  claude plugin marketplace remove dagonet || die "cannot remove the old dagonet marketplace: $NR"
  removed=1
  subs_pending=1
fi
claude plugin marketplace add "$CCT_SRC" || die "cannot add the cct marketplace $CCT_SRC: $NR"
claude plugin install cct@dagonet || die "cannot install cct@dagonet: $NR"
removed=""
# put back exactly the recorded sub-plugins (never one that was not listed): install, restore the saved values, then
# disable the ones that were disabled
if [ -n "$SUBS" ]; then
  while read -r sp_id sp_on; do
    [ -n "$sp_id" ] || continue
    claude plugin install "$sp_id" </dev/null || die "cannot reinstall $sp_id (it was installed before this run): $NR"
    if [ -s "$SUBDIR/$sp_id.json" ] && [ "$(cat "$SUBDIR/$sp_id.json")" != "{}" ]; then
      claude plugin configure "$sp_id" --values-stdin < "$SUBDIR/$sp_id.json" >/dev/null 2>&1 || die "cannot restore the saved options of $sp_id (re-enter them with: claude plugin configure $sp_id): $NR"
    fi
    if [ "$sp_on" = false ]; then claude plugin disable "$sp_id" </dev/null || die "cannot disable $sp_id again: $NR"; fi
  done <<EOF
$SUBS
EOF
fi
subs_pending=""
# the optional plugins named with --with: only those, after cct and the restored sub-plugins. One already installed
# was put back by the restore above (and step 3 enables it), so it is not installed a second time.
for w in $WITH_IDS; do
  printf '%s\n' "$SUBS" | awk -v w="$w" '$1 == w {f = 1} END {exit !f}' && continue
  claude plugin install "$w" </dev/null || die "cannot install $w: $NR"
done
mk_list=$(claude plugin marketplace list 2>/dev/null || true)
[[ $mk_list == *"$MARKET"* ]] || claude plugin marketplace add anthropics/claude-plugins-official || die "cannot add $MARKET: $NR"
for p in $PLUGINS; do claude plugin install "$p@$MARKET" || die "cannot install $p@$MARKET: $NR"; done
want_ver=$(head -1 "$ROOT/VERSION" | tr -d '\r')
claude plugin list --json 2>/dev/null | jq -e --arg v "$want_ver" 'any(.[]; .id == "cct@dagonet" and .scope == "user" and .enabled == true and .version == $v)' >/dev/null \
  || die "claude plugin list does not show cct@dagonet (user scope) enabled at $want_ver: $NR; the v4 user-level copies stay"
# step 1 is done: the CLI has written its keys. The backup is taken NOW, so a later die restores to the state the
# CLI left, never to one that predates its marketplace entry (that restore made the recovery `marketplace add` refuse).
backup "$L/settings.json"
plugins_started=1

echo "2. CLAUDE.md (Linux platform section)"
backup "$L/CLAUDE.md"
linux_render_claude_md "$REF/CLAUDE.md" "$PLAT" > "$L/CLAUDE.md.new"
chk=$(linux_check_rendered "$L/CLAUDE.md.new") || { rm -f "$L/CLAUDE.md.new"; die "$chk"; }
mv "$L/CLAUDE.md.new" "$L/CLAUDE.md"

echo "3. settings.json (reference minus Windows-only entries; v4 toolkit hook entries dropped)"
[ -s "$L/settings.json" ] || echo '{}' > "$L/settings.json"
plugins_json=$(for p in $PLUGINS; do printf '"%s@%s":true\n' "$p" "$MARKET"; done | paste -sd, -)
# the toolkit hook names: the leftovers' hooks/<name>.sh lines outside lib/
own_re="(/\\.claude/hooks|@HOOKS@)/($(sed -n 's#^hooks/\([A-Za-z0-9_-]*\)\.sh$#\1#p' "$LEFTOVERS" | paste -sd'|' -))\\.sh([^A-Za-z0-9_.-]|\$)"
# Merge rules (the user's file is theirs): permissions.allow/deny/ask = union of live and reference;
# every other key keeps the LIVE value and the reference only adds missing keys; the toolkit owns
# outputStyle, enabledPlugins["cct@dagonet"], autoMode.environment and the hooks (its entries replaced,
# every other entry kept).
with_json=$(jq -nc '$ARGS.positional' --args $WITH_IDS)
jq -s --arg pf "$LINUX_PATH_FROM" --arg pt "$LINUX_PATH_TO" --argjson ep "{$plugins_json}" --argjson pre "$pre_ep" --argjson with "$with_json" --arg own "$own_re" '
  def disp: ([(.command // "") | tostring] + ((.args // []) | map(tostring)) | join(" "));
  def union($a; $b): reduce (($a // []) + ($b // []))[] as $x ([]; if any(.[]; . == $x) then . else . + [$x] end);
  (.[1].hooks // {}) as $rh
  | .[0] as $l
  | ($l.hooks // {}) as $lh
  | ($lh | with_entries(.key as $ev | [($rh[$ev] // [])[].hooks[] | disp] as $rd
      | .value |= (map(.hooks |= map(disp as $d | select((($d | test($own)) or any($rd[]; . == $d)) | not)))
                   | map(select(.hooks | length > 0))))) as $kept
  | (reduce ($rh | keys_unsorted[]) as $ev ($kept; .[$ev] = $rh[$ev] + (.[$ev] // []))
     | with_entries(select(.value | length > 0))) as $hooks
  | (.[1]
    | del(.hooks)
    | del(.env.CLAUDE_CODE_SHELL, .env.CLAUDE_CODE_USE_POWERSHELL_TOOL)
    | .permissions.allow |= map(select(test("windows-mcp") | not))
    | .autoMode.environment |= map(gsub($pf; $pt))
    | .enabledPlugins = $ep) as $r
  | ($r * $l)
  | reduce ("allow", "deny", "ask") as $k (.; .permissions[$k] = union($l.permissions[$k]; $r.permissions[$k]))
  | if $r.outputStyle then .outputStyle = $r.outputStyle else . end
  | .enabledPlugins += $pre
  | .enabledPlugins += ($with | map({key: ., value: true}) | from_entries)
  | .enabledPlugins["cct@dagonet"] = true
  | .autoMode.environment = $r.autoMode.environment
  | .hooks = $hooks' "$L/settings.json" "$REF/settings.json" > "$L/settings.json.new" \
  || { rm -f "$L/settings.json.new"; die "the settings.json merge failed"; }
mv "$L/settings.json.new" "$L/settings.json"
plugins_started=""

echo "4. v4 user-level leftovers (moved to $L/v4-leftovers.bak-$TS/)"
while IFS= read -r rel; do
  [ -n "$rel" ] && [ -e "$L/$rel" ] || continue
  mkdir -p "$(dirname "$L/v4-leftovers.bak-$TS/$rel")"
  mv "$L/$rel" "$L/v4-leftovers.bak-$TS/$rel"
  echo "  moved: $rel"
done < "$LEFTOVERS"
rmdir "$L/hooks/lib" "$L/hooks" 2>/dev/null || true

if [ -n "$DO_CODEX" ]; then
  echo "5. Codex (scripts/codex-setup.py: agent types, AGENTS.md, config tables, hook launcher, plugins)"
  cx_rc=0; python3 "$ROOT/scripts/codex-setup.py" || cx_rc=$?
  if [ "$cx_rc" -ne 0 ]; then   # not die(): the Claude side is finished and must stay as it is
    echo "install-user-level-linux: codex-setup.py exited $cx_rc (message above); the Claude Code side is installed, fix the Codex side and re-run with --codex" >&2
    exit 1
  fi
  . "$ROOT/scripts/linux/codex-root.sh"
  cx_rc=0; codex_root_check "$ROOT/scripts/codex-setup.py" || cx_rc=$?
  if [ "$cx_rc" -eq 2 ]; then
    echo "install-user-level-linux: cannot work out the machine-level Codex hooks.json: $CODEX_ROOT_STEPS" >&2
    exit 1
  elif [ "$cx_rc" -eq 1 ]; then
    echo "The machine-level Codex hooks file is absent or differs; until it is installed no Codex rule runs."
    echo "$CODEX_ROOT_STEPS"
    echo "Run that one line yourself in a real terminal; this installer never runs sudo."
  fi
fi

echo "done. Restart every running Claude session (they lost the toolkit hooks; plugins load at session start)."
if [ -n "$WITH_IDS" ]; then echo "Optional plugins installed by --with: $WITH_IDS"
else echo "No optional plugin was named: the guards, learning, helpers and Jev plugins are installed only with --with <plugin,...> (see the CHANGELOG's v7 section)."; fi
echo "In each checkout where Jev is on, install the optional cct-jev plugin, then run /cct-jev:jev off and /cct-jev:jev on."
echo "Check: bash $ROOT/scripts/verify-user-level-drift.sh --worktree (0 drift = rendered CLAUDE.md, cct@dagonet at VERSION and enabled, no leftover, no stale hook registration, autoMode.environment as the reference)"
