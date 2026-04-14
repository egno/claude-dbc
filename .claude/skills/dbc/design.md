# DbC Design Mode

## Phase 1: Context Gathering

**Goal:** Understand what needs to be built and what already exists.

Parse remaining arguments:
- If `--no-pause` is present, set `PAUSE_PER_LEVEL = false` and remove it
- Otherwise set `PAUSE_PER_LEVEL = true`
- If `--no-tdd` is present, set `TDD_MODE = false` and remove it
- Otherwise set `TDD_MODE = true`
- The remaining text is `FEATURE_DESCRIPTION`

### 1.1 Read Existing Specs (if available)

Check for and read any of these files if they exist:
- `.specify/spec.md`, `.specify/plan.md`, `.specify/tasks.md`
- Any files in `.specify/contracts/`
- Issue tracker ticket (if `FEATURE_DESCRIPTION` looks like a ticket ID, look it up in your issue tracker)

### 1.2 Explore the Codebase

Use Grep/Glob/Read (optionally via separate Agent/Task subtasks, run in parallel if helpful) to:

1. **Find existing types** — Use Grep/Glob/Read to scan for models, dataclasses, TypedDict, Protocol, and Enum classes relevant to the feature. These MUST be reused in contracts, not redefined.
2. **Find target modules** — Use Grep/Glob/Read to identify which existing files/modules the new functions should live in (following project conventions).
3. **Find similar patterns** — Use Grep/Glob/Read to look at how similar features are structured in the codebase (function signatures, parameter patterns, return types).

### 1.3 Synthesize

After exploration, produce a brief internal summary:
- **Existing types to reuse:** list with file paths
- **Target files for new code:** list with rationale
- **Architectural pattern to follow:** (e.g., service layer, background task, serializer)

---

## Phase 2: Iterative Contract Design

Design contracts level-by-level, starting from the highest abstraction (public API) and drilling down.

### For each level (starting at Level 0):

#### Step 1: Identify Functions

Determine what functions are needed at this level:
- **Level 0:** Public API endpoints, service entry points, background task handlers, management commands — whatever the user-facing interface is
- **Level 1:** Internal functions called by Level 0 (business logic, data access, validation)
- **Level N:** Sub-functions called by Level N-1
- **Stop when:** a function's implementation would be trivial (< 8 lines), or it already exists in the codebase

#### Step 2: Design Each Contract

For each function, define:

| Attribute | Description |
|-----------|-------------|
| **Name** | Following project naming conventions |
| **Module/File** | Where it lives (existing file or new file if justified) |
| **Parameters** | Full type annotations, keyword-only where appropriate |
| **Return type** | Concrete type, not `Any` |
| **Preconditions** | What must be true before calling (`Pre:` lines) |
| **Postconditions** | What is guaranteed after return (`Post:` lines) |
| **Raises** | Exceptions this function may raise |

#### Step 3: Write Stubs

Write the function stubs into the **actual target Python files**. Use `...` (Ellipsis) as the body.

**Stub format:**

```python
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
    ...
```

**Rules for writing stubs:**
- Add necessary imports at the top of the file
- Place stubs in logical order within the file (public functions first)
- If adding methods to an existing class, add them to the class body
- Do NOT modify any existing function implementations
- If creating a new file, include the module docstring explaining its purpose
- For new dataclasses/TypedDicts needed as return types, define them in the same file or a dedicated types module, following project conventions

#### Step 4: Present Summary

Output a summary table for this level:

```markdown
## Level N — [Description]

| # | Function | File | Parameters | Returns | Pre-conditions | Post-conditions |
|---|----------|------|------------|---------|----------------|-----------------|
| 1 | func_name | src/path/to/file.py | p1: Type1, p2: Type2 | ReturnType | p1 is not None | result.x > 0 |
```

Also list any **new types** introduced at this level.

#### Step 5: User Approval Gate

**If `PAUSE_PER_LEVEL` is true:**

Ask the user using `AskUserQuestion`:

> "Level N contracts are ready. Review the stubs above — should I proceed to the next level?"

Options:
1. **Proceed to Level N+1** — continue deeper
2. **Revise this level** — user provides feedback, you adjust stubs and re-present
3. **Stop here** — contracts are sufficient, skip deeper levels

**If `PAUSE_PER_LEVEL` is false:**
- Print the summary table
- Immediately proceed to the next level

#### Step 6: Repeat

Go to Step 1 for Level N+1, identifying sub-functions needed by the functions just designed.

---

## Phase 3: Completion

After all levels are designed (or user chose to stop):

### 3.1 Type Check

Run mypy on all modified files:

```bash
cd src && mypy --config-file mypy.ini <modified_files>
```

If mypy reports errors, fix type issues in the stubs (missing imports, wrong types, etc.) and re-run.

### 3.2 Final Summary

Output a complete summary:

```markdown
## Design by Contract — Complete

**Feature:** <FEATURE_DESCRIPTION>
**Levels designed:** N
**Total contracts:** X functions across Y files

### All Contracts

| Level | Function | File | Returns |
|-------|----------|------|---------|
| 0 | entry_func | src/... | ResultType |
| 1 | helper_func | src/... | HelperResult |

### New Types Introduced

| Type | File | Purpose |
|------|------|---------|
| ResultType | src/.../types.py | Return type for entry_func |

### Files Modified

| File | Changes |
|------|---------|
| src/path/file.py | Added 3 function stubs |

### Next Steps

Contracts are ready. Proceed to implementation:
- Implement functions bottom-up (leaf functions first, then up to Level 0)
- Each function must satisfy its documented pre/post-conditions
- Run tests after implementing each level
- Run `/dbc review` to validate contracts before implementation
```

**If `TDD_MODE` is true:**

After printing the final summary, spawn the `dbc-test-writer` agent to generate test skeletons from the contracts. Pass it the full contracts manifest (all levels), the context block, and the feature description.

After the test writer completes, append to the output:

```markdown
### TDD Tests Generated

<test writer's summary output>

Run contract tests (all should FAIL against stubs):
`pytest src/<app>/tests/test_*_contracts.py -v`

Implement bottom-up — after each function, its contract tests should go GREEN.
```
