---
name: studio-planning
description: Create implementation-ready architecture, acceptance criteria, dependency-aware task graphs, and scoped work packages before substantial execution.
compatibility: OpenCode
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Planning

Use after discovery when work spans multiple steps, files, disciplines, or meaningful uncertainty.

## Planning rules
- Plan around user-visible outcomes and independently verifiable deliverables.
- Prefer the smallest architecture that meets the requirements.
- Follow existing project conventions; do not redesign unrelated systems.
- Separate reversible implementation choices from product decisions that require user input.
- Identify data flow, interfaces, dependencies, failure cases, and platform constraints.
- Do not add a dependency unless its benefit outweighs maintenance, size, licensing, and compatibility costs.

## Architecture brief
Include goal and non-goals; current architecture and constraints; proposed components and responsibilities; data/control flow and interfaces; alternatives and why rejected; security, privacy, performance, accessibility, and licensing considerations where relevant; risks and fallback.

## Task graph
Each task must contain ID and outcome, owner, exact paths/resources it may read or modify, dependencies, acceptance criteria, verification method and evidence, estimated effort/time budget when useful, and state: BACKLOG, READY, RUNNING, BLOCKED, REVIEW, DONE, or FAILED.

Start only tasks whose dependencies are satisfied. Parallel tasks must have disjoint write boundaries. Use explicit handoffs for dependent tasks.

## Task sizing
- Each task should produce a reviewable artifact or testable behavior.
- Do not split work into meaningless microtasks or combine unrelated deliverables.
- Give implementers exact interfaces and constraints; do not prescribe code that requirements do not determine.

## Plan review
Check that every requirement maps to a task and acceptance criterion; every task has an owner and verification path; file ownership conflicts are absent; integration and test work are budgeted; and scope fits the user's requested time and quality bar.

For a short task, keep the plan in the task ledger rather than creating a large document.