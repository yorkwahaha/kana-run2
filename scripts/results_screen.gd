extends RefCounted
## Results dashboard + wrong-answer review practice (結算畫面與錯題練習).

const Assets = preload("res://scripts/asset_manifest.gd")
const Art = preload("res://scripts/art_manifest.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

var g
var btn_review_compare: Button
var btn_focus_drill: Button
var panel_style: StyleBoxFlat
var rank_style: StyleBoxFlat
var weak_style: StyleBoxFlat
var knowledge_style: StyleBoxFlat
var lbl_weak_title: Label
var stat_rows: Array = []
var stat_titles: Array[Label] = []
var stat_bars: Array[ColorRect] = []
var reveal_tween: Tween = null
var revealing := false
var reveal_data: Dictionary = {}
var _last_tick_msec := 0

func _init(game) -> void:
	g = game

func build() -> void:
	var r: Array = g._panel_center()
	g.results_box = r[0]
	var outer_panel := g.results_box.get_child(0) as PanelContainer
	panel_style = UiTheme.sign_style(Color(UiTheme.SIGN_INK, 0.97), UiTheme.SIGN_ACCENT, 30.0, 24.0)
	if outer_panel != null:
		outer_panel.add_theme_stylebox_override("panel", panel_style)

	var res_root: VBoxContainer = r[1]
	res_root.add_theme_constant_override("separation", 8)

	# Split container: HBox in landscape (side-by-side decks), VBox in portrait (stacked)
	g.res_split_box = BoxContainer.new()
	g.res_split_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.res_split_box.add_theme_constant_override("separation", 24)
	res_root.add_child(g.res_split_box)

	# Left Hero Deck: Stage label, Heading, Frameless Giant Grade Stamp, Stars, Record tag
	g.res_left_deck = VBoxContainer.new()
	g.res_left_deck.alignment = BoxContainer.ALIGNMENT_CENTER
	g.res_left_deck.add_theme_constant_override("separation", 8)
	g.res_split_box.add_child(g.res_left_deck)

	g.res_chip_stage = Label.new()
	g.res_chip_stage.add_theme_font_override("font", Assets.FONT_HUD)
	g.res_chip_stage.add_theme_font_size_override("font_size", 16)
	g.res_chip_stage.add_theme_color_override("font_color", UiTheme.SIGN_MINT)
	g.res_chip_stage.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	g.res_chip_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.res_left_deck.add_child(g.res_chip_stage)

	g.lbl_result_heading = Label.new()
	g.lbl_result_heading.text = ""
	g.lbl_result_heading.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_result_heading.add_theme_font_size_override("font_size", 44)
	g.lbl_result_heading.add_theme_color_override("font_color", UiTheme.SIGN_PAPER)
	g.lbl_result_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.lbl_result_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.lbl_result_heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	UiTheme.ink(g.lbl_result_heading)
	g.res_left_deck.add_child(g.lbl_result_heading)

	g.rank_box = PanelContainer.new()
	rank_style = StyleBoxFlat.new()
	rank_style.bg_color = Color.TRANSPARENT
	rank_style.border_width_bottom = 3
	rank_style.border_color = Color(0.18, 0.88, 1.0)
	rank_style.content_margin_left = 14.0
	rank_style.content_margin_right = 14.0
	rank_style.content_margin_top = 2.0
	rank_style.content_margin_bottom = 4.0
	g.rank_box.add_theme_stylebox_override("panel", rank_style)
	g.rank_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.rank_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	g.lbl_rank = Label.new()
	g.lbl_rank.text = "S"
	g.lbl_rank.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_rank.add_theme_font_size_override("font_size", 68)
	g.lbl_rank.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.12, 0.95))
	g.lbl_rank.add_theme_constant_override("outline_size", 8)
	g.lbl_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.lbl_rank.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.rank_box.add_child(g.lbl_rank)

	g.res_left_deck.add_child(g.rank_box)

	g.res_stars = HBoxContainer.new()
	g.res_stars.alignment = BoxContainer.ALIGNMENT_CENTER
	g.res_stars.add_theme_constant_override("separation", 10)
	g.res_left_deck.add_child(g.res_stars)
	for i in 3:
		var star: Label = g._result_label("☆", 36)
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		star.add_theme_color_override("font_color", UiTheme.AMBER)
		g.res_stars.add_child(star)

	g.res_badge = Panel.new()
	g.res_badge.add_theme_stylebox_override("panel", UiTheme.surface(Color(0.24, 0.16, 0.05, 0.85), UiTheme.AMBER, 4.0, 14))
	g.res_badge.custom_minimum_size = Vector2(130, 40)
	g.res_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.res_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var nl := Label.new(); nl.text = "新紀錄"
	nl.add_theme_font_override("font", Assets.FONT_HUD); nl.add_theme_font_size_override("font_size", 18)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nl.add_theme_color_override("font_color", UiTheme.AMBER)
	g.res_badge.add_child(nl); UiTheme.place_px(nl, 0, 0, 1, 0.95, 0, 0, 0, 0)
	g.res_left_deck.add_child(g.res_badge)

	# Right Telemetry Deck: 4 Frameless Metric Rows, Weak Kana, Knowledge Note, Actions
	g.res_right_deck = VBoxContainer.new()
	g.res_right_deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.res_right_deck.add_theme_constant_override("separation", 10)
	g.res_split_box.add_child(g.res_right_deck)

	g.res_cards_grid = GridContainer.new()
	g.res_cards_grid.columns = 1
	g.res_cards_grid.add_theme_constant_override("h_separation", 0)
	g.res_cards_grid.add_theme_constant_override("v_separation", 2)
	g.res_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.res_right_deck.add_child(g.res_cards_grid)

	var c_time: Array = UiTheme.make_result_stat(I18n.t("RES_ROW_TIME", "用時"), UiTheme.SIGN_PAPER, true)
	g.res_card_time = c_time[0]; g.lbl_card_time_val = c_time[1]; g.lbl_card_time_sub = c_time[2]
	g.res_cards_grid.add_child(g.res_card_time)

	var c_acc: Array = UiTheme.make_result_stat(I18n.t("RES_ROW_ACC", "正解"), UiTheme.SIGN_MINT, true)
	g.res_card_acc = c_acc[0]; g.lbl_card_acc_val = c_acc[1]; g.lbl_card_acc_sub = c_acc[2]
	g.res_cards_grid.add_child(g.res_card_acc)

	var c_combo: Array = UiTheme.make_result_stat(I18n.t("RES_ROW_COMBO", "連擊"), UiTheme.AMBER, true)
	g.res_card_combo = c_combo[0]; g.lbl_card_combo_val = c_combo[1]; g.lbl_card_combo_sub = c_combo[2]
	g.res_cards_grid.add_child(g.res_card_combo)

	var c_pts: Array = UiTheme.make_result_stat(I18n.t("RES_ROW_PTS", "點數"), Color(1.0, 0.84, 0.28), false)
	g.res_card_pts = c_pts[0]; g.lbl_card_pts_val = c_pts[1]; g.lbl_card_pts_sub = c_pts[2]
	g.res_cards_grid.add_child(g.res_card_pts)

	stat_rows = [c_time, c_acc, c_combo, c_pts]
	stat_titles = [c_time[3], c_acc[3], c_combo[3], c_pts[3]]
	stat_bars = [c_time[4], c_acc[4], c_combo[4], c_pts[4]]

	g.res_weak_box = PanelContainer.new()
	weak_style = StyleBoxFlat.new()
	weak_style.bg_color = Color(0.20, 0.05, 0.08, 0.26)
	weak_style.border_color = Color(1.0, 0.42, 0.38, 0.85)
	weak_style.border_width_left = 3
	weak_style.set_corner_radius_all(6)
	weak_style.content_margin_left = 12.0; weak_style.content_margin_right = 10.0
	weak_style.content_margin_top = 6.0; weak_style.content_margin_bottom = 6.0
	g.res_weak_box.add_theme_stylebox_override("panel", weak_style)
	g.res_weak_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.res_right_deck.add_child(g.res_weak_box)

	var weak_vb := HBoxContainer.new()
	weak_vb.alignment = BoxContainer.ALIGNMENT_BEGIN
	weak_vb.add_theme_constant_override("separation", 10)
	g.res_weak_box.add_child(weak_vb)

	lbl_weak_title = Label.new()
	lbl_weak_title.text = I18n.t("RES_WEAK_SHORT", "待強化")
	lbl_weak_title.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_weak_title.add_theme_font_size_override("font_size", 14)
	lbl_weak_title.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48))
	lbl_weak_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weak_vb.add_child(lbl_weak_title)

	g.res_weak_tiles = HFlowContainer.new()
	g.res_weak_tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.res_weak_tiles.add_theme_constant_override("h_separation", 8)
	g.res_weak_tiles.add_theme_constant_override("v_separation", 6)
	weak_vb.add_child(g.res_weak_tiles)

	g.res_knowledge_box = PanelContainer.new()
	knowledge_style = StyleBoxFlat.new()
	knowledge_style.bg_color = Color(0.06, 0.11, 0.22, 0.22)
	knowledge_style.border_color = Color(0.26, 0.82, 1.0, 0.48)
	knowledge_style.border_width_left = 2
	knowledge_style.set_corner_radius_all(4)
	knowledge_style.content_margin_left = 12.0; knowledge_style.content_margin_right = 10.0
	knowledge_style.content_margin_top = 6.0; knowledge_style.content_margin_bottom = 6.0
	g.res_knowledge_box.add_theme_stylebox_override("panel", knowledge_style)
	g.res_knowledge_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.res_right_deck.add_child(g.res_knowledge_box)

	g.lbl_res_knowledge = Label.new()
	g.lbl_res_knowledge.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_res_knowledge.add_theme_font_size_override("font_size", 13)
	g.lbl_res_knowledge.add_theme_color_override("font_color", Color(0.76, 0.88, 0.98, 0.88))
	g.lbl_res_knowledge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.res_knowledge_box.add_child(g.lbl_res_knowledge)

	g.result_actions = GridContainer.new()
	g.result_actions.columns = 4
	g.result_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.result_actions.add_theme_constant_override("h_separation", 10)
	g.result_actions.add_theme_constant_override("v_separation", 8)
	g.res_right_deck.add_child(g.result_actions)

	g.btn_next = g._button(I18n.t("BTN_NEXT", "下一關"))
	g.btn_review = g._button(I18n.t("BTN_REVIEW", "錯題練習"))
	g.btn_retry = g._button(I18n.t("BTN_RETRY", "重玩"))
	g.btn_select = g._button(I18n.t("BTN_SELECT", "回選關"))
	g.btn_save_retry = g._button(I18n.t("BTN_SAVE_RETRY", "重試存檔"))
	g.btn_kata_next = g._button(I18n.t("BTN_START_KATA", "開始片假名"))
	g._style_button(g.btn_save_retry, "btn_small")
	UiTheme.style_sign_button(g.btn_kata_next, true)
	g.btn_save_retry.visible = false
	g.btn_kata_next.visible = false
	UiTheme.style_sign_button(g.btn_next, true)
	UiTheme.style_sign_button(g.btn_review)
	UiTheme.style_sign_button(g.btn_retry)
	UiTheme.style_sign_button(g.btn_select)
	for button in [g.btn_next, g.btn_review, g.btn_retry, g.btn_select, g.btn_save_retry, g.btn_kata_next]:
		g.result_actions.add_child(button)

	# Connections
	g.btn_retry.pressed.connect(func(): g.fade_transition(g.reset_run, 0.18, 0.18))
	g.btn_next.pressed.connect(g.go_next_level)
	g.btn_review.pressed.connect(open_review)
	g.btn_select.pressed.connect(func():
		g.fade_transition(g.leave_run, 0.2, 0.2)
	)
	g.btn_save_retry.pressed.connect(g._retry_save)
	g.btn_kata_next.pressed.connect(g._start_katakana)
	g.results_box.visible = false
	build_review()
	layout_cards()
	g.get_viewport().size_changed.connect(layout_cards)

