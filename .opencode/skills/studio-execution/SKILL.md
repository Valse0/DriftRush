---
name: studio-execution
description: Execute a task graph through scoped agent delegation, safe parallel work, sequential handoffs, integration, and bounded correction loops.
compatibility: OpenCode with subagent support
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Execution

Use for substantial implementation or multi-agent production. The orchestrator remains accountable for the whole result.

## Delegation contract
Every assignment includes goal and expected artifact, relevant context and exact paths, read/write permission and single-owner boundary, constraints and non-goals, dependencies, acceptance criteria and verification evidence, and a concise report format.

## Choosing execution topology
- Solo: one clear, low-risk task.
- Parallel: independent research, design, isolated modules, or separate tests with disjoint write boundaries.
- Sequential handoff: one task consumes another's artifact.
- Parallel proposals: independent alternatives for high-impact decisions, followed by orchestrator synthesis.
- Implement + review: implementation by one contributor, independent reviewer by another.
- Implement + test: implementation and separately owned verification.

Use real OpenCode subagent/background capabilities only. If the tool is synchronous, work sequentially and say so. The orchestrator may work on another independent task while children run only if the host genuinely supports it.

## Resource ownership
- Maintain a single writer for each file, scene, asset, branch, or mutable resource.
- Give parallel contributors distinct files or read-only responsibilities.
- For a dependent change, wait for the previous owner to finish and inspect the artifact before reassignment.
- Do not let an agent overwrite uncommitted user changes.
- Inspect the shared worktree and diff before integration; a textual claim of a change is not proof it exists.

## Handoff
A handoff package contains completed artifact paths and commit/branch if applicable, decisions and rationale, interfaces and assumptions, tests/checks with observed results, known defects and unresolved questions, and exact next task with acceptance criteria. The receiver must inspect the artifact.

## Integration
Integrate in dependency order. Resolve conflicts deliberately. Run relevant tests after integration. Ask the independent auditor to review material changes. Track each finding to fixed, accepted with rationale, or unresolved.

## Bounded loops
Use one focused correction pass by default. Escalate after repeated failure by changing the approach, narrowing the task, or choosing a better-suited contributor. Never run an unbounded agent debate or retry loop.

A task is DONE only when acceptance criteria and verification evidence are satisfied. Otherwise report BLOCKED, FAILED, or PARTIAL.