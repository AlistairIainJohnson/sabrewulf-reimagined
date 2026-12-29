# Sabre Wulf Reimagined (Godot 4.7.2)

A modern, non-commercial personal homage to Ultimate Play the Game's 1984 48K ZX Spectrum classic ***Sabre Wulf***, built in **Godot 4.7.2 Standard** (`Forward+` desktop, `gl_compatibility` WebGL2).

## Current State

The game is feature-complete across both **Classic 1984** and **Reimagined HD** modes, with automated verification and GitHub Pages Web deployment ready.

### Core Gameplay & Simulation
- **50 Hz Z80 Simulation Parity**: `256×192` logical playfield (`Y < 39` HUD band), `1/16`-pixel sub-pixel accumulators, `16×16` (256-room) maze across 48 templates, 25-slot actor pool, strictly horizontal L/R fencing, 5 orchid states with audio/visual expiry warnings, 14 Nasty species, Hippo/Rhino/Tribesmen/Wulf/Flame/Guardian AI, per-room treasures & extra-life statues, 100% double-visit completion tracking, and 1P/2P alternating play.
- **Reimagined QOL & Accessibility** (configurable in **Settings & Play Modes**):
  - **Play Mode** (`Reimagined HD` / `Classic 1984`) and **Players** (`1P` / `2P Alternating`).
  - Responsive 1-frame movement and corner-sliding in Reimagined mode, plus optional **Modern Sword Forgiveness**, **Invulnerability**, **Infinite Lives**, **Classic Shared Orchid Quirk**, and **CRT Scanlines**.
  - **3-Slot Save / Load Expeditions** and **Orchid Effect Toast** notifications.

### Visuals & UI
- **Classic Sabre Wulf Reimagined Title Screen**: Custom transparent logo composited over the live jungle playfield, with local Hall of Fame and **Global Leaderboard** integration (`backend/cloudflare_worker/`).
- **Cartoon HD Art Pipeline**: Supersampled cartoon sprites for Sabreman (4-frame sword slash with behind-blade shadow swoosh, sitting, and fall-over death animation), 14 2-frame animated Nasties, 3-frame animated Flame, and all immortals/pickups, paired with Sobel 2D normal maps (`*_n.png`) and `PointLight2D` lighting.
- **Organic Jungle Environment**: Curved, variable-density procedural flora walls, subtle forest floor, `150 ms` directional room glides, widescreen `5×5` local radar & Orchid Guide, and an interactive `16×16` Cartographer's Map (`M`).

### Audio
- **Reimagined Mode**: 32-bar FluidSynth orchestral/chamber score (`main_tune`, `explore_theme`, `wulf_tension`, `start_up_tune`, `poem_tune`, `game_over_tune`), stereo forest ambience (birds/wind), and soft mossy footstep/foley SFX with independent Music, SFX, and Ambience sliders.
- **Classic 1984 Mode**: Authentic Z80 T-state square-wave beeper synthesis (`SwBeeperSynth`), lazily initialized when Classic mode is active.

## Controls
| Action | Keys |
|---|---|
| Move | `WASD` / Arrow Keys |
| Fence / Attack (L/R only) | `Space` / `Enter` |
| Toggle Classic 1984 / Reimagined HD | `F2` |
| Toggle CRT Scanlines (Classic) | `F3` |
| Cartographer's 16×16 Map | `M` |
| Mute Audio | `N` |
| Pause / Options | `Esc` / `P` |

## Verification & Offline Tooling

Run the full 3-tier verification suite (GDScript static checks, JSON schema & Python integrity tests, 15 GUT simulation/unit tests, audio/sprite validation, and Metal visual captures):
```bash
./scripts/verify.sh --visual
```

Export for WebAssembly / WebGL2 locally:
```bash
./tools/export_web.sh
```
Pushing to `main` automatically builds and deploys the Web export via [deploy_web.yml](.github/workflows/deploy_web.yml).

Offline asset & data regeneration:
```bash
uv run --directory tools python disassembly_pipeline/extract_sabrewulf_data.py
uv run --directory tools python asset_pipeline/build_cartoon_sprites.py
uv run --directory tools python asset_pipeline/build_flora_and_normals.py
uv run --directory tools python audio_pipeline/compose_score.py
uv run --directory tools python audio_pipeline/render_soundscapes.py
```

## License & Attributions
- **Code**: Original source code and tooling created for *Sabre Wulf Reimagined* are licensed under the [MIT License](LICENSE).
- **Art & Audio**: Newly created HD art, flora tiles, normal maps, and arranged audio assets in `assets/` are licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
- **Original IP & Third-Party Assets**: ***Sabre Wulf* (1984)** is © 1984 Tim & Chris Stamper / Ultimate Play the Game (rights held by Microsoft / Rare Ltd). Full machine-readable attributions are maintained in [`attributions.json`](attributions.json).