func build_review() -> void:
	var panel: Array = g._panel_center()
	g.review_box = panel[0]
	var content: VBoxContainer = panel[1]
	g.lbl_review_heading = g._result_label(I18n.t("BTN_REVIEW", "錯題練習"), 68)
	content.add_child(g.lbl_review_heading)
	g.lbl_review_progress = g._result_label("", 46)
	content.add_child(g.lbl_review_progress)
	g.btn_review_replay = g._button(I18n.t("REVIEW_REPLAY", "重播語音"))
	g._style_button(g.btn_review_replay, "btn_small")
	g.btn_review_replay.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.btn_review_replay.pressed.connect(replay_review)
	var listening := HBoxContainer.new()
	listening.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(listening)
	listening.add_child(g.btn_review_replay)
	btn_review_compare = g._button("")
	g._style_button(btn_review_compare, "btn_small")
	listening.add_child(btn_review_compare)
	btn_review_compare.pressed.connect(func():
		var target: String = g.review_items.keys()[g.review_index]
		g._play_kana(str(g.review_items[target].get("confused_with", "")))
	)
	var choices := HBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.add_theme_constant_override("separation", 16)
	content.add_child(choices)
	for i in g.lane_count:
		var button: Button = g._button("")
		g._style_button(button, "btn_small")
		button.add_theme_font_override("font", Art.FONT_KANA)
		button.add_theme_font_size_override("font_size", 78)
		button.pressed.connect(answer_review.bind(button))
		choices.add_child(button)
		g.review_choices.append(button)
	g.lbl_review_feedback = g._result_label("", 46)
	content.add_child(g.lbl_review_feedback)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	content.add_child(actions)
	g.btn_review_back = g._button(I18n.t("REVIEW_BACK", "返回結算"))
	g.btn_review_next = g._button(I18n.t("REVIEW_NEXT", "下一字"))
	for button in [g.btn_review_back, g.btn_review_next]:
		g._style_button(button, "btn_small")
		actions.add_child(button)
	g.btn_review_back.pressed.connect(close_review)
	g.btn_review_next.pressed.connect(advance_review)
	btn_focus_drill = g._button(I18n.t("REVIEW_FOCUS_DRILL"))
	g._style_button(btn_focus_drill, "btn_secondary")
	btn_focus_drill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(btn_focus_drill)
	btn_focus_drill.pressed.connect(func(): g.chart.start_drill(g.review_items.keys()))
	g.review_box.visible = false

