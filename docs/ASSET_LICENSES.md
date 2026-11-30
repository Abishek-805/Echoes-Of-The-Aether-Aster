# Asset Provenance & License Manifest

Every runtime asset packaged into **Echoes of the Aether: Aster** has verified provenance and game-distribution rights. Raw third-party source archives and unused files under `Concept art/` are ignored via `Concept art/.gdignore` and excluded in `export_presets.cfg`.

| Asset Path (`res://...`) | Origin / Pack | Author | License Summary | Usage in Game |
|---|---|---|---|---|
| `art/packs/platformer/*` | GandalfHardcore Platformer Assets | GandalfHardcore | Permitted for commercial and non-commercial game projects (`READ ME.txt` / itch page); standalone redistribution prohibited | Tilemaps, torches, waterwheel, tents, campfires, trees, animated water, portals, ores, statues, tall grass, birds, fish |
| `art/packs/characters/*` | GandalfHardcore Character Creation | GandalfHardcore | Permitted for commercial and non-commercial game projects; standalone redistribution prohibited | Grounded townspeople NPC sprites in Guild Town |
| `art/packs/high_forest/*` | Legacy-Fantasy — High Forest | Anokolisa | Royalty-free for commercial/non-commercial games with modifications (`Terms.txt`); standalone pack/NFT/AI redistribution prohibited | Ruins, buildings, forest rocks, canopy foliage, moss-covered tiles |
| `art/backgrounds/*` (`sky.png`, `far-clouds.png`, `near-clouds.png`, `far-mountains.png`, `mountains.png`, `trees.png`) | Mountain Dusk Parallax Background | In-repo Third-Party CC0 Bundle | CC0 1.0 Public Domain | 6-layer continuous atmospheric `Parallax2D` horizon |
| `art/runtime/*.png` (`aster_*.png`, `enemy_*.png`, `boss_*.png`, `shutter_*.png`, `stabilizer_pylon.png`, `reservoir_basin.png`, `archive_pedestal.png`, `aster_icon.png`) | Generated In-Repo (`tools/build_*.py`) | Project Authors (Python / Pillow) | Original project artwork (MIT / repo license) | Aster animation sheets, all 12 enemy/variant sheets, all 6 boss sheets, Batch 3–4 mechanisms & props, application icon |

## Export Hygiene (`export_presets.cfg`)
- `exclude_filter`: `docs/*,tests/*,tools/*,build/*,art/previews/*,art/source/*,Concept art/*,world/authored/opening_integration_runner*,world/authored/opening_preview*`
- `Concept art/` (including `.zip` packs and unused textures) is never imported (`.gdignore`) and never packaged into release `.pck` binaries.
