#!/usr/bin/env bash
# notes2tickets installer for macOS / Linux / WSL / Git Bash
set -euo pipefail

SKILL_NAME="notes2tickets"
TARGET_ROOT="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
TARGET="$TARGET_ROOT/$SKILL_NAME"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "→ Installing $SKILL_NAME to $TARGET"

if [ -d "$TARGET" ]; then
    echo "  ⚠️  $TARGET already exists. Backing up to ${TARGET}.bak.$(date +%s)"
    mv "$TARGET" "${TARGET}.bak.$(date +%s)"
fi

mkdir -p "$TARGET"

for item in SKILL.md README.md LICENSE \
            parsers classifiers backends templates workflows config examples; do
    if [ -e "$SCRIPT_DIR/$item" ]; then
        cp -R "$SCRIPT_DIR/$item" "$TARGET/"
    fi
done

echo "✅ Installed."
echo ""
echo "Try it in Claude Code:"
echo "  > extract action items from this meeting note [paste]"
echo ""
echo "To uninstall:  rm -rf \"$TARGET\""
