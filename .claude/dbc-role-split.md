# Design by Contract — Role Splitting Proposal

## Current State

Existing agents:
- **dbc-designer** — Designs contracts level-by-level, writes typed stubs
- **dbc-reviewer** — Reviews contracts against criteria, creates issues tables
- **dbc-test-writer** — Generates TDD test skeletons from contracts
- **dbc-cycle** — Orchestrates the design→review→fix loop

**Missing:** Dedicated implementation agent, strict interface contracts, formal state management.

## Proposed Architecture

```
ORCHESTRATOR (dbc-cycle)
    │
    ├─→ DESIGNER (dbc-designer)
    │       │   contracts → CONTRACTS_MANIFEST.md
       │
    ├─→ REVIEWER (dbc-reviewer)
    │       │   contracts → REVIEW_REPORT.md
       │       └─→ CRITICAL_ISSUES.json
       │
    ├─→ TEST_WRITER (dbc-test-writer)
    │       │   contracts → TEST_MANIFEST.md
       │       └─→ test files → src/*/tests/test_*_contracts.py
       │
    └─→ IMPLEMENTER (dbc-implementer) [NEW]
            │   contracts → IMPLEMENTATION_REPORT.md
            └─→ source files → src/**/*.py
```

## 1. New Agent: dbc-implementer

### Role

Implements function bodies for contracts that have passed review and have TDD tests.

### Strict Constraints

- **NEVER modifies contracts** — only implements bodies within existing stubs
- **NEVER changes signatures** — add/delete parameters only via reviewer-approved redesign
- **NEVER writes tests** — tests already exist from test writer
- **Implementation MUST satisfy all contract tests** — green tests = correct implementation

### Input Format

```
IMPLEMENTATION_TASK.json
{
  "feature": "string",
  "contracts_manifest": {
    "version": "1",
    "contracts": [
      {
        "function": "string",
        "file_path": "string (absolute)",
        "line": 42,
        "level": 0,
        "status": "pending|in_progress|complete",
        "depends_on": ["function_name", ...],
        "test_file": "string (absolute)"
      }
    ]
  },
  "implementation_order": ["function_name", ...],
  "context_block": "string (markdown)"
}
```

### Modes

| Mode | Description | When Used |
|------|-------------|----------|
| PLAN | Analyze contracts, build dependency graph, propose implementation order | Start of implementation phase |
| EXECUTE | Implement functions one-by-one, run tests after each | After plan approved |
| VERIFY | Run full test suite, report failures | After all implementations complete |

### Phase 1: Plan (MODE: PLAN)

**Analyze contracts**
- Read all stub files listed in CONTRACTS_MANIFEST
- Build call graph: which functions call which
- Identify leaf functions (no dependencies)
- Propose topological order: leaves first, then callers

**Generate IMPLEMENTATION_PLAN.md**

```markdown
## Implementation Plan — <FEATURE_NAME>

**Contracts to implement:** N | **Leaf functions:** L | **Orchestrators:** O

### Dependency Graph

```
leaf_func_1 (0 deps)
leaf_func_2 (0 deps)
    └─> mid_func_1 (2 deps)
            └─> top_func_1 (1 dep)
```

### Implementation Order

| Step | Function | File:Line | Tests | Dependencies | Priority |
|------|----------|-----------|-------|--------------|----------|
| 1 | leaf_func_1 | src/x.py:42 | 3 tests | None | HIGH |
| 2 | leaf_func_2 | src/y.py:18 | 2 tests | None | HIGH |
| 3 | mid_func_1 | src/z.py:55 | 4 tests | leaf_func_1, leaf_func_2 | MED |
| 4 | top_func_1 | src/w.py:12 | 5 tests | mid_func_1 | LOW |

### Complex Contracts

| Function | Complexity | Reason |
|----------|------------|--------|
| mid_func_1 | HIGH | Calls 2 deps, handles 3 exception cases |

### Risk Assessment

- **High complexity:** 1 function
- **External dependencies:** 0
- **Database access required:** 2 functions
```

### Phase 2: Execute (MODE: EXECUTE)

**For each function in implementation order**

1. **Read the stub** — extract signature, pre/postconditions, raises
2. **Read the contract tests** — understand expected behavior
3. **Implement the body** — strictly following contracts
4. **Run the tests** — `pytest src/*/tests/test_module_contracts.py::test_function_name -v`
5. **Fix until green** — iterate until all tests pass
6. **Update MANIFEST status** — mark as `complete`

