# Intentional Code Quality and Security Issues

This document lists the **intentional** code quality and security issues added to the `review_code` project for interview purposes.

## Credo Issues (Code Quality)

### 1. **Unused Variables**
**Location:** `lib/order_processing/manager.ex:33-34`

```elixir
unused_var = "This variable is never used"
another_unused = 123
```

**Issue:** Variables defined but never used
**Severity:** Warning
**Fix:** Remove unused variables or prefix with underscore if intentionally unused

### 2. **Missing Module Documentation**
**Location:** `lib/order_processing/manager.ex:1`, `lib/order_processing.ex:1`, `lib/order_processing/application.ex:1`

**Issue:** Modules lack `@moduledoc` tags
**Severity:** Code Readability
**Fix:** Add `@moduledoc` documentation to all modules

### 3. **Large Numbers Without Underscores**
**Location:** `lib/order_processing/manager.ex:132`

```elixir
if total > 10000 do
```

**Issue:** Numbers larger than 9999 should use underscores (10_000)
**Severity:** Code Readability
**Fix:** Write as `10_000` for better readability

### 4. **Excessive Nesting**
**Location:** `lib/order_processing/manager.ex:32-173`

**Issue:** Function body nested 9 levels deep (max recommended: 2)
**Severity:** Refactoring Opportunity
**Fix:** Extract nested logic into separate functions, use pattern matching and `with` statements

### 5. **Inefficient List Check**
**Location:** `test/order_processing_test.exs:78`

```elixir
assert length(orders) >= 1
```

**Issue:** Using `length/1` is expensive for large lists
**Severity:** Warning
**Fix:** Compare against empty list or use pattern matching

## Security Issues

### 1. **Hardcoded Secret/API Key**
**Location:** `lib/order_processing/manager.ex:7`

```elixir
@api_key "sk-1234567890abcdef"  # Hardcoded secret - security issue!
```

**Issue:** Sensitive credentials hardcoded in source code
**Severity:** HIGH - Security vulnerability
**Fix:** Use environment variables or secure secret management (e.g., `System.get_env/1`)

**Used at:** `lib/order_processing/manager.ex:139`
```elixir
_auth_header = "Bearer #{@api_key}"
```

### 2. **SQL Injection Vulnerability (Simulated)**
**Location:** `lib/order_processing/manager.ex:65`

```elixir
query = "SELECT * FROM orders WHERE id = '#{order.id}'"
```

**Issue:** String interpolation in SQL query creates injection vulnerability
**Severity:** HIGH - Security vulnerability
**Fix:** Use parameterized queries with Ecto or proper escaping

### 3. **Command Injection Vulnerability (Simulated)**
**Location:** `lib/order_processing/manager.ex:70`

```elixir
_cmd = "echo Processing order: #{order.id} >> /tmp/orders.log"
```

**Issue:** User input interpolated into shell command
**Severity:** HIGH - Security vulnerability
**Fix:** Avoid shell commands with user input, use proper logging libraries

## Running Analysis Tools

### Check with Credo
```bash
cd review_code
mix credo --strict
```

Expected output: 6 issues found (1 warning, 1 refactoring opportunity, 4 code readability issues)

### Check with Sobelow
```bash
cd review_code
mix sobelow --verbose
```

Note: Sobelow is designed for Phoenix applications and may not detect all issues in this non-Phoenix codebase. The security issues are still present and should be identified during code review.

### Check Dependencies
```bash
cd review_code
mix deps.audit
```

## Interview Discussion Points

Candidates should be able to:

1. **Identify** these issues through code review or by running the tools
2. **Explain** why each issue is problematic
3. **Propose** concrete fixes for each issue
4. **Prioritize** which issues to fix first (security > functionality > style)
5. **Demonstrate** knowledge of Elixir best practices and security principles

## Expected Candidate Actions

1. Run `mix credo` to identify code quality issues
2. Run `mix sobelow` to check for security vulnerabilities
3. Manually review code for security issues (hardcoded secrets, injection vulnerabilities)
4. Refactor the deeply nested function using pattern matching and `with` statements
5. Add proper module documentation
6. Remove unused variables
7. Move secrets to environment variables
8. Replace string interpolation in queries with parameterized queries
