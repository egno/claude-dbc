# DbC Skill Installation

Design by Contract (DbC) toolkit for Claude Code — design function contracts level-by-level or review existing contracts.

## Quick Install

```bash
./install.sh
```

This installs to `$HOME/.claude/skills/dbc` and `$HOME/.claude/agents/`.

## Custom Install Paths

```bash
./install.sh /custom/path/skills /custom/path/agents
./verify.sh /custom/path/skills /custom/path/agents
```

## Manual Install

```bash
# Copy skill files
cp -r .claude/skills/dbc ~/.claude/skills/

# Copy agent files
cp .claude/agents/dbc-*.md ~/.claude/agents/
```

## Verify Installation

```bash
./verify.sh
```

Or check manually:
```bash
ls ~/.claude/skills/dbc/
ls ~/.claude/agents/dbc-*.md
```

## Project-Specific Configuration

For project-level customization:

1. Copy the skill to your project:
```bash
cp -r .claude/skills/dbc .claude/skills/
cp .claude/agents/dbc-*.md .claude/agents/
```

2. Edit `.claude/agents/dbc-review-criteria.md` to add project-specific rules

3. Configure your project guidance docs for DbC patterns (for example, `CLAUDE.md` if your project uses it)

## Using the Skill

Once installed:

```bash
# Design contracts for a feature
/dbc design <feature description>

# Review existing contracts
/dbc review

# Design without TDD test generation
/dbc design --no-tdd <feature>
```

## Uninstall

```bash
rm -rf ~/.claude/skills/dbc
rm ~/.claude/agents/dbc-*.md
```

## Troubleshooting

**Skill not found:** Check that files are in `$HOME/.claude/skills/dbc/` and include `SKILL.md`

**Agents not spawning:** Verify `dbc-*.md` files are in `$HOME/.claude/agents/`

**Permissions:** Run `chmod +x install.sh verify.sh` if needed

## Links

- [DbC Documentation](README.md)
