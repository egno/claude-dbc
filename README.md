# claude-dbc

Design by Contract (DbC) skill for [Claude Code](https://claude.ai/code). Contract-first development with automated design, review, and TDD test generation.

---

## Motivation

The standard development pattern looks like this:

1. Developer reads the ticket
2. Developer writes implementation code
3. Developer writes tests *for the implementation*
4. Reviewer reads the finished code and tries to catch issues

This flow has well-known failure modes:

- **Implicit assumptions stay implicit.** The developer knows `amount` must be positive, but nothing enforces or documents this. The reviewer has to guess what invariants the code relies on.
- **Tests follow implementation, not specification.** Tests end up verifying "what the code does" rather than "what the code must guarantee." A conceptual error in the implementation gets encoded in the tests too — and both pass.
- **Interface mismatches surface late.** Function A assumes its caller validates input; function B assumes the callee does it. This gap only shows up at runtime, sometimes only in production under specific data conditions.
- **Code review lacks a reference point.** Without explicit contracts, the reviewer has no specification to check against — only local code smells, not design-level gaps.

**Design by Contract** flips the order: you write the *specification* first, then the tests, then the implementation. The specification is expressed directly in code as typed function stubs with pre-conditions, post-conditions, and exception contracts.

---

## What Is Design by Contract?

A **contract** is a formal agreement between a function and its callers, expressed in the function's docstring before any implementation is written:

```python
def validate_order(
    order: Order,
    account: Account,
    *,
    strict: bool = False,
) -> ValidationResult:
    """Validate an order against account limits and business rules.

    Pre: order.status == OrderStatus.PENDING
    Pre: account.is_active
    Pre: order.total >= Decimal("0")
    Post: result.is_valid or len(result.errors) > 0
    Post: result.account_id == account.id

    Raises:
        AccountSuspendedError: If account is suspended.
        OrderExpiredError: If order has passed its expiry time.
    """
    ...  # implementation comes later
```

| Part | Meaning | Responsibility |
|------|---------|----------------|
| `Pre:` | What must be true *before* calling | The **caller** |
| `Post:` | What is guaranteed *after* returning | The **function** |
| `Raises:` | What exceptions can occur and when | The **function** |

Contracts are designed **top-down**: start from the public entry point (Level 0), define its contract, then identify the internal functions it calls (Level 1), define their contracts, and so on — until you reach functions trivial enough to implement directly.

---

## The DbC Flow

```
┌─────────────────────────────────────────────────────────────────┐
│  /dbc design <feature>                                          │
└───────────────────────────┬─────────────────────────────────────┘
                            │
                    ① Context gathering
                    Read specs (.specify/), domain docs (.claude/domain/),
                    scan codebase for existing types and patterns
                            │
                    ② Level-by-level contract design
                    Level 0: entry point (service, task handler, endpoint)
                    Level 1: internal helpers it calls
                    Level N: sub-functions, stopping at trivial leaves
                    → typed stubs with Pre/Post/Raises written to files
                            │
                    ③ Automated review loop
                    ┌───────┴──────────┐
                    │  dbc-reviewer    │ checks 30+ criteria
                    │  FAIL?           ├──→ dbc-designer fixes → re-review
                    │  PASS+WARNINGS?  ├──→ ask user: fix or accept
                    │  PASS            │
                    └───────┬──────────┘
                            │
                    ④ TDD test generation
                    Pre: → pytest.raises(...)
                    Post: → assert result...
                    Raises: → pytest.raises(ExceptionType)
                    → test_*_contracts.py  (all FAIL against stubs)
                            │
                    ⑤ Implement bottom-up
                    Start with leaf functions (Level N), work up to Level 0
                    After each function: run its contract tests → GREEN
                            │
                    ⑥ Done
                    All contract tests green = implementation satisfies design
```

### When to use DbC

DbC pays off when the cost of a design mistake is high relative to the cost of up-front specification:

| Scenario | Why DbC helps |
|----------|---------------|
| New feature with 5+ interacting functions | Cross-contract consistency is caught during review, not integration testing |
| Calculations with precise invariants | Edge cases (zero, negative, boundary) must be stated explicitly before implementation |
| Task chains and multi-step workflows | Each step's postconditions are the next step's preconditions — contracts make this explicit |
| Refactoring existing logic | Contracts become the specification the refactored code must satisfy |
| Multi-developer features | Contracts define interfaces so each developer implements against a spec, not against assumptions |

### When NOT to use DbC

- Single function or trivial change — just write the code
- Bug fix with clear root cause — write a regression test and fix
- Configuration changes, one-off scripts — no function interfaces to specify
- Pure CRUD with no business logic — the framework already defines the contract

---

## Why This Matters for AI Development

Without contracts, AI tends to write code and tests together from the same mental model — tests verify "what the code does" rather than "what it must guarantee." A conceptual error in the implementation propagates silently into the tests, and everything is green.

**Stable specifications that survive context loss.** Contracts are written to files before any implementation exists. When a session ends, context compacts, or a new agent is spawned, the stubs are still there. Session 2 doesn't recover session 1's decisions from history — it reads the files.

**Genuine RED → GREEN.** Tests generated from contracts run against stubs that return `...`, so every test is RED by construction. Implementation proceeds bottom-up; each function turns its contract tests GREEN. The test writer and the implementer work from the same spec but independently — circular testing is structurally impossible.

**Smaller agent context.** The `dbc-reviewer` only needs stubs + caller graph. The `dbc-test-writer` only needs stubs + fixtures. The implementer only needs stubs + failing tests. None of them need the full conversation history or the whole codebase. A feature design is typically 300–500 lines of stubs; the equivalent implementation is 2,000–5,000 lines.

**A human review gate before any code is written.** A design error caught at stub stage costs nothing to fix. Caught after implementation it means a rewrite. Contracts make design review a natural, cheap checkpoint that the standard AI workflow skips entirely.

**Traceable failures.** Every generated test carries the exact contract line as its docstring (`"""Post: result.account_id == account.id"""`). When a test fails, the violated guarantee is immediately visible — no implementation reading required.

---

## Installation

Copy the `.claude/` directory into your project root:

```
your-project/
├── .claude/
│   ├── skills/
│   │   └── dbc/
│   │       ├── SKILL.md
│   │       ├── design.md
│   │       └── review.md
│   └── agents/
│       ├── dbc-cycle.md
│       ├── dbc-designer.md
│       ├── dbc-reviewer.md
│       ├── dbc-test-writer.md
│       └── dbc-review-criteria.md
```

Requires Claude Code with skills and agents support.

---

## Usage

```bash
# Design contracts for a feature (automated design→review→fix loop)
/dbc design implement order validation service

# Design with a Jira/issue ticket ID
/dbc design BP-1234

# Design without TDD test generation
/dbc design --no-tdd implement order validation service

# Limit design→review cycles (default: 10)
/dbc design --max-iterations 5 implement order validation service

# Review all uncommitted stubs
/dbc review

# Review a specific file or directory
/dbc review src/orders/services.py
/dbc review src/payments/
```

---

## How Design Mode Works

1. **Context gathering** — reads `.specify/` specs, `.claude/domain/` docs, scans for existing types and patterns
2. **Level-by-level design** — starts at Level 0 (entry point), drills into Level 1 (internal helpers), etc., stopping when functions become trivial (< 8 lines)
3. **Writes stubs** — typed Python stubs with `...` bodies into actual project files
4. **Automated review loop** — designer and reviewer iterate until contracts pass (up to `--max-iterations`)
5. **TDD test generation** — generates `test_*_contracts.py` files with failing tests derived from `Pre:`/`Post:`/`Raises:` lines

## How Review Mode Works

1. **Finds stubs** — scans for `...` or `raise NotImplementedError` bodies (or uncommitted changes if no target specified)
2. **Loads context** — traces callers/callees, loads referenced types, finds analogous implementations
3. **Audits against 30+ criteria** — 7 categories: Signature Correctness, Precondition Quality, Postcondition Quality, Exception Contracts, Architectural Soundness, Completeness, Project-Specific Rules
4. **Reports** — per-contract scorecards, issues table, overall verdict (PASS / PASS WITH WARNINGS / FAIL), suggested next steps

---

## Review Criteria Overview

| Category | Rules | Key checks |
|----------|-------|------------|
| Signature | S1–S8 | No `Any`, parameterized collections, explicit Optional, keyword-only optionals |
| Preconditions | P1–P6 | Exist, verifiable, on inputs only, boundary constraints |
| Postconditions | Q1–Q6 | Exist, verifiable, meaningful, achievable given preconditions |
| Exceptions | E1–E4 | Documented, specific types, conditions stated |
| Architecture | A1–A6 | Single responsibility, abstraction level, no circular deps, LSP |
| Completeness | C1–C4 | No orphans, no missing contracts, types defined, edge cases |
| Project-specific | X1–X3 | Reuse existing types, follow project patterns, correct module |

See `.claude/agents/dbc-review-criteria.md` for the full checklist.

---

## Customisation

**Domain docs** — place domain-specific rules in `.claude/domain/` (e.g., `.claude/domain/rules.md`). The cycle agent reads these during context gathering and passes relevant rules to the designer.

**Project-specific review rules** — extend section 2.7 in `.claude/agents/dbc-review-criteria.md` with rules specific to your codebase.

---

## Agent Architecture

```
/dbc design
    └── dbc-cycle (orchestrator)
            ├── dbc-designer  (writes stubs)
            ├── dbc-reviewer  (audits contracts)
            └── dbc-test-writer  (generates tests)
```

The cycle agent gathers context once and passes it to all sub-agents, avoiding redundant codebase exploration. Each sub-agent operates in a fresh context window with only the contracts and context it needs — the contracts file is the shared memory that makes handoffs reliable.
