extends RefCounted
var history: Array[Dictionary] = []
var damage_log: Array[Dictionary] = []
var cooldown: float = 0
var elapsed: float = 0
var playback: Array[Dictionary] = []
var playing: bool = false
var cursor: float = 0
var origin := Vector2.ZERO
var recovered: bool = false
var completions: int = 0
var moved_during_activation: bool = false
var saved_shutter_collision: bool = false
var last_attempt: Dictionary = {}
var last_fail_reason: String = ""
var last_fail_code: String = ""

func get_readiness(body: CharacterBody2D) -> Dictionary:
    var hist_sec := float(history.size()) / 60.0
    var ee_avail := float(body.energy) if body != null else 0.0
    var ee_req := float(body.rewind_cost) if body != null else 25.0
    var info := {
        "ready": false,
        "code": "",
        "reason": "",
        "history_seconds": hist_sec,
        "cooldown_remaining": cooldown,
        "ee_available": ee_avail,
        "ee_required": ee_req,
        "safe_index": -1,
    }
    if body == null:
        info["code"] = "locked"
        info["reason"] = "Player unavailable"
        return info
    if playing:
        info["code"] = "playing"
        info["reason"] = "Already rewinding"
        return info
    if not body.rewind_unlocked:
        info["code"] = "locked"
        info["reason"] = "Ability locked"
        return info
    if cooldown > 0.0:
        info["code"] = "cooldown"
        info["reason"] = "Cooldown active (%.1fs)" % cooldown
        return info
    if body.energy < body.rewind_cost:
        info["code"] = "low_ee"
        info["reason"] = "Insufficient energy (%.0f/%.0f EE)" % [body.energy, body.rewind_cost]
        return info
    if history.size() < 15:
        info["code"] = "low_history"
        info["reason"] = "Insufficient recorded history (%.2fs / 0.25s)" % hist_sec
        return info
    var valid := -1
    for i in range(history.size()):
        if safe(body, history[i].at, str(history[i].get("domain", "legacy-screen"))):
            valid = i
            break
    if valid < 0:
        info["code"] = "no_safe_dest"
        info["reason"] = "No safe destination"
        return info
    info["ready"] = true
    info["code"] = "ready"
    info["reason"] = "Ready"
    info["safe_index"] = valid
    return info

func clear_history(body: CharacterBody2D = null) -> void:
    if body != null:
        if playing:
            body.set_collision_mask_value(5, saved_shutter_collision)
        if body.has_method("_on_rewind_finished"):
            body.call("_on_rewind_finished")
    saved_shutter_collision = false
    history.clear()
    damage_log.clear()
    playback.clear()
    playing = false
    moved_during_activation = false
    last_attempt = {"active": false, "completed": false, "blocked": false, "fail_reason": "", "fail_code": "", "id": completions}

func has_history_in_zone(min_x: float, max_x: float, min_y: float, max_y: float, expected_domain: String = "") -> bool:
    for sample: Dictionary in history:
        var sdom := str(sample.get("domain", "legacy-screen"))
        if not expected_domain.is_empty() and sdom != expected_domain:
            continue
        var pt: Vector2 = sample.at
        if pt.x >= min_x and pt.x <= max_x and pt.y >= min_y and pt.y <= max_y:
            return true
    return false
func record(body: CharacterBody2D, dt: float) -> void:
    elapsed += dt
    damage_log = damage_log.filter(func(event: Dictionary) -> bool: return elapsed-float(event.time)<6.0)
    if playing:
        return
    history.append({"at":body.global_position,"velocity":body.velocity,"hp":body.hp,"time":elapsed,
        "domain":str(body.get_meta("rewind_domain_id","legacy-screen"))})
    while history.size()>360 or (not history.is_empty() and elapsed-float(history[0].time)>6.0):
        history.pop_front()
func damage(amount: float) -> void:
    damage_log.append({"time":elapsed,"amount":amount,"used":false})
func safe(body: CharacterBody2D, at: Vector2, domain: String = "") -> bool:
    var current_domain := str(body.get_meta("rewind_domain_id","legacy-screen"))
    if not domain.is_empty() and domain != current_domain:
        return false
    if body.has_meta("rewind_safe_bounds"):
        var bounds: Variant = body.get_meta("rewind_safe_bounds")
        if bounds is Rect2 and not bounds.has_point(at):
            return false
    elif at.y>330 or at.x<12 or at.x>628:
        return false
    var query := PhysicsShapeQueryParameters2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(17,35)
    query.shape = shape
    query.transform = Transform2D(0,at)
    query.collision_mask = 1
    query.exclude = [body.get_rid()]
    return body.get_world_2d().direct_space_state.intersect_shape(query).is_empty()
