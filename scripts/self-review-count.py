#!/usr/bin/env python3
"""self-review-count.py -- counts for the toolkit self-review report (stage 1).

Read-only over Claude Code JSONL transcripts, stdlib only, never shipped to consumers.
It never calls a model or the network. The shared JSON holds counts only: no
conversation text, no path below the clone root, no project name, no env value.
Per-project detail goes to a sibling <out>.local.json that stays on the machine.

  python3 scripts/self-review-count.py [--since YYYY-MM-DD] [--until YYYY-MM-DD]
         [--root DIR] [--clone-root DIR ...] [--toolkit DIR] [--machine LABEL] [--out FILE]
  python3 scripts/self-review-count.py --merge DIR     # one table from every shared JSON in DIR
  python3 scripts/self-review-count.py --self-test
"""
import argparse
import glob
import importlib.util
import json
import math
import os
import platform
import re
import secrets
import shutil
import sys
import tempfile
from datetime import date, timedelta, timezone

sys.dont_write_bytecode = True

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, 'fixtures', 'self-review')
SCHEMA = 1
TOKEN_FIELDS = (('input', 'input_tokens'), ('cache_read', 'cache_read_input_tokens'),
                ('output', 'output_tokens'), ('cache_write', 'cache_creation_input_tokens'))
AGENT_TOOLS = {'Agent', 'Task'}
PLUGIN_PREFIX = 'cct:'
BUILTIN_AGENTS = {'general-purpose', 'Explore', 'Plan', 'statusline-setup', 'claude-code-guide', 'web-fetch'}
SYNTHETIC = '<synthetic>'
DATE_RE = re.compile(r'^\d{4}-\d{2}-\d{2}$')
MODEL_RE = re.compile(r'claude-[a-z0-9.-]+')
# Only a family and short digit groups may follow `claude-`: no dots, no words, no long numbers (an
# account id), so no host or project names.
MODEL_ALLOWED_RE = re.compile(r'claude-(?:(?:opus|sonnet|haiku|fable|instant)(?:-[0-9]{1,8})*'
                              r'|[0-9]{1,8}(?:-[0-9]{1,8})*-(?:opus|sonnet|haiku|instant)(?:-[0-9]{1,8})*)')
HOOK_PATH_RE = re.compile(r'hooks[/\\]([A-Za-z0-9._-]+?)\.sh')
HOOK_NAME_RE = re.compile(r'[A-Za-z0-9][A-Za-z0-9._-]*')
WRAPPER_HOOKS = {'dispatch', 'run-hook'}  # the plugin's launchers: the hook they run is not in their path
BLOCKED_RE = re.compile(r'BLOCKED: (\S+)')
BLOCKED_TEXT_RE = re.compile(r'BLOCKED: ([^"\'$`\\(\r\n]+)')  # the literal start of a refusal text in a hook
COMMAND_RE = re.compile(r'<command-name>/([A-Za-z0-9._-]+:[A-Za-z0-9._-]+)</command-name>')
MIN_PREFIX = 12  # a shorter prefix would match too much
# Texts the plugin's launcher prints when it cannot start a hook; they are not in a hooks/*.sh file.
DISPATCH_REFUSALS = ('cct plugin files are missing', 'bash not found on PATH')
UNATTRIBUTED = '<unattributed>'
MAX_COUNT = 10 ** 15  # a usage field above this is garbage and counts as 0
CORRECTION_RE = re.compile(
    r"^(no\b|nope\b|don['’]?t\b|do not\b|stop\b|wrong\b|that['’]?s (not|wrong)\b|not what\b|i said\b"
    r"|i told you\b|why did you\b|you (forgot|missed|didn['’]?t)\b)", re.IGNORECASE)
CORRECTION_CHARS = 300
# The step-up note the hook agent-result-notes.sh adds to the parent's context, one of two fixed forms:
#   Step-up: <type> failed on <model> (<reason>). Start the same job again on <next model>.
#   Step-up: <type> failed on fable (<reason>). Report this to the user instead of retrying.
# Only the type and the two models are read; the reason is never kept.
STEP_UP_RE = re.compile(r'Step-up: (\S+) failed on (\S+) \(.*?\)\. (?:Start the same job again on ([^\s.]+)\.'
                        r'|Report this to the user instead of retrying\.)')
HOOK_CONTEXT = 'hook_additional_context'  # the attachment type of a hook's additionalContext row
LADDER = ('haiku', 'sonnet', 'opus', 'fable')  # the model names the note carries
USER = 'user'  # the `<to>` of the top-rung form
OTHER = 'other'
NOTE_KINDS = ('helped', 'recurring_failure', 'rule_unused')
# Backlog discipline (hooks/backlog-item-check.sh). `backlog_refusals` keys are `<mode>/<reason>`, both from
# these fixed lists, and only the count of each is kept, never the refusal text. The text never names the mode;
# it is read from the code path that prints the text: bic_file_ok runs only on the file-mode branch of
# bic_judge (bic_refs on the file and brain ones), bic_brain only on the brain one, bic_body_ok and bic_issue_merge
# only on the issue-mode one. A text printed before the mode is known, or in both modes
# (the body-file texts, `Task source`, not inside a checkout), has mode `other`. The reason comes from the first
# fixed substring of the hook's own refusal text (or of a text gc_dir_rule in hooks/lib/git-cmd.sh prints under
# the hook's name) that the result holds, else `other`.
BACKLOG_HOOK = 'backlog-item-check'
BACKLOG_MODES = ('file', 'issue', 'brain', OTHER)
BACKLOG_REASONS = ('no-item', 'no-docs', 'body-unreadable', 'no-subsections', 'wrong-checkout', 'not-pushed', 'no-base', 'mode',
                   'title', 'command-shape', 'payload', 'missing-lib', 'no-consent', 'auto-merge', 'origin-unread',
                   'stale-branch', 'no-gate', 'no-review', 'ask-path', 'expected-head', 'item-unknown', 'item-done', 'item-goal',
                   'unread', OTHER)
BACKLOG_REFUSALS = (  # (substring of the hook's refusal text, mode, reason); the first one found wins
    # merge consent: the hook's own texts and mc_judge's (hooks/lib/merge-consent.sh). First, since
    # 'has no usable origin' would otherwise read as the 'has no usable' of the Task source refusal.
    ('has no usable origin address', OTHER, 'no-consent'),
    ('has not given merge consent', OTHER, 'no-consent'),
    ('an auto-merge lands', OTHER, 'auto-merge'),
    ('is never merged with the gh command', OTHER, 'command-shape'),
    ('no pull request number', OTHER, 'command-shape'),
    ('the call names no repository', OTHER, 'payload'),
    ('belongs to another repository', OTHER, 'wrong-checkout'),
    ('refs/remotes/origin/HEAD is not set: run', OTHER, 'no-base'),
    ('needs the gh command to read', OTHER, 'origin-unread'),
    ('cannot read pull request', OTHER, 'origin-unread'),
    ('only the user merges into another branch', OTHER, 'ask-path'),
    ('from origin: try again', OTHER, 'origin-unread'),
    ('cannot read HEAD.', OTHER, 'wrong-checkout'),
    ('with everything pushed', OTHER, 'not-pushed'),
    ('does not contain the newest', OTHER, 'stale-branch'),
    ('cannot find the gate folder', OTHER, 'no-gate'),
    ('no passed gate', OTHER, 'no-gate'),
    ('merge consent needs a', OTHER, 'no-gate'),
    ('cannot read the change of this branch', OTHER, 'wrong-checkout'),
    ('no approving review', OTHER, 'no-review'),
    ('cannot read the changed files', OTHER, 'wrong-checkout'),
    ('always goes to the user', OTHER, 'ask-path'),
    ('name the commit you merge', OTHER, 'expected-head'),
    ('an entry that is not a plain relative path', OTHER, 'ask-path'),
    ('this PR moves no backlog item', 'file', 'no-item'),
    ('names its open-brain item', 'brain', 'no-item'),
    ('is not an item id', 'brain', 'no-item'),
    ('no open-brain item', 'brain', 'item-unknown'),
    ('is finished: name an unfinished item', 'brain', 'item-done'),
    ('is the goal, not an item', 'brain', 'item-goal'),
    ('backlog, so a merge waits', 'brain', 'unread'),
    ('cannot read the trailers of', 'brain', 'wrong-checkout'),
    ('closes no open issue', 'issue', 'no-item'),
    ('which this merge closes, with gh', 'issue', 'unread'),
    ('this merge would close issue', 'issue', 'item-goal'),
    ('the PR body names no item', 'issue', 'no-item'),
    ('with the subsections ### Untriaged', 'file', 'no-subsections'),
    ('cannot list the changed files', OTHER, 'wrong-checkout'),
    ('cannot read the body file', OTHER, 'body-unreadable'),
    ('the body of this gh pr create cannot be read', OTHER, 'body-unreadable'),
    ('this check cannot tell which file it is', OTHER, 'body-unreadable'),
    ('is not equal to refs/remotes/origin/', OTHER, 'not-pushed'),
    ('no base branch given', OTHER, 'no-base'),
    ('such as ~ or @{}): pass --base', OTHER, 'no-base'),
    ('does not exist locally: fetch first', OTHER, 'no-base'),
    ('such as ~ or @{}): run from the PR', OTHER, 'wrong-checkout'),
    ('this checkout is on', OTHER, 'wrong-checkout'),
    ('is on a detached HEAD', OTHER, 'wrong-checkout'),
    ('cannot read the diff of HEAD', 'file', 'wrong-checkout'),
    ('cannot read the commits of', 'file', 'wrong-checkout'),
    ('is not inside a git checkout', OTHER, 'wrong-checkout'),
    ('has no usable', OTHER, 'mode'),
    ('a flag-shaped word', OTHER, 'title'),
    ('has no value: pass', OTHER, 'command-shape'),
    ('is given more than once', OTHER, 'command-shape'),
    ('this command mentions gh pr together with', OTHER, 'command-shape'),
    ('a directory change in a command with', OTHER, 'command-shape'),  # gc_dir_rule (hooks/lib/git-cmd.sh)
    ('a script this command runs uses', OTHER, 'command-shape'),  # gc_dir_rule (hooks/lib/git-cmd.sh)
    ('the git gates cannot check', OTHER, 'command-shape'),  # gc_read_stdin (hooks/lib/git-cmd.sh)
    ('the hook payload did not parse', OTHER, 'payload'),
    ('the tool input did not parse', OTHER, 'payload'),
    ('the payload carries a command this guard could not read', OTHER, 'payload'),
    ('is not one this guard knows', OTHER, 'payload'),
    ('missing -- run /cct:sync-template', OTHER, 'missing-lib'),
    ('is present but corrupt', OTHER, 'missing-lib'),
    # last: a refusal that names an item fault and the docs line counts as the item's
    ('this PR changes no document', OTHER, 'no-docs'),
)
# Hang shapes (hooks/deny-hang-shapes.sh prints one fixed text per shape). `hang_shape_refusals` keys are from HANG_REASONS.
HANG_HOOK = 'deny-hang-shapes'
HANG_REASONS = ('heredoc', 'poll', 'cd', OTHER)
HANG_REFUSALS = (  # (fixed substring of one `dh_refuse` text of the hook, reason)
    ('a heredoc written into a file', 'heredoc'),
    ("don't poll", 'poll'),
    ('instead of a leading cd', 'cd'),
)
# Another tool's hook refuses a call while the machine is loaded; its record has no hook path and no `BLOCKED:` text.
MACHINE_LOAD = 'machine-load'
MACHINE_LOAD_NEEDLE = 'System under resource pressure'
# The refusal texts the REAL hooks print, read by the self-test (a `dh_refuse "..."` / `bic_refuse "..."` call, a BIC_MSG= / BIC_FIX= text).
DH_REFUSE_RE = re.compile(r'\bdh_refuse "((?:[^"\\]|\\.)*)"')
BIC_REFUSE_RE = re.compile(r'\bbic_refuse "(?!\$\w+")((?:[^"\\]|\\.)*)"|\bBIC_(?:MSG|FIX|DOCS)="((?:[^"\\]|\\.)*)"'
                           r'|echo "BLOCKED: backlog-item-check: ((?:[^"\\]|\\.)*)"')
BIC_REFUSE_VAR_RE = re.compile(r'\bbic_refuse "\$(\w+)"')  # a whole-variable argument, which BIC_REFUSE_RE skips
MC_MSG_RE = re.compile(r'\bMC_MSG="((?:[^"\\]|\\.)+)"')  # mc_judge's texts: the hook refuses with "$MC_MSG"
# hooks/lib/git-cmd.sh prints these under the CALLING hook's name (gc_dir_rule, called by backlog-item-check). Its
# other BLOCKED texts carry no hook name: the missing-json.sh, no-parser and payload texts cannot be reached from the
# backlog hook (it checks the library and the payload first, under its own prefix); the $'...' quoting text of
# gc_read_stdin can (called with --preparsed), this pattern does not see it, and its own BACKLOG_REFUSALS row maps it.
GC_GATE_REFUSE_RE = re.compile(r'echo "BLOCKED: \$\{?\w+\}?: ((?:[^"\\]|\\.)*)"')
# `Item: none` as a line of its own (a commit message or heredoc, optionally closed by a quote), as the last line
# of a quoted -m text that starts with it, or as a quoted -m text of its own.
ITEM_NONE_RE = re.compile(r'(?m)^[ \t]*Item: none[ \t]*["\']?[ \t]*\r?$|["\']Item: none(?:["\']|[ \t]*\r?$)')
ITEM_NONE_LINE_RE = re.compile(r'(?m)^Item: none\r?$')  # a PR body: the line, as the hook reads it
GIT_COMMIT_RE = re.compile(r'\bgit\b[^\n]*\bcommit\b')
SHELL_TOOLS = {'Bash', 'PowerShell'}
CREATE_PR_TOOL = 'mcp__MCP_DOCKER__create_pull_request'
FOLLOWUP_TYPES = {'cct:code-reviewer', 'code-reviewer', 'cct:tester', 'tester'}  # the agents whose report may carry a block
# The shared JSON keys merge() handles: the header ones are not table rows. The self-test fails when
# count() writes a key outside these, so a new measure cannot silently miss the merged table.
HEADER_KEYS = {'schema', 'machine', 'since', 'until', 'claude_code_versions', 'counter_version'}
MEASURE_KEYS = {'spawns', 'start_models', 'starts_above', 'tokens_by_agent', 'step_ups', 'tokens_by_model', 'token_share', 'toolkit_use', 'hook_blocks', 'correction_candidates',
                'correction_kinds', 'notes', 'notes_malformed', 'jev', 'unreadable_files',
                'backlog_item_none', 'backlog_refusals', 'followups', 'hang_shape_refusals', 'typed_user_rows'}
