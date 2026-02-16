# Interviewer Guide - Elixir Developer Interview

**For Interviewer Use Only**

This guide contains comprehensive information for conducting the Elixir developer interview exercises. **Do not share this folder with candidates.**

## Repository Structure

```
interview_code/
├── README.md                          # Candidate-facing overview
├── 01_design_review/                  # Architecture & Design Exercise
│   ├── interviewee.md                 # Candidate instructions
│   ├── README.md                      # Project overview
│   ├── AGENTS.md                      # Elixir/OTP best practices
│   └── lib/                           # Intentionally simple architecture
├── 02_code_review/                    # Code Quality & Refactoring Exercise
│   ├── interviewee.md                 # Candidate instructions
│   ├── README.md                      # Project overview
│   ├── AGENTS.md                      # Elixir/OTP best practices
│   ├── INTENTIONAL_ISSUES.md          # List of planted issues
│   └── lib/                           # Intentionally problematic code
└── interviewer/                       # Interviewer-only materials (THIS FOLDER)
    ├── README.md                      # This file
    ├── design_SOLUTIONS_IDEAS.md      # Design exercise solutions
    ├── reference_CODE_REVIEW.md       # Reference code review
    ├── Interviewer-refactoring.md     # Refactoring exercise guide
    ├── INTENTIONAL_ISSUES_refactoring.md  # Complete issue catalog
    └── reference_code/                # Production-quality reference implementation
```

## Quick Start for Interviewers

1. **Review this guide** and the exercise-specific guides
2. **Choose one or both exercises** based on interview time and role requirements
3. **Share only the relevant project folder** with the candidate (01_design_review or 02_code_review)
4. **Do NOT share the `interviewer/` folder** - it contains answers and evaluation criteria
5. **Direct candidates to the main README.md** for setup instructions

## Exercise Overview

### Exercise 1: Architecture & Design Review (45 minutes)

**Location:** `01_design_review/`

**Focus:** Systems thinking, scalability, OTP patterns, data infrastructure, queueing

**Scenario:** Review a working order processing system that needs to scale 100x. The code is clean but the architecture has intentional limitations.

**Key Issues to Identify:**
- Single synchronous GenServer bottleneck
- In-memory state management issues
- No concurrency or backpressure control
- Lack of fault tolerance mechanisms
- No data collection infrastructure for safe automated ingestion beyond Mix
- No robust queueing infrastructure (work lost on restart)

**What We're Testing:**
- Understanding of distributed systems
- Knowledge of Elixir/OTP concurrency patterns
- Ability to identify scalability bottlenecks
- Trade-off analysis and production awareness
- Understanding of data pipeline requirements and safe automated data collection
- Knowledge of queueing systems (RabbitMQ, Oban, Broadway)

**See:** `design_SOLUTIONS_IDEAS.md` for detailed evaluation guide and expected solutions

---

### Exercise 2: Code Quality & Refactoring (45 minutes)

**Location:** `02_code_review/`

**Focus:** Code quality, security, refactoring, tooling

**Scenario:** Review and refactor a "god module" with intentional code quality issues, security vulnerabilities, and anti-patterns.

**Key Issues to Identify:**
- **Security:** Hardcoded secrets, SQL/command injection
- **Code Quality:** Unused variables, missing docs, excessive nesting
- **Anti-patterns:** God module, deep nesting, poor naming
- **Tool Usage:** Credo, Sobelow, compiler warnings

**What We're Testing:**
- Security awareness
- Code quality standards
- Refactoring skills
- Static analysis tool usage
- Prioritization (security > functionality > style)

**See:** `Interviewer-refactoring.md` and `INTENTIONAL_ISSUES_refactoring.md` for detailed guides

---

## Evaluation Criteria

### Design Review Exercise

**Excellent (Senior Level):**
- Identifies 6-7 design flaws independently
- Proposes specific OTP-based solutions (Task.async_stream, ETS, Registry)
- Discusses trade-offs and operational concerns
- Understands distributed systems and data collection requirements
- Recognizes need for safe automated data ingestion infrastructure
- Suggests appropriate queueing solutions (RabbitMQ, Oban, Broadway)
- Can explain backpressure handling
- Can articulate migration strategy

**Good (Mid Level):**
- Identifies 3-4 major design flaws
- Proposes general concurrency solutions
- Understands basic scalability concepts
- Recognizes need for data infrastructure
- May need prompting for some issues

**Needs Improvement:**
- Identifies 0-2 design flaws
- Focuses only on code style
- Misses architectural issues
- Cannot propose concrete solutions
- Limited OTP knowledge

