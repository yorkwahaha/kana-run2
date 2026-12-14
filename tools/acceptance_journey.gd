extends SceneTree
## Exercise the real scene, GUI and gameplay through one input device.

const Main = preload("res://scenes/main.tscn")

var game
var device := "keyboard"
var reading := false
var failures := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg in ["keyboard", "pad", "touch"]:
			device = arg
		elif arg == "reopen":
			reading = true
	run.call_deferred()


func check(ok: bool, message: String) -> bool:
	print("PASS " if ok else "FAIL ", message)
	failures += int(not ok)
	return ok


func frames(count: int) -> void:
	for _i in count:
		await process_frame


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event, true)


func pad(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	event.pressure = float(down)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func touch(index: int, pos: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = down
	root.push_input(event, true)


func click(button: Control) -> void:
	# The headless window has no native touch-to-mouse emulation for GUI buttons.
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = down
		root.push_input(event, true)


func press(k: Key, b: JoyButton) -> void:
	if device == "pad":
		pad(b, true)
		pad(b, false)
	else:
		key(k, true)
		key(k, false)


func pedal(down: bool) -> void:
	if device == "touch":
		touch(0, game.btn_accel.get_global_rect().get_center(), down)
	elif device == "pad":
		pad(JOY_BUTTON_A, down)
	else:
		key(KEY_W, down)


func steer(wanted: int) -> void:
	for _i in abs(wanted - game.lane):
		var left: bool = wanted < game.lane
		if device == "touch":
			var rect := root.get_visible_rect()
			var pos := rect.position + rect.size * Vector2(0.2 if left else 0.8, 0.68)
			touch(1, pos, true)
			touch(1, pos, false)
		else:
			press(KEY_A if left else KEY_D, JOY_BUTTON_DPAD_LEFT if left else JOY_BUTTON_DPAD_RIGHT)


func replay() -> void:
	if device == "touch":
		var pos: Vector2 = game.btn_voice.get_global_rect().get_center()
		touch(1, pos, true)
		touch(1, pos, false)
	else:
		press(KEY_E, JOY_BUTTON_Y)


func play_run() -> void:
	pedal(true)
	for _i in 7200:
		if game.state != game.State.RUNNING:
			break
		var row = game.active_row()
		if row != null:
			var desired: int = row.target
			if game.is_tutorial_active() and game.tutorial_step == 2 and not game.tutorial_replayed:
				replay()
			elif game.level_id == "1-BOSS" and game.correct == 0 and game.wrong == 0:
				desired = (desired + 1) % 3
			steer(desired)
		await process_frame
	pedal(false)


func run() -> void:
	root.size = Vector2i(390, 844)
	game = Main.instantiate()
	game.save_path = "user://acceptance-%s.json" % device
	game.rng_seed = 583
	root.add_child(game)
	await frames(6)
	if reading:
		check(bool(game.save.get_setting("tutorial_seen", false)), "a clean process reads the completed tutorial")
		check(game.save.cleared_any("1-1") and game.save.cleared_any("1-BOSS"), "a clean process reads 1-1 and first BOSS clears")
		check(game.save.points() > 0 and game.save.is_unlocked(game.levels, 4), "points and the next stage survive reopen")
	else:
		await journey()
	game.queue_free()
	game = null
	# The fixed-FPS loop runs faster than the audio mixing thread.
	var audio_shutdown := Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < audio_shutdown:
		await process_frame
	print("ACCEPTANCE ", device, " reopen=", reading, " failures=", failures)
	quit(int(failures != 0))


func journey() -> void:
	if not check(not game.save.cleared_any("1-1"), "starts with a fresh local profile"):
		return
	if device == "touch":
		click(game.btn_title_tutorial)
	else:
		press(KEY_TAB, JOY_BUTTON_DPAD_DOWN)
		await frames(2)
		if device == "pad":
			pad(JOY_BUTTON_A, true)
			await frames(2)
			pad(JOY_BUTTON_A, false)
		else:
			key(KEY_ENTER, true)
			await frames(2)
			key(KEY_ENTER, false)
	await frames(40)
	if not check(game.is_tutorial_active(), "title menu opens tutorial with " + device):
		return
	await play_run()
	if not check(game.tutorial_actions.is_visible_in_tree(), "acceleration, steering and replay complete tutorial"):
		return
	await frames(35)
	if device == "touch":
		click(game.btn_tutorial_continue)
	else:
		press(KEY_ENTER, JOY_BUTTON_A)
	await frames(40)
	for stage in ["1-1", "1-2", "1-3", "1-BOSS"]:
		if not check(game.state == game.State.READY and game.level_id == stage, stage + " is ready"):
			return
		if stage == "1-1":
			pedal(true)
			await frames(8)
			root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			var paused_clock: float = game.clock()
			await frames(15)
			check(game.state == game.State.PAUSED and game.voice.stream_paused and not game.ctrl.is_accelerating()
				and is_equal_approx(game.clock(), paused_clock), "backgrounding stops the clock, voice and held input")
			if device == "touch":
				click(game.btn_resume)
			else:
				press(KEY_ESCAPE, JOY_BUTTON_START)
			await frames(2)
			check(game.state == game.State.RUNNING and not game.voice.stream_paused and not game.ctrl.is_accelerating(),
				"resume makes voice available and waits for fresh acceleration")
			replay()
			check(game.voice.stream != null and game.voice.playing, "the in-run replay control starts a kana clip")
		await play_run()
		if not check(game.state == game.State.CLEARED, stage + " clears through actual driving input"):
			return
		await frames(40)
		if stage != "1-BOSS":
			if device == "touch":
				click(game.btn_next)
			elif device == "pad":
				press(KEY_LEFT, JOY_BUTTON_DPAD_LEFT)
				if not check(game.btn_next.has_focus(), "D-pad reaches the next-stage button"):
					return
				press(KEY_ENTER, JOY_BUTTON_A)
			else:
				press(KEY_N, JOY_BUTTON_A)
			await frames(40)
	check(game.shields_broken == 2 and game.wrong == 1 and game.missed == 0, "first BOSS clears both shields with one recorded wrong answer")
	if device == "touch":
		click(game.btn_review)
	elif device == "pad":
		press(KEY_E, JOY_BUTTON_Y)
	else:
		for _i in 8:
			if game.btn_review.has_focus():
				break
			press(KEY_TAB, JOY_BUTTON_DPAD_DOWN)
		press(KEY_ENTER, JOY_BUTTON_A)
	if not check(game.review_box.visible, "first BOSS result opens wrong-answer practice"):
		return
	await frames(3)
	var target: String = game.review_items.keys()[0]
	if device == "pad":
		var incorrect: int = 0 if game.review_choices[0].text != target else 1
		press(KEY_NONE, [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN][incorrect])
		check(game.review_attempts == 1 and game.btn_review_next.disabled, "the D-pad submits a wrong choice and leaves a retry")
	for i in game.review_choices.size():
		var choice: Button = game.review_choices[i]
		if choice.text != target:
			continue
		if device == "touch":
			click(choice)
		else:
			press([KEY_1, KEY_2, KEY_3][i], [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT][i])
		break
	check(not game.btn_review_next.disabled, "answers the recorded mistake using the practice UI")
	if device == "touch":
		click(game.btn_review_next)
	else:
		press(KEY_ENTER, JOY_BUTTON_A)
	check(not game.review_box.visible and game.results_box.visible, "finishes practice and returns to the result")
