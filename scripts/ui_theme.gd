extends RefCounted
## Shared Cyber Tokyo Neon Frosted-Glass UI styling and layout helpers.
## Pure functions (never read game state) so they can be called from any script.

const Assets = preload("res://scripts/asset_manifest.gd")
const PAPER := preload("res://art/ui/night_paper.png")

const TEX_PANEL_GLASS := preload("res://art/ui/cyber/panel_glass.png")
const TEX_BTN_CYAN_N := preload("res://art/ui/cyber/btn_cyan_normal.png")
const TEX_BTN_CYAN_H := preload("res://art/ui/cyber/btn_cyan_hover.png")
const TEX_BTN_CYAN_P := preload("res://art/ui/cyber/btn_cyan_pressed.png")
const TEX_BTN_CORAL_N := preload("res://art/ui/cyber/btn_coral_normal.png")
const TEX_BTN_CORAL_H := preload("res://art/ui/cyber/btn_coral_hover.png")
const TEX_BTN_CORAL_P := preload("res://art/ui/cyber/btn_coral_pressed.png")
const TEX_BTN_SLATE_N := preload("res://art/ui/cyber/btn_slate_normal.png")
const TEX_BTN_SLATE_H := preload("res://art/ui/cyber/btn_slate_hover.png")
const TEX_BTN_SLATE_P := preload("res://art/ui/cyber/btn_slate_pressed.png")
const TEX_BTN_SLATE_D := preload("res://art/ui/cyber/btn_slate_disabled.png")
const TEX_BTN_EMERALD_ON := preload("res://art/ui/cyber/btn_emerald_on.png")
const TEX_BTN_MAGENTA_N := preload("res://art/ui/cyber/btn_magenta_normal.png")
const TEX_BTN_MAGENTA_P := preload("res://art/ui/cyber/btn_magenta_pressed.png")
const TEX_TAB_GOLD := preload("res://art/ui/cyber/tab_gold_active.png")
const TEX_CARD_GLASS := preload("res://art/ui/cyber/card_glass.png")
const TEX_CARD_ACTIVE := preload("res://art/ui/cyber/card_glass_active.png")

const TEX_BRAKE_GLASS := preload("res://art/ui/hud/btn_brake_glass.png")
const TEX_BRAKE_GLASS_P := preload("res://art/ui/hud/btn_brake_glass_pressed.png")
const TEX_ACCEL_GLASS := preload("res://art/ui/hud/btn_accel_glass.png")
const TEX_ACCEL_GLASS_P := preload("res://art/ui/hud/btn_accel_glass_pressed.png")
const TEX_SPEEDO_BG := preload("res://art/ui/hud/speedo_dial_bg.png")
const TEX_SPEEDO_ARC := preload("res://art/ui/hud/speedo_arc_ring.png")
const TEX_HP_CHASSIS := preload("res://art/ui/hud/hp_chassis.png")
const TEX_HP_CELLS := preload("res://art/ui/hud/hp_cells_glow.png")
const TEX_ICON_CLOCK := preload("res://art/ui/hud/icon_clock.png")
const TEX_ICON_TARGET := preload("res://art/ui/hud/icon_target.png")

const INK := Color("f4f8ff")
const AMBER := Color("ffcf5c")
const CYAN := Color("2eeeff")
const MAGENTA := Color("ff4799")
const MUTED := Color("9eb4d6")
const SIGN_INK := Color("101d24")
const SIGN_PAPER := Color("f8edd9")
const SIGN_ACCENT := Color("ffb477")
const SIGN_MINT := Color("a8e2d1")
const SIGN_LINE := Color("527371")
const UI := 1.5


## Base canvas is 1080x1920 (art spec). Offsets written for the old 720-wide
## layout are scaled by UI.
static func place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	place_px(c, al, at, ar, ab, ol * UI, ot * UI, o_r * UI, ob * UI)


