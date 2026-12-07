---
name: studio-visual-qa
description: Validate rendered interfaces and game visuals using real screenshots, structured visual criteria, issue tracking, and correction cycles.
compatibility: OpenCode with screenshot capture and image inspection capabilities
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Visual QA

Use when the task has a visual acceptance requirement. Source code alone cannot prove rendered quality.

## Capability check
Establish which runtime/device can launch the product, which tool can capture the screen, whether the reviewer can receive image input, and where evidence can be stored safely. If any answer is no, state the gap and use the strongest available alternative. Never fabricate a screenshot or visual inspection.

## Capture plan
Capture relevant screens/states, not arbitrary screenshots:
- Target viewport, orientation, resolution, and scale.
- Initial, normal, loading, empty, error, selected, disabled, and transition states as applicable.
- Representative gameplay or interaction states.
- Screens affected by the change and key regression screens.

## Inspection checklist
Review layout/hierarchy; alignment, spacing, clipping, overflow, and safe areas; typography, readability, contrast, and color consistency; asset quality, resolution, scaling, and cohesion; interaction affordances and feedback; animation smoothness when observable; device/orientation behavior; accessibility and touch-target usability.

## Findings
For each issue record severity, screenshot reference, exact location, expected result, observed result, and smallest correction. Separate objective defects from subjective preferences.

## Iteration
Capture baseline when useful; inspect and prioritize; assign one owner per affected resource; apply focused corrections; capture the same state again; compare before/after and run relevant functional tests.

A visual QA pass requires actual rendered evidence inspected by a capable reviewer. If only source files or mockups were reviewed, report "design/source review only" rather than "visual QA passed."