**Implementation Pattern**

```python
# Preserving the entire stub docstring
# Only replacing the `...` body

def function_name(
    param1: Type1,
    param2: Type2,
    *,
    optional_param: Type3 = default,
) -> ReturnType:
    """Short description of what this function does.

    Pre: param1 is not None
    Pre: param2.value > 0
    Post: result.status in (Status.SUCCESS, Status.PARTIAL)
    Post: len(result.items) <= param2.limit

    Raises:
        ValueError: If param2.value is negative.
        NotFoundError: If param1 does not exist in the database.
    """
    # Implementation starts here
    # Precondition checks (assert or raise)
    if param2.value <= 0:
        raise ValueError("param2.value must be positive")
    
    # Body logic
    result = ...
    
    # Postcondition assertions (optional, for dev-time safety)
    assert result.status in (Status.SUCCESS, Status.PARTIAL)
    assert len(result.items) <= param2.limit
    
    return result
```

### Phase 3: Verify (MODE: VERIFY)

Run full contract test suite:

```bash
pytest src/*/tests/test_*_contracts.py -v
```

Generate IMPLEMENTATION_REPORT.md:

```markdown
## Implementation Report — <FEATURE_NAME>

**Contracts implemented:** N | **Tests passing:** N | **Tests failing:** 0

### Per-Contract Status

| Function | Status | Tests | Time |
|----------|--------|-------|------|
| leaf_func_1 | COMPLETE | 3/3 pass | 0.2s |
| leaf_func_2 | COMPLETE | 2/2 pass | 0.1s |

### Failures (if any)

| Function | Test | Error | Fix |
|----------|------|-------|-----|

### Contract Violations

None — all postconditions satisfied.

### Next Steps

- Run full test suite: `pytest`
- Update documentation
- Deploy
```

### Rules

- **DO:** Implement exactly what tests expect
- **DO:** Keep docstrings unchanged — contracts are immutable
- **DO:** Add precondition checks at function start
- **DO:** Add postcondition assertions (for dev safety)
- **DON'T:** Change function signatures — go through redesign cycle
- **DON'T:** Modify tests — tests are the specification
- **DON'T:** Skip tests — tests must pass before marking complete
- **DON'T:** Add features not in contracts — violates single responsibility

---

## 2. Strict Interface Contracts

### Agent Communication Protocol

All agents communicate via **structured JSON files**, not free-form text.

### 2.1 Designer → Orchestrator

**Output:** `CONTRACTS_MANIFEST.json`

```json
{
  "version": "1",
  "feature": "string",
  "designer_agent": "dbc-designer",
  "timestamp": "ISO8601",
  "contracts": [
    {
      "function": "string",
      "file_path": "string",
      "line": 42,
      "level": 0,
      "signature": {
        "parameters": [
          {"name": "param1", "type": "Type1", "optional": false},
          {"name": "param2", "type": "Type2 | None", "optional": true}
        ],
        "return_type": "ReturnType"
      },
      "preconditions": [
        {"condition": "param1 is not None", "verifiable": true}
      ],
      "postconditions": [
        {"condition": "result.status in (SUCCESS, PARTIAL)", "verifiable": true}
      ],
      "raises": [
        {"type": "ValueError", "condition": "param2.value is negative"}
      ],
      "calls": ["function_name", ...],
      "called_by": ["function_name", ...]
    }
  ],
  "new_types": [
    {"name": "ReturnType", "definition": "...", "file_path": "..."}
  ]
}
```

### 2.2 Reviewer → Orchestrator

**Output:** `REVIEW_REPORT.json`

```json
{
  "version": "1",
  "feature": "string",
  "contracts_manifest_version": "1",
  "reviewer_agent": "dbc-reviewer",
  "timestamp": "ISO8601",
  "verdict": "PASS|PASS_WITH_WARNINGS|FAIL",
  "summary": {
    "files_reviewed": 1,
    "contracts_reviewed": 5,
    "issues": {
      "critical": 0,
      "warning": 2,
      "suggestion": 5
    }
  },
  "issues": [
    {
      "id": "unique_id",
      "severity": "CRITICAL|WARNING|SUGGESTION",
      "contract": "function_name",
      "file_path": "...",
      "line": 42,
      "rule_id": "S1",
      "rule_category": "signature_correctness",
      "problem": "...",
      "recommended_fix": "...",
      "status": "open|fixed|deferred"
    }
  ],
  "per_contract": [
    {
      "function": "func_name",
      "file_path": "...",
      "line": 42,
      "scorecard": {
        "signature": "PASS",
        "preconditions": "WARN",
        "postconditions": "PASS",
        "exceptions": "FAIL",
        "architecture": "PASS",
        "completeness": "PASS"
      },
      "issues": ["issue_id", ...]
    }
  ]
}
```