SURFACE_RE = re.compile(r'[A-Za-z0-9][A-Za-z0-9._:+-]{0,63}')  # a name, never a path


def _load_script(filename):
    spec = importlib.util.spec_from_file_location(filename[:-len('.py')].replace('-', '_'),
                                                  os.path.join(HERE, filename))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


_MP = _load_script('measure-process.py')
load_rows, parse_ts, compare = _MP.load_rows, _MP.parse_ts, _MP.compare
_JT = _load_script('jev-tally.py')


def default_machine(system, id_path):
    """A label that tells machines apart without being derived from anything about the host:
    `<os>-<6 hex>`, the hex random, made once and kept in `id_path` for the next run. A missing or
    garbled file gets a new id; if it cannot be written the label is still returned, unstored."""
    try:
        with open(id_path, encoding='utf-8') as fh:
            token = fh.read().strip()
    except OSError:
        token = ''
    if not re.fullmatch(r'[0-9a-f]{6}', token):
        token = secrets.token_hex(3)
        try:
            os.makedirs(os.path.dirname(id_path), exist_ok=True)
            with open(id_path, 'w', encoding='utf-8', newline='\n') as fh:
                fh.write(token + '\n')
        except OSError:
            pass
    return '%s-%s' % (system.lower(), token)


def toolkit_name(called, names):
    """The toolkit name behind a call, or None. `cct:<name>` is the toolkit's (the bare name comes back);
    so is `<plugin>:<name>` when the repo's own plugins/<plugin>/agents/<name>.md or
    plugins/<plugin>/skills/<name>/ holds it (the qualified name comes back, as toolkit_names lists it).
    A bare name may be a Claude Code built-in (Explore) or another plugin's."""
    if not isinstance(called, str):
        return None
    if called.startswith(PLUGIN_PREFIX):
        return called[len(PLUGIN_PREFIX):] if called[len(PLUGIN_PREFIX):] in names else None
    return called if ':' in called and called in names else None


def command_name(typed):
    """The `<plugin>:<name>` of a `/<plugin>:<name>` command row, or None. Whether it is a toolkit skill is
    for toolkit_name to say: only names the repo's own files hold count."""
    hit = COMMAND_RE.search(typed)
    return hit.group(1) if hit else None


def num(value):
    """A usage field as an int; anything non-numeric, NaN, infinite or above MAX_COUNT counts as 0."""
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return 0
    if isinstance(value, float) and not math.isfinite(value):
        return 0
    return int(value) if abs(value) <= MAX_COUNT else 0


def norm_model(model):
    """A model string that is safe to share: the `claude-...` name (after any provider prefix, without a
    `-v<n>`, `:<n>` or `@...` suffix) when it is a known model family, else 'other-model'. A gateway or
    cloud provider's model id can carry a host name, a project name or an account id (an ARN)."""
    hit = MODEL_RE.search(model)
    name = re.sub(r'-v\d+$', '', hit.group()) if hit else ''
    return name if MODEL_ALLOWED_RE.fullmatch(name) else 'other-model'


def ladder_model(name, allowed=LADDER):
    """A model name from a step-up note when it is on the ladder (or in `allowed`), else the
    norm_model answer ('other-model' for anything that is not a known `claude-...` name)."""
    return name if name in allowed else norm_model(name)


def rung(model):
    """The place of a model on LADDER, an alias (`opus`) or a full id (`claude-opus-5-5`), else None."""
    if model in LADDER:
        return LADDER.index(model)
    hit = re.search(r'(?<![a-z])(%s)(?![a-z])' % '|'.join(LADDER), norm_model(model))
    return LADDER.index(hit.group(1)) if hit else None


def file_model(path):
    """The ladder word of the top-level `model:` line in the frontmatter (between the first two `---`
    lines) of an agent file, else None (no file, no such line, `inherit`, a model off the ladder)."""
    try:
        with open(path, encoding='utf-8', errors='replace') as fh:
            lines = fh.read().splitlines()
    except OSError:
        return None
    if not lines or lines[0].strip() != '---':
        return None
    ends = [i for i, line in enumerate(lines) if i and line.strip() == '---']
    for line in lines[1:ends[0]] if ends else ():
        hit = re.match(r'model:[ \t]*(.*)$', line)
        if hit:
            place = rung(hit.group(1).strip())
            return None if place is None else LADDER[place]
    return None


def own_models(toolkit_root, agent_names):
    """-> {shared type key: ladder word}: the own model of each toolkit agent (see file_model) and of
    `general-purpose`, which is the ladder's `sonnet`. A type without an own model has no entry."""
    own = {'general-purpose': 'sonnet'}
    for name in agent_names:
        plugin, _, bare = name.rpartition(':')
        base = os.path.join(toolkit_root, 'plugins', plugin, 'agents') if plugin else os.path.join(toolkit_root, 'agents')
        model = file_model(os.path.join(base, bare + '.md'))
        if model:
            own[name if plugin else PLUGIN_PREFIX + name] = model
    return own


def counter_version(toolkit_root):
    """The first word of the first line of <toolkit>/VERSION when it is a name (SURFACE_RE), else 'unknown'."""
    try:
        with open(os.path.join(toolkit_root, 'VERSION'), encoding='utf-8') as fh:
            words = fh.readline().split()
    except (OSError, ValueError):
        return 'unknown'
    return words[0] if words and SURFACE_RE.fullmatch(words[0]) else 'unknown'


def cut_text(text):
    return text[:CORRECTION_CHARS]


def in_window(day, since, until):
    return since <= day and (not until or day <= until)


def toolkit_names(toolkit_root):
    """-> (skill names, agent names) the toolkit ships, from its skills/ dirs and agents/*.md (bare names),
    plugins/<plugin>/skills/<name>/ and plugins/<plugin>/agents/*.md (listed as `<plugin>:<name>`, the
    plugin being the folder name)."""
    skills_dir, agents_dir = os.path.join(toolkit_root, 'skills'), os.path.join(toolkit_root, 'agents')
    skills = []
    agents = []
    if os.path.isdir(skills_dir):
        skills = [n for n in os.listdir(skills_dir) if os.path.isdir(os.path.join(skills_dir, n))]
    if os.path.isdir(agents_dir):
        agents = [n[:-len('.md')] for n in os.listdir(agents_dir) if n.endswith('.md')]
    for path in glob.glob(os.path.join(toolkit_root, 'plugins', '*', 'skills', '*', '')):
        parts = os.path.normpath(path).split(os.sep)
        skills.append('%s:%s' % (parts[-3], parts[-1]))
    for path in glob.glob(os.path.join(toolkit_root, 'plugins', '*', 'agents', '*.md')):
        plugin = os.path.basename(os.path.dirname(os.path.dirname(path)))
        agents.append('%s:%s' % (plugin, os.path.basename(path)[:-len('.md')]))
    return sorted(skills), sorted(agents)


def user_parts(msg):
    """-> (typed text or None, [(is_error, tool result text, tool_use_id or None)]) of a user message.
    A message holding any tool result is not typed by the user."""
    content = msg.get('content')
    if isinstance(content, str):
        return content, []
    blocks = [b for b in content if isinstance(b, dict)] if isinstance(content, list) else []
    results = []
    for b in blocks:
        if b.get('type') != 'tool_result':
            continue
        inner = b.get('content')
        if isinstance(inner, list):
            inner = '\n'.join(x['text'] for x in inner if isinstance(x, dict) and isinstance(x.get('text'), str))
        use_id = b.get('tool_use_id')
        results.append((b.get('is_error') is True, inner if isinstance(inner, str) else '',
                        use_id if isinstance(use_id, str) else None))
    if results:
        return None, results
    texts = [b['text'] for b in blocks if b.get('type') == 'text' and isinstance(b.get('text'), str)]
    return ('\n'.join(texts) if texts else None), []


def hook_token(token):
    """A `BLOCKED:` token as a hook name: lower-cased, without a trailing `:` or `.sh`."""
    name = token.lower()
    name = name[:-1] if name.endswith(':') else name
    return name[:-len('.sh')] if name.endswith('.sh') else name


def refusal_table(toolkit_root, hook_names):
    """-> [(prefix, hook)], longest prefix first: the toolkit's own refusal texts that do not start with
    a hook name, from the `BLOCKED: ` strings in hooks/*.sh (the hook is the file) and hooks/hooks.json
    (the hook is `dispatch`), plus DISPATCH_REFUSALS. The prefix is the literal text after `BLOCKED: `
    up to the first quote, `$`, backtick, backslash or `(`, and up to the end of its first sentence.
    A prefix found in two hooks maps to `other`."""
    found = {p: {'dispatch'} for p in DISPATCH_REFUSALS}
    paths = [(p, os.path.basename(p)[:-len('.sh')]) for p in glob.glob(os.path.join(toolkit_root, 'hooks', '*.sh'))]
    paths.append((os.path.join(toolkit_root, 'hooks', 'hooks.json'), 'dispatch'))
    for path, hook in paths:
        try:
            with open(path, encoding='utf-8', errors='replace') as fh:
                text = fh.read()
        except OSError:
            continue
        for hit in BLOCKED_TEXT_RE.finditer(text):
            prefix = hit.group(1).strip()
            sentence = re.match(r'(.*?\.)(?:\s|$)', prefix)  # the first sentence, when it ends inside
            prefix = sentence.group(1) if sentence else prefix
            if len(prefix) >= MIN_PREFIX and hook_token(prefix.split()[0]) not in hook_names:
                found.setdefault(prefix, set()).add(hook)
    table = [(p, next(iter(h)) if len(h) == 1 else OTHER) for p, h in found.items()]
    return sorted(table, key=lambda e: (-len(e[0]), e[0]))


def block_hook(text, is_error, refusals=()):
    """The hook behind a real hook denial, else None.

    A denial is an error tool result that starts `PreToolUse:` and has `hook error:` in its first 200
    characters; a result that only quotes `BLOCKED:` is not one. The hook is the first `hooks/<name>.sh`
    in the bracketed command, else the hook of the first `refusals` prefix (see refusal_table) the text
    after the first `BLOCKED: ` starts with, else its first token (lower-cased, without a trailing `:`
    or `.sh`), else `<unattributed>`. The plugin's launchers `dispatch.sh` and
    `run-hook.sh` are not the hook: for `run-hook.sh <name>` the hook is the command's last word, else
    (and for `dispatch.sh`) the `BLOCKED:` text decides.
    """
    if is_error is not True or not text.startswith('PreToolUse:') or 'hook error:' not in text[:200]:
        return None
    head, sep, tail = text.partition(']: ')
    hit = HOOK_PATH_RE.search(head) if sep else None
    if hit and hit.group(1) not in WRAPPER_HOOKS:
        return hit.group(1)
    if hit and hit.group(1) == 'run-hook':
        last = head.split()[-1]
        if HOOK_NAME_RE.fullmatch(last):
            return last.lower()[:-len('.sh')] if last.lower().endswith('.sh') else last.lower()
    hit = BLOCKED_RE.search(tail)
    if not hit:
        return MACHINE_LOAD if MACHINE_LOAD_NEEDLE in text and 'BLOCKED: ' not in text else UNATTRIBUTED
    rest = tail[hit.start() + len('BLOCKED: '):]
    for prefix, hook in refusals:
        if rest.startswith(prefix):
            return hook
    return hook_token(hit.group(1)) or UNATTRIBUTED


def backlog_refusal(text):
    """The `<mode>/<reason>` key of a backlog-item-check refusal text (see BACKLOG_REFUSALS), `<mode>/other`
    when no fixed substring matches. Only the key leaves this function, never the text."""
    for needle, mode, reason in BACKLOG_REFUSALS:
        if needle in text:
            return '%s/%s' % (mode, reason)
    return '%s/%s' % (OTHER, OTHER)


def hang_shape_refusal(text):
    """The reason (see HANG_REASONS) of a deny-hang-shapes refusal text, `other` when no fixed substring matches.
    Only the reason leaves this function, never the text."""
    for needle, reason in HANG_REFUSALS:
        if needle in text:
            return reason
    return OTHER


def has_followups(text):
    """True when the text holds a line exactly `Follow-ups:` followed at once by a line starting `- `
    (the block hooks/agent-result-notes.sh looks for)."""
    lines = text.replace('\r', '').split('\n')
    return any(a == 'Follow-ups:' and b.startswith('- ') for a, b in zip(lines, lines[1:]))


def item_none(name, inp):
    """True when one tool call carries the trailer `Item: none`: a create_pull_request body with the line
    exactly, or a Bash/PowerShell `git commit` command whose text holds it (a -m text or a heredoc). A commit
    made with -F <file> and a PR made with --body-file keep their text out of the transcript: not counted."""
    if name == CREATE_PR_TOOL:
        body = inp.get('body')
        return isinstance(body, str) and ITEM_NONE_LINE_RE.search(body) is not None
    command = inp.get('command')
    return name in SHELL_TOOLS and isinstance(command, str) and GIT_COMMIT_RE.search(command) is not None \
        and ITEM_NONE_RE.search(command) is not None


