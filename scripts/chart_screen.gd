extends RefCounted
## Kana chart + custom drill screen (五十音圖表與自訂特訓).
## Owns its widgets through the game node so game.gd keeps the node references
## used by the rest of the game and the tests.

const Assets = preload("res://scripts/asset_manifest.gd")
const ChartData = preload("res://scripts/chart_data.gd")
const LevelDB = preload("res://scripts/level_db.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

var g

func _init(game) -> void:
	g = game

func build() -> void:
	var cp: Array = g._panel_center()
	g.chart_box = cp[0]
	var chart_root: VBoxContainer = cp[1]
	chart_root.add_theme_constant_override("separation", 10)

	var title := Label.new()
	title.text = I18n.t("CHART_TITLE", "五十音圖表與自訂特訓")
	title.add_theme_font_override("font", Assets.FONT_HUD)
	title.add_theme_font_size_override("font_size", int(36 * UiTheme.UI))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(title)
	chart_root.add_child(title)

	var subtitle := Label.new()
	subtitle.text = I18n.t("CHART_SUBTITLE", "點擊假名聆聽原生發音 · 自由組合弱點行段疾走特訓")
	subtitle.add_theme_font_override("font", Assets.FONT_HUD)
	subtitle.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
	subtitle.add_theme_color_override("font_color", UiTheme.AMBER)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(subtitle)
	chart_root.add_child(subtitle)

	g.chart_tabs_hbox = HBoxContainer.new()
	g.chart_tabs_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	g.chart_tabs_hbox.add_theme_constant_override("separation", 8)
	chart_root.add_child(g.chart_tabs_hbox)

	var tab_defs := [
		["hira", I18n.t("CHART_TAB_HIRA", "平假名")],
		["kata", I18n.t("CHART_TAB_KATA", "片假名")],
		["dakuon", I18n.t("CHART_TAB_DAKUON", "濁音/半濁音")],
		["youon", I18n.t("CHART_TAB_YOUON", "拗音")],
		["drill", I18n.t("CHART_TAB_DRILL", "★自訂特訓")]
	]
	g.chart_tab_buttons.clear()
	for td in tab_defs:
		var tb: Button = g._button(td[1])
		tb.custom_minimum_size = Vector2(90, 44) * UiTheme.UI
		tb.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
		g._style_button(tb, "tab_active" if g.chart_tab == td[0] else "tab_inactive")
		tb.pressed.connect(func():
			g.chart_tab = td[0]
			refresh()
		)
		g.chart_tabs_hbox.add_child(tb)
		g.chart_tab_buttons[td[0]] = tb

	g.chart_scroll = ScrollContainer.new()
	g.chart_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.chart_scroll.follow_focus = true
	chart_root.add_child(g.chart_scroll)

	g.chart_content = VBoxContainer.new()
	g.chart_content.add_theme_constant_override("separation", 10)
	g.chart_scroll.add_child(g.chart_content)

	g.btn_chart_back = g._button(I18n.t("BTN_SETTINGS_BACK", "返回"))
	g._style_button(g.btn_chart_back, "btn_secondary")
	g.btn_chart_back.custom_minimum_size = Vector2(440, 52) * UiTheme.UI
	g.btn_chart_back.add_theme_font_size_override("font_size", int(22 * UiTheme.UI))
	g.btn_chart_back.pressed.connect(hide)
	chart_root.add_child(g.btn_chart_back)

	g.get_viewport().size_changed.connect(layout)
	g.chart_box.visible = false

func layout() -> void:
	if not is_instance_valid(g.chart_scroll):
		return
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var insets: Dictionary = g.get_safe_insets()
	var w: float = minf(540.0 * UiTheme.UI, view.x - 60.0 * UiTheme.UI - float(insets.left) - float(insets.right))
	g.chart_scroll.custom_minimum_size.x = w
	g.chart_scroll.custom_minimum_size.y = clampf(view.y - 250.0 * UiTheme.UI - float(insets.top) - float(insets.bottom), 120.0, 520.0 * UiTheme.UI)
	if is_instance_valid(g.btn_chart_back):
		g.btn_chart_back.custom_minimum_size.x = minf(440.0 * UiTheme.UI, w)

func show(tab := "") -> void:
	if g.is_drill:
		g.leave_drill()
		g.state = g.State.SELECT
		g.results_box.hide()
		g.review_box.hide()
		g._release_inputs()
		g.music.stop()
		g.voice.stop()
	if tab != "":
		g.chart_tab = tab
	g.select_box.visible = false
	g.settings_box.visible = false
	g.pause_box.visible = false
	if g.shop_box != null: g.shop_box.visible = false
	if g.achievements_box != null: g.achievements_box.visible = false
	if g.endless_box != null: g.endless_box.visible = false
	if g.title_box != null: g.title_box.visible = false
	if g.chart_box != null:
		g.chart_box.visible = true
	refresh()
	layout()
	g._update_pad_bar()
	g._update_title_prompts()
	if g.chart_tab_buttons.has(g.chart_tab) and is_instance_valid(g.chart_tab_buttons[g.chart_tab]):
		g.chart_tab_buttons[g.chart_tab].grab_focus()

func hide() -> void:
	if g.chart_box != null:
		g.chart_box.visible = false
	if g.state == g.State.TITLE:
		g.show_title()
		if is_instance_valid(g.btn_title_chart):
			g.btn_title_chart.grab_focus()
	else:
		g.show_select()
		if is_instance_valid(g.btn_chart):
			g.btn_chart.grab_focus()

func refresh() -> void:
	if not is_instance_valid(g.chart_content):
		return
	for c in g.chart_content.get_children():
		g.chart_content.remove_child(c)
		c.queue_free()

	# Update tab buttons
	for t_id in g.chart_tab_buttons:
		var btn: Button = g.chart_tab_buttons[t_id]
		if is_instance_valid(btn):
			var active: bool = (g.chart_tab == t_id)
			g._style_button(btn, "tab_active" if active else "tab_inactive")
			btn.button_pressed = active

	if g.chart_tab in ["hira", "kata", "dakuon", "youon"]:
		render_table(g.chart_tab)
	elif g.chart_tab == "drill":
		render_drill_panel()

func render_table(tab: String) -> void:
	var rows_data: Array = ChartData.rows_for_tab(tab)

	# Column headers
	var legend_lbl := Label.new()
	legend_lbl.text = I18n.t("CHART_LEGEND", "● 精通反射 (<0.9s)   ● 學習中   ● 易錯/偏慢")
	legend_lbl.add_theme_font_override("font", Assets.FONT_HUD)
	legend_lbl.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
	legend_lbl.add_theme_color_override("font_color", Color(0.7, 0.85, 0.95))
	legend_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.chart_content.add_child(legend_lbl)

	var head_hbox := HBoxContainer.new()
	head_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	head_hbox.add_theme_constant_override("separation", 6)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(65 * UiTheme.UI, 24 * UiTheme.UI)
	head_hbox.add_child(spacer)

	var cols: Array = ["a", "i", "u", "e", "o"] if tab != "youon" else ["a", "u", "o"]
	for c_name in cols:
		var c_lbl := Label.new()
		c_lbl.text = c_name
		c_lbl.add_theme_font_override("font", Assets.FONT_HUD)
		c_lbl.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
		c_lbl.add_theme_color_override("font_color", UiTheme.AMBER)
		c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c_lbl.custom_minimum_size = Vector2((58.0 if tab != "youon" else 85.0) * UiTheme.UI, 24 * UiTheme.UI)
		head_hbox.add_child(c_lbl)
	g.chart_content.add_child(head_hbox)

	for row_entry in rows_data:
		var r_name: String = row_entry[0]
		var kana_list: Array = row_entry[1]

		var row_hbox := HBoxContainer.new()
		row_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		row_hbox.add_theme_constant_override("separation", 6)

		var r_lbl := Label.new()
		r_lbl.text = r_name
		r_lbl.add_theme_font_override("font", Assets.FONT_HUD)
		r_lbl.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
		r_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r_lbl.custom_minimum_size = Vector2(65 * UiTheme.UI, 50 * UiTheme.UI)
		row_hbox.add_child(r_lbl)

		var cell_w: float = (58.0 if tab != "youon" else 85.0) * UiTheme.UI
		for cell in kana_list:
			var k: String = cell[0]
			var r: String = cell[1]
			if k == "":
				var empty_box := Control.new()
				empty_box.custom_minimum_size = Vector2(cell_w, 50 * UiTheme.UI)
				row_hbox.add_child(empty_box)
			else:
				var cell_btn: Button = g._button("%s\n%s" % [k, r])
				cell_btn.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
				cell_btn.custom_minimum_size = Vector2(cell_w, 50 * UiTheme.UI)
				g._style_button(cell_btn, "btn_secondary")
				var tier: String = g.save.get_kana_tier(k)
				var tier_col: Color = Color(0.9, 0.95, 1.0)
				match tier:
					"mastered": tier_col = Color(0.25, 0.98, 0.45)
					"learning": tier_col = Color(1.0, 0.88, 0.30)
					"weak": tier_col = Color(1.0, 0.38, 0.38)
				var mark := ""
				if tier == "mastered":
					mark = "■ "
				elif tier == "learning":
					mark = "□ "
				elif tier == "weak":
					mark = "× "
				cell_btn.text = "%s%s\n%s" % [mark, k, r]
				cell_btn.add_theme_color_override("font_color", tier_col)
				cell_btn.add_theme_color_override("font_hover_color", tier_col.lightened(0.2))
				cell_btn.pressed.connect(g.play_kana_voice.bind(r))
				row_hbox.add_child(cell_btn)

		g.chart_content.add_child(row_hbox)

func init_drill_defaults() -> void:
	if g.drill_selected_rows.is_empty():
		g.drill_selected_rows["あ行"] = true
		g.drill_selected_rows["か行"] = true
		g.drill_selected_rows["さ行"] = true

func render_drill_panel() -> void:
	init_drill_defaults()

	# Quick select row
	var q_row := HBoxContainer.new()
	q_row.alignment = BoxContainer.ALIGNMENT_CENTER
	q_row.add_theme_constant_override("separation", 6)
	g.chart_content.add_child(q_row)

	var q_configs := [
		["all", I18n.t("DRILL_QUICK_ALL", "全選")],
		["clear", I18n.t("DRILL_QUICK_CLEAR", "清空")],
		["hira", I18n.t("DRILL_QUICK_HIRA", "只選平假")],
		["kata", I18n.t("DRILL_QUICK_KATA", "只選片假")],
		["confuse", I18n.t("DRILL_QUICK_CONFUSABLE", "易混淆組")],
		["weak", I18n.t("DRILL_QUICK_WEAK", "★ 弱點急行軍")]
	]
	for qc in q_configs:
		var q_btn: Button = g._button(qc[1])
		q_btn.custom_minimum_size = Vector2(88, 40) * UiTheme.UI
		q_btn.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
		g._style_button(q_btn, "btn_secondary")
		q_btn.pressed.connect(quick_select.bind(qc[0]))
		q_row.add_child(q_btn)

	# Stats & Settings Box
	var settings_card := VBoxContainer.new()
	settings_card.add_theme_constant_override("separation", 8)
	g.chart_content.add_child(settings_card)

	g.lbl_drill_count = Label.new()
	g.lbl_drill_count.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_drill_count.add_theme_font_size_override("font_size", int(20 * UiTheme.UI))
	g.lbl_drill_count.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	g.lbl_drill_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	update_drill_counter()
	settings_card.add_child(g.lbl_drill_count)

	# Count & Mode Select Row
	var opts_row := HBoxContainer.new()
	opts_row.alignment = BoxContainer.ALIGNMENT_CENTER
	opts_row.add_theme_constant_override("separation", 8)
	settings_card.add_child(opts_row)

	var count_opts := [
		["short", I18n.t("DRILL_COUNT_SHORT", "短程(15)")],
		["mid", I18n.t("DRILL_COUNT_MID", "中程(25)")],
		["long", I18n.t("DRILL_COUNT_LONG", "長程(40)")],
		["endless", I18n.t("DRILL_COUNT_ENDLESS", "無盡")]
	]
	for co in count_opts:
		var c_btn: Button = g._button(co[1])
		c_btn.custom_minimum_size = Vector2(82, 42) * UiTheme.UI
		c_btn.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
		g._style_button(c_btn, "tab_active" if g.drill_count_mode == co[0] else "btn_secondary")
		c_btn.pressed.connect(func():
			g.drill_count_mode = co[0]
			refresh()
		)
		opts_row.add_child(c_btn)

	var mode_opts := [
		["race", I18n.t("DRILL_MODE_RACE", "賽車")],
		["step", I18n.t("DRILL_MODE_STEP", "點放")]
	]
	for mo in mode_opts:
		var m_btn: Button = g._button(mo[1])
		m_btn.custom_minimum_size = Vector2(76, 42) * UiTheme.UI
		m_btn.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
		g._style_button(m_btn, "tab_active" if g.drill_speed_mode == mo[0] else "btn_secondary")
		m_btn.pressed.connect(func():
			g.drill_speed_mode = mo[0]
			refresh()
		)
		opts_row.add_child(m_btn)

	# Start Button
	g.btn_drill_start = g._button(I18n.t("DRILL_BTN_START", "★ 開始自訂特訓！"))
	g._style_button(g.btn_drill_start, "btn_primary")
	g.btn_drill_start.custom_minimum_size = Vector2(400, 54) * UiTheme.UI
	g.btn_drill_start.add_theme_font_size_override("font_size", int(22 * UiTheme.UI))
	g.btn_drill_start.pressed.connect(start_drill)
	settings_card.add_child(g.btn_drill_start)

	g.lbl_drill_warn = Label.new()
	g.lbl_drill_warn.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_drill_warn.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	g.lbl_drill_warn.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	g.lbl_drill_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.lbl_drill_warn.visible = false
	settings_card.add_child(g.lbl_drill_warn)

	# Checkable Rows Section
	var R: Dictionary = g.cfg.get("kana_rows", {})

	# Hiragana Section
	var hira_head := Label.new()
	hira_head.text = "【平假名行段】"
	hira_head.add_theme_font_override("font", Assets.FONT_HUD)
	hira_head.add_theme_font_size_override("font_size", int(17 * UiTheme.UI))
	hira_head.add_theme_color_override("font_color", UiTheme.AMBER)
	g.chart_content.add_child(hira_head)

	for r_entry in ChartData.CHART_HIRA_SEION + ChartData.CHART_DAKUON.slice(0, 5) + ChartData.CHART_YOUON.slice(0, 11):
		var r_name: String = r_entry[0]
		if not R.has(r_name): continue
		add_drill_row_button(r_name, R[r_name])

	# Katakana Section
	var kata_head := Label.new()
	kata_head.text = "【片假名行段】"
	kata_head.add_theme_font_override("font", Assets.FONT_HUD)
	kata_head.add_theme_font_size_override("font_size", int(17 * UiTheme.UI))
	kata_head.add_theme_color_override("font_color", UiTheme.AMBER)
	g.chart_content.add_child(kata_head)

	for r_entry in ChartData.CHART_KATA_SEION + ChartData.CHART_DAKUON.slice(5) + ChartData.CHART_YOUON.slice(11):
		var r_name: String = r_entry[0]
		if not R.has(r_name): continue
		add_drill_row_button(r_name, R[r_name])

func add_drill_row_button(r_name: String, pairs: Array) -> void:
	var sample := ""
	for i in mini(5, pairs.size()):
		sample += pairs[i][0] + " "
	var is_chk: bool = g.drill_selected_rows.get(r_name, false)
	var row_btn: Button = g._button("%s  %s: %s" % ["[✓]" if is_chk else "[  ]", r_name, sample.strip_edges()])
	row_btn.custom_minimum_size = Vector2(400, 44) * UiTheme.UI
	row_btn.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
	row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	g._style_button(row_btn, "tab_active" if is_chk else "btn_secondary")
	row_btn.pressed.connect(func():
		g.drill_selected_rows[r_name] = not g.drill_selected_rows.get(r_name, false)
		var now_chk: bool = g.drill_selected_rows[r_name]
		row_btn.text = "%s  %s: %s" % ["[✓]" if now_chk else "[  ]", r_name, sample.strip_edges()]
		g._style_button(row_btn, "tab_active" if now_chk else "btn_secondary")
		update_drill_counter()
		if g.lbl_drill_warn != null: g.lbl_drill_warn.visible = false
	)
	g.chart_content.add_child(row_btn)

func calc_pool_size() -> int:
	var count := 0
	var R: Dictionary = g.cfg.get("kana_rows", {})
	var seen := {}
	for r_name in g.drill_selected_rows:
		if g.drill_selected_rows.get(r_name, false):
			for pair in R.get(r_name, []):
				if not seen.has(pair[0]) and LevelDB.has_voice(pair[1]):
					seen[pair[0]] = true
					count += 1
	return count

func update_drill_counter() -> void:
	if g.lbl_drill_count == null or not is_instance_valid(g.lbl_drill_count):
		return
	var c := calc_pool_size()
	g.lbl_drill_count.text = I18n.t("DRILL_SELECTED_COUNT", "已選取 %d 個假名") % c

func quick_select(mode: String) -> void:
	var R: Dictionary = g.cfg.get("kana_rows", {})
	match mode:
		"all":
			for r in R: g.drill_selected_rows[r] = true
		"clear":
			for r in R: g.drill_selected_rows[r] = false
		"hira":
			for r in R:
				var first_k: String = R[r][0][0]
				g.drill_selected_rows[r] = ChartData.is_hiragana(first_k)
		"kata":
			for r in R:
				var first_k: String = R[r][0][0]
				g.drill_selected_rows[r] = ChartData.is_katakana(first_k)
		"confuse":
			for r in R: g.drill_selected_rows[r] = false
			for r in ["あ行", "か行", "さ行", "な行", "は行", "わ行", "サ行", "ア行", "タ行"]:
				if R.has(r): g.drill_selected_rows[r] = true
		"weak":
			var weak_kana: Array = g.save.get_weakest_kana(5)
			if weak_kana.is_empty():
				for r in R: g.drill_selected_rows[r] = false
				for r in ["あ行", "か行", "さ行"]:
					if R.has(r): g.drill_selected_rows[r] = true
				g._notice(I18n.t("NOTICE_NO_WEAK_DATA", "尚無弱點紀錄，推薦基礎練習組！"))
			else:
				for r in R: g.drill_selected_rows[r] = false
				for r in R:
					for pair in R[r]:
						if weak_kana.has(pair[0]):
							g.drill_selected_rows[r] = true
							break
				g._notice(I18n.t("NOTICE_WEAK_SELECTED", "★ 已鎖定個人弱點行：%s") % "、".join(weak_kana))
	refresh()

func start_drill(focus_kana: Array = []) -> void:
	if g.is_transitioning:
		return
	g._end_tutorial()
	var pool: Array = focus_kana.duplicate()
	if focus_kana.is_empty():
		var selected: Array = g.drill_selected_rows.keys().filter(func(r): return g.drill_selected_rows[r])
		pool = LevelDB.pool_for_rows(g.cfg, selected)
	if pool.size() < 3 and focus_kana.is_empty():
		if g.lbl_drill_warn != null and is_instance_valid(g.lbl_drill_warn):
			g.lbl_drill_warn.text = I18n.t("DRILL_NEED_3_KANA", "請至少選取 3 個假名以進行特訓！")
			g.lbl_drill_warn.visible = true
		g.sfx("back")
		return
	if g.chart_box != null:
		g.chart_box.visible = false
	g.select_box.visible = false
	g.is_daily = false
	g.is_drill = true
	g.is_endless = focus_kana.is_empty() and g.drill_count_mode == "endless"
	if g.speed_before_drill.is_empty():
		g.speed_before_drill = g.speed_mode
	g.set_speed_mode(g.drill_speed_mode, false)

	var rm: Dictionary = g._romaji_cache
	var tgt_count: int = 5 if not focus_kana.is_empty() else (999999 if g.is_endless else (15 if g.drill_count_mode == "short" else (25 if g.drill_count_mode == "mid" else 40)))
	var lim: Dictionary = LevelDB.limits_for(g.cfg, {"type": "normal"}, 15 if g.is_endless else tgt_count)
	g.lvl = {
		"id": "drill",
		"name": I18n.t("LEVEL_CUSTOM_DRILL", "自訂假名特訓"),
		"type": "endless" if g.is_endless else "normal",
		"script": "custom",
		"target_correct": tgt_count,
		"time_limit_s": 999999.0 if g.is_endless else float(lim.time_limit_s),
		"star2_s": float(lim.star2_s),
		"star3_s": float(lim.star3_s),
		"wrong_penalty_s": 1.5,
		"miss_penalty_s": 1.0,
		"voice_locked": false,
		"focus_review": not focus_kana.is_empty(),
		"kana": pool,
		"romaji": pool.map(func(k): return rm.get(k, "")),
		"review_kana": []
	}
	g.level_id = "drill"
	g.hint_first_n = 2
	g.hint_ratio = 0.25
	var HP: Dictionary = g.cfg.get("hp", {})
	g.base_max_hp = maxi(1, int(HP.get("max_hp", 100)))
	g.wrong_damage = 30 if focus_kana.is_empty() else 10
	g.miss_damage = 10 if focus_kana.is_empty() else 0
	g.correct_heal = int(HP.get("correct_heal", 5))
	g.damage_reduction = 0.0
	g.shield_thresholds = []
	g.boss_shield_up = false
	g._apply_bgm()
	g.fade_transition(func():
		g.reset_run()
	, 0.2, 0.2)