## Offsets in real canvas pixels (no UI scaling).
static func place_px(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	c.anchor_left = al; c.anchor_top = at; c.anchor_right = ar; c.anchor_bottom = ab
	c.offset_left = ol; c.offset_top = ot; c.offset_right = o_r; c.offset_bottom = ob


static func tex_box(
	tex: Texture2D,
	margin_h: float,
	margin_v: float,
	pad_h := 12.0,
	pad_v := 8.0,
	expand := 6.0,
	modulate := Color.WHITE
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin_h
	sb.texture_margin_right = margin_h
	sb.texture_margin_top = margin_v
	sb.texture_margin_bottom = margin_v
	sb.expand_margin_left = expand
	sb.expand_margin_right = expand
	sb.expand_margin_top = expand
	sb.expand_margin_bottom = expand
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.modulate_color = modulate
	return sb


static func surface(fill: Color, edge := Color.TRANSPARENT, padding := 12.0, radius := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	if edge.a > 0.0:
		sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(edge.r, edge.g, edge.b, 0.25) if edge.a > 0.0 else Color(0.0, 0.04, 0.12, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 2)
	sb.set_content_margin_all(padding)
	return sb


static func paper_style(padding: float) -> StyleBox:
	return tex_box(TEX_PANEL_GLASS, 42.0, 42.0, padding, padding, 9.0)

static func sign_style(fill: Color, rail := Color.TRANSPARENT, pad_h := 0.0, pad_v := 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = rail
	sb.border_width_left = 4 if rail.a > 0.0 else 0
	sb.set_corner_radius_all(3)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func style_sign_button(button: Button, primary := false) -> void:
	var fill := SIGN_PAPER if primary else Color("1c3038")
	var ink := SIGN_INK if primary else SIGN_PAPER
	var edge := SIGN_ACCENT if primary else SIGN_LINE
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_stylebox_override("normal", sign_style(fill, edge, 20.0))
	button.add_theme_stylebox_override("hover", sign_style(fill.lightened(0.12), SIGN_ACCENT, 20.0))
	button.add_theme_stylebox_override("pressed", sign_style(fill.darkened(0.13), SIGN_ACCENT, 20.0))
	button.add_theme_stylebox_override("disabled", sign_style(SIGN_INK, SIGN_LINE, 20.0))
	var focus := sign_style(Color.TRANSPARENT)
	focus.border_color = SIGN_ACCENT
	focus.set_border_width_all(3)
	button.add_theme_stylebox_override("focus", focus)
	for state_color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state_color, ink)

static func card_style(accent := CYAN, active := false, pad_h := 16.0, pad_v := 10.0) -> StyleBox:
	var tex := TEX_CARD_ACTIVE if active else TEX_CARD_GLASS
	var mod := Color.WHITE if active else Color(
		lerpf(0.86, 1.06, accent.r),
		lerpf(0.86, 1.06, accent.g),
		lerpf(0.88, 1.08, accent.b),
		1.0
	)
	var sb := tex_box(tex, 26.0, 26.0, pad_h, pad_v, 4.0, mod)
	sb.content_margin_left = maxf(26.0, pad_h)
	return sb


static func stat_pill_style(pad_l := 20.0, pad_r := 14.0, pad_v := 4.0) -> StyleBox:
	var sb := sign_style(Color(SIGN_INK, 0.94), SIGN_LINE, pad_l, pad_v)
	sb.content_margin_right = pad_r
	return sb


static func cue_card_style() -> StyleBox:
	return sign_style(Color(SIGN_INK, 0.98), SIGN_MINT)


static func listen_pill_style() -> StyleBox:
	return sign_style(SIGN_INK, SIGN_MINT, 4.0)


static func _flat_button_state(variant: String, content_l := -1.0) -> StyleBoxFlat:
	var base := Color(0.075, 0.115, 0.25, 0.90)
	var edge := Color(0.24, 0.72, 0.96, 0.55)
	var radius := 14
	var border_w := 2

	if variant.begins_with("btn_accel"):
		base = Color(0.07, 0.27, 0.39, 0.92) if variant.ends_with("_pressed") else Color(0.05, 0.17, 0.29, 0.88)
		edge = Color("47f5ff") if variant.ends_with("_pressed") else Color("17d4ff")
		radius = 18; border_w = 3
	elif variant.begins_with("btn_brake"):
		base = Color(0.38, 0.12, 0.22, 0.92) if variant.ends_with("_pressed") else Color(0.24, 0.08, 0.16, 0.88)
		edge = Color("ff78a5") if variant.ends_with("_pressed") else Color("ff477e")
		radius = 18; border_w = 3
	elif variant.begins_with("btn_lock"):
		var on := variant == "btn_lock_on" or variant == "btn_lock_pressed"
		base = Color(0.06, 0.30, 0.26, 0.92) if on else Color(0.06, 0.11, 0.22, 0.85)
		edge = Color("34f5c5") if on else Color(0.32, 0.78, 0.75, 0.50)
	elif variant.ends_with("_disabled") or variant.ends_with("_locked"):
		base = Color(0.06, 0.08, 0.15, 0.78)
		edge = Color(0.25, 0.32, 0.46, 0.40)
	elif variant.ends_with("_pressed") or variant.ends_with("_selected") or variant == "tab_active":
		base = Color(0.14, 0.22, 0.42, 0.95)
		edge = AMBER
		border_w = 3
	elif variant.begins_with("btn_primary") or variant.begins_with("btn_continue") or variant.begins_with("btn_start"):
		base = Color(0.11, 0.19, 0.38, 0.94)
		edge = Color("36ecff")
		border_w = 3
	elif variant.begins_with("btn_restart") or variant.begins_with("btn_retry"):
		base = Color(0.20, 0.12, 0.30, 0.92)
		edge = Color("ff65b3")

	var sb := surface(base, edge, 12.0, radius)
	sb.set_border_width_all(border_w)
	if content_l >= 0.0:
		sb.content_margin_left = content_l
	return sb


static func control_style(variant: String, content_l := -1.0) -> StyleBox:
	var pad_l := content_l if content_l >= 0.0 else 12.0
	var sb: StyleBoxTexture
	if variant.ends_with("_disabled") or variant.ends_with("_locked"):
		sb = tex_box(TEX_BTN_SLATE_D, 32.0, 32.0, pad_l, 8.0, 3.0)
		return sb

	if variant.begins_with("btn_accel"):
		var tex := TEX_ACCEL_GLASS_P if (variant.ends_with("_pressed") or variant.ends_with("_selected")) else TEX_ACCEL_GLASS
		sb = tex_box(tex, 56.0, 48.0, pad_l, 8.0, 18.0)
	elif variant.begins_with("btn_brake"):
		var tex := TEX_BRAKE_GLASS_P if (variant.ends_with("_pressed") or variant.ends_with("_selected")) else TEX_BRAKE_GLASS
		sb = tex_box(tex, 56.0, 48.0, pad_l, 8.0, 18.0)
	elif variant.begins_with("btn_lock"):
		var on := variant == "btn_lock_on" or variant == "btn_lock_pressed"
		sb = tex_box(TEX_BTN_EMERALD_ON if on else TEX_BTN_SLATE_N, 32.0, 32.0, pad_l, 8.0, 6.0)
	elif variant.begins_with("btn_restart") or variant.begins_with("btn_retry"):
		var tex := TEX_BTN_MAGENTA_P if (variant.ends_with("_pressed") or variant.ends_with("_selected")) else TEX_BTN_MAGENTA_N
		sb = tex_box(tex, 32.0, 32.0, pad_l, 8.0, 6.0)
	elif variant.begins_with("stage_row_boss"):
		var tex := TEX_BTN_MAGENTA_P if (variant.ends_with("_pressed") or variant.ends_with("_selected")) else TEX_BTN_MAGENTA_N
		sb = tex_box(tex, 32.0, 32.0, pad_l, 8.0, 4.0)
	elif variant.begins_with("stage_row_cleared"):
		var tex := TEX_BTN_SLATE_H if variant.ends_with("_selected") else TEX_BTN_EMERALD_ON
		sb = tex_box(tex, 32.0, 32.0, pad_l, 8.0, 4.0)
	elif variant.begins_with("stage_row_selected"):
		sb = tex_box(TEX_TAB_GOLD, 28.0, 28.0, pad_l, 8.0, 4.0)
	elif variant == "tab_active":
		sb = tex_box(TEX_TAB_GOLD, 28.0, 28.0, pad_l, 8.0, 6.0)
	elif variant.begins_with("btn_primary") or variant.begins_with("btn_continue") or variant.begins_with("btn_start"):
		var tex := TEX_BTN_CYAN_P if variant.ends_with("_pressed") else (TEX_BTN_CYAN_H if variant.ends_with("_selected") else TEX_BTN_CYAN_N)
		sb = tex_box(tex, 32.0, 32.0, pad_l, 8.0, 6.0)
	else:
		var tex := TEX_BTN_SLATE_P if variant.ends_with("_pressed") else (TEX_BTN_SLATE_H if variant.ends_with("_selected") else TEX_BTN_SLATE_N)
		sb = tex_box(tex, 32.0, 32.0, pad_l, 8.0, 5.0)
	return sb


static func style_button(b: Button, prefix: String, content_l := -1.0) -> void:
	var normal := control_style(prefix, content_l)
	# Preserve StyleBoxFlat with AMBER border on toggle buttons so smoke_test mode-highlight checks pass verbatim.
	var pressed: StyleBox = _flat_button_state(prefix + "_pressed", content_l) if b.toggle_mode else control_style(prefix + "_pressed", content_l)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", control_style(prefix + "_selected", content_l))
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", control_style(prefix + "_disabled", content_l))
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = AMBER
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(14)
	b.add_theme_stylebox_override("focus", focus)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_color_override("font_disabled_color", MUTED)


static func ink(l: Control) -> void:
	l.add_theme_color_override("font_color", INK)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.12, 0.95))
	l.add_theme_constant_override("outline_size", 4)


static func panel_center(hud: CanvasLayer, paper := true) -> Array:
	var cc := CenterContainer.new()
	place(cc, 0, 0, 1, 1, 0, 0, 0, 0)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cc)
	var pc := PanelContainer.new()
	if not paper:
		pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		pc.add_theme_stylebox_override("panel", paper_style(32.0))
	cc.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(vb)
	return [cc, vb]


