# custom-claude-status-bar-setup

A custom status line for Claude Code.

Example output:

```
haiku-low | ctx: 12% 120k/1M (04m59s) | main >1 +1 !2 ?3 (+281 -266) | 5h: 75% (↺2h10m) | 7d: 95% (↺3d04h) | $1.2
```

- `ctx`: context window usage, as a percentage and as used / total tokens (`k`, or `M` from one million).
  The total is the auto-compact window, not the model maximum: the status JSON only gives the maximum, so it is recovered as used / percentage (from 25 %, remembered per model in `~/.cache/claude-statusline/`; before that the maximum is shown).
- `(00m00s)`: time left until the prompt cache expires.
- `main ...`: git status of the current directory in [powerlevel10k](https://github.com/romkatv/powerlevel10k) notation (ascii style). Zero counts are hidden.

  | Symbol | Meaning |
  |---|---|
  | `main`, `@1a2b3c4d` | branch, or commit when HEAD is detached |
  | `<N` `>N` | commits behind / ahead of the upstream |
  | `*N` | stashes |
  | `~N` | conflicted files |
  | `+N` | staged files |
  | `!N` | unstaged files |
  | `?N` | untracked entries (a new directory counts once) |
  | `(+A -D)` | added / deleted lines relative to **HEAD** (untracked files excluded) |
- `5h`, `7d`: usage-limit percentages and reset times. The percentage is green below 70%, orange at 70% and above, and red at 90% and above.

## Requirements

- Claude Code
- `python3`
- `git`
- bash

## Install

### Let Claude Code install it

Paste this into Claude Code:

```text
Clone git@github.com:jiho264/custom-claude-status-bar-setup.git into ~/custom-claude-status-bar-setup, run its install.sh, then check that the statusLine entry in ~/.claude/settings.json is set correctly. Tell me when Claude Code needs a restart.
```

### Manual install

```bash
git clone git@github.com:jiho264/custom-claude-status-bar-setup.git
cd custom-claude-status-bar-setup
bash install.sh
```

What `install.sh` does:

1. Copies `statusline-command.sh` to `~/.claude/statusline-command.sh`.
2. Sets the `statusLine` entry in `~/.claude/settings.json`. Other settings are left untouched. The previous file is backed up as `settings.json.bak.<timestamp>`.

Restart Claude Code after installing to apply the change.

## Notes

- The git segment runs `git --no-optional-locks`, so refreshing every second does not take the index lock.
- Outside a git repository, the git segment is hidden.
- The script runs git in `workspace.current_dir` from the JSON on stdin, falling back to `cwd`.

## License

MIT, see [LICENSE](LICENSE).
