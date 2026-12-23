# scripts/linux/codex-root.sh -- sourced by install-user-level-linux.sh and verify-user-level-drift.sh.
# Is the machine-level Codex hooks.json (the file that makes every Codex rule run) what codex-setup.py
# would install? Reads the root file, never writes it.
#
# codex_root_check <path to codex-setup.py> [uname -s]
#   0  the root file equals the text --print-root-steps prints
#   1  it is absent or different; CODEX_ROOT_STEPS holds the printed instructions (the temp file they name stays)
#   2  cannot determine (python3 or the script failed, or on Windows no ProgramData); CODEX_ROOT_STEPS holds why
# Either way CODEX_ROOT_PATH holds the root file that was read.
# The root file is /etc/codex/hooks.json, or on Windows (uname MINGW*/MSYS*/CYGWIN*; Git Bash) the file under
# %ProgramData%\OpenAI\Codex, whose temp file the printed elevated-PowerShell line names (Copy-Item '<temp>',
# a PowerShell literal: any ' or typographic quote U+2018..U+201B in it doubled).
# CCT_CODEX_ROOT_HOOKS replaces the root path on either; tests point it at a temp file.
codex_root_check() {
  local py=$1 os=${2:-$(uname -s)} root tmp pd q py3=python3
  command -v python3 >/dev/null 2>&1 || py3=python # Git Bash on Windows may only have python
  case "$os" in
    MINGW* | MSYS* | CYGWIN*)
      pd=${ProgramData:-${PROGRAMDATA:-}}
      if [ -z "$pd" ] && [ -z "${CCT_CODEX_ROOT_HOOKS:-}" ]; then
        CODEX_ROOT_PATH=; CODEX_ROOT_STEPS="ProgramData is not set; cannot locate the machine-level hooks.json"; return 2
      fi
      [ -z "$pd" ] || pd=$(cygpath -u "$pd" 2>/dev/null || printf '%s' "$pd")
      root=${CCT_CODEX_ROOT_HOOKS:-$pd/OpenAI/Codex/hooks.json} ;;
    *) root=${CCT_CODEX_ROOT_HOOKS:-/etc/codex/hooks.json} ;;
  esac
  CODEX_ROOT_PATH=$root
  CODEX_ROOT_STEPS=$(PYTHONIOENCODING=utf-8 "$py3" "$py" --print-root-steps 2>&1) || return 2
  case "$os" in
    MINGW* | MSYS* | CYGWIN*)
      tmp=$(printf '%s\n' "$CODEX_ROOT_STEPS" | sed -n "s#^.*Copy-Item '\\(\\([^']\\|''\\)*\\)' .*\$#\\1#p" | tail -n 1)
      tmp=${tmp//\'\'/\'}
      for q in $'\342\200\230' $'\342\200\231' $'\342\200\232' $'\342\200\233'; do tmp=${tmp//"$q$q"/"$q"}; done # U+2018..U+201B
      [ -z "$tmp" ] || tmp=$(cygpath -u "$tmp" 2>/dev/null || printf '%s' "$tmp") ;;
    *)
      tmp=$(printf '%s\n' "$CODEX_ROOT_STEPS" | sed -n 's#^  sudo install -D -m 644 \(.*\) /etc/codex/hooks.json$#\1#p' | tail -n 1)
      tmp=${tmp#\'}; tmp=${tmp%\'} ;;
  esac
  [ -n "$tmp" ] && [ -f "$tmp" ] || { CODEX_ROOT_STEPS="no hooks.json text in: $CODEX_ROOT_STEPS"; return 2; }
  if [ -f "$root" ] && cmp -s "$tmp" "$root"; then rm -f "$tmp"; return 0; fi
  return 1
}
