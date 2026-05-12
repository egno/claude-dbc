#!/bin/bash
# DbC Skill Verification Script
set -e

SKILLS_DIR="${1:-$HOME/.claude/skills}"
AGENTS_DIR="${2:-$HOME/.claude/agents}"

DBC_DIR="$SKILLS_DIR/dbc"

echo "Verifying DbC installation..."
echo "Skills: $DBC_DIR"
echo "Agents: $AGENTS_DIR"
echo ""

# Check skill directory
if [ ! -d "$DBC_DIR" ]; then
  echo "❌ FAIL: Skill directory not found: $DBC_DIR"
  exit 1
fi
echo "✓ Skill directory exists"

# Check skill.md
if [ ! -f "$DBC_DIR/SKILL.md" ]; then
  echo "❌ FAIL: SKILL.md not found"
  exit 1
fi
echo "✓ SKILL.md exists"

# Check design and review files
if [ ! -f "$DBC_DIR/design.md" ] || [ ! -f "$DBC_DIR/review.md" ]; then
  echo "❌ FAIL: design.md or review.md missing"
  exit 1
fi
echo "✓ Design and review files exist"

# Check agents
AGENT_COUNT=$(ls "$AGENTS_DIR"/dbc-*.md 2>/dev/null | wc -l)
if [ "$AGENT_COUNT" -lt 5 ]; then
  echo "❌ FAIL: Expected at least 5 agent files, found $AGENT_COUNT"
  exit 1
fi
echo "✓ $AGENT_COUNT agent files found"

# Check review criteria
if [ ! -f "$AGENTS_DIR/dbc-review-criteria.md" ]; then
  echo "❌ FAIL: dbc-review-criteria.md missing"
  exit 1
fi
echo "✓ Review criteria exists"

echo ""
echo "All checks passed! DbC skill is properly installed."
