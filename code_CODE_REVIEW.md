# Code Review - Refactoring Exercise Project

**For Interviewer Use Only**

This document catalogs the intentional code quality issues in the `review_code` project based on AGENTS.md usage rules and static analysis tools.

## Purpose

The `review_code` project has **intentionally poor code quality** with multiple anti-patterns, code smells, and security issues. This tests a candidate's ability to identify and fix code quality problems.

## 🔴 Security Issues (HIGH PRIORITY)

### 1. **Hardcoded API Key/Secret**

**Location:** `lib/order_processing/manager.ex:7`

```elixir
@api_key "sk-1234567890abcdef"  # Hardcoded secret - security issue!
```

**Used at:** Line 139
```elixir
_auth_header = "Bearer #{@api_key}"
```

**Why It's Bad:**
- Credentials exposed in source code
- Cannot rotate secrets without code changes
- Security vulnerability if code is leaked
- Violates security best practices

**Expected Fix:**
```elixir
# Use environment variables
@api_key System.get_env("API_KEY") || raise "API_KEY not set"

# Or use application config
@api_key Application.compile_env(:order_processing, :api_key)
```

---

### 2. **SQL Injection Vulnerability (Simulated)**

**Location:** `lib/order_processing/manager.ex:65`

```elixir
query = "SELECT * FROM orders WHERE id = '#{order.id}'"
```

**Why It's Bad:**
- String interpolation in SQL queries
- Allows SQL injection attacks
- User input directly in query string

**Expected Fix:**
```elixir
# Use parameterized queries with Ecto
from(o in Order, where: o.id == ^order_id)

# Or proper escaping if raw SQL is needed
```

---

### 3. **Command Injection Vulnerability (Simulated)**

**Location:** `lib/order_processing/manager.ex:70`

```elixir
_cmd = "echo Processing order: #{order.id} >> /tmp/orders.log"
```

**Why It's Bad:**
- User input in shell command
- Allows command injection
- Should use proper logging libraries

**Expected Fix:**
```elixir
# Use Logger instead
Logger.info("Processing order: #{order.id}")
```

---

## 🟡 Code Quality Issues (Credo Findings)

### 4. **Unused Variables**

**Location:** `lib/order_processing/manager.ex:33-34`

```elixir
unused_var = "This variable is never used"
another_unused = 123
```

**Why It's Bad:**
- Dead code
- Confusing to readers
- May indicate incomplete refactoring

**Expected Fix:**
- Remove unused variables
- Or prefix with `_` if intentionally unused

---

### 5. **Missing `@moduledoc` Tags**

**Locations:** 
- `lib/order_processing/manager.ex:1`
- `lib/order_processing.ex:1`
- `lib/order_processing/application.ex:1`

**Why It's Bad:**
- Poor documentation
- Harder for new developers
- No context for module purpose

**Expected Fix:**
```elixir
defmodule OrderProcessing.Manager do
  @moduledoc """
  Manages order processing pipeline.
  
  This is a god module that handles all order operations.
  """
  # ...
end
```

---

### 6. **Large Numbers Without Underscores**

**Location:** `lib/order_processing/manager.ex:132`

```elixir
if total > 10000 do
```

**Why It's Bad:**
- Hard to read large numbers
- Easy to miscount zeros

**Expected Fix:**
```elixir
if total > 10_000 do
```

---

### 7. **Excessive Nesting (9 Levels Deep)**

**Location:** `lib/order_processing/manager.ex:32-173`

**Why It's Bad:**
- Hard to read and understand
- Difficult to test
- High cyclomatic complexity
- Violates single responsibility principle

**Expected Fix:**
- Extract nested logic into separate functions
- Use pattern matching in function heads
- Use `with` for chaining operations
- Break into smaller, focused functions

---

### 8. **Inefficient List Operations**

**Location:** `test/order_processing_test.exs:78`

```elixir
assert length(orders) >= 1
```

**Why It's Bad:**
- `length/1` is O(n) for lists
- Unnecessary for existence check

**Expected Fix:**
```elixir
# Pattern match
assert [_ | _] = orders

# Or compare to empty
refute orders == []
```

---

## 🔵 Code Smells (Anti-Patterns)

### 9. **God Module**

**Issue:** `OrderProcessing.Manager` does everything

**Why It's Bad:**
- Violates single responsibility
- Hard to test
- Difficult to maintain
- Cannot reuse components

**Expected Fix:**
- Extract stages into separate modules
- Create domain models (Order struct)
- Separate concerns (validation, inventory, payment, etc.)

