# Phase VII-A (Revision 3): Aster Movement, State, Ranged Combat & Rewind Specification

Generated from live Godot 4.7.2 physics measurements (`tests/phase7a_movement_combat_contract.gd`, `tests/player_state_contract.gd`, and `tests/movement_metrics_contract.gd`) on branch `codex/phase7-gameplay-production`.

## 1. Player Dimensions & Active Defaults ([player.gd](../actors/player/player.gd))

- **Collision body:** `18 x 36 px` (`RectangleShape2D`), ground half-height `18 px`
- **Minimum safe headroom:** `>= 42 px` (`36 px` hard collision + ceiling corner correction on rising jumps)
- **Active Default Jump Profile:** `balanced_85` (`run_speed = 195 px/s`, `jump_force = -388 px/s`, `double_jump_force = -355 px/s`, `rise_gravity = 940 px/s^2`, `fall_gravity = 1520 px/s^2`, `wall_jump_speed_x = 252 px/s`, `wall_jump_force_y = 360 px/s`)
- **Active Default Dash Profile:** `trial_420` (`dash_speed = 420.0 px/s`, `dash_duration = 0.30 s`, `dash_iframe_duration = 0.24 s`, `dash_cooldown_duration = 0.48 s`)
- **Active Default Pogo Profile:** `balanced_420` (`pogo_velocity = -420.0 px/s`, horizontal steering assist `205 px/s`, `DOWN_BLADE_BUFFER_TICKS = 6`, per-swing `_blade_swing_id` deduplication)
- **Grace windows (60 Hz):** Coyote `6` ticks (`0.10 s`), Wall Coyote `7` ticks (`~0.117 s`), Jump Buffer `7` ticks (`~0.117 s`)

## 2. Measured Jump & Pogo Profiles (`compact_75` Prototype Added)

| Jump Profile | Single Apex (px) | Single Reach (px) | Single Airtime (s) | Double Apex (px) | Double Reach (px) | Double Airtime (s) | Notes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `legacy_64` | `64.0` | `136.3` | `0.800` | `119.2` | `238.3` | `1.350` | Revision 1 baseline |
| `compact_75` *(Proto)* | `74.1` | `150.0` | `0.817` | `135.4` | `263.7` | `1.383` | Experimental 72-78 px rise target |
| `balanced_85` *(Default)* | `84.4` | `159.7` | `0.867` | `154.1` | `276.7` | `1.450` | Retained preferred default |
| `agile_100` | `98.6` | `179.9` | `0.917` | `180.2` | `318.5` | `1.567` | Selectable high-clearance preset |

### Pogo Bounce & Chain Envelope (`balanced_420`)

- **Vertical rise above bounce:** `90.4 px`
- **Pure pogo chains cleared:** `48, 64, 80, 96 px`
- **Pogo + Air Dash combo cleared:** `48, 64, 80, 96, 112, 128, 160 px`

## 3. Measured Dash Profiles (`trial_420_027` Added + Independent Speed/Duration)

| Profile | Speed | Duration | i-Frames | Cooldown | Measured Active `dx` | Measured Total `dx` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `baseline` | `310 px/s` | `0.22 s` | `0.22 s` | `0.52 s` | `72.3 px` | `78.7 px` |
| `trial_400` | `400 px/s` | `0.28 s` | `0.24 s` | `0.50 s` | `113.3 px` | `119.7 px` |
| `trial_420_027` *(Proto)* | `420 px/s` | `0.27 s` | `0.24 s` | `0.46 s` | `119.0 px` | `125.3 px` |
| `trial_420` *(Default)* | `420 px/s` | `0.30 s` | `0.24 s` | `0.48 s` | `133.0 px` | `139.3 px` |

- `adjust_dash_tuning(speed_delta, duration_delta)` allows independent Dev Lab adjustment (`240..540 px/s`, `0.16..0.45 s`).

## 4. Wall-to-Wall Top-Outs & Full Ledge Hang

