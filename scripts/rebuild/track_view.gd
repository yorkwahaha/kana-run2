extends Control
## Project the route and its surroundings toward the painted station skyline.

const Route := preload("res://scripts/rebuild/route.gd")
const Runner := preload("res://scripts/runner_atlas.gd")
const KANA_FONT := preload("res://art/fonts/kana_main.ttf")
const STATION := preload("res://art/rebuild/station_approach.webp")
const BACKDROPS := [
	STATION, preload("res://art/rebuild/viaduct_approach.webp"),
	preload("res://art/rebuild/market_approach.webp"), preload("res://art/rebuild/harbor_approach.webp"),
]
const SKYLINE_HORIZONS := [0.474, 0.553, 0.501, 0.496]
const STREET_THEMES := [
	{"road": Color("182d32"), "walk": Color("243c43"), "brick": Color("3c4545"), "wall": Color("30444d"),
		"trim": Color("354c56"), "glass": Color("dcb385"), "lamp": Color("e9ab72"), "height": 0.57, "bay": 11.0},
	{"road": Color("211f35"), "walk": Color("30334a"), "brick": Color("46536b"), "wall": Color("29364d"),
		"trim": Color("5a527b"), "glass": Color("a6a7f9"), "lamp": Color("ccb3ff"), "height": 0.47, "bay": 16.0},
	{"road": Color("30232c"), "walk": Color("3f2934"), "brick": Color("63413e"), "wall": Color("4b2c36"),
		"trim": Color("6b383d"), "glass": Color("ff9c68"), "lamp": Color("ff694d"), "height": 0.52, "bay": 8.5},
	{"road": Color("24353a"), "walk": Color("37545a"), "brick": Color("4a6b68"), "wall": Color("3b595b"),
		"trim": Color("60948a"), "glass": Color("f6d2a0"), "lamp": Color("ffca86"), "height": 0.44, "bay": 13.0},
	{"road": Color("1d2c2e"), "walk": Color("2d4245"), "brick": Color("51615c"), "wall": Color("2f4548"),
		"trim": Color("6e8a7d"), "glass": Color("ffd9a0"), "lamp": Color("ffe3ae"), "height": 0.5, "bay": 10.0},
	{"road": Color("272233"), "walk": Color("3a3348"), "brick": Color("574a5e"), "wall": Color("40384c"),
		"trim": Color("7a6a8a"), "glass": Color("c9d4ff"), "lamp": Color("d9c2ff"), "height": 0.62, "bay": 15.0},
	{"road": Color("1f3028"), "walk": Color("30463a"), "brick": Color("4f6250"), "wall": Color("36503f"),
		"trim": Color("5f8571"), "glass": Color("e8f2bc"), "lamp": Color("ffd98a"), "height": 0.42, "bay": 9.0},
	{"road": Color("33291f"), "walk": Color("473a2c"), "brick": Color("66503c"), "wall": Color("4c3d31"),
		"trim": Color("8a7358"), "glass": Color("ffc98a"), "lamp": Color("ffb347"), "height": 0.48, "bay": 12.0},
	{"road": Color("25313a"), "walk": Color("36454f"), "brick": Color("54626b"), "wall": Color("3d4c56"),
		"trim": Color("6d8794"), "glass": Color("cfe6ef"), "lamp": Color("ffe0b3"), "height": 0.46, "bay": 13.5},
	{"road": Color("1c2733"), "walk": Color("2b3c4c"), "brick": Color("42566a"), "wall": Color("31465a"),
		"trim": Color("5d7d99"), "glass": Color("ffd9a8"), "lamp": Color("ffc46b"), "height": 0.55, "bay": 14.0},
]
const CONTACT_DEPTH := 26.0
const NEAR_Z := -14.0
const ARRIVAL_OFFSET := 2.0
const DASH_SPACING := 7.0
const PLATFORM_SPACING := 14.0
const WALL_LINE := 2.05
const PAINT_REFERENCE := Vector2(1150, 647)
const WINDOW_PAINT := Rect2(Vector2(1018, 254) / PAINT_REFERENCE, Vector2(48, 28) / PAINT_REFERENCE)
const SIDING_PAINT := Rect2(Vector2(37, 560) / PAINT_REFERENCE, Vector2(68, 39) / PAINT_REFERENCE)
const EAVE_PAINT := Rect2(Vector2(494, 148) / PAINT_REFERENCE, Vector2(68, 10) / PAINT_REFERENCE)
const PAPER := Color("fff0d9")
const INK := Color("091922")
const MINT := Color("b0ead7")
const AMBER := Color("ffb473")
const CORAL := Color("ff9b92")
const PHASE_COLORS := [MINT, Color("a8d8f6"), AMBER, Color("ffd49d")]

var route
var aura_color := Color(0, 0, 0, 0)
var running := false
var arrived := false
var arrival_age := 0.0
var reduced_motion := false
var impact: Dictionary = {}
var impact_age := 1.0
var _lane_width := 0.0
var _horizon := 0.0
var _contact := 0.0
var _short := 0.0
var _camera := 0.0

func animate(delta: float) -> void:
	impact_age += delta
	_camera = move_toward(_camera, 0.0 if reduced_motion else -(route.lane - 1.0) * _short * 0.031, _short * delta * 0.42)
	queue_redraw()

func animate_arrival(delta: float) -> void:
	arrival_age += delta
	impact_age += delta
	queue_redraw()

