# Placeholder mechanics production — 2026-11-28

Current production instruction: finish playable mechanics before final asset preparation.
This supersedes the research-only phase for implementation work. Existing canon,
user changes and research drafts are preserved.

## Implemented in this pass

- Persistent keyboard bindings, conflict detection, reset defaults, title and pause
  Controls entry points. Mouse and gamepad bindings survive keyboard changes.
- Controls capture pauses gameplay and suppresses underlying campaign menu polling.
- Touch FIRE/AIM drag direction, finger ownership and concurrent movement/jump;
  tap retains facing aim. Pause, focus loss and removal release held input.
- Healing cannot be restarted by repeated presses. Healing blocks firing, and
  damage, dodge, blade or Rewind interrupts it without consuming a healing charge.
- Direct firing rejects dead or rewinding state without debiting energy.
- Death fallback executes before the world callback so checkpoint restoration
  supplied by the world is not overwritten afterward.
- HUD displays healing time; pause instructions use current keyboard bindings.
- Opening physical runner has a watchdog and phase reporting. A forced short
  frame-limit exit is not evidence of completion; require the completion line.

## Evidence

- Opening runner: completed physical opening route, enemy fight and Echo collection
  at OUT02, failures=0, 24.087 seconds.
- Warden runner after healing changes: failures=0, six recovery windows, boss
  defeated, player 64 HP, all three healing charges used.
- Added healing/death, input binding and real viewport touch-event contracts.
- Full regression results are captured in build/mechanics_validation_latest.log.
  These automated checks do not replace device or blind-player testing.

## Still required before declaring all mechanics complete

### Subsequent verified increments

- P01–P07 now use physical field interactions, including survey alignment,
  power routing, archive plates, fracture anchors, reservoir controls and shield
  isolators. Evidence consoles retain hints; P08 and P10–P12 still need migration.
- Continuous opening prototype includes live Forager combat, ray/line-of-sight
  attacks, physical Echo drops, persistent pending/released reward ledger and
  encounter reset on death. It remains a separate scene, not the full campaign.
- Upper maintenance-loop physical test verifies single-jump ascent, valve return,
  opened shortcut and descent without relying on wall jumps. The gate is a
  shortcut convenience and is not a hard ability gate.
- Persistent dialogue scale, high contrast and reveal settings and a seen-line
  history are integrated. History is session-local.
- Void falls now restore checkpoints regardless of upgrades, armor or immunity;
  authored worlds can specify a global fall boundary.
- Latest contract run: 30 checks passed. Physical runner completion must be
  checked separately via build/run_physical_validation.ps1.

1. Continuous collision terrain and camera traversal across the sixteen regions;
   current campaign still uses screen-sized rooms and a geographic atlas.
2. Physical mechanisms for world puzzles; many prototype interactions still use
   answer panels. Connect water, energy and route changes visibly across regions.
3. Physical end-to-end critical-path playthrough including Rewind acquisition,
   every required puzzle and boss, checkpoint reloads and the broken-gate ending.
4. Review optional routes, all collectibles, rewards and side-story interactions
   through physical traversal; tune encounters, boss damage and retry distance.
5. Finish settings/accessibility, mobile layout/safe areas, map discoverability,
   camera behavior and platform input checks on actual hardware.
6. Review streaming, save migration and Rewind together before replacing the
   working campaign entry point with a continuous-world implementation.

The graph contract reaching the ending is not a physical whole-game completion
claim. Placeholder mechanics remain in production.
