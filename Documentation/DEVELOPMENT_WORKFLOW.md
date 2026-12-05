# Development Workflow

## Working environment

The intended low-friction setup is an Android phone running Termux with Ubuntu (proot), controlled remotely from the iPhone through Termius/SSH.

- **Termux + Ubuntu:** Git, Godot command-line/headless checks, GDScript/source editing and the chosen coding agent.
- **GitHub:** canonical source of truth and change history.
- **Codex or Gemini CLI:** edits project files from concise, scoped tasks. Do not build a large custom automation framework.
- **ChatGPT:** architecture decisions, task prompts, code review, visual critique and debugging.
- **Godot Android Editor / a rendered Android build:** visual inspection on the phone.
- **Real Android device:** final touch, performance and compatibility testing.

Gemini CLI is an external coding agent, not a Godot plugin. It edits files; Godot imports, runs and exports the project.

## Important environment constraint

Do not assume that a Linux Godot binary will run in the Ubuntu proot just because Ubuntu itself starts. The phone is ARM64, while available Godot Linux builds and their dependencies must match the actual CPU architecture and userspace. Verify the binary architecture and a minimal launch before designing the workflow around it.

Also distinguish the Godot Android Editor APK from the Linux headless executable:
- The Android Editor APK is the practical visual editor/runtime route on the phone.
- The Linux Godot executable, if a compatible build runs in Ubuntu, is for command-line import, validation and export.
- Headless mode is not a visual preview; it cannot replace rendered inspection.

Do not introduce X11/VNC, a remote desktop, containers or a custom server unless the simple phone-editor + CLI workflow proves insufficient.

## Minimal visual-review loop

1. The agent changes a small, clearly scoped part of the project.
2. Run Godot's headless editor/import check when the matching executable is available.
3. Open the same project in the Godot Android Editor, or run the exported Android build, and render the scene.
4. Capture actual screenshots (and short clips when motion/camera matters).
5. Review those rendered results for composition, camera framing, silhouette readability, contrast, lighting, materials, scale, clipping, UI hierarchy and visible defects.
6. Make one focused correction pass, then capture again.

Never judge the final look from source code alone. Code can reveal likely problems, but visual claims must be based on actual rendered frames. A screenshot is enough for static composition; camera smoothing, drift readability and effects require a short moving capture.

## Coding-agent workflow

- Keep tasks small and explicit; avoid a large autonomous multi-agent pipeline.
- The agent may edit files and run checks, but should not silently expand the product scope.
- Ask it to report changed files, commands run, test results and unresolved issues.
- Do not accept "looks good" as proof without a rendered screenshot or device run.
- Keep ChatGPT's architecture decisions and the project plan as the source of truth; do not let an agent invent new game systems.

## Git rules

- Pull the latest `main` before editing.
- Make one focused change at a time.
- Review the diff before committing.
- Never commit API keys, credentials, signing keys or local environment files.
- Do not commit Godot's generated `.godot/` cache, exported builds or temporary captures.
- Keep source assets and project files in Git; use Git LFS only if actual large binary assets make it necessary.

## Verification levels

1. **Static/source review:** inspect scene files, scripts, resource references and project settings. This is not a visual test.
2. **Headless validation:** import/parse and run automated checks where supported. This is not proof of rendering or touch behavior.
3. **Rendered visual review:** inspect screenshots or clips from the Android Editor/runtime.
4. **Device acceptance:** test touch control, camera, frame rate, thermals and stability on the target phone.

State clearly which level has actually passed. Do not call a feature complete based only on source review.

## First environment check

Before adding gameplay code, establish only these facts:
- Android phone CPU architecture and Android version.
- Whether the installed Godot Android Editor opens a project successfully.
- Whether a matching Godot Linux executable exists and launches in Ubuntu proot.
- Whether a minimal project can be imported headlessly and then rendered in the Android Editor/runtime.

If the Linux executable is incompatible, keep Git/source editing in Ubuntu and use the Android Editor APK for importing, running and exporting. Do not spend time forcing an unsupported Linux GUI setup.
