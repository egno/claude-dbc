# DbC Design Mode

Design contracts by spawning `dbc-designer` agent. See `.claude/agents/dbc-designer.md` for full specification.

## Input

Parse `--no-pause`, `--no-tdd`, `FEATURE_DESCRIPTION`.

## Workflow

1. **Context:** Read specs, scan for existing types, target modules, similar patterns
2. **Design:** Level-by-level from public API (Level 0) to leaf functions
3. **Stubs:** Write typed Python files with `...` bodies, including Pre/Post/Raises
4. **Type-check:** Run mypy on modified files
5. **Summary:** Contracts, types, files modified
6. **TDD:** If `--no-tdd` not set, spawn `dbc-test-writer`

## Stub Format

```python
def function_name(p1: Type1, p2: Type2, *, opt: Type3 = None) -> ReturnType:
    """Description.
    
    Pre: p1 is not None
    Post: result.status in (SUCCESS, PARTIAL)
    
    Raises:
        ValueError: If p2.value < 0.
    """
    ...
```

## Key Rules

- Reuse existing types (grep first)
- Concrete types (no `Any`)
- Keyword-only optionals (`*` separator)
- Verifiable pre/post-conditions
- Follow project conventions

## Next Steps

After design contracts are complete:
- Implement bottom-up (leaves first)
- Run `/dbc review` to validate
- Generate TDD tests with `/dbc design --with-tdd` (default)