def human_text(typed):
    """The stripped text of a typed user turn the correction filter can look at (not empty, not a `<` command or
    reminder row), else None."""
    text = (typed or '').strip()
    return text if text and not text.startswith('<') else None


def correction_text(typed):
    """The stripped text when a typed user turn reads as a correction, else None."""
    text = human_text(typed)
    return text if text and CORRECTION_RE.match(text) else None


def assistant_text(msg):
    """The text blocks of an assistant message, joined (a plain string content is the text), or ''."""
    content = msg.get('content')
    if isinstance(content, str):
        return content
    return '\n'.join(b['text'] for b in content if isinstance(b, dict) and b.get('type') == 'text'
                     and isinstance(b.get('text'), str)) if isinstance(content, list) else ''


def walk_strings(value, depth=0):
    """Every string inside a parsed JSON value that holds a step-up note."""
    if isinstance(value, str):
        if 'Step-up: ' in value:
            yield value
    elif depth < 12:
        for item in value.values() if isinstance(value, dict) else value if isinstance(value, list) else ():
            yield from walk_strings(item, depth + 1)


def scan(rows, since, until, refusals=(), step_ups=False):
    """Reduce one transcript to what counts inside the window.

    -> dict: first_day (of the first timestamped row, in or out of the window), first_model (first
    non-synthetic model in the whole transcript) or None, and, for in-window rows only:
    versions {v: n}, usage {message id: (model, {field: n})}, calls [(tool name, input)],
    commands [`<plugin>:<name>` of each `/<plugin>:<name>` command row, once per row],
    blocks [attributed hook name of each real hook denial, see block_hook],
    corrections [(timestamp, text) of each typed user turn that reads as a correction and does not
    answer a question: the latest assistant text before it does not end in `?`],
    step_ups [(type, from model, to model or None) of each step-up note, see STEP_UP_RE], only when
    `step_ups` is set (a main transcript), and only from the strings of an in-window `attachment` row
    of type HOOK_CONTEXT, where a hook's additional context lands: the same text in a tool result
    (a file read, a command's output), in typed text or in an assistant's words is a quote.
    A message split over several rows repeats its usage, so usage is kept once per message id.
    backlog [`<mode>/<reason>` of each real denial by hooks/backlog-item-check.sh, see backlog_refusal],
    hang_shapes [the reason of each real denial by hooks/deny-hang-shapes.sh, see hang_shape_refusal],
    typed_rows [the number of in-window user rows with typed text (see human_text) that are not isMeta, before the question exemption],
    followups [the number of Agent results, from a reviewer or tester call, that hold a non-empty
    `Follow-ups:` block]. All are counts: no refusal or report text is kept.
    """
    out = {'first_day': None, 'first_model': None, 'versions': {}, 'usage': {}, 'calls': [],
           'commands': [], 'blocks': [], 'corrections': [], 'step_ups': [], 'backlog': [], 'hang_shapes': [], 'typed_rows': 0,
           'followups': 0}
    asked = False  # the latest assistant text, in or out of the window, ends in a question mark and no typed, non-isMeta row has followed
    spawned = {}  # tool_use id -> subagent_type of each Agent call seen so far, in or out of the window
    for i, row in enumerate(rows):
        msg = row.get('message')
        model = None
        content = msg.get('content') if isinstance(msg, dict) else None
        if isinstance(msg, dict) and row.get('type') == 'assistant':
            for block in content if isinstance(content, list) else []:
                if isinstance(block, dict) and block.get('type') == 'tool_use' and block.get('name') in AGENT_TOOLS \
                        and isinstance(block.get('id'), str) and isinstance(block.get('input'), dict) \
                        and isinstance(block['input'].get('subagent_type'), str):
                    spawned[block['id']] = block['input']['subagent_type']
            said = assistant_text(msg).rstrip()
            if said:
                asked = said.endswith('?')
            model = msg.get('model') if isinstance(msg.get('model'), str) else None
            if model == SYNTHETIC:
                model = None
            if model:
                model = norm_model(model)
            if model and out['first_model'] is None:
                out['first_model'] = model
        t = parse_ts(row)
        if t is None:
            continue
        if t.tzinfo is not None:
            t = t.astimezone(timezone.utc)
        day = t.date().isoformat()
        if out['first_day'] is None:
            out['first_day'] = day
        if not in_window(day, since, until):
            continue
        version = row.get('version')
        if isinstance(version, str):
            out['versions'][version] = out['versions'].get(version, 0) + 1
        if isinstance(msg, dict) and row.get('type') == 'user':
            typed, results = user_parts(msg)
            for is_error, text, use_id in results:
                hook = block_hook(text, is_error, refusals)
                if hook:
                    out['blocks'].append(hook)
                if hook == BACKLOG_HOOK:
                    out['backlog'].append(backlog_refusal(text))
                if hook == HANG_HOOK:
                    out['hang_shapes'].append(hang_shape_refusal(text))
                if spawned.get(use_id) in FOLLOWUP_TYPES and has_followups(text):
                    out['followups'] += 1
            command = command_name(typed) if typed else None
            if command:
                out['commands'].append(command)
            out['typed_rows'] += bool(human_text(typed) and not row.get('isMeta'))
            text = None if row.get('isMeta') or asked else correction_text(typed)
            asked = asked and not (typed and not row.get('isMeta'))  # only the typed row that directly answers the question is exempt
            if text:
                out['corrections'].append((row['timestamp'] if isinstance(row.get('timestamp'), str) else '', text))
        attached = row.get('attachment') if row.get('type') == 'attachment' else None
        if step_ups and isinstance(attached, dict) and attached.get('type') == HOOK_CONTEXT:
            out['step_ups'] += [hit.groups() for text in walk_strings(attached) for hit in STEP_UP_RE.finditer(text)]
        if not isinstance(msg, dict) or row.get('type') != 'assistant':
            continue
        usage = msg.get('usage')
        if isinstance(usage, dict):
            mid = msg.get('id') or 'row%d' % i
            old_model, old = out['usage'].get(mid, (None, {}))
            merged = {f: max(old.get(f, 0), num(usage.get(src))) for f, src in TOKEN_FIELDS}
            out['usage'][mid] = (old_model or model, merged)
        content = msg.get('content')
        for block in content if isinstance(content, list) else []:
            if isinstance(block, dict) and block.get('type') == 'tool_use' and isinstance(block.get('input'), dict):
                out['calls'].append((block.get('name'), block['input']))
    return out


def agent_type_of(sub_path, agent_names):
    """-> (shared key, verbatim type) for a subagent, from its .meta.json agentType.

    The shared key never carries a project-specific name: `cct:<toolkit agent>` and the Claude Code
    built-ins pass through, a missing or unreadable meta or no agentType is 'unknown', the rest 'other'.
    The verbatim type is for the local-only file.
    """
    try:
        with open(sub_path[:-len('.jsonl')] + '.meta.json', encoding='utf-8') as fh:
            name = json.load(fh).get('agentType')
    except (OSError, ValueError, AttributeError):
        return 'unknown', 'unknown'
    if not isinstance(name, str) or not name:
        return 'unknown', 'unknown'
    return type_key(name, agent_names), name


def type_key(name, agent_names):
    """The shared key of an agent type: a toolkit agent (`cct:<name>` or a repo-held `<plugin>:<name>`) or a built-in passes through;
    an unprefixed name equal to a toolkit agent's bare name is `project-local <name>`; anything else is 'other'."""
    if name in BUILTIN_AGENTS or toolkit_name(name, agent_names):
        return name
    if ':' not in name and name in {n.rpartition(':')[2] for n in agent_names}:
        return 'project-local ' + name
    return OTHER


def _zero():
    return {f: 0 for f, _ in TOKEN_FIELDS}


def toolkit_hooks(toolkit_root):
    """The names (file name without .sh) of the hooks the toolkit ships in hooks/*.sh."""
    return sorted(os.path.basename(p)[:-len('.sh')] for p in glob.glob(os.path.join(toolkit_root, 'hooks', '*.sh')))


def toolkit_surfaces(toolkit_root, skill_names, agent_names, hook_names):
    """Every name a note's surface may carry into the shared file: the toolkit's skills, agents and
    hooks, and each path (with `/`) that exists under templates/general/."""
    surfaces = set(skill_names) | set(agent_names) | set(hook_names)
    base = os.path.join(toolkit_root, 'templates', 'general')
    for cur, dirs, files in os.walk(base):
        for name in dirs + files:
            surfaces.add(os.path.relpath(os.path.join(cur, name), base).replace(os.sep, '/'))
    return surfaces


def parse_note(line, known=()):
    """One improvement-notes line -> the note dict, or None when it is not a valid note: a JSON
    object with a known kind, a YYYY-MM-DD date, a surface that is a toolkit surface (`known`) or a
    plain name (not a path) and a count that is a whole number >= 0 (default 1)."""
    try:
        note = json.loads(line)
    except ValueError:
        return None
    if not isinstance(note, dict) or note.get('kind') not in NOTE_KINDS:
        return None
    day, surface, n = note.get('date'), note.get('surface'), note.get('count', 1)
    if not isinstance(day, str) or not DATE_RE.match(day):
        return None
    try:
        date.fromisoformat(day)  # DATE_RE has the shape; this rejects 2026-13-45
    except ValueError:
        return None
    if not isinstance(surface, str) or not (surface in known or SURFACE_RE.fullmatch(surface)):
        return None
    if isinstance(n, bool) or not isinstance(n, int) or n < 0:
        return None
    return note


def read_notes(clone_roots, known, since, until):
    """Read <root>/*/.claude/improvement-notes.jsonl under every clone root; keep the notes dated in
    [since, until].

    -> (shared notes {kind: {surface: {count, projects}}}, local notes {project: [note]}, malformed
    lines, unreadable files). A surface outside `known` is counted under `other` in the shared notes.
    `projects` is how many distinct projects hold the surface; none is named.
    """
    seen, malformed, unreadable = {}, 0, 0
    local = {}
    for root in clone_roots:
        pattern = os.path.join(os.path.expanduser(root), '*', '.claude', 'improvement-notes.jsonl')
        for path in sorted(glob.glob(pattern)):
            project_dir = os.path.dirname(os.path.dirname(path))
            try:
                with open(path, encoding='utf-8', errors='replace') as fh:
                    lines = [ln for ln in fh.read().splitlines() if ln.strip()]
            except OSError:
                unreadable += 1
                continue
            for ln in lines:
                note = parse_note(ln, known)
                if note is None:
                    malformed += 1
                    continue
                if not in_window(note['date'], since, until):
                    continue
                local.setdefault(os.path.basename(project_dir), []).append(note)
                key = note['surface'] if note['surface'] in known else OTHER
                slot = seen.setdefault(note['kind'], {}).setdefault(key, {'count': 0, 'projects': set()})
                slot['count'] += note.get('count', 1)
                slot['projects'].add(project_dir)
    shared = {kind: {s: {'count': v['count'], 'projects': len(v['projects'])} for s, v in by_surface.items()}
              for kind, by_surface in seen.items()}
    return shared, local, malformed, unreadable


def jev_counts(clone_roots, since, until):
    """Jev router events in the window across the clone roots -> {events, applied, up, down, skipped_files}.
    up/down count applied events whose emitted model ranks above/below the default, as jev-tally does."""
    events, skipped = _JT._load_events(clone_roots, since)
    events = [e for e in events if not until or e['ts'][:10] <= until]
    applied = [e for e in events if e.get('applied') is True]
    rank = _JT._rank
    return {'events': len(events), 'applied': len(applied),
            'up': sum(rank(e.get('emitted')) > rank(e.get('default')) for e in applied),
            'down': sum(rank(e.get('emitted')) < rank(e.get('default')) for e in applied),
            'skipped_files': skipped}


def inputs_line(clone_roots):
    """What the clone roots held, so a run from the wrong place does not pass for a quiet one:
    'clone roots: N, notes files: N, Jev event files: N' (the files count() looks for, windowed or not)."""
    roots = list(dict.fromkeys(os.path.realpath(os.path.expanduser(r)) for r in clone_roots))

    def found(*parts):
        return sum(len(glob.glob(os.path.join(r, '*', *parts))) for r in roots)

    return 'clone roots: %d, notes files: %d, Jev event files: %d' % (
        len(roots), found('.claude', 'improvement-notes.jsonl'), found('.git', 'jev', 'events', '*.json'))


def unique_records(paths):
    """One path per file name: a resumed session's folder holds copies of its parent's records (B-34).
    The largest copy wins, a tie goes to the first in sorted order, an unreadable size counts as -1."""
    best = {}
    for path in sorted(paths):
        try:
            size = os.path.getsize(path)
        except OSError:
            size = -1
        name = os.path.basename(path)
        if name not in best or size > best[name][0]:
            best[name] = (size, path)
    return sorted(path for _, path in best.values())


