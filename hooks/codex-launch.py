#!/usr/bin/env python3
"""Run the toolkit plugins' own hook registrations under OpenAI Codex.

Codex trusts only a machine-level hooks file, which calls this launcher once
per event: `codex-launch.py [--codex-home DIR] <Event>` with the payload on
stdin. The launcher reads the newest cached version of every enabled `dagonet`
plugin, runs each registration of that event whose matcher matches, and merges
the answers by Claude's hook contract. The plugins' hooks.json stay the only
registration source; a plugin that ships no hooks.json has no registrations.
Each registration runs with CLAUDE_PLUGIN_ROOT, with CCT_CODEX_LAUNCHER=1 (Codex
runs no project or user settings.json registration, so hooks/lib/hook-class.sh
must not step aside for one), with CODEX_HOME set to the launcher's Codex home
(Codex passes no CODEX* variable to hooks; model-floor.sh reads agents/ there)
and with CLAUDE_PROJECT_DIR set by project_dir(); an inherited
CLAUDE_PROJECT_DIR is dropped, it names another session's project. A payload
with no cwd key on an event other than PreToolUse (it may be missing on
SubagentStop, M3) starts that walk from the launcher's own working directory, which is Codex's.

Codex blocks a tool on exit 2 + stderr (measured); a JSON deny is not measured
there. So on PreToolUse a registration's `permissionDecision: "deny"` or
`decision: "block"` answer leaves as exit 2 with its reason on stderr. On other
events those answers are forwarded as JSON (exit 0). `additionalContext`
values are joined by a blank line; on SessionStart and UserPromptSubmit the
plain stdout of a registration that exited 0 is context too.

Fail-closed on PreToolUse: no enabled `cct` plugin with a hooks.json (another
plugin's rules do not stand in for its rules), an unreadable
hooks.json, an invalid matcher, a payload without a string tool_name, a payload
cwd that is not an existing absolute directory (UNC refused), no bash, a
registration that times out, one with `"onFailure": "block"` that exits
other than 0/2, or any launcher error is exit 2. Other events warn on stderr
and go on (exit 0). A registration exiting other than 0/2 without
`onFailure: block` only warns. Stdlib only, Python 3.11+. Never prints
environment values.
"""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
from pathlib import Path

MARKETPLACE = "dagonet"
DEFAULT_TIMEOUT = 600
TOOL_EVENTS = ("PreToolUse", "PostToolUse")
PLAIN_CONTEXT_EVENTS = ("SessionStart", "UserPromptSubmit")
# Codex tool name -> Claude tool names whose registrations also apply to it.
ALIASES = {
    "apply_patch": ["Edit", "Write", "MultiEdit", "NotebookEdit"],
    "collaborationspawn_agent": ["Agent"],
    "mcp__github_tools__github_pr_auto_merge": ["mcp__github-tools__github_pr_auto_merge"],
}
ACTIVE = None  # the registration process running now, killed with its tree on a signal


def warn(msg):
    print(f"codex-launch: {msg}", file=sys.stderr)


def parse_args(argv):
    """Return (codex home, event); ValueError on a bad command line."""
    args = list(argv[1:])
    home = None
    if "--codex-home" in args:
        i = args.index("--codex-home")
        if i + 1 >= len(args):
            raise ValueError("--codex-home needs a directory")
        home = Path(args[i + 1])
        del args[i:i + 2]
    if len(args) != 1:
        raise ValueError("usage: codex-launch.py [--codex-home DIR] <Event>")
    if home is None:
        env = os.environ.get("CODEX_HOME")
        home = Path(env) if env else Path.home() / ".codex"
    return home, args[0]


def enabled_plugins(home):
    import tomllib  # here, so Python < 3.11 lands in the guarded error path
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


def registrations(data, event):
    """Return [(command, timeout, matcher, on_failure)] of one hooks.json; raises on a bad shape."""
    if not isinstance(data, dict):
        raise ValueError("not a JSON object")
    regs = []
    for group in data.get("hooks", {}).get(event, []):
        for hook in group.get("hooks", []):
            if hook.get("type", "command") == "command" and hook.get("command"):
                timeout = hook.get("timeout", DEFAULT_TIMEOUT)
                if isinstance(timeout, bool) or not isinstance(timeout, (int, float)):
                    raise ValueError(f"timeout is not a number: {timeout!r}"[:120])
                regs.append((hook["command"], timeout, group.get("matcher"), hook.get("onFailure")))
    return regs