func reset_visuals() -> void:
	impact.clear()
	impact_age = 1.0
	_camera = 0.0
	arrived = false
	arrival_age = 0.0
	queue_redraw()

func _draw() -> void:
	_short = minf(size.x, size.y)
	_horizon = size.y * 0.474
	_contact = size.y * 0.835
	_lane_width = minf(size.x * 0.294, size.y * 0.285)
	_draw_station()
	if route == null or not running:
		return
	var distance_m: float = route.distance_m
	var last_gate: Dictionary = route.gates.back()
	var gate: Dictionary = last_gate if arrived else route.current()
	var accent: Color = PHASE_COLORS[gate.section]
	if route.rush_active:
		accent = AMBER
	if arrived:
		accent = accent.lerp(MINT, clampf(arrival_age, 0.0, 1.0))
	var street: Dictionary = STREET_THEMES[route.route_id % STREET_THEMES.size()]
	if route.route_id != 0:
		_draw_road_surface(street.road)
	if not reduced_motion:
		_draw_street(distance_m, street)
	_draw_track(accent, distance_m)
	var arrival_z: float = last_gate.distance_m + ARRIVAL_OFFSET - distance_m
	if arrival_z < 34.0:
		_draw_arrival(accent, _depth(arrival_z), 1.0 - smoothstep(12.0, 34.0, arrival_z))
	_draw_coins(distance_m)
	if not arrived:
		var following: Dictionary = route.next_visible()
		if not following.is_empty():
			_draw_gate(following, _depth(following.distance_m - distance_m), true)
	if not impact.is_empty() and not reduced_motion:
		var hit_gate: Dictionary = route.gates[impact.index]
		var passed: float = distance_m - hit_gate.distance_m
		var opacity := 1.0 - smoothstep(0.1, 1.1 if route.quick else 0.95, passed)
		if opacity > 0.0 and impact_age < 0.36:
			var broken_lane: int = impact.selected_lane if route.quick and impact.ok else -1
			_draw_gate(hit_gate, _depth(maxf(-passed, -2.0)), false, opacity * (1.0 - smoothstep(0.15, 0.36, impact_age)), broken_lane)
	_draw_speed_lines()
	# Layering: the gate plane sits behind the runner (his feet are closer
	# to the camera than the contact line), so the whole gate draws first.
	# Only the glyph of the tablet in the runner's own lane is redrawn over
	# him afterwards, keeping it readable without the stone pressing on him.
	if not arrived:
		var gate_depth := _depth(gate.distance_m - distance_m)
		_draw_gate(gate, gate_depth, false)
	_draw_runner()
	if not arrived:
		var runner_lane := clampi(int(round(route.lane)), 0, 2)
		_draw_gate_glyph(gate, runner_lane, _depth(gate.distance_m - distance_m), 1.0, false)
	_draw_impact()
	_draw_wrong_flash()
	_draw_top_shade()

func _draw_station() -> void:
	var stage: int = (route.route_id % BACKDROPS.size()) if running and route != null else 0
	var skyline: Texture2D = BACKDROPS[stage]
	var source_horizon: float = SKYLINE_HORIZONS[stage % SKYLINE_HORIZONS.size()]
	var tex := skyline.get_size()
	var aspect := size.x / maxf(size.y, 1.0)
	# Keep both sides of the station in portrait while retaining the vanishing point.
	var crop := Vector2(minf(tex.x, tex.y * aspect * 1.22), minf(tex.y, tex.x / aspect))
	crop.y = minf(crop.y, tex.y * (1.0 - source_horizon) / 0.526)
	var source := Vector2((tex.x - crop.x) * 0.5, tex.y * source_horizon - crop.y * 0.474)
	var margin := _short * 0.042
	draw_texture_rect_region(skyline, Rect2(-margin, 0.0, size.x + margin * 2.0, size.y), Rect2(source, crop))
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.14))
	# Haze band softens the seam between the painted skyline and the
	# procedural street wall that converges to the same horizon.
	var hz := size.y * 0.474
	var haze_top := hz - size.y * 0.11
	var haze_bot := hz + size.y * 0.15
	draw_polygon(PackedVector2Array([
		Vector2(-margin, haze_top), Vector2(size.x + margin, haze_top),
		Vector2(size.x + margin, hz), Vector2(-margin, hz),
	]), PackedColorArray([Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.38), Color(INK, 0.38)]))
	draw_polygon(PackedVector2Array([
		Vector2(-margin, hz), Vector2(size.x + margin, hz),
		Vector2(size.x + margin, haze_bot), Vector2(-margin, haze_bot),
	]), PackedColorArray([Color(INK, 0.38), Color(INK, 0.38), Color(INK, 0.0), Color(INK, 0.0)]))
	if not running:
		_draw_top_shade()

func _draw_top_shade() -> void:
	var top_colors := PackedColorArray([Color(INK, 0.93), Color(INK, 0.93), Color(INK, 0.0), Color(INK, 0.0)])
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y * 0.36), Vector2(0, size.y * 0.36)]), top_colors)

func _mark(line: float, depth: float) -> Vector2:
	return Vector2(size.x * 0.5 + (line * _lane_width + _camera) * depth, lerpf(_horizon, _contact, depth))

func _depth(offset_m: float) -> float:
	return CONTACT_DEPTH / (CONTACT_DEPTH + offset_m)