def count(projects_root, clone_roots, toolkit_root, since, until, machine):
    """Count one machine's transcripts in [since, until], plus the notes and Jev events under the
    clone roots. -> (shared, local)."""
    skill_names, agent_names = toolkit_names(toolkit_root)
    use = {'skills': {n: 0 for n in skill_names}, 'agents': {n: 0 for n in agent_names}}
    versions, spawns, by_model, per_project, step_ups = {}, {}, {}, {}, {}
    above, by_agent = {}, {}
    own = own_models(toolkit_root, agent_names)
    share = {'main': _zero(), 'sub': _zero()}
    hook_names = toolkit_hooks(toolkit_root)
    refusals = refusal_table(toolkit_root, hook_names)
    hook_blocks, local_hooks, corrections = {}, {}, []
    backlog_refusals, backlog_item_none, followups = {}, 0, 0
    hang_shapes, typed_rows = {}, 0
    unreadable = 0
    clone_roots = list(dict.fromkeys(os.path.realpath(os.path.expanduser(r)) for r in clone_roots))
    for slug in sorted(os.listdir(projects_root)):
        pdir = os.path.join(projects_root, slug)
        if not os.path.isdir(pdir):
            continue
        local = per_project[slug] = {'spawns': {}, 'tokens': 0}
        files = [(p, False) for p in glob.glob(os.path.join(pdir, '*.jsonl'))]
        files += [(p, True) for p in unique_records(glob.glob(os.path.join(pdir, '*', 'subagents', 'agent-*.jsonl')))]
        for path, is_sub in sorted(files):
            try:
                rows = load_rows(path)
            except OSError:
                unreadable += 1
                continue
            s = scan(rows, since, until, refusals, step_ups=not is_sub)
            if is_sub:
                atype, verbatim = agent_type_of(path, agent_names)
            for v, n in s['versions'].items():
                versions[v] = versions.get(v, 0) + n
            for model, tok in s['usage'].values():
                for f, _ in TOKEN_FIELDS:
                    share['sub' if is_sub else 'main'][f] += tok[f]
                    local['tokens'] += tok[f]
                    if model:
                        by_model.setdefault(model, _zero())[f] += tok[f]
                    if is_sub:
                        by_agent.setdefault(atype, _zero())[f] += tok[f]
            for hook in s['blocks']:
                key = hook if hook in hook_names or hook == MACHINE_LOAD else OTHER  # a project's own hook name stays local; MACHINE_LOAD is a fixed word
                hook_blocks[key] = hook_blocks.get(key, 0) + 1
                local_hooks[hook] = local_hooks.get(hook, 0) + 1
            for key in s['backlog']:  # main and subagent transcripts alike: a denial or a trailer is in the one that made it
                backlog_refusals[key] = backlog_refusals.get(key, 0) + 1
            for key in s['hang_shapes']:
                hang_shapes[key] = hang_shapes.get(key, 0) + 1
            followups += s['followups']
            backlog_item_none += sum(item_none(name, inp) for name, inp in s['calls'])
            if not is_sub:  # a subagent's user rows are its parent's prompts, not the user's words
                typed_rows += s['typed_rows']
                corrections += [{'project': slug, 'ts': ts, 'text': cut_text(text)} for ts, text in s['corrections']]
            for kind, was, then in s['step_ups']:
                move = '%s->%s' % (ladder_model(was), ladder_model(then or USER, LADDER + (USER,)))
                by_move = step_ups.setdefault(type_key(kind, agent_names), {})
                by_move[move] = by_move.get(move, 0) + 1
            for skill in [] if is_sub else s['commands']:  # a `/<plugin>:<skill>` row starts the skill like a Skill call
                key = toolkit_name(skill, use['skills'])
                if key:
                    use['skills'][key] += 1
            for name, inp in s['calls']:
                if name == 'Skill':
                    called, names = inp.get('skill'), use['skills']
                elif name in AGENT_TOOLS:
                    called, names = inp.get('subagent_type'), use['agents']
                else:
                    continue
                key = toolkit_name(called, names)
                if key:
                    names[key] += 1
            if is_sub and s['first_day'] and in_window(s['first_day'], since, until):
                model = s['first_model'] or 'unknown'
                by_type = spawns.setdefault(atype, {})
                by_type[model] = by_type.get(model, 0) + 1
                if atype in own and rung(model) is not None and rung(model) > rung(own[atype]):
                    move = '%s->%s' % (own[atype], LADDER[rung(model)])
                    above.setdefault(atype, {})[move] = above.get(atype, {}).get(move, 0) + 1
                local['spawns'][verbatim] = local['spawns'].get(verbatim, 0) + 1
    main_total, sub_total = sum(share['main'].values()), sum(share['sub'].values())
    share['sub_share'] = round(sub_total / (main_total + sub_total), 4) if main_total + sub_total else 0.0
    known = toolkit_surfaces(toolkit_root, skill_names, agent_names, hook_names)
    notes, local_notes, notes_malformed, notes_unreadable = read_notes(clone_roots, known, since, until)
    shared = {'schema': SCHEMA, 'machine': machine, 'since': since, 'until': until,
              'counter_version': counter_version(toolkit_root),
              'claude_code_versions': versions, 'spawns': spawns, 'start_models': spawns, 'step_ups': step_ups,
              'starts_above': above, 'tokens_by_model': by_model, 'tokens_by_agent': by_agent,
              'token_share': share, 'toolkit_use': use, 'hook_blocks': hook_blocks,
              'backlog_item_none': backlog_item_none, 'backlog_refusals': backlog_refusals, 'followups': followups,
              'hang_shape_refusals': hang_shapes, 'typed_user_rows': typed_rows,
              'correction_candidates': len(corrections), 'notes': notes, 'notes_malformed': notes_malformed,
              'jev': jev_counts(clone_roots, since, until), 'unreadable_files': unreadable + notes_unreadable}
    return shared, {'per_project': per_project, 'corrections': corrections, 'notes': local_notes,
                    'hook_blocks': local_hooks}


def key_diffs(got, want, path):
    """Lines for every dict in `want` whose key set differs from the matching dict in `got`."""
    if not isinstance(want, dict):
        return []
    if not isinstance(got, dict) or sorted(got) != sorted(want):
        return ['%s: keys want %s, got %s' % (path, sorted(want), sorted(got) if isinstance(got, dict) else got)]
    return [line for k in want for line in key_diffs(got[k], want[k], path + '/' + k)]


def copy_fixture_clones(dest):
    """Copy the fixture clones to dest, renaming each `dot-git` to `.git` (git cannot track a `.git` path)."""
    shutil.copytree(os.path.join(FIXTURES, 'clones'), dest)
    for path in glob.glob(os.path.join(dest, '*', 'dot-git')):
        os.rename(path, os.path.join(os.path.dirname(path), '.git'))


def leak_probes(shared, local, toolkit_bare_names=()):
    """Lines for every private fixture string found in the shared JSON, with a control for each that
    proves the probe can see the string where it is allowed to be."""
    bad = []
    flat_shared, flat_local = json.dumps(shared), json.dumps(local)
    for key in ('starts_above', 'tokens_by_agent', 'start_models', 'step_ups'):  # keys built from agent types
        for kind in shared.get(key, {}):
            if kind.startswith('project-local ') and kind[len('project-local '):] not in toolkit_bare_names:
                bad.append('/shared/%s: project-local for a name the toolkit does not ship (%r)' % (key, kind))
    if OTHER not in shared.get('tokens_by_agent', {}):  # control: the project-only agent's tokens are there, under `other`
        bad.append('CONTROL FAILED: tokens_by_agent has no `other` row for the project-only agent')
    # (string, why it must not be shared, whether it must be in the local file)
    for needle, what, in_local in (
            ('alpha-db-expert', 'a project-specific agent type', True),
            ('ZZ-PRIVATE-MARKER-7f3a', 'conversation text', True),
            ('ZZ-NOTE-MARKER-2c9d', 'a note summary', True),
            ('seal-guard', 'a project hook name', True),
            ('zz-private-surface', 'a project-specific note surface', True),
            ('zz-other-surface', 'a project-specific note surface', True),
            ('alpha', 'the project name', True),
            ('beta', 'a clone (project) name', True),
            ('gamma', 'a clone (project) name', True),
            ('123456789012', 'an account id from a model string', False),
            ('corp.example', 'a gateway host name in a model string', False),
            ('secretproject', 'a project name in a model string', False),
            ('acme', 'a project name after a model family', False),
            ('internal', 'a word after a model name', False),
            ('ZZ-COMMIT-MARKER-5e1b', 'a commit message', False),
            ('ZZ-PRBODY-MARKER-9a4e', 'a PR body', False),
            ('ZZ-FOLLOWUP-MARKER-8d2c', 'a follow-up item', False),
            ('ZZ-REFUSAL-MARKER-3b7a', 'the tail of a refusal text', False)):
        if needle in flat_shared:
            bad.append('/shared: %s leaked (%r)' % (what, needle))
        if in_local and needle not in flat_local:
            bad.append('CONTROL FAILED: %s (%r) is not in the local file' % (what, needle))
    return bad


def inbox_paths(directory):
    """The shared JSON files in a directory: every *.json that is not a *.local.json, sorted."""
    return sorted(p for p in glob.glob(os.path.join(glob.escape(directory), '*.json')) if not p.endswith('.local.json'))


def _dict(value):
    return value if isinstance(value, dict) else {}


def measures(data):
    """One machine's shared JSON -> {row label: count}, one row per measure leaf. A key a machine
    lacks is simply not there (the table reads it as 0). `sub_share` is computed in merge()."""
    rows = {}

    def add(label, n):
        rows[label] = rows.get(label, 0) + num(n)

    def safe_model(model):  # a file may come from an older or hand-made run: never trust its model keys
        return model if model == 'unknown' else norm_model(model)

    def safe_move(move):  # `<from>-><to>`: each side on the ladder (`to` may be `user`), else other-model
        sides = move.split('->') if isinstance(move, str) else []
        if len(sides) != 2:
            return 'other-model->other-model'
        return '%s->%s' % (ladder_model(sides[0]), ladder_model(sides[1], LADDER + (USER,)))

    def safe_type(kind):  # a type key of a hand-made file must not carry free text or a path into a label
        if isinstance(kind, str) and kind.startswith('project-local '):
            return kind if HOOK_NAME_RE.fullmatch(kind[len('project-local '):]) else OTHER
        return kind if isinstance(kind, str) and SURFACE_RE.fullmatch(kind) else OTHER

    # `spawns` is the older name of `start_models`: a file that has both is counted once, under the new name.
    starts = data['start_models'] if 'start_models' in data else data.get('spawns')
    for kind, by_model in _dict(starts).items():
        for model, n in _dict(by_model).items():
            add('start_models %s %s' % (safe_type(kind), safe_model(model)), n)
    for kind, by_move in _dict(data.get('step_ups')).items():
        for move, n in _dict(by_move).items():
            add('step_ups %s %s' % (safe_type(kind), safe_move(move)), n)
    for kind, by_move in _dict(data.get('starts_above')).items():
        for move, n in _dict(by_move).items():
            add('starts_above %s %s' % (safe_type(kind), safe_move(move)), n)
    for kind, by_field in _dict(data.get('tokens_by_agent')).items():
        for field, n in _dict(by_field).items():
            if field in {f for f, _ in TOKEN_FIELDS}:
                add('tokens_by_agent %s %s' % (safe_type(kind), field), n)
    for model, by_field in _dict(data.get('tokens_by_model')).items():
        for field, n in _dict(by_field).items():
            if field in {f for f, _ in TOKEN_FIELDS}:
                add('tokens %s %s' % (safe_model(model), field), n)
    for word, key in (('skill', 'skills'), ('agent_calls', 'agents')):
        for name, n in _dict(_dict(data.get('toolkit_use')).get(key)).items():
            rows['%s %s' % (word, name)] = num(n)
    for key in ('hook_blocks', 'jev'):
        for name, n in _dict(data.get(key)).items():
            rows['%s %s' % (key, name)] = num(n)
    for key in ('correction_candidates', 'typed_user_rows', 'notes_malformed', 'unreadable_files', 'backlog_item_none', 'followups'):
        rows[key] = num(data.get(key))
    for key, n in _dict(data.get('backlog_refusals')).items():  # a hand-made file: only listed modes and reasons
        sides = key.split('/') if isinstance(key, str) else []
        mode, reason = sides if len(sides) == 2 else (OTHER, OTHER)
        add('backlog_refusals %s/%s' % (mode if mode in BACKLOG_MODES else OTHER,
                                         reason if reason in BACKLOG_REASONS else OTHER), n)
    for reason, n in _dict(data.get('hang_shape_refusals')).items():  # a hand-made file: only listed reasons
        add('hang_shapes %s' % (reason if reason in HANG_REASONS else OTHER), n)
    kinds = data.get('correction_kinds')
    for item in kinds if isinstance(kinds, list) else []:
        if isinstance(item, dict) and isinstance(item.get('kind'), str):
            label = 'correction_kind %s' % item['kind']
            rows[label] = rows.get(label, 0) + num(item.get('count'))
    for kind, by_surface in _dict(data.get('notes')).items():
        for surface, slot in _dict(by_surface).items():
            rows['notes %s %s count' % (kind, surface)] = num(_dict(slot).get('count'))
            rows['notes %s %s projects (sum over machines)' % (kind, surface)] = num(_dict(slot).get('projects'))
    return rows


def version_key(version):
    """Sort 2.1.9 before 2.1.10: a run of digits compares by length, then text (never int(), which
    refuses a very long run)."""
    return [(0, len(p.lstrip('0')), p.lstrip('0')) if p.isdecimal() else (1, 0, p)
            for p in re.split(r'([0-9]+)', version) if p]


def sub_share(main, sub):
    return '%.4f' % (round(sub / (main + sub), 4) if main + sub else 0.0)


def cell(text):
    return re.sub(r'[|\r\n]', ' ', str(text))