def kill_tree(proc):
    if os.name == "posix":
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
    else:
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(proc.pid)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


PROJECT_MARKS = (os.path.join(".claude", "template-manifest.json"), "PROJECT_CONTEXT.md")


def usable_cwd(cwd):
    """True for an existing absolute directory that is not a UNC path."""
    return (isinstance(cwd, str) and os.path.isabs(cwd)
            and not cwd.replace("\\", "/").startswith("//") and os.path.isdir(cwd))


def project_dir(cwd):
    """The CLAUDE_PROJECT_DIR a registration sees, for a usable cwd: the nearest
    ancestor of cwd (cwd included), up to and including the git toplevel, that holds
    one of PROJECT_MARKS; else the git toplevel; else cwd. Claude's project dir is the
    session's start directory, in a monorepo the package, not the toplevel. Codex sets
    none, and an inherited value would name another session's project
    (hooks/lib/hook-class.sh would then skip a project guard)."""
    try:
        top = subprocess.run(["git", "-C", cwd, "rev-parse", "--show-toplevel"], capture_output=True,
                             text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        top = ""
    if not top:
        return cwd
    stop = os.path.normcase(os.path.realpath(top))
    d = os.path.realpath(cwd)
    while True:
        if any(os.path.isfile(os.path.join(d, mark)) for mark in PROJECT_MARKS):
            return d
        parent = os.path.dirname(d)
        if os.path.normcase(d) == stop or parent == d:
            return top
        d = parent


def run_one(bash, command, timeout, plugin_dir, payload, proj, home):
    """Return (rc, stdout, stderr); rc None on timeout. Raises OSError if it cannot start."""
    global ACTIVE
    env = dict(os.environ, CLAUDE_PLUGIN_ROOT=str(plugin_dir), PLUGIN_ROOT=str(plugin_dir))
    env["CCT_CODEX_LAUNCHER"] = "1"
    env["CODEX_HOME"] = str(home)  # Codex passes no CODEX* var to hooks (M10); model-floor reads agents/ here
    env.pop("CLAUDE_PROJECT_DIR", None)
    if proj:
        env["CLAUDE_PROJECT_DIR"] = proj
    proc = subprocess.Popen([bash, "-c", command], stdin=subprocess.PIPE,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            env=env, start_new_session=os.name == "posix")
    ACTIVE = proc
    try:
        out, err = proc.communicate(payload, timeout=timeout)
    except subprocess.TimeoutExpired:
        kill_tree(proc)
        proc.communicate()
        return None, "", ""
    finally:
        ACTIVE = None
    return proc.returncode, out.decode("utf-8", "replace"), err.decode("utf-8", "replace")


def parse_json(text):
    try:
        val = json.loads(text)
    except ValueError:
        return None
    return val if isinstance(val, dict) else None


def matches(matcher, subjects):
    """True if the matcher applies; raises re.error on an invalid one."""
    if matcher in (None, "", "*"):
        return True
    return any(re.fullmatch(matcher, s) for s in subjects)


def main(home, event):
    closed = event == "PreToolUse"
    raw = sys.stdin.buffer.read()

    def problem(msg):
        if closed:
            print(f"BLOCKED: toolkit rules not found/failed: {msg}", file=sys.stderr)
            return 2
        warn(msg)
        return 0

    payload = parse_json(raw.decode("utf-8", "replace"))
    if payload is None:
        return problem("the event payload is not a JSON object")
    if event in TOOL_EVENTS and not isinstance(payload.get("tool_name"), str):
        return problem("the event payload has no string tool_name")

    sources = []
    for plugin in enabled_plugins(home):
        pdir = newest_version_dir(home, plugin)
        if not pdir:
            continue
        try:
            text = (pdir / "hooks" / "hooks.json").read_text(encoding="utf-8")
        except FileNotFoundError:
            continue  # a plugin without hooks.json registers nothing
        except OSError as exc:
            rc = problem(f"cannot read hooks.json of {plugin}: {exc}")
            if rc:
                return rc
            continue
        sources.append((plugin, pdir, text))
    if closed and "cct" not in [plugin for plugin, _, _ in sources]:
        return problem(f"the cct plugin is not enabled or has no hooks.json under {home}, so its rules cannot run; "
                       "enable the cct plugin again, or remove the machine-level hooks.json to use Codex without the rules")
    if not sources:
        return problem(f"no enabled {MARKETPLACE} toolkit plugin with a hooks.json under {home}")

    bash = shutil.which("bash")
    if not bash:
        return problem("bash not found on PATH")

    if event == "SessionStart":
        subjects = [str(payload.get("source", ""))]
    else:
        name = str(payload.get("tool_name", ""))
        subjects = [name] + ALIASES.get(name, [])

    proj = None
    if "cwd" not in payload and not closed:  # may be missing on SubagentStop (M3): Codex's own cwd starts the walk
        proj = project_dir(os.getcwd())
    elif usable_cwd(payload.get("cwd")):
        proj = project_dir(payload["cwd"])
    else:
        rc = problem("the event payload's cwd is not an existing absolute directory")
        if rc:
            return rc
    contexts = []
    for plugin, pdir, text in sources:
        try:
            regs = registrations(json.loads(text), event)
        except (ValueError, AttributeError, TypeError) as exc:
            rc = problem(f"cannot read hooks.json of {plugin}: {exc}")
            if rc:
                return rc
            continue
        for command, timeout, matcher, on_failure in regs:
            try:
                if not matches(matcher, subjects):
                    continue
            except (re.error, TypeError) as exc:
                rc = problem(f"invalid matcher {matcher!r} in {plugin}: {exc}"[:200])
                if rc:
                    return rc
                continue
            try:
                rc, out, err = run_one(bash, command, timeout, pdir, raw, proj, home)
            except OSError as exc:
                res = problem(f"cannot start a {plugin} registration: {exc}")
                if res:
                    return res
                continue
            if rc == 2:
                # name the hook by its script and last word: `run-hook.sh deny-secret-reads`, `dispatch.sh bash`
                name = " ".join(re.findall(r"[\w.-]+\.sh", command)[:1] + command.split()[-1:])
                sys.stderr.write(err if err.strip() else f"BLOCKED by a {plugin} hook that gave no reason: {name}\n")
                return 2
            if rc != 0:
                why = "timed out" if rc is None else f"failed (exit {rc})"
                msg = f"a {plugin} registration {why}: {command[:80]}"
                if rc is None or on_failure == "block":
                    res = problem(msg)
                    if res:
                        return res
                else:
                    warn(msg)
                continue
            ans = parse_json(out)
            if ans is None:
                if event in PLAIN_CONTEXT_EVENTS and out.strip():
                    contexts.append(out.strip())
                continue
            spec = ans.get("hookSpecificOutput")
            spec = spec if isinstance(spec, dict) else {}
            denied = spec.get("permissionDecision") == "deny"
            if denied or ans.get("decision") == "block":
                if closed:
                    reason = spec.get("permissionDecisionReason") if denied else ans.get("reason")
                    print(str(reason) if reason else f"BLOCKED by a {plugin} rule", file=sys.stderr)
                    return 2
                print(out.strip())
                return 0
            if spec.get("additionalContext"):
                contexts.append(str(spec["additionalContext"]))
    if contexts:
        out = {"hookSpecificOutput": {"hookEventName": event, "additionalContext": "\n\n".join(contexts)}}
        print(json.dumps(out, separators=(",", ":")))
    return 0


def run(argv):
    """Entry point: maps every launcher failure to Claude's contract (exit 2 on PreToolUse)."""
    closed = "PreToolUse" in argv[1:]

    def on_signal(signum, _frame):
        proc = ACTIVE
        if proc is not None:
            kill_tree(proc)
        warn(f"stopped by signal {signum}")
        sys.stderr.flush()
        os._exit(2 if closed else 0)

    for name in ("SIGTERM", "SIGINT", "SIGHUP"):
        sig = getattr(signal, name, None)
        if sig is not None:
            signal.signal(sig, on_signal)
    try:
        home, event = parse_args(argv)
        return main(home, event)
    except Exception as exc:  # noqa: BLE001 -- a launcher that cannot do its job must answer
        msg = f"launcher error: {type(exc).__name__}: {exc}"[:200]
        if closed:
            print(f"BLOCKED: toolkit rules not found/failed: {msg}", file=sys.stderr)
            return 2
        warn(msg)
        return 0


if __name__ == "__main__":
    sys.exit(run(sys.argv))