func begin(body: CharacterBody2D) -> bool:
    var readiness := get_readiness(body)
    if not bool(readiness["ready"]):
        last_fail_code = str(readiness["code"])
        last_fail_reason = str(readiness["reason"])
        last_attempt["fail_code"] = last_fail_code
        last_attempt["fail_reason"] = last_fail_reason
        last_attempt["blocked"] = (last_fail_code == "blocked_path")
        return false
    var valid: int = int(readiness["safe_index"])
    last_fail_code = ""
    last_fail_reason = ""
    origin = body.global_position
    playback = history.slice(valid)
    cursor = float(playback.size()-1)
    body.energy -= body.rewind_cost
    saved_shutter_collision = body.get_collision_mask_value(5)
    body.set_collision_mask_value(5,false)
    playing = true
    recovered = false
    moved_during_activation = false
    if body.has_method("_on_rewind_started"):
        body.call("_on_rewind_started")
    last_attempt = {
        "active": true,
        "completed": false,
        "blocked": false,
        "fail_code": "",
        "fail_reason": "",
        "domain": str(body.get_meta("rewind_domain_id", "legacy-screen")),
        "start_pos": origin,
        "end_pos": origin,
        "min_x": origin.x,
        "max_x": origin.x,
        "id": completions + 1,
    }
    return true
func tick(body: CharacterBody2D, dt: float) -> bool:
    cooldown = maxf(0,cooldown-dt)
    if not playing:
        return false
    var next: float = maxf(0,cursor-dt*float(playback.size())/0.75)
    var index: int = int(cursor)
    var blocked: bool = false
    while index>=int(next):
        var at: Vector2 = playback[index].at
        var sample_domain := str(playback[index].get("domain","legacy-screen"))
        # Move physically along the recorded path; never teleport through an ordinary wall.
        if not safe(body,at,sample_domain) or body.test_move(body.global_transform, at-body.global_position):
            blocked = true
            break
        moved_during_activation = moved_during_activation or body.global_position.distance_squared_to(at)>0.01
        body.global_position = at
        last_attempt["min_x"] = minf(float(last_attempt.get("min_x", at.x)), at.x)
        last_attempt["max_x"] = maxf(float(last_attempt.get("max_x", at.x)), at.x)
        last_attempt["end_pos"] = at
        index -= 1
    cursor = next
    if cursor<=0 or blocked:
        if blocked and not moved_during_activation:
            # A newly closed route can invalidate the path before playback moves.
            # Keep Aster where he is and refund the activation cost exactly once.
            body.energy = minf(body.capacity,body.energy+body.rewind_cost)
            body.velocity = Vector2.ZERO
            playing = false
            cooldown = 0.0
            body.set_collision_mask_value(5,saved_shutter_collision)
            saved_shutter_collision = false
            moved_during_activation = false
            last_attempt["active"] = false
            last_attempt["blocked"] = true
            last_attempt["completed"] = false
            last_fail_code = "blocked_path"
            last_fail_reason = "Blocked return path"
            last_attempt["fail_code"] = last_fail_code
            last_attempt["fail_reason"] = last_fail_reason
            history.clear()
            playback.clear()
            if body.has_method("_on_rewind_finished"):
                body.call("_on_rewind_finished")
            return true
        var destination: Dictionary = playback[maxi(0,index+1)] if blocked else playback[0]
        var eligible: float = 0
        for event: Dictionary in damage_log:
            if not event.used and event.time>=destination.time:
                eligible += event.amount
                event.used = true
        body.hp = minf(body.max_hp,body.hp+minf(floorf(eligible*0.5),maxf(0,float(destination.hp)-body.hp)))
        body.velocity = Vector2.ZERO
        playing = false
        completions += 1
        last_attempt["active"] = false
        last_attempt["blocked"] = blocked
        last_attempt["completed"] = (not blocked) and moved_during_activation and safe(body, body.global_position, str(last_attempt.get("domain", "legacy-screen")))
        if blocked:
            last_fail_code = "blocked_path"
            last_fail_reason = "Blocked return path"
        last_attempt["fail_code"] = last_fail_code
        last_attempt["fail_reason"] = last_fail_reason
        last_attempt["end_pos"] = body.global_position
        last_attempt["id"] = completions
        cooldown = body.rewind_delay
        body.set_collision_mask_value(5,saved_shutter_collision)
        saved_shutter_collision = false
        moved_during_activation = false
        history.clear()
        playback.clear()
        if body.has_method("_on_rewind_finished"):
            body.call("_on_rewind_finished")
    return true