def merge(paths):
    """Merge the shared JSONs at `paths` into one Markdown table: a row per measure, a column per
    machine label (sorted) and a `total` column; `sub_share`'s total is recomputed from the summed
    main/sub tokens, as is each machine's own. A file that does not parse, is not schema 1 or has no
    valid machine label or dates is listed after the table as `skipped: <file name>`. When several
    files carry one machine label the one with the latest `since` is kept (a tie: the later file
    name); each other is listed as `skipped: <file> (machine <label> also in <kept file>)`."""
    machines, skipped, dropped = {}, [], []
    for path in paths:
        name = os.path.basename(path)
        try:
            with open(path, encoding='utf-8') as fh:
                data = json.load(fh)
            label, since, until = data.get('machine'), data.get('since'), data.get('until')
            if isinstance(data.get('schema'), bool) or data.get('schema') != SCHEMA \
                    or not isinstance(label, str) or not label \
                    or not isinstance(since, str) or not DATE_RE.fullmatch(since) \
                    or not (until is None or isinstance(until, str) and DATE_RE.fullmatch(until)):
                raise ValueError(path)
            share = _dict(data.get('token_share'))
            entry = {'name': name, 'data': data, 'rows': measures(data),
                     'main': sum(num(_dict(share.get('main')).get(f)) for f, _ in TOKEN_FIELDS),
                     'sub': sum(num(_dict(share.get('sub')).get(f)) for f, _ in TOKEN_FIELDS)}
        except (OSError, ValueError, TypeError, AttributeError, RecursionError):
            skipped.append('skipped: %s' % cell(name))
            continue
        old = machines.get(label)
        if old and (old['data']['since'], old['name']) > (since, name):
            dropped.append((name, label))
            continue
        if old:
            dropped.append((old['name'], label))
        machines[label] = entry
    skipped += ['skipped: %s (machine %s also in %s)' % (cell(n), cell(x), cell(machines[x]['name']))
                for n, x in dropped]
    labels = sorted(machines)
    versions = {v for m in machines.values() for v in _dict(m['data'].get('claude_code_versions'))}
    untils = [m['data'].get('until') for m in machines.values()]
    window = '-'
    if machines:
        window = '%s .. %s' % (min(m['data']['since'] for m in machines.values()),
                               'open' if None in untils else max(untils))
    out = ['claude_code_versions: %s' % (', '.join(cell(v) for v in sorted(versions, key=lambda v: (version_key(v), v)))
                                         or '-'),
           'window: %s' % window]
    if len({(m['data']['since'], m['data'].get('until')) for m in machines.values()}) > 1:
        out.append('windows differ: %s' % '; '.join(
            '%s %s..%s' % (cell(x), machines[x]['data']['since'], machines[x]['data'].get('until') or 'open')
            for x in labels))
    counters = {v if isinstance(v, str) and SURFACE_RE.fullmatch(v) else 'unknown'
                for v in (m['data'].get('counter_version') for m in machines.values())}
    out.append('counter versions: %s' % (', '.join(sorted(counters)) or '-'))
    out += ['', '| %s |' % ' | '.join(['measure'] + [cell(x) for x in labels] + ['total']),
            '| %s |' % ' | '.join(['---'] + ['---:'] * (len(labels) + 1))]
    main_sum, sub_sum = sum(m['main'] for m in machines.values()), sum(m['sub'] for m in machines.values())
    for row in sorted({r for m in machines.values() for r in m['rows']} | ({'sub_share'} if machines else set())):
        if row == 'sub_share':
            cells = [sub_share(machines[x]['main'], machines[x]['sub']) for x in labels] + [sub_share(main_sum, sub_sum)]
        else:
            values = [machines[x]['rows'].get(row, 0) for x in labels]
            cells = [str(v) for v in values] + [str(sum(values))]
        out.append('| %s |' % ' | '.join([cell(row)] + cells))
    if skipped:
        out.append('')
        out += sorted(skipped)
    return '\n'.join(out) + '\n'


def merge_checks():
    """Lines for every merge() self-test that fails."""
    inbox = os.path.join(FIXTURES, 'inbox')
    with open(os.path.join(FIXTURES, 'expected-merge.md'), encoding='utf-8') as fh:
        want = fh.read()

    def fixture(name, **changes):
        with open(os.path.join(inbox, name), encoding='utf-8') as fh:
            data = json.load(fh)
        data.update(changes)
        return data

    bad = []
    try:
        if merge(inbox_paths(inbox)) != want:
            bad.append('/merge: the fixture inbox does not give expected-merge.md')
        with tempfile.TemporaryDirectory() as tmp:
            copy = os.path.join(tmp, 'inbox')
            shutil.copytree(inbox, copy)
            # old.json is a full, valid file but for its schema: only the schema check may skip it
            write_json(os.path.join(copy, 'old.json'), fixture('windows-bbbbbb.json', schema=2, machine='linux-cccccc'))
            for name, text in (('broken.json', '{not json'), ('linux-aaaaaa.local.json', '{"per_project": {}}')):
                with open(os.path.join(copy, name), 'w', encoding='utf-8', newline='\n') as fh:
                    fh.write(text)
            if merge(inbox_paths(copy)) != want + '\nskipped: broken.json\nskipped: old.json\n':
                bad.append('/merge: a malformed or schema 2 file is not listed as skipped, or a .local.json is read')
        one = merge([os.path.join(inbox, 'linux-aaaaaa.json')])
        if '| measure | linux-aaaaaa | total |' not in one or '| sub_share | 0.3571 | 0.3571 |' not in one:
            bad.append('/merge: one machine has no total column')
        if 'windows differ' in one:
            bad.append('/merge: one machine reports differing windows')
        if '\nwindow: 2026-11-01 .. 2026-12-06\nwindows differ: linux-aaaaaa 2026-11-01..2026-11-30; ' \
                'windows-bbbbbb 2026-11-08..2026-12-06\ncounter versions: 7.2.1, unknown\n\n' not in want:
            bad.append('/merge: the fixture inbox differs in window but expected-merge.md has no windows-differ line')
        with tempfile.TemporaryDirectory() as tmp:  # one window on two machines: no windows-differ line
            write_json(os.path.join(tmp, 'a.json'), fixture('linux-aaaaaa.json'))
            write_json(os.path.join(tmp, 'b.json'), fixture('windows-bbbbbb.json', since='2026-11-01', until='2026-11-30'))
            if 'windows differ' in merge(inbox_paths(tmp)):
                bad.append('/merge: two machines with one window report differing windows')
        with tempfile.TemporaryDirectory() as tmp:  # one label in four files: the latest since wins, a tie the later name
            for name, since, n in (('a-old.json', '2026-11-01', 11), ('b-new.json', '2026-11-15', 99),
                                   ('c-tie.json', '2026-11-15', 55), ('z-stale.json', '2026-10-02', 7)):
                write_json(os.path.join(tmp, name), fixture('linux-aaaaaa.json', since=since, correction_candidates=n))
            got = merge(inbox_paths(tmp))
            lost = ''.join('skipped: %s (machine linux-aaaaaa also in c-tie.json)\n' % n
                           for n in ('a-old.json', 'b-new.json', 'z-stale.json'))
            if not got.endswith('\n\n' + lost) or '| correction_candidates | 55 | 55 |' not in got \
                    or 'window: 2026-11-15 .. 2026-11-30\n' not in got or '| measure | linux-aaaaaa | total |' not in got:
                bad.append('/merge: a repeated machine label is not won by the newest run, or the reason is wrong')
        with tempfile.TemporaryDirectory() as tmp:  # an open-ended window
            write_json(os.path.join(tmp, 'a.json'), fixture('linux-aaaaaa.json'))
            write_json(os.path.join(tmp, 'b.json'), fixture('windows-bbbbbb.json', until=None))
            got = merge(inbox_paths(tmp))
            if 'window: 2026-11-01 .. open\n' not in got:
                bad.append('/merge: a machine without an until does not give an open window')
            if 'windows differ: linux-aaaaaa 2026-11-01..2026-11-30; windows-bbbbbb 2026-11-08..open\n' not in got:
                bad.append('/merge: an open window is not named in the windows-differ line')
        with tempfile.TemporaryDirectory() as tmp:  # a bad schema-1 file must not crash the merge
            write_json(os.path.join(tmp, 'a.json'), fixture('linux-aaaaaa.json'))
            odd = fixture('windows-bbbbbb.json', machine='windows-eeeeee')
            odd['token_share']['sub_share'] = 10 ** 400
            odd['claude_code_versions'] = {'2\u00b2': 1, '9' * 5000: 1, 'v|1\n2': 1}
            write_json(os.path.join(tmp, 'b.json'), odd)
            write_json(os.path.join(tmp, 'c-bad-date.json'), fixture('windows-bbbbbb.json', since='11/08/2026'))
            got = merge(inbox_paths(tmp))
            if not got.endswith('\nskipped: c-bad-date.json\n') or '| measure | linux-aaaaaa | windows-eeeeee | total |' not in got \
                    or '2\u00b2' not in got.split('\n')[0]:
                bad.append('/merge: a huge sub_share, an odd version key or a bad date is not handled')
            if 'v 1 2' not in got.split('\n')[0] or not got.split('\n')[1].startswith('window: '):
                bad.append('/merge: a version with a pipe or a newline breaks the header line')
        if 'counter versions: 7.2.1, unknown\n' not in want or 'counter versions: unknown\n' not in one:
            bad.append('/merge: the counter versions line is missing, or a file without the key does not read unknown')
        with tempfile.TemporaryDirectory() as tmp:  # a hand-made file: free text in a version, a project-local label or an own-model move
            hand = fixture('windows-bbbbbb.json', counter_version='7.2.1\n|x')
            hand['start_models'] = {'project-local ZZ free text|x': {'claude-sonnet-5-5': 2}, 'project-local coder': {'unknown': 1}}
            hand['starts_above'] = {'project-local ZZ free text': {'sonnet->corp.example.com': 1, 'not a move': 1}}
            hand['tokens_by_agent'] = {'general-purpose': {'input': 1, 'ZZ-free-field': 5, 'cache_write': 2}}
            hand['step_ups'] = {'project-local ZZ free': {'sonnet->opus': 1}}
            hand['tokens_by_agent']['project-local ZZ free'] = {'output': 1}
            hand['tokens_by_model'] = {'claude-opus-5-5': {'/home/u/git/ZZpathfield': 2}}  # a path as a token field name
            for key in ('/home/u/git/ZZsecretproj', 'ZZ free text agent'):  # a bare path, free text: not a type name
                hand['start_models'][key] = {'claude-haiku-5-5': 1}
                hand['step_ups'][key] = {'sonnet->opus': 1}
                hand['starts_above'][key] = {'sonnet->opus': 1}
                hand['tokens_by_agent'][key] = {'output': 1}
            write_json(os.path.join(tmp, 'a.json'), hand)
            got = merge(inbox_paths(tmp))
            if 'ZZ' in got or 'corp.example' in got or 'counter versions: unknown\n' not in got \
                    or '| start_models other claude-sonnet-5-5 | 2 | 2 |' not in got \
                    or '| start_models project-local coder unknown | 1 | 1 |' not in got \
                    or '| starts_above other sonnet->other-model | 1 | 1 |' not in got \
                    or '| tokens_by_agent general-purpose cache_write | 2 | 2 |' not in got:
                bad.append('/merge: a hand-made version, project-local label, own-model move or token field reaches the table')
        with tempfile.TemporaryDirectory() as tmp:  # a model key from an older or hand-made file is normalised
            leaky = fixture('windows-bbbbbb.json')
            leaky['tokens_by_model'] = {'other-model': {'input': 1, 'cache_read': 0, 'output': 0},
                                        'claude-gateway.corp.example.com': {'input': 2, 'cache_read': 0, 'output': 0},
                                        'claude-opus-5-5[1m]': {'input': 4, 'cache_read': 0, 'output': 0}}
            leaky['start_models'] = {'cct:coder': {'claude-gateway.corp.example.com': 3, 'other-model': 1, 'unknown': 5}}
            leaky['step_ups'] = {'cct:coder': {'claude-gateway.corp.example.com->opus': 2, 'sonnet->user': 1,
                                               'sonnet->corp.example.com': 1, 'not a move': 1}}
            write_json(os.path.join(tmp, 'a.json'), leaky)
            got = merge(inbox_paths(tmp))
            if 'corp.example' in got or '| tokens other-model input | 3 | 3 |' not in got \
                    or '| tokens claude-opus-5-5 input | 4 | 4 |' not in got \
                    or '| start_models cct:coder other-model | 4 | 4 |' not in got \
                    or '| start_models cct:coder unknown | 5 | 5 |' not in got:
                bad.append('/merge: a model key is not normalised and summed, or a host name reaches the table')
            if '| step_ups cct:coder other-model->opus | 2 | 2 |' not in got \
                    or '| step_ups cct:coder sonnet->user | 1 | 1 |' not in got \
                    or '| step_ups cct:coder sonnet->other-model | 1 | 1 |' not in got \
                    or '| step_ups cct:coder other-model->other-model | 1 | 1 |' not in got:
                bad.append('/merge: a step-up move is not normalised, or a host name or a free text reaches the table')
            leaky['backlog_refusals'] = {'file/no-item': 2, 'issue/no-item': 1, 'corp.example/no-item': 1,
                                         'file/ZZ-free-text': 3, 'plain': 1, 'a/b/c': 2}
            write_json(os.path.join(tmp, 'a.json'), leaky)
            got = merge(inbox_paths(tmp))
            if 'corp.example' in got or 'ZZ-free-text' in got or '| backlog_refusals file/no-item | 2 | 2 |' not in got \
                    or '| backlog_refusals issue/no-item | 1 | 1 |' not in got \
                    or '| backlog_refusals other/no-item | 1 | 1 |' not in got \
                    or '| backlog_refusals file/other | 3 | 3 |' not in got \
                    or '| backlog_refusals other/other | 3 | 3 |' not in got:
                bad.append('/merge: a backlog refusal key is not normalised and summed, or a free text reaches the table')
            leaky['hang_shape_refusals'] = {'poll': 2, 'ZZ-free-text': 3, 'corp.example': 1, 'other': 1}
            write_json(os.path.join(tmp, 'a.json'), leaky)
            got = merge(inbox_paths(tmp))
            if 'corp.example' in got or 'ZZ-free-text' in got or '| hang_shapes poll | 2 | 2 |' not in got \
                    or '| hang_shapes other | 5 | 5 |' not in got:
                bad.append('/merge: a hang-shape reason is not normalised and summed, or a free text reaches the table')
    except Exception as exc:  # a crash must read as a failed test, not a traceback
        bad.append('/merge: exception %s: %s' % (type(exc).__name__, exc))
    return bad


