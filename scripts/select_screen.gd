extends RefCounted
## Level select screen (選關): minimalist Cyber Tokyo layout with unified
## script toggle capsule, draggable distance slider bar, and clean stage list.

const Assets = preload("res://scripts/asset_manifest.gd")
const Art = preload("res://scripts/art_manifest.gd")
const LevelDB = preload("res://scripts/level_db.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

var g

func _init(game) -> void:
	g = game


class DistanceTrack extends Control:
	var active_idx := 0
	var count := 3

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.x <= 20.0 or size.y <= 10.0 or count < 2:
			return
		var y := size.y * 0.76
		var step := size.x / float(count)
		var x_start := step * 0.5
		var x_end := size.x - step * 0.5
		var x_active := step * (float(active_idx) + 0.5)

		# Base rail
		draw_line(Vector2(x_start, y), Vector2(x_end, y), Color(0.20, 0.34, 0.58, 0.65), 3.0, true)
		# Active cyan glow fill up to selected stop
		if x_active > x_start:
			draw_line(Vector2(x_start, y), Vector2(x_active, y), Color(0.18, 0.90, 1.0, 0.45), 6.0, true)
			draw_line(Vector2(x_start, y), Vector2(x_active, y), Color("36ecff"), 3.0, true)

		# Nodes along track
		for i in count:
			var nx := step * (float(i) + 0.5)
			if i == active_idx:
				draw_circle(Vector2(nx, y), 9.0, Color(0.21, 0.93, 1.0, 0.28))
				draw_circle(Vector2(nx, y), 5.5, Color("36ecff"))
				draw_circle(Vector2(nx, y), 2.5, Color.WHITE)
			elif i < active_idx:
				draw_circle(Vector2(nx, y), 4.0, Color("36ecff"))
			else:
				draw_circle(Vector2(nx, y), 4.0, Color(0.28, 0.44, 0.70, 0.9))


static func _pill_style(fill: Color, edge := Color.TRANSPARENT, radius := 10, border_w := 1, pad_h := 12.0, pad_v := 6.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	if edge.a > 0.0 and border_w > 0:
		sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func _style_ghost_btn(b: Button, accent := Color("36ecff"), active := false) -> void:
	var norm := _pill_style(
		Color(0.10, 0.22, 0.42, 0.85) if active else Color(0.05, 0.09, 0.20, 0.65),
		Color(accent, 0.82) if active else Color(0.26, 0.42, 0.68, 0.45),
		10, 2 if active else 1, 10.0, 6.0
	)
	var hov := _pill_style(Color(0.12, 0.24, 0.46, 0.90), Color(accent, 0.95), 10, 2, 10.0, 6.0)
	var prs := _pill_style(Color(0.16, 0.30, 0.54, 0.95), UiTheme.AMBER, 10, 2, 10.0, 6.0)
	var dis := _pill_style(Color(0.04, 0.06, 0.14, 0.45), Color(0.20, 0.26, 0.38, 0.30), 10, 1, 10.0, 6.0)
	var foc := _pill_style(Color.TRANSPARENT, UiTheme.AMBER, 10, 2, 0.0, 0.0)
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", prs)
	b.add_theme_stylebox_override("hover_pressed", prs)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", foc)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, UiTheme.INK)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.54, 0.70, 0.65))


static func _style_stage_row(b: Button, typ: String, cleared: bool, meta_w: float) -> void:
	var accent := UiTheme.SIGN_ACCENT if typ != "normal" else (UiTheme.SIGN_MINT if cleared else UiTheme.SIGN_LINE)
	var norm := UiTheme.sign_style(Color("1c3038"), accent, 18.0, 8.0)
	var hov := UiTheme.sign_style(Color("2c444b"), UiTheme.SIGN_MINT, 18.0, 8.0)
	var prs := UiTheme.sign_style(Color("344b50"), UiTheme.SIGN_ACCENT, 18.0, 8.0)
	var dis := UiTheme.sign_style(Color(UiTheme.SIGN_INK, 0.5), Color("2a4349"), 18.0, 8.0)
	var foc := _pill_style(Color.TRANSPARENT, UiTheme.SIGN_ACCENT, 3, 3, 0.0, 0.0)
	for surface in [norm, hov, prs, dis]:
		surface.content_margin_right = meta_w + 38.0

	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", prs)
	b.add_theme_stylebox_override("hover_pressed", prs)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", foc)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, UiTheme.SIGN_PAPER)
	b.add_theme_color_override("font_disabled_color", Color("9aadb0"))


func layout_scroll() -> void:
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var short_side := minf(view.x, view.y)
	var insets: Dictionary = g.get_safe_insets()
	var footer_height := maxf(72.0, short_side * 0.113)
	if is_instance_valid(g.btn_tutorial) and g.btn_tutorial.is_inside_tree():
		var font_size := roundi(short_side * 0.030)
		var compact: bool = font_size * 8.0 + 48.0 > g.btn_tutorial.custom_minimum_size.x
		g.btn_tutorial.text = I18n.t("BTN_TUTORIAL_COMPACT", "新手練習") if compact else I18n.t("BTN_TUTORIAL", "新手練習 · 3 題")
		g.btn_settings.text = (I18n.t("SETTINGS_BTN_COMPACT", "設定 · %s") if compact else I18n.t("SETTINGS_BTN", "設定（%s模式）")) % g.mode_name()
		if is_instance_valid(g.btn_to_title):
			g.btn_to_title.text = I18n.t("BTN_TO_TITLE", "回主畫面")
		for button in [g.btn_tutorial, g.btn_settings, g.btn_to_title]:
			if button != null and is_instance_valid(button):
				button.custom_minimum_size.y = footer_height
				button.add_theme_font_size_override("font_size", font_size)
	if not is_instance_valid(g.select_scroll) or not is_instance_valid(g.select_columns):
		return
	var pixel_scale := float(g.get_window().size.y) / view.y
	var stage_height := maxf(88.0, ceilf(44.0 / maxf(0.001, pixel_scale)))
	for button in g.level_buttons:
		button.custom_minimum_size.y = stage_height
	var wide := view.x >= view.y * 1.25
	g.select_columns.vertical = not wide
	var outer: PanelContainer = g.select_box.get_child(0)
	var toolbar_sheet: PanelContainer = g.select_toolbar.get_parent()
	var index_sheet: PanelContainer = g.select_scroll.get_parent()
	outer.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if wide else UiTheme.sign_style(Color(UiTheme.SIGN_INK, 0.97), UiTheme.SIGN_LINE, 24.0, 24.0))
	for sheet in [toolbar_sheet, index_sheet]:
		sheet.add_theme_stylebox_override("panel", UiTheme.sign_style(Color(UiTheme.SIGN_INK, 0.97), UiTheme.SIGN_LINE, 20.0, 20.0) if wide else StyleBoxEmpty.new())
	if is_instance_valid(g.select_footer):
		var parent: Node = g.select_toolbar if wide else g.select_list
		if g.select_footer.get_parent() != parent:
			var focus: Control = g.get_viewport().gui_get_focus_owner()
			g.select_footer.reparent(parent, false)
			if focus != null and g.select_footer.is_ancestor_of(focus):
				focus.grab_focus.call_deferred()
		g.select_footer.vertical = wide
		for button in g.select_footer.get_children():
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var usable_h := view.y - float(insets.top) - float(insets.bottom) - 88.0
	var toolbar_h: float = g.select_toolbar.get_combined_minimum_size().y + 10.0 if not wide else 0.0
	var foot_h := 0.0 if wide else footer_height
	g.select_scroll.custom_minimum_size.y = maxf(120.0, usable_h - toolbar_h - foot_h)
	g.select_scroll.clip_contents = true


func show() -> void:
	if is_instance_valid(g.achievement_toast):
		g.achievement_toast.hide()
	g._end_tutorial()
	g.leave_drill()
	g.is_endless = false
	g.is_drill = false
	g.is_daily = false
	g.ctrl.max_speed = float(g.cfg.get("speed", {}).get("max_speed_kmh", 60.0)) / 3.6
	var spacing := float(g.cfg.get("track", {}).get("row_spacing_m", 24.0))
	if is_finite(spacing) and spacing > 0.0:
		g.row_spacing = spacing
	var HP_def: Dictionary = g.cfg.get("hp", {})
	g.base_max_hp = maxi(1, int(g.lvl.get("max_hp", HP_def.get("max_hp", 100)))) if not g.lvl.is_empty() else maxi(1, int(HP_def.get("max_hp", 100)))
	g.wrong_damage = int(g.lvl.get("wrong_damage", HP_def.get("wrong_damage", 35))) if not g.lvl.is_empty() else int(HP_def.get("wrong_damage", 35))
	g.miss_damage = int(g.lvl.get("miss_damage", HP_def.get("miss_damage", 0))) if not g.lvl.is_empty() else int(HP_def.get("miss_damage", 0))
	g.correct_heal = int(g.lvl.get("correct_heal", HP_def.get("correct_heal", 5))) if not g.lvl.is_empty() else int(HP_def.get("correct_heal", 5))
	if g.chart_box != null:
		g.chart_box.visible = false
	if g.title_box != null:
		g.title_box.visible = false
	if g.endless_box != null:
		g.endless_box.visible = false
	if g.shop_box != null:
		g.shop_box.visible = false
	if g.achievements_box != null:
		g.achievements_box.visible = false
	g.settings_box.visible = false
	g.pause_box.visible = false
	g.review_box.visible = false
	g._update_pad_bar()
	g._update_title_prompts()
	g.voice.stream_paused = false
	g.voice.stop()
	g.music.stream_paused = false
	g._release_inputs()
	g.state = g.State.SELECT
	g.ctrl.reset()
	if g.music.playing:
		g.music.stop()
	if g.results != null:
		g.results.stop_reveal()
	g.results_box.visible = false
	g.lbl_center.text = ""
	g.lbl_hint.text = ""
	for c in g.select_list.get_children():
		g.select_list.remove_child(c)
		c.queue_free()
	g.level_buttons.clear()
	var insets: Dictionary = g.get_safe_insets()
	var vs: Vector2 = g.get_viewport().get_visible_rect().size
	var available_w: float = vs.x - 92.0 - float(insets.left) - float(insets.right)
	var w := clampf(available_w, 640.0, 880.0)
	g.select_columns = BoxContainer.new()
	g.select_columns.add_theme_constant_override("separation", 20)
	g.select_list.add_child(g.select_columns)
	g.select_toolbar = VBoxContainer.new()
	g.select_toolbar.add_theme_constant_override("separation", 10)
	var toolbar_sheet := PanelContainer.new()
	toolbar_sheet.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	g.select_columns.add_child(toolbar_sheet)
	toolbar_sheet.add_child(g.select_toolbar)

	var rank_info: Dictionary = g.save.get_player_rank()
	var daily_info: Dictionary = g.save.check_daily_status()

	# 1. Clean Header Row (No boxy frame clutter — crisp rank/title left, points pill right)
	var header_hb := HBoxContainer.new()
	header_hb.custom_minimum_size = Vector2(w, 38 * UiTheme.UI)
	header_hb.add_theme_constant_override("separation", 12)
	g.select_toolbar.add_child(header_hb)

	var title := Label.new()
	title.text = I18n.t("TITLE_SELECT", "選關")
	title.add_theme_font_override("font", Assets.FONT_HUD)
	title.add_theme_font_size_override("font_size", int(26 * UiTheme.UI))
	title.add_theme_color_override("font_color", UiTheme.SIGN_PAPER)
	header_hb.add_child(title)

	var lbl_rank := Label.new()
	lbl_rank.text = "%s · %s" % [I18n.t(str(rank_info.get("badge_key", "")), str(rank_info.badge)), I18n.t(str(rank_info.get("title_key", "")), str(rank_info.title))]
	lbl_rank.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_rank.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	lbl_rank.add_theme_color_override("font_color", UiTheme.MUTED)
	lbl_rank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hb.add_child(lbl_rank)

	g.lbl_points = Label.new()
	g.lbl_points.text = I18n.t("POINTS_UNREADABLE", "讀不到紀錄") if g.save.unreadable else (I18n.t("POINTS_TOTAL", "%d 點") % g.save.points())
	if g.progress_pending:
		g.lbl_points.text += I18n.t("POINTS_PENDING", "・未存檔")
	g.lbl_points.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_points.add_theme_font_size_override("font_size", int(17 * UiTheme.UI))
	g.lbl_points.add_theme_color_override("font_color", UiTheme.AMBER)
	g.lbl_points.add_theme_stylebox_override("normal", _pill_style(Color(0.08, 0.12, 0.24, 0.85), Color(UiTheme.AMBER, 0.55), 14, 1, 12.0, 4.0))
	header_hb.add_child(g.lbl_points)

	# 2. Compact Action Strip (Daily + Minimal Ghost Nav Pills)
	var nav_grid := HBoxContainer.new()
	nav_grid.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_grid.add_theme_constant_override("separation", 8)
	nav_grid.custom_minimum_size.x = w
	g.select_toolbar.add_child(nav_grid)

	g.btn_daily = g._button(I18n.t("BTN_DAILY_SHORT", "★ 今日特快") if not daily_info.completed else I18n.t("DAILY_REPLAY_SHORT", "今日特快"))
	_style_ghost_btn(g.btn_daily, Color("36ecff"), not daily_info.completed)
	g.btn_daily.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
	g.btn_daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.btn_daily.size_flags_stretch_ratio = 1.35
	g.btn_daily.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	g.btn_daily.pressed.connect(g.start_daily_run)
	g.btn_daily.visible = g._meta_unlocked()
	nav_grid.add_child(g.btn_daily)

	g.btn_chart = g._button(I18n.t("BTN_CHART", "特訓"))
	_style_ghost_btn(g.btn_chart)
	g.btn_chart.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
	g.btn_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.btn_chart.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	g.btn_chart.pressed.connect(func(): g.show_chart())
	nav_grid.add_child(g.btn_chart)

	g.btn_endless = g._button(I18n.t("BTN_ENDLESS", "無盡"))
	_style_ghost_btn(g.btn_endless, Color("ff5fa8"))
	g.btn_endless.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
	g.btn_endless.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.btn_endless.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	g.btn_endless.pressed.connect(g.show_endless)
	g.btn_endless.visible = g._meta_unlocked()
	nav_grid.add_child(g.btn_endless)

	g.btn_shop = g._button(I18n.t("BTN_SHOP", "商城"))
	_style_ghost_btn(g.btn_shop, UiTheme.AMBER)
	g.btn_shop.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
	g.btn_shop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.btn_shop.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	g.btn_shop.pressed.connect(g.show_shop)
	g.btn_shop.visible = true
	nav_grid.add_child(g.btn_shop)

	g.btn_achievements = g._button(I18n.t("BTN_ACHIEVEMENTS", "成就"))
	_style_ghost_btn(g.btn_achievements)
	g.btn_achievements.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
	g.btn_achievements.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.btn_achievements.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	g.btn_achievements.pressed.connect(g.show_achievements)
	g.btn_achievements.visible = g._meta_unlocked()
	nav_grid.add_child(g.btn_achievements)

	g.add_save_retry(g.select_toolbar)

	# 3. Unified Script Switch Pill + Draggable Distance Slider Track
	var controls_hb := BoxContainer.new()
	controls_hb.vertical = false
	controls_hb.add_theme_constant_override("separation", 12)
	controls_hb.custom_minimum_size.x = w
	g.select_toolbar.add_child(controls_hb)

	# 3A. Single Unified Left-Right Toggle Pill for Hiragana <-> Katakana
	var script_shell := PanelContainer.new()
	script_shell.add_theme_stylebox_override("panel", _pill_style(Color(0.04, 0.07, 0.16, 0.90), Color(0.24, 0.42, 0.72, 0.55), 14, 1, 4.0, 4.0))
	script_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_hb.add_child(script_shell)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 2)
	script_shell.add_child(tabs)

	g.btn_tab_hira = g._button(I18n.t("TAB_HIRA", "平假名"))
	g.btn_tab_kata = g._button(I18n.t("TAB_KATA", "片假名"))
	var kata_open := false
	for i in g.levels.size():
		if g.levels[i].get("script") == "kata" and g.save.is_unlocked(g.levels, i):
			kata_open = true
			break
	var empty_sb := _pill_style(Color.TRANSPARENT, Color.TRANSPARENT, 10, 0, 8.0, 4.0)
	var active_pill_sb := _pill_style(Color(0.12, 0.28, 0.52, 0.92), Color("36ecff"), 10, 1, 8.0, 4.0)
	var locked_pill_sb := _pill_style(Color.TRANSPARENT, Color.TRANSPARENT, 10, 0, 8.0, 4.0)
	var focus_pill_sb := _pill_style(Color.TRANSPARENT, UiTheme.AMBER, 10, 2, 0.0, 0.0)
	for b in [g.btn_tab_hira, g.btn_tab_kata]:
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
		b.add_theme_font_size_override("font_size", int(17 * UiTheme.UI))
		b.add_theme_stylebox_override("normal", empty_sb)
		b.add_theme_stylebox_override("hover", _pill_style(Color(0.10, 0.18, 0.34, 0.55), Color(0.3, 0.6, 0.9, 0.35), 10, 1, 8.0, 4.0))
		b.add_theme_stylebox_override("pressed", active_pill_sb)
		b.add_theme_stylebox_override("hover_pressed", active_pill_sb)
		b.add_theme_stylebox_override("disabled", locked_pill_sb)
		b.add_theme_stylebox_override("focus", focus_pill_sb)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, UiTheme.INK)
		b.add_theme_color_override("font_disabled_color", Color(0.42, 0.50, 0.65, 0.50))
		tabs.add_child(b)
	g.btn_tab_kata.disabled = not kata_open
	if g.btn_tab_kata.disabled:
		g.btn_tab_kata.text = I18n.t("TAB_KATA_LOCKED", "片假名 🔒")
	g.btn_tab_hira.button_pressed = g.select_tab == "hira"
	g.btn_tab_kata.button_pressed = g.select_tab == "kata"
	g.btn_tab_hira.pressed.connect(func():
		if g.select_tab == "hira" and not g.btn_tab_kata.disabled:
			select_kana_tab("kata")
		else:
			select_kana_tab("hira")
	)
	g.btn_tab_kata.pressed.connect(select_kana_tab.bind("kata"))

	# 3B. Draggable Distance Slider Track Bar (短程 ──●── 中程 ─── 長程)
	var dist_order: Array = g.cfg.get("distances", {}).get("order", ["short", "mid", "long"])
	var dist_shell := PanelContainer.new()
	dist_shell.add_theme_stylebox_override("panel", _pill_style(Color(0.04, 0.07, 0.16, 0.90), Color(0.24, 0.42, 0.72, 0.55), 14, 1, 6.0, 4.0))
	dist_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dist_shell.size_flags_stretch_ratio = 1.25
	controls_hb.add_child(dist_shell)

	var dist_wrap := Control.new()
	dist_wrap.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
	dist_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dist_shell.add_child(dist_wrap)

	var dist_track := DistanceTrack.new()
	dist_track.count = dist_order.size()
	dist_track.active_idx = maxi(0, dist_order.find(g.distance))
	UiTheme.place_px(dist_track, 0, 0, 1, 1, 0, 0, 0, 0)
	dist_wrap.add_child(dist_track)

	var drow := HBoxContainer.new()
	drow.alignment = BoxContainer.ALIGNMENT_CENTER
	drow.add_theme_constant_override("separation", 0)
	UiTheme.place_px(drow, 0, 0, 1, 1, 0, 0, 0, 0)
	dist_wrap.add_child(drow)

	var distance_group := ButtonGroup.new()
	var d_norm_sb := _pill_style(Color.TRANSPARENT, Color.TRANSPARENT, 8, 0, 4.0, 0.0)
	d_norm_sb.content_margin_bottom = 12.0
	for d_idx in dist_order.size():
		var d: String = str(dist_order[d_idx])
		var db: Button = g._button(g.distance_name(d))
		db.custom_minimum_size = Vector2(0, 38 * UiTheme.UI)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
		db.add_theme_stylebox_override("normal", d_norm_sb)
		db.add_theme_stylebox_override("hover", d_norm_sb)
		db.add_theme_stylebox_override("pressed", d_norm_sb)
		db.add_theme_stylebox_override("hover_pressed", d_norm_sb)
		db.add_theme_stylebox_override("focus", focus_pill_sb)
		var is_cur: bool = (d == str(g.distance))
		db.add_theme_color_override("font_color", Color("36ecff") if is_cur else UiTheme.MUTED)
		db.add_theme_color_override("font_pressed_color", Color("36ecff"))
		db.add_theme_color_override("font_hover_color", UiTheme.INK)
		db.add_theme_color_override("font_focus_color", UiTheme.AMBER)
		db.toggle_mode = true
		db.button_group = distance_group
		db.button_pressed = is_cur
		if is_cur:
			g.btn_distance = db
		db.pressed.connect(select_distance.bind(d))
		# Support dragging across slider stops directly on mouse/touch drag
		db.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0) or ev is InputEventScreenDrag:
				var lx := drow.get_local_mouse_position().x
				var frac := clampf(lx / maxf(1.0, drow.size.x), 0.0, 0.999)
				var pick_idx := clampi(int(floor(frac * dist_order.size())), 0, dist_order.size() - 1)
				var pick_d := str(dist_order[pick_idx])
				if pick_d != g.distance:
					select_distance(pick_d)
		)
		drow.add_child(db)

	# 4. Clean Stage List
	g.select_scroll = ScrollContainer.new()
	g.select_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.select_scroll.follow_focus = true
	g.select_scroll.custom_minimum_size.x = w
	var index_sheet := PanelContainer.new()
	g.select_columns.add_child(index_sheet)
	index_sheet.add_child(g.select_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.select_scroll.add_child(list)
	var zone := -1
	var first_scroll_target: Control = null
	for i in g.levels.size():
		var L: Dictionary = g.levels[i]
		if str(L.get("script", "hira")) != g.select_tab:
			continue
		if int(L.get("zone", 0)) != zone:
			zone = int(L.get("zone", 0))
			var zwrap := VBoxContainer.new()
			zwrap.add_theme_constant_override("separation", 2)
			var zl := Label.new()
			zl.text = (I18n.t("ZONE_FORMAT", "第 %d 區") % zone) if zone > 0 else I18n.t("ZONE_FINAL", "最終關")
			zl.add_theme_font_override("font", Assets.FONT_HUD)
			zl.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
			zl.add_theme_color_override("font_color", UiTheme.SIGN_MINT)
			zl.custom_minimum_size = Vector2(w - 30.0, 32.0)
			zl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			zwrap.add_child(zl)
			var zline := ColorRect.new()
			zline.color = UiTheme.SIGN_LINE
			zline.custom_minimum_size = Vector2(w - 30.0, 2.0)
			zwrap.add_child(zline)
			list.add_child(zwrap)

		var id := str(L.get("id"))
		var E := LevelDB.effective(g.cfg, g.levels, i, g.distance, g._romaji_cache)
		var unlocked := can_choose_level(i, E)
		var rec: Dictionary = g.save.get_record(id, g.distance)
		var typ := str(L.get("type", "normal"))
		var cleared: bool = g.save.cleared_any(id)

		# Clean stage title without duplicate left kana or crowded stats
		var b: Button = g._button(str(L.get("name", id)))
		var rh := 88.0
		b.custom_minimum_size = Vector2(w - 34.0, rh)
		b.add_theme_font_size_override("font_size", int(21 * UiTheme.UI))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = b.text

		# Clean right-aligned telemetry (stars + time OR subtle question count / lock)
		var meta := Label.new()
		meta.add_theme_font_override("font", Assets.FONT_HUD)
		meta.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
		meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		meta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if bool(E.voice_locked):
			meta.text = I18n.t("STAGE_MISSING_VOICE", "缺語音")
			meta.add_theme_color_override("font_color", Color(0.9, 0.45, 0.45))
		elif not unlocked:
			meta.text = I18n.t("STAGE_LOCKED", "鎖定")
			meta.add_theme_color_override("font_color", Color("9aadb0"))
		elif float(rec.get("best_time", -1.0)) >= 0.0:
			meta.text = "%s   %.1fs" % [g._stars_text(int(rec.get("best_stars", 0))), float(rec.best_time)]
			meta.add_theme_color_override("font_color", UiTheme.SIGN_ACCENT)
		elif bool(rec.get("cleared", false)):
			meta.text = I18n.t("STAGE_CLEARED", "通過")
			meta.add_theme_color_override("font_color", UiTheme.SIGN_MINT)
		else:
			meta.text = "%d%s" % [int(E.target_correct), I18n.t("QUESTIONS_UNIT", "題")]
			meta.add_theme_color_override("font_color", UiTheme.MUTED)
		b.add_child(meta)
		var meta_w := meta.get_minimum_size().x
		_style_stage_row(b, typ, cleared, meta_w)
		UiTheme.place_px(meta, 1, 0, 1, 1, -28.0 - meta_w, 0, -28.0, 0)

		b.disabled = not unlocked
		b.pressed.connect(choose_level.bind(i))
		b.set_meta("level_index", i)
		list.add_child(b)
		g.level_buttons.append(b)
		if unlocked:
			first_scroll_target = b

	g.select_footer = BoxContainer.new()
	var footer: BoxContainer = g.select_footer
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 10)
	g.select_list.add_child(footer)
	var f_btn_w := (w - 20.0) / 3.0
	var tutorial_recommended: bool = g.lane_count == 3 and g.save.data.levels.is_empty() and not bool(g.save.get_setting("tutorial_seen", false))
	g.btn_tutorial = g._button("新手練習 · 3 題")
	_style_ghost_btn(g.btn_tutorial, Color("36ecff"), tutorial_recommended)
	g.btn_tutorial.custom_minimum_size = Vector2(f_btn_w, 56 * UiTheme.UI)
	g.btn_tutorial.disabled = g.lane_count != 3
	g.btn_tutorial.pressed.connect(g.start_tutorial)
	footer.add_child(g.btn_tutorial)
	g.btn_settings = g._button("")
	_style_ghost_btn(g.btn_settings)
	g.btn_settings.custom_minimum_size = Vector2(f_btn_w, 56 * UiTheme.UI)
	g.btn_settings.pressed.connect(g.show_settings)
	footer.add_child(g.btn_settings)
	g.btn_to_title = g._button(I18n.t("BTN_TO_TITLE", "回主畫面"))
	_style_ghost_btn(g.btn_to_title)
	g.btn_to_title.custom_minimum_size = Vector2(f_btn_w, 56 * UiTheme.UI)
	g.btn_to_title.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
	g.btn_to_title.pressed.connect(func():
		g.fade_transition(func(): g.show_title(), 0.2, 0.2)
	)
	footer.add_child(g.btn_to_title)
	g._refresh_mode_buttons()
	layout_scroll()
	g.select_box.visible = true
	g._flush_toasts()
	if tutorial_recommended:
		g.btn_tutorial.grab_focus()
	elif first_scroll_target != null:
		first_scroll_target.grab_focus()
		g.select_scroll.ensure_control_visible.call_deferred(first_scroll_target)
	else:
		(g.btn_tab_kata if g.select_tab == "kata" else g.btn_tab_hira).grab_focus()


