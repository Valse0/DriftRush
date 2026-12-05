# DriftRush

A mobile-first, stylized 3D arcade drifting game for Android, built with **Godot 4**.

The core skill is linking controlled drifts through corners. The game should feel responsive and readable on a phone, with a polished elevated 3/4 camera and a deliberately compact first release.

## Current status

**Foundation stage — no playable build yet.**

- Engine: Godot 4.x.
- Language: GDScript.
- Target: Android first; landscape orientation.
- Rendering: Compatibility renderer as the initial baseline for broad Android support. Re-evaluate only if a target device demonstrates a concrete need for the Mobile renderer.
- Art direction: stylized 3D, strong color identity, readable silhouettes and mobile-conscious performance.
- Asset workflow: create and review the hero car and track assets before integrating them; prefer suitable licensed assets and dedicated 3D generation tools over hand-drawn placeholders.
- No final third-party assets have been committed yet.

## Repository structure

- `GodotProject/` — Godot project root.
- `GodotProject/Scenes/` — gameplay, track and UI scenes.
- `GodotProject/Scripts/` — GDScript systems.
- `GodotProject/Assets/Vehicles/` — car models and related resources.
- `GodotProject/Assets/Tracks/` — track meshes, barriers and environment.
- `GodotProject/Assets/Materials/` — materials and shaders.
- `GodotProject/Assets/Effects/` — tire smoke, skid marks and effects.
- `GodotProject/Assets/UI/` — interface graphics and fonts.
- `GodotProject/Audio/` — sound effects and music.
- `Documentation/` — product decisions and development workflow.

## Core gameplay direction

1. Automatic acceleration for the initial driving prototype.
2. One-finger touch steering.
3. Arcade handling with controllable rear-wheel slip and recovery.
4. Drift scoring based on angle, speed, duration and line quality.
5. Combo chains reward linked, controlled corners.
6. Major collisions, spins or leaving the drivable surface interrupt the combo.

The first playable milestone stays narrow: **one car, one test track, one camera, touch steering and a measurable drift score**.

The intended compact release scope, after the driving loop is proven, is three modes (Drift Score, Time Trial and Free Drive) and three cars with distinct handling characteristics. No multiplayer, progression economy or large content catalog is planned for the initial release.

## Development principles

- Prove the driving feel and camera before producing a large asset library.
- Keep the first milestone finishable; do not add features before the current milestone works.
- Prefer ready-made, properly licensed assets and dedicated 3D tools. Do not hand-draw the 3D world in code.
- Keep the project dependency-light; use GDScript and built-in Godot features unless a concrete need justifies a plugin.
- Do not claim a visual or gameplay feature is verified without a rendered run or a real-device test.
- Keep generated Godot cache and build outputs out of Git.

See [Project Plan](Documentation/PROJECT_PLAN.md) and [Development Workflow](Documentation/DEVELOPMENT_WORKFLOW.md).
