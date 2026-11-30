# Echoes of the Aether: Aster — Alpha Playtest Guide

Welcome to the Phase V internal alpha playtest of **Echoes of the Aether: Aster**.

## How to Launch
- **Windows x64 Standalone Build**: Run `build/windows/aster.exe` (with `build/windows/aster.pck` in the same folder).
- **From Source (Godot 4.7.2)**: Open `project.godot` in Godot 4.7.2 (`GL Compatibility`) and press `F5` (`ui/title.tscn`).
- **Save Data Location**: `%APPDATA%\Godot\app_userdata\Echoes of the Aether- Aster\aster_continuous_v2.json` (plus `.backup` recovery). Select **New expedition** on the title screen at any time to start fresh.

## Controls & Navigation
Keyboard, mouse, gamepad, and touch overlays are all supported and rebindable from **Controls** on the Title screen or Pause menu.

| Action | Default Keyboard / Mouse | Gamepad | Notes |
|---|---|---|---|
| Move / Drop | `A` / `D` / `W` / `S` | Left Stick | Hold `S` + `Space` on one-way platforms to drop through |
| Jump / Double Jump | `Space` | `A` (South) | Variable height, coyote time, input buffer & corner correction |
| Dodge Dash | `Shift` | `B` (East) | Brief i-frames; 1 air dodge per jump |
| Interact / Rest | `E` | `X` (West) | Talk, activate mechanisms, collect Echoes/archives, rest at Sanctuary spots |
| Primary Fire | Left Mouse Button | `RT` | Directional aim with pointer, right stick, or aim keys |
| Directional Blade / Pogo | Right Mouse Button | `RB` | Hold `S` while airborne + Right-Click above crystals or enemies to pogo |
| Heal | `Q` | `LB` | Uses 1 heal charge; restored at Sanctuary rest benches/beacons |
| Echo Rewind | `F` | `L3` (Left Stick Click) | Unlocked later in the campaign; consumes Echo Energy |
| Switch Weapon | `1` / `2` / `3` / `4` | D-Pad Left/Up/Right/Down | Weapons share your inventory (`I`) and cool independently in background |
| Exploration Map | `M` | `Back` / `Select` | Pan (`WASD` / Arrows / Drag), Zoom (`Wheel` / `+` / `-`), Center (`C`), Close (`M` / `Esc`) |
| Expedition Log (Journal) | `J` | HUD Button | Tracks active side leads & optional records |
| Gear Menu | `I` | HUD Button | View and swap unlocked primaries |
| Pause & Audio / Settings | `Esc` | `Start` | Adjust Music/Ambience/SFX sliders, rebind keys, dialogue accessibility |

## Opt-In Playtest Diagnostics (`F9`)
- Off by default during normal play.
- Toggle **Playtest Log (F9)** inside the Pause Menu, or press `F9` during gameplay to write an immediate snapshot to:
  `%APPDATA%\Godot\app_userdata\Echoes of the Aether- Aster\aster_playtest_log.json`
- Snapshots record current region, coordinates, HP/EE/weapon state, FPS, memory usage, and recent save/region events. If you hit a progression snag or visual bug, attach that JSON alongside what you were trying to do.

## What We Would Love Feedback On
1. **Combat Feel & Pacing**: Weapon heat/cooling balance, melee/pogo responsiveness, enemy clarity (telegraphs, armored shields), and boss difficulty across all 6 bosses.
2. **Navigation & Environmental Puzzles**: Whether clues and environmental reliefs communicate solutions cleanly without hand-holding.
3. **Exploration Map & UI Readability**: Fog-of-war pacing, lift/gate clarity on the atlas, gamepad/keyboard focus flow across menus, and audio balance.
