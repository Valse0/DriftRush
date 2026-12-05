# DriftRush — Project Plan

## Product definition
DriftRush is a mobile-first, stylized 3D arcade drift racer. Its primary appeal is controlling a car through linked corners, balancing speed and slip angle while building a score. This is not a simulation game: handling should be immediately understandable, responsive on touchscreens and rewarding to master.

## Target
- Platform: Android first.
- Orientation: landscape.
- Engine: Unity 6.3 LTS (6000.3).
- Visual direction: stylized 3D, readable silhouettes, strong color identity and mobile-conscious performance.
- Camera: elevated 3/4 chase camera with smooth follow, look-ahead and restrained rotation toward the car's travel direction.
- Input: one-finger touch steering; automatic acceleration for the first prototype.

## Core driving loop
1. The car accelerates automatically.
2. The player steers into a corner.
3. At speed, lateral grip is reduced progressively so the rear can slide.
4. The player modulates steering to hold a controlled drift.
5. A clean exit preserves the combo and allows the next corner to extend it.
6. A major collision, spin or leaving the drivable surface breaks the combo.

The handling model must be tuned through device testing. A physically realistic model is not automatically fun on a touchscreen.

## Drift scoring
Reward a controlled drift, not simply the largest possible steering angle. Candidate inputs:
- Drift angle inside a useful range.
- Speed within a useful window.
- Time spent in a stable drift.
- Driving line and distance from track boundaries.
- Smooth transitions between corners.

Clean consecutive drifts extend the chain. A spin, major collision or leaving the track ends it. Exact thresholds and multipliers remain tuning decisions until the first driving prototype exists.

## First playable milestone (MVP)
Required:
- One temporary test car mesh for physics validation only.
- One compact test track with several differently shaped corners.
- Automatic acceleration and touch steering.
- Arcade drift handling with controllable recovery.
- Smooth follow camera.
- Basic speed and drift-state feedback.
- Drift score and combo display.
- Restart flow.
- Android test build.

Acceptance criteria:
- The car completes the test track repeatedly without scripted movement.
- Steering is predictable and responsive.
- The player can intentionally initiate, hold and recover from a drift.
- Scoring rewards controlled drifting and does not reward uncontrolled spinning.
- The camera keeps the car readable without excessive motion.
- The prototype runs on a real Android device at a stable, acceptable frame rate.

The temporary mesh is only for validating mechanics, not final art.

## Deferred until the driving MVP works
- Additional cars and car-specific tuning.
- Drift Score, Time Trial and Free Drive modes.
- Branching routes and intersections.
- Track selection and progression.
- Garage, unlocks and economy.
- Online features and multiplayer.
- Large environment asset sets.

## Art and asset policy
- Final cars and environment should use coherent, quality 3D assets.
- Prefer suitable free/licensed asset packs and dedicated model-generation tools.
- Tripo 3D may be evaluated, but export formats, topology, materials, licensing and mobile optimization must be checked before depending on it.
- Blender cleanup is optional and should be used only when necessary.
- Do not generate a large asset collection before the core driving prototype is validated.
- Do not hand-draw the 3D world in code.

## Technical direction
- Isolate vehicle handling from input, camera, scoring and UI.
- Start by evaluating a custom arcade controller based on Rigidbody forces; do not commit to WheelCollider unless testing shows it is better.
- Put tunable handling values in serializable configuration data.
- Keep the prototype dependency-light.
- Use Unity's built-in touch APIs initially; add packages only when there is a concrete need.

## Milestone sequence
1. Repository and Unity project foundation.
2. Confirm a usable Unity Editor/build environment and create a valid starter scene.
3. Build car movement and camera test.
4. Tune drift initiation, sustain and recovery on a real phone.
5. Add scoring, combo and minimal HUD.
6. Validate Android performance.
7. Begin final art and content production.
