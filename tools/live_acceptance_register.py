"""Refresh the live Phase IV acceptance snapshot; never rewrite the baseline.

python tools/live_acceptance_register.py --refresh --revision HEAD
python tools/live_acceptance_register.py --check

Source observations do not promote acceptance gates. Curated evidence below is
deliberately narrower than content completion, and must be reviewed each batch.
"""
import argparse
import hashlib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "data/world_phase4_migration.json"
TARGET = ROOT / "data/world_phase4_acceptance.json"
GATES = ("design_approved", "terrain_authored", "runtime_integrated",
         "mechanics_implemented", "assets_integrated", "static_validation",
         "physical_validation", "visual_review")
SOURCES = ("world/continuous_world.gd", "world/continuous_regions_ext.gd",
           "world/authored/opening_builder.gd", "world/authored/opening_terrain.tscn",
           "world/authored/hydraulic_world_builder.gd",
           "actors/enemies/warden.gd", "actors/enemies/campaign_boss.gd",
           "systems/continuous_story_router.gd", "systems/continuous_save_validator.gd",
           "actors/player/player.gd", "systems/platform_input.gd")
SCOPES = {
    "design_approved": "Creator/lead acceptance of the current detailed construction, not original ID existence",
    "terrain_authored": "Complete required geographical space/placement authored for this original entry",
    "runtime_integrated": "Production wiring with dependencies; registration alone is insufficient",
    "mechanics_implemented": "All required behavior, reset, rewards and persistence for this entry",
    "assets_integrated": "Production assets visible/usable in the game with verified provenance",
    "static_validation": "Entry-specific code/data checks; manifest coverage alone is insufficient",
    "physical_validation": "Real production input route exercises this entry without completion bypass",
    "visual_review": "Actual production runtime captures inspected and accepted at game scale",
}


def git_text(revision, path):
    return subprocess.check_output(["git", "show", f"{revision}:{path}"], cwd=ROOT).decode("utf-8-sig")


