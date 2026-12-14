extends RefCounted
## Endless survival panel (無盡極限跑酷): best record, rules and TOP 5 history.
## The run starter / finisher stay in game.gd because they mutate run state.

const Assets = preload("res://scripts/asset_manifest.gd")
const LevelDB = preload("res://scripts/level_db.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

var g

func _init(game) -> void:
	g = game

func build() -> void:
	var ep: Array = g._panel_center()
	g.endless_box = ep[0]
	var endless_root: VBoxContainer = ep[1]
	endless_root.add_theme_constant_override("separation", 14)

	var title := Label.new()
	title.text = I18n.t("ENDLESS_PANEL_TITLE", "無盡極限跑酷")
	title.add_theme_font_override("font", Assets.FONT_HUD)
	title.add_theme_font_size_override("font_size", int(40 * UiTheme.UI))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(title)
	endless_root.add_child(title)

	var subtitle := Label.new()
	subtitle.text = I18n.t("ENDLESS_PANEL_SUB", "全五十音隨機循環 · 波次難度漸增 · 挑戰生存極限")
	subtitle.add_theme_font_override("font", Assets.FONT_HUD)
	subtitle.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
	subtitle.add_theme_color_override("font_color", UiTheme.AMBER)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(subtitle)
	endless_root.add_child(subtitle)

	g.endless_scroll = ScrollContainer.new()
	g.endless_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.endless_scroll.follow_focus = true
	endless_root.add_child(g.endless_scroll)

	g.endless_list = VBoxContainer.new()
	g.endless_list.add_theme_constant_override("separation", 12)
	g.endless_scroll.add_child(g.endless_list)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	endless_root.add_child(btn_row)

	g.btn_endless_start = g._button(I18n.t("BTN_ENDLESS_START", "出發挑戰！"))
	g._style_button(g.btn_endless_start, "btn_primary")
	g.btn_endless_start.custom_minimum_size = Vector2(230, 56) * UiTheme.UI
	g.btn_endless_start.add_theme_font_size_override("font_size", int(24 * UiTheme.UI))
	g.btn_endless_start.pressed.connect(g.start_endless)
	btn_row.add_child(g.btn_endless_start)

	g.btn_endless_back = g._button(I18n.t("BTN_ENDLESS_BACK", "返回選關"))
	g._style_button(g.btn_endless_back, "btn_secondary")
	g.btn_endless_back.custom_minimum_size = Vector2(230, 56) * UiTheme.UI
	g.btn_endless_back.add_theme_font_size_override("font_size", int(24 * UiTheme.UI))
	g.btn_endless_back.pressed.connect(hide)
	btn_row.add_child(g.btn_endless_back)

	g.get_viewport().size_changed.connect(layout)
	g.endless_box.visible = false

func layout() -> void:
	if not is_instance_valid(g.endless_scroll):
		return
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var insets: Dictionary = g.get_safe_insets()
	var w: float = minf(540.0 * UiTheme.UI, view.x - 60.0 * UiTheme.UI - float(insets.left) - float(insets.right))
	g.endless_scroll.custom_minimum_size.x = w
	g.endless_scroll.custom_minimum_size.y = clampf(view.y - 250.0 * UiTheme.UI - float(insets.top) - float(insets.bottom), 120.0, 520.0 * UiTheme.UI)
	if is_instance_valid(g.btn_endless_start) and is_instance_valid(g.btn_endless_back):
		var bw: float = (w - 20.0) * 0.5
		g.btn_endless_start.custom_minimum_size.x = bw
		g.btn_endless_back.custom_minimum_size.x = bw

func show() -> void:
	g.select_box.visible = false
	g.settings_box.visible = false
	g.pause_box.visible = false
	if g.shop_box != null: g.shop_box.visible = false
	if g.achievements_box != null: g.achievements_box.visible = false
	if g.endless_box != null: g.endless_box.visible = true
	layout()
	refresh()
	g._update_pad_bar()
	g._update_title_prompts()
	if is_instance_valid(g.btn_endless_start):
		g.btn_endless_start.grab_focus()

func hide() -> void:
	if g.endless_box != null:
		g.endless_box.visible = false
	g.show_select()
	if is_instance_valid(g.btn_endless):
		g.btn_endless.grab_focus()

func refresh() -> void:
	if not is_instance_valid(g.endless_list):
		return
	for c in g.endless_list.get_children():
		g.endless_list.remove_child(c)
		c.queue_free()

	var insets: Dictionary = g.get_safe_insets()
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var content_w: float = minf(520.0 * UiTheme.UI, view.x - 80.0 * UiTheme.UI - float(insets.left) - float(insets.right))

	var ed: Dictionary = g.save.get_endless() if g.save != null else {}
	var best_score: int = int(ed.get("best_score", 0))
	var best_dist: float = float(ed.get("best_distance", 0.0))
	var best_cor: int = int(ed.get("best_correct", 0))
	var best_cmb: int = int(ed.get("best_combo", 0))

	# 1. Best record stats card
	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", UiTheme.card_style(UiTheme.AMBER, true, 16.0, 14.0))
	stats_card.custom_minimum_size.x = content_w
	g.endless_list.add_child(stats_card)

	var stats_vb := VBoxContainer.new()
	stats_vb.add_theme_constant_override("separation", 6)
	stats_card.add_child(stats_vb)

	var lbl_stats_title := Label.new()
	lbl_stats_title.text = I18n.t("ENDLESS_BEST_TITLE", "★ 個人歷史最佳戰績")
	lbl_stats_title.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_stats_title.add_theme_font_size_override("font_size", int(22 * UiTheme.UI))
	lbl_stats_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
	stats_vb.add_child(lbl_stats_title)

	var lbl_score := Label.new()
	lbl_score.text = I18n.t("ENDLESS_BEST_SCORE", "最高得分：%d 分") % best_score
	lbl_score.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_score.add_theme_font_size_override("font_size", int(20 * UiTheme.UI))
	lbl_score.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	stats_vb.add_child(lbl_score)

	var lbl_substats := Label.new()
	lbl_substats.text = I18n.t("ENDLESS_BEST_SUBSTATS", "最遠奔馳：%.1f 公尺　最多正解：%d 題　最高連擊：%d") % [best_dist, best_cor, best_cmb]
	lbl_substats.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_substats.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	lbl_substats.add_theme_color_override("font_color", Color(0.7, 0.75, 0.88))
	stats_vb.add_child(lbl_substats)

	# 2. Rules card
	var rules_card := PanelContainer.new()
	rules_card.add_theme_stylebox_override("panel", UiTheme.card_style(Color(0.45, 0.55, 0.95), false, 14.0, 12.0))
	rules_card.custom_minimum_size.x = content_w
	g.endless_list.add_child(rules_card)

	var rules_vb := VBoxContainer.new()
	rules_vb.add_theme_constant_override("separation", 6)
	rules_card.add_child(rules_vb)

	var l_rt := Label.new()
	l_rt.text = I18n.t("ENDLESS_RULES_TITLE", "★ 極限挑戰機制")
	l_rt.add_theme_font_override("font", Assets.FONT_HUD)
	l_rt.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
	l_rt.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))
	rules_vb.add_child(l_rt)

	var l_rd := Label.new()
	l_rd.text = I18n.t("ENDLESS_RULES_BODY", "• 每 10 題為一個 WAVE，最高時速持續攀升、石碑間隔逐步緊縮！\n• 每達成 10 連擊觸發「連擊獎勵」，立即回復 +15 HP 體力續命！\n• 改裝商城解鎖的光芒特效、最大體力、護盾抵擋均全數繼承！\n• 最終結算得分可換算為改裝商城點數，多玩多賺！")
	l_rd.add_theme_font_override("font", Assets.FONT_HUD)
	l_rd.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
	l_rd.add_theme_color_override("font_color", Color(0.75, 0.78, 0.88))
	rules_vb.add_child(l_rd)

	# 3. Top 5 history
	var hist: Array = ed.get("history", [])
	if not hist.is_empty():
		var hist_title := Label.new()
		hist_title.text = I18n.t("ENDLESS_TOP5_TITLE", "★ 歷史戰績 TOP 5")
		hist_title.add_theme_font_override("font", Assets.FONT_HUD)
		hist_title.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
		hist_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		g.endless_list.add_child(hist_title)

		for i in hist.size():
			var h_item: Dictionary = hist[i]
			var h_row := PanelContainer.new()
			var h_sb := StyleBoxFlat.new()
			h_sb.bg_color = Color(0.06, 0.05, 0.11, 0.70)
			h_sb.border_width_left = 1
			h_sb.border_width_right = 1
			h_sb.border_width_top = 1
			h_sb.border_width_bottom = 1
			h_sb.border_color = Color(0.3, 0.35, 0.5, 0.4)

			h_sb.set_content_margin_all(8)
			h_row.add_theme_stylebox_override("panel", h_sb)
			h_row.custom_minimum_size.x = content_w
			g.endless_list.add_child(h_row)

			var h_lbl := Label.new()
			var medal: String = ["①", "②", "③", "④", "⑤"][i] if i < 5 else "•"
			h_lbl.text = I18n.t("ENDLESS_TOP5_ROW", "%s 第 %d 名：%d 分  (%.0fm · %d 題 · %d 連擊)") % [
				medal, i + 1, int(h_item.get("score", 0)),
				float(h_item.get("distance", 0.0)),
				int(h_item.get("correct", 0)),
				int(h_item.get("combo", 0))
			]
			h_lbl.add_theme_font_override("font", Assets.FONT_HUD)
			h_lbl.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
			h_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95))
			h_row.add_child(h_lbl)

func pool_for_tier(t: int) -> Array:
	var rows: Array = []
	if t == 0:
		rows = ["あ行", "か行", "さ行", "た行", "な行"]
	elif t == 1:
		rows = ["あ行", "か行", "さ行", "た行", "な行", "は行", "ま行", "や行", "ら行", "わ行"]
	elif t == 2:
		rows = ["あ行", "か行", "さ行", "た行", "な行", "は行", "ま行", "や行", "ら行", "わ行", "が行", "ざ行", "だ行", "ば行", "ぱ行"]
	elif t == 3:
		rows = ["あ行", "か行", "さ行", "た行", "な行", "は行", "ま行", "や行", "ら行", "わ行",
			"が行", "ざ行", "だ行", "ば行", "ぱ行", "ア行", "カ行", "サ行", "タ行", "ナ行"]
	else:
		rows = g.cfg.get("kana_rows", {}).keys()
	var res := LevelDB.pool_for_rows(g.cfg, rows)
	return res if not res.is_empty() else ["あ", "い", "う", "え", "お"]
