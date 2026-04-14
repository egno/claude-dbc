# DbC Review Mode

## Phase 1: Collect Contracts to Review

Parse remaining arguments as `TARGET` (file path, directory, or empty).

### 1.1 Find Stub Functions

If `TARGET` is empty, detect files by running a Git command that includes both modified and untracked files, such as `git ls-files -m -o --exclude-standard`, to find relevant Python files containing stub functions (`...` body).

Scan the target files for functions whose body is `...` (Ellipsis) or `raise NotImplementedError`. These are the contracts to review.

For each stub, extract:
- Function name and location (file:line)
- Full signature (parameters + types + return type)
- Docstring (pre-conditions, post-conditions, raises)
- The class it belongs to (if a method)

### 1.2 Load Context

Use the built-in tools to gather the following context (you may run these searches in parallel using the Agent/Task mechanism):

1. **Callers & callees** — For each contract, use `Grep`/`Glob` plus `Read` to find what calls it (or will call it) and what it is expected to call. Trace the dependency graph.
2. **Existing types** — Use `Glob` and `Read` to load the definitions of all types referenced in signatures (models, enums, dataclasses, TypedDict, Protocol).
3. **Similar code** — Use `Grep`/`Glob` and `Read` to find analogous functions already implemented in the codebase for pattern comparison (similar names, signatures, or docstrings).

---

## Phase 2: Review Against DbC Criteria

**Read the full review checklist from `.claude/agents/dbc-review-criteria.md`** — that file is the single source of truth for all review rules (sections 2.1–2.7: Signature Correctness, Precondition Quality, Postcondition Quality, Exception Contracts, Architectural Soundness, Completeness, Project-Specific Rules).

Review every contract against all checks in that file. For each issue found, record:
- **Severity:** `CRITICAL` / `WARNING` / `SUGGESTION`
- **Contract:** function name and file:line
- **Criterion:** which rule is violated (e.g., S1, P2, Q6)
- **Problem:** what's wrong
- **Fix:** concrete recommendation

---

## Phase 3: Report

### 3.1 Issue Summary

Output a summary table sorted by severity:

```markdown
## Contract Review Results

**Files reviewed:** N | **Contracts reviewed:** M | **Issues found:** X

### Issues

| # | Sev | Contract | File:Line | Rule | Problem | Recommended Fix |
|---|-----|----------|-----------|------|---------|-----------------|
| 1 | CRITICAL | func_a | src/x.py:42 | S1 | Return type is `Any` | Use `OvercommitResult` |
| 2 | WARNING | func_b | src/y.py:18 | P1 | No preconditions | Add `Pre: account.is_active` |
| 3 | SUGGESTION | func_c | src/z.py:55 | Q4 | Tautological postcondition | Remove or strengthen |
```

### 3.2 Per-Contract Scorecard

For each reviewed contract, output a pass/fail scorecard:

```markdown
### `calculate_total` (src/orders/services.py:42)

| Category | Status | Notes |
|----------|--------|-------|
| Signature | PASS | |
| Preconditions | WARN | Missing boundary check on quantity |
| Postconditions | PASS | |
| Exceptions | FAIL | No Raises section |
| Architecture | PASS | |
| Completeness | WARN | Calls `_get_price` which has no contract |
```

### 3.3 Overall Verdict

```markdown
## Verdict

**PASS** / **PASS WITH WARNINGS** / **FAIL**

- CRITICAL issues: N (must fix before implementation)
- WARNING issues: N (should fix)
- SUGGESTIONS: N (nice to have)
```

- **FAIL**: Any CRITICAL issues exist
- **PASS WITH WARNINGS**: No CRITICAL, but WARNING issues exist
- **PASS**: No CRITICAL or WARNING issues

### 3.4 Suggested Next Steps

Based on the verdict:
- **FAIL** → List the critical fixes needed, suggest re-running `/dbc design` for affected contracts
- **PASS WITH WARNINGS** → List warnings, ask if user wants to fix them before implementation
- **PASS** → Contracts are ready for implementation