func layout_cards() -> void:
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var wide := view.x >= view.y * 1.25
	var inset: Dictionary = g.get_safe_insets()
	var u := minf(view.x, view.y) / 1080.0
	var s := (0.78 if wide else 1.0) * u
	var pad_x := roundf(34.0 * s)
	var pad_y := roundf(28.0 * s)
	if panel_style != null:
		panel_style.content_margin_left = pad_x
		panel_style.content_margin_right = pad_x
		panel_style.content_margin_top = pad_y
		panel_style.content_margin_bottom = pad_y

	var available_w: float = view.x - 60.0 * u - float(inset.left) - float(inset.right)
	var width := minf(available_w - pad_x * 2.0, (1320.0 if wide else 920.0) * u)
	var split_sep := roundi(28.0 * s) if wide else roundi(18.0 * s)
	var recap_w := width * 0.34 if wide else width
	var detail_w := width - recap_w - float(split_sep) if wide else width

	g.results_box.get_child(0).custom_minimum_size.x = width + pad_x * 2.0
	g.res_split_box.vertical = not wide
	g.res_split_box.add_theme_constant_override("separation", split_sep)
	g.res_left_deck.custom_minimum_size.x = recap_w
	g.res_left_deck.add_theme_constant_override("separation", roundi(8.0 * s))
	g.res_right_deck.custom_minimum_size.x = detail_w
	g.res_right_deck.add_theme_constant_override("separation", roundi(14.0 * s))
	g.res_chip_stage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.lbl_result_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for entry in [[g.res_chip_stage, 28], [g.lbl_result_heading, 56], [g.lbl_res_knowledge, 25], [g.lbl_rank, 96]]:
		entry[0].add_theme_font_size_override("font_size", roundi(float(entry[1]) * s))
	g.lbl_rank.add_theme_constant_override("outline_size", roundi(8.0 * s))
	if lbl_weak_title != null:
		lbl_weak_title.add_theme_font_size_override("font_size", roundi(26.0 * s))
	g.rank_box.custom_minimum_size = Vector2(160.0, 114.0) * s
	g.rank_box.pivot_offset = g.rank_box.custom_minimum_size * 0.5
	g.res_badge.custom_minimum_size = Vector2(176.0, 48.0) * s
	g.res_badge.pivot_offset = g.res_badge.custom_minimum_size * 0.5
	g.res_badge.get_child(0).add_theme_font_size_override("font_size", roundi(26.0 * s))
	g.res_stars.add_theme_constant_override("separation", roundi(12.0 * s))
	for star in g.res_stars.get_children():
		star.add_theme_font_size_override("font_size", roundi(48.0 * s))
		star.custom_minimum_size = Vector2(56.0, 56.0) * s
		star.pivot_offset = star.custom_minimum_size * 0.5

	g.res_cards_grid.columns = 1
	g.res_cards_grid.add_theme_constant_override("v_separation", roundi(4.0 * s))
	var row_h := (84.0 if wide else 90.0) * s
	for row in stat_rows:
		var pc: PanelContainer = row[0]
		var val: Label = row[1]
		var sub: Label = row[2]
		var title: Label = row[3]
		var bar: ColorRect = row[4]
		pc.custom_minimum_size = Vector2(detail_w, row_h)
		pc.pivot_offset = pc.custom_minimum_size * 0.5
		title.add_theme_font_size_override("font_size", roundi(28.0 * s))
		sub.add_theme_font_size_override("font_size", roundi(24.0 * s))
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.visible = not sub.text.strip_edges().is_empty()
		val.add_theme_font_size_override("font_size", roundi(44.0 * s))
		bar.custom_minimum_size = Vector2(5.0, 52.0) * s

	if weak_style != null:
		weak_style.content_margin_left = roundf(14.0 * s)
		weak_style.content_margin_right = roundf(12.0 * s)
		weak_style.content_margin_top = roundf(10.0 * s)
		weak_style.content_margin_bottom = roundf(10.0 * s)
	var weak_hb: HBoxContainer = g.res_weak_box.get_child(0) as HBoxContainer
	if weak_hb != null:
		weak_hb.add_theme_constant_override("separation", roundi(12.0 * s))
	g.res_weak_tiles.add_theme_constant_override("h_separation", roundi(10.0 * s))
	g.res_weak_tiles.add_theme_constant_override("v_separation", roundi(8.0 * s))
	for tile_node in g.res_weak_tiles.get_children():
		var tile: Control = tile_node as Control
		if tile == null:
			continue
		tile.custom_minimum_size = Vector2(76.0, 82.0) * s
		if tile.get_child_count() > 0:
			var tvb: Control = tile.get_child(0)
			if tvb != null and tvb.get_child_count() >= 2:
				var kl: Label = tvb.get_child(0) as Label
				var rl: Label = tvb.get_child(1) as Label
				if kl != null:
					kl.add_theme_font_size_override("font_size", roundi(36.0 * s))
				if rl != null:
					rl.add_theme_font_size_override("font_size", roundi(18.0 * s))
	if knowledge_style != null:
		knowledge_style.content_margin_left = roundf(14.0 * s)
		knowledge_style.content_margin_right = roundf(12.0 * s)
		knowledge_style.content_margin_top = roundf(10.0 * s)
		knowledge_style.content_margin_bottom = roundf(10.0 * s)

	var shown: int = g.result_actions.get_children().filter(func(button): return button.visible).size()
	g.result_actions.columns = mini(3, maxi(1, shown)) if wide else 2
	var h_sep := roundi(20.0 * s)
	var v_sep := roundi(18.0 * s)
	g.result_actions.add_theme_constant_override("h_separation", h_sep)
	g.result_actions.add_theme_constant_override("v_separation", v_sep)
	var action_w := (detail_w - float(g.result_actions.columns - 1) * float(h_sep)) / float(g.result_actions.columns)
	var pixel_scale := float(g.get_window().size.y) / view.y
	var action_h := maxf((96.0 if wide else 100.0) * s, ceilf(44.0 / maxf(0.001, pixel_scale)))
	for button in g.result_actions.get_children():
		button.custom_minimum_size = Vector2(action_w, action_h)
		button.add_theme_font_size_override("font_size", roundi(32.0 * s))
	for button in [g.btn_review_back, g.btn_review_next, g.btn_review_replay]:
		button.custom_minimum_size = Vector2(240.0 * s, action_h)
		button.add_theme_font_size_override("font_size", roundi(30.0 * s))
	for button in g.review_choices:
		button.custom_minimum_size = Vector2(184.0, 122.0) * u
		button.add_theme_font_size_override("font_size", roundi(84.0 * u))
	g.lbl_review_heading.add_theme_font_size_override("font_size", roundi(43.0 * u))
	for label in [g.lbl_review_progress, g.lbl_review_feedback]:
		label.add_theme_font_size_override("font_size", roundi(28.0 * u))
	g.lbl_review_feedback.custom_minimum_size = Vector2(minf(750.0 * u, available_w - 64.0), 82.0 * u)
	g.lbl_review_feedback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func is_revealing() -> bool:
	return revealing


