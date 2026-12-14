extends RefCounted
## Audio helpers: BGM selection, bus volumes, SFX pool, voice replay hook and
## controller rumble. Static functions take the game node explicitly.

const Assets = preload("res://scripts/asset_manifest.gd")

static func resolve_bgm(g) -> AudioStream:
	if g.is_endless:
		return Assets.MUSIC.get("hit")
	if g.lvl != null and g.lvl.has("music"):
		var m: String = str(g.lvl.music).get_file().get_basename()
		if Assets.MUSIC.has(m):
			return Assets.MUSIC.get(m)
	if g.lvl != null:
		if g.lvl.get("type", "") in ["boss", "ultimate"]:
			return Assets.MUSIC.get("ryu")
		if g.lvl.get("script", "") == "kata":
			return Assets.MUSIC.get("hosi")
	var fb: Dictionary = g.cfg.get("feedback", {})
	var def_m: String = str(fb.get("music", "dash")).get_file().get_basename()
	if Assets.MUSIC.has(def_m):
		return Assets.MUSIC.get(def_m)
	return Assets.MUSIC.get("dash")

static func apply_bgm(g) -> void:
	if g.music == null:
		return
	var target_stream := resolve_bgm(g)
	var fb: Dictionary = g.cfg.get("feedback", {})
	var base_vol: float = float(fb.get("music_volume_db", -12.0))
	if target_stream == Assets.MUSIC.get("hosi"):
		base_vol += 2.0
	g.music_base_db = base_vol
	g.music.volume_db = base_vol
	if g.music.stream != target_stream:
		g.music.stream = target_stream

static func duck_bgm(g, dt: float) -> void:
	if g.music == null:
		return
	var target_pitch := 1.0
	if g.state == g.State.RUNNING and not g.is_tutorial_active():
		if g.dash_timer > 0.0 or (g.fever_active and g.final_sprint_announced):
			target_pitch = 1.055
		elif g.fever_active or g.final_sprint_announced:
			target_pitch = 1.035
	g.music.pitch_scale = move_toward(g.music.pitch_scale, target_pitch, dt * 0.45)
	if not g.music.playing or g.music.stream_paused:
		return
	var hearing_voice: bool = g.voice.playing and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice"))
	var target: float = g.music_base_db - 6.0 if hearing_voice else g.music_base_db
	g.music.volume_db = move_toward(g.music.volume_db, target, dt * (180.0 if hearing_voice else 40.0))

static func build_audio(g) -> void:
	g.voice = AudioStreamPlayer.new()
	g.voice.bus = &"Voice"
	g.add_child(g.voice)
	g.music = AudioStreamPlayer.new()
	g.music.bus = &"BGM"
	g.add_child(g.music)
	apply_bgm(g)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		g.add_child(p)
		g.sfx_pool.append(p)

static func apply_audio_volumes(g) -> void:
	set_bus_vol("BGM", float(g.save.get_setting("vol_bgm", 0.8)))
	set_bus_vol("SFX", float(g.save.get_setting("vol_sfx", 1.0)))
	set_bus_vol("Voice", float(g.save.get_setting("vol_voice", 1.0)))

static func set_bus_vol(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_mute(idx, linear <= 0.01)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.01)))

static func vol_label(g, prefix: String, key: String, default_val: float) -> String:
	var v := float(g.save.get_setting(key, default_val))
	var pct := roundi(v * 100.0)
	var filled := roundi(v * 5.0)
	var meter := "■".repeat(filled) + "□".repeat(5 - filled)
	if v <= 0.01:
		return "%s: %s\n[□□□□□]" % [prefix, I18n.t("VOL_MUTE", "靜音")]
	return "%s: %d%%\n[%s]" % [prefix, pct, meter]

static func update_vol_buttons(g) -> void:
	if g.btn_vol_bgm != null:
		g.btn_vol_bgm.text = vol_label(g, I18n.t("VOL_MUSIC", "音樂"), "vol_bgm", 0.8)
	if g.btn_vol_sfx != null:
		g.btn_vol_sfx.text = vol_label(g, I18n.t("VOL_SFX", "音效"), "vol_sfx", 1.0)
	if g.btn_vol_voice != null:
		g.btn_vol_voice.text = vol_label(g, I18n.t("VOL_VOICE", "語音"), "vol_voice", 1.0)

static func cycle_vol(g, key: String, default_val: float) -> void:
	var v := float(g.save.get_setting(key, default_val))
	var next_v := 1.0
	if v >= 0.95:
		next_v = 0.8
	elif v >= 0.75:
		next_v = 0.6
	elif v >= 0.55:
		next_v = 0.4
	elif v >= 0.35:
		next_v = 0.2
	elif v >= 0.15:
		next_v = 0.0
	else:
		next_v = 1.0
	g.save.set_setting(key, next_v)
	g._persist_progress()
	apply_audio_volumes(g)
	update_vol_buttons(g)
	if key == "vol_voice":
		g.sfx("tap")
		g._play_kana("あ")
	else:
		g.sfx("tap")

static func sfx(g, name: String, pitch := 1.0, vol := 0.0) -> bool:
	return play_sfx(g, Assets.SFX.get(name), pitch, vol)

static func play_sfx(g, st: AudioStream, pitch: float, vol: float) -> bool:
	if st == null:
		return false
	for p in g.sfx_pool:
		if not p.playing:
			p.stream = st
			p.pitch_scale = pitch
			p.volume_db = vol
			p.play()
			return true
	return false

static func rumble(g, weak := 0.4, strong := 0.4, duration := 0.2) -> void:
	if not g.vibration_enabled:
		return
	var joypads: Array = Input.get_connected_joypads()
	if joypads.is_empty():
		return
	for device in joypads:
		Input.start_joy_vibration(device, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), maxf(0.05, duration))

static func stop_rumble(g) -> void:
	var joypads: Array = Input.get_connected_joypads()
	for device in joypads:
		Input.stop_joy_vibration(device)

static func exit_tree(g) -> void:
	for p in [g.voice, g.music] + g.sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