func select_kana_tab(tab: String) -> void:
	if tab == "kata" and g.btn_tab_kata.disabled:
		return
	if g.select_tab != tab:
		g.sfx("tab", 1.0, -2.0)
	g.select_tab = tab
	show()
	(g.btn_tab_kata if tab == "kata" else g.btn_tab_hira).grab_focus()


func select_distance(d: String) -> void:
	if g.distance != d:
		g.set_distance(d)
		show()
		g.btn_distance.grab_focus()


func choose_level(i: int) -> void:
	if g.is_transitioning or not can_choose_level(i):
		return
	g.leave_drill()
	g.is_endless = false
	g.is_daily = false
	g.is_drill = false
	g._end_tutorial()
	g.fade_transition(func():
		g.select_box.visible = false
		g.set_level(i)
		g.reset_run()
	, 0.18, 0.18)


func go_next_level() -> void:
	if can_go_next():
		choose_level(g.level_index + 1)


func can_go_next() -> bool:
	if g.is_daily or g.is_drill or g.is_endless:
		return false
	return can_choose_level(g.level_index + 1)


func can_choose_level(i: int, effective := {}) -> bool:
	if not g.save.is_unlocked(g.levels, i):
		return false
	if effective.is_empty():
		effective = LevelDB.effective(g.cfg, g.levels, i, g.distance, g._romaji_cache)
	return not bool(effective.voice_locked)
