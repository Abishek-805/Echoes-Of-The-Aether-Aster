extends RefCounted
## Opt-in local playtest diagnostics (`[F9]` snapshot or Pause Menu toggle).
## Disabled by default during normal play and automated test suites.

const LOG_PATH := "user://aster_playtest_log.json"
const MAX_EVENTS := 48

var enabled: bool = false
var events: Array[Dictionary] = []

func record(kind: String, detail: String = "") -> void:
	if not enabled:
		return
	events.append({
		"t_ms": Time.get_ticks_msec(),
		"kind": kind,
		"detail": detail,
	})
	if events.size() > MAX_EVENTS:
		events.pop_front()

func write_snapshot(world: Node2D, reason: String = "manual") -> Dictionary:
	var p: CharacterBody2D = world.get("player")
	var payload := {
		"reason": reason,
		"enabled": enabled,
		"uptime_sec": snappedf(float(Time.get_ticks_msec()) * 0.001, 0.01),
		"region": str(world.get("current_region")),
		"checkpoint": str(world.get("checkpoint")),
		"player_pos": [snappedf(p.position.x, 0.1), snappedf(p.position.y, 0.1)] if is_instance_valid(p) else [0.0, 0.0],
		"hp": snappedf(float(p.get("hp")), 0.1) if is_instance_valid(p) else 0.0,
		"max_hp": snappedf(float(p.get("max_hp")), 0.1) if is_instance_valid(p) else 0.0,
		"energy": snappedf(float(p.get("energy")), 0.1) if is_instance_valid(p) else 0.0,
		"capacity": snappedf(float(p.get("capacity")), 0.1) if is_instance_valid(p) else 0.0,
		"weapon": str(p.get("weapon_id")) if is_instance_valid(p) else "",
		"heat": snappedf(float(p.get("heat")), 0.1) if is_instance_valid(p) else 0.0,
		"discovered_count": (world.get("discovered") as Dictionary).size(),
		"explored_cells": (world.get("explored_cells") as Dictionary).size(),
		"flags_count": (world.get("flags") as Dictionary).size(),
		"fps": Engine.get_frames_per_second(),
		"static_mem_mb": snappedf(float(OS.get_static_memory_usage()) / 1048576.0, 0.01),
		"recent_events": events.duplicate(true),
	}
	var file := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload, "  ") + "\n")
	return payload
