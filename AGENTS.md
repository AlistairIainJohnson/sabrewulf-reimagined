# AGENTS.md — Sabre Wulf Reimagined (Godot 4.7.2)

## Stack & Engine Invariants
- **Engine**: Godot 4.7.2 Standard (`Forward+` desktop, `gl_compatibility` Web).
- **Primary Runtime Language**: Strictly typed **GDScript 2.0**.
- **Offline Tooling**: Python 3.13+ managed with `uv` in `tools/`, plus headless **Blender** (`bpy`) for 3D-to-2D sprite rendering.
- **Simulation Tick**: `physics/common/physics_ticks_per_second = 50` (20 ms fixed step matching ZX Spectrum 50 Hz `FRAMES`).
- **Logical Playfield**: `256×192` (`X: 0..256-w`, `Y: 39..191`, `Y < 39` reserved for HUD). Velocities use signed `1/16`-pixel sub-pixel accumulators (`4096×3072` sub-pixel space).
- **Base Viewport**: `1920×1080` (`canvas_items` / `expand`), framing a `1440×1080` 4:3 core playfield with widescreen jungle canopy silhouettes.
- **Simulation / Presentation Decoupling**: `core/sim/` has zero `Node2D`/rendering/audio dependencies and communicates solely via typed signals and state snapshots. Never couple gameplay logic to rendered pixel colours (use `OrchidEffectState` enum).
- **Leaderboard Cheat Exclusion**: Any cheat or map-reveal toggle in `SwSettingsDialog` (e.g. `invulnerable_mode`, `infinite_lives_mode`, `reveal_amulets`) must be excluded from global leaderboard submission in `game/sabrewulf_game.gd`.

## Web Platform & WebGL 2 Invariants
- `audio/general/default_playback_type.web = 0` (Stream mode) and `audio/driver/output_latency.web = 150` in `project.godot`.
- Web exports wrap `web/shell.html` with a user-gesture start gate for `AudioContext`.
- Never use `instance uniform` in shaders (WebGL 2 cap).

## Strict Godot 4 API Guardrails
- Use `Node2D`, `await`, `@export`, `@onready`, `create_tween()`, `Callable`.
- Commit all `*.uid` files alongside `.gd` and `.gdshader` files.
- `ThemeDB.get_project_theme()` mutated in-place (never `ThemeDB.set_project_theme()`).

## Verification Commands
Run the unified verification script:
```bash
./scripts/verify.sh --visual
```
Or individual tiers:
1. `godot --headless --path . --import`
2. `godot --headless --path . --check-only --script <res://path/to/script.gd>`
3. `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
4. `godot --path . --resolution 1920x1080 -s tools/capture_frame.gd -- res://game/sabrewulf_game.tscn _verify/title.png 20`
