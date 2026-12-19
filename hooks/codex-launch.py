#!/usr/bin/env python3
"""Run the toolkit plugins' own hook registrations under OpenAI Codex.

Codex trusts only a machine-level hooks file, which calls this launcher once
per event: `codex-launch.py <Event>` with the payload on stdin. The launcher
reads the newest cached version of every enabled `dagonet` plugin, runs each
registration of that event whose matcher matches, and merges the answers by
Claude's hook contract (exit 2 / permissionDecision deny / decision block /
additionalContext). The plugins' hooks.json stay the only registration source.

Fail-closed: on PreToolUse, no plugin found, an unreadable hooks.json, or a
registration that fails or times out is exit 2. Other events warn and go on.
Stdlib only, Python 3.11+. Never prints environment values.
"""
import json
import os
import re
import signal
import subprocess
import sys
import tomllib
from pathlib import Path

MARKETPLACE = "dagonet"
DEFAULT_TIMEOUT = 600
# Codex tool name -> Claude tool names whose registrations also apply to it.
ALIASES = {
    "apply_patch": ["Edit", "Write", "MultiEdit", "NotebookEdit"],
    "collaborationspawn_agent": ["Agent"],
}


def warn(msg):
    print(f"codex-launch: {msg}", file=sys.stderr)


def codex_home(argv):
    if "--codex-home" in argv:
        i = argv.index("--codex-home")
        value = argv[i + 1]
        del argv[i:i + 2]
        return Path(value)
    env = os.environ.get("CODEX_HOME")
    return Path(env) if env else Path.home() / ".codex"


def enabled_plugins(home):
    try:
        cfg = tomllib.loads((home / "config.toml").read_text(encoding="utf-8"))
    except (OSError, tomllib.TOMLDecodeError):
        return []
    suffix = "@" + MARKETPLACE
    return sorted(
        key[: -len(suffix)]
        for key, val in cfg.get("plugins", {}).items()
        if key.endswith(suffix) and isinstance(val, dict) and val.get("enabled") is True
    )


def newest_version_dir(home, plugin):
    base = home / "plugins" / "cache" / MARKETPLACE / plugin
    found = []
    try:
        entries = list(base.iterdir())
    except OSError:
        return None
    for d in entries:
        if d.is_dir() and re.fullmatch(r"\d+(\.\d+)*", d.name):
            found.append((tuple(int(p) for p in d.name.split(".")), d))
    return max(found)[1] if found else None


def matches(matcher, subjects):
    if matcher in (None, "", "*"):
        return True
    try:
        return any(re.fullmatch(matcher, s) for s in subjects)
    except re.error:
        return False


def registrations(plugin_dir, event):
    """Yield (command, timeout, matcher) of one plugin; raises on bad hooks.json."""
    data = json.loads((plugin_dir / "hooks" / "hooks.json").read_text(encoding="utf-8"))
    for group in data.get("hooks", {}).get(event, []):
        for hook in group.get("hooks", []):
            if hook.get("type", "command") == "command" and hook.get("command"):
                yield hook["command"], hook.get("timeout", DEFAULT_TIMEOUT), group.get("matcher")


def run_one(command, timeout, plugin_dir, payload):
    """Return (rc, stdout, stderr); rc None on timeout, -1 if it cannot start."""
    env = dict(os.environ, CLAUDE_PLUGIN_ROOT=str(plugin_dir), PLUGIN_ROOT=str(plugin_dir))
    posix = os.name == "posix"
    try:
        proc = subprocess.Popen(["bash", "-c", command], stdin=subprocess.PIPE,
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                env=env, start_new_session=posix)
    except OSError as exc:
        return -1, "", str(exc)
    try:
        out, err = proc.communicate(payload, timeout=timeout)
    except subprocess.TimeoutExpired:
        if posix:
            os.killpg(proc.pid, signal.SIGKILL)
        else:
            proc.kill()
        proc.communicate()
        return None, "", ""
    return proc.returncode, out.decode("utf-8", "replace"), err.decode("utf-8", "replace")


def parse_json(text):
    try:
        val = json.loads(text)
    except ValueError:
        return None
    return val if isinstance(val, dict) else None


def finish(event, contexts):
    if contexts:
        out = {"hookSpecificOutput": {"hookEventName": event, "additionalContext": "\n\n".join(contexts)}}
        print(json.dumps(out, separators=(",", ":")))
    return 0


def main(argv):
    home = codex_home(argv)
    if len(argv) < 2:
        warn("usage: codex-launch.py [--codex-home DIR] <Event>")
        return 2
    event = argv[1]
    closed = event == "PreToolUse"
    raw = sys.stdin.buffer.read()
    payload = parse_json(raw.decode("utf-8", "replace")) or {}

    def problem(msg):
        if closed:
            print(f"BLOCKED: toolkit rules not found/failed: {msg}", file=sys.stderr)
            return 2
        warn(msg)
        return 0

    plugins = [(p, newest_version_dir(home, p)) for p in enabled_plugins(home)]
    plugins = [(p, d) for p, d in plugins if d]
    if not plugins:
        return problem(f"no enabled {MARKETPLACE} toolkit plugin under {home}")

    if event == "SessionStart":
        subjects = [str(payload.get("source", ""))]
    else:
        name = str(payload.get("tool_name", ""))
        subjects = [name] + ALIASES.get(name, [])

    contexts = []
    for plugin, pdir in plugins:
        try:
            regs = list(registrations(pdir, event))
        except (OSError, ValueError, AttributeError) as exc:
            rc = problem(f"cannot read hooks.json of {plugin}: {exc}")
            if rc:
                return rc
            continue
        for command, timeout, matcher in regs:
            if not matches(matcher, subjects):
                continue
            rc, out, err = run_one(command, timeout, pdir, raw)
            if rc == 2:
                sys.stderr.write(err)
                return 2
            if rc != 0:
                why = "timed out" if rc is None else f"failed (exit {rc})"
                res = problem(f"a {plugin} registration {why}: {command[:80]}")
                if res:
                    return res
                continue
            ans = parse_json(out)
            if not ans:
                continue
            spec = ans.get("hookSpecificOutput") or {}
            if spec.get("permissionDecision") == "deny" or ans.get("decision") == "block":
                print(out.strip())
                return 0
            if spec.get("additionalContext"):
                contexts.append(str(spec["additionalContext"]))
    return finish(event, contexts)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
