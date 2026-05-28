# DbC Review Mode

Review contracts by spawning `dbc-reviewer` agent. See `.claude/agents/dbc-reviewer.md` for full specification.

## Input

Parse `TARGET` (file path, directory, or empty for uncommitted stubs).

## Workflow

1. **Find stubs:** Scan for functions whose body is an un-implemented placeholder (idiomatic to the host language)
2. **Load context:** Trace callers/callees, load type definitions, find similar patterns
3. **Review:** Check against `.claude/agents/dbc-review-criteria.md` (30+ rules across 7 categories)
4. **Report:** Issues table, per-contract scorecards, verdict

## Verdict

- **FAIL:** CRITICAL issues exist → require fixes
- **PASS WITH WARNINGS:** No CRITICAL, WARNINGs present → ask user
- **PASS:** No CRITICAL or WARNING → ready for implementation

## Report Format

```markdown
## Contract Review Results

**Files reviewed:** N | **Contracts reviewed:** M | **Issues found:** X

### Issues

| # | Sev | Contract | File:Line | Rule | Problem | Fix |
|---|-----|----------|-----------|------|---------|-----|

## Verdict

PASS / PASS WITH WARNINGS / FAIL
```
