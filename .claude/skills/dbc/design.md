# DbC Design Mode

Design contracts by spawning the `dbc-cycle` agent, which owns option
parsing and orchestrates the design → review → test-write loop by delegating
to `dbc-designer`, `dbc-reviewer`, and `dbc-test-writer`. See
`.claude/agents/dbc-cycle.md` for the orchestrator spec and
`.claude/agents/dbc-designer.md` for the design phase itself.

## Input

Forward all flags to `dbc-cycle` (`--no-tdd`, `--max-iterations N`, `--integration`, `--integration-only`) along with `FEATURE_DESCRIPTION`. `dbc-cycle` owns option parsing.

## Workflow

1. **Context:** Read specs, scan for existing types, target modules, similar patterns
2. **Design:** Level-by-level from public API (Level 0) to leaf functions
3. **Stubs:** Write typed stubs with Pre/Post/Raises in the contract docstring
4. **Type-check:** Run the project's type-checker on modified files
5. **Summary:** Contracts, types, files modified
6. **TDD:** If `--no-tdd` not set, spawn `dbc-test-writer`

## Contract Docstring

Each stub carries a contract docstring with three sections:

- **`Pre:` lines** — preconditions on inputs (must hold at entry; one assertion per line)
- **`Post:` lines** — postconditions on the return value (must hold at exit; reference the return value as `result`)
- **`Raises:` block** — exception types and the condition that triggers each

Use whatever stub-body placeholder is idiomatic in the host language (an
empty body, an "unimplemented" marker, etc.) — the reviewer detects stubs
by un-implemented bodies, not by a specific token.

## Key Rules

- Reuse existing types (grep first)
- Concrete types, no unconstrained "any/object"
- Optionals are explicit and cannot be supplied positionally by mistake
- Verifiable pre/post-conditions
- Follow project conventions

## Next Steps

After design contracts are complete:
- Implement bottom-up (leaves first)
- Run `/dbc review` to validate
- Generate TDD tests with `/dbc design` (default) or skip with `--no-tdd`