func _draw_road_surface(color: Color) -> void:
	var middle := 0.42
	var foreground := _depth(NEAR_Z)
	for band in 2:
		var far := 0.08 if band == 0 else middle
		var near := middle if band == 0 else foreground
		var far_color := Color(color, 0.0) if band == 0 else color.darkened(far * 0.19)
		var near_color := color.darkened(near * 0.19)
		draw_polygon(PackedVector2Array([
			_mark(-1.61, far), _mark(1.61, far), _mark(1.61, near), _mark(-1.61, near),
		]), PackedColorArray([far_color, far_color, near_color, near_color]))

func _draw_street(distance_m: float, theme: Dictionary) -> void:
	var foreground := _depth(NEAR_Z)
	var spacing: float = theme.bay
	for side in [-1.0, 1.0]:
		var curb: float = side * 1.52
		var wall: float = side * WALL_LINE
		var stagger := 0.0 if side < 0.0 else spacing * 0.42
		var first := floori((distance_m + NEAR_Z - stagger) / spacing)
		draw_colored_polygon(PackedVector2Array([
			_mark(curb, 0.17), _mark(wall, 0.17), _mark(wall, foreground), _mark(curb, foreground),
		]), theme.walk)
		var curb_color: Color = theme.walk.lightened(0.23)
		draw_line(_mark(curb, 0.17), _mark(curb, foreground), curb_color, maxf(1.0, _short * 0.005), true)
		for bay in range(first + ceili(128.0 / spacing), first - 1, -1):
			var z := bay * spacing + stagger - distance_m
			var far := _depth(z + spacing)
			var near := _depth(maxf(z, NEAR_Z))
			if near <= 0.19:
				continue
			if route.route_id == 3 and side > 0.0:
				_draw_wall(wall, near, far, 0.0, 0.065, theme.brick)
				_draw_wall(wall, near, far, 0.064, 0.078, theme.trim)
				continue
			var height: float = theme.height + 0.039 * posmod(bay + int(side), 3) + 0.021 * posmod(bay * 5 + int(side), 4)
			var brick: Color = theme.brick if posmod(bay + int(side), 3) == 0 else theme.wall
			_draw_wall(wall, near, far, 0.0, height, brick)
			_draw_wall(wall, near, far, 0.01, height, Color(0.86, 0.94, 1.0, 0.53), SIDING_PAINT)
			_draw_wall(wall, near, far, 0.025, 0.105, Color("14252c"))
			_draw_wall(wall, near, far, 0.333, 0.376, Color("5a5045"))
			_draw_wall(wall, near, far, height - 0.065, height, Color("182e3c"))
			_draw_wall(wall, near, far, height - 0.041, height - 0.005, Color("f0e0d5"), EAVE_PAINT)
			if z + spacing * 0.79 > NEAR_Z:
				var window_near := _depth(maxf(z + spacing * 0.18, NEAR_Z))
				var window_far := _depth(z + spacing * 0.79)
				var lit := posmod(bay * 3 + int(side), 5) < 3
				var glass: Color = theme.glass.lightened(0.09 * float(posmod(bay * 7 + int(side), 3))) if lit else Color("3c5462")
				_draw_wall(wall, window_near, window_far, 0.122, 0.314, Color("101e25"))
				_draw_wall(wall, _depth(maxf(z + spacing * 0.22, NEAR_Z)), _depth(maxf(z + spacing * 0.75, NEAR_Z)), 0.142, 0.295, glass)
				var bay_kind: int = posmod(bay * 7 + int(side) * 3, 10)
				if bay_kind == 3:
					for slat in 4:
						var slat_a := 0.16 + 0.035 * float(slat)
						_draw_wall(wall, _depth(maxf(z + spacing * 0.24, NEAR_Z)), _depth(z + spacing * 0.73), slat_a, slat_a + 0.018, Color("7d8f96"))
				elif bay_kind == 8:
					_draw_wall(wall, window_near, window_far, 0.0, 0.115, Color("101e25"))
					_draw_wall(wall, _depth(maxf(z + spacing * 0.30, NEAR_Z)), _depth(z + spacing * 0.66), 0.055, 0.10, glass.lightened(0.1))
				if bay_kind <= 2:
					var awn_out: float = wall - side * 0.26
					_draw_street_face(PackedVector2Array([
						_mark(wall, window_near) - Vector2(0, size.y * window_near * 0.335),
						_mark(wall, window_far) - Vector2(0, size.y * window_far * 0.335),
						_mark(awn_out, window_far) - Vector2(0, size.y * window_far * 0.298),
						_mark(awn_out, window_near) - Vector2(0, size.y * window_near * 0.298),
					]), window_near, window_far, theme.trim.lightened(0.22), Rect2())
					_draw_wall(wall, window_near, window_far, 0.315, 0.338, Color(theme.lamp, 0.75))
				if posmod(bay * 2 + int(side), 4) == 0:
					var sign_depth := _depth(maxf(z + spacing * 0.52, NEAR_Z))
					var sign_alpha := smoothstep(0.19, 0.37, sign_depth) * 0.92
					if sign_alpha > 0.03:
						var sign_anchor := _mark(side * 1.82, sign_depth)
						var sign_size := Vector2(_short * sign_depth * 0.052, _short * sign_depth * 0.16)
						var sign_rect := Rect2(Vector2(sign_anchor.x - sign_size.x * 0.5, sign_anchor.y - size.y * sign_depth * 0.405), sign_size)
						draw_rect(sign_rect, Color(theme.lamp, sign_alpha * 0.88))
						draw_rect(sign_rect, Color("101e25", sign_alpha), false, maxf(1.0, _short * sign_depth * 0.004), true)
						draw_line(sign_rect.get_center() + Vector2(0, -sign_size.y * 0.28), sign_rect.get_center() + Vector2(0, sign_size.y * 0.28), Color("101e25", sign_alpha * 0.55), maxf(1.0, _short * sign_depth * 0.006), true)
				for mullion in ([] if bay_kind == 3 else [0.35, 0.49, 0.62]):
					var mullion_z: float = z + spacing * mullion
					if mullion_z < NEAR_Z:
						continue
					var depth := _depth(mullion_z)
					var sill := _mark(wall, depth) - Vector2(0.0, size.y * 0.142 * depth)
					draw_line(sill, sill - Vector2(0.0, size.y * 0.153 * depth),
						Color("1c282b"), maxf(1.0, _short * depth * 0.005), true)
				if lit:
					draw_polygon(PackedVector2Array([
						_mark(side * 1.72, window_near), _mark(side * 1.63, window_far),
						_mark(side * 1.91, window_far), _mark(side * 1.87, window_near),
					]), PackedColorArray([theme.walk, theme.lamp.darkened(0.76), theme.lamp.darkened(0.68), theme.walk]))
			_draw_wall(wall, near, _depth(maxf(z + 0.72, NEAR_Z)), 0.006, height, Color("1d292e"))
			_draw_wall(wall, near, _depth(maxf(z + 0.22, NEAR_Z)), 0.006, height, Color("4a524f"))
			var eave: float = wall - side * 0.30
			_draw_street_face(PackedVector2Array([
				_mark(wall, near) - Vector2(0, size.y * near * 0.47),
				_mark(wall, far) - Vector2(0, size.y * far * 0.47),
				_mark(eave, far) - Vector2(0, size.y * far * 0.392),
				_mark(eave, near) - Vector2(0, size.y * near * 0.392),
			]), near, far, Color("b2c6d4"), EAVE_PAINT)
			_draw_wall(eave, near, far, 0.37, 0.392, theme.trim)
			_draw_wall(eave, near, far, 0.37, 0.375, Color("826e56"))
			if z >= NEAR_Z:
				draw_line(_mark(curb, near), _mark(wall, near), Color("15282f"), maxf(1.0, _short * near * 0.0028), true)
	_draw_platform_posts(distance_m, theme.lamp)

