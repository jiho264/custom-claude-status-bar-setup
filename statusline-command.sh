#!/bin/bash
export STATUSLINE_INPUT="$(cat)"

python3 <<'PY'
import json, os, datetime, subprocess

d = json.loads(os.environ['STATUSLINE_INPUT'])

ctx = d.get('context_window') or {}
pct = int(ctx.get('used_percentage') or 0)
# same token sum as used_percentage: input + cache write + cache read
usage = ctx.get('current_usage') or {}
used = sum(usage.get(k) or 0 for k in ('input_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens'))
size = ctx.get('context_window_size') or 0
def tokens(n):
    return f'{n / 1e6:g}M' if n >= 1e6 else f'{n / 1000:3.0f}k'
# context_window_size is the model's maximum, but used_percentage counts against the auto-compact window,
# which the JSON does not give: recover it as used / percentage, and remember it per model for when the
# percentage is too small (a whole number) to divide by accurately.
def window(used, pct, size):
    model_id = ''.join(c for c in (d.get('model') or {}).get('id', '') if c.isalnum() or c == '-')
    path = os.path.expanduser(f'~/.cache/claude-statusline/window-{model_id}')
    try:
        with open(path) as f:
            saved = int(f.read())
    except (OSError, ValueError):
        saved = None
    # at 100 % the usage may be past the window, so it cannot be divided back out
    if not (25 <= pct < 100 and used):
        return min(saved, size) if saved else size
    w = min(round(used * 100 / pct / 50000) * 50000, size)
    if w != saved:   # this runs every second: write only on change
        try:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, 'w') as f:
                f.write(str(w))
        except OSError:
            pass
    return w
if size:
    size = window(used, pct, size)
tok_str = f' {tokens(used)}/{tokens(size)}' if size else ''
cost = (d.get('cost') or {}).get('total_cost_usd') or 0
rl = d.get('rate_limits', {}) or {}
r5_obj = rl.get('five_hour') or {}
r7_obj = rl.get('seven_day') or {}
r5 = int(r5_obj.get('used_percentage') or 0)
r7 = int(r7_obj.get('used_percentage') or 0)

def remaining_str(ts):
    if not ts:
        return ''
    remaining = max(0, int(ts - datetime.datetime.now().timestamp()))
    h, m = divmod(remaining // 60, 60)
    if h >= 24:
        d, h = divmod(h, 24)
        return f'(↺{d}d{h:02d}h)'
    return f'(↺{h}h{m:02d}m)'

reset5_str = remaining_str(r5_obj.get('resets_at'))
reset7_str = remaining_str(r7_obj.get('resets_at'))

def clr(p):
    return '\033[31m' if p >= 90 else '\033[33m' if p >= 70 else '\033[32m'

R = '\033[0m'
GRAY = '\033[90m'
GREEN = '\033[32m'
RED = '\033[31m'
model = (d.get('model') or {}).get('display_name', '?')
effort = (d.get('effort') or {}).get('level', '?')
exp = (d.get('prompt_cache') or {}).get('expires_at')
if exp:
    left = max(0, int(exp - datetime.datetime.now().timestamp()))
    cache_str = f'{left//60:02d}m{left%60:02d}s'
else:
    cache_str = '--m--s'
# git: powerlevel10k notation (ascii style) and colors; zero counts are hidden
# branch <behind >ahead *stashes ~conflicted +staged !unstaged ?untracked (+added -deleted)
cwd = (d.get('workspace') or {}).get('current_dir') or d.get('cwd') or os.getcwd()
def git(*args):
    try:
        return subprocess.run(['git', '--no-optional-locks', '-C', cwd, *args],
                              capture_output=True, text=True, timeout=5).stdout
    except Exception:
        return ''
def git_segment():
    status = git('status', '--porcelain', '--branch').splitlines()
    if not status:
        return ''   # not a git repository
    clean, modified, untracked_c, conflicted_c = (f'\033[38;5;{n}m' for n in (76, 178, 39, 196))
    head = status[0][3:]
    branch = head.split('...')[0].replace('No commits yet on ', '')
    if branch == 'HEAD (no branch)':
        branch = '@' + git('rev-parse', '--short=8', 'HEAD').strip()
    parts = [f'{clean}{branch}{R}']

    def count(key):
        return head.split(key)[1].split(',')[0].split(']')[0] if key in head else ''
    behind, ahead = count('behind '), count('ahead ')
    sync = (f'<{behind}' if behind else '') + (f'>{ahead}' if ahead else '')
    if sync:
        parts.append(f'{clean}{sync}{R}')

    staged = unstaged = untracked = conflicted = 0
    for line in status[1:]:
        xy = line[:2]
        if xy == '??':
            untracked += 1
        elif 'U' in xy or xy in ('AA', 'DD'):
            conflicted += 1
        else:
            staged += xy[0] != ' '
            unstaged += xy[1] != ' '
    stashes = len(git('stash', 'list').splitlines())
    for n, mark, color in ((stashes, '*', clean), (conflicted, '~', conflicted_c),
                           (staged, '+', modified), (unstaged, '!', modified),
                           (untracked, '?', untracked_c)):
        if n:
            parts.append(f'{color}{mark}{n}{R}')

    add = dele = 0
    changed = staged or unstaged or conflicted   # a clean tree needs no diff
    for line in (git('diff', 'HEAD', '--numstat').splitlines() if changed else []):
        f = line.split('\t')
        if len(f) < 3: continue
        if f[0].isdigit(): add += int(f[0])
        if f[1].isdigit(): dele += int(f[1])   # binary files show '-'
    if add or dele:
        parts.append(f'({GREEN}+{add}{R} {RED}-{dele}{R})')
    return ' | ' + ' '.join(parts)
git_str = git_segment()

print(f"{model.lower().replace(' ', '-')}-{effort} | ctx: {clr(pct)}{pct}%{R}{tok_str} ({cache_str}){git_str} | 5h: {clr(r5)}{r5}%{R} {GRAY}{reset5_str}{R} | 7d: {clr(r7)}{r7}%{R} {GRAY}{reset7_str}{R} | ${cost:.1f}")
PY
