#!/usr/bin/env bash
# Installer for the claude-statusline status line script.
#
# What it does:
#   1. Copies bin/statusline.sh → ~/.claude/claude-statusline.sh (or $CLAUDE_HOME)
#   2. Patches ~/.claude/settings.json with the statusLine command (via jq).
#      Backs up the previous settings.json to settings.json.bak before editing.
#
# Idempotent — running it twice is a no-op besides refreshing the script copy.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
DEST_SCRIPT="$CLAUDE_HOME/claude-statusline.sh"
SETTINGS="$CLAUDE_HOME/settings.json"

require() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "error: $1 is required but not installed." >&2
    case "$1" in
      jq) echo "  install: brew install jq   |   apt install jq" >&2 ;;
    esac
    exit 1
  fi
}
require jq
require git

mkdir -p "$CLAUDE_HOME"

echo "→ copying statusline script to $DEST_SCRIPT"
cp "$SCRIPT_DIR/bin/statusline.sh" "$DEST_SCRIPT"
chmod +x "$DEST_SCRIPT"

# Build the command — uses absolute $HOME so Claude Code doesn't need ~ expansion.
CMD="bash $DEST_SCRIPT"

if [ ! -f "$SETTINGS" ]; then
  echo "→ creating $SETTINGS"
  printf '{\n  "statusLine": {\n    "type": "command",\n    "command": "%s"\n  }\n}\n' "$CMD" > "$SETTINGS"
  echo "✓ installed. restart Claude Code to see the new status line."
  exit 0
fi

# Back up + patch existing settings.json.
cp "$SETTINGS" "${SETTINGS}.bak"
tmp=$(mktemp)
jq --arg cmd "$CMD" '.statusLine = {type: "command", command: $cmd}' "$SETTINGS" > "$tmp"
mv "$tmp" "$SETTINGS"

echo "✓ patched $SETTINGS (backup at ${SETTINGS}.bak)"
echo "  restart Claude Code to see the new status line."