### 2.3 Test Writer → Orchestrator

**Output:** `TEST_MANIFEST.json`

```json
{
  "version": "1",
  "feature": "string",
  "contracts_manifest_version": "1",
  "test_writer_agent": "dbc-test-writer",
  "timestamp": "ISO8601",
  "mode": "GENERATE|PREVIEW",
  "summary": {
    "test_files_created": 3,
    "total_tests": 15
  },
  "testable_contracts": [
    {
      "function": "func_name",
      "file_path": "...",
      "line": 42,
      "test_file": "src/app/tests/test_module_contracts.py",
      "tests": [
        {"name": "test_func_postcondition_x", "category": "postcondition"},
        {"name": "test_func_rejects_y", "category": "precondition"}
      ],
      "status": "compiles"
    }
  ],
  "untestable_contracts": [
    {
      "function": "func_c",
      "file_path": "...",
      "line": 55,
      "reason": "references external DB state"
    }
  ],
  "weak_coverage": [
    {
      "function": "func_b",
      "file_path": "...",
      "line": 18,
      "missing": ["zero amount test", "boundary test"]
    }
  ]
}
```

### 2.4 Implementer → Orchestrator

**Output:** `IMPLEMENTATION_REPORT.json`

```json
{
  "version": "1",
  "feature": "string",
  "test_manifest_version": "1",
  "implementer_agent": "dbc-implementer",
  "timestamp": "ISO8601",
  "mode": "EXECUTE",
  "summary": {
    "contracts_implemented": 5,
    "tests_passing": 15,
    "tests_failing": 0,
    "duration_seconds": 42
  },
  "implemented_contracts": [
    {
      "function": "func_name",
      "file_path": "...",
      "line": 42,
      "test_file": "src/app/tests/test_module_contracts.py",
      "tests": {
        "total": 3,
        "pass": 3,
        "fail": 0
      },
      "status": "complete",
      "implementation_time_ms": 120
    }
  ],
  "failures": [],
  "contract_violations": []
}
```

### Interface Versioning

- Each manifest has a `version` field
- Orchestrator tracks manifest versions in state
- Reviewer references `contracts_manifest_version` — ensures it reviews what the designer actually produced
- Test writer references `contracts_manifest_version` — ensures it generates tests for the right version
- Implementer references `test_manifest_version` — ensures it implements against the right tests

### Immutable Manifests

- Once a manifest is written, it is **never edited**
- New versions replace old ones: `CONTRACTS_MANIFEST.json.v1`, `v2`
- Orchestrator keeps a manifest history

---

## 3. State Management

### Orchestrator State File

**File:** `.claude/dbc/STATE.json`

```json
{
  "feature": "string",
  "started_at": "ISO8601",
  "current_phase": "design|review|test|implement|verify|complete",
  "manifests": {
    "contracts": {
      "current_version": "3",
      "versions": [
        {"version": "1", "file": ".claude/dbc/CONTRACTS_MANIFEST.json.v1", "agent": "dbc-designer", "timestamp": "..."},
        {"version": "2", "file": ".claude/dbc/CONTRACTS_MANIFEST.json.v2", "agent": "dbc-designer", "timestamp": "..."}
      ]
    },
    "review": {
      "current_version": "2",
      "versions": [
        {"version": "1", "file": ".claude/dbc/REVIEW_REPORT.json.v1", "agent": "dbc-reviewer", "contracts_version": "1"},
        {"version": "2", "file": ".claude/dbc/REVIEW_REPORT.json.v2", "agent": "dbc-reviewer", "contracts_version": "2"}
      ]
    },
    "test": {
      "current_version": "1",
      "versions": [
        {"version": "1", "file": ".claude/dbc/TEST_MANIFEST.json.v1", "agent": "dbc-test-writer", "contracts_version": "3"}
      ]
    },
    "implementation": {
      "current_version": null,
      "versions": []
    }
  },
  "iterations": [
    {
      "iteration": 1,
      "phase": "design",
      "input": "feature description",
      "output_version": "contracts:1",
      "agent": "dbc-designer"
    },
    {
      "iteration": 1,
      "phase": "review",
      "input_version": "contracts:1",
      "output_version": "review:1",
      "verdict": "FAIL",
      "agent": "dbc-reviewer"
    },
    {
      "iteration": 2,
      "phase": "design",
      "input_version": "review:1",
      "output_version": "contracts:2",
      "agent": "dbc-designer"
    }
  ],
  "oscillation_detection": [
    {
      "contract": "func_name",
      "rule_id": "S1",
      "first_seen": "iteration 1",
      "recurrence": "iteration 2",
      "escalated": true
    }
  ]
}
```

