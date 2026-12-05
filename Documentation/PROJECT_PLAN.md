# DriftRush — Project Plan

## Product definition

DriftRush is a mobile-first, stylized 3D arcade drift racer. Its primary appeal is linking controlled drifts through corners while balancing speed and slip angle. This is an arcade game, not a simulation: handling must be immediately understandable, responsive to touch and rewarding to master.

## Locked product direction

- Platform: Android first.
- Orientation: landscape.
- Engine: Godot 4.x.
- Language: GDScript.
- Initial renderer: Compatibility (Godot 4's OpenGL-based renderer) for the broadest practical Android baseline. Reconsider only after checking the actual target device and measuring a real limitation.
- Visual direction: stylized 3D, readable silhouettes, coherent materials, strong color identity and mobile-conscious performance.
- Camera: elevated 3/4 chase camera; smooth delayed follow, look-ahead and restrained rotation toward the car's travel direction.
- Input: one-finger steering; automatic acceleration in the first prototype.
- Core interaction: controlled drifting, recovery and score/combo feedback.

## Core driving loop

1. The car accelerates automatically.
2. The player steers into a corner.
3. At speed, lateral grip is reduced progressively so the rear can slide.
4. The player modulates steering to hold a controlled drift.
5. A clean exit preserves the combo and allows the next corner to extend it.
6. A major collision, spin or leaving the drivable surface breaks the combo.

The handling model must be tuned on a real phone. Physical realism is not the goal; readable and repeatable control is.

## Drift scoring

Reward a controlled drift, not simply the largest steering angle. Candidate inputs:
- Drift angle inside a useful range.
- Speed within a useful window.
- Time spent in a stable drift.
- Driving line and distance from track boundaries.
- Smooth transitions between corners.

Clean consecutive drifts extend the chain. A spin, major collision or leaving the track ends it. Exact thresholds and multipliers remain tuning decisions until the driving prototype exists.

## First playable milestone (MVP)

Required:
- One temporary test car mesh for physics validation only.
- One compact test track with several differently shaped corners.
- Automatic acceleration and one-finger touch steering.
- Arcade drift handling with controllable recovery.
- Smooth 3/4 follow camera.
- Basic speed and drift-state feedback.
- Drift score and combo display.
- Restart flow.
- A runnable Android build.

Acceptance criteria:
- The car completes the test track repeatedly without scripted movement.
- Steering is predictable and responsive.
- The player can intentionally initiate, hold and recover from a drift.
- Scoring rewards controlled drifting and does not reward uncontrolled spinning.
- The camera keeps the car readable without excessive motion.
- The prototype runs on a real Android device at a stable, acceptable frame rate.

The temporary mesh is only for validating mechanics, not final art.

## Compact release scope after the driving MVP

- Three modes: Drift Score, Time Trial and Free Drive.
- Three cars with distinct handling characteristics.
- One polished primary track, with additional track content deferred unless the MVP is complete and stable.

Not planned for the initial release: multiplayer, progression economy, large car/track catalogs or live-service systems.

## Art and asset policy

- Design the hero car first, then the track visual language and environment kit.
- Review the concept and silhouette before generating/exporting the 3D model.
- Prefer coherent, quality 3D assets and properly licensed packs.
- A 3D generation service such as Tripo or Meshy may be evaluated for the car and selected props; inspect topology, scale, materials, texture size, licensing and mobile performance before integration.
- Blender is an optional cleanup/conversion tool, not a mandatory extra stage.
- Do not create a large asset collection before the driving prototype is validated.
- Do not hand-draw the 3D world in code.

## Technical architecture

Keep the project deliberately small and separated by responsibility:

- **Vehicle** — arcade movement, grip, slip angle and recovery.
- **Input** — touch steering abstraction; keyboard input may exist only for desktop testing.
- **Camera** — follow, damping, look-ahead and turn response.
- **Track** — drivable surface, boundaries and collision.
- **Scoring** — drift state, score calculation and combo lifecycle.
- **HUD** — speed, score, combo and minimal touch feedback.
- **Game flow** — start, restart and mode selection.

Use GDScript and built-in Godot nodes/resources first. Keep tuning values in exported properties or small Resources so handling can be adjusted without rewriting logic. Avoid plugins and elaborate dependency injection.

## Milestone sequence

1. Convert the repository foundation to Godot and verify the actual Android/Ubuntu toolchain.
2. Produce and review the hero car concept/model and a compact track visual target.
3. Build a greybox driving scene with one car, one track and the 3/4 camera.
4. Tune drift initiation, sustain and recovery on a real phone.
5. Add scoring, combo and minimal HUD.
6. Validate Android performance and touch behavior.
7. Integrate final-quality car and track assets.
8. Add the three planned modes and the remaining two cars only after the core loop is stable.
