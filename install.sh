#!/bin/bash
# DbC Skill Installation Script
set -e

# Default paths
DEFAULT_SKILLS_DIR="$HOME/.claude/skills"
DEFAULT_AGENTS_DIR="$HOME/.claude/agents"

# Parse arguments
SKILLS_DIR="${1:-$DEFAULT_SKILLS_DIR}"
AGENTS_DIR="${2:-$DEFAULT_AGENTS_DIR}"

echo "Installing DbC skill..."
echo "Skills destination: $SKILLS_DIR"
echo "Agents destination: $AGENTS_DIR"

# Check if source files exist
if [ ! -d ".claude/skills/dbc" ]; then
  echo "Error: .claude/skills/dbc not found. Run from repo root."
  exit 1
fi

# Create directories
mkdir -p "$SKILLS_DIR"
mkdir -p "$AGENTS_DIR"

# Copy skill files
cp -r .claude/skills/dbc "$SKILLS_DIR/"

# Copy agent files
for agent in .claude/agents/dbc-*.md; do
  if [ -f "$agent" ]; then
    cp "$agent" "$AGENTS_DIR/"
  fi
done

echo ""
echo "Installation complete!"
echo "- Skill directory: $SKILLS_DIR/dbc"
echo "- Agent files: $(ls "$AGENTS_DIR"/dbc-*.md 2>/dev/null | wc -l) files"
echo ""
echo "Next steps:"
echo "1. Run ./verify.sh \"$SKILLS_DIR\" \"$AGENTS_DIR\" to verify installation"
echo "2. Start using '/dbc design' or '/dbc review' in Claude Code"
