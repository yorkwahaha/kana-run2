extends RefCounted
## Anonymous, local observations for the optional first-player build.

const LATEST := "user://rebuild_playtest_latest.json"
var path := LATEST
var report := {"schema": 1, "session": "%d-%08x" % [int(Time.get_unix_time_from_system()), randi()], "attempts": []}
var current: Dictionary = {}
var _started_ms := 0
var _replays := {}

func begin(route_id: int) -> void:
	current = {
		"route": route_id, "completed": false, "first_duo_s": null, "active_s": 0.0,
		"wall_s": 0.0, "next_action": "", "answers": [],
	}
	report.attempts.append(current)
	_started_ms = Time.get_ticks_msec()
	_replays.clear()

func section(index: int, active_seconds: float) -> void:
	if index == 3:
		current.first_duo_s = snappedf(active_seconds, 0.001)

func replay(index: int) -> void:
	_replays[index] = int(_replays.get(index, 0)) + 1

func answer(event: Dictionary, mode: String, guide: bool, active_seconds: float) -> void:
	current.answers.append({
		"index": event.index + 1, "kana": event.kana, "selected": event.selected, "ok": event.ok,
		"review": event.review, "guide": guide, "mode": mode, "replays": int(_replays.get(event.index, 0)),
	})
	_stamp(active_seconds)

func end(completed: bool, active_seconds: float) -> void:
	current.completed = completed
	_stamp(active_seconds)

func pick(action: String) -> void:
	if current.completed and current.next_action.is_empty():
		current.next_action = action

func _stamp(active_seconds: float) -> void:
	current.active_s = snappedf(active_seconds, 0.001)
	current.wall_s = float(Time.get_ticks_msec() - _started_ms) / 1000.0

func write() -> bool:
	if report.attempts.is_empty():
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(report, "  "))
	file.close()
	return written
