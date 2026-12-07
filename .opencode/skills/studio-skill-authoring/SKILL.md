---
name: studio-skill-authoring
description: Design, write, review, and validate reusable AI Studio skills with clear triggers, bounded workflows, and behavior tests.
compatibility: OpenCode skill system
metadata:
  category: studio-meta
  version: "1.0"
---

# Studio Skill Authoring

Use when creating or changing the AI Studio methodology or a reusable project skill.

## Design principles
- A skill must solve a recurring, recognizable task, not merely restate general advice.
- Give it a clear name, concise trigger description, scope, and prerequisites.
- Put the shortest useful workflow in SKILL.md; move lengthy reference material into separate files only when progressive disclosure is supported and useful.
- State what the skill does not do and which capabilities it requires.
- Avoid hard-coded provider/model assumptions unless the project explicitly depends on them.
- Avoid overlapping responsibilities; define handoff boundaries with neighboring skills.
- Prefer concrete decision rules, inputs, outputs, and acceptance criteria over motivational prose.
- Never copy another project's text wholesale. Learn the underlying method and create original instructions.

## Required structure
Frontmatter (name/description and useful compatibility metadata); trigger conditions and when not to use; required inputs/context; step-by-step workflow; safety/failure behavior; expected deliverable; verification/evaluation criteria.

## Validation
For every new or changed skill, create behavior scenarios:
- A clear in-scope request.
- A borderline request that should not trigger it.
- A missing-tool or unavailable-agent case.
- A conflicting-instructions or user-scope case.
- A failure/recovery case.

Check that the skill leads to intended behavior without unnecessary delegation, questions, or token use. Check cross-references and file paths. Do not mark the skill tested merely because its Markdown parses.

## Maintenance
Keep the library small, composable, and discoverable. Update orchestrator routing and AGENTS.md when adding/removing a top-level skill. Record compatibility assumptions and test the actual OpenCode version before relying on a new runtime feature.