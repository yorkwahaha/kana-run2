extends SceneTree

var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	failures += int(not ok)
	print("PASS " if ok else "FAIL ", message)

func _initialize() -> void:
	var resource_path := "res://scripts/rebuild/playtest.gd"
	if not ResourceLoader.exists(resource_path):
		check(false, "playtest records a run, its lane choices, and first voluntary action")
		quit(1)
		return
	var script := load(resource_path) as Script
	var trial = script.new()
	trial.path = "user://test_rebuild_playtest.json"
	trial.begin(0)
	trial.section(3, 188.5)
	trial.replay(44)
	trial.answer({"index": 44, "kana": "お", "ok": false, "selected": "い", "review": false}, "duo_first", false, 191.4)
	trial.answer({"index": 45, "kana": "あ", "ok": true, "selected": "あ", "review": false}, "duo_second", false, 198.0)
	trial.answer({"index": 46, "kana": "お", "ok": true, "selected": "お", "review": true}, "look", false, 202.0)
	trial.end(true, 270.0)
	trial.pick("retry")
	trial.pick("home")
	trial.begin(0)
	trial.answer({"index": 0, "kana": "あ", "ok": true, "selected": "あ", "review": false}, "learn", true, 5.4)
	trial.end(false, 8.0)
	check(trial.write(), "trial saves anonymous JSON locally")
	var data := JSON.parse_string(FileAccess.get_file_as_string(trial.path)) as Dictionary
	var first: Dictionary = data.attempts[0]
	var second: Dictionary = data.attempts[1]
	check(first.completed and first.next_action == "retry", "only the first voluntary action is kept")
	check(first.first_duo_s == 188.5 and first.active_s == 270.0, "records time to duo and active time at finish")
	check(first.answers[0].replays == 1 and first.answers[1].mode == "duo_second", "records replay and second-sound outcome per gate")
	check(first.answers[2].review and first.answers[2].ok, "separates recovery answers from initial ones")
	check(not second.completed and second.answers[0].guide and second.active_s == 8.0, "partial replay is kept separately from a completed run")
	check(data.keys().all(func(k): return k in ["schema", "session", "attempts"]), "report has an anonymous trial schema")
	print("REBUILD PLAYTEST: %d checks, %d failures" % [checks, failures])
	quit(int(failures != 0))
