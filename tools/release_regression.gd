extends SceneTree
## Release regressions through the same game scene and UI entry points as play.

const Main = preload("res://scenes/main.tscn")
const SaveData = preload("res://scripts/save_data.gd")
const Rules = preload("res://scripts/rules.gd")
const Assets = preload("res://scripts/asset_manifest.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", message)

func press_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	root.push_input(event)

func finish_at(g, cleared: bool, seconds: float) -> void:
	g.correct = int(g.lvl.target_correct) if cleared else 0
	g.elapsed = seconds
	g._finish(cleared, "" if cleared else "time_up")

func run() -> void:
	check(Assets.FONT_HUD_SC.get_font_name().begins_with("Noto Sans SC"), "fallback uses the OFL-licensed Noto Sans SC")
	var missing_han := ""
	for locale: Dictionary in I18n.STRINGS.values():
		for line: String in locale.values():
			for ch in line:
				var cp: int = ch.unicode_at(0)
				if cp >= 0x3400 and cp <= 0x9fff and not Assets.FONT_HUD.has_char(cp) \
					and not Assets.FONT_HUD_SC.has_char(cp) and not missing_han.contains(ch):
					missing_han += ch
	check(missing_han.is_empty(), "shipped fonts cover all translated Han characters " + missing_han)
	var effects: Array = Assets.SFX.values() + Assets.HIT_TONES + [Assets.SHIELD_BREAK]
	check(effects.all(func(effect: AudioStream):
		return effect.resource_path.begins_with("res://audio/sfx/") and effect.get_length() > 0.0),
		"every sound effect uses the original audio/sfx bank")
	var save := SaveData.new()
	save.path = "user://release-schema-test.json"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save.path + suffix)
	save.add_points(125)
	check(save.save_file() and save.save_file(), "save fixture has two valid generations")
	var file := FileAccess.open(save.path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	save.load_file()
	check(save.points() == 125, "empty JSON recovers its healthy backup")
	check(save.save_file(), "recovered save can be written")
	var backup = SaveData._read_save(save.path + ".bak")
	check(backup is Dictionary and int(backup.get("points", 0)) == 125, "recovery retains the healthy backup")
	check(save._get_yesterday_string("2028-03-01") == "2028-02-29", "daily calendar crosses leap day in local dates")
	save.record_daily_clear(100, "2028-03-01")
	var daily := save.record_daily_clear(94, "2028-03-02")
	check(daily.streak == 2 and save.check_daily_status("2028-03-04").streak == 0, "streaks carry across yesterday and expire after a missed day")
	check(save.record_daily_clear(100, "2028-03-01").points_awarded == 0, "rolling the clock back does not award an old Daily twice")

	var g = Main.instantiate()
	g.save_path = "user://release-game-test.json"
	g.instant_transitions = true
	root.add_child(g)
	g.save.clear_all()
	g.show_select()
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	root.push_input(start)
	check(not g.endless_box.visible, "the gamepad honors the Endless unlock")
	g.show_select()
	g.save.record("1-BOSS", "short", 1, 60.0)
	g.start_daily_run()
	var first_rows: Array = g.rows.map(func(row): return row.kana.duplicate())
	for _i in 5:
		g.reset_run()
		check(g.rows.map(func(row): return row.kana) == first_rows, "Daily retry keeps the same opening questions")
	var points: int = g.save.points()
	finish_at(g, true, 35.0)
	check(g.last_points == 100 and g.save.points() - points == g.last_points, "Daily award matches advertised and credited points")
	g.reset_run()
	finish_at(g, false, 60.0)
	check("完成" not in g.lbl_result_heading.text and "完美過關" not in g.lbl_card_acc_sub.text,
		"zero-answer failure is presented as a loss")

	g.show_select()
	g.choose_level(0)
	finish_at(g, true, 35.0)
	g.show_settings()
	g.btn_show_kana.pressed.emit()
	g.hide_settings()
	g.choose_level(0)
	finish_at(g, true, 26.0)
	check(is_equal_approx(float(g.save.get_record("1-1").best_time), 35.0)
		and not g.res_badge.visible and not g.rank_box.visible and not g.save.is_achievement_unlocked("three_stars"),
		"assisted clear cannot overwrite a ranked time or mint a star achievement")
	g.save.set_setting("show_kana", false)
	var samples := []
	for fps in [20, 30, 60]:
		g.start_endless()
		g.start_run()
		g.ctrl.holding = true
		g.ctrl.speed = g.ctrl.max_speed
		for _i in fps:
			g._tick(1.0 / float(fps))
		samples.append(g.endless_score)
	check(samples == [26, 26, 26], "distance score at 38 km/h is identical at 20, 30 and 60 FPS")
	g.correct = 40
	g._tick(1.0 / 60.0)
	g.reset_run()
	check(is_equal_approx(float(g.rows[1].dist - g.rows[0].dist), 26.0), "Endless retry starts with Wave 1 spacing")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var distinct := true
	for _i in 30:
		var row := Rules.make_row_ex(["あ", "ア", "い", "う"], "あ", "", -1, rng, 3, {}, g.same_sound)
		distinct = distinct and row.kana.size() == 3 and not row.kana.has("ア")
	check(distinct, "a mixed-script question has three choices with distinct sounds")
	check(g._get_endless_pool_for_tier(3).has("が"), "Wave 4 retains earlier voiced kana")

	g.show_select()
	g.set_speed_mode("race", false)
	g.show_chart("drill")
	g.drill_speed_mode = "step"
	g.start_custom_drill()
	finish_at(g, false, 30.0)
	g.btn_select.pressed.emit()
	check(g.chart_box.visible and not g.results_box.visible and g.state == g.State.SELECT,
		"returning from Drill closes its result and returns to a menu state")
	g.hide_chart()
	check(g.speed_mode == "race", "Drill speed preference stays inside Drill")
	g.show_settings()
	g.set_language("en", false)
	g.hide_settings()
	check(g.btn_tab_hira.text == "Hiragana", "return from settings refreshes the selected locale")
	g.set_language("zh_TW", false)
	g.choose_level(0)
	g.start_run()
	press_key(KEY_W)
	press_key(KEY_SPACE)
	var release := InputEventKey.new()
	release.keycode = KEY_SPACE
	root.push_input(release)
	check(g.ctrl.holding, "releasing Space leaves W acceleration active")
	var tap := InputEventScreenTouch.new()
	tap.position = root.get_visible_rect().size * Vector2(0.8, 0.6)
	tap.pressed = true
	g._touch(tap)
	tap.pressed = false
	g._touch(tap)
	check(g.lane == 2, "a short tap on the right of the track moves right")
	var mastery: Dictionary = g.save.data.mastery.duplicate(true)
	recovery_tests(g)
	g.save.data.mastery = mastery
	g.reset_run()
	g.start_run()
	var active: Dictionary = g.active_row()
	var target: String = active.kana[active.target]
	g.player_x = g.lane_x((active.target + 1) % 3)
	g._resolve(active)
	finish_at(g, false, 48.0)
	save.path = g.save.path
	save.load_file()
	check(int(save.get_kana_stat(target).get("wrong", 0)) == 1, "failed runs persist their mistakes")
	g.btn_review.pressed.emit()
	g.results.btn_focus_drill.pressed.emit()
	check(g.is_drill and g.lvl.target_correct == 5 and g.lvl.kana == [target] and g.rows[0].kana.size() == 3,
		"focused review starts five questions with sound-distinct choices even for one missed kana")
	g.show_select()
	g.save.add_points(300)
	g.btn_shop.pressed.emit()
	g.save.path = "user://missing-release-test-directory/save.json"
	var buttons: Array = g.shop_list.find_children("*", "Button", true, false)
	buttons.reverse()
	for button in buttons:
		if button.text == "150 點":
			button.pressed.emit()
			break
	check(g.progress_pending and "未存檔" in g.lbl_shop_points.text and g.save.get_upgrade_level("hp_level") == 1,
		"shop displays a failed write after applying a purchase")
	g.save.path = g.save_path
	g._retry_save()
	save.path = g.save.path
	save.load_file()
	check(not g.progress_pending and save.get_upgrade_level("hp_level") == 1, "shop retry persists the purchase exactly once")
	g.show_select()
	g.instant_transitions = false
	var old_level: String = g.level_id
	press_key(KEY_1)
	press_key(KEY_2)
	check(g.is_transitioning and g.level_id == old_level, "another shortcut does not switch the level during a fade")
	await create_timer(0.5).timeout
	check(g.level_id == "1-1" and g.state == g.State.READY, "accepted transition reaches its ready screen")
	g._release_inputs()
	g.queue_free()
	g = null
	await create_timer(0.15).timeout
	print("RELEASE REGRESSION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func recovery_tests(g) -> void:
	var first: Dictionary = g.active_row()
	g.player_x = g.lane_x((int(first.target) + 1) % 3)
	g._resolve(first)
	var retry: Dictionary = g.active_row()
	g._update_hud()
	check(retry.retry and g.lbl_listen.text == I18n.t("HUD_RETRY_CUE", "回擊"),
		"wrong hit gives the next question a visible recovery cue")
	var before: float = g.clock()
	g.elapsed += 1.0
	g.player_x = g.lane_x(int(retry.target))
	g._resolve(retry)
	check(is_equal_approx(g.clock(), before + 1.0 - 0.65) and g.wrong == 1 and g.correct == 1,
		"correcting a retry earns back 0.65 seconds and keeps the original mistake")
	var fresh: Dictionary = g.active_row()
	before = g.clock()
	g.player_x = g.lane_x(int(fresh.target))
	g._resolve(fresh)
	check(is_equal_approx(g.clock(), before), "ordinary correct answers give no recovery bonus")
	g.reset_run()
	g.start_run()
	var approaching: Dictionary = g.active_row()
	g.ctrl.speed = 10.0
	g.player_dist = float(approaching.dist) - 14.0
	g._update_hud()
	check(not is_instance_valid(g.get("lbl_dash_ready")) or not g.get("lbl_dash_ready").visible,
		"dash advice stays hidden outside impact range")
	g.player_dist = float(approaching.dist) - 3.0
	g._update_hud()
	check(is_instance_valid(g.get("lbl_dash_ready")) and g.get("lbl_dash_ready").visible,
		"dash advice appears within impact range")
	g.player_dist = float(approaching.dist) - 0.35
	g.player_x = g.lane_x(int(approaching.target))
	g.lane = int(approaching.target)
	g.dash_timer = 0.02
	g._tick(0.05)
	check(g.dash_hits == 1, "contact during the last 20 ms of a dash receives the bonus at 20 FPS")
