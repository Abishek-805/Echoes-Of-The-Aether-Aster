# Phase VII-A (Revision 2): Aster Movement, Traversal & Combat Specification

Generated from live Godot 4.7.2 physics measurements (`tests/phase7a_movement_combat_contract.gd` and `tests/movement_metrics_contract.gd`) on branch `codex/phase7-gameplay-production`.

## 1. Player Dimensions & Active Defaults ([player.gd](../actors/player/player.gd))

- **Collision body:** `18 x 36 px` (`RectangleShape2D`), ground half-height `18 px`
- **Minimum safe headroom:** `>= 42 px` (`36 px` hard collision + ceiling corner correction on rising jumps)
- **Active Jump Profile:** `balanced_85` (`run_speed = 195 px/s`, `jump_force = -388 px/s`, `double_jump_force = -355 px/s`, `rise_gravity = 940 px/s^2`, `fall_gravity = 1520 px/s^2`, `wall_jump_speed_x = 252 px/s`, `wall_jump_force_y = 360 px/s`)
- **Active Dash Profile:** `trial_420` (`dash_speed = 420.0 px/s`, `dash_duration = 0.30 s`, `dash_iframe_duration = 0.24 s`, `dash_cooldown_duration = 0.48 s`)
- **Active Pogo Profile:** `balanced_420` (`pogo_velocity = -420.0 px/s`, horizontal steering assist `205 px/s`, `DOWN_BLADE_BUFFER_TICKS = 6`, per-swing `_blade_swing_id` deduplication)
- **Grace windows (60 Hz):** Coyote `6` ticks (`0.10 s`), Wall Coyote `7` ticks (`~0.117 s`), Jump Buffer `7` ticks (`~0.117 s`)

## 2. Measured Jump & Pogo Profiles

### Jump Profile Comparison (`tests/phase7a_movement_combat_contract.gd`)

| Jump Profile | Single Apex (px) | Single Reach (px) | Double Apex (px) | Double Reach (px) | Notes |
| --- | ---: | ---: | ---: | ---: | --- |
| `legacy_64` | `64.0` | `136.3` | `119.2` | `238.3` | Original Revision 1 baseline |
| `balanced_85` *(Default)* | `84.4` | `159.7` | `154.1` | `276.7` | Active Revision 2 default; crisp rise/fall asymmetry |
| `agile_100` | `98.6` | `179.9` | `180.2` | `318.5` | Selectable high-clearance trial preset |

### Active `balanced_85` Jump Envelope (`tests/movement_metrics_contract.gd`)

| Mode | Peak Apex (px) | Horizontal Reach (px) | Airtime (s) |
| --- | ---: | ---: | ---: |
| Full Jump | `84.4` | `159.7` | `0.867` |
| Short Hop | `35.6` | `85.0` | `0.483` |
| Double Jump (straight) | `150.6` | `244.2` | `1.300` |

### Pogo Bounce & Chain Envelope (`balanced_420`)

| Metric / Trial | Result | Notes |
| --- | --- | --- |
| Vertical rise above bounce | `90.4 px` | Measured in `PHASE7A_POGO` |
| Pure pogo chain spacing cleared | `48, 64, 80, 96 px` | Refreshes `air_jumps` & `air_dodges` cleanly; no multi-hit burst per swing |
| Pogo + Air Dash combo cleared | `48, 64, 80, 96, 112, 128, 160 px` | Validated across horizontal crystal gaps in Movement Lab |

**World Sizing Rule (`balanced_85`):** Design critical-path vertical step-ups `<= 72 px` for single jumps (`<= 136 px` for double jumps) and critical-path flat horizontal gaps `<= 135 px` (`<= 240 px` with double jump or air dash).

## 3. Measured Dash Profiles (`trial_420` Default)

| Profile | Speed | Duration | i-Frames | Cooldown | Measured Active `dx` | Measured Total `dx` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `baseline` | `310 px/s` | `0.22 s` | `0.22 s` | `0.52 s` | `72.3 px` | `78.7 px` |
| `trial_400` | `400 px/s` | `0.28 s` | `0.24 s` | `0.50 s` | `113.3 px` | `119.7 px` |
| `trial_420` *(Default)* | `420 px/s` | `0.30 s` | `0.24 s` | `0.48 s` | `133.0 px` | `139.3 px` |

- Head-on wall collisions interrupt an active dash cleanly into `wall_slide` / `wall_jump` instead of grinding into walls.
- Ground stop recovery clamps post-dash velocity down to `run_speed` so Aster settles cleanly without overshooting narrow ledges.

