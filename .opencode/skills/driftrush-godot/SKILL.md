---
name: driftrush-godot
description: Develop, debug, and verify the DriftRush Godot project with its Android-first scope and Xogot-on-iOS editing constraints. Use for any code, scene, physics, camera, asset integration, or runtime issue in this repository.
compatibility: OpenCode with repository access; Godot/Xogot-specific checks depend on available tools.
metadata:
  category: project-specific
  engine: Godot
  project: DriftRush
---

# DriftRush Godot Project Skill

## Purpose and trigger

Use this skill for changes or diagnosis involving `GodotProject/`, GDScript, scenes, resources, vehicle physics, camera behavior, tracks, assets, imports, or Xogot runtime errors.

Do not use it for unrelated repository administration or general questions about Godot that do not involve this project.

## Project baseline

- Project: DriftRush, a mobile-first stylized 3D arcade drifting game.
- Engine: Godot 4.x. Read `GodotProject/project.godot` and project documentation to establish the exact configured version and renderer; never infer a minor version from memory.
- Target: Android first; landscape orientation.
- Language: GDScript.
- Initial playable milestone: one car, one test track, one camera, touch steering, and measurable drift score.
- Keep scope finishable. Do not add modes, progression, online features, or content systems before the current milestone works.
- Prefer suitable, licensed, ready-made assets and dedicated asset tools over crude code-drawn placeholders.
- Preserve working systems and the current project architecture unless evidence justifies a change.

## Required context before substantial changes

1. Read `AGENTS.md` and the AI Studio orchestration skill.
2. Read the relevant focused skills, especially `studio-debugging`, `studio-testing`, and `studio-creative` when applicable.
3. Inspect the actual project files and current Git diff before editing.
4. Read the relevant project docs, including `Documentation/PROJECT_PLAN.md` and `Documentation/DEVELOPMENT_WORKFLOW.md`, when the task affects scope or workflow.
5. Confirm the exact Godot version from project configuration, CI configuration, or an explicit runtime report. Check Xogot's supported engine/API behavior separately where relevant.

For a trivial, isolated change, keep this inspection proportionate; do not turn it into a ceremony.

## Godot API and compatibility rules

- Verify every uncertain engine class, property, method, signal, enum, and resource field against documentation for the project's exact Godot version before writing it.
- Prefer the official class reference and versioned documentation. Do not rely on memory, snippets for another Godot release, or autocomplete assumptions.
- Check both script assignments and serialized scene/resource properties. A property can be invalid in a `.gd` script, `.tscn`, or `.tres`.
- When an API mismatch is reported, search the whole project for every occurrence of the invalid identifier and related aliases before fixing it.
- Do not replace a property with a guessed synonym. Confirm the replacement's owner class, type, units, valid range, and version availability.
- Confirm node paths against the actual scene hierarchy. Distinguish local and global transforms, and account for whether a node is already inside the scene tree.
- Avoid relying on runtime-only values or methods that the relevant Godot class does not expose.
- Keep exported resource fields, `.tres` values, and scene overrides synchronized when a property is renamed or split.
- Do not silence errors with broad `has_method` checks, `set()`, or fallback values unless the fallback is intentional and tested.

## Xogot-on-iOS constraints

- Treat Xogot as the user's actual editing and runtime environment; a desktop Godot result is useful evidence but does not prove Xogot compatibility.
- Do not ask the user for screenshots. Diagnose from repository files, logs, error text already supplied, diffs, and automated checks.
- The user does not need APK builds for routine iteration. Do not create APKs or request Android device testing unless explicitly requested.
- If Xogot reports an error, identify the exact failing expression/property and trace it to the repository source before proposing changes.
- Do not claim a gray screen, rendering problem, or gameplay defect is fixed until the user confirms the result in Xogot or equivalent direct runtime evidence is available.
- If a feature cannot be validated in Xogot from available tools, state exactly what was validated and what remains unverified.


## Runtime version matrix and log triage

- Treat the engine version printed by the user's actual Xogot runtime as authoritative for that test. Record the full version/build string (for example, Xogot may bundle a newer Godot minor release than CI).
- Compare the Xogot runtime version with the version pinned in CI and the version configured/documented by the project. Never describe a CI pass on one minor release as proof of compatibility with another.
- When the versions differ, verify affected APIs and serialized resources against both versions. Prefer testing with the same engine minor version as the user's runtime when a matching executable is available; otherwise state the compatibility gap explicitly.
- Preserve and classify every relevant log entry before changing code:
  - **Errors:** trace to the exact script, scene, resource, node, and call site. For transform/tree errors such as `get_global_transform` with `!is_inside_tree()`, search for every global-transform read/write during initialization and determine which node is not yet in the tree. Fix the lifecycle/order issue; changing one known `global_position` assignment does not prove all such causes are gone.
  - **Warnings:** do not dismiss them as harmless without checking their source. Resolve stale engine-version properties/resources (for example, legacy Godot 3 material parameters) and code-quality warnings introduced or touched by the change. Remove genuinely unused declarations or rename intentionally unused parameters with a leading underscore; avoid unrelated mass cleanup.
  - **Hardware/renderer notices:** record unsupported formats and fallback conversions (for example, RGBAFloat converted to RGBAHalf). Determine whether they affect correctness, memory, import time, or performance before deciding whether action is needed.
  - **Performance samples:** do not infer a root cause from FPS numbers alone. Capture a repeatable baseline in the same scene/device/runtime, identify whether the bottleneck is CPU, GPU, physics, rendering, or asset import, then change one relevant factor and compare under the same conditions.