def machine_checks():
    """Lines for every default_machine() self-test that fails. The id file is always in a temp dir."""
    bad = []
    with tempfile.TemporaryDirectory() as tmp:
        id_file = os.path.join(tmp, 'sub', 'machine-id')
        label = default_machine('Linux', id_file)
        if not re.fullmatch(r'linux-[0-9a-f]{6}', label):
            bad.append('/default_machine: %r does not match linux-<6 hex>' % label)
        if not os.path.isfile(id_file):
            bad.append('/default_machine: a missing id file was not created')
        elif default_machine('Linux', id_file) != label:
            bad.append('/default_machine: one id file gave two labels')
        if default_machine('Windows', id_file) != 'windows-' + label[len('linux-'):]:
            bad.append('/default_machine: the stored id is not reused under another os name')
        os.makedirs(os.path.dirname(id_file), exist_ok=True)
        with open(id_file, 'w', encoding='utf-8') as fh:
            fh.write('not an id')
        fresh = default_machine('Linux', id_file)
        if not re.fullmatch(r'linux-[0-9a-f]{6}', fresh) or default_machine('Linux', id_file) != fresh:
            bad.append('/default_machine: a garbled id file is not replaced by a stored id')
        bad_dir = os.path.join(tmp, 'blocker')
        with open(bad_dir, 'w', encoding='utf-8') as fh:  # a file where the directory should be: still a label
            fh.write('x')
        if not re.fullmatch(r'linux-[0-9a-f]{6}', default_machine('Linux', os.path.join(bad_dir, 'machine-id'))):
            bad.append('/default_machine: an id file that cannot be written gave no label')
    return bad


