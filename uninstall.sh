#!/usr/bin/env bash
# Uninstaller — removes the statusLine key from settings.json and deletes
# the copied script. Restores settings.json.bak if present.

set -euo pipefail

CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
DEST_SCRIPT="$CLAUDE_HOME/claude-statusline.sh"
SETTINGS="$CLAUDE_HOME/settings.json"

command -v jq >/dev/null 2>&1 || { echo "jq is required" >&2; exit 1; }

if [ -f "$SETTINGS" ]; then
  cp "$SETTINGS" "${SETTINGS}.bak"
  tmp=$(mktemp)
  jq 'del(.statusLine)' "$SETTINGS" > "$tmp"
  mv "$tmp" "$SETTINGS"
  echo "✓ removed statusLine from $SETTINGS (backup at ${SETTINGS}.bak)"
fi

if [ -f "$DEST_SCRIPT" ]; then
  rm "$DEST_SCRIPT"
  echo "✓ removed $DEST_SCRIPT"
fi

echo "  restart Claude Code to drop the status line."