### State Transitions

```
[START] → design → review → [FAIL] → design (fix mode)
         ↓
      [PASS] → test → implement → verify → [COMPLETE]
                     ↓
                  [FAIL] → ←←←←←←←← (go back to design, revise contract tests)
```

### State Invariants

1. **Review always references a contracts version**
2. **Test always references a contracts version**
3. **Implementation always references a test version**
4. **Manifests are immutable** — new versions only
5. **History is preserved** — all iterations logged

---

## 4. Immutable Phase Boundaries

### Phase Entrance Requirements

| Phase | Entrance Condition | Gate |
|-------|-------------------|------|
| Design | Feature description provided | Orchestrator sets phase = "design" |
| Review | CONTRACTS_MANIFEST.json exists | Contracts version > 0 |
| Test (generate) | REVIEW verdict = PASS or PASS_WITH_WARNINGS | User approved warnings |
| Implement | TEST_MANIFEST.json exists with `mode: GENERATE` | All test files compile |
| Verify | IMPLEMENTATION_REPORT.json exists | All tests pass |
| Complete | All tests pass, no CRITICAL issues | Final approval |

### Agent Scope Boundaries

| Agent | Can Read | Can Write | Cannot Touch |
|------|-----------|-----------|--------------|
| designer | Context, existing code | Stubs (`...`), types | Implementations, tests, review reports |
| reviewer | Context, stubs, review criteria | REVIEW_REPORT.json | Stubs, tests, implementations |
| test-writer | Context, stubs, contracts manifest | TEST_MANIFEST.json, `test_*.py` | Stubs bodies (`...` → code), implementations |
| implementer | Context, stubs, tests | Source files (implement bodies) | Stubs signatures, tests, contracts manifest |
| orchestrator | All manifests, state | STATE.json, manifests | Source code |

### Boundary Enforcement

Each agent has an **ALLOWLIST** in its config:

```python
# dbc-designer.allowlist
CAN_WRITE = [
    "src/**/*.py",  # Only for stubs (bodies = `...`)
]
CANNOT_WRITE = [
    "src/**/test_*.py",  # Tests are test-writer's domain
]

# dbc-reviewer.allowlist
CAN_WRITE = [
    ".claude/dbc/REVIEW_REPORT.json",
    ".claude/dbc/CRITICAL_ISSUES.json",
]
CANNOT_WRITE = [
    "src/**/*.py",  # Never touches source
    ".claude/dbc/CONTRACTS_MANIFEST.json",  # Owned by designer
]
```

### Phase Handoff Protocol

**Designer → Reviewer**
```bash
# Designer writes
.claude/dbc/CONTRACTS_MANIFEST.json.v3

# Orchestrator verifies
jq '.version == "3"' .claude/dbc/CONTRACTS_MANIFEST.json.v3
jq '.contracts | length > 0' .claude/dbc/CONTRACTS_MANIFEST.json.v3

# Orchestrator updates state
jq '.current_phase = "review" | .manifests.contracts.current_version = "3"' .claude/dbc/STATE.json > tmp && mv tmp .claude/dbc/STATE.json

# Orchestrator spawns reviewer with input
pass_reviewer: contracts_version=3
```

---

## 5. Responsibilities Matrix

