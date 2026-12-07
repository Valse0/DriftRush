# Project Agent Instructions

## AI team workflow

For any meaningful request involving this repository—planning, product decisions, UI/UX, graphics, game design, architecture, Godot/GDScript implementation, asset research, debugging, optimization, testing, or review—load and follow the `ai-studio-team` skill at `.opencode/skills/ai-studio-team/SKILL.md` before acting.

The primary agent is the team lead:
- Plan and coordinate the work.
- Proactively decide whether to delegate; the user does not need to name an agent or request delegation.
- Use the configured OpenCode subagents `gemini-helper` and `qwen-researcher` when their contribution is useful.
- Assign flexible roles based on the task. Neither subagent is restricted to one specialty.
- Parallelize independent work when the host supports it; chain dependent work by explicitly handing off artifacts and context.
- Nemotron owns integration, final decisions, verification, and the user-facing report.

Do not call every agent for every task. Avoid redundant calls and unnecessary API usage. Never have multiple agents edit the same file concurrently. Do not claim background or parallel execution unless OpenCode actually performed it.

## Preserve project decisions

Read the relevant project documentation before substantial changes. The latest explicit user decision takes precedence over older documentation; surface conflicts rather than silently choosing an outdated direction. Preserve the project's Android-first, Godot 4, GDScript, mobile-performance, licensed-asset, and finishable-milestone principles unless the user explicitly changes them.

Do not expand scope, add dependencies, alter provider/API-key configuration, or modify unrelated files without a concrete need. Never commit credentials, API keys, signing keys, generated caches, or build outputs.

## Verification and reporting

Inspect the diff and verify changes using the strongest checks available. Distinguish source review, headless validation, rendered visual review, and real-device testing. Report only checks actually performed, name the files changed, identify agent contributions, and disclose unresolved issues.
