extends RefCounted
## Current production coordinates; move these with the shared geographical blueprint.
## Mechanical flags are prerequisites, never granted by proximity alone.
const DATA = preload("res://data/story_scenes.json")
const TRIGGERS := {
	"CIN01_TOWN":{"at":Vector2(120,282),"requires":[],"auto":true},
	"GUILD_BRIEFING":{"at":Vector2(440,282),"requires":["INTRO_DONE"],"auto":false},
	"ARTIFICER_TUTORIAL":{"at":Vector2(780,282),"requires":["BRIEFED"],"auto":false},
	"ECHO_WARP":{"at":Vector2(4240,250),"requires":["BRIEFED","TUTORIAL_DONE"],"auto":true},
	"SURVEY_CAMP":{"at":Vector2(4820,282),"requires":["WARP"],"auto":false},
	"SURVEY_VAULT":{"at":Vector2(11400,282),"requires":["ARCHIVE_ALIGNED"],"auto":false},
	"VERAYAN_RECORD":{"at":Vector2(13000,250),"requires":["VAULT_MAP"],"auto":false},
	"SILENT_GALLERY":{"at":Vector2(13800,282),"requires":["VAULT_MAP"],"auto":false},
	"RESERVOIR_RECORD":{"at":Vector2(14600,542),"requires":["MEMORIAL_SEEN"],"auto":false},
	"ECHO_REWIND":{"at":Vector2(15440,282),"requires":["B04_DEFEATED","REWIND_ACQUIRED"],"auto":true},
	"NALORA_FRAGMENT":{"at":Vector2(16000,926),"requires":["REWIND_ACQUIRED","REWIND_TRAINED"],"auto":false},
	"FINAL_WARNING":{"at":Vector2(17000,282),"requires":["REWIND_ACQUIRED","REWIND_TRAINED"],"auto":false},
	"FOLD_GUARDIAN":{"at":Vector2(17900,282),"requires":["B06_DEFEATED"],"auto":true},
	"BROKEN_GATE":{"at":Vector2(18040,282),"requires":["B06_DEFEATED","GUARDIAN_SCENE_SEEN"],"auto":false},
	"DISTRESS_REFUGE":{"at":Vector2(18240,282),"requires":["GATE_DIAGNOSED","BEACON_ACTIVATED","SIGNAL_SENT"],"auto":true}
}

func available(scene_id: String, flags: Dictionary) -> bool:
	if not TRIGGERS.has(scene_id):
		return false
	var scene: Dictionary = DATA.data.scenes[scene_id]
	if flags.get(str(scene.complete_flag),false):
		return false
	for prerequisite: String in TRIGGERS[scene_id].requires:
		if not flags.get(prerequisite,false):
			return false
	return true

func nearest(at: Vector2, flags: Dictionary, automatic: bool) -> String:
	var result := ""
	var distance := 110.0 if automatic else 58.0
	for id: String in TRIGGERS:
		var trigger: Dictionary = TRIGGERS[id]
		if bool(trigger.auto) != automatic or not available(id,flags):
			continue
		var candidate: float = at.distance_to(trigger.at)
		if candidate < distance:
			distance = candidate
			result = id
	return result

func try_play(world: Node, automatic: bool) -> bool:
	if not world.stories_enabled or world.story_sequence.busy:
		return false
	var id := nearest(world.player.global_position,world.flags,automatic)
	return not id.is_empty() and world.play_story(id)

func prompt(at: Vector2, flags: Dictionary) -> String:
	var id := nearest(at,flags,false)
	return "" if id.is_empty() else "[E] " + str(DATA.data.scenes[id].title)
