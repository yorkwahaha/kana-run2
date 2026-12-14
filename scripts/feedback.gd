extends RefCounted
## Combat / judgement feedback: dual shockwaves, additive spark bursts, heavy
## ballistic 3D stone shatter, camera kinetic kick, runner pop, and hit SFX.

const Assets = preload("res://scripts/asset_manifest.gd")
const StoneTablet = preload("res://scripts/stone_tablet.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

const PENTATONIC_RATIOS := [1.0, 1.12246, 1.25992, 1.49831, 1.68179]
const HIT_VOICE_LEAD_S := 0.36
static var shard_mesh: ArrayMesh
static var spark_tex: Texture2D


class ShockwaveRing extends Control:
	var current_radius: float = 12.0
	var current_alpha: float = 0.95
	var current_width: float = 8.0
	var ring_color: Color = Color(0.22, 0.94, 1.0)

	func _draw() -> void:
		if current_alpha <= 0.01:
			return
		var c := Color(ring_color.r, ring_color.g, ring_color.b, current_alpha)
		var c_inner := Color(1.0, 1.0, 1.0, current_alpha * 0.55)
		draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 40, c, current_width, true)
		draw_arc(Vector2.ZERO, current_radius * 0.76, 0.0, TAU, 32, c_inner, current_width * 0.45, true)


static func _get_spark_tex() -> Texture2D:
	if spark_tex == null:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
		spark_tex = ImageTexture.create_from_image(img)
	return spark_tex