func stop_reveal() -> void:
	if reveal_tween != null and reveal_tween.is_valid():
		reveal_tween.kill()
	reveal_tween = null
	revealing = false


func _apply_final_values() -> void:
	for ctrl_node in [g.res_chip_stage, g.lbl_result_heading, g.rank_box, g.res_badge,
			g.res_weak_box, g.res_knowledge_box, g.result_actions]:
		if is_instance_valid(ctrl_node):
			ctrl_node.modulate.a = 1.0
	if is_instance_valid(g.rank_box):
		g.rank_box.scale = Vector2.ONE
	if is_instance_valid(g.res_badge):
		g.res_badge.scale = Vector2.ONE
	for row in stat_rows:
		row[0].modulate.a = 1.0
		row[2].modulate.a = 1.0
	var final_texts: Array = reveal_data.get("final_texts", [])
	if final_texts.size() >= 4:
		g.lbl_card_time_val.text = str(final_texts[0])
		g.lbl_card_acc_val.text = str(final_texts[1])
		g.lbl_card_combo_val.text = str(final_texts[2])
		g.lbl_card_pts_val.text = str(final_texts[3])
	var stars_earned: int = int(reveal_data.get("stars", 0))
	for i in 3:
		var st_child := g.res_stars.get_child(i) as Label
		if st_child != null and st_child.visible:
			st_child.scale = Vector2.ONE
			st_child.modulate.a = 1.0 if i < stars_earned else 0.34


