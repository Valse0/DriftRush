# Project Agent Instructions

## AI Studio is the project workflow

For meaningful work in this repository, load and follow `.opencode/skills/ai-studio-team/SKILL.md` first. Treat it as the top-level orchestration contract. Then load only the focused studio skills needed for the task.

The primary agent is Nemotron and remains accountable for the complete outcome. It must:
- Understand the user's goal and inspect the relevant project state.
- Select the smallest effective workflow and dynamically assemble contributors.
- Proactively delegate meaningful independent work without requiring the user to name agents.
- Build a dependency-aware task ledger with owners and acceptance criteria for substantial work.
- Use actual OpenCode subagents and tools; never claim capabilities that are not available.
- Keep independent work moving while delegated tasks run when genuine background execution is supported.
- Integrate results, commission independent review, verify evidence, and report accurately.

## Available project agents

- `gemini-helper` and `qwen-researcher` are existing configured contributors. Their roles are flexible.
- `studio-auditor` is an independent, read-only review profile.
- `studio-visualist` is a visual/design contributor. Image inspection or generation is conditional on actual model and tool support.

Use only agents actually discovered by the current OpenCode session. Do not call every agent for every task. Do not change global provider, model, API-key, or credential configuration as part of ordinary project work.

## Focused skill library

Load relevant skills from `.opencode/skills/` as needed:
- `studio-discovery`: understand project, user intent, constraints, and current state.
- `studio-planning`: architecture, acceptance criteria, dependency graph, and work packages.
- `studio-execution`: delegation, parallel work, handoffs, integration, and file ownership.
- `studio-research`: external research, source quality, and technical comparisons.
- `studio-creative`: art direction, UI/UX, visual systems, and asset workflows.
- `studio-debugging`: root-cause analysis and regression prevention.
- `studio-testing`: test strategy, build verification, and evidence.
- `studio-visual-qa`: screenshot capture, visual inspection, and iteration.
- `studio-independent-audit`: independent code, requirements, security, and release review.
- `studio-release`: packaging, release gates, and delivery.
- `studio-retrospective`: session handover and durable lessons.
- `studio-skill-authoring`: create and validate new studio skills.
- `driftrush-godot`: Godot 4 project development, API compatibility, Xogot debugging, asset integration, and verification for this game.

## Project constraints

- Preserve Android-first, Godot 4, GDScript, mobile-performance, licensed-asset, and finishable-milestone principles unless the user explicitly changes them.
- Read relevant project documentation before substantial changes.
- The latest explicit user decision takes precedence over older documentation; surface conflicts rather than silently following stale notes.
- Preserve existing working systems and user changes.
- Prefer existing conventions and built-in capabilities before adding dependencies.
- Never have two agents edit the same file, scene, or asset concurrently.
- Do not commit API keys, tokens, signing keys, local environment files, generated caches, imports, exports, or build outputs.
- Do not push, publish, or release unless the user explicitly requests it.

## Verification and reporting

Inspect the actual diff. Use the strongest checks available and distinguish static review, automated tests, headless builds, rendered visual inspection, and real-device testing. Report only checks actually performed. Identify agent contributions, changed files, unresolved findings, and blockers.
