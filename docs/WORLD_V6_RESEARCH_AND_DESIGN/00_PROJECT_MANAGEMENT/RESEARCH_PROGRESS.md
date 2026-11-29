# Research progress — 2026-11-28

## Completed

- Established baseline at `899c29adf17d30f758035f7a381730d52cfe2ac5` on `codex/aster-production`; confirmed this commit is pushed to remote `main`.
- Ran `build/run_validation.ps1`: 24/24 contracts pass after physical Echo pickups and Rewind refund correction.
- Ran `tests/physical_route_integration_runner.tscn`: passes through OUT02, defeats the Forager, and collects its Echo before Echo Energy is credited.
- Confirmed the project is not yet a continuous playable world: campaign still builds 64 room records; the V4 atlas is a navigation/design reference.
- Started three parallel read-only tasks: repository audit; game case studies; academic/developer/player critique research.
- Initial source search found the open UPC thesis record for Bó Díaz and Pons López (2021), Nintendo's official Metroid Dread map/exploration reports, and Godot's official TileMapLayer/2D tile-map docs. URLs are in `02_RESEARCH/SOURCE_REGISTER.csv`.

## In progress

- Independently verify current code, scenes, data, tests, branches, and dirty worktree state.
- Retrieve and analyze primary and academic sources; do not infer paper findings from the abstract alone.
- Build a practical game catalogue and record search coverage/exclusions.
- Develop the research synthesis before changing the V4/V5 world design.

## Not started

- Full game catalogue and 15 deep case studies.
- Sixteen region construction specifications and geography/progression network.
- Movement laboratory measurements and platform-coordinate dataset.
- Physical puzzle/security, encounter, ecology, art/audio, accessibility, and save/streaming specifications.
- Three independent design-review rounds and validation reports.

## Known research limitations

- The UPC publication page is discoverable, but the browser returned a 403 when opening the record. The linked PDF has been surfaced by search; its full text, experiments, and limitations still need direct inspection.
- Search results are leads, not complete research. No claim of exhaustive game coverage is made.
- No interactive play session of the project occurred in this research phase; current runtime evidence is the recorded Godot contract and physical-runner output.

## Next actions

1. Collect current-batch agent reports and reconcile factual discrepancies against repository files.
2. Read the full UPC thesis PDF or document any persistent access failure and locate an alternate repository copy.
3. Expand the source register and game catalogue with primary source attribution.
4. Draft original Aster design opportunities only after comparative and failure analysis.