func skip_reveal() -> void:
	stop_reveal()
	_apply_final_values()


func _tally_tick(pitch: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_tick_msec >= 45:
		_last_tick_msec = now
		g.sfx("tick", pitch, -14.0)


func play_reveal(data: Dictionary) -> void:
	stop_reveal()
	reveal_data = data.duplicate(true)
	var mode := str(data.get("mode", "normal"))
	if stat_titles.size() >= 4:
		if mode == "endless":
			stat_titles[0].text = I18n.t("RES_ROW_SCORE", "得分")
			stat_titles[1].text = I18n.t("RES_ROW_WAVE", "波次")
			stat_titles[2].text = I18n.t("RES_ROW_ACC", "正解")
			stat_titles[3].text = I18n.t("RES_ROW_PTS", "點數")
		else:
			stat_titles[0].text = I18n.t("RES_ROW_TIME", "用時")
			stat_titles[1].text = I18n.t("RES_ROW_ACC", "正解")
			stat_titles[2].text = I18n.t("RES_ROW_COMBO", "連擊")
			stat_titles[3].text = I18n.t("RES_ROW_PTS", "點數")
	if lbl_weak_title != null:
		lbl_weak_title.text = I18n.t("RES_WEAK_SHORT", "待強化")

	var cleared := bool(data.get("cleared", false))
	var grade := str(data.get("grade", "C"))
	if panel_style != null:
		if not cleared and mode != "endless":
			panel_style.border_color = Color(0.95, 0.36, 0.44, 0.65)
		elif grade in ["S+", "S"]:
			panel_style.border_color = Color(1.0, 0.82, 0.26, 0.78)
		else:
			panel_style.border_color = Color(0.24, 0.86, 1.0, 0.65)

	if g.instant_transitions or g.autopilot or g._reduced_motion() or not g.is_inside_tree():
		skip_reveal()
		return

	revealing = true
	_last_tick_msec = 0
	for ctrl_node in [g.res_chip_stage, g.lbl_result_heading, g.rank_box, g.res_badge,
			g.res_weak_box, g.res_knowledge_box, g.result_actions]:
		ctrl_node.modulate.a = 0.0
	for star in g.res_stars.get_children():
		star.modulate.a = 0.0
		star.scale = Vector2.ONE
	for row in stat_rows:
		row[0].modulate.a = 0.0
		row[2].modulate.a = 0.0

	var pts_target := int(data.get("points", 0))
	var correct_target := int(data.get("correct", 0))
	var target_count := int(data.get("target", 15))
	var combo_target := int(data.get("best_combo", 0))
	var time_target := float(data.get("time_s", 0.0))
	var score_target := int(data.get("score", 0))
	var wave_target := maxi(1, int(data.get("wave", 1)))
	var stars_earned := int(data.get("stars", 0))

	if mode == "endless":
		g.lbl_card_time_val.text = I18n.t("RESULT_SCORE", "%d 分") % 0
		g.lbl_card_acc_val.text = "WAVE 1"
		g.lbl_card_combo_val.text = I18n.t("RESULT_CORRECT", "%d 題正解") % 0
	else:
		g.lbl_card_time_val.text = I18n.t("RESULT_TIME", "%.2f 秒") % 0.0
		g.lbl_card_acc_val.text = "0 / %d" % target_count
		g.lbl_card_combo_val.text = "0 MAX"
	g.lbl_card_pts_val.text = I18n.t("RESULT_POINTS", "+%d 點") % 0

	var tw: Tween = g.create_tween().set_parallel(true)
	reveal_tween = tw

	# 0.00s: Header
	tw.tween_property(g.res_chip_stage, "modulate:a", 1.0, 0.18)
	tw.tween_property(g.lbl_result_heading, "modulate:a", 1.0, 0.22)

	# 0.18s: Row 1 (Time / Score)
	tw.tween_property(stat_rows[0][0], "modulate:a", 1.0, 0.15).set_delay(0.18)
	tw.tween_property(stat_rows[0][2], "modulate:a", 1.0, 0.16).set_delay(0.36)
	var prev_r0 := [-1]
	tw.tween_method(func(u: float):
		if mode == "endless":
			var v := roundi(float(score_target) * u)
			g.lbl_card_time_val.text = I18n.t("RESULT_SCORE", "%d 分") % v
			if v != prev_r0[0] and score_target > 0:
				prev_r0[0] = v
				_tally_tick(1.0 + u * 0.15)
		else:
			var v := time_target * u
			g.lbl_card_time_val.text = I18n.t("RESULT_TIME", "%.2f 秒") % v
			var step_v := int(v * 6.0)
			if step_v != prev_r0[0] and time_target > 0.1:
				prev_r0[0] = step_v
				_tally_tick(1.0 + u * 0.12)
	, 0.0, 1.0, 0.24).set_delay(0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 0.44s: Row 2 (Accuracy / Wave)
	tw.tween_property(stat_rows[1][0], "modulate:a", 1.0, 0.15).set_delay(0.44)
	tw.tween_property(stat_rows[1][2], "modulate:a", 1.0, 0.16).set_delay(0.62)
	var prev_r1 := [-1]
	tw.tween_method(func(u: float):
		if mode == "endless":
			var v := 1 + roundi(float(wave_target - 1) * u)
			g.lbl_card_acc_val.text = "WAVE %d" % v
			if v != prev_r1[0]:
				prev_r1[0] = v
				_tally_tick(1.12)
		else:
			var v := roundi(float(correct_target) * u)
			g.lbl_card_acc_val.text = "%d / %d" % [v, target_count]
			if v != prev_r1[0] and correct_target > 0:
				prev_r1[0] = v
				_tally_tick(1.08 + u * 0.12)
	, 0.0, 1.0, 0.24).set_delay(0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if bool(data.get("perfect", false)):
		tw.tween_callback(func(): g.sfx("star", 1.35, -4.0)).set_delay(0.66)

	# 0.70s: Row 3 (Best Combo / Correct Count)
	tw.tween_property(stat_rows[2][0], "modulate:a", 1.0, 0.15).set_delay(0.70)
	tw.tween_property(stat_rows[2][2], "modulate:a", 1.0, 0.16).set_delay(0.88)
	var prev_r2 := [-1]
	tw.tween_method(func(u: float):
		if mode == "endless":
			var v := roundi(float(correct_target) * u)
			g.lbl_card_combo_val.text = I18n.t("RESULT_CORRECT", "%d 題正解") % v
			if v != prev_r2[0] and correct_target > 0:
				prev_r2[0] = v
				_tally_tick(1.15 + u * 0.12)
		else:
			var v := roundi(float(combo_target) * u)
			g.lbl_card_combo_val.text = "%d MAX" % v
			if v != prev_r2[0] and combo_target > 0:
				prev_r2[0] = v
				_tally_tick(1.15 + u * 0.12)
	, 0.0, 1.0, 0.24).set_delay(0.70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 0.96s: Row 4 (Points)
	tw.tween_property(stat_rows[3][0], "modulate:a", 1.0, 0.15).set_delay(0.96)
	tw.tween_property(stat_rows[3][2], "modulate:a", 1.0, 0.16).set_delay(1.14)
	var prev_r3 := [-1]
	tw.tween_method(func(u: float):
		var v := roundi(float(pts_target) * u)
		g.lbl_card_pts_val.text = I18n.t("RESULT_POINTS", "+%d 點") % v
		if v != prev_r3[0] and pts_target > 0:
			prev_r3[0] = v
			_tally_tick(1.25 + u * 0.15)
	, 0.0, 1.0, 0.24).set_delay(0.96).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if pts_target > 0:
		tw.tween_callback(func(): g.sfx("focus", 1.25, -4.0)).set_delay(1.18)

	# 1.16s: Stars pop one by one
	for i in 3:
		var st_child := g.res_stars.get_child(i) as Label
		if st_child != null and st_child.visible:
			var s_delay := 1.16 + float(i) * 0.11
			if i < stars_earned:
				st_child.scale = Vector2(0.1, 0.1)
				tw.tween_property(st_child, "modulate:a", 1.0, 0.12).set_delay(s_delay)
				tw.tween_property(st_child, "scale", Vector2.ONE, 0.22).set_delay(s_delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				var pitch := 1.0 + float(i) * 0.15
				tw.tween_callback(func(): g.sfx("star", pitch, -2.0)).set_delay(s_delay)
			else:
				tw.tween_property(st_child, "modulate:a", 0.34, 0.16).set_delay(s_delay)

	# 1.46s: Giant Grade Stamp Slam
	if g.rank_box.visible:
		g.rank_box.scale = Vector2(2.4, 2.4)
		tw.tween_property(g.rank_box, "modulate:a", 1.0, 0.12).set_delay(1.46)
		tw.tween_property(g.rank_box, "scale", Vector2.ONE, 0.24).set_delay(1.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			if grade in ["S+", "S"]:
				g.sfx("star", 1.45, 0.0)
				g.rumble(0.5, 0.65, 0.18)
				g._screen_flash(Color(1.0, 0.85, 0.25, 0.12), 0.20)
			elif grade == "A":
				g.sfx("star", 1.15, -2.0)
				g.rumble(0.3, 0.35, 0.12)
			else:
				g.sfx("focus", 0.9, -2.0)
		).set_delay(1.48)

	if g.res_badge.visible:
		g.res_badge.scale = Vector2(0.4, 0.4)
		tw.tween_property(g.res_badge, "modulate:a", 1.0, 0.14).set_delay(1.58)
		tw.tween_property(g.res_badge, "scale", Vector2.ONE, 0.20).set_delay(1.58).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# The tally continues while the player chooses their next action.
	tw.tween_property(g.result_actions, "modulate:a", 1.0, 0.16).set_delay(0.24)
	if g.res_weak_box.visible:
		tw.tween_property(g.res_weak_box, "modulate:a", 1.0, 0.20).set_delay(1.60)
	if g.res_knowledge_box.visible:
		tw.tween_property(g.res_knowledge_box, "modulate:a", 1.0, 0.20).set_delay(1.64)
	tw.tween_callback(func(): skip_reveal()).set_delay(1.92)


## ------------------------------------------------------------------ review
func open_review() -> void:
	if not g.results_box.visible or g.review_items.is_empty():
		return
	stop_reveal()
	g.review_index = 0
	g.results_box.visible = false
	g.review_box.visible = true
	g.lbl_review_heading.text = I18n.t("BTN_REVIEW", "錯題練習")
	g.btn_review_replay.text = I18n.t("REVIEW_REPLAY", "重播語音")
	g.btn_review_back.text = I18n.t("REVIEW_BACK", "返回結算")
	btn_focus_drill.text = I18n.t("REVIEW_FOCUS_DRILL")
	g._update_pad_bar()
	g._update_title_prompts()
	show_review_item()

func show_review_item() -> void:
	g.review_attempts = 0
	var target: String = g.review_items.keys()[g.review_index]
	var item: Dictionary = g.review_items[target]
	btn_review_compare.hide()
	g.lbl_review_progress.text = I18n.t("REVIEW_PROGRESS", "%d / %d　這局答錯 %d 次・漏答 %d 次") % [g.review_index + 1, g.review_items.size(), item.wrong, item.missed]
	var options: Array = item.choices.duplicate()
	options.shuffle()
	for i in g.review_choices.size():
		var button: Button = g.review_choices[i]
		button.visible = i < options.size()
		button.disabled = false
		button.text = options[i] if button.visible else ""
	g.lbl_review_feedback.text = I18n.t("REVIEW_TITLE", "聽語音，選出對應的假名\n可按 1／2／3 選擇")
	g.btn_review_next.text = I18n.t("REVIEW_FINISH", "完成練習") if g.review_index == g.review_items.size() - 1 else I18n.t("REVIEW_NEXT", "下一字")
	g.btn_review_next.disabled = true
	g.btn_review_replay.grab_focus()
	g._play_kana(target)

func replay_review() -> void:
	if g.review_box.visible:
		g._play_kana(g.review_items.keys()[g.review_index])

func answer_review(button: Button) -> void:
	if not g.review_box.visible or not g.btn_review_next.disabled:
		return
	var target: String = g.review_items.keys()[g.review_index]
	if button.text != target:
		g.review_attempts += 1
		g.lbl_review_feedback.text = I18n.t("REVIEW_TRY_AGAIN") if g.review_attempts == 1 else I18n.t("REVIEW_REVEAL") % target
		g._play_kana(target)
		return
	g.lbl_review_feedback.text = I18n.t("REVIEW_CORRECT") % [target, g._romaji(target)]
	var confused_with: String = g.review_items[target].confused_with
	if not confused_with.is_empty():
		g.lbl_review_feedback.text += "\n" + I18n.t("REVIEW_CONFUSED") % confused_with
		btn_review_compare.text = I18n.t("REVIEW_HEAR_CONFUSED") % confused_with
		btn_review_compare.show()
	for choice in g.review_choices:
		choice.disabled = true
	g.btn_review_next.disabled = false
	g.btn_review_next.grab_focus()

func advance_review() -> void:
	if not g.review_box.visible or g.btn_review_next.disabled:
		return
	g.review_index += 1
	if g.review_index == g.review_items.size():
		close_review()
	else:
		show_review_item()

func close_review() -> void:
	if not g.review_box.visible:
		return
	g.voice.stop()
	g.review_box.visible = false
	g.results_box.visible = true
	g._update_pad_bar()
	g._update_title_prompts()
	g.btn_review.grab_focus()
