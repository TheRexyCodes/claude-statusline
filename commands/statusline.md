---
description: Install or refresh the claude-statusline status line in this Claude Code session.
---

Run the bundled installer that copies the status line script into `~/.claude/` and patches `~/.claude/settings.json`. The installer is idempotent — running it again refreshes the script copy.

Run this command in Bash:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/install.sh"
```

Then tell the user: the status line will appear after they restart Claude Code (Cmd+Q + relaunch, or `claude /reload` from the prompt).

To uninstall:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/uninstall.sh"
```
