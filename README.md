# claude-dbc

Design by Contract (DbC) skill for [Claude Code](https://claude.ai/code). Contract-first development with automated design, review, and TDD test generation.

## What It Does

Instead of writing implementation code and tests ad hoc, this skill enforces a **contract-first** workflow:

1. **Design** — define typed function stubs with explicit pre/post-conditions before any implementation
2. **Review** — automatically audit contracts against 30+ criteria (types, preconditions, postconditions, exception contracts, architecture, completeness)
3. **Test** — generate failing pytest skeletons derived directly from contracts
4. **Implement** — write code bottom-up until all contract tests go green

## Why This Matters for AI Development

AI agents operate without persistent context: sessions start fresh, parallel agents share no memory, and context windows are finite. Contracts address this directly:

- **Cross-session continuity** — typed stubs in files survive session boundaries; session 2 reads the same contracts session 1 designed
- **Parallel agent coordination** — Agent A's postconditions are Agent B's preconditions; each works against an explicit spec
- **Compressed context** — a stub encodes in ~10 lines what would take 200 lines of implementation to infer
- **Circular test prevention** — tests derive from contracts (independent source), not from implementation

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

## Contract Format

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
    ...
```

## How Design Mode Works

1. **Context gathering** — reads `.specify/` specs, `.claude/domain/` docs, scans for existing types and patterns
2. **Level-by-level design** — starts at Level 0 (entry point), drills into Level 1 (internal helpers), etc., stopping when functions become trivial
3. **Writes stubs** — typed Python stubs with `...` bodies into actual project files
4. **Automated review loop** — designer and reviewer iterate until contracts pass (up to `--max-iterations`)
5. **TDD test generation** — generates `test_*_contracts.py` files with failing tests derived from `Pre:`/`Post:`/`Raises:` lines

## How Review Mode Works

1. **Finds stubs** — scans for `...` or `raise NotImplementedError` bodies (or uncommitted changes if no target)
2. **Loads context** — traces callers/callees, loads referenced types, finds analogous implementations
3. **Audits against 30+ criteria** — 7 categories: Signature Correctness, Precondition Quality, Postcondition Quality, Exception Contracts, Architectural Soundness, Completeness, Project-Specific Rules
4. **Reports** — per-contract scorecards, issues table, overall verdict (PASS / PASS WITH WARNINGS / FAIL), suggested next steps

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

## Customisation

**Domain docs** — place domain-specific rules in `.claude/domain/` (e.g., `.claude/domain/rules.md`). The cycle agent reads these during context gathering and passes relevant rules to the designer.

**Project-specific review rules** — extend section 2.7 in `.claude/agents/dbc-review-criteria.md` with rules specific to your codebase.

## Agent Architecture

```
/dbc design
    └── dbc-cycle (orchestrator)
            ├── dbc-designer  (writes stubs)
            ├── dbc-reviewer  (audits contracts)
            └── dbc-test-writer  (generates tests)
```

The cycle agent gathers context once and passes it to all sub-agents, avoiding redundant codebase exploration. Each sub-agent operates in a fresh context window with only the contracts and context it needs.
