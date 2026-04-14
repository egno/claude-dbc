---
name: dbc
description: "Design by Contract (DbC) toolkit: design function contracts level-by-level or review existing contracts. Use when user mentions 'design contracts', 'DbC', 'design by contract', 'function signatures', 'define interfaces', 'review contracts', 'review DbC', 'check contracts', or 'contract review'."
argument-hint: <design|review> [options] [<feature-or-path>]
---

# /dbc

Design by Contract (DbC) toolkit. Two modes:

- **`design`** — Design function contracts level-by-level before implementation
- **`review`** — Critically review existing contract stubs against DbC best practices

## Usage

```
/dbc design <feature description or issue ID>
/dbc design --no-tdd <feature>             # design without TDD test generation
/dbc design --max-iterations 5 <feature>   # limit design→review cycles (default: 10)
/dbc review                                # review all uncommitted stubs
/dbc review src/mymodule/service.py        # review specific file
/dbc review src/payments/                  # review directory
```

## User Input

```text
$ARGUMENTS
```

Parse the first word of `$ARGUMENTS`:
- If it starts with `design` → remove the mode word from arguments, then spawn the `dbc-cycle` agent with the remaining arguments (it handles `--max-iterations`, `--no-tdd`, and the full design→review loop)
- If it starts with `review` → read and execute `.claude/skills/dbc/review.md`
- If neither → ask the user which mode they want

## Shared Guidelines

### DO
- Reuse existing project types (models, enums, dataclasses) — grep for them first
- Follow the project's naming conventions and code style
- Use keyword-only arguments (`*`) for optional parameters
- Keep pre/post-conditions **verifiable** — they should be expressible as assertions
- Use `Protocol` for duck-typed interfaces when appropriate
- Compare against existing codebase patterns — what works here, not textbook ideals
- Consider your project's domain — invariant-critical calculations need stricter contracts
- Flag missing edge cases specific to your domain
- Be concrete in recommendations — show the exact fix, not just "improve this"

### DON'T
- Don't write implementation code — only stubs with `...` (design mode)
- Don't rewrite contracts yourself — only flag issues and recommend fixes (review mode)
- Don't create types that duplicate existing ones
- Don't use `Any` as a return type — be specific
- Don't skip levels — even if you can see the full tree, present it level by level
- Don't modify existing function bodies
- Don't create new files when an existing module is the right home for the function
- Don't apply rules dogmatically — skip rules that don't apply to the specific context
- Don't flag style preferences as CRITICAL — reserve CRITICAL for correctness issues
