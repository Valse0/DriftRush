# AI Studio Architecture

## Purpose

AI Studio is a reusable, project-local operating system for multi-agent product development. It combines a central orchestrator, dynamically selected contributors, focused workflow skills, dependency-aware task tracking, independent quality gates, evidence capture, and session handover.

It is inspired by general principles of modular agentic workflows and disciplined software engineering. It is an original project-specific design, not a copy of another skill framework.

## Components

### Orchestrator
Nemotron is accountable for the user outcome, workflow selection, task graph, delegation, integration, final decisions, verification, and reporting.

### Contributors
- Existing configured contributors: gemini-helper and qwen-researcher.
- Project profiles: studio-auditor and studio-visualist.
- Roles are assigned per task. Names describe default capability, not exclusive job boundaries.
- Model and tool capability must be checked before assigning modality-specific work.

### Skill library
Focused skills are stored in .opencode/skills/<skill-id>/SKILL.md. The top-level ai-studio-team skill routes work to the focused skills. Skills are loaded selectively rather than all at once.

### Task graph
Substantial work is tracked with task IDs, owners, dependencies, write boundaries, acceptance criteria, verification evidence, and explicit states. Only ready tasks may start.

### Quality gates
The author and approver are separated for material changes. Requirements, code, security, performance, visual quality, tests, and release readiness are reviewed according to risk.

### Evidence and continuity
Session records may be stored in .ai-studio/runs/<run-id>/. Temporary evidence should remain out of Git unless it is a deliberate project artifact. Durable decisions belong in project documentation.

## Execution modes
- Quick: direct execution for small, clear tasks.
- Standard: brief plan, selective delegation, tests, independent review.
- Deep: discovery, alternatives, task graph, staged implementation and review.
- Studio Session: time-boxed autonomous work with explicit time reserved for audit, correction, verification, and handover.

A requested duration is a work budget, not a promise that the host will remain active for that exact wall-clock interval. Actual background execution and timers depend on the installed OpenCode version and available tools.

## Safety boundaries
- One writer per mutable file/resource at a time.
- No claims of parallelism unless the host actually runs parallel tasks.
- No fabricated builds, tests, screenshots, or device checks.
- No provider/API-key changes during ordinary project work.
- No push, publication, deployment promotion, or store submission without explicit authorization.
- Preserve user changes and project scope.
- Use the smallest effective team and avoid redundant model calls.

## Capability boundaries

The skill system does not itself provide new model providers or API credits, image generation/editing, browser automation/screenshot capture, Godot runtime/device access, persistent memory outside recorded files, or guaranteed continuous one-hour execution. Those capabilities must come from actual configured agents, MCP tools, local applications, devices, and host runtime.

## Operational test plan

After pulling the changes into the user's OpenCode environment:
1. Confirm AGENTS.md is loaded from the repository root.
2. Confirm the main and focused skills are discoverable.
3. Confirm the two project agent profiles appear in the agent list.
4. Ask Nemotron to classify a small task and justify the minimum team shape.
5. Run a small independent research + implementation task and verify actual background/parallel behavior.
6. Ask studio-auditor to review a harmless diff and confirm it cannot edit files.
7. Ask studio-visualist to inspect an actual screenshot if image input is supported; otherwise confirm it reports the limitation.
8. Run a small test/build and inspect the resulting evidence.
9. Verify that a handover can be resumed in a fresh session.

Do not claim runtime compatibility until these checks pass on the installed OpenCode version.