def build(revision):
    baseline_bytes = BASELINE.read_bytes()
    baseline = json.loads(baseline_bytes)
    revision = subprocess.check_output(["git", "rev-parse", revision], cwd=ROOT, text=True).strip()
    texts = {path: git_text(revision, path) for path in SOURCES}
    controller = texts["world/continuous_world.gd"]
    router = texts["systems/continuous_story_router.gd"]
    rows = []
    for original in baseline["entries"]:
        kind, ident = original["kind"], original["id"]
        gates = {gate: "pending" for gate in GATES}
        evidence = []
        defects = []
        observations = []
        for path, content in texts.items():
            lines = [index + 1 for index, line in enumerate(content.splitlines())
                     if re.search(r'"' + re.escape(ident) + r'"', line)]
            if lines:
                observations.append({"source": path, "lines": lines,
                                     "limit": "Exact quoted reference only; not acceptance evidence"})

        def partial(gate, source, claim, limit):
            gates[gate] = "partial"
            evidence.append({"gate": gate, "source": source, "revision": revision,
                             "method": "source_and_test_scope_review", "claim": claim, "limit": limit})

        if kind == "story_sequence" and f'"{ident}"' in router and "story_router.try_play(self" in controller:
            partial("runtime_integrated", "systems/continuous_story_router.gd",
                    "Canonical trigger is dispatched through the production controller",
                    "Mechanical prerequisites may be unearnable; no legitimate whole-story route established")
            partial("static_validation", "tests/continuous_story_router_contract.gd",
                    "Contract checks ID coverage, prerequisites, location and deduplication",
                    "Contract supplies flags and uses a fake dispatcher; it does not prove earned gameplay")
            defects.append("Verify prerequisite flags are earned by physical mechanisms, then play this sequence in the production route")
            if ident in ("CIN01_TOWN", "ECHO_REWIND"):
                partial("mechanics_implemented", "tests/phase4_story_contract.gd",
                        "Actual story presenter and completion flags have targeted coverage",
                        "Rewind test supplies Keeper victory and relocates player; intro is not a full opening playthrough")
        if kind == "region" and ident in ("TOW", "OUT") and 'opening_builder.gd").build(self)' in controller:
            partial("terrain_authored", "world/authored/opening_terrain.tscn",
                    "Editable balcony/roof, lower service loop, slopes, brook recovery, and Concept art tile/building dressing",
                    "Opening regions TOW/OUT dressed and traversable; later regions still need authored terrain passes")
            partial("runtime_integrated", "world/continuous_world.gd",
                    "Production geometry invokes the authored opening builder with Concept art buildings, bridge, torches, water, and NPCs",
                    "Optional lore collectibles and upper branch puzzles remain partial")
            partial("assets_integrated", "world/authored/opening_builder.gd",
                    "Licensed Concept art tiles, House Tiles, Buildings, Furnace, Torch, Tall Grass, Water, Props-Rocks, and NPCs visible",
                    "NPCs are static dressed inhabitants pending idle animations/dialogue expansion")
            partial("physical_validation", "tests/production_opening_runner.gd",
                    "Fresh production input runner walks from Guild Town through Brook bridge, combat/Echo release, Hunter's Reach, Warp, and Survey Camp",
                    "Covers opening spine through Survey Camp; upper canopy and side caches need separate physical loops")
            partial("visual_review", "tools/capture_continuous_views.gd",
                    "Runtime captures art/previews/p4_guild_town_visual.png, p4_artificer_visual.png, and p4_outer_wilds_visual.png inspected after visual polish",
                    "Hunter's Reach/Survey Camp/downstream regions remain partial")
            defects.extend(["Complete all optional collectibles/lore in opening regions",
                            "Continue visual and geography overhaul into Sluice, Rootspan, Works, and later regions"])
        if kind == "region" and ident in ("HUN", "CAM"):
            partial("terrain_authored", "world/continuous_world.gd",
                    "Skyhunt Tower archway, stepped ridge terrain, Survey Camp tent and overlook shelf built continuously from TOW/OUT",
                    "Upper canopy optional caches and side niches remain partial")
            partial("runtime_integrated", "world/continuous_world.gd",
                    "Production controller integrates Warp fracture gate (x=3184), P02 sightlines, and Sluice descent cliff lock (x=5600)",
                    "Downstream optional dialogues and side pickups remain partial")
            partial("assets_integrated", "world/continuous_world.gd",
                    "Concept art forest backdrops, timber catwalks, tents, campfire, and aqueduct stone piers visible in production captures",
                    "Remaining camp inhabitants and ambient fauna pending polish")
            partial("physical_validation", "tests/production_opening_runner.gd",
                    "Fresh production runner physically traverses Hunter Trail, Skyhunt Tower archway, Warp trigger, and Camp Shelter",
                    "Skyhunt upper platform ascent and optional caches need dedicated physical test")
            partial("visual_review", "tools/capture_continuous_views.gd",
                    "Runtime captures art/previews/p4_hunters_reach_visual.png and p4_survey_camp_visual.png inspected cleanly",
                    "Downstream transition toward Echo Sluice still requires visual/terrain pass")
            defects.append("Connect full vertical Skyhunt Tower exploration and optional collectibles")
        if kind == "region" and ident in ("SLU", "ROT", "REL"):
            partial("terrain_authored", "world/authored/hydraulic_world_builder.gd",
                    "Multi-elevation hydraulic cavern (SLU), three-elevation living tree with canopy/garden/hollow (ROT), and four-elevation industrial works (REL)",
                    "Batch 3-4 regions downstream of Reliquary Works remain un-reconstructed")
            partial("runtime_integrated", "world/authored/hydraulic_world_builder.gd",
                    "Interconnected sluice/garden flow states, works power doors, moving lifts (Sluice, Float Deck, Crane), and PATH-035/040/049 wired",
                    "Rewind Fold Shutter (x=10960) and Archive Vault progression await Batch 3 verification")
            partial("mechanics_implemented", "tests/production_hydraulic_runner.gd",
                    "P01 ordered feeder loop, M05/M06/M07/M08 mechanisms, P03 relay isolation, animated B01 & B02 encounters, and checkpoint progression verified",
                    "Dedicated manual casual playthrough and remaining Batch 3-4 puzzle chains pending")
            partial("assets_integrated", "world/authored/hydraulic_world_builder.gd",
                    "Bronze waterwheel, industrial gears, glassfin fish, animated B01/B02 sprite sheets, waterfalls, furnace, torches, and foliage visible",
                    "Placeholder enemy variants (V01-V04) and downstream Batch 3-4 architecture pending sprite polish")
            partial("physical_validation", "tests/production_hydraulic_runner.gd",
                    "Input-driven physical runner traverses SLU -> P01 -> M05/PATH-035 -> B01 -> ROT -> M06/PATH-040 -> P03 -> Crane -> M08/PATH-049 -> B02",
                    "Runner starts at Survey Camp; full unbroken TOW-to-REL single-session continuity run pending")
            partial("visual_review", "tools/capture_continuous_views.gd",
                    "Dry and restored Batch 2 runtime screenshots (sluice waterwheel, warden, rootspan canopy, water garden, moss hollow, reliquary) inspected",
                    "Moving-lift mid-travel and Sluice High Spillway views can be expanded later")
            defects.append("Connect seamless unbroken campaign run from TOW-MEM through REL into Batch 3 Survey Vault")
        if kind == "connection" and ident in ("PATH-035", "PATH-040", "PATH-049"):
            partial("terrain_authored", "world/authored/hydraulic_world_builder.gd",
                    "Physical multi-elevation return viaducts (High Spillway, Underroot Culvert under Warden Court, Canopy Rail over Rootspan) authored",
                    "Full bidirectional enemy/hazard encounters along return loops remain partial")
            partial("runtime_integrated", "world/authored/hydraulic_world_builder.gd",
                    "Prerequisite unlock gates tied to SPILL_OPEN, GARDEN_RESTORED+B01_DEFEATED, and LOFT_RELAY+B01_DEFEATED",
                    "Verify save/reload gate persistence across mid-loop checkpoints")
            partial("physical_validation", "tests/production_hydraulic_runner.gd",
                    "Input-driven runner physically rides lifts and walks all three return shortcuts without teleportation",
                    "Reverse traversal checks on foot after reload still remain")
        if kind == "story_sequence" and ident in ("CIN01_TOWN", "GUILD_BRIEFING", "ARTIFICER_TUTORIAL", "ECHO_WARP", "SURVEY_CAMP"):
            partial("physical_validation", "tests/production_opening_runner.gd",
                    "Triggered and completed via real player input and movement in production scene",
                    "Downstream stories S06-S15 need physical continuous playthrough beyond contract checks")
        if kind == "major_puzzle" and ident in ("P01", "P02", "P03", "P04", "P09", "P12"):
            partial("runtime_integrated", "world/continuous_world.gd",
                    "Ordered hydraulic feeder loop (P01), Survey Camp sightlines (P02), Foundry relay routing (P03), Vault plates (P04), Rewind training (P09), and END_DEVICES wired",
                    "Batch 3-4 geometry passes for Survey Vault and Rewind Sanctuary remain open")
            partial("static_validation", "tests/continuous_world_contract.gd",
                    "Contract verifies anti-cheat spacing, ordered resets (P01/P03/P04), and sequential prerequisites (P01, P02, P03, P04, P09, P12)",
                    "P04/P09/P12 cross-world physical walk pending in Batches 3-4")
            if ident in ("P01", "P02", "P03"):
                partial("mechanics_implemented", "tests/continuous_world_contract.gd",
                        "Out-of-order reset/rejection, dead spur warning (P03), and flow/door state transitions enforced in production scene",
                        "Manual UX signposting polish remains partial")
                partial("physical_validation",
                        "tests/production_opening_runner.gd" if ident == "P02" else "tests/production_hydraulic_runner.gd",
                        "Solved on foot with real movement and interaction inputs in production runner",
                        "Combined single-run unbroken opening+hydraulic sequence pending")
                defects.append("Include this puzzle inside an unbroken start-to-ending production playthrough")
            else:
                defects.append("Exercise puzzle physically on foot from preceding region without teleportation")
        if kind == "minor_challenge" and ident in ("M05", "M06", "M07", "M08"):
            partial("runtime_integrated", "world/continuous_world.gd",
                    "Spillway valve (M05), Water Garden valve (M06), Moss Hollow cairn (M07), and Storage Loft relay (M08) wired with rewards and gates",
                    "Remaining minor challenges M09-M16 belong to Batches 3-4")
            partial("mechanics_implemented", "tests/production_hydraulic_runner.gd",
                    "Interactive unlocks, wet garden restoration, TITAN_MARKED flag, and LOFT_RELAY progression exercised in runtime",
                    "Dedicated failure-state / pre-unlock backtrack tests remain partial")
            partial("physical_validation", "tests/production_hydraulic_runner.gd",
                    "Reached via Sluice lift, Float Deck, Canopy Rail, and Crane lift using real controls",
                    "Combine into single whole-game physical playthrough after Batches 3-4")
            defects.append("Verify pre-unlock backtrack restrictions and combine into full unbroken playthrough")
        if kind in ("collectible", "upgrade") and ident in ("HP01", "HP02", "BP02", "BP03", "MAP03", "MAP04", "AR04", "AR05", "AR06", "AR07", "AR08", "DAWN04", "DAWN05", "DAWN06", "MEM02"):
            partial("runtime_integrated", "world/continuous_world.gd",
                    "Batch 1-2 lore pickups, map annotations, HP upgrades, and blueprint flags wired to continuous world progression",
                    "UI journal/inventory display of every individual shard/blueprint tier remains partial")
            partial("mechanics_implemented", "systems/continuous_save_validator.gd",
                    "HP upgrade flags GOT_HP01/GOT_HP02 validated in continuous save schema ceiling checks",
                    "Downstream collectibles and full 56-item physical sweep remain in Batches 3-4")
            defects.append("Verify dedicated journal/HUD surface and unbroken pickup collection sweep")
        if kind == "boss" and ident in ("B01", "B02", "B03", "B04", "B05", "B06"):
            partial("runtime_integrated", "actors/enemies/campaign_boss.gd",
                    "Dedicated per-boss visual geometry/sprites and distinct hazard/phase state machines wired across B01-B06",
                    "B03-B06 physical arena defeat playthroughs pending in Batches 3-4")
            partial("static_validation", "tests/continuous_world_contract.gd",
                    "All six bosses spawn, respect arena bounds, and execute sprite/draw logic cleanly",
                    "B03-B06 individual combat victory runners remain pending")
            if ident in ("B01", "B02"):
                partial("assets_integrated", "actors/enemies/warden.gd",
                        "Animated 12-frame 96x96 sprite sheets for Sluice Warden (B01) and Mossbound Titan (B02) wired to idle/tell/attack/recover states",
                        "Audio cues and death burst animation refinements remain partial")
                partial("mechanics_implemented", "tests/production_hydraulic_runner.gd",
                        "Vulnerability-window damage, shockwave/hazard attacks, WARDEN_DOWN and TITAN_DOWN defeat gates verified",
                        "Full defeat animation hold before queue_free can be expanded later")
                partial("physical_validation", "tests/production_hydraulic_runner.gd",
                        "Defeated using real movement, jump, heal, melee, and ranged inputs inside production arenas",
                        "Combined with unbroken pre-Sluice run in later phase")
                partial("visual_review", "tools/capture_continuous_views.gd",
                        "Runtime arena captures p4_sluice_warden.png and p4_moss_hollow_b02.png visually inspected",
                        "Mid-attack frames pending additional capture pass")
                defects.append("Expand defeat animation hold/audio cues and cover inside unbroken full-campaign playthrough")
            else:
                defects.append("Run physical input-driven combat victory check against this boss")
        if kind == "enemy_variant" and ident in ("V01", "V02", "V03", "V04"):
            partial("runtime_integrated", "world/continuous_regions_ext.gd",
                    "Canonical variant spawned with canon HP, damage, behavior flag, and distinct visual styling",
                    "Individual variant defeat and Echo drop verification pending in physical route")
            partial("static_validation", "tests/continuous_world_contract.gd",
                    "Verified canonical variant spawn and draw execution across all four V01-V04 IDs",
                    "Behavioral double-lunge/double-beam/armor checks need targeted enemy harness")
            defects.append("Verify variant-specific behavior and Echo yield physically in arena")
        if kind == "weapon" and ident in ("RIF01", "WPN01", "WPN02", "WPN03"):
            partial("runtime_integrated", "world/continuous_world.gd",
                    "Four primary selection inputs and owned-weapon gear menu are wired",
                    "Ownership acquisition and every device route are not physically accepted")
            partial("mechanics_implemented", "tests/phase4_weapon_contract.gd",
                    "Fourth selection, per-weapon heat and released-Echo ledger survive scene destruction/reload",
                    "Test injects ownership/resources and checks selected weapon samples; not all weapon behavior")
            partial("static_validation", "tests/phase4_weapon_contract.gd",
                    "Targeted save and menu contract exists",
                    "Full device input, weapon effects and physical acquisition still require independent evidence")
            defects.append("Physically acquire/select this weapon and verify damage, heat and device controls in production")
        if not evidence:
            defects.append("No entry-specific Phase IV acceptance evidence reviewed; restore/verify original purpose and dependencies")
        if kind == "connection":
            defects.append("Author actual two-axis route and test both permitted directions plus prerequisites; atlas polyline is not terrain")
        if kind == "checkpoint":
            defects.append("Reconcile original checkpoint ID with runtime bench alias, spatial domain and save migration")
        if kind == "optional_story":
            defects.append("Restore this story's physical evidence chain and persistent one-time reward")
        rows.append({"kind": kind, "id": ident, "baseline_ref": f"{kind}:{ident}",
                     "region": original.get("region"), "planned_anchor_id": original.get("planned_anchor_id"),
                     **gates, "evidence": evidence, "source_observations": observations,
                     "remaining_defects": defects, "accepted": False})
    counts = dict(Counter(row["kind"] for row in rows))
    return {"schema": 1, "reviewed_revision": revision,
            "historical_baseline": {"path": "data/world_phase4_migration.json",
                                    "commit": baseline["baseline_commit"],
                                    "sha256": hashlib.sha256(baseline_bytes).hexdigest()},
            "policy": "Live reviewed snapshot. Pending/partial/verified are separate gates; source ID presence never promotes them. No percentage means game completion.",
            "gate_scopes": SCOPES, "allowed_statuses": ["pending", "partial", "verified", "not_applicable"],
            "source_hashes": {path: hashlib.sha256(text.encode("utf-8")).hexdigest() for path, text in texts.items()},
            "counts": counts, "summary": {gate: dict(Counter(row[gate] for row in rows)) for gate in GATES},
            "accepted_entries": 0, "entries": rows}