## 4. Measured Wall-to-Wall Shaft Top-Outs (`wall_jump = (+/-252, -360)`)

Wall-jump X and Y are decoupled (`wall_jump_speed_x = 252.0`, `wall_jump_force_y = 360.0`) and always launch away from the touched wall (`wall_normal_x * wall_jump_speed_x`, `-wall_jump_force_y`), producing symmetric left and right kicks:

| Clear Shaft Width | Alternating Kicks | Top-Out Landed | Traversal Classification |
| ---: | ---: | :---: | --- |
| `48 px` | `7` | Yes | Tight chimney (tops out onto upper landing) |
| `64 px` | `5` | Yes | Optimal compact building chimney |
| `80 px` | `5` | Yes | **Optimal standard traversal shaft** |
| `96 px` | `5` | Yes | Comfortable wide shaft |
| `112 px` | `6` | Yes | Max pure alternating wall-to-wall top-out |
| `128 px` | `9` | No | Requires double jump / air dash assist to finish top-out |
| `160 px` | `2` | No | Cross-gap kick; requires double jump / air dash |

- **Same-wall climb prevention:** Consecutive kicks on the same bare wall yield no net infinite climb unless `allow_same_wall_climb = true`.

## 5. Full Ledge Hang & Selectable Prototypes

- **Full Ledge Hang (`ledge_hang_enabled`, off by default in campaign, toggleable / enabled in Dev Lab):**
  - Snaps cleanly onto climbable top corners with moving-platform carry delta support.
  - Supports **Idle Hang**, **Mantle** (`Toward + Jump`, swept via `test_move` / `move_and_collide` + clearance check), **Kick Away** (`Away + Jump`), **Drop Release** (`Down`, `_ledge_regrab_cooldown = 0.30 s`), **Dash Away**, and **Damage Interruption** (clears hang state in `damage()` and `cancel_transient_actions()`).
- **`dash_strike_enabled` (Opt-in):** Cancels dash into a `24 dmg` forward lunge slash when enabled; campaign defaults preserve clean dodge/melee separation.

## 6. Shared Combat Resolver & Hybrid Auto-Targeting ([combat_resolver.gd](../systems/combat_resolver.gd))

Production gameplay (`continuous_world.gd`) and the Gameplay Dev Lab (`dev_lab_arena.gd` / `dev_lab_hub.gd`) share one `CombatResolver` module for projectile spawning, `actor_half_extents` (`16 x 18` standard, `26 x 40` boss), `PhysicsRayQueryParameters2D` LOS checks (layer `1`), per-swing deduplicated `resolve_melee`, and ranged auto-targeting.

### Smart Target Scoring & Modes (`targeting_mode`: `"hybrid"` default, `"auto"`, `"manual"`)

Visible alive candidates within equipped `weapon_range` (`speed * life`) are ranked by:

`S = 0.45 * D + 0.30 * A + 0.15 * P + 0.10 * L`

- `D`: Proximity to weapon ideal range (`clamp(weapon_range * 0.45, 70, 220)`)
- `A`: Alignment with player facing / held direction (`0.5 + 0.5 * dot`)
- `P`: Archetype threat priority (`1.0` bosses, `0.85` ranged/turret threats, `0.78` heavies/shielded, `0.60` standard)
- `L`: Current lock bonus (`1.0` if locked, `0.0` otherwise), plus `0.08` score retention hysteresis and manual cycling via `[T]` (`cycle_target()`).

### Weapon Projectile Specs & EE Balance Models (`60` Starting Echo Energy)

| Weapon | ID | Speed | Life | Range | Damage | Heat/Shot | Model A (`[2,4,5,2]`) | Model B (`[1,2,3,1]`, Active Default) | Model C (Lab Proto) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pulse Carbine | `RIF01` | `440 px/s` | `0.90 s` | `396 px` | `12` | `13` | `2 EE` (`30` shots) | `1 EE` (`60` shots) | `0 EE` (Heat/Cooling) |
| Shard Repeater | `WPN01` | `390 px/s` | `0.52 s` | `203 px` | `6 x 4` | `24` | `4 EE` (`15` shots) | `2 EE` (`30` shots) | `0 EE` (Heat/Cooling) |
| Focus Lance | `WPN02` | `720 px/s` | `0.85 s` | `612 px` | `32` | `30` | `5 EE` (`12` shots) | `3 EE` (`20` shots) | `0 EE` (Heat/Cooling) |
| Twinline Carbine | `WPN03` | `480 px/s` | `1.05 s` | `504 px` | `16` | `10` | `2 EE` (`30` shots) | `1 EE` (`60` shots) | `0 EE` (Heat/Cooling) |