def self_test():
    with open(os.path.join(FIXTURES, 'expected.json'), encoding='utf-8') as fh:
        expected = json.load(fh)
    try:
        with tempfile.TemporaryDirectory() as tmp:
            clones = os.path.join(tmp, 'clones')
            copy_fixture_clones(clones)
            shared, local = count(os.path.join(FIXTURES, 'projects'), [clones], os.path.join(FIXTURES, 'toolkit'),
                                  expected['since'], expected['until'], expected['machine'])
            inputs = inputs_line([clones, clones])
            empty = inputs_line([os.path.join(tmp, 'no-such-dir')])
    except Exception as exc:  # a crash must read as a failed test, not a traceback
        print('SELF-TEST FAIL exception: %s: %s' % (type(exc).__name__, exc))
        return 1
    bad = compare(shared, expected)
    if not set(shared) <= HEADER_KEYS | MEASURE_KEYS:
        bad.append('/merge: count() writes keys merge() does not handle: %s' % sorted(set(shared) - HEADER_KEYS - MEASURE_KEYS))
    if not set(shared['toolkit_use']) <= {'skills', 'agents'}:
        bad.append('/merge: toolkit_use has keys merge() does not handle: %s' % sorted(set(shared['toolkit_use'])))
    # compare() ignores keys the expectation lacks; these maps must hold exactly the expected keys,
    # all the way down (so "one model per spawn" is pinned too).
    for key in ('claude_code_versions', 'spawns', 'start_models', 'starts_above', 'step_ups', 'tokens_by_model', 'tokens_by_agent', 'toolkit_use', 'hook_blocks',
                'backlog_refusals', 'hang_shape_refusals', 'notes', 'jev'):
        bad += key_diffs(shared.get(key), expected[key], '/' + key)
    want_local = {'-home-u-git-alpha': {'spawns': {'cct:coder': 2, 'Explore': 1, 'alpha-db-expert': 1, 'unknown': 2,
                                                   'general-purpose': 2, 'coder': 1, 'web-fetch': 1},
                                        'tokens': 11414}}
    if local['per_project'] != want_local:
        bad.append('/per_project: got %s' % local['per_project'])
    # B-34: one record per file name in a project; the largest copy wins, a tie goes to the first in sorted order,
    # an unreadable size counts as -1.
    with tempfile.TemporaryDirectory() as tmp:
        def rec(folder, name, size):
            d = os.path.join(tmp, folder)
            os.makedirs(d, exist_ok=True)
            with open(os.path.join(d, name), 'wb') as fh:
                fh.write(b'x' * size)
            return os.path.join(d, name)
        a1, b1 = rec('a', 'agent-1.jsonl', 5), rec('b', 'agent-1.jsonl', 9)
        a2, b2 = rec('a', 'agent-2.jsonl', 4), rec('b', 'agent-2.jsonl', 4)
        a3 = rec('a', 'agent-3.jsonl', 1)
        gone = os.path.join(tmp, 'a', 'agent-4.jsonl')
        b4 = rec('b', 'agent-4.jsonl', 0)
        for what, paths, want in (
                ('the largest of one name', [a1, b1], [b1]),
                ('equal sizes: the first in sorted order', [b2, a2], [a2]),
                ('different names are all kept', [a3, a1], sorted([a3, a1])),
                ('a winner from a later folder keeps the result sorted', [a1, a3, b1], [a3, b1]),
                ('an unreadable size loses to a readable one', [gone, b4], [b4]),
                ('an unreadable size alone is kept', [gone], [gone])):
            got = unique_records(paths)
            if got != want:
                bad.append('/unique_records: %s: want %r, got %r' % (what, want, got))
    # the type of a record is read from the meta file beside the copy that is counted (the longest), not another copy's
    with tempfile.TemporaryDirectory() as tmp:
        def sub(folder):
            return os.path.join(tmp, 'projects', 'proj', folder, 'subagents')
        row = {'type': 'assistant', 'timestamp': '2026-11-10T10:00:00Z',
               'message': {'id': 'm1', 'role': 'assistant', 'model': 'claude-sonnet-5-5', 'content': 'x'}}
        for folder, rows, meta in (('s1', [row], True), ('s2', [row, dict(row, timestamp='2026-11-10T10:01:00Z')], False)):
            os.makedirs(sub(folder))
            with open(os.path.join(sub(folder), 'agent-x.jsonl'), 'w', encoding='utf-8') as fh:
                fh.write(''.join(json.dumps(r) + '\n' for r in rows))
            if meta:
                with open(os.path.join(sub(folder), 'agent-x.meta.json'), 'w', encoding='utf-8') as fh:
                    fh.write('{"agentType": "cct:coder"}')
        got = count(os.path.join(tmp, 'projects'), [tmp], os.path.join(FIXTURES, 'toolkit'),
                    '2026-11-01', '2026-11-30', 'fixture')[0]['start_models']
        if got != {'unknown': {'claude-sonnet-5-5': 1}}:
            bad.append('/count: the meta is not read beside the counted copy: got %s' % got)
    bad += leak_probes(shared, local, {n.rpartition(':')[2] for n in toolkit_names(os.path.join(FIXTURES, 'toolkit'))[1]})
    # v7.0.0: a language plugin's agent counts by `<plugin>:<name>` (the plugin is the folder under plugins/);
    # a name the repo's own files do not hold stays 'other'.
    fixture_agents = toolkit_names(os.path.join(FIXTURES, 'toolkit'))[1]
    for want, got, what in (
            ('dotnet-tools:dotnet-coder', toolkit_name('dotnet-tools:dotnet-coder', fixture_agents), 'a plugin agent the files hold'),
            (None, toolkit_name('foo-tools:foo-coder', fixture_agents), 'an unknown plugin agent'),
            (None, toolkit_name('dotnet-tools:other-agent', fixture_agents), 'another agent of a known plugin'),
            (None, toolkit_name('cct:dotnet-coder', fixture_agents), 'the old cct: name of a moved coder'),
            (None, toolkit_name('dotnet-coder', fixture_agents), 'the bare name of a plugin agent'),
            ('coder', toolkit_name('cct:coder', fixture_agents), 'a core agent'),
            ('dotnet-tools:dotnet-coder', type_key('dotnet-tools:dotnet-coder', fixture_agents), 'a plugin agent as a spawn type'),
            (OTHER, type_key('foo-tools:foo-coder', fixture_agents), 'an unknown plugin agent as a spawn type')):
        if got != want:
            bad.append('/plugin agents: %s: want %r, got %r' % (what, want, got))
    # B-35: ladder places of aliases and full ids, own models from the agent files' frontmatter, project-local types
    for model, want in (('opus', 2), ('claude-opus-5-5', 2), ('claude-opus-5-5[1m]', 2), ('claude-3-5-sonnet-20241022', 1),
                        ('us.anthropic.claude-haiku-5-5-v1:0', 0), ('claude-fable-5', 3), ('inherit', None), ('unknown', None),
                        ('other-model', None), ('claude-instant-1', None), ('claude-gateway.corp.example.com', None)):
        if rung(model) != want:
            bad.append('/rung(%r): want %s, got %s' % (model, want, rung(model)))
    # the fixture coder.md names a full id (it maps to sonnet); dotnet-coder says `inherit` in its frontmatter and
    # `model: opus` in its body (no entry); Explore.md has no frontmatter at all
    if own_models(os.path.join(FIXTURES, 'toolkit'), fixture_agents) != {'general-purpose': 'sonnet', 'cct:coder': 'sonnet'}:
        bad.append('/own_models: got %s' % own_models(os.path.join(FIXTURES, 'toolkit'), fixture_agents))
    with tempfile.TemporaryDirectory() as tmp:
        for text, want, what in (('---\nmodel: opus\n---\n', 'opus', 'an alias'),
                                 ('---\nname: x\nmodel: "opus"\n---\n', None, 'a quoted alias (never guess)'),
                                 ('---\n  model: opus\n---\n', None, 'an indented line'),
                                 ('---\nname: x\n---\nmodel: opus\n', None, 'a line after the frontmatter'),
                                 ('---\nmodel: opus\n', None, 'a frontmatter that never closes'),
                                 ('model: opus\n---\n', None, 'no opening line'),
                                 ('---\nmodel: gpt-x\n---\n', None, 'a model off the ladder')):
            path = os.path.join(tmp, 'a.md')
            with open(path, 'w', encoding='utf-8', newline='\n') as fh:
                fh.write(text)
            if file_model(path) != want:
                bad.append('/file_model(%s): want %s, got %s' % (what, want, file_model(path)))
        if file_model(os.path.join(tmp, 'missing.md')) is not None:
            bad.append('/file_model: a missing file must give None')
    with tempfile.TemporaryDirectory() as tmp:  # a plugin agent's own model: keyed `<plugin>:<name>`, read from plugins/<plugin>/agents/
        os.makedirs(os.path.join(tmp, 'plugins', 'p', 'agents'))
        with open(os.path.join(tmp, 'plugins', 'p', 'agents', 'a.md'), 'w', encoding='utf-8', newline='\n') as fh:
            fh.write('---\nmodel: opus\n---\n')
        got = own_models(tmp, toolkit_names(tmp)[1])
        if got != {'general-purpose': 'sonnet', 'p:a': 'opus'}:
            bad.append('/own_models: a plugin agent: got %s' % got)
    with tempfile.TemporaryDirectory() as tmp:  # a start below the own model is not "above"
        d = os.path.join(tmp, 'projects', 'proj', 's1', 'subagents')
        os.makedirs(d)
        with open(os.path.join(d, 'agent-x.jsonl'), 'w', encoding='utf-8') as fh:
            fh.write(json.dumps({'type': 'assistant', 'timestamp': '2026-11-10T10:00:00Z',
                                 'message': {'id': 'm1', 'role': 'assistant', 'model': 'claude-haiku-5-5', 'content': 'x'}}) + '\n')
        with open(os.path.join(d, 'agent-x.meta.json'), 'w', encoding='utf-8') as fh:
            fh.write('{"agentType": "general-purpose"}')
        got = count(os.path.join(tmp, 'projects'), [tmp], os.path.join(FIXTURES, 'toolkit'),
                    '2026-11-01', '2026-11-30', 'fixture')[0]
        if got['start_models'] != {'general-purpose': {'claude-haiku-5-5': 1}} or got['starts_above'] != {}:
            bad.append('/count: a start below the own model: got %s, %s' % (got['start_models'], got['starts_above']))
    with tempfile.TemporaryDirectory() as tmp:  # counter_version: the first word, a name only; no file is unknown
        for text, want in ((None, 'unknown'), ('7.2.1 extra words\n', '7.2.1'), ('/home/u/git/x 7.2.1\n', 'unknown')):
            if text is not None:
                with open(os.path.join(tmp, 'VERSION'), 'w', encoding='utf-8') as fh:
                    fh.write(text)
            if counter_version(tmp) != want:
                bad.append('/counter_version(%r): want %s, got %s' % (text, want, counter_version(tmp)))
    for want, got, what in (
            ('project-local coder', type_key('coder', fixture_agents), 'an unprefixed toolkit agent name'),
            ('project-local dotnet-coder', type_key('dotnet-coder', fixture_agents), 'the bare name of a plugin agent'),
            (OTHER, type_key('alpha-db-expert', fixture_agents), 'a name the toolkit does not ship'),
            (OTHER, type_key('x:coder', fixture_agents), 'a prefixed name that is not the toolkit\'s'),
            (OTHER, type_key('coder ', fixture_agents), 'a name that only starts like a toolkit agent'),
            ('Explore', type_key('Explore', fixture_agents), 'a built-in that is also a toolkit file'),
            ('web-fetch', type_key('web-fetch', fixture_agents), 'a built-in'),
            ('cct:coder', type_key('cct:coder', fixture_agents), 'a toolkit agent')):
        if got != want:
            bad.append('/type_key: %s: want %r, got %r' % (what, want, got))
    # v6.3: a skill in an optional plugin counts by `<plugin>:<name>` (the plugin is the folder under plugins/);
    # a name the repo's own files do not hold stays unknown, and so does the old cct: name of a moved skill.
    fixture_skills = toolkit_names(os.path.join(FIXTURES, 'toolkit'))[0]
    for want, got, what in (
            ('cct-helpers:commit', toolkit_name('cct-helpers:commit', fixture_skills), 'a plugin skill the files hold'),
            (None, toolkit_name('cct-helpers:ghost', fixture_skills), 'an unknown skill of a known plugin'),
            (None, toolkit_name('foo-helpers:commit', fixture_skills), 'an unknown plugin'),
            ('commit', toolkit_name('cct:commit', fixture_skills), 'a core skill'),
            (None, toolkit_name('cct:ghost', fixture_skills), 'an unknown core skill'),
            ('cct-helpers:commit', command_name('<command-name>/cct-helpers:commit</command-name>'),
             'a command row of a plugin skill'),
            ('cct-jev:jev', command_name('<command-name>/cct-jev:jev</command-name>'), 'a command row of the cct-jev plugin skill'),
            ('cct-jev:jev', toolkit_name('cct-jev:jev', fixture_skills), 'the cct-jev plugin skill the files hold'),
            (None, toolkit_name('cct:jev', fixture_skills), 'the old cct: name of the moved jev skill'),
            (None, command_name('<command-name>/jev</command-name>'), 'a command row with no plugin')):
        if got != want:
            bad.append('/plugin skills: %s: want %r, got %r' % (what, want, got))
    if 'cct-helpers:commit' not in fixture_skills or 'commit' not in fixture_skills:
        bad.append('/plugin skills: toolkit_names lists %s' % fixture_skills)
    # the real repo: cct-jev's skill is counted as `cct-jev:jev`, and no bare `jev` is left in skills/
    real_skills = toolkit_names(os.path.dirname(HERE))[0]
    if 'cct-jev:jev' not in real_skills or 'jev' in real_skills:
        bad.append('/plugin skills: the repo itself lists %s' % real_skills)
    # B-7: a typed row ends the exemption of an unanswered question; only the row that directly answers it is exempt.
    def turn(kind, text, minute):
        return {'type': kind, 'timestamp': '2026-11-10T10:%02d:00Z' % minute, 'message': {'content': text}}

    def tool_row(minute):
        return {'type': 'assistant', 'timestamp': '2026-11-10T10:%02d:00Z' % minute,
                'message': {'content': [{'type': 'tool_use', 'id': 't%d' % minute, 'name': 'Bash', 'input': {}}]}}
    for rows, want, what in (
            ([turn('assistant', 'Shall I edit a.py?', 0), turn('user', 'yes', 1), tool_row(2), tool_row(3),
              turn('user', 'no, wrong file', 4)], ['no, wrong file'], 'a correction after an answered question'),
            ([turn('assistant', 'Shall I edit a.py?', 0), turn('user', 'no', 1)], [], 'the answer to a question'),
            ([turn('assistant', 'Shall I edit a.py?', 0),
              {'type': 'user', 'timestamp': '2026-11-10T10:01:00Z',
               'message': {'content': [{'type': 'tool_result', 'tool_use_id': 't0', 'content': 'done'}]}},
              turn('user', 'no', 2)], [], 'the answer after a tool-result-only user row'),
            ([turn('assistant', 'Shall I edit a.py?', 0), dict(turn('user', 'Caveat: local command output', 1), isMeta=True),
              turn('user', 'no', 2)], [], 'the answer after an isMeta row with text')):
        got = [text for _, text in scan(rows, '2026-11-01', '2026-11-30')['corrections']]
        if got != want:
            bad.append('/scan corrections (%s): want %s, got %s' % (what, want, got))
    # pins of today's behaviour, one input on each side of the boundary
    with tempfile.TemporaryDirectory() as tmp:
        os.makedirs(os.path.join(tmp, 'hooks'))
        with open(os.path.join(tmp, 'hooks', 'x.sh'), 'w', encoding='utf-8') as fh:
            fh.write('echo "BLOCKED: abcdefghijk"\necho "BLOCKED: abcdefghijkl"\n')
        prefixes = [p for p, _ in refusal_table(tmp, set())]
    if 'abcdefghijkl' not in prefixes or 'abcdefghijk' in prefixes:
        bad.append('/refusal_table MIN_PREFIX: want the 12-character prefix only, got %s' % prefixes)
    for text, want in (('BLOCKED: no way', 'no way'), ('echo "x" BLOCKED: no way', 'no way'), ('blocked no way', None)):
        hit = BLOCKED_TEXT_RE.search(text)
        if (hit.group(1) if hit else None) != want:
            bad.append('/BLOCKED_TEXT_RE(%r): want %r' % (text, want))
    for typed, want in (('<command-name>/cct:commit</command-name>', 'commit'),
                        ('<command-name>/cct:ghost</command-name>', None)):
        if toolkit_name(command_name(typed), fixture_skills) != want:
            bad.append('/command_name %s: want %r' % (typed, want))
    with open(os.path.join(FIXTURES, 'projects', '-home-u-git-alpha', 'main-3.jsonl'), encoding='utf-8') as fh:
        raw = fh.read()
    for needle in ('corp.example', 'secretproject', 'acme', 'internal'):  # control: the rows the two probes are about are in the input,
        if needle not in raw:                          # and expected.json's other-model tokens count them
            bad.append('CONTROL FAILED: the fixture has no model string with %r' % needle)
    with open(os.path.join(FIXTURES, 'projects', '-home-u-git-alpha', 'main-6.jsonl'), encoding='utf-8') as fh:
        raw = fh.read()
    for needle in ('ZZ-COMMIT-MARKER-5e1b', 'ZZ-PRBODY-MARKER-9a4e', 'ZZ-FOLLOWUP-MARKER-8d2c', 'ZZ-REFUSAL-MARKER-3b7a'):
        if needle not in raw:  # control: the backlog leak probes can only pass when the marker is in the input
            bad.append('CONTROL FAILED: the fixture has no backlog marker %r' % needle)
    corrections, notes = local.get('corrections', []), local.get('notes', {})
    texts = [c.get('text') for c in corrections]
    if sorted(texts) != sorted(["no, don't run the gate without asking ZZ-PRIVATE-MARKER-7f3a",
                                "that's not what I asked", "no, wrong file"]):
        bad.append('/local/corrections: got %s' % texts)
    if any(set(c) != {'project', 'ts', 'text'} or c['project'] != '-home-u-git-alpha' for c in corrections):
        bad.append('/local/corrections: wrong shape %s' % corrections)
    if {k: len(v) for k, v in notes.items()} != {'beta': 4, 'gamma': 2}:
        bad.append('/local/notes: got %s' % notes)
    if len(cut_text('x' * 400)) != 300:
        bad.append('/cut_text: not cut to 300 chars')
    for value in (float('nan'), float('inf'), float('-inf'), True, '7', None, 10 ** 400, -10 ** 400, 1e300):
        if num(value) != 0:
            bad.append('/num(%r): want 0, got %s' % (value, num(value)))
    if num(7) != 7 or num(7.9) != 7:
        bad.append('/num: a finite number must pass through')
    if sorted(local.get('hook_blocks', {}).items()) != [('<unattributed>', 1), ('backlog-item-check', 18),
                                                        ('deny-hang-shapes', 5), ('gate-before-merge', 4),
                                                        ('machine-load', 1), ('other', 1), ('seal-guard', 1)]:
        bad.append('/local/hook_blocks: got %s' % local.get('hook_blocks'))
    pre = 'PreToolUse:Bash hook error: '
    fixture_hooks = os.path.join(FIXTURES, 'toolkit')
    table = refusal_table(fixture_hooks, toolkit_hooks(fixture_hooks))
    # the fixture hooks hold: a text of a hook-name token (not in the table), one no-name text of
    # gate-before-merge, and one text found in two hooks; the dispatch texts are always there
    if sorted(table) != sorted([('No gate artifact found.', 'gate-before-merge'),
                                ('Shared state file unreadable here.', OTHER),
                                ('cct plugin files are missing', 'dispatch'),
                                ('bash not found on PATH', 'dispatch')]):
        bad.append('/refusal_table: got %s' % table)
    for text, want in (
            (pre + '[command hook 4]: BLOCKED: No gate artifact found. Run the gate.', 'gate-before-merge'),
            (pre + '[command hook 4]: BLOCKED: Shared state file unreadable here.', OTHER),
            (pre + '[command hook 4]: BLOCKED: cct plugin files are missing (the plugin was upgraded).', 'dispatch'),
            (pre + '[command hook 4]: BLOCKED: bash not found on PATH', 'dispatch'),
            (pre + '[command hook 4]: BLOCKED: gate-before-merge refuses: x', 'gate-before-merge'),
            (pre + '[command hook 4]: BLOCKED: Unknown refusal text', 'unknown'),
            (pre + '[f="${P}/hooks/deny-hang-shapes.sh"; bash "$f"]: BLOCKED: No gate artifact found.', 'deny-hang-shapes')):
        if block_hook(text, True, table) != want:
            bad.append('/block_hook table (%r): want %s, got %s' % (text[-50:], want, block_hook(text, True, table)))
    for text, is_error, want in (
            (pre + '[f="${X:-.}/hooks/deny-hang-shapes.sh"; [ -f "$f" ] && bash "$f"]: BLOCKED: use', True,
             'deny-hang-shapes'),
            (pre + '[command hook 3]: BLOCKED: gate-before-merge refuses', True, 'gate-before-merge'),
            (pre + '[command hook 3]: BLOCKED: Deny-Hang-Shapes: use', True, 'deny-hang-shapes'),
            (pre + '[command hook 3]: BLOCKED: seal-guard.sh: no', True, 'seal-guard'),
            (pre + '[command hook 4]: BLOCKED: No gate artifact found.', True, 'no'),
            (pre + '[inline]: refused', True, '<unattributed>'),
            ('PreToolUse:Bash hook error: System under resource pressure (red): mem_avail_mb 7144 <= 8192; holding red: 1/3', True,
             MACHINE_LOAD),
            (pre + '[command hook 2]: System under resource pressure (red): mem_avail_mb 7144', True, MACHINE_LOAD),
            (pre + '[command hook 2]: BLOCKED: System under resource pressure (red)', True, 'system'),
            ('PreToolUse:Bash hook error: BLOCKED: foo: System under resource pressure (red)', True, '<unattributed>'),
            (pre + '[f="${P}/hooks/seal-guard.sh"; bash "$f"]: System under resource pressure (red)', True, 'seal-guard'),
            ('PreToolUse:Bash hook error: System under resource pressure (red)', False, None),
            ('Error: System under resource pressure (red)', True, None),
            ('     1\tSystem under resource pressure (a file read)', None, None),
            (pre + '[f="${P}/hooks/run-hook.sh"; [ -r "$f" ] || exit 2; exec "$f" deny-hang-shapes]: BLOCKED: use', True,
             'deny-hang-shapes'),
            (pre + '[bash "${P}/hooks/run-hook.sh" Gate-Before-Merge.sh]: BLOCKED: gate-before-merge refuses', True,
             'gate-before-merge'),
            (pre + '[bash "${P}/hooks/run-hook.sh"]: BLOCKED: seal-guard: no', True, 'seal-guard'),
            (pre + '[f="${P}/hooks/dispatch.sh"; exec "$f" bash]: BLOCKED: gate-before-merge refuses', True,
             'gate-before-merge'),
            (pre + '[f="${P}/hooks/dispatch.sh"; exec "$f" bash]: refused', True, '<unattributed>'),
            (pre + '[command hook 3]: BLOCKED: gate-before-merge refuses', False, None),
            (pre + '[command hook 3]: BLOCKED: gate-before-merge refuses', None, None),
            ('Error: BLOCKED: gate-before-merge refuses', True, None),
            ('PreToolUse:Bash ' + 'x' * 200 + ' hook error: [c]: BLOCKED: gate-before-merge', True, None),
            ('PreToolUse:Bash [c]: BLOCKED: gate-before-merge', True, None)):
        if block_hook(text, is_error) != want:
            bad.append('/block_hook(%r, %s): want %s, got %s' % (text[:60], is_error, want, block_hook(text, is_error)))
    # the hook's own refusal texts the fixture rows do not hold, each as the hook prints it (the unmapped ones go to other/other)
    for text, want in (
            ("the checkout is on a detached HEAD and no head branch was given: run from the PR's own checkout.", 'other/wrong-checkout'),
            ("head 'x' is not a branch name (no revision expressions such as ~ or @{}): run from the PR's own checkout.",
             'other/wrong-checkout'),
            ("base 'x' is not a branch name (no revision expressions such as ~ or @{}): pass --base <branch>.", 'other/no-base'),
            ('cannot read the diff of HEAD against refs/remotes/origin/main: run from the PR\'s own checkout.', 'file/wrong-checkout'),
            ('cannot read the commits of refs/remotes/origin/main..HEAD: run from the PR\'s own checkout.', 'file/wrong-checkout'),
            ('this PR changes no document (README*, docs/)', 'other/no-docs'),
            ('this PR moves no backlog item. Also: this PR changes no document', 'file/no-item'),
            ('x has no `## Backlog` with the subsections ### Untriaged. Also: this PR changes no document', 'file/no-subsections'),
            ('cannot read the commits of x..HEAD. Also: this PR changes no document', 'file/wrong-checkout'),
            ('cannot list the changed files of HEAD against refs/remotes/origin/main.', 'other/wrong-checkout'),
            ('/x is not inside a git checkout: run from the PR\'s own checkout.', 'other/wrong-checkout'),
            ("the body of this gh pr create cannot be read from the command (--body, -b)", 'other/body-unreadable'),
            ("the body file '/x' holds a $, a backtick, a glob character or a leading ~, so this check cannot tell which file it is: use a plain path.",
             'other/body-unreadable'),
            ('the title holds a flag-shaped word (a word that starts with -): reword the title (write "to" instead of "->").',
             'other/title'),
            ('--base has no value: pass --base <branch>.', 'other/command-shape'),
            ('this command mentions gh pr together with create/new/merge; run gh pr create alone', 'other/command-shape'),
            ('a value flag (--base, --head) is given more than once, so this check cannot tell which value counts', 'other/command-shape'),
            ('the hook payload did not parse, or no JSON parser (node, python3 or jq) is on PATH', 'other/payload'),
            ("the tool input did not parse: cannot read the PR's head, base and body.", 'other/payload'),
            ('the payload carries a command this guard could not read, so it cannot rule out a gh pr create', 'other/payload'),
            ("tool 'x' is not one this guard knows (a Bash or PowerShell command)", 'other/payload'),
            ('hooks/lib/git-cmd.sh missing -- run /cct:sync-template step 6b', 'other/missing-lib'),
            ('this project has no usable origin address, so it cannot have merge consent', 'other/no-consent'),
            ('the user has not given merge consent for this project on this machine', 'other/no-consent'),
            ('an auto-merge lands whatever is pushed later, unseen', 'other/auto-merge'),
            ('a pull request is never merged with the gh command: use the GitHub MCP tool', 'other/command-shape'),
            ('pull request 7 targets release, not main: only the user merges into another branch.', 'other/ask-path'),
            ('no approving review for this change: fetch first, then have cct:code-reviewer review', 'other/no-review'),
            ('merge consent needs a `**Gate**` command in PROJECT_CONTEXT.md, on main and in this checkout', 'other/no-gate'),
            ('this pull request changes hooks/x.sh, which always goes to the user', 'other/ask-path'),
            ('everything else is fine; name the commit you merge, so that a later push', 'other/expected-head'),
            ('hooks/lib/git-cmd.sh is present but corrupt (gc_current_branch undefined) -- refusing', 'other/missing-lib'),
            ("the git gates cannot check $'...' or $\"...\" quoting -- use plain quotes, and printf for escapes.",
             'other/command-shape'),
            ("a script this command runs uses $'...' or $\"...\" quoting with a git or gh word -- the gates cannot check it",
             'other/command-shape'),
            ('a directory change in a command with gh pr merge cannot be checked -- use a single leading `cd <absolute dir> && ...`.',
             'other/command-shape'),
            ('a directory change in a command with commit cannot be checked -- use `git -C <dir> commit`, or a single leading `cd',
             'other/command-shape'),
            ('a text no table row holds', 'other/other'),
            ('', 'other/other')):
        if backlog_refusal(text) != want:
            bad.append('/backlog_refusal(%r): want %s, got %s' % (text[:50], want, backlog_refusal(text)))
    # merge() turns a reason outside BACKLOG_REASONS into `other`, a mode outside BACKLOG_MODES too
    unlisted = sorted({r for _, _, r in BACKLOG_REFUSALS} - set(BACKLOG_REASONS)
                      | {m for _, m, _ in BACKLOG_REFUSALS} - set(BACKLOG_MODES))
    if unlisted:
        bad.append('/BACKLOG_REFUSALS: not known to a merged report: %s' % ', '.join(unlisted))
    for text, want in (('BLOCKED: deny-hang-shapes: a heredoc written into a file can hang', 'heredoc'),
                       ("BLOCKED: deny-hang-shapes: don't poll: run the command", 'poll'),
                       ('BLOCKED: deny-hang-shapes: use absolute paths or git -C <dir>, instead of a leading cd before', 'cd'),
                       ('BLOCKED: deny-hang-shapes: use absolute paths', OTHER), ('', OTHER)):
        if hang_shape_refusal(text) != want:
            bad.append('/hang_shape_refusal(%r): want %s, got %s' % (text[:50], want, hang_shape_refusal(text)))
    # the REAL hooks of the checkout this script lives in: every refusal text they print holds a fixed substring of its table,
    # so a new refusal text cannot land in `other` unnoticed (the fixture toolkit's hooks are stubs)
    real_hooks = os.path.join(os.path.dirname(HERE), 'hooks')
    for name, call, table_needles in (('deny-hang-shapes.sh', DH_REFUSE_RE, [n for n, _ in HANG_REFUSALS]),
                                      ('backlog-item-check.sh', BIC_REFUSE_RE, [n for n, _, _ in BACKLOG_REFUSALS]),
                                      ('lib/git-cmd.sh', GC_GATE_REFUSE_RE, [n for n, _, _ in BACKLOG_REFUSALS]),
                                      ('lib/merge-consent.sh', MC_MSG_RE, [n for n, _, _ in BACKLOG_REFUSALS])):
        try:
            with open(os.path.join(real_hooks, name), encoding='utf-8') as fh:
                texts = [t for hit in call.finditer(fh.read()) for t in hit.groups() if t]
        except OSError as exc:
            bad.append('/real hook %s: %s' % (name, type(exc).__name__))
            continue
        if not texts:
            bad.append('/real hook %s: no refusal text found, the pattern is stale' % name)
        for t in texts:
            if not any(needle in t for needle in table_needles):
                bad.append('/real hook %s: a refusal text holds no fixed substring of the table: %r' % (name, t[:60]))
        # BIC_REFUSE_RE skips `bic_refuse "$X"`: only variables whose assignments it reads may be passed that way
        if name == 'backlog-item-check.sh':
            with open(os.path.join(real_hooks, name), encoding='utf-8') as fh:
                skipped = set(BIC_REFUSE_VAR_RE.findall(fh.read()))
            if not skipped <= {'BIC_MSG', 'BIC_FIX', 'MC_MSG'}:
                bad.append('/real hook %s: bic_refuse is given a variable the self-test does not read: %s'
                           % (name, sorted(skipped - {'BIC_MSG', 'BIC_FIX', 'MC_MSG'})))
    for command, want in (('git commit -m "feat: x" -m "Item: none\nCo-Authored-By: A <a@b>"', True),
                          ('git commit -m "feat: x" -m "Item: none"', True),
                          ('git commit -m "$(cat <<\'EOF\'\nfeat: x\n\nItem: none\nCo-Authored-By: A <a@b>\nEOF\n)"', True),
                          ('git commit -m "feat: x" -m "Item: nonexistent"', False),
                          ('git commit -m "feat: Item: none is only mentioned"', False)):
        if item_none('Bash', {'command': command}) != want:
            bad.append('/item_none(%r): want %s' % (command, want))
    for text, want in (('Follow-ups:\n- a', True), ('x\r\nFollow-ups:\r\n- a\r\n', True), ('Follow-ups:\n\n- a', False),
                       ('Follow-ups:\nnone', False), (' Follow-ups:\n- a', False), ('Follow-ups:', False),
                       ('Follow-ups:\nFollow-ups:\n- a', True), ('', False)):
        if has_followups(text) != want:
            bad.append('/has_followups(%r): want %s' % (text, want))
    known = {'.claude/rules/project.md'}
    for line, ok in (('{"date": "2026-11-15", "kind": "helped", "surface": "x-hook", "count": 2}', True),
                     ('{"date": "2026-11-15", "kind": "helped", "surface": "x-hook"}', True),
                     ('{"date": "2026-11-15", "kind": "helped", "surface": ".claude/rules/project.md"}', True),
                     ('{"date": "2026-11-15", "kind": "helped", "surface": "rules/private.md", "count": 1}', False),
                     ('{"date": "2026-11-15", "kind": "helped", "surface": ".hidden", "count": 1}', False),
                     ('{"kind": "helped", "surface": "x-hook", "count": 1}', False),
                     ('{"date": "2026-13-45", "kind": "helped", "surface": "x-hook", "count": 1}', False),
                     ('{"date": "2026-1-5", "kind": "helped", "surface": "x-hook", "count": 1}', False),
                     ('{"date": 20261115, "kind": "helped", "surface": "x-hook", "count": 1}', False),
                     ('{"date": "2026-11-15", "kind": "helped", "surface": "x", "count": true}', False),
                     ('{"date": "2026-11-15", "kind": "helped", "surface": "x", "count": -1}', False),
                     ('{"date": "2026-11-15", "kind": "surprise", "surface": "x", "count": 1}', False),
                     ('[1, 2]', False), ('not json', False)):
        if (parse_note(line, known) is not None) != ok:
            bad.append('/parse_note(%s): want %s' % (line, 'accepted' if ok else 'rejected'))
    for model, want in (('claude-sonnet-5-5', 'claude-sonnet-5-5'),
                        ('us.anthropic.claude-opus-5-5-v1:0', 'claude-opus-5-5'),
                        ('claude-opus-4-1@20250805', 'claude-opus-4-1'),
                        ('claude-3-5-sonnet-20241022-v2:0', 'claude-3-5-sonnet-20241022'),
                        ('arn:aws:bedrock:us-east-1:123456789012:application-inference-profile/abc', 'other-model'),
                        ('anthropic.claude-haiku-5-5-v2:1', 'claude-haiku-5-5'),
                        ('claude-fable-5', 'claude-fable-5'),
                        ('claude-gateway.corp.example.com', 'other-model'),
                        ('claude-acme-secretproject', 'other-model'),
                        ('claude-opus-5.5', 'other-model'),
                        ('claude-sonnet-acme-project', 'other-model'),
                        ('claude-opus-5-5-internal', 'other-model'),
                        ('claude-opus-5-5[1m]', 'claude-opus-5-5'),
                        ('claude-3-5-sonnet-20241022', 'claude-3-5-sonnet-20241022'),
                        ('claude-sonnet-4-5-20250929', 'claude-sonnet-4-5-20250929'),
                        ('claude-instant-1', 'claude-instant-1'),
                        ('claude-3-5-haiku-internal', 'other-model'),
                        ('claude-3-5-fable', 'other-model'),
                        ('claude-3-5', 'other-model'),
                        ('claude-opus-123456789012', 'other-model'),
                        ('claude-3-5-sonnet-123456789', 'other-model'),
                        ('claude-opus-12345678', 'claude-opus-12345678'),
                        ('claude-', 'other-model'),
                        ('gpt-x', 'other-model')):
        if norm_model(model) != want:
            bad.append('/norm_model(%r): want %s, got %s' % (model, want, norm_model(model)))
    # Control: a deliberately wrong expected share must be reported, or the comparison is vacuous.
    wrong = json.loads(json.dumps(expected))
    wrong['token_share']['sub_share'] = round(wrong['token_share']['sub_share'] - 0.05, 4)
    if not compare(shared, wrong):
        bad.append('CONTROL FAILED: a wrong expected sub_share compared equal')
    if inputs != 'clone roots: 1, notes files: 2, Jev event files: 4':
        bad.append('/inputs_line: got %r' % inputs)
    if empty != 'clone roots: 1, notes files: 0, Jev event files: 0':  # the silent-zero case reads as zeros
        bad.append('/inputs_line: a root with no clones: got %r' % empty)
    bad += machine_checks()
    bad += merge_checks()
    for line in bad:
        print('SELF-TEST FAIL ' + line)
    if bad:
        return 1
    print('SELF-TEST PASS: sub_share %s, %d spawn types; control fires' % (shared['token_share']['sub_share'],
                                                                         len(shared['spawns'])))
    return 0