- Treat intermittent low FPS as a separate issue from rendering correctness. Do not attribute it to a recent commit without a controlled comparison or profiler/log evidence.
- After a fix, repeat the same runtime action and inspect the new log. A fix is not verified merely because the original error line was edited or no longer appears in a different test path.
- When the user supplies logs, use them as primary evidence. Do not ask for screenshots when the failure can be diagnosed from source, logs, automated checks, or runtime instrumentation.

## Change ownership and regression discipline

- Before assigning responsibility for a defect, inspect the exact current line, its introducing commit, and subsequent edits with Git history/blame. Distinguish pre-existing code, code changed by the current task, and code newly introduced by the assistant.
- If assistant-authored code causes or contributes to a regression, state that plainly, identify the change, and fix it on the existing active branch. Do not deflect by calling it merely a project warning.
- Before reporting a task complete, inspect the final diff and run a targeted search for related invalid properties, unused declarations, shadowed base-class members, stale material parameters, and initialization-time global transform access.
- Do not optimize away warnings by hiding diagnostics or broadly suppressing warnings. Prefer correcting the source. Any intentional remaining warning must be explained in the task report.

## Debugging workflow

1. State expected behavior and the exact observed error or symptom.
2. Reproduce with the smallest available project-level check; preserve the original error text.
3. Locate all relevant definitions, assignments, scene overrides, and call sites.
4. Form a small set of testable root-cause hypotheses.
5. Validate the suspected API/scene behavior before editing.
6. Make the smallest targeted correction. Do not rewrite unrelated systems.
7. Search again for stale or invalid references across scripts, scenes, and resources.
8. Run the strongest available regression checks and inspect the final diff.
9. If two focused attempts do not advance the diagnosis, change the hypothesis or verification method rather than repeating the same approach.

Never attribute a line to the assistant, user, or another contributor without checking Git history (for example, blame or the introducing commit). Distinguish “the invalid code exists” from “who introduced it.”

## Asset integration

When asset archives are present:

1. Inventory archive names, folder structure, formats, sizes, and license information before extraction.
2. Preview and assess visual quality, technical compatibility, scale, topology, materials, and mobile suitability.
3. Select only assets that serve the current milestone.
4. Extract only required files into the established project asset directories.
5. Integrate assets into real scenes/resources and verify import settings and references.
6. Avoid blind bulk extraction, duplicate assets, unlicensed content, and placeholder substitutions presented as finished art.

## Verification and evidence

Use the strongest available checks, in this order where applicable:

1. Static diff and source inspection.
2. Godot editor/headless import and parse checks using the configured engine version.
3. Automated tests and headless scene/runtime smoke tests.
4. Rendered visual inspection.
5. Xogot confirmation by the user.

Report each level separately. CI passing does not prove the game renders correctly in Xogot. A successful import does not prove physics, input, camera, or visual quality. Do not report a test as passed unless its actual output was inspected.

For CI failures, inspect job logs and relevant error lines; do not rely only on a green/red summary. Do not add APK export work to routine verification just because an existing workflow happens to export one.

## Git and collaboration rules

- Never edit `main` directly.
- Keep one active development branch. Reuse the existing active branch for follow-up fixes; do not create a new branch for every small correction.
- Before creating a branch, inspect open PRs and current branches if the available GitHub tools support it.
- Keep one coherent PR for the work and avoid redundant or abandoned branches.
- Do not merge a PR unless the user explicitly asks for the merge.
- Preserve user changes. Fetch current file content/SHA before updates and make sequential writes to the same path.
- Keep commits focused and use descriptive messages.
- Never commit secrets, API keys, signing material, local environment files, generated caches, imports, exports, APKs, or build outputs.

## Expected task report

For each meaningful change, report briefly:
- Root cause or implementation reason.
- Exact files changed.
- Commit/PR and branch details when applicable.
- Checks actually run and their observed results.
- What remains unverified in Xogot or on a real device.

Do not claim completion based only on a code edit.