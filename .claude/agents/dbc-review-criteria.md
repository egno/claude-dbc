# DbC Review Criteria

Shared checklist used by `dbc-reviewer`. This is the single source of truth — do not duplicate these criteria elsewhere.

Rules describe contract concepts; apply each one using the host language's
idioms. Severity reflects the contract risk, not syntax preference.

## 2.1 Signature Correctness

| # | Check | Severity |
|---|-------|----------|
| S1 | **No unconstrained "any" types** — every parameter and return type must be concrete | CRITICAL |
| S2 | **No bare/unparameterized collection types** — containers must specify element types | CRITICAL |
| S3 | **Optional/nullable is explicit** — nullable params declare it in the type, not implicitly via a default of "no value" | CRITICAL |
| S4 | **Keyword-only for optionals** — optional params are positionally non-callable | WARNING |
| S5 | **Return type encodes the returned data** — function doesn't declare a void/null-only return type (e.g. `void`/`None`/`unit`) when it should produce a value | CRITICAL |
| S6 | **Consistent naming** — follows project conventions (verb-first for actions; casing matches the language's convention) | WARNING |
| S7 | **No god-functions** — function takes more than 5 positional params → suggest splitting or a parameter object | WARNING |
| S8 | **Immutable inputs preferred** — avoid mutable default arguments where the language allows them | CRITICAL |

## 2.2 Precondition Quality

| # | Check | Severity |
|---|-------|----------|
| P1 | **Preconditions exist** — every non-trivial function has at least one `Pre:` | WARNING |
| P2 | **Preconditions are verifiable** — can be expressed as a runtime assertion | CRITICAL |
| P3 | **Preconditions are on inputs only** — must not reference global/external state | WARNING |
| P4 | **No redundant preconditions** — don't restate what the type system already guarantees | SUGGESTION |
| P5 | **Boundary conditions** — numeric params have range constraints where applicable | WARNING |
| P6 | **Not too strict** — preconditions don't over-constrain, rejecting valid use cases | WARNING |

## 2.3 Postcondition Quality

| # | Check | Severity |
|---|-------|----------|
| Q1 | **Postconditions exist** — every function returning data has at least one `Post:` | WARNING |
| Q2 | **Postconditions are verifiable** — can be checked against the return value | CRITICAL |
| Q3 | **Postconditions reference `result`** — use `result` to refer to the return value | SUGGESTION |
| Q4 | **Postconditions are meaningful** — not tautological | SUGGESTION |
| Q5 | **Error postconditions** — if function can partially succeed, document what state looks like | WARNING |
| Q6 | **Relationship to preconditions** — postconditions should be achievable given preconditions | CRITICAL |

## 2.4 Exception Contracts

| # | Check | Severity |
|---|-------|----------|
| E1 | **Raises section exists** — if function can fail, document exceptions | WARNING |
| E2 | **Specific exception types** — no bare top-level exception types without reason | WARNING |
| E3 | **Exception conditions documented** — each `Raises:` entry says when it occurs | CRITICAL |
| E4 | **Consistent with preconditions** — if a precondition is violated, what exception is raised? | WARNING |

## 2.5 Architectural Soundness

| # | Check | Severity |
|---|-------|----------|
| A1 | **Single Responsibility** — each function does one thing | WARNING |
| A2 | **Appropriate abstraction level** — Level 0 functions don't do low-level work, leaf functions don't orchestrate | CRITICAL |
| A3 | **No circular dependencies** — contract A depends on B which depends on A | CRITICAL |
| A4 | **Liskov Substitution** — if overriding a base method, contract is compatible (preconditions same or weaker, postconditions same or stronger) | CRITICAL |
| A5 | **Separation of queries and commands** — functions either return data or mutate state, not both (where practical) | SUGGESTION |
| A6 | **Dependency direction** — higher-level modules depend on abstractions, not concrete lower-level details | WARNING |

## 2.6 Completeness

| # | Check | Severity |
|---|-------|----------|
| C1 | **No orphan contracts** — every function is either called by another contract or is a documented entry point | WARNING |
| C2 | **No missing contracts** — if a contract references a function that doesn't have a stub yet, flag it | CRITICAL |
| C3 | **Return types are defined** — all custom types used in signatures have definitions | CRITICAL |
| C4 | **Edge cases considered** — empty collections, nullable references, zero quantities | WARNING |

## 2.7 Project-Specific Rules

| # | Check | Severity |
|---|-------|----------|
| X1 | **Reuses existing types** — doesn't duplicate types that already exist in the codebase | CRITICAL |
| X2 | **Follows project patterns** — matches how similar functions are structured in the codebase | WARNING |
| X3 | **Correct module placement** — function is in the right module per project architecture | WARNING |