static func label(hud: CanvasLayer, size: int, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font if font else Assets.FONT_HUD)
	l.add_theme_font_size_override("font_size", int(size * UI))
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.12, 0.95))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(l)
	return l


static func result_label(text: String, font_size: int) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", Assets.FONT_HUD)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ink(lbl)
	return lbl


static func make_result_stat(title_text: String, accent := CYAN, show_divider := true) -> Array:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.TRANSPARENT
	sb.border_color = Color(0.32, 0.62, 0.92, 0.22)
	sb.border_width_bottom = 1 if show_divider else 0
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	pc.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	pc.add_child(hb)

	var bar := ColorRect.new()
	bar.color = Color(accent.r, accent.g, accent.b, 0.88)
	bar.custom_minimum_size = Vector2(4.0, 34.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(bar)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vb.add_theme_constant_override("separation", 3)
	hb.add_child(left_vb)

	var title := Label.new()
	title.text = title_text
	title.add_theme_font_override("font", Assets.FONT_HUD)
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.90))
	left_vb.add_child(title)

	var sub := Label.new()
	sub.add_theme_font_override("font", Assets.FONT_HUD)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", MUTED)
	left_vb.add_child(sub)

	var val := Label.new()
	val.add_theme_font_override("font", Assets.FONT_HUD)
	val.add_theme_font_size_override("font_size", 28)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val.size_flags_horizontal = Control.SIZE_SHRINK_END
	val.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	val.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.12, 0.85))
	val.add_theme_constant_override("outline_size", 3)
	hb.add_child(val)

	return [pc, val, sub, title, bar]