static func spawn_shockwave(g, at_3d: Vector3, col: Color = Color(0.22, 0.94, 1.0), max_r: float = 200.0) -> void:
	if g._reduced_motion() or g.cam == null or not is_instance_valid(g.cam) or not g.cam.is_inside_tree() or g.fx_layer == null:
		return
	var ui := UiTheme.UI
	var center_2d: Vector2 = g.cam.unproject_position(at_3d)

	# Outer colored shockwave + fast white-hot core blast ring
	for pass_idx in 2:
		var sw := ShockwaveRing.new()
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.position = center_2d
		sw.ring_color = Color.WHITE if pass_idx == 1 else col
		var start_r: float = (18.0 if pass_idx == 0 else 8.0) * ui
		var end_r: float = (max_r if pass_idx == 0 else max_r * 0.58) * ui
		var start_a: float = 0.72 if pass_idx == 0 else 0.85
		var start_w: float = (10.0 if pass_idx == 0 else 6.0) * ui
		var dur: float = 0.34 if pass_idx == 0 else 0.19
		sw.current_radius = start_r
		sw.current_alpha = start_a
		sw.current_width = start_w
		g.fx_layer.add_child(sw)

		var tw: Tween = g.create_tween()
		tw.tween_method(func(v: float):
			if is_instance_valid(sw):
				sw.current_radius = lerpf(start_r, end_r, v)
				sw.current_alpha = lerpf(start_a, 0.0, v)
				sw.current_width = lerpf(start_w, 1.5 * ui, v)
				sw.queue_redraw()
		, 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_callback(sw.queue_free)


static func spawn_sparks(g, at_3d: Vector3, col: Color, count: int = 28) -> void:
	if g._reduced_motion() or g.cam == null or not is_instance_valid(g.cam) or not g.cam.is_inside_tree() or g.fx_layer == null:
		return
	var p := CPUParticles2D.new()
	var pm := CanvasItemMaterial.new()
	pm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = pm
	p.position = g.cam.unproject_position(at_3d)
	p.texture = _get_spark_tex()
	p.one_shot = true
	p.explosiveness = 0.96
	p.amount = count
	p.lifetime = 0.42
	p.spread = 180.0
	p.gravity = Vector2(0, 520.0)
	p.initial_velocity_min = 240.0
	p.initial_velocity_max = 640.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.9
	p.color = col
	g.fx_layer.add_child(p)
	p.emitting = true
	var tw: Tween = g.create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(p.queue_free)


static func screen_flash(g, c: Color, duration: float = 0.12) -> void:
	if g._reduced_motion() or g.hit_flash == null or not is_instance_valid(g.hit_flash):
		return
	g.hit_flash.color = Color(c, minf(c.a, 0.065))
	var tw: Tween = g.create_tween()
	tw.tween_property(g.hit_flash, "color:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func float_text(g, t: String, c: Color) -> void:
	if g.float_tween != null and g.float_tween.is_running():
		g.float_tween.kill()
	g.lbl_float.text = t
	g.lbl_float.add_theme_color_override("font_color", c)
	g.lbl_float.modulate.a = 1.0
	g.float_tween = g.create_tween()
	g.float_tween.tween_property(g.lbl_float, "modulate:a", 0.0, 0.45).set_delay(0.35)


static func glow(g, st: MeshInstance3D, c: Color, energy: float, dur: float) -> void:
	var m: ShaderMaterial = st.material_override.duplicate()
	st.material_override = m
	m.set_shader_parameter("hit_tint", c)
	m.set_shader_parameter("hit_strength", minf(0.88, energy * 0.25))
	g.create_tween().tween_property(m, "shader_parameter/hit_strength", 0.0, dur)


static func calc_hit_pitch(g, cmb: int) -> float:
	var mode := str(g.save.get_setting("hit_pitch_mode", "pentatonic"))
	if mode == "fixed":
		return 1.0
	elif mode == "random":
		return g.effects_rng.randf_range(0.95, 1.1)
	if cmb <= 1:
		return 1.0
	var step := (cmb - 1) % 5
	var oct: int = mini(1, (cmb - 1) / 5)
	return PENTATONIC_RATIOS[step] * (1.0 + float(oct) * 0.28)


static func fx_correct(g, st: MeshInstance3D, shield_hit := false, shield_broke := false, super_hit := false) -> float:
	var strong_hit := super_hit or shield_broke
	g.rumble(0.68 if strong_hit else (0.32 if g.combo < 10 else 0.55), 0.52 if strong_hit else (0.18 if g.combo < 10 else 0.42), 0.18 if strong_hit else 0.14)
	var side := signf(st.position.x) if absf(st.position.x) > 0.1 else (1.0 if g.effects_rng.randf() > 0.5 else -1.0)
	var high_combo: bool = g.combo >= 10 or shield_broke or super_hit
	var glow_col := Color(1.0, 0.86, 0.28) if high_combo else Color(0.24, 0.94, 1.0)
	var hit_pos := st.global_position + Vector3(0.0, StoneTablet.HEIGHT * 0.55, 0.0)

	shatter(g, st, side, glow_col)
	spawn_shockwave(g, hit_pos, glow_col, 295.0 if super_hit else (250.0 if high_combo else 190.0))
	spawn_sparks(g, hit_pos, glow_col, 44 if super_hit else (34 if high_combo else 24))
	screen_flash(g, Color(glow_col, 0.064 if strong_hit else 0.062), 0.15 if strong_hit else 0.13)
	if not g._reduced_motion():
		g.cam_kick_y = 0.13 if shield_broke else (0.12 if super_hit else 0.065)

	var impact: AudioStream = Assets.SFX.shatter
	var pitch := calc_hit_pitch(g, g.combo)
	if shield_broke:
		impact = Assets.SHIELD_BREAK
		pitch = 1.0
	elif g.combo > 1 and g.save.get_setting("hit_pitch_mode", "pentatonic") == "pentatonic":
		var tone: int = (g.combo - 1) % 5 + (5 if g.combo > 5 else 0)
		impact = Assets.HIT_TONES[tone]
		pitch = 1.0
	var impact_played: bool = g._play_sfx(impact, pitch, 3.5)
	if shield_broke:
		g.sfx("star", 1.4, -4.0)
	elif g.combo in [5, 10, 15, 20, 30, 40, 50]:
		g.sfx("star", 1.0 + float(mini(g.combo, 40)) * 0.02, -4.0)
	elif g.combo >= 2:
		g.sfx("focus", clampf(pitch * 1.12, 0.9, 1.6), -4.0)

	g.runner.play_once("hit_shield" if shield_hit else "hit_correct")
	if not g._reduced_motion():
		if g.player_mesh != null:
			var pt: Tween = g.create_tween()
			pt.tween_property(g.player_mesh, "scale", Vector3(1.16, 0.88, 1.0), 0.045)
			pt.tween_property(g.player_mesh, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	g._judge(true)
	return HIT_VOICE_LEAD_S if impact_played and float(g.save.get_setting("vol_sfx", 1.0)) > 0.01 else 0.0


## Heavy ballistic 3D stone fracture with large boulders, tumbling splinters & glowing hot cracks.
static func shatter(g, st: MeshInstance3D, side: float, glow_col: Color = Color("36ecff")) -> void:
	st.hide()
	if g._reduced_motion():
		return
	if shard_mesh == null:
		shard_mesh = StoneTablet.make_shard_mesh()
	var break_origin: Vector3 = st.global_position + Vector3.UP * (StoneTablet.HEIGHT * 0.52)

	# 16 chunks: [offset, base_scale, velocity, spin_rad, duration]
	var chunks := [
		# 4 heavy corner / main boulders blasting outward & slamming down
		[Vector3(-0.42, 0.48, 0.15), 0.50, Vector3(-4.2, 4.6, -7.5), Vector3(5.5, -4.2, 3.8), 0.48],
		[Vector3(0.42, 0.45, 0.12), 0.48, Vector3(4.5, 4.8, -7.2), Vector3(-4.8, 5.2, -3.4), 0.48],
		[Vector3(-0.36, -0.28, 0.22), 0.46, Vector3(-3.8, 3.0, -5.8), Vector3(4.0, 3.6, -4.5), 0.46],
		[Vector3(0.38, -0.24, 0.20), 0.44, Vector3(3.9, 3.2, -6.0), Vector3(-3.5, -4.5, 4.2), 0.46],
		# 6 medium jagged rubble wedges
		[Vector3(-0.18, 0.72, -0.08), 0.34, Vector3(-2.4, 6.2, -8.5), Vector3(7.0, 5.0, 4.0), 0.44],
		[Vector3(0.22, 0.68, 0.04), 0.32, Vector3(2.6, 6.0, -8.2), Vector3(-6.2, -3.5, 6.5), 0.44],
		[Vector3(0.0, 0.12, -0.18), 0.38, Vector3(side * 1.4, 5.2, -9.8), Vector3(8.5, 2.5, -5.5), 0.45],
		[Vector3(-0.48, 0.08, 0.18), 0.30, Vector3(-5.5, 3.6, -5.2), Vector3(-5.0, 7.0, 4.2), 0.42],
		[Vector3(0.48, 0.10, 0.18), 0.30, Vector3(5.6, 3.8, -5.4), Vector3(6.2, -6.4, -3.5), 0.42],
		[Vector3(0.0, -0.45, 0.14), 0.32, Vector3(side * 2.2, 2.6, -4.8), Vector3(4.5, 6.0, 7.2), 0.40],
		# 6 fast high-velocity stone splinters
		[Vector3(-0.22, 0.35, 0.25), 0.19, Vector3(-5.8, 6.8, -9.0), Vector3(9.5, -8.0, 6.0), 0.38],
		[Vector3(0.24, 0.32, 0.25), 0.18, Vector3(6.0, 7.2, -9.2), Vector3(-8.8, 9.2, -7.0), 0.38],
		[Vector3(-0.12, 0.85, 0.05), 0.16, Vector3(-2.8, 8.2, -8.4), Vector3(11.0, 4.0, 8.5), 0.38],
		[Vector3(0.14, 0.82, 0.05), 0.16, Vector3(3.0, 8.0, -8.6), Vector3(-10.5, -5.0, 7.5), 0.38],
		[Vector3(-0.30, -0.10, 0.28), 0.17, Vector3(-4.6, 4.2, -6.5), Vector3(8.0, 7.5, -6.0), 0.36],
		[Vector3(0.30, -0.08, 0.28), 0.17, Vector3(4.8, 4.4, -6.6), Vector3(-7.5, -8.2, 5.8), 0.36],
	]

	for c in chunks:
		var chip := MeshInstance3D.new()
		chip.add_to_group("shatter_chips")
		chip.mesh = shard_mesh
		var cm := ShaderMaterial.new()
		cm.shader = StoneTablet.SHADER
		if g.stone_material != null:
			for p in ["custom_dark", "custom_mid", "custom_rim", "custom_rim_alt"]:
				cm.set_shader_parameter(p, g.stone_material.get_shader_parameter(p))
		cm.set_shader_parameter("hit_tint", glow_col)
		cm.set_shader_parameter("hit_strength", 0.78)
		chip.material_override = cm
		var base_s := float(c[1])
		chip.scale = Vector3(base_s * 1.15, base_s * 0.95, base_s)
		var p0: Vector3 = break_origin + c[0]
		chip.position = p0
		chip.rotation = Vector3(g.effects_rng.randf_range(0, TAU), g.effects_rng.randf_range(0, TAU), 0.0)
		g.add_child(chip)

		var kmh: float = g.ctrl.kmh() if g.ctrl != null else 30.0
		var spd_ratio := clampf(kmh / 60.0, 0.0, 1.35)
		var spread_mult := lerpf(0.7, 1.45, spd_ratio)
		var base_vel: Vector3 = c[2]
		var vel := Vector3(base_vel.x * spread_mult + side * (0.8 + 0.9 * spd_ratio), base_vel.y * lerpf(0.85, 1.25, spd_ratio), base_vel.z * spread_mult - 13.5 * spd_ratio)
		var spin: Vector3 = c[3] * lerpf(0.85, 1.35, spd_ratio)
		var dur: float = float(c[4]) * lerpf(0.9, 1.35, spd_ratio)
		var rot0: Vector3 = chip.rotation
		var tw: Tween = g.create_tween()
		tw.bind_node(chip)
		tw.tween_method(func(u: float):
			if not is_instance_valid(chip):
				return
			var t_s := u * dur
			var pos := p0 + vel * t_s + Vector3(0.0, -9.5 * t_s * t_s, 0.0)
			pos.y = maxf(0.12, pos.y)
			chip.position = pos
			chip.rotation = rot0 + spin * t_s
			var shrink := 1.0 if u < 0.62 else clampf((1.0 - u) / 0.38, 0.0, 1.0)
			chip.scale = Vector3(base_s * 1.15, base_s * 0.95, base_s) * shrink
			cm.set_shader_parameter("hit_strength", lerpf(0.78, 0.0, clampf(u * 1.6, 0.0, 1.0)))
		, 0.0, 1.0, dur)
		tw.tween_callback(chip.queue_free)


static func fx_wrong(g, st: MeshInstance3D, added_time: float, wrong_kana := "", wrong_romaji := "") -> void:
	g.rumble(0.65, 0.85, 0.3)
	g.runner.play_once("hit_wrong")
	glow(g, st, Color("ff477e"), 2.4, 0.4)
	screen_flash(g, Color(1.0, 0.18, 0.32, 0.058), 0.16)
	var tw: Tween = g.create_tween()
	tw.tween_property(st, "position", st.position + Vector3(0, 0.3, -1.2), 0.08)
	tw.tween_property(st, "position", st.position + Vector3(0, 0, -0.8), 0.2)
	g.sfx("miss", 1.0, 0.0)
	if not wrong_kana.is_empty():
		float_text(g, I18n.t("FLOAT_WRONG_KANA", "× %s (%s)  %+.1f 秒") % [wrong_kana, wrong_romaji, added_time], Color(1.0, 0.38, 0.45))
	else:
		float_text(g, I18n.t("FLOAT_WRONG_TIME", "答錯 %+.1f 秒") % added_time, Color(1.0, 0.38, 0.45))
	g._judge(false)


static func fx_miss(g, added_time: float) -> void:
	g.sfx("tick")
	float_text(g, "漏答 %+.1f 秒" % added_time, Color(0.70, 0.85, 1.0))
