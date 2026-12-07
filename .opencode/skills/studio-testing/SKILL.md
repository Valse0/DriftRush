---
name: studio-testing
description: Design and execute proportionate automated tests, static checks, builds, and platform verification with truthful evidence reporting.
compatibility: OpenCode with project test/build tools
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Testing

Use when implementing or changing behavior, fixing defects, preparing a build, or validating a deliverable.

## Test strategy
Choose checks based on risk and observable behavior: unit tests for isolated logic, integration tests for component boundaries, end-to-end tests for critical journeys, static checks for syntax/types/formatting, build/export checks for packaging, and manual acceptance where automation cannot cover behavior.

Use test-first development when expected behavior can be expressed as a test. Do not force it onto visual exploration or asset selection.

## Test design
- Test user-visible behavior and edge cases, not implementation trivia.
- Include failure, empty, loading, permission, offline, and recovery states when relevant.
- Preserve existing tests and add regression coverage for confirmed defects.
- Avoid flaky timing assumptions; use deterministic conditions and bounded waits.
- Never weaken a test simply because the implementation fails.

## Godot guidance
- Confirm the project's actual Godot version and renderer.
- Use available headless editor/project validation and automated tests where supported.
- Separate script parse/import checks from actual gameplay behavior.
- Verify Android export configuration and build only when required SDK/export templates exist.
- Distinguish desktop/headless results from Android device results.

## Evidence levels
Report each separately: static inspection; lint/type/format validation; automated tests; headless runtime/build; rendered UI/gameplay inspection; real-device acceptance.

For every check record command/tool, observed result, and limitations. Never invent a green check or imply that a build ran when it did not.