def write_json(path, obj):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(json.dumps(obj, indent=2, sort_keys=True) + '\n')


def main(argv):
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(newline='\n')
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--since', help='YYYY-MM-DD, inclusive; default 30 days ago')
    ap.add_argument('--until', help='YYYY-MM-DD, inclusive; default no upper bound')
    ap.add_argument('--root', help='transcript directory; default $CLAUDE_CONFIG_DIR/projects, else ~/.claude/projects')
    ap.add_argument('--clone-root', action='append', help='directory of repository clones; repeatable; '
                    'default the parent directory of the toolkit checkout; if this checkout is a git worktree, '
                    'pass the directory that holds your clones')
    ap.add_argument('--toolkit', default=os.path.dirname(HERE), help='toolkit checkout; default this script\'s repository')
    ap.add_argument('--machine', help='label for this machine; default <os>-<6 random hex>, made once and kept '
                    'in ~/.cache/cct-self-review/machine-id')
    ap.add_argument('--out', help='shared JSON; default ~/.cache/cct-self-review/<machine>-<today>.json')
    ap.add_argument('--merge', metavar='DIR', help='merge the shared JSONs in DIR (not *.local.json) into one '
                    'table on stdout; needs no transcripts')
    ap.add_argument('--self-test', action='store_true')
    a = ap.parse_args(argv)
    if a.self_test:
        return self_test()
    if a.merge is not None:
        merge_dir = os.path.expanduser(a.merge)
        if not os.path.isdir(merge_dir):
            print('self-review-count: no directory at %s' % merge_dir, file=sys.stderr)
            return 2
        sys.stdout.write(merge(inbox_paths(merge_dir)))
        return 0
    since = a.since or (date.today() - timedelta(days=30)).isoformat()
    for flag, value in (('--since', since), ('--until', a.until)):
        if value is not None and not DATE_RE.match(value):
            ap.error('%s wants YYYY-MM-DD' % flag)
    config = os.environ.get('CLAUDE_CONFIG_DIR')
    root = os.path.expanduser(a.root) if a.root else os.path.join(
        config or os.path.join(os.path.expanduser('~'), '.claude'), 'projects')
    toolkit = os.path.abspath(a.toolkit)
    clone_roots = [os.path.expanduser(r) for r in a.clone_root] if a.clone_root else [os.path.dirname(toolkit)]
    exchange = os.path.join(os.path.expanduser('~'), '.cache', 'cct-self-review')
    machine = a.machine or default_machine(platform.system(), os.path.join(exchange, 'machine-id'))
    out = os.path.expanduser(a.out) if a.out else os.path.join(exchange, '%s-%s.json' % (machine, date.today().isoformat()))
    if not os.path.isdir(root):
        print('self-review-count: no transcript directory at %s' % root, file=sys.stderr)
        return 2
    shared, local = count(root, clone_roots, toolkit, since, a.until, machine)
    local_out = (out[:-len('.json')] if out.endswith('.json') else out) + '.local.json'
    write_json(out, shared)
    write_json(local_out, local)
    print('wrote %s and %s' % (out, local_out))
    print(inputs_line(clone_roots))
    print('Next: in a Claude session on this machine, ask it to group the "corrections" in %s into '
          'generic agent-behaviour kinds, no project, repo, path or person names, no quoted words, and add '
          '"correction_kinds": [{"kind": ..., "count": ...}] to %s; then copy %s into ~/.cache/cct-self-review/ '
          'on the machine that runs /self-review.' % (local_out, out, out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
