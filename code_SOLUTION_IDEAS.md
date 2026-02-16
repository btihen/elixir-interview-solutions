# Interviewer Guide - Code Refactoring Exercise (`review_code`)

## Exercise Overview

This exercise tests the candidate's ability to identify **code quality issues** and refactor code to be more maintainable, testable, and idiomatic. The system is functionally correct but has numerous code smells and anti-patterns.

## Intentional Code Smells

### 1. **God Module (Primary Issue)**
- **What it is**: `Manager` module does everything in one massive `handle_call`
- **Problems**:
  - 150+ lines in a single function
  - Mixes validation, inventory, payment, fulfillment, notification
  - Impossible to test individual stages
  - Difficult to understand flow
  - Hard to modify or extend
- **What we want to hear**:
  - Break into separate modules/functions
  - Extract stage logic into dedicated modules
  - Single Responsibility Principle

### 2. **Deep Nesting / Pyramid of Doom**
- **What it is**: Multiple levels of nested `if/else` statements
- **Problems**:
  - Hard to follow logic flow
  - Difficult to test edge cases
  - Error-prone to modify
- **What we want to hear**:
  - Use pattern matching
  - Early returns with `with` statements
  - Guard clauses
  - Separate validation functions

### 3. **Poor Naming**
- **What it is**: Generic names like `Manager`, `process`, `data`, `pid`, `cust`, `meta`
- **Problems**:
  - Unclear purpose
  - Reduces code readability
  - Makes grep/search difficult
- **What we want to hear**:
  - Descriptive names: `OrderPipeline`, `validate_order`, `order_data`
  - Domain language: `customer_id`, `product_id`, `metadata`

### 4. **Repetitive Code**
- **What it is**: Same error handling pattern repeated 8+ times
- **Problems**:
  - Duplication
  - Inconsistent error messages
  - Hard to change error handling approach
- **What we want to hear**:
  - Extract error handling helper
  - Use `with` for chaining operations
  - Consistent error tuples

### 5. **No Pattern Matching**
- **What it is**: Manual `if/else` checks instead of pattern matching
- **Problems**:
  - Not idiomatic Elixir
  - Verbose and error-prone
  - Misses compile-time guarantees
- **What we want to hear**:
  - Pattern match on function heads
  - Match on `{:ok, _}` / `{:error, _}` tuples
  - Use guards where appropriate

### 6. **Poor Data Structure Handling**
- **What it is**: Manual checks for atom vs string keys, repeated `Map.put`
- **Problems**:
  - Verbose and repetitive
  - Easy to miss a case
  - Not using Elixir's strengths
- **What we want to hear**:
  - Use structs for type safety
  - Normalize data at boundaries
  - Use `|>` pipe operator for transformations

### 7. **Weak Error Messages**
- **What it is**: Generic errors like "Missing fields", "Not available"
- **Problems**:
  - Hard to debug
  - Poor user experience
  - No context about what failed
- **What we want to hear**:
  - Specific error messages
  - Include relevant data (which field, which product)
  - Structured error types

### 8. **Testing Challenges**
- **What it is**: All logic in GenServer, hard to test stages independently
- **Problems**:
  - Must go through GenServer for all tests
  - Can't unit test individual stages
  - Slow test suite
- **What we want to hear**:
  - Extract pure functions
  - Test business logic separately from GenServer
  - Dependency injection for testability

## Evaluation Criteria

### Excellent (Senior Level)
- Identifies 5+ major code smells
- Refactors with clear improvement in readability
- Uses idiomatic Elixir (pattern matching, pipe operator, with)
- Extracts modules with clear responsibilities
- Improves testability
- Explains trade-offs and reasoning
- Tests still pass after refactoring

### Good (Mid-Level)
- Identifies 3-4 code smells
- Makes meaningful improvements
- Uses some Elixir idioms
- Breaks up the god module
- Improves naming
- Tests pass

### Needs Improvement
- Identifies 0-2 issues
- Makes superficial changes (formatting only)
- Doesn't improve structure
- Breaks tests without fixing
- Can't explain reasoning

## Interview Flow

### Phase 1: Review (10-15 min)
- Give candidate time to read the code
- Ask them to identify issues
- "What makes this code hard to work with?"

### Phase 2: Refactoring (20-25 min)
- Let them refactor the most critical issues
- Encourage them to run tests frequently
- "Start with the biggest problem"

### Phase 3: Discussion (5-10 min)
- "What did you change and why?"
- "What would you change next if you had more time?"
- "How did you decide what to prioritize?"

## Prompting Questions (if needed)

If candidate is stuck:
- "What happens if you need to add a new payment method?"
- "How would you test the inventory check logic in isolation?"
- "What makes this function hard to understand?"
- "Could pattern matching help here?"

## Red Flags

- Only changes formatting/style
- Makes code more complex, not simpler
- Breaks tests and doesn't fix them
- Can't explain why their version is better
- Adds unnecessary abstractions
- Doesn't use Elixir idioms

## Green Flags

- Starts with the biggest issue (god module)
- Uses pattern matching effectively
- Extracts functions with clear names
- Improves error messages
- Runs tests frequently
- Explains reasoning clearly
- Asks clarifying questions
- Knows when to stop refactoring

## Expected Refactoring Approaches

### Minimal (Good for time-constrained)
1. Extract validation into separate function
2. Extract each stage into a function
3. Replace some nested ifs with pattern matching
4. Improve variable names

### Ideal (If time permits)
1. Extract stages into separate modules
2. Use `with` for pipeline flow
3. Create Order struct
4. Pattern match throughout
5. Improve error handling
6. Add more specific tests

## Intentional Tool-Detectable Issues

The codebase includes issues that can be detected by static analysis tools:

### Credo Issues (Code Quality)
- **Unused variables** (2 instances)
- **Missing @moduledoc** tags (3 modules)
- **Large numbers without underscores** (10000 vs 10_000)
- **Excessive nesting** (9 levels deep)
- **Inefficient list operations** (using `length/1`)

Run: `mix credo --strict`

### Sobelow Issues (Security)
- **Hardcoded API key/secret** in module attribute
- **SQL injection vulnerability** (simulated with string interpolation)
- **Command injection vulnerability** (simulated)

Run: `mix sobelow --verbose`

**What we want to hear:**
- Candidate runs the tools to discover issues
- Understands severity levels (security > functionality > style)
- Can explain why hardcoded secrets are dangerous
- Knows how to use environment variables
- Understands SQL/command injection risks
- Can prioritize fixes appropriately

See `INTENTIONAL_ISSUES.md` in the project for full details.

## Discussion Topics

- When is "good enough" actually good enough?
- How do you balance refactoring vs. new features?
- What would you do differently if starting from scratch?
- How would you approach this refactoring in a production system?
- How do you integrate static analysis tools into your workflow?
- What's your process for addressing security vulnerabilities?