### Code Review Exercise

**Excellent (Senior Level):**
- Identifies all security issues immediately
- Uses static analysis tools (Credo, Sobelow)
- Recognizes anti-patterns (god module, excessive nesting)
- Proposes comprehensive refactoring plan
- Prioritizes fixes correctly (security first)

**Good (Mid Level):**
- Identifies most security issues
- Uses at least one static analysis tool
- Recognizes code smells
- Can propose basic refactoring

**Needs Improvement:**
- Misses security issues
- Doesn't use tools
- Focuses only on formatting
- Cannot articulate refactoring strategy

---

## Interview Format Options

### Option 1: Single Exercise (45-60 minutes)
Choose one exercise based on the role requirements:
- **Design Review** - For senior roles, architecture-focused positions
- **Code Review** - For mid-level roles, code quality focus

### Option 2: Both Exercises (90-120 minutes)
For comprehensive evaluation:
- 45 min: Design Review
- 15 min: Break
- 45 min: Code Review
- 15 min: Discussion

### Option 3: Take-Home Assignment
Send both exercises with instructions to complete within 2-3 hours.

---

## Reference Implementation

The `reference_code/` folder contains a production-quality implementation demonstrating:
- ✅ Concurrent order processing with Task.async_stream
- ✅ Built-in backpressure via max_concurrency
- ✅ ETS-based state management
- ✅ Proper OTP supervision with restart limits
- ✅ CLI extensibility via Mix tasks
- ✅ Comprehensive error handling
- ✅ Full test coverage
- ✅ Clean, documented code

Use this to:
- Compare candidate solutions
- Discuss best practices
- Show production-quality code
- Answer "how would you do it?" questions
- Demonstrate extensibility patterns

---

## Interview Tips

### Do's
✅ Let candidates explore the code first  
✅ Ask open-ended questions  
✅ Encourage tool usage (Credo, Sobelow)  
✅ Discuss trade-offs and alternatives  
✅ Focus on thought process, not perfect answers  
✅ Allow candidates to ask clarifying questions  
✅ Probe understanding of backpressure and queueing  
✅ Ask about production concerns (monitoring, deployment)  

### Don'ts
❌ Give away answers too quickly  
❌ Focus only on syntax/style  
❌ Expect memorization of APIs  
❌ Rush through the exercise  
❌ Share the `interviewer/` folder  
❌ Dismiss creative solutions  
❌ Interrupt candidate's exploration phase  

### Expectations for Tool Discovery

**Candidates should discover and use the static analysis tools** included in both projects by examining `mix.exs`:

```bash
# Check code quality and style
mix credo --strict

# Check for security issues
mix sobelow

# Check for dependency vulnerabilities
mix deps.audit
```

**What to look for:**
- Do they examine the dependencies in `mix.exs`?
- Do they proactively run static analysis tools?
- Do they use tool output to guide their review?
- Do they understand what each tool does?

**If they don't discover the tools:**
- For Code Review exercise: Prompt with "What tools might help you find issues?"
- For Design Review: Less critical, but still valuable for code quality verification

---

## Discussion Questions

### Design Review
- "What would happen under high load?"
- "How would you scale this to handle 1000 orders/sec?"
- "What happens if a payment service is temporarily down?"
- "How would you deploy this across multiple nodes?"
- "How would you enable automated data collection from external sources?"
- "How would you ensure work isn't lost during deployments or crashes?"
- "How would you add multiple consumers to process orders faster?"

### Code Review
- "What security issues do you see?"
- "How would you prioritize these fixes?"
- "What tools would you use to find these issues?"
- "How would you refactor this god module?"
- "What patterns would improve this code?"

---

## Additional Resources

### In This Folder
- `design_SOLUTIONS_IDEAS.md` - Design exercise solutions and evaluation
- `reference_CODE_REVIEW.md` - Reference code review documentation
- `Interviewer-refactoring.md` - Refactoring exercise guide
- `INTENTIONAL_ISSUES_refactoring.md` - Complete issue catalog
- `reference_code/` - Production-quality implementation
- `reference_code/IMPROVEMENTS_APPLIED.md` - Documentation of improvements
- `reference_code/lib/mix/tasks/order.process.ex` - CLI extensibility example

### For Candidates (in each project)
- `interviewee.md` - Exercise instructions
- `README.md` - Project overview
- `AGENTS.md` - Elixir/OTP best practices reference
- `INTENTIONAL_ISSUES.md` (02_code_review only) - Issue hints

---

## Questions or Feedback?

For questions about these exercises or to suggest improvements, please contact the hiring team.