| Responsibility | Designer | Reviewer | Test Writer | Implementer | Orchestrator |
|----------------|----------|----------|-------------|-------------|--------------|
| **Design Phase** |
| Gather context | ✅ | ❌ | ❌ | ❌ | ✅ (optional) |
| Design signatures | ✅ | ❌ | ❌ | ❌ | ❌ |
| Write pre/postconditions | ✅ | ❌ | ❌ | ❌ | ❌ |
| Write stubs to codebase | ✅ | ❌ | ❌ | ❌ | ❌ |
| Type-check stubs | ✅ | ❌ | ❌ | ❌ | ✅ |
| **Review Phase** |
| Review contracts | ❌ | ✅ | ❌ | ❌ | ❌ |
| Flag issues | ❌ | ✅ | ❌ | ❌ | ❌ |
| Check consistency | ❌ | ✅ | ❌ | ❌ | ❌ |
| Verify testability | ❌ | ✅ | ❌ | ❌ | ❌ |
| Approve/reject | ❌ | ✅ | ❌ | ❌ | ✅ (final gate) |
| **Test Phase** |
| Read contracts | ✅ | ✅ | ✅ | ❌ | ✅ |
| Generate test skeletons | ❌ | ❌ | ✅ | ❌ | ❌ |
| Write test files | ❌ | ❌ | ✅ | ❌ | ❌ |
| Verify tests compile | ❌ | ❌ | ✅ | ❌ | ❌ |
| **Implementation Phase** |
| Read contracts | ❌ | ❌ | ❌ | ✅ | ✅ |
| Read tests | ❌ | ❌ | ❌ | ✅ | ❌ |
| Build implementation order | ❌ | ❌ | ❌ | ✅ | ❌ |
| Implement functions | ❌ | ❌ | ❌ | ✅ | ❌ |
| Run tests | ❌ | ❌ | ❌ | ✅ | ❌ |
| Fix until green | ❌ | ❌ | ❌ | ✅ | ❌ |
| **Orchestration** |
| Spawn agents | ❌ | ❌ | ❌ | ❌ | ✅ |
| Manage state | ❌ | ❌ | ❌ | ❌ | ✅ |
| Detect oscillation | ❌ | ❌ | ❌ | ❌ | ✅ |
| Handoff between phases | ❌ | ❌ | ❌ | ❌ | ✅ |
| Report progress | ❌ | ❌ | ❌ | ❌ | ✅ |

### Cross-Phase Dependencies

| Phase | Depends On | Produces |
|-------|------------|----------|
| Design (iteration 1) | Feature description | CONTRACTS_MANIFEST v1 |
| Review | CONTRACTS_MANIFEST v1 | REVIEW_REPORT v1 |
| Design (iteration 2+) | REVIEW_REPORT vN | CONTRACTS_MANIFEST vN+1 |
| Test | CONTRACTS_MANIFEST (approved) | TEST_MANIFEST v1 |
| Implement | TEST_MANIFEST v1 | IMPLEMENTATION_REPORT v1 |
| Verify | IMPLEMENTATION_REPORT v1 | Final status |

---

## 6. Tool Access Matrix

| Tool | Designer | Reviewer | Test Writer | Implementer | Orchestrator |
|------|----------|----------|-------------|-------------|--------------|
| Read | ✅ | ✅ | ✅ | ✅ | ✅ |
| Write | ✅ (stubs only) | ✅ (json only) | ✅ (tests only) | ✅ (implementations only) | ✅ (state only) |
| Edit | ✅ (stubs only) | ❌ | ✅ (tests only) | ✅ (implementations only) | ✅ (state only) |
| Glob | ✅ | ✅ | ✅ | ✅ | ✅ |
| Grep | ✅ | ✅ | ✅ | ✅ | ✅ |
| Bash | ✅ (mypy) | ❌ | ✅ (py_compile) | ✅ (pytest) | ❌ |
| Agent | ❌ | ❌ | ✅ (test preview) | ❌ | ✅ (all) |
| AskUserQuestion | ✅ (level approval) | ❌ | ❌ | ❌ | ✅ (oscillation, gate) |

### Permission Hierarchy

