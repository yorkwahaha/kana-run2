extends RefCounted
## Custom vector-drawn Cyber-Arcade HUD controls (arc speedometer & segmented HP overlay).

class SpeedGauge extends Control:
	var speed_ratio := 0.0
	var fever := false
	var locked := false
	var pulse_t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false

	func set_state(ratio: float, is_fever: bool, is_locked: bool, t: float) -> void:
		if not is_equal_approx(speed_ratio, ratio) or fever != is_fever or locked != is_locked or is_fever:
			speed_ratio = clampf(ratio, 0.0, 1.0)
			fever = is_fever
			locked = is_locked
			pulse_t = t
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		# Semicircular dial sits centered inside speedo and arches cleanly above the lower rim.
		var r := minf(w * 0.44, h * 0.94)
		var center := Vector2(w * 0.5, h * 0.78)
		var a_start := deg_to_rad(-196.0)
		var a_end := deg_to_rad(16.0)
		var sweep := a_end - a_start

		# Dark frosted dome backdrop + lower deck bar
		var dome_pts := PackedVector2Array()
		dome_pts.append(center + Vector2(cos(a_start), sin(a_start)) * r)
		for i in 29:
			var a := a_start + sweep * (float(i) / 28.0)
			dome_pts.append(center + Vector2(cos(a), sin(a)) * r)
		dome_pts.append(center + Vector2(cos(a_end), sin(a_end)) * r)
		draw_colored_polygon(dome_pts, Color(0.035, 0.065, 0.165, 0.86))

		# Outer soft neon halo arc & track ring
		var accent := Color(1.0, 0.82, 0.22) if fever else (Color(0.22, 0.96, 0.78) if locked else Color(0.18, 0.90, 1.0))
		draw_arc(center, r, a_start, a_end, 36, Color(accent.r, accent.g, accent.b, 0.22), maxf(6.0, r * 0.14), true)
		draw_arc(center, r - maxf(2.0, r * 0.03), a_start, a_end, 36, Color(0.18, 0.34, 0.62, 0.65), maxf(2.5, r * 0.06), true)

		# Radial tick marks around the perimeter
		for i in 11:
			var frac := float(i) / 10.0
			var a := a_start + sweep * frac
			var dir := Vector2(cos(a), sin(a))
			var inner_r := r - maxf(8.0, r * 0.16) if (i % 2 == 0) else r - maxf(5.0, r * 0.10)
			var tick_col := Color(1.0, 0.95, 0.7, 0.72) if (i % 2 == 0) else Color(0.45, 0.82, 1.0, 0.48)
			draw_line(center + dir * inner_r, center + dir * (r - 2.0), tick_col, maxf(1.5, r * 0.025), true)

		# Active speed progress arc + glowing needle tip
		if speed_ratio > 0.01:
			var cur_end := a_start + sweep * speed_ratio
			var fill_col := accent
			if fever:
				var glow_boost := 0.88 + 0.12 * sin(pulse_t * 10.0)
				fill_col = Color(1.0, 0.84 * glow_boost, 0.24, 0.98)
			elif speed_ratio >= 0.78:
				fill_col = Color(1.0, 0.34, 0.68, 0.96)
			draw_arc(center, r - maxf(3.0, r * 0.045), a_start, cur_end, 32, Color(fill_col.r, fill_col.g, fill_col.b, 0.32), maxf(8.0, r * 0.16), true)
			draw_arc(center, r - maxf(3.0, r * 0.045), a_start, cur_end, 32, fill_col, maxf(3.6, r * 0.085), true)
			var tip := center + Vector2(cos(cur_end), sin(cur_end)) * (r - maxf(3.0, r * 0.045))
			draw_circle(tip, maxf(3.2, r * 0.065), Color(1.0, 0.98, 0.92, 0.95))

		# Clean glowing base trim line across the bottom chord
		var p_left := center + Vector2(cos(a_start), sin(a_start)) * r
		var p_right := center + Vector2(cos(a_end), sin(a_end)) * r
		draw_line(Vector2(p_left.x, h - 2.0), Vector2(p_right.x, h - 2.0), Color(accent.r, accent.g, accent.b, 0.62), 2.0, true)


class HpCellOverlay extends Control:
	## Draws slanted cyber cell cuts and glowing glass frame lines over hp_chunk & hp_fill.
	var border_col := Color("36ecff")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 6.0 or h <= 4.0:
			return
		# Outer cyber border around the bar track
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(border_col.r, border_col.g, border_col.b, 0.65), false, 2.0)
		# Top glass highlight strip
		draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(maxf(0.0, w - 4.0), maxf(2.0, h * 0.28))), Color(1.0, 1.0, 1.0, 0.16), true)
		# 4 slanted segment divider cuts (gives 5 glowing energy cells like the concept art)
		var skew := minf(6.0, h * 0.42)
		for i in range(1, 5):
			var cx := w * (float(i) / 5.0)
			draw_line(Vector2(cx + skew * 0.5, 0.0), Vector2(cx - skew * 0.5, h), Color(0.03, 0.05, 0.13, 0.92), maxf(2.5, h * 0.22), true)
