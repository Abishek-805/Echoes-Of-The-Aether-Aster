"""Inventory original content against continuous source, without claiming play coverage.

Run from any directory: python tools/content_migration_register.py [--check].
Only the two continuous runtime builders count as implementation evidence; legacy
campaign references never count as migrated content. Baseline stays pinned so later
fixes can be measured without rewriting the Phase III audit.
"""
import argparse
import hashlib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASELINE = "cc3ab5d7c26fc207a0bacdb74c9bb41a5514584d"
TARGET = ROOT / "data/world_phase4_migration.json"
TOPOLOGY = ROOT / "data/world_phase4_blueprint.json"
RUNTIME = ["world/continuous_world.gd", "world/continuous_regions_ext.gd"]


def read(path):
    return json.loads((ROOT / path).read_text(encoding="utf-8-sig"))


def source(path):
    return subprocess.check_output(["git", "show", f"{BASELINE}:{path}"], cwd=ROOT).decode("utf-8")


def build():
    campaign = read("data/campaign.json")
    atlas = read("data/continuous_world_v4.json")
    scenes = read("data/story_scenes.json")["scenes"]
    text = {path: source(path) for path in RUNTIME}
    all_source = "\n".join(text.values())
    points = {p["id"]: p for r in atlas["regions"] for p in r["points"]}
    by_room = {p["legacy"]: p for p in points.values() if p.get("legacy")}
    room_regions = {r["id"]: r["region"] for r in campaign["rooms"]}
    runtime_points = {}
    for path, content in text.items():
        for match in re.finditer(r'"([A-Z]+-[A-Z-]+)"\s*:\s*\{\s*"pos":\s*Vector2\(([-\d.]+),\s*([-\d.]+)\)', content):
            runtime_points[match[1]] = {"position_px": [float(match[2]), float(match[3])], "source": path}
    rows = []

    def add(kind, ident, original, anchor=None, evidence=None, status="not_migrated", needs=None):
        point = points.get(anchor, {})
        rows.append({"kind": kind, "id": ident, "original": original,
                     "region": room_regions.get(original.get("room", ""), point.get("region")),
                     "planned_anchor_id": anchor,
                     "proposed_world_position_px": [point["x"] * 128, point["y"] * 128] if point else None,
                     "runtime_evidence": evidence or [], "status": status,
                     "dependencies": needs or [], "asset_requirements": "Use original purpose and region kit; production asset review pending",
                     "physical_test_evidence": [], "physically_verified": False})

    for r in atlas["regions"]:
        add("region", r["id"], {"name": r["name"], "purpose": r["brief"]}, status="prototype_geometry_registered",
            evidence=[{"source": "world/continuous_regions_ext.gd", "claim_limit": "Registration does not prove authored geography"}])
        for p in r["points"]:
            actual = runtime_points.get(p["id"])
            add("landmark", p["id"], p, p["id"], [actual] if actual else [],
                "registered_static" if actual else "not_migrated", needs=p.get("grants", []))
            if p.get("save"):
                benches = text[RUNTIME[0]].split("const BENCHES := [", 1)[1].split("]", 1)[0]
                registered = f'"{p["id"]}"' in benches
                add("checkpoint", p["id"], {"purpose": "V4 intended rest", "legacy": p.get("legacy")}, p["id"],
                    [{"source": RUNTIME[0], "registration": "BENCHES"}] if registered else [],
                    "registered_static" if registered else "not_migrated")
    for edge in atlas["edges"]:
        add("connection", edge["id"], edge, needs=edge.get("requires", []))
    for kind, key in [("major_puzzle", "puzzles"), ("minor_challenge", "minor_puzzles")]:
        for item in atlas[key]:
            add(kind, item["id"], item, item.get("anchor"), status="requires_behavior_audit",
                needs=[item["flag"]] if item.get("flag") else [])
    for item in campaign["collectibles"]:
        matched = re.search(r'_add_pickup\("' + re.escape(item["id"]) + r'",\s*Vector2\(([-\d.]+),\s*([-\d.]+)\)', all_source)
        evidence = [{"source": RUNTIME[0], "position_px": [float(matched[1]), float(matched[2])]}] if matched else []
        add("collectible", item["id"], item, by_room.get(item["room"], {}).get("id"), evidence,
            "registered_static_requires_semantic_review" if matched else "not_migrated")
    for kind, key in [("enemy", "enemies"), ("enemy_variant", "enemy_variants"), ("boss", "bosses"), ("weapon", "weapons")]:
        for item in campaign[key]:
            hits = [{"source": path, "line": i + 1, "text": line.strip()} for path, content in text.items()
                    for i, line in enumerate(content.splitlines()) if f'"{item["id"]}"' in line]
            anchor = next((b.get("anchor") for b in atlas["bosses"] if b["id"] == item["id"]), None) if kind == "boss" else by_room.get(item.get("room"), {}).get("id")
            add(kind, item["id"], item, anchor, hits, "referenced_requires_behavior_audit" if hits else "not_migrated")
    tracker = (ROOT / "systems/side_story_tracker.gd").read_text(encoding="utf-8-sig")
    for ident, title in re.findall(r'\{"id":"([A-Z_]+)", "title":"([^"]+)"', tracker):
        add("optional_story", ident, {"title": title, "source": "systems/side_story_tracker.gd"})
    for ident, item in scenes.items():
        hits = [{"source": path, "line": i + 1} for path, content in text.items() for i, line in enumerate(content.splitlines())
                if f'play_story("{ident}")' in line]
        add("story_sequence", ident, {"title": item["title"], "complete_flag": item.get("complete_flag")}, evidence=hits,
            status="trigger_call_requires_behavior_audit" if hits else "no_valid_trigger_at_baseline")
    for index in range(1, 7):
        ident = f"BP{index:02}"
        add("upgrade", ident, {"source": "docs/design_v2/04_GAME_SYSTEMS/INVENTORY_AND_UPGRADES.md"},
            by_room.get(next(c["room"] for c in campaign["collectibles"] if c["id"] == ident), {}).get("id"))
    counts = dict(Counter(row["kind"] for row in rows))
    expected = {"region": 16, "landmark": 87, "connection": 105, "checkpoint": 14, "major_puzzle": 12,
                "minor_challenge": 16, "collectible": 56, "enemy": 8, "enemy_variant": 4, "boss": 6,
                "optional_story": 7, "story_sequence": 15, "weapon": 5, "upgrade": 6}
    assert counts == expected, (counts, expected)
    assert len({(r["kind"], r["id"]) for r in rows}) == len(rows)
    assert all(e["a"] in points and e["b"] in points for e in atlas["edges"])
    register = {"schema": 1, "baseline_commit": BASELINE, "method": "Exact original IDs; static continuous-source evidence only. No test or play completion inferred.",
                "source_hashes": {p: hashlib.sha256((ROOT / p).read_bytes()).hexdigest() for p in ["data/campaign.json", "data/continuous_world_v4.json", "data/story_scenes.json"]},
                "counts": counts, "entries": rows,
                "unmatched_runtime_landmarks": [k for k in runtime_points if k not in points],
                "invalid_story_calls_at_baseline": sorted(set(re.findall(r'play_story\("([^"]+)"\)', all_source)) - set(scenes))}
    blueprint = {"schema": 1, "status": "shared_proposal_not_collision_geometry", "basis": "V4 atlas topology, not current horizontal runtime chain",
                 "coordinate_rule": {"positive_y": "down", "pixel_per_atlas_unit": 128, "tile_px": 16,
                                     "warning": "Survey/layout seed only. Surface geometry must be authored and jump-tested before use."},
                 "regions": [{"id": r["id"], "name": r["name"], "original_bounds_atlas": r["bounds"],
                              "purpose": r["brief"], "anchor_ids": [p["id"] for p in r["points"]]} for r in atlas["regions"]],
                 "landmarks": [{"id": p["id"], "region": p["region"], "position_px": [p["x"] * 128, p["y"] * 128],
                                "baseline_runtime": runtime_points.get(p["id"])} for p in points.values()],
                 "connections": [{**e, "proposed_polyline_px": [[x * 128, y * 128] for x, y in e["atlas_polyline"]]} for e in atlas["edges"]]}
    return register, blueprint


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    register, blueprint = build()
    for path, payload in [(TARGET, register), (TOPOLOGY, blueprint)]:
        rendered = json.dumps(payload, ensure_ascii=False, indent=2) + "\n"
        if args.check:
            assert path.read_text(encoding="utf-8") == rendered, f"Regenerate stale artifact: {path.name}"
        else:
            path.write_text(rendered, encoding="utf-8")
    print(json.dumps({"counts": register["counts"], "entries": len(register["entries"]), "invalid_baseline_story_calls": register["invalid_story_calls_at_baseline"], "validation": "passed"}))


if __name__ == "__main__":
    main()
