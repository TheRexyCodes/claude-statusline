# claude-statusline

A two-column [Claude Code](https://docs.claude.com/en/docs/claude-code) status line.

```
mingos on   main[*3+1]              ctx:42% (84k/200k)  5h:31% (2h 15m)  7d:18% (4d 6h)
└────────── left ──────────┘        └───────────────────── right ─────────────────────┘
```

- **Left** — current directory + git branch with a glyph; `*N` modified files, `+N` untracked.
- **Right** — context window % (green / yellow / red at 50% / 80%), then your Claude.ai 5-hour and 7-day rate-limit budgets with time-to-reset (only shown if the session payload exposes them).

Dependencies: `bash`, `jq`, `git`, `awk`, `date`. macOS ships everything except `jq` (`brew install jq`).

---

## Install

### Option A — installer script (recommended)

```sh
git clone https://github.com/TheRexyCodes/claude-statusline.git
cd claude-statusline
./install.sh
```

This:
1. Copies `bin/statusline.sh` → `~/.claude/claude-statusline.sh`.
2. Patches `~/.claude/settings.json` with the `statusLine` block (backs up the old file to `settings.json.bak`).

Restart Claude Code and the new status line appears.

To remove it: `./uninstall.sh`.

### Option B — as a Claude Code plugin

The repo is also a valid Claude Code plugin. Install it from a marketplace or directly:

```
/plugin install https://github.com/TheRexyCodes/claude-statusline
```

Then, in any Claude Code session, run:

```
/statusline
```

That invokes the bundled command which runs `install.sh` against your `~/.claude/`. Restart Claude Code after.

**Why the plugin still needs the installer:** Claude Code's plugin runtime only honors a small subset of `settings.json` keys from bundled plugins (`agent`, `subagentStatusLine`). The main `statusLine` key still has to live in the user's own `~/.claude/settings.json`, which is what the installer writes. If/when Anthropic adds `statusLine` to the supported-from-plugin keys, this repo becomes a one-line install.

### Option C — copy the script manually

```sh
mkdir -p ~/.claude
curl -fsSL https://raw.githubusercontent.com/TheRexyCodes/claude-statusline/main/bin/statusline.sh \
  -o ~/.claude/claude-statusline.sh
chmod +x ~/.claude/claude-statusline.sh
```

Then add this to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/claude-statusline.sh"
  }
}
```

---

## Customizing

- **Colors / thresholds** live at the top of each `if` block in `bin/statusline.sh` — search for `\033`.
- **Right-side modules** (context %, 5h, 7d) are independent — comment any block out to hide it.
- **Dirty-file markers** (`*N` / `+N`) come from the `git status --porcelain` block.

After editing the local copy, rerun `./install.sh` to push it to `~/.claude/`.

---

## Repo layout

```
claude-statusline/
├── .claude-plugin/
│   └── plugin.json          # Claude Code plugin manifest
├── bin/
│   └── statusline.sh        # the actual status line script (reads stdin)
├── commands/
│   └── statusline.md        # /statusline slash command (runs install.sh)
├── install.sh               # copies script + patches ~/.claude/settings.json
├── uninstall.sh             # removes statusLine + script
└── README.md
```

---

## License

MIT.
