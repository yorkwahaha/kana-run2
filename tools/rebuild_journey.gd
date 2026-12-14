extends SceneTree

const Scene := preload("res://scenes/rebuild.tscn")
var game
var failures := 0
var checks := 0
var output := ""
var missing_glyphs: Dictionary = {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			output = arg
			break
	run.call_deferred()

func check(ok: bool, evidence: String) -> void:
	checks += 1
	failures += int(not ok)
	print("PASS " if ok else "FAIL ", evidence)

func key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	root.push_input(ev, true)

func pad(button: JoyButton, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = down
	ev.pressure = float(down)
	root.push_input(ev, true)

func touch(position: Vector2, down: bool, finger := 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = position
	ev.pressed = down
	root.push_input(ev, true)

func click(button: Button) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = button.get_global_rect().get_center()
		ev.pressed = down
		root.push_input(ev, true)

func snapshot(name: String) -> void:
	for controls in [game.labels, game.buttons]:
		for control in controls:
			if control.is_visible_in_tree():
				var font: Font = control.get_theme_font("font")
				for ch in control.text:
					if ch not in ["\n", "\r", "\t"] and not font.has_char(ch.unicode_at(0)):
						missing_glyphs[ch] = control.text
	if output.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png(output.path_join(name + ".png")) == OK, "saved render " + name)

func run() -> void:
	if output.is_empty():
		root.size = Vector2i(390, 844)
	else:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	game = Scene.instantiate()
	game.records_path = "user://test_rebuild_journey.cfg"
	var initial_records := FileAccess.get_file_as_string(game.records_path)
	root.add_child(game)
	if game.playtest != null:
		game.playtest.path = "user://automated_rebuild_playtest.json"
	await process_frame
	await process_frame
	var primary: Button = game.start_button if game.playtest != null else game.quick_button
	check(game.title_screen.visible and primary.has_focus(), "the primary start action is visible and focused")
	var vp := root.get_visible_rect()
	check(vp.grow(1.0).encloses(game.start_button.get_global_rect()), "start button remains within the canvas")
	if game.playtest != null:
		check(game.quick_button == null, "first-time playtest keeps a single opening route")
	else:
		check(game.quick_button.visible and vp.grow(1.0).encloses(game.quick_button.get_global_rect()),
			"the quick route is visible and in reach from the title")
	await snapshot("01-title")
	if game.playtest == null:
		key(KEY_DOWN, true)
		key(KEY_DOWN, false)
		check(game.start_button.has_focus(), "keyboard can still choose the full training route")
	key(KEY_ENTER, true)
	key(KEY_ENTER, false)
	await process_frame
	check(game.state == game.State.RUNNING and game.route.gates.size() == 60 and game.voice.stream == game.VOICE["あ"],
		"Enter starts the opening lesson and plays the first vowel")
	game.set_process(false)
	var scenery_start: float = game.route.distance_m
	for _i in 15:
		game._process(0.1)
	check(game.route.distance_m > scenery_start and game.route.lane == 1.0,
		"roadside scenery advances while the runner stays in one lane")
	var near_motion: float = game.track._depth(6.0) - game.track._depth(8.0)
	var far_motion: float = game.track._depth(46.0) - game.track._depth(48.0)
	check(is_equal_approx(game.track._depth(0.0), 1.0) and near_motion > far_motion and far_motion > 0.0,
		"shared projection puts stone contact on the line and moves nearby objects faster")
	await snapshot("02-learning")
	key(KEY_LEFT, true)
	key(KEY_LEFT, false)
	check(game.route.target_lane == 0, "left arrow switches lane")
	pad(JOY_BUTTON_DPAD_RIGHT, true)
	pad(JOY_BUTTON_DPAD_RIGHT, false)
	check(game.route.target_lane == 1, "gamepad D-pad switches lane")
	var right: Vector2 = game.size * Vector2(0.83, 0.75)
	touch(right, true)
	touch(right, false)
	check(game.route.target_lane == 2, "tap chooses the right lane")
	var mid: Vector2 = game.size * Vector2(0.55, 0.72)
	touch(mid, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = mid - Vector2(game.size.x * 0.12, 0)
	root.push_input(drag, true)
	touch(drag.position, false)
	check(game.route.target_lane == 1, "swipe changes one lane without applying a second tap")
	var boost: Vector2 = game.sprint_button.get_global_rect().get_center()
	touch(boost, true, 1)
	touch(right, true)
	touch(right, false)
	check(game.sprint_inputs.has("finger") and game.route.target_lane == 2, "two fingers can hold sprint and steer independently")
	touch(right, false, 1)
	check(game.sprint_inputs.is_empty(), "a sprint finger released away from its button clears sprint")
	var frozen: float = game.route.elapsed
	var frozen_scenery: float = game.route.distance_m
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._process(0.1)
	check(game.state == game.State.PAUSED and game.voice.stream_paused and is_equal_approx(game.route.elapsed, frozen)
		and is_equal_approx(game.route.distance_m, frozen_scenery),
		"backgrounding pauses simulation, scenery and broadcast")
	await snapshot("03-pause")
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	check(game.state == game.State.RUNNING and not game.voice.stream_paused, "Escape resumes the same gate")
	key(KEY_E, true)
	key(KEY_E, false)
	check(game.voice.playing and game.voice.stream == game.VOICE[game.route.current().kana], "E replays the active vowel")
	if game.playtest != null:
		game._process(0.1)
		check(game.music.volume_db <= -27.0 and game.voice.volume_db == -1.0, "the music ducks below the active kana sample")
		game.voice.stop()
		for _i in 4:
			game._process(0.1)
		check(is_equal_approx(game.music.volume_db, -17.0), "the music returns to its standard volume after the voice")
	var frames := 0
	var took_preview := false
	var took_look := false
	var took_duo := false
	var took_duo_second := false
	var took_error := false
	while game.state == game.State.RUNNING and frames < 4000:
		frames += 1
		var gate: Dictionary = game.route.current()
		var target: int = ((int(gate.target) + 1) % 3) if game.route.index == 1 else int(gate.target)
		steer(target)
		if gate.mode in [game.route.PREVIEW, game.route.LOOK] and not game.sprint_inputs.has("key_%d" % KEY_SPACE):
			key(KEY_SPACE, true)
		if game.route.index == 2 and not took_error:
			took_error = true
			await snapshot("04-correction")
		if gate.mode == game.route.PREVIEW and not took_preview and game.route.progress >= 0.53:
			took_preview = true
			await snapshot("05-preview")
		if gate.mode == game.route.LOOK and not took_look and game.route.progress >= 0.20:
			took_look = true
			await snapshot("06-look")
		if gate.mode == game.route.DUO_FIRST and not took_duo and game.route.progress >= 0.37:
			took_duo = true
			check(game.voice_queue == [game.route.gates[game.route.index + 1].kana] or game.voice.stream == game.VOICE[game.route.gates[game.route.index + 1].kana],
				"first dual gate queues the second actual sample in order")
			await snapshot("07-duo")
		if gate.mode == game.route.DUO_SECOND and not took_duo_second and game.route.progress >= 0.37:
			took_duo_second = true
			await snapshot("07b-duo-second")
		game._process(0.1)
	check(game.state == game.State.RESULTS and game.route.correct == 59 and game.route.wrong == 1, "finishes the full district through normal input")
	var finish: float = game.route.gates.back().distance_m
	check(is_equal_approx(game.route.distance_m, finish),
		"scenery reaches the finish without jumping an extra gate")
	game._process(0.25)
	check(game.route.distance_m > finish and game.track.arrival_age > 0.0,
		"the results transition keeps advancing the same world")
	check(game.route.recovered.has("い") and game.route.sprint_hits > 0, "recovers the wrong vowel and scores fast-line hits")
	check(game.next_button.visible and game.next_button.has_focus(), "result offers the next district")
	if not output.is_empty():
		for _i in 10:
			game._process(0.1)
		await create_timer(0.8).timeout
	await snapshot("08-result")
	if game.playtest != null:
		var data := JSON.parse_string(FileAccess.get_file_as_string(game.playtest.path)) as Dictionary
		var attempt: Dictionary = data.attempts[0]
		check(attempt.completed and attempt.answers.size() == 60 and attempt.first_duo_s > 0.0,
			"trial mode writes a finished route and its gate results")
		check(attempt.answers[0].replays == 1 and attempt.answers.any(func(a): return a.review and a.ok),
			"actual replay input and recovered sound appear in the report")
		check(FileAccess.get_file_as_string(game.records_path) == initial_records,
			"trial mode uses a fresh profile and leaves the ordinary high-score file intact")
	else:
		var record := ConfigFile.new()
		check(record.load(game.records_path) == OK and int(record.get_value("best", "route_0", -1)) >= game.route.score,
			"best score is readable from the isolated rebuild save")
	await process_frame
	click(game.retry_button)
	check(game.state == game.State.RUNNING and game.route.index == 0 and game.route.route_id == 0, "retry returns to the same seeded route")
	if game.playtest != null:
		check(game.playtest.report.attempts[0].next_action == "retry" and game.playtest.report.attempts.size() == 2,
			"the actual Retry button records the voluntary choice before opening run two")
	game._show_title()
	await process_frame
	click(game.open_next_button)
	check(game.state == game.State.RUNNING and game.route.current().kana == "か", "next district opens with the K row")
	await snapshot("09-next-route")
	if game.playtest == null:
		await check_quick_journey()
	check(took_duo_second and missing_glyphs.is_empty(),
		"each visible control's selected font covers text, including the second dual gate: " + str(missing_glyphs))
	game.queue_free()
	await process_frame
	game = null
	var audio_shutdown := Time.get_ticks_msec() + 225
	while Time.get_ticks_msec() < audio_shutdown:
		await process_frame
	print("REBUILD JOURNEY: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))

func check_quick_journey() -> void:
	game._show_title()
	await process_frame
	await snapshot("10-quick-title")
	check(game.quick_button.has_focus(), "regular play opens on the arcade route")
	check(game.station_chips.size() == game.BASIC_STATIONS and not game.station_chips[0].disabled,
		"title offers the basic station chips and the first station is open")
	click(game.title_settings_button)
	check(game.settings_overlay.visible and game.music_slider != null and game.sfx_slider != null,
		"title settings open with music and effects sliders")
	check(game.reset_button != null and (game.reset_button.text.contains("RESET") or game.reset_button.text.contains("清除")),
		"settings offer a two-step record reset")
	game.music_slider.value = 3.0
	check(is_equal_approx(game.music_offset_db, 3.0), "music slider applies its decibel offset live")
	game.music_slider.value = 0.0
	while game.bgm_override != -1:
		game._cycle_bgm()
	await process_frame
	await process_frame
	click(game.bgm_button)
	await process_frame
	await process_frame
	check(game.bgm_override == 0 and game.bgm_button.text.contains("BGM"),
		"settings cycle the BGM track override")
	for _i in game.BGM_NAMES.size():
		game._cycle_bgm()
	check(game.bgm_override == -1 and (game.bgm_button.text.contains("AUTO") or game.bgm_button.text.contains("自動")),
		"BGM cycle wraps back to the automatic station track")
	await process_frame
	await process_frame
	click(game.lang_button)
	await process_frame
	await process_frame
	check(game.lang == 1 and game.lang_button.text.contains("EN"), "settings switch the interface to English")
	click(game.lang_button)
	await process_frame
	await process_frame
	check(game.lang == 2 and game.lang_button.text.contains("日本語"), "settings switch the interface to Japanese")
	await snapshot("22-settings-ja")
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	check(not game.settings_overlay.visible, "Escape closes settings without leaving the title")
	game.quick_button.grab_focus()
	key(KEY_ENTER, true)
	key(KEY_ENTER, false)
	check(game.state == game.State.RUNNING and game.route.quick and game.route.gates.size() == 20
		and not game.sprint_button.disabled and not game.guide_label.visible and game.voice.stream != null,
		"arcade opens with an unassisted voiced gate and sprint immediately available")
	check(game.intro_left > 0.0 and game.countdown_label.visible and game.route.progress == 0.0,
		"the countdown holds the world at the start line before GO")
	if not game.route.quick:
		return
	await snapshot("11-quick-opening")
	check(game.skill_buttons.is_visible_in_tree() and game.rush_button.disabled and game.shield_button.disabled
		and root.get_visible_rect().grow(1.0).encloses(game.skill_buttons.get_global_rect()),
		"both skill controls start empty and within the viewport")
	var training_best: int = game.records.get_value("best", "route_0", -1)
	var saved_legacy: int = game.records.get_value("best", "route_0_quick", 9999)
	game.records.set_value("best", "route_0_quick", saved_legacy)
	var heard_surge := false
	for _frame in 430:
		if game.state != game.State.RUNNING:
			break
		steer(game.route.current().target)
		game._process(0.1)
		if not heard_surge and game.route.combo == 3:
			heard_surge = (game.track.impact.surge and game.chime.playing
				and game.streak_label.text.contains("x2") and game.music.pitch_scale == 1.0)
			await snapshot("12-first-surge")
	check(heard_surge, "third hit rings the streak chime and multiplies score while music stays in tune")
	check(game.state == game.State.RESULTS and game.route.correct == 20 and game.next_button.visible
		and game.result_rank.text == "S" and game.route.perfects >= 12, "arcade run earns S, perfect judgements and offers the K-row arcade route")
	if game.state != game.State.RESULTS:
		return
	print("QUICK RUN: %.3f seconds without sprint" % game.route.elapsed)
	var record := ConfigFile.new()
	check(record.load(game.records_path) == OK and int(record.get_value("best", "quick_0", -1)) >= game.route.score
		and int(record.get_value("best", "route_0", -1)) == training_best
		and int(record.get_value("best", "route_0_quick", -1)) == saved_legacy,
		"arcade score saves separately from training and the previous thirty-gate route")
	if not output.is_empty():
		await create_timer(0.8).timeout
	await snapshot("13-quick-result")
	click(game.next_button)
	check(game.state == game.State.RUNNING and game.route.quick and game.route.route_id == 1
		and game.route.gates.size() == 20, "the next button starts directly into the K-row arcade route")
	await process_frame
	await snapshot("14-viaduct")
	var used_rush := false
	var used_shield := false
	var shield_saved_combo := false
	for _frame in 430:
		if game.state != game.State.RUNNING:
			break
		var index: int = game.route.index
		if index == 4 and not used_rush:
			key(KEY_Q, true)
			key(KEY_Q, false)
			used_rush = game.route.rush_active and game.skill_sound.playing
			await snapshot("15-rush")
		if index == 8 and not used_shield:
			var shield_point: Vector2 = game.shield_button.get_global_rect().get_center()
			touch(shield_point, true, 2)
			touch(shield_point, false, 2)
			used_shield = game.route.shield_armed
			await snapshot("16-shield")
		var target: int = game.route.current().target
		steer((target + 1) % 3 if index == 8 else target)
		game._process(0.1)
		if game.route.index == 9 and game.track.impact.guarded:
			shield_saved_combo = game.route.combo == 8
	check(used_rush and used_shield and shield_saved_combo,
		"keyboard rush, touch shield, guarded wrong answer: %s / %s / %s" % [used_rush, used_shield, shield_saved_combo])
	check(game.state == game.State.RESULTS and game.route.correct == 19
		and game.records.has_section_key("best", "quick_1"), "K-row arcade finishes with its own record")
	for station in range(2, game.BASIC_STATIONS):
		click(game.next_button)
		check(game.state == game.State.RUNNING and game.route.route_id == station and game.route.quick
			and game.voice.stream != null and game.music.pitch_scale == 1.0, "next opens arcade station %d with its own kana and music" % (station + 1))
		await snapshot("1%d-station-%d" % [5 + station, station + 1])
		for _frame in 440:
			if game.state != game.State.RUNNING:
				break
			steer(game.route.current().target)
			game._process(0.1)
		check(game.state == game.State.RESULTS and game.route.correct == 20
			and game.records.has_section_key("best", "quick_%d" % station), "new station completes and saves its own record")
	click(game.next_button)
	check(game.state == game.State.RUNNING and game.route.route_id == game.BASIC_STATIONS
		and game.voice.stream != null, "the next button crosses into the katakana tier")
	await snapshot("18-katakana-first")
	for _frame in 440:
		if game.state != game.State.RUNNING:
			break
		steer(game.route.current().target)
		game._process(0.1)
	check(game.state == game.State.RESULTS and game.route.correct == 20, "first katakana station completes")
	game._start_run(game.ROUTE_KANA.size() - 1, true)
	check(game.state == game.State.RUNNING and game.route.route_id == game.ROUTE_KANA.size() - 1,
		"the finale station opens directly")
	for _frame in 440:
		if game.state != game.State.RUNNING:
			break
		steer(game.route.current().target)
		game._process(0.1)
	check(game.state == game.State.RESULTS and game.route.correct == 20 and not game.next_button.visible
		and game.track.BACKDROPS.size() == 4 and game.QUICK_MUSIC.size() == 10 and game.ROUTE_KANA.size() == 42,
		"forty-two stations span both scripts and both yoon sets, and the last is the finale")
	await process_frame
	click(game.retry_button)
	check(game.state == game.State.RUNNING and game.route.quick and game.route.route_id == game.ROUTE_KANA.size() - 1
		and game.route.index == 0, "retry keeps the current arcade station")
	game._show_title()
	await snapshot("19-curriculum-title")
	click(game.hub_button)
	check(game.curriculum_overlay.visible and game.curriculum_chips.size() == 42,
		"the curriculum hub lists every station across all tiers")
	await process_frame
	await process_frame
	click(game.tier_buttons[3])
	await process_frame
	await process_frame
	check(game.curriculum_chips[41].visible and not game.curriculum_chips[0].visible,
		"the katakana yoon tier shows only its own stations")
	await snapshot("20-curriculum")
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	check(not game.curriculum_overlay.visible, "Escape closes the curriculum hub")
	click(game.hub_button)
	await process_frame
	await process_frame
	click(game.romaji_button)
	await process_frame
	await process_frame
	check(game.state == game.State.RUNNING and game.route.romaji_mode
		and game.route.current().choices.all(func(c): return c in game.route.ROMAJI.values()),
		"romaji mode starts from the hub with romaji choices")
	await snapshot("21-romaji")
	game._show_title()
	check(game.open_quick_next_button.text.contains("カ行"), "the title opens the furthest station in the cleared chain")
	game.records.erase_section_key("best", "route_0")
	for station in game.ROUTE_KANA.size():
		if game.records.has_section_key("best", "quick_%d" % station):
			game.records.erase_section_key("best", "quick_%d" % station)
	game._show_title()
	check(game.open_quick_next_button.is_visible_in_tree() and game.open_quick_next_button.text.contains("か行"),
		"an older quick record keeps K-row arcade selectable from the title")
	game.records.erase_section_key("best", game.OLD_QUICK_RECORD)
	game.records.set_value("best", "quick_0", 5000)
	game.records.set_value("clear", "quick_0", 50)
	game._show_title()
	check(game.station_chips[1].disabled and game._unlocked_quick() == 0,
		"a below-A clear no longer unlocks the next station")
	game.records.set_value("clear", "quick_0", 100)
	game._show_title()
	check(not game.station_chips[1].disabled, "an A-or-better clear unlocks the next station")
	await process_frame
	await process_frame
	click(game.title_settings_button)
	await process_frame
	await process_frame
	click(game.lang_button)
	await process_frame
	await process_frame
	check(game.lang == 0, "language cycles back to Traditional Chinese")
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)

func steer(destination: int) -> void:
	while game.route.target_lane != destination:
		var arrow := KEY_LEFT if game.route.target_lane > destination else KEY_RIGHT
		key(arrow, true)
		key(arrow, false)