- **Wall shafts topped out onto upper landing:** `[48, 64, 80, 96, 112]` (`128 px` and `160 px` require double jump or air dash assist).
- **Ledge Hang (`ledge_hang_enabled`):** Snap + moving-platform delta carry, Idle Hang, Mantle (`Toward + Jump`), Kick Away (`Away + Jump`), Drop Release (`Down`), Dash Away, Damage cancel.

## 5. Ranged Auto-Targeting, Muzzle Alignment & Resource Models ([combat_resolver.gd](../systems/combat_resolver.gd))

- **Dev Lab Default:** `auto` (`hybrid` and `manual` selectable; `[T]` cycles visible enemies).
- **Fixes Applied in Revision 3:**
  - `resolve_muzzle_and_aim(origin, target_pos)` validates both shoulder-to-muzzle and muzzle-to-target LOS and computes final shot vector directly from the actual barrel muzzle (`_predicted_target_point` evaluates safe limited target lead on moving enemies).
  - Separated `weapon_facing` from movement `facing`: firing while running/retreating preserves movement facing & velocity.
  - `_manual_target_lock` prevents `try_fire()` from overwriting a manually `[T]`-cycled target until that enemy dies, loses LOS, or exits weapon range.

### Weapon Benchmark vs `60 HP` Targets (`tests/phase7a_movement_combat_contract.gd`)

| Model | Weapon (`ID`) | Shots | Hits / Misses | Damage | EE Used | Overheats | TTK (s) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `baseline` (Model A) | `RIF01` / `WPN01` / `WPN02` / `WPN03` | `5 / 12 / 2 / 4` | `5/0` `10/0` `2/0` `4/0` | `60 / 60 / 64 / 64` | `10 / 12 / 10 / 8` | `0` | `1.22 / 1.24 / 0.94 / 1.20` |
| `trial_reduced` (Model B, Default) | `RIF01` / `WPN01` / `WPN02` / `WPN03` | `5 / 12 / 2 / 4` | `5/0` `10/0` `2/0` `4/0` | `60 / 60 / 64 / 64` | `5 / 6 / 6 / 4` | `0` | `1.20 / 1.22 / 0.94 / 1.20` |
| `heat_only` (Model C) | `RIF01` / `WPN01` / `WPN02` / `WPN03` | `5 / 12 / 2 / 4` | `5/0` `10/0` `2/0` `4/0` | `60 / 60 / 64 / 64` | `0 / 0 / 0 / 0` | `0` | `1.22 / 1.24 / 0.94 / 1.20` |
| `model_d_enhanced` (Model D, Lab Proto) | Basic: `0 EE` (Heat) · Enhanced `[G]`/`[Alt+LMB]`: `6 EE`, `1.6x` Dmg, `1.35x` Speed, `1.35x` Heat | `5 / 12 / 2 / 4` *(basic)* | `5/0` `10/0` `2/0` `4/0` | `60 / 60 / 64 / 64` | `0` basic / `6` per enh | `0` | `1.20 / 1.24 / 0.94 / 1.20` |

## 6. Echo Rewind Readiness & Player-State Transition Matrix ([rewind_history.gd](../actors/player/rewind_history.gd))

- **Unified activation path:** Keyboard binding from `PlatformInput.binding_label("rewind")` (default `[F]`) and the Dev Lab `Activate Rewind [F]` button both call `player.try_activate_rewind()`.
- **Explicit readiness & failure reporting (`rewind.get_readiness(player)`):**
  - `Ability locked` · `Cooldown active (%.1fs)` · `Insufficient energy (%.0f/%.0f EE)` · `Insufficient recorded history (%.2fs / 0.25s)` · `No safe destination` · `Blocked return path` · `Already rewinding`.
- **Verified Transition Matrix Sequences (`tests/player_state_contract.gd`):**
  - `Run -> Jump -> Fire`, `Retreat + Opposite-Direction Auto-Fire`, `Air Dash -> Wall Contact -> Wall Jump`, `Wall Slide -> Ledge Hang -> Away Jump`, `Pogo -> Double Jump -> Air Dash`, `Ledge Hang -> Damage`, `Melee -> Failed/Successful Rewind`, `Rewind -> Land -> Jump`, `Overheat -> Melee`, and `Defeat during transient actions`.
