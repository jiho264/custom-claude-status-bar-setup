# custom-claude-status-bar-setup

Claude Code status line (`statusline-command.sh`, bash + an inline python3 block) and its installer. **Public** repo (github.com/jiho264/custom-claude-status-bar-setup): no private data, server names or tokens; push after every commit.

- Live copy: `~/.claude/statusline-command.sh`, wired by the `statusLine` entry in `~/.claude/settings.json` (refresh 1 s). `install.sh` copies the script, sets the entry and backs up `settings.json` first.
- Change + test: edit `statusline-command.sh`, pipe a sample status JSON into it, run `./install.sh`, commit, push. Claude Code picks the new script up on the next refresh.
- Also writes the rate limits to `~/.cache/claude-usage-bar/rate_limits.json`, which the ClaudeUsageBar menu bar app reads; keep that file format stable.
- Also deployed on `ada` (clone `~/custom-claude-status-bar-setup`): after a push run `git pull` and `bash install.sh` there.
- Hub note: with `claude-usage-bar` this makes up the Mac usage widget; the usage bar shows data only while a Claude Code session is running with this status line.
