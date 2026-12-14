extends RefCounted
## Achievement panel + unlock toast (成就獎章).
## Owns its widgets through the game node; game.gd keeps the node references.

const Assets = preload("res://scripts/asset_manifest.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

var g

func _init(game) -> void:
	g = game

func build() -> void:
	var ap: Array = g._panel_center()
	g.achievements_box = ap[0]
	var ach_root: VBoxContainer = ap[1]
	ach_root.add_theme_constant_override("separation", 14)

	var title := Label.new()
	title.text = I18n.t("BTN_ACHIEVEMENTS", "成就獎章")
	title.add_theme_font_override("font", Assets.FONT_HUD)
	title.add_theme_font_size_override("font_size", int(40 * UiTheme.UI))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(title)
	ach_root.add_child(title)

	g.lbl_achievements_count = Label.new()
	g.lbl_achievements_count.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_achievements_count.add_theme_font_size_override("font_size", int(24 * UiTheme.UI))
	g.lbl_achievements_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(g.lbl_achievements_count)
	ach_root.add_child(g.lbl_achievements_count)

	g.achievements_scroll = ScrollContainer.new()
	g.achievements_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.achievements_scroll.follow_focus = true
	ach_root.add_child(g.achievements_scroll)

	g.achievements_list = VBoxContainer.new()
	g.achievements_list.add_theme_constant_override("separation", 10)
	g.achievements_scroll.add_child(g.achievements_list)

	g.btn_achievements_back = g._button(I18n.t("BTN_ENDLESS_BACK", "返回選關"))
	g._style_button(g.btn_achievements_back, "btn_secondary")
	g.btn_achievements_back.custom_minimum_size = Vector2(480, 60) * UiTheme.UI
	g.btn_achievements_back.add_theme_font_size_override("font_size", int(26 * UiTheme.UI))
	g.btn_achievements_back.pressed.connect(hide)
	ach_root.add_child(g.btn_achievements_back)

	g.get_viewport().size_changed.connect(layout)
	g.achievements_box.visible = false

func layout() -> void:
	if not is_instance_valid(g.achievements_scroll):
		return
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var insets: Dictionary = g.get_safe_insets()
	var w: float = minf(540.0 * UiTheme.UI, view.x - 60.0 * UiTheme.UI - float(insets.left) - float(insets.right))
	g.achievements_scroll.custom_minimum_size.x = w
	g.achievements_scroll.custom_minimum_size.y = clampf(view.y - 250.0 * UiTheme.UI - float(insets.top) - float(insets.bottom), 120.0, 520.0 * UiTheme.UI)
	if is_instance_valid(g.btn_achievements_back):
		g.btn_achievements_back.custom_minimum_size.x = minf(480.0 * UiTheme.UI, w)

func show() -> void:
	g.select_box.visible = false
	g.settings_box.visible = false
	g.pause_box.visible = false
	if g.shop_box != null:
		g.shop_box.visible = false
	if g.achievements_box != null:
		g.achievements_box.visible = false
	if g.endless_box != null:
		g.endless_box.visible = false
	g.achievements_box.visible = true
	layout()
	refresh()
	g._update_pad_bar()
	g._update_title_prompts()
	g.btn_achievements_back.grab_focus()

func hide() -> void:
	if g.achievements_box != null:
		g.achievements_box.visible = false
	g.show_select()

func refresh() -> void:
	if not is_instance_valid(g.achievements_list):
		return
	for c in g.achievements_list.get_children():
		g.achievements_list.remove_child(c)
		c.queue_free()

	var unlocked_count: int = g.save.achievement_count() if g.save != null else 0
	var total_count: int = g.ACHIEVEMENTS.size()
	g.lbl_achievements_count.text = I18n.t("ACH_PROGRESS", "達成進度：%d / %d") % [unlocked_count, total_count]
	if g.progress_pending:
		g.lbl_achievements_count.text += I18n.t("POINTS_PENDING", "・未存檔")
	g.add_save_retry(g.achievements_list)

	var insets: Dictionary = g.get_safe_insets()
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var content_w: float = minf(520.0 * UiTheme.UI, view.x - 80.0 * UiTheme.UI - float(insets.left) - float(insets.right))

	g.btn_claim_all = null
	var unclaimed: int = g.save.unclaimed_achievement_count() if g.save != null else 0
	if unclaimed > 0:
		g.btn_claim_all = g._button(I18n.t("CLAIM_ALL") % unclaimed)
		g._style_button(g.btn_claim_all, "btn_primary")
		g.btn_claim_all.custom_minimum_size = Vector2(content_w, 48 * UiTheme.UI)
		g.btn_claim_all.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
		g.btn_claim_all.pressed.connect(func():
			for k in g.ACHIEVEMENTS.keys():
				var aid := str(k)
				if g.save.is_achievement_unlocked(aid) and not g.save.is_achievement_claimed(aid):
					var rew: int = int(g.ACHIEVEMENTS[k].get("reward", 0))
					g.save.claim_achievement(aid, rew)
			g._persist_progress()
			g.sfx("star", 1.3, 3.0)
			refresh()
		)
		g.achievements_list.add_child(g.btn_claim_all)

	for ach_key in g.ACHIEVEMENTS.keys():
		var ach_id := str(ach_key)
		var a: Dictionary = g.ACHIEVEMENTS[ach_key]
		var is_unlocked: bool = g.save.is_achievement_unlocked(ach_id) if g.save != null else false
		var is_claimed: bool = g.save.is_achievement_claimed(ach_id) if g.save != null else false

		var item_card := PanelContainer.new()
		item_card.add_theme_stylebox_override("panel", UiTheme.card_style(UiTheme.AMBER, is_unlocked, 14.0, 10.0))
		item_card.custom_minimum_size.x = content_w
		g.achievements_list.add_child(item_card)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		item_card.add_child(row)

		var badge_icon: Label = g._result_label("★" if is_unlocked else "☆", 36)
		badge_icon.custom_minimum_size = Vector2(36, 36) * UiTheme.UI
		badge_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_icon.add_theme_color_override("font_color", UiTheme.AMBER if is_unlocked else UiTheme.MUTED)
		row.add_child(badge_icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var l_title := Label.new()
		l_title.text = a.title
		l_title.add_theme_font_override("font", Assets.FONT_HUD)
		l_title.add_theme_font_size_override("font_size", int(20 * UiTheme.UI))
		l_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.4) if is_unlocked else Color(0.65, 0.68, 0.78))
		info.add_child(l_title)

		var l_desc := Label.new()
		l_desc.text = a.desc
		l_desc.add_theme_font_override("font", Assets.FONT_HUD)
		l_desc.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
		l_desc.add_theme_color_override("font_color", Color(0.78, 0.82, 0.9) if is_unlocked else Color(0.48, 0.50, 0.60))
		info.add_child(l_desc)

		var status_box := VBoxContainer.new()
		status_box.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(status_box)

		if not is_unlocked:
			var l_stat := Label.new()
			l_stat.text = "未達成"
			l_stat.add_theme_font_override("font", Assets.FONT_HUD)
			l_stat.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
			l_stat.add_theme_color_override("font_color", Color(0.5, 0.52, 0.6))
			l_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			status_box.add_child(l_stat)

			var l_rew := Label.new()
			l_rew.text = "+%d 點" % int(a.reward)
			l_rew.add_theme_font_override("font", Assets.FONT_HUD)
			l_rew.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
			l_rew.add_theme_color_override("font_color", Color(0.45, 0.48, 0.55))
			l_rew.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			status_box.add_child(l_rew)
		elif is_claimed:
			var l_stat := Label.new()
			l_stat.text = "✓ 已領取"
			l_stat.add_theme_font_override("font", Assets.FONT_HUD)
			l_stat.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
			l_stat.add_theme_color_override("font_color", Color(0.3, 0.95, 0.45))
			l_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			status_box.add_child(l_stat)

			var l_rew := Label.new()
			l_rew.text = "+%d 點" % int(a.reward)
			l_rew.add_theme_font_override("font", Assets.FONT_HUD)
			l_rew.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
			l_rew.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
			l_rew.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			status_box.add_child(l_rew)
		else:
			var btn_claim: Button = g._button("領取 +%d 點" % int(a.reward))
			g._style_button(btn_claim, "btn_primary")
			btn_claim.custom_minimum_size = Vector2(130, 44) * UiTheme.UI
			btn_claim.add_theme_font_size_override("font_size", int(16 * UiTheme.UI))
			btn_claim.pressed.connect(func():
				if g.save.claim_achievement(ach_id, int(a.reward)):
					g._persist_progress()
					g.sfx("star", 1.2, 2.0)
					refresh()
			)
			status_box.add_child(btn_claim)

