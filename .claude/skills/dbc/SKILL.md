---
name: dbc
description: "Design by Contract (DbC) toolkit: design function contracts level-by-level or review existing contracts. Use when user mentions 'design contracts', 'DbC', 'design by contract', 'function signatures', 'define interfaces', 'review contracts', 'review DbC', 'check contracts', or 'contract review'."
argument-hint: <design|review|implement> [options] [<feature-or-path>]
---

# /dbc

Design by Contract (DbC) toolkit. Three modes:

- **`design`** — Design function contracts level-by-level before implementation
- **`review`** — Critically review existing contract stubs against DbC best practices
- **`implement`** — Implement verified contract stubs using generated tests

The toolkit is language- and framework-agnostic: it describes the DbC method
itself, not any particular type system, test runner, or stack. Each agent uses
the host project's existing conventions for stubs, types, tests, and
type-checking.

## Usage

```
/dbc design <feature description or ticket ID>
/dbc design --no-tdd <feature>             # design without TDD test generation
/dbc design --max-iterations 5 <feature>   # limit design→review cycles (default: 10)
/dbc design --integration <feature>        # generate both unit and integration tests
/dbc design --integration-only <feature>   # generate only integration tests
/dbc review                                # review all uncommitted stubs
/dbc review <file>                         # review specific file
/dbc review <dir>                          # review directory
/dbc implement                             # implement contract stubs for current task
```

## User Input

```text
$ARGUMENTS
```

Parse the first word of `$ARGUMENTS`:
- If it starts with `design` → spawn the `dbc-cycle` agent with the remaining arguments (handles `--max-iterations`, `--no-tdd`, `--integration[-only]`, and full design→review loop)
- If it starts with `review` → spawn the `dbc-reviewer` agent, **forwarding the remaining arguments** so `/dbc review <target>` reviews that target rather than falling back to scanning uncommitted stubs
- If it starts with `implement` → spawn the `dbc-implementer` agent with the remaining arguments
- If neither → ask the user which mode they want

## Shared Guidelines

### DO
- Reuse existing project types — grep for them first
- Follow the project's naming conventions and code style (see your project guidance docs, e.g. `CLAUDE.md`)
- Place optional parameters so they cannot be supplied positionally by mistake
- Keep pre/post-conditions **verifiable** — they should be expressible as assertions
- Compare against existing codebase patterns — what works here, not textbook ideals
- Consider the project's domain — domain-specific calculations need stricter contracts
- Flag missing edge cases specific to the domain (boundary values, edge cases)
- Be concrete in recommendations — show the exact fix, not just "improve this"

### DON'T
- Don't write implementation code — only stubs (design mode)
- Don't rewrite contracts yourself — only flag issues and recommend fixes (review mode)
- Don't create types that duplicate existing ones
- Don't use unconstrained "any/object" return types — be specific
- Don't skip levels — even if you can see the full tree, present it level by level
- Don't modify existing function bodies
- Don't create new files when an existing module is the right home for the function
- Don't apply rules dogmatically — skip rules that don't apply to the specific context
- Don't flag style preferences as CRITICAL — reserve CRITICAL for correctness issues