func _draw_wall(line: float, near: float, far: float, bottom: float, top: float, color: Color, sample := Rect2()) -> void:
	if near - far < 0.0001:
		return
	var a := _mark(line, near)
	var b := _mark(line, far)
	var points := PackedVector2Array([
		a - Vector2(0, size.y * near * top), b - Vector2(0, size.y * far * top),
		b - Vector2(0, size.y * far * bottom), a - Vector2(0, size.y * near * bottom),
	])
	_draw_street_face(points, near, far, color, sample)

func _draw_street_face(points: PackedVector2Array, near: float, far: float, color: Color, sample: Rect2) -> void:
	var near_color := Color(color, color.a * smoothstep(0.19, 0.37, near))
	var far_color := Color(color, color.a * smoothstep(0.19, 0.37, far))
	var colors := PackedColorArray([near_color, far_color, far_color, near_color])
	if sample.has_area():
		var uv := PackedVector2Array([sample.position, Vector2(sample.end.x, sample.position.y),
			sample.end, Vector2(sample.position.x, sample.end.y)])
		draw_polygon(points, colors, uv, STATION)
	else:
		draw_polygon(points, colors)

func _draw_platform_posts(distance_m: float, lamp_color: Color) -> void:
	var first := floori((distance_m + NEAR_Z) / PLATFORM_SPACING)
	for post in range(first + 9, first - 1, -1):
		var z := post * PLATFORM_SPACING - distance_m
		var depth := _depth(maxf(NEAR_Z, z))
		var far_depth := _depth(z + PLATFORM_SPACING)
		var fade := smoothstep(0.18, 0.42, depth)
		var far_fade := smoothstep(0.18, 0.42, far_depth)
		if maxf(fade, far_fade) < 0.02:
			continue
		var scale_px := _short * depth
		var lantern := posmod(post, 2) == 0
		var height := scale_px * (0.32 if lantern else 0.12)
		var width := scale_px * (0.019 if lantern else 0.014)
		for side in [-1.0, 1.0]:
			var base := _mark(side * 1.68, depth)
			var far_base := _mark(side * 1.68, far_depth)
			_draw_platform_rails(base, far_base, scale_px, _short * far_depth, fade, far_fade)
			if fade < 0.02 or z < NEAR_Z:
				continue
			var top := base - Vector2(0.0, height)
			draw_rect(Rect2(top - Vector2(width * 0.5, 0), Vector2(width, height)), Color("101d23", fade * 0.96))
			draw_line(top + Vector2(side * width * 0.27, 0), base + Vector2(side * width * 0.27, 0),
				Color("527176", fade * 0.76), maxf(1.0, width * 0.22), true)
			var plate := Vector2(width * 2.0, scale_px * 0.012)
			draw_rect(Rect2(base - Vector2(plate.x * 0.5, plate.y), plate), Color("172b31", fade * 0.98))
			if lantern:
				var arm := Vector2(side * scale_px * 0.047, 0)
				draw_line(top, top + arm, Color("15272d", fade), width * 0.65, true)
				var lantern_size := Vector2(scale_px * 0.034, scale_px * 0.044)
				var lamp := top + arm - Vector2(lantern_size.x * 0.5, 0.0)
				draw_rect(Rect2(lamp, lantern_size), Color("202527", fade))
				var glass := Rect2(lamp, lantern_size).grow(-width * 0.28)
				if route.route_id == 2:
					draw_circle(glass.get_center(), lantern_size.y * 0.42, Color(lamp_color, fade * 0.92), true, -1.0, true)
				else:
					draw_rect(glass, Color(lamp_color, fade * 0.92))
				draw_line(glass.position + Vector2(glass.size.x * 0.52, 0),
					glass.position + Vector2(glass.size.x * 0.52, glass.size.y),
					Color("6a4a3c", fade * 0.72), maxf(1.0, width * 0.15), true)
				var pool := Vector2(_short * depth * 0.30, _short * depth * 0.20)
				draw_polygon(PackedVector2Array([
					base + Vector2(-side * pool.x * 0.30, -pool.y * 0.04),
					base + Vector2(side * pool.x * 0.16, -pool.y * 0.04),
					base + Vector2(-side * pool.x * 0.18, pool.y),
					base + Vector2(-side * pool.x * 0.85, pool.y),
				]), PackedColorArray([
					Color(lamp_color, fade * 0.13), Color(lamp_color, fade * 0.13),
					Color(lamp_color, 0.0), Color(lamp_color, 0.0),
				]))