## ------------------------------------------------------------------ toast
func build_toast() -> void:
	g.achievement_toast = PanelContainer.new()
	g.achievement_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.16, 0.94)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.85, 0.25, 0.95)

	sb.set_content_margin_all(12)
	g.achievement_toast.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.name = "HBox"
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 14)
	g.achievement_toast.add_child(hbox)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(vbox)

	var lbl_top := Label.new()
	lbl_top.name = "LblTop"
	lbl_top.text = "★ 成就解鎖！"
	lbl_top.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_top.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
	lbl_top.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	vbox.add_child(lbl_top)

	g.toast_lbl_name = Label.new()
	g.toast_lbl_name.name = "LblName"
	g.toast_lbl_name.add_theme_font_override("font", Assets.FONT_HUD)
	g.toast_lbl_name.add_theme_font_size_override("font_size", int(22 * UiTheme.UI))
	g.toast_lbl_name.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(g.toast_lbl_name)

	g.toast_lbl_desc = Label.new()
	g.toast_lbl_desc.name = "LblDesc"
	g.toast_lbl_desc.add_theme_font_override("font", Assets.FONT_HUD)
	g.toast_lbl_desc.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
	g.toast_lbl_desc.add_theme_color_override("font_color", UiTheme.MUTED)
	vbox.add_child(g.toast_lbl_desc)

	g.achievement_toast.visible = false
	g.hud.add_child(g.achievement_toast)

