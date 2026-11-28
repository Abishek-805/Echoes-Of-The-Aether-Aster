extends SceneTree
var failures: int = 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var presenter: CanvasLayer = load("res://systems/story_sequence.gd").new()
	root.add_child(presenter)
	presenter.scenes = {"TEST": {"title": "Test", "lines": [
		{"speaker": "Aster", "text": "Observed clue."},
		{"speaker": "Orion", "text": "Unseen answer."}], "set_flags": {"DONE": true}}}
	var completions: Array = []
	presenter.sequence_finished.connect(func(id: String, flags: Dictionary) -> void: completions.append([id, flags]))
	check(presenter.play("TEST"), "Scene should start")
	check(paused and presenter.transcript.size() == 1, "First displayed line should be logged with world paused")
	presenter.open_history()
	check(presenter.history_text.text.contains("Observed clue.") and not presenter.history_text.text.contains("Unseen answer."), "History must contain only seen lines")
	presenter.advance()
	check(presenter.line_index == 0 and completions.is_empty(), "History must not advance dialogue or apply flags")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	presenter._unhandled_input(cancel)
	check(not presenter.history_open and presenter.busy and paused, "Cancel closes history without skipping scene or unpausing")
	presenter.advance()
	check(presenter.transcript.size() == 2, "Next line should append to transcript")
	presenter.finish_scene()
	check(not paused and completions.size() == 1 and completions[0][1].get("DONE", false), "Completion should preserve flags and restore pause state")
	paused = true
	presenter.play("TEST")
	presenter.finish_scene()
	check(paused, "Scene launched from paused world must preserve pause")
	paused = false
	print("DIALOGUE_HISTORY_CONTRACT failures=", failures)
	quit(1 if failures else 0)