func _draw_platform_rails(near: Vector2, far: Vector2, near_size: float, far_size: float, near_fade: float, far_fade: float) -> void:
	for height in [0.042, 0.095]:
		var a := near - Vector2(0, height * near_size)
		var b := far - Vector2(0, height * far_size)
		var beam := PackedVector2Array([a, b, b + Vector2(0, far_size * 0.009), a + Vector2(0, near_size * 0.009)])
		draw_polygon(beam, PackedColorArray([
			Color("769094", near_fade), Color("769094", far_fade),
			Color("182d32", far_fade), Color("182d32", near_fade),
		]))

func _draw_track(accent: Color, distance_m: float) -> void:
	var lane_center: float = route.lane - 1.0
	var guide := PackedVector2Array([_mark(lane_center - 0.39, 0.37), _mark(lane_center + 0.39, 0.37),
		_mark(lane_center + 0.39, 1.39), _mark(lane_center - 0.39, 1.39)])
	var guide_glow := Color(accent, 0.16 + 0.028 * route.combo_tier)
	draw_polygon(guide, PackedColorArray([Color(accent, 0.01), Color(accent, 0.01), guide_glow, guide_glow]))
	for edge in [-1.51, 1.51]:
		draw_line(_mark(edge, 0.02), _mark(edge, 1.42), Color(accent, 0.21), maxf(1.0, _short * 0.003), true)
	var first := floori((distance_m + NEAR_Z) / DASH_SPACING)
	for dash in range(first + 19, first - 1, -1):
		var z := dash * DASH_SPACING - distance_m
		if z + 2.25 <= NEAR_Z:
			continue
		var near := _depth(maxf(NEAR_Z, z))
		var far := _depth(z + 2.25)
		var alpha := 0.54 * smoothstep(0.15, 0.79, near)
		for seam in [-0.5, 0.5]:
			draw_line(_mark(seam, far), _mark(seam, near), Color(accent, alpha), maxf(1.0, _short * far * 0.006), true)
		# Wet-road puddle catching the lamp light, deterministic per dash.
		if posmod(dash * 3, 4) == 0 and near > 0.30:
			var puddle_lane := float(posmod(dash, 3) - 1) + (0.28 if posmod(dash, 2) == 0 else -0.28)
			var puddle := _mark(puddle_lane, 0.5 * (near + far))
			var puddle_r := _lane_width * near * 0.30
			draw_set_transform(puddle, 0.0, Vector2(1.0, 0.20))
			draw_circle(Vector2.ZERO, puddle_r, Color(PAPER, 0.10 * smoothstep(0.30, 0.85, near)), true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
		# Faint centre chevron pointing down-track.
		var apex := _mark(0.0, far) + Vector2(0, -_short * far * 0.016)
		var wing := _lane_width * far * 0.15
		draw_polyline(PackedVector2Array([
			apex + Vector2(-wing, _short * far * 0.028), apex, apex + Vector2(wing, _short * far * 0.028)]),
			Color(accent, alpha * 0.55), maxf(1.0, _short * far * 0.005), true)
	if not reduced_motion:
		_draw_petals(distance_m)
	var edge_color := Color(accent, 0.33 if route.sprinting else 0.16)
	draw_line(_mark(-1.5, 1), _mark(1.5, 1), edge_color, _short * 0.003, true)

func _draw_petals(distance_m: float) -> void:
	# Cherry petals streaming past the camera sell ground speed in the
	# foreground, where the road surface alone reads still in portrait.
	for i in 14:
		var cycle := fposmod(distance_m * 0.045 + float(i) * 0.618, 1.0)
		var y := lerpf(_horizon + _short * 0.06, size.y * 0.98, pow(cycle, 1.55))
		var sway := sin(float(i) * 2.7 + distance_m * 0.22 + cycle * 9.0)
		var x := size.x * 0.5 + sway * size.x * (0.06 + 0.34 * cycle) * (1.0 if i % 2 == 0 else -1.0)
		var petal_r := _short * (0.0035 + 0.009 * cycle)
		var alpha := 0.55 * sin(PI * clampf(cycle, 0.0, 1.0))
		if alpha <= 0.02 or petal_r < 1.0:
			continue
		draw_set_transform(Vector2(x, y), float(i) + distance_m * 0.35, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, petal_r, Color("ffb7c5", alpha), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

func _draw_arrival(color: Color, depth: float, opacity: float) -> void:
	var open := 1.0 if reduced_motion else lerpf(0.75, 1.0, smoothstep(0.0, 0.78, arrival_age))
	var height := _short * 0.29 * depth
	var left := _mark(-1.56, depth)
	var right := _mark(1.56, depth)
	draw_line(left - Vector2(0, height), right - Vector2(0, height), Color(color, opacity), _short * 0.006 * depth, true)
	for side in [left, right]:
		draw_line(side, side - Vector2(0, height), Color(color, opacity), _short * 0.008 * depth, true)
		var direction := signf(size.x * 0.5 - side.x)
		var width := _lane_width * depth * lerpf(1.5, 0.11, open)
		draw_line(side - Vector2(0, height * 0.46), side + Vector2(direction * width, -height * 0.46),
			Color(color, opacity * 0.72), _short * 0.018 * depth, true)

func _draw_coins(distance_m: float) -> void:
	if route == null:
		return
	var t: float = route.elapsed
	for coin in route.coins:
		if bool(coin.taken):
			continue
		var z: float = float(coin.distance_m) - distance_m
		if z < -2.0 or z > 72.0:
			continue
		var depth := _depth(maxf(z, NEAR_Z))
		if depth < 0.15:
			continue
		var lane_x := float(coin.lane) - 1.0
		var ground := _mark(lane_x, depth)
		var radius := _lane_width * depth * 0.155
		if radius < 1.5:
			continue
		var bob := 0.0 if reduced_motion else sin(t * 4.2 + float(coin.phase)) * _short * depth * 0.006
		var center := ground - Vector2(0, _short * depth * 0.085 + bob)
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.30))
		draw_circle(Vector2.ZERO, radius * 0.95, Color(0, 0, 0, 0.28 * depth), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		var squash := 1.0 if reduced_motion else 0.30 + 0.70 * absf(cos(t * 3.1 + float(coin.phase) * 1.7))
		draw_set_transform(center, 0.0, Vector2(squash, 1.0))
		draw_circle(Vector2.ZERO, radius, Color("8a5410", 0.95 * depth), true, -1.0, true)
		draw_circle(-Vector2(radius * 0.10, radius * 0.12), radius * 0.86, Color("ffb340", 0.98 * depth), true, -1.0, true)
		draw_circle(-Vector2(radius * 0.16, radius * 0.22), radius * 0.58, Color("ffd98a", 0.95 * depth), true, -1.0, true)
		draw_arc(Vector2.ZERO, radius * 0.70, 0.4, PI * 1.25, 20, Color("fff3cf", 0.85 * depth), maxf(1.0, radius * 0.10), true)
		draw_set_transform(Vector2.ZERO)

func _draw_gate(gate: Dictionary, depth: float, preview: bool, opacity := 1.0, broken_lane := -1) -> void:
	var accent: Color = PHASE_COLORS[gate.section]
	var gate_w := _lane_width * 0.92 * depth
	var gate_h := minf(_short * 0.168, (_contact - _horizon) * 0.346) * depth
	var base := _mark(0, depth).y
	draw_line(_mark(-1.49, depth), _mark(1.49, depth), Color(accent, 0.33 * opacity), _short * 0.005 * depth, true)
	draw_set_transform(Vector2(_mark(0, depth).x, base), 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, gate_w * 1.62, Color(0, 0, 0, 0.30 * opacity * minf(depth, 1.2)), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	var fill_alpha := opacity * (0.52 if preview else 0.96)
	for i in 3:
		if i == broken_lane:
			continue
		var x := _mark(float(i - 1), depth).x
		var x1 := x - gate_w * 0.5
		var x2 := x + gate_w * 0.5
		var taper := gate_w * 0.09
		var x1t := x1 + taper
		var x2t := x2 - taper
		var y1 := base - gate_h
		var notch := gate_h * 0.12
		var guided: bool = gate.guide and i == gate.target and not preview
		var lined_up: bool = not preview and i == route.target_lane
		var color := AMBER if guided else accent
		var top_fill := Color("3d5a63") if guided else Color("2b444d")
		var bottom_fill := Color("1d2f36") if guided else Color("101e24")
		var outline := PackedVector2Array([Vector2(x1t, y1 + notch), Vector2(x1t + notch, y1),
			Vector2(x2t - notch, y1), Vector2(x2t, y1 + notch), Vector2(x2, base),
			Vector2(x1, base), Vector2(x1t, y1 + notch)])
		draw_polygon(outline, PackedColorArray([
			Color(top_fill, fill_alpha), Color(top_fill.lightened(0.18), fill_alpha), Color(top_fill.lightened(0.18), fill_alpha),
			Color(top_fill, fill_alpha), Color(bottom_fill, fill_alpha), Color(bottom_fill, fill_alpha), Color(top_fill, fill_alpha)]))
		var inset_x := gate_w * 0.075
		var inset_y := gate_h * 0.10
		var inner := PackedVector2Array([
			Vector2(x1t + inset_x, y1 + notch + inset_y), Vector2(x2t - inset_x, y1 + notch + inset_y),
			Vector2(x2 - inset_x * 1.25, base - inset_y), Vector2(x1 + inset_x * 1.25, base - inset_y)])
		draw_polygon(inner, PackedColorArray([
			Color(color, opacity * (0.16 if lined_up or guided else 0.07)), Color(color, opacity * (0.16 if lined_up or guided else 0.07)),
			Color(color, opacity * 0.03), Color(color, opacity * 0.03)]))
		draw_polyline(outline, Color(color, opacity * (0.45 if preview else (1.0 if guided or lined_up else 0.72))),
			maxf(1.0, _short * depth * (0.0055 if lined_up or guided else 0.0032)), true)
		draw_line(Vector2(x1t + notch, y1), Vector2(x2t - notch, y1), Color(PAPER, opacity * 0.35), maxf(1.0, _short * depth * 0.0022), true)
		var plinth_h := gate_h * 0.085
		draw_polygon(PackedVector2Array([
			Vector2(x1 - gate_w * 0.03, base), Vector2(x2 + gate_w * 0.03, base),
			Vector2(x2 + gate_w * 0.055, base + plinth_h), Vector2(x1 - gate_w * 0.055, base + plinth_h),
		]), PackedColorArray([Color(bottom_fill, fill_alpha), Color(bottom_fill, fill_alpha),
			Color(INK, fill_alpha * 0.9), Color(INK, fill_alpha * 0.9)]))
		draw_rect(Rect2(x1, base - notch * 0.64, gate_w, notch * 0.64), Color(color, opacity * (0.85 if lined_up or guided else 0.28)))
		var lamp_r := maxf(1.0, gate_w * 0.032)
		for lamp_x in [x1t + notch * 1.15, x2t - notch * 1.15]:
			draw_circle(Vector2(lamp_x, y1 + notch * 1.35), lamp_r * 1.9, Color(color, opacity * 0.18), true, -1.0, true)
			draw_circle(Vector2(lamp_x, y1 + notch * 1.35), lamp_r, Color(color, opacity * (0.55 if preview else 0.95)), true, -1.0, true)
		_draw_gate_glyph(gate, i, depth, opacity, preview, gate_w, gate_h, base)

func _draw_gate_glyph(gate: Dictionary, i: int, depth: float, opacity: float, preview: bool, gate_w := -1.0, gate_h := -1.0, base := -1.0) -> void:
	if gate_w < 0.0:
		gate_w = _lane_width * 0.92 * depth
		gate_h = minf(_short * 0.168, (_contact - _horizon) * 0.346) * depth
		base = _mark(0, depth).y
	var x := _mark(float(i - 1), depth).x
	var y1 := base - gate_h
	var font := KANA_FONT
	var font_size := roundi(minf(gate_h * 0.63, gate_w * 0.77))
	var kana: String = gate.choices[i]
	var metrics := font.get_string_size(kana, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	while metrics.x > gate_w * 0.86 and font_size > 8:
		font_size -= 2
		metrics = font.get_string_size(kana, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2(x - metrics.x * 0.5, y1 + gate_h * 0.50 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	draw_string(font, baseline + Vector2(font_size * 0.045, font_size * 0.05), kana, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(INK, opacity * 0.55))
	draw_string(font, baseline, kana, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(PAPER, opacity * (0.78 if preview else 1.0)))

func _draw_runner() -> void:
	var x := _mark(route.lane - 1.0, 1.0).x
	var foot := Vector2(x, _contact + _short * 0.048)
	var scale_factor := size.y * 0.345 / Runner.CELL.y
	var hero_h := Runner.CELL.y * scale_factor * 0.80
	var hero_w := Runner.CELL.x * scale_factor * 0.48
	var runner_alpha := 1.0
	if arrived:
		runner_alpha = 1.0 - smoothstep(0.15, 0.45, arrival_age)
	if runner_alpha <= 0.01:
		return
	var aura_center := foot - Vector2(0, hero_h * 0.46)
	# Ground the hero with a soft contact shadow sized to the figure.
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, hero_w * 0.62, Color(0, 0, 0, 0.42 * runner_alpha), true, -1.0, true)
	draw_circle(Vector2.ZERO, hero_w * 0.40, Color(0, 0, 0, 0.35 * runner_alpha), true, -1.0, true)
	if aura_color.a > 0.03:
		draw_arc(Vector2.ZERO, hero_w * 0.66, 0, TAU, 40, Color(aura_color, 0.20 * runner_alpha), _short * 0.0035, true)
	draw_set_transform(Vector2.ZERO)
	if route.shield_armed:
		draw_circle(aura_center, hero_h * 0.52, Color(MINT, 0.10 * runner_alpha), true, -1.0, true)
		draw_arc(aura_center, hero_h * 0.52, 0, TAU, 40, Color(MINT, 0.65 * runner_alpha), _short * 0.0045, true)
		draw_arc(aura_center, hero_h * 0.57, 0.5, PI * 1.25, 28, Color(MINT, 0.30 * runner_alpha), _short * 0.0028, true)
	var anim: Dictionary = Runner.ANIMATIONS.run
	var animation_time: float = route.distance_m / Route.BASE_SPEED
	if impact_age < 0.53 and not impact.is_empty():
		anim = Runner.ANIMATIONS.hit_correct if impact.ok else Runner.ANIMATIONS.hit_wrong
		animation_time = impact_age
	elif route.sprinting:
		anim = Runner.ANIMATIONS.accel
	var frame := 0
	if not reduced_motion:
		frame = int(animation_time * float(anim.fps)) % int(anim.frames)
	var tile := int(anim.start) + frame
	var col := tile % Runner.GRID.x
	@warning_ignore("integer_division")
	var row := tile / Runner.GRID.x
	var source := Rect2(Vector2(col, row) * Runner.CELL, Runner.CELL)
	var lean := 0.0 if reduced_motion else clampf(float(route.target_lane) - route.lane, -1.0, 1.0) * 0.13
	var tint := Color(1, 1, 1, runner_alpha)
	if not is_zero_approx(lean):
		draw_set_transform(foot, lean, Vector2.ONE)
		draw_texture_rect_region(Runner.TEXTURE, Rect2(-Runner.SOLE * scale_factor, Runner.CELL * scale_factor), source, tint)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(Runner.TEXTURE, Rect2(foot - Runner.SOLE * scale_factor, Runner.CELL * scale_factor), source, tint)

func _draw_speed_lines() -> void:
	if reduced_motion or route == null:
		return
	var intensity := 0.0
	if route.get("fever_active") == true:
		intensity = 1.0
	elif route.rush_active:
		intensity = 1.0
	elif route.sprinting:
		intensity = 0.62
	elif route.quick and route.combo_tier >= 2:
		intensity = 0.22 * float(route.combo_tier)
	if intensity <= 0.0:
		return
	var vanishing := Vector2(size.x * 0.5, _horizon)
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var spread := fposmod(float(i) * 0.618, 1.0)
		var phase := fposmod(float(i) * 0.381 + route.distance_m * 0.045, 1.0)
		var point := vanishing + Vector2(side * size.x * (0.27 + 0.22 * spread), (size.y - _horizon) * phase * 0.92)
		var direction := (point - vanishing).normalized()
		var length := _short * (0.06 + 0.17 * phase) * intensity
		var alpha := intensity * (0.16 + 0.38 * phase)
		draw_line(point, point + direction * length, Color(PAPER, alpha),
			maxf(1.5, _short * 0.0055 * (0.5 + phase)), true)

func _draw_wrong_flash() -> void:
	if reduced_motion or impact.is_empty() or impact.get("ok", true) or impact.get("guarded", false):
		return
	var t := impact_age / 0.35
	if t >= 1.0:
		return
	var width := _short * 0.055 * (1.0 - t * 0.45)
	var inset := width * 0.5
	draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0),
		Color(CORAL, (1.0 - t) * 0.42), false, width, true)

func _draw_impact() -> void:
	if impact.is_empty() or impact_age >= 0.53 or reduced_motion:
		return
	var t := impact_age / 0.53
	var color := (AMBER if impact.sprint or impact.get("perfect", false) else MINT) if impact.ok or impact.guarded else CORAL
	var x: float = float(impact.selected_lane) - 1.0 if impact.selected_lane >= 0 else route.lane - 1.0
	var center := _mark(x, 1.0) - Vector2(0, _short * 0.058)
	if impact.get("perfect", false):
		draw_arc(center, _short * lerpf(0.05, 0.17, t), 0, TAU, 36, Color(AMBER, (1.0 - t) * 0.95), _short * 0.006, true)
	if route.quick and impact.ok:
		_draw_stone_fragments(x)
		return
	draw_arc(center, _short * lerpf(0.022, 0.109, t), 0, TAU, 32, Color(color, (1.0 - t) * 0.8), _short * 0.004, true)
	for i in 10:
		var unit := Vector2.from_angle(float(i) * TAU / 10.0 + float(impact.index))
		var origin := center + unit * _short * lerpf(0.024, 0.16, t)
		draw_line(origin, origin + unit * _short * 0.029 * (1.0 - t), Color(color, 1.0 - t), _short * 0.003, true)

func _draw_stone_fragments(lane: float) -> void:
	var t := impact_age / 0.36
	if t >= 1.0:
		return
	var hit_distance: float = route.gates[impact.index].distance_m
	var depth := _depth(hit_distance - route.distance_m)
	var scale_px := _short * depth
	var center := _mark(lane, depth) - Vector2(0, scale_px * 0.06)
	var surge: bool = impact.surge
	var color := AMBER if surge or impact.sprint or impact.rush or impact.get("perfect", false) else MINT
	var fade := (1.0 - t) * (1.0 - t)
	var power := 1.35 if surge else 1.0
	draw_arc(center, scale_px * lerpf(0.04, 0.13, t) * power, 0, TAU, 28, Color(color, fade * 0.35),
		scale_px * 0.004, true)
	var count := 17 if surge else 11
	for i in count:
		var direction := Vector2.from_angle(float(i) * TAU / count + impact.index * 0.71)
		var speed := 0.82 + (i % 4) * 0.14
		var tip := center + direction * scale_px * lerpf(0.022, 0.19, t) * speed * power
		tip.y += scale_px * t * t * 0.085
		var edge := direction.orthogonal() * scale_px * (0.008 + (i % 3) * 0.003)
		var tail := tip - direction * scale_px * 0.045
		tail.y += scale_px * t * t * 0.085
		draw_colored_polygon(PackedVector2Array([tip + edge, tip - edge, tail]), Color(color, fade))