func queue_toast(id: String, title: String, desc: String, reward: int) -> void:
	g.toast_queue.append({"id": id, "title": title, "desc": desc, "reward": reward})
	if g.toast_tween == null or not g.toast_tween.is_valid() or not g.toast_tween.is_running():
		show_next()

func toast_allowed() -> bool:
	return g.state == g.State.CLEARED or g.state == g.State.FAILED

func flush() -> void:
	if g.toast_tween != null and g.toast_tween.is_valid() and g.toast_tween.is_running():
		return
	show_next()

func show_next() -> void:
	if not toast_allowed():
		return
	if g.toast_queue.is_empty() or g.achievement_toast == null or not g.is_inside_tree():
		return
	var item: Dictionary = g.toast_queue.pop_front()
	if g.toast_lbl_name: g.toast_lbl_name.text = "【%s】" % str(item.title)
	if g.toast_lbl_desc: g.toast_lbl_desc.text = I18n.t("TOAST_REWARD", "%s · 獎勵 +%d 點") % [str(item.desc), int(item.reward)]

	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var insets: Dictionary = g.get_safe_insets()
	var toast_w := minf(500.0 * UiTheme.UI, view.x - 40.0 * UiTheme.UI)
	g.achievement_toast.custom_minimum_size = Vector2(toast_w, 0)
	g.achievement_toast.reset_size()
	var toast_x := (view.x - toast_w) * 0.5
	var start_y: float = -g.achievement_toast.size.y - 20.0
	var target_y := float(insets.top) + 18.0

	g.achievement_toast.position = Vector2(toast_x, start_y)
	g.achievement_toast.visible = true
	g.achievement_toast.modulate.a = 0.0

	g.sfx("star", 1.25, 3.0)

	if g.toast_tween != null:
		g.toast_tween.kill()
	g.toast_tween = g.create_tween()
	g.toast_tween.tween_property(g.achievement_toast, "position:y", target_y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	g.toast_tween.parallel().tween_property(g.achievement_toast, "modulate:a", 1.0, 0.2)
	g.toast_tween.tween_interval(2.6)
	g.toast_tween.tween_property(g.achievement_toast, "position:y", start_y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	g.toast_tween.parallel().tween_property(g.achievement_toast, "modulate:a", 0.0, 0.3)
	g.toast_tween.tween_callback(func():
		if is_instance_valid(g.achievement_toast):
			g.achievement_toast.visible = false
		show_next()
	)

func check(id: String, persist := true) -> void:
	if g.save == null or g.save.is_achievement_unlocked(id):
		return
	var ach_data: Dictionary = g.ACHIEVEMENTS.get(id, {})
	if ach_data.is_empty():
		return
	var reward: int = int(ach_data.get("reward", 0))
	if g.save.unlock_achievement(id):
		if persist:
			g._persist_progress()
		queue_toast(id, str(ach_data.get("title", "")), str(ach_data.get("desc", "")), reward)
