---
name: studio-debugging
description: Diagnose defects through reproduction, evidence collection, root-cause isolation, minimal fixes, and regression prevention.
compatibility: OpenCode
metadata:
  category: studio-workflow
  version: "1.0"
---

# Studio Debugging

Use when behavior is broken, flaky, slow, visually incorrect, or inconsistent with requirements.

## Root-cause protocol
1. Define expected vs observed behavior, affected environment, severity, and user impact.
2. Reproduce the smallest reliable failure. Capture logs, errors, screenshots, or relevant state.
3. Trace from symptom to responsible component, data, event, or dependency.
4. List plausible causes and evidence that would distinguish them.
5. Test one hypothesis at a time; avoid speculative edits changing several variables.
6. Identify root cause; do not confuse symptom location with cause.
7. Apply the smallest safe fix and preserve unrelated behavior.
8. Repeat the reproduction, run regression checks, and inspect side effects.

## Rules
- Do not start by rewriting the subsystem.
- Do not suppress errors, weaken assertions, or delete failing tests to create a green result.
- Do not report a fix until the original failure is shown to be resolved.
- If the failure cannot be reproduced, label diagnosis provisional and state missing evidence.
- After two unproductive attempts, change the hypothesis or tool, not merely the wording of the same attempt.

## Deliverable
Record reproduction, evidence, root cause or uncertainty, exact changes, verification results, regression risk, and follow-up work.