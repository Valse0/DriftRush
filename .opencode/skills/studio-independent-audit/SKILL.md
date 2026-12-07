---
name: studio-independent-audit
description: Perform an independent, evidence-based audit of requirements, code, architecture, security, performance, visuals, and release readiness.
compatibility: OpenCode with read access to project artifacts
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Independent Audit

Use after meaningful implementation, before accepting a milestone, or before release. The auditor should not be the author of the changes under review.

## Independence
- Start from the original request, acceptance criteria, project instructions, and actual diff.
- Do not rely on the implementer's summary as source of truth.
- Prefer read-only inspection. Request permission for any command that may mutate state.
- Do not fix findings yourself unless the orchestrator explicitly reassigns the task after the audit is recorded.

## Audit dimensions
Select relevant dimensions: requirement/scope compliance, functional correctness and edge cases, architecture/maintainability, security/privacy/secrets, performance/resource use, platform compatibility, accessibility/usability, visual quality, asset provenance/license compliance, test quality, and release/package integrity.

## Finding severity
- Critical: data loss, security compromise, unusable core product, or release-blocking failure.
- High: major requirement failure, severe regression, or significant platform defect.
- Medium: material defect with workaround or limited scope.
- Low: minor defect or polish issue.
- Observation: non-blocking improvement or residual risk.

Every finding must include evidence, location, impact, and an actionable correction. Do not inflate severity to force a change.

## Verdict
- PASS — no blocking findings; required evidence exists.
- PASS WITH CONDITIONS — accepted with explicit non-blocking follow-ups.
- FAIL — at least one blocking finding remains.
- NOT VERIFIABLE — required environment, artifacts, or evidence are unavailable.

A clean static review is not a runtime test. A successful build is not proof of visual quality. A screenshot is not proof of functional behavior. State exactly what was verified.