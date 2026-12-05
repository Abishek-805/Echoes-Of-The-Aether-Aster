# Phase VII-A: Aster Movement, Traversal & Combat Specification

Generated from live Godot 4.7.2 physics measurements (`tests/phase7a_movement_combat_contract.gd` & `tests/movement_metrics_contract.gd`) on branch `codex/phase7-gameplay-production`.

## 1. Player Dimensions & Core Constants ([player.gd](../actors/player/player.gd))

- **Collision body:** `18 x 36 px` (`RectangleShape2D`), ground half-height `18 px`
- **Minimum safe headroom:** `>= 42 px` comfortable (`36 px` hard collision + `5 px` ceiling corner correction on rising jumps)
- **Run speed:** `180.0 px/s` (`GROUND_ACCEL = 1800 px/s^2`, `GROUND_DECEL = 2200 px/s^2`, `AIR_ACCEL = 1250 px/s^2`, `AIR_DECEL = 900 px/s^2`, reverse multiplier `1.45x`)
- **Grace windows (60 Hz):** Coyote `6` ticks (`0.10 s`), Wall Coyote `7` ticks (`~0.117 s`), Jump Buffer `7` ticks (`~0.117 s`)

## 2. Measured Jump & Pogo Envelope

| Mode | Peak Apex (px) | Horizontal Reach (px) | Airtime (s) | Notes |
| --- | ---: | ---: | ---: | --- |
| Full Jump (`-325 px/s`) | `64.0` | `134.7` | `0.800` | Variable height via `0.5x` jump cut & `0.5x` apex hang `< 55 px/s` |
| Short Hop (2-tick release) | `28.0` | `71.7` | `0.450` | Crisp low-ceiling hops |
| Double Jump (`-305 px/s`) | `118.2` | `212.7` | `1.233` | Preserved when executing alternating wall jumps |
| Pogo Bounce (`-310 px/s`) | `~59` above bounce | Full air steering | — | Refreshes `air_jumps` & `air_dodges` cleanly |

**World Sizing Rule:** Keep critical-path vertical step-ups `<= 52 px` for single jumps (`<= 104 px` for double jumps) and critical-path flat horizontal gaps `<= 112 px` (`<= 180 px` with double jump or air dash).

## 3. Measured Dash Profiles (Independent Speed / Duration / i-Frames / Cooldown)

| Profile | Speed | Duration | i-Frames | Cooldown | Measured Active `dx` | Measured Total `dx` (with settle) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `baseline` | `310 px/s` | `0.22 s` | `0.22 s` | `0.52 s` | `72.3 px` | `78.2 px` |
| `trial_400` *(Current Default)* | `400 px/s` | `0.28 s` | `0.24 s` | `0.50 s` | `113.3 px` | `119.2 px` |
| `trial_420` | `420 px/s` | `0.30 s` | `0.24 s` | `0.48 s` | `133.0 px` | `138.9 px` |

- Head-on wall collisions interrupt an active dash cleanly into `wall_slide` / `wall_jump` instead of grinding into masonry.
- Ground stop recovery clamps post-dash velocity down to `RUN_SPEED` (`180 px/s`) so Aster does not skid 35+ px off narrow ledges.

## 4. Measured Wall-to-Wall Climbing Shaft Matrix (`WALL_JUMP_VELOCITY = (245, -335)`, `wall_lock = 0.12s`)

| Clear Shaft Width | Alternating Kicks | Climb Achieved | Double Jump Left | Traversal Classification |
| ---: | ---: | ---: | ---: | --- |
| `48 px` | `9` | `473.2 px` | `1` | Tight ventilation chute (reliable) |
| `64 px` | `9` | `484.2 px` | `1` | **Optimal standard zigzag chimney** |
| `80 px` | `10` | `467.2 px` | `1` | **Optimal balanced building shaft** |
| `96 px` | `8` | `289.1 px` | `1` | Comfortable wide shaft |
| `112 px` | `5` | `155.5 px` | `1` | Max pure wall-to-wall ascent |
| `128 px` | `2` | `122.7 px` | `1` | Requires double jump or air dash assist to continue climbing |
| `160 px` | `1` | `102.3 px` | `1` | Single cross-gap kick; requires air dash / double jump |

- **Single-Wall Climb Prevention:** Repeating kicks off the same bare wall without resetting on ground, opposing wall, pogo, or double jump yields `extra_repeat_gain = -0.1 px` unless `allow_same_wall_climb = true`.
- **Prototype Abilities (Opt-In in Dev Lab, Off in Campaign):**
  - `ledge_mantle_enabled`: steps cleanly onto chest-high corners (`10 px` forward, `-18 px` up).
  - `dash_strike_enabled`: cancels dash directly into a `24 dmg` forward lunge slash (`can_melee()` keeps standard dodge+blade separation when `false`).

## 5. Ranged Weapon Balance Comparison (`60` Starting Echo Energy)

| Weapon | ID | Damage | Heat/Shot | Baseline EE (`Model A`) | Reduced Trial EE (`Model B`, Active) | Heat-Only Proto (`Model C`, Lab Only) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Pulse Carbine | `RIF01` | `12` | `13` | `2 EE` (`30` shots) | `1 EE` (`60` shots) | `0 EE` (Heat/Cooling limited) |
| Shard Repeater | `WPN01` | `6 x 4` | `24` | `4 EE` (`15` shots) | `2 EE` (`30` shots) | `0 EE` (Heat/Cooling limited) |
| Focus Lance | `WPN02` | `32` | `30` | `5 EE` (`12` shots) | `3 EE` (`20` shots) | `0 EE` (Heat/Cooling limited) |
| Twinline Carbine | `WPN03` | `16` | `10` | `2 EE` (`30` shots) | `1 EE` (`60` shots) | `0 EE` (Heat/Cooling limited) |
