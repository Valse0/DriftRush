# DriftRush

A stylish 2.5D arcade drifting game for Android, built with Unity.

The goal is to deliver a compact but polished arcade racer where drifting is the core skill—not just a car driving around a track.

## Current status

**Foundation stage — no playable build yet.**

- Repository and project structure established.
- Unity version target: **Unity 6.3 LTS (6000.3)**.
- Target platform: Android.
- Art direction: stylized 3D, readable silhouettes, strong color identity, mobile-friendly performance.
- No third-party assets or generated models have been added yet.

## Project structure

- `UnityProject/` — Unity project root.
- `UnityProject/Assets/Scripts/` — gameplay and system code.
- `UnityProject/Assets/Scenes/` — Unity scenes.
- `UnityProject/Assets/Art/` — imported models, materials, textures and environment assets.
- `UnityProject/Assets/Audio/` — sound effects and music.
- `UnityProject/Assets/UI/` — interface assets and UI prefabs.
- `UnityProject/Packages/` — Unity package manifest.
- `UnityProject/ProjectSettings/` — Unity project settings.
- `Documentation/` — design decisions and development workflow.

## Core gameplay direction

1. Automatic acceleration with direct touch steering.
2. Arcade vehicle handling with controllable rear-wheel slip.
3. Drift scoring based on angle, speed, duration and line quality.
4. Combo chains that reward linked, controlled corners.
5. Collisions and loss of control interrupt the combo.

The first playable milestone is deliberately narrow: **one car, one test track, one camera, touch steering and a measurable drift score**.

## Development rules

- Prove the driving feel before producing a large asset library.
- Prefer existing, properly licensed asset packs and dedicated 3D tools over hand-drawing or procedural placeholder art.
- Keep the first release scope small and finishable.
- Do not add multiplayer, progression economies or large car/track catalogs to the initial milestone.
- Keep source files in Git; never commit Unity's generated cache folders.

See [Project Plan](Documentation/PROJECT_PLAN.md) and [Development Workflow](Documentation/DEVELOPMENT_WORKFLOW.md).
