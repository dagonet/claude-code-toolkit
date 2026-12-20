# scripts/linux/codex-root.sh -- sourced by install-user-level-linux.sh and verify-user-level-drift.sh.
# Is the machine-level Codex hooks.json (the file that makes every Codex rule run) what codex-setup.py
# would install? Reads the root file, never writes it.
#
# codex_root_check <path to codex-setup.py>
#   0  the root file equals the text --print-root-steps prints
#   1  it is absent or different; CODEX_ROOT_STEPS holds the printed instructions (the temp file they name stays)
#   2  cannot determine (python3 or the script failed); CODEX_ROOT_STEPS holds why
# CCT_CODEX_ROOT_HOOKS replaces the root path (default /etc/codex/hooks.json); tests point it at a temp file.
codex_root_check() {
  local py=$1 root=${CCT_CODEX_ROOT_HOOKS:-/etc/codex/hooks.json} tmp
  CODEX_ROOT_STEPS=$(python3 "$py" --print-root-steps 2>&1) || return 2
  tmp=$(printf '%s\n' "$CODEX_ROOT_STEPS" | sed -n 's#^  sudo install -D -m 644 \(.*\) /etc/codex/hooks.json$#\1#p' | tail -n 1)
  tmp=${tmp#\'}; tmp=${tmp%\'}
  [ -n "$tmp" ] && [ -f "$tmp" ] || { CODEX_ROOT_STEPS="no hooks.json text in: $CODEX_ROOT_STEPS"; return 2; }
  if [ -f "$root" ] && cmp -s "$tmp" "$root"; then rm -f "$tmp"; return 0; fi
  return 1
}
