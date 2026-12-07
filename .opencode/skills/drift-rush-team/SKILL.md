---
name: drift-rush-team
description: DriftRush game development team coordination skill. Orchestrates Nemotron (lead), Gemini 3.5 Flash Lite (code review/QA), and Qwen 3.8 27B (research/alternatives) as a coordinated game dev team.
version: 1.0.0
author: DriftRush Team
---

# DriftRush Team Coordination Skill

This skill defines how the three AI agents work together as a coordinated game development team for the DriftRush project.

## Team Structure

| Agent | Model | Role | Responsibilities |
|-------|-------|------|------------------|
| **Nemotron (Primary)** | `nvidia/nvidia/nemotron-3-ultra-550b-a55b` | **Project Lead / Architect** | Task delegation, architectural decisions, main implementation, final approval |
| **Gemini Helper** | `google/gemini-3.5-flash-lite` | **Code Review / QA** | Code review, bug detection, quality control, post-implementation review |
| **Qwen Researcher** | `groq/qwen/qwen3.8-27b` | **Research / Alternatives** | Godot documentation research, technical analysis, alternative solutions |

## Working Rules

### 1. Nemotron as Coordinator
- All task delegation flows through Nemotron
- Makes final architectural and implementation decisions
- Coordinates parallel work between Gemini and Qwen
- Reviews and synthesizes subagent recommendations

### 2. Efficient Subagent Usage
- **Do NOT** spawn subagents for trivial tasks (single file reads, simple questions)
- **DO** spawn for: code reviews, research tasks, alternative analysis, bug investigation
- Batch related questions into single subagent calls
- Reuse subagent sessions for follow-up questions

### 3. Research-First Approach
- For technical uncertainties: spawn Qwen for research first
- For Godot/GDScript specifics: Qwen searches docs, examples, best practices
- For architecture decisions: Get Qwen alternatives, Gemini review, Nemotron decides

### 4. Decision Flow
```
Technical Question → Qwen Research → Gemini Review → Nemotron Decision → Implementation
                                      ↓
                              (parallel when possible)
```

### 5. Post-Implementation Review
- After code changes: spawn Gemini for code review
- Required for: new systems, physics changes, scoring logic, input handling
- Optional for: minor tweaks, config adjustments

### 6. Independent Verification
- Critical systems: Request Qwen independent technical validation
- Performance-critical: Qwen analyzes algorithmic complexity
- Godot-specific: Qwen verifies against engine docs/behavior

### 7. Test-Driven Validation
- **Never claim success without running tests**
- Use `godot --headless --quit` to verify compilation
- Run actual gameplay tests before declaring features complete
- Report actual FPS, errors, warnings from test runs

### 8. Conservation Principles
- **Preserve working code** - Don't refactor without clear need
- **Respect scope** - Don't add features outside project plan
- **Honor decisions** - Don't revisit settled architectural choices
- **Surface failures** - Report broken tests, missing features honestly

## Workflow Patterns

### Pattern A: New Feature Implementation
1. Nemotron defines requirements
2. Qwen researches Godot implementation approaches (if needed)
3. Nemotron implements
4. Gemini reviews code
5. Nemotron addresses review feedback
6. Test run verification

### Pattern B: Bug Fix / Investigation
1. Nemotron reproduces/identifies issue
2. Qwen analyzes root cause (code + docs)
3. Gemini reviews proposed fix
4. Nemotron implements fix
5. Test verification

### Pattern C: Architecture Decision
1. Nemotron frames decision with constraints
2. Qwen provides 2-3 alternatives with trade-offs
3. Gemini evaluates maintainability/risk
4. Nemotron makes final decision
5. Document decision in project

### Pattern D: Parallel Research
```
Nemotron spawns both:
  → Qwen: "Research Godot VehicleBody3D drift physics best practices"
  → Gemini: "Review current DriftController for physics issues"
Nemotron compares → Decides
```

## Subagent Invocation Templates

### Qwen Research
```javascript
await tools.subagent({
  agent: "qwen-researcher",
  description: "Godot research: [topic]",
  prompt: "Research [specific question]. Return concrete findings with code examples if applicable. Focus on Godot 4 / GDScript."
})
```

### Gemini Code Review
```javascript
await tools.subagent({
  agent: "gemini-helper",
  description: "Code review: [file/feature]",
  prompt: "Review [file path or feature]. Check for: bugs, performance issues, Godot best practices, consistency with project patterns. Return structured findings with file:line references."
})
```

## Project Context (Auto-loaded)

- **Engine**: Godot 4.x (Compatibility renderer)
- **Language**: GDScript
- **Platform**: Android first, landscape
- **Genre**: Mobile arcade drift racer
- **Core Systems**: VehicleBody3D physics, drift scoring, chase camera, touch steering
- **Key Files**: `GodotProject/Scripts/DriftController.gd`, `DriftScoring.gd`, `CameraController.gd`, `InputManager.gd`

## Conflict Resolution

When subagents disagree:
1. Nemotron evaluates both arguments
2. Considers: project scope, performance, maintainability, mobile constraints
3. Makes decision, documents rationale
4. Both subagents align to decision for subsequent work

## Skill Activation

This skill is automatically available when working in the DriftRush project directory. No explicit activation needed.

To reference in conversation: "Use drift-rush-team skill" or "Follow team coordination rules"