**Designer**: `permissionMode: acceptEdits` — writes stubs to src/
**Test Writer**: `permissionMode: acceptEdits` — writes tests to src/*/tests/
**Implementer**: `permissionMode: acceptEdits` — writes implementations to src/
**Reviewer**: Read-only on code, writes JSON reports
**Orchestrator**: Read-only on code, writes STATE.json

---

## 7. Error Handling & Recovery

### Phase-Specific Errors

| Phase | Error | Recovery |
|-------|-------|----------|
| Design | mypy type error | Designer fixes, re-run type check |
| Design | Unverifiable precondition | Flag to reviewer, redesign |
| Review | Cannot find stub | Fail fast — orchestrator checks state consistency |
| Test | Untestable contract | Flag to reviewer — designer must redesign |
| Implement | Test fails | Implementer fixes code, re-run tests |
| Implement | Contract violation (test passes but postcondition violated) | Implementer violated contract — must add assert to detect, redesign via reviewer |

### Oscillation Recovery

```
Detect oscillation:
1. Same CRITICAL rule + same contract appears in 2 consecutive reviews
2. Mark in STATE.json
3. Orchestrator halts cycle
4. Ask user: (a) continue with guidance, (b) accept as-is, (c) stop
```

### Rollback Strategy

```
If implementation reveals fundamental contract flaw:
1. Halts implementer (don't implement further functions)
2. Rollback: revert implemented functions to stubs (`...`)
3. Go back to design phase
4. Increment CONTRACTS_MANIFEST version
5. Re-review
```

---

## 8. Migration Path

### Step 1: Create State Infrastructure

```bash
mkdir -p .claude/dbc
# STATE.json template
cat > .claude/dbc/STATE.json.template <<'EOF'
{"feature": null, "current_phase": null, ...}
EOF
```

### Step 2: Update dbc-cycle

- Add state file management
- Track manifest versions
- Implement oscillation detection
- Add dbc-implementer to workflow

### Step 3: Update Existing Agents

- **dbc-designer**: Write JSON manifests alongside stubs
- **dbc-reviewer**: Read/write JSON, update state
- **dbc-test-writer**: Write JSON manifest

### Step 4: Create dbc-implementer

- New agent file: `.claude/agents/dbc-implementer.md`
- Follow specification in section 1

### Step 5: Update Documentation

- Update CLAUDE.md with new workflow
- Document state file structure
- Document manifest schemas

---

## 9. Benefits

### Strong Separation
- Each agent has a **single, well-defined responsibility**
- No agent oversteps its boundaries
- Clear handoffs between phases

### Immutable Artifacts
- Manifests are versioned and immutable
- History is preserved
- Reproducible workflows

### Verifiable Contracts
- Testability validated before implementation
- Tests drive implementation (TDD)
- Implementation correctness verified by tests

### Debuggability
- State file tracks all phases
- Manifest history shows evolution
- Clear blame: which agent produced which artifact

### Scalability
- Parallelism possible (multiple implementers for leaf functions)
- Agents can be swapped (different reviewer, same interface)
- Extensible to new phases (e.g., dbc-documenter)

---

## Appendix A: File Structure

```
.claude/
├── dbc/
│   ├── STATE.json                    # Orchestrator state
│   ├── CONTRACTS_MANIFEST.json.v1    # Designer output v1
│   ├── CONTRACTS_MANIFEST.json.v2    # Designer output v2
│   ├── REVIEW_REPORT.json.v1         # Reviewer output v1
│   └── TEST_MANIFEST.json.v1         # Test writer output v1
├── agents/
│   ├── dbc-designer.md
│   ├── dbc-reviewer.md
│   ├── dbc-test-writer.md
│   ├── dbc-implementer.md            # NEW
│   └── dbc-cycle.md
└── review-guides/
    └── dbc-review-criteria.md
```

## Appendix B: Example Workflow

```
1. User: /billing.dbc feature X
2. Orchestrator: Spawns designer (MODE: DESIGN)
3. Designer: Writes CONTRACTS_MANIFEST.json.v1
4. Orchestrator: Updates STATE.json (phase = review)
5. Orchestrator: Spawns reviewer (passes v1)
6. Reviewer: Writes REVIEW_REPORT.json.v1 (FAIL)
7. Orchestrator: Spawns designer (MODE: FIX, passes v1)
8. Designer: Writes CONTRACTS_MANIFEST.json.v2
9. Orchestrator: Updates STATE.json
10. Orchestrator: Spawns reviewer (passes v2)
11. Reviewer: Writes REVIEW_REPORT.json.v2 (PASS)
12. Orchestrator: Spawns test-writer (passes v2)
13. Test-writer: Writes TEST_MANIFEST.json.v1, test files
14. Orchestrator: Spawns implementer (MODE: PLAN)
15. Implementer: Writes IMPLEMENTATION_PLAN.md
16. Orchestrator: Spawns implementer (MODE: EXECUTE)
17. Implementer: Implements functions, writes IMPLEMENTATION_REPORT.json.v1
18. Orchestrator: Updates STATE.json (phase = complete)
19. Orchestrator: Reports success
```