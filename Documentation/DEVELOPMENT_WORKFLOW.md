# Development Workflow

## Current constraint
The project is being prepared without a personal desktop computer. Android devices with Termux/Ubuntu and cloud services are available for source editing and repository operations.

**Important:** Termux/Ubuntu on Android is not a supported Unity Editor environment. Unity 6.3 Editor's supported Linux environment requires a native x64 desktop/workstation setup. Unity states that Editor use in emulation, containers and compatibility layers is unsupported.

Official reference: https://docs.unity.com/en-us/engine/6000.3/manual/get-started/install-and-upgrade/getting-started-installing-unity/system-requirements

## Roles
- **Termux + Ubuntu:** Git, Gemini CLI, source editing, scripts, JSON and documentation.
- **GitHub:** canonical source of truth and change history.
- **ChatGPT:** architecture review, code review, debugging and task planning.
- **Cloud x64 build machine:** potential Unity batch-mode validation and Android builds, if a suitable machine and licensing setup are available.
- **Android phone:** real-device testing of APK builds.

Gemini CLI is an external coding assistant, not a Unity component. It edits project files; Unity consumes those files.

## Safe working loop
1. Pull the latest `main` branch before editing.
2. Make one focused change at a time.
3. Check C# syntax and JSON formatting where possible.
4. Commit and push the change.
5. Review the diff and project structure before starting the next feature.
6. Once a Unity Editor environment is available, open the project and validate it in the Editor.
7. Build and test on a real Android device before treating a gameplay milestone as complete.

## Unity project rules
- Keep the Unity project under `UnityProject/`.
- Commit `.meta` files after Unity creates them.
- Do not commit `Library/`, `Temp/`, `Obj/`, `Builds/` or `UserSettings/`.
- Do not commit signing keys, passwords, API keys or local environment files.
- Avoid adding packages until the project needs them.
- Do not claim a scene, build or gameplay feature is verified unless it has actually been opened, built or tested in Unity.

## Build environment gate
Before relying on cloud builds, verify:
- Native x86-64 Linux or Windows environment supported by the chosen Unity Editor version.
- Enough RAM, disk space and build time.
- Unity license activation suitable for unattended/batch use.
- Android SDK, NDK and JDK versions supported by that Unity release.
- A secure way to store credentials and signing material.

Do not set up a complex cloud pipeline until a minimal Unity project has been successfully opened and built once.