def validate(payload):
    baseline = json.loads(BASELINE.read_text(encoding="utf-8-sig"))
    expected = {(row["kind"], row["id"]) for row in baseline["entries"]}
    rows = payload["entries"]
    assert len(rows) == 357 and len({(r["kind"], r["id"]) for r in rows}) == 357
    assert {(r["kind"], r["id"]) for r in rows} == expected, "Live/original typed-ID coverage differs"
    assert payload["counts"] == baseline["counts"], "Original counts changed"
    for row in rows:
        assert row["remaining_defects"] and all(row[g] in payload["allowed_statuses"] for g in GATES)
        for gate in GATES:
            if row[gate] in ("partial", "verified"):
                assert any(e["gate"] == gate and e["claim"] and e["limit"] for e in row["evidence"])
        assert not row["accepted"] or all(row[g] in ("verified", "not_applicable") for g in GATES)
        for evidence in row["evidence"]:
            git_text(evidence["revision"], evidence["source"])
    assert payload["historical_baseline"]["sha256"] == hashlib.sha256(BASELINE.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--refresh", action="store_true")
    parser.add_argument("--revision", default="HEAD")
    args = parser.parse_args()
    if args.check:
        payload = json.loads(TARGET.read_text(encoding="utf-8"))
        validate(payload)
        assert payload == build(payload["reviewed_revision"]), "Live snapshot drifted; refresh explicitly after evidence review"
    else:
        if TARGET.exists() and not args.refresh:
            parser.error("Use --refresh explicitly to replace the reviewed live snapshot")
        payload = build(args.revision)
        validate(payload)
        TARGET.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"entries": len(payload["entries"]), "accepted": payload["accepted_entries"],
                      "reviewed_revision": payload["reviewed_revision"], "validation": "passed"}))


if __name__ == "__main__":
    main()