---

### 10. **Deep Nesting Instead of Pattern Matching**

**Example:** Lines 59-162 use nested `if/else`

**Why It's Bad:**
- Not idiomatic Elixir
- Hard to follow logic
- Misses pattern matching benefits

**Expected Fix:**
```elixir
# Use pattern matching in function heads
defp validate_order(%{id: nil}), do: {:error, "Missing id"}
defp validate_order(%{customer_id: nil}), do: {:error, "Missing customer_id"}
defp validate_order(order), do: {:ok, order}
```

---

### 11. **Poor Variable Naming**

**Examples:**
- `cust` instead of `customer_id`
- `pid` instead of `product_id`
- `qty` instead of `quantity`

**Why It's Bad:**
- Unclear intent
- Harder to understand
- Not self-documenting

**Expected Fix:**
- Use full, descriptive names
- Follow Elixir naming conventions

---

### 12. **Repetitive Code**

**Example:** Repeated `Map.put` calls

```elixir
order = Map.put(order, :status, :failed)
order = Map.put(order, :error, "Not available")
```

**Why It's Bad:**
- Violates DRY principle
- More places to update
- Error-prone

**Expected Fix:**
```elixir
# Use struct updates
%{order | status: :failed, error: "Not available"}

# Or helper function
mark_failed(order, "Not available")
```

---

## Tool Analysis Results

### Credo (mix credo --strict)
```
17 mods/funs, found:
- 1 warning (inefficient length/1)
- 1 refactoring opportunity (excessive nesting)
- 4 code readability issues (moduledoc, numbers, etc.)
```

### Sobelow (mix sobelow)
- Designed for Phoenix apps, limited findings
- Security issues are simulated but present in code

### Compiler Warnings
- 7 unused variable warnings
- 1 type comparison warning

---

## Interview Evaluation

### Excellent (Senior Level)
- Identifies all security issues immediately
- Recognizes god module anti-pattern
- Proposes comprehensive refactoring plan
- Uses static analysis tools (Credo, Sobelow)
- Discusses security implications
- Prioritizes fixes (security > functionality > style)

### Good (Mid Level)
- Identifies most security issues
- Recognizes excessive nesting
- Proposes some refactoring
- Uses at least one static analysis tool
- Understands code smells

### Needs Improvement (Junior Level)
- Misses security issues
- Focuses only on style
- Doesn't use static analysis tools
- Cannot articulate refactoring strategy
- Doesn't prioritize issues

---

## Comparison with Reference Implementation

| Aspect | review_code | reference_code |
|--------|-------------|----------------|
| Security | ❌ Hardcoded secrets, injection vulns | ✅ Secure |
| Code Quality | ❌ God module, deep nesting | ✅ Clean, focused modules |
| Pattern Matching | ❌ Nested if/else | ✅ Function head matching |
| Documentation | ❌ Missing moduledocs | ✅ Comprehensive docs |
| Testing | ⚠️ Basic tests | ✅ Comprehensive tests |
| Functionality | ✅ Works correctly | ✅ Works correctly |

---

## Discussion Points

### What We Want to Hear

**Security Awareness:**
- "Hardcoded secrets are a critical security issue"
- "SQL injection vulnerability with string interpolation"
- "Should use environment variables for secrets"

**Code Quality:**
- "This is a god module doing too much"
- "Excessive nesting makes it hard to understand"
- "Should extract stages into separate modules"
- "Not using pattern matching idiomatically"

**Tooling:**
- "Let me run Credo to check for issues"
- "Sobelow can check for security problems"
- "The compiler warnings indicate unused variables"

**Prioritization:**
- "Security issues first, then refactoring, then style"
- "The hardcoded API key is the most critical issue"

### Red Flags

- Not identifying security issues
- Only focusing on formatting/style
- Not using available tools
- Cannot explain why issues are problematic
- Doesn't prioritize fixes

---

## Summary

The `review_code` project contains **intentional code quality issues** across three categories:

1. **Security Issues (3)** - Critical vulnerabilities
2. **Code Quality Issues (5)** - Credo findings
3. **Code Smells (5)** - Anti-patterns

All issues are documented in `INTENTIONAL_ISSUES.md` within the project.

The code is **functionally correct** (all tests pass) but demonstrates poor practices. This tests a candidate's ability to:
- Identify security vulnerabilities
- Use static analysis tools
- Recognize anti-patterns
- Propose refactoring strategies
- Prioritize fixes appropriately

**Key Insight:** The code works but is not maintainable, secure, or scalable.