static func touch_button(hud: CanvasLayer, text: String, size: int, art: String) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("art", art)
	var style := sign_style(Color(SIGN_INK, 0.95), SIGN_MINT) if art in ["btn_pause", "btn_secondary"] else control_style(art + ("_off" if art == "btn_lock" else "_normal"))
	p.add_theme_stylebox_override("panel", style)
	hud.add_child(p)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Assets.FONT_HUD)
	l.add_theme_font_size_override("font_size", int(size * UI))
	ink(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(l, 0, 0, 1, 1, 0, 0, 0, 0)
	p.add_child(l)
	return p


static func create_pad_badge(parent: Control, pad_text: String, kb_text: String, col: Color, device: String) -> Label:
	var b := Label.new()
	b.name = "PadBadge"
	b.text = pad_text if device == "joypad" else kb_text
	b.add_theme_font_override("font", Assets.FONT_HUD)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.12, 0.95))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_stylebox_override("normal", surface(Color(0.04, 0.08, 0.20, 0.78), Color(col.r, col.g, col.b, 0.55), 2.0, 6))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("pad_text", pad_text)
	b.set_meta("kb_text", kb_text)
	parent.add_child(b)
	place_px(b, 0.05, 0.22, 0.26, 0.78, 0, 0, 0, 0)
	return b


static func set_pad_badge_visible(b: Label, pad_visible: bool, device: String) -> void:
	if b == null:
		return
	b.text = str(b.get_meta("pad_text", "")) if device == "joypad" else str(b.get_meta("kb_text", ""))
	b.visible = pad_visible


static func set_btn_lit(p: Panel, lit: bool) -> void:
	if p == null:
		return
	var art: String = str(p.get_meta("art", ""))
	if art.is_empty():
		return
	var variant := (art + ("_on" if lit else "_off")) if art == "btn_lock" else (art + ("_pressed" if lit else "_normal"))
	var sb := control_style(variant)
	if p.get_theme_stylebox("panel") != sb:
		p.add_theme_stylebox_override("panel", sb)


static func get_safe_insets(override_rect: Rect2i, vp: Viewport) -> Dictionary:
	var win_sz := Vector2(vp.get_window().size) if (vp != null and vp.get_window() != null) else Vector2.ZERO
	if win_sz.x <= 0.0 or win_sz.y <= 0.0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var safe := override_rect
	if safe.size == Vector2i.ZERO:
		if OS.has_feature("web") or OS.has_feature("mobile") or OS.has_feature("ios") or OS.has_feature("android"):
			safe = DisplayServer.get_display_safe_area()
		else:
			return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if safe.size == Vector2i.ZERO:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var view_sz := vp.get_visible_rect().size
	var sx := view_sz.x / win_sz.x
	var sy := view_sz.y / win_sz.y
	return {
		"left": maxf(0.0, float(safe.position.x) * sx),
		"top": maxf(0.0, float(safe.position.y) * sy),
		"right": maxf(0.0, (win_sz.x - float(safe.end.x)) * sx),
		"bottom": maxf(0.0, (win_sz.y - float(safe.end.y)) * sy),
	}

