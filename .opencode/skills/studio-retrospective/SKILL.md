---
name: studio-retrospective
description: Close substantial AI Studio sessions with durable decisions, task status, lessons, and a precise continuation handoff.
compatibility: OpenCode
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Retrospective

Use at the end of a substantial session, before a context reset, or when work remains incomplete.

## Record durable value
Capture user goal and continuing constraints, decisions and rationale, completed tasks and evidence, incomplete tasks/blockers/next action, important paths/branches/artifacts, confirmed defects and limitations, and lessons that should change future execution.

Do not save speculative thoughts, raw chain-of-thought, secrets, transient logs, or duplicated chat histories.

## Continuation record
Prefer a concise session record under .ai-studio/runs/<run-id>/handover.md. Put durable project-wide decisions in the appropriate project documentation. Keep temporary screenshots and generated caches out of Git unless they are deliberate project artifacts.

A future session must verify current repository state before continuing; a previous handover may be stale.

## Quality check
The handover should let a fresh agent answer: What is the outcome? What is done and how do we know? What remains? What must not change? What is the single best next action?

Do not claim external model memory or background work persists unless the platform explicitly provides it.