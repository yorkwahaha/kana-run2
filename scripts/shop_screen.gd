extends RefCounted
## Upgrade / livery shop (改裝商城).
## Owns its widgets through the game node; game.gd keeps the node references.

const Assets = preload("res://scripts/asset_manifest.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

var g
var applied_gear := false

func _init(game) -> void:
	g = game

func build() -> void:
	var sp: Array = g._panel_center()
	g.shop_box = sp[0]
	var shop_root: VBoxContainer = sp[1]
	shop_root.add_theme_constant_override("separation", 14)

	var title := Label.new()
	title.text = I18n.t("BTN_SHOP", "改裝商城")
	title.add_theme_font_override("font", Assets.FONT_HUD)
	title.add_theme_font_size_override("font_size", int(40 * UiTheme.UI))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(title)
	shop_root.add_child(title)

	g.lbl_shop_points = Label.new()
	g.lbl_shop_points.add_theme_font_override("font", Assets.FONT_HUD)
	g.lbl_shop_points.add_theme_font_size_override("font_size", int(24 * UiTheme.UI))
	g.lbl_shop_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(g.lbl_shop_points)
	shop_root.add_child(g.lbl_shop_points)

	g.shop_scroll = ScrollContainer.new()
	g.shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.shop_scroll.follow_focus = true
	shop_root.add_child(g.shop_scroll)

	g.shop_list = VBoxContainer.new()
	g.shop_list.add_theme_constant_override("separation", 12)
	g.shop_scroll.add_child(g.shop_list)

	g.btn_shop_back = g._button(I18n.t("BTN_ENDLESS_BACK", "返回選關"))
	g._style_button(g.btn_shop_back, "btn_secondary")
	g.btn_shop_back.custom_minimum_size = Vector2(480, 60) * UiTheme.UI
	g.btn_shop_back.add_theme_font_size_override("font_size", int(26 * UiTheme.UI))
	g.btn_shop_back.pressed.connect(hide)
	shop_root.add_child(g.btn_shop_back)

	g.get_viewport().size_changed.connect(layout)
	g.shop_box.visible = false

func layout() -> void:
	if not is_instance_valid(g.shop_scroll):
		return
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var insets: Dictionary = g.get_safe_insets()
	var w: float = minf(540.0 * UiTheme.UI, view.x - 60.0 * UiTheme.UI - float(insets.left) - float(insets.right))
	g.shop_scroll.custom_minimum_size.x = w
	g.shop_scroll.custom_minimum_size.y = clampf(view.y - 250.0 * UiTheme.UI - float(insets.top) - float(insets.bottom), 120.0, 520.0 * UiTheme.UI)
	if is_instance_valid(g.btn_shop_back):
		g.btn_shop_back.custom_minimum_size.x = minf(480.0 * UiTheme.UI, w)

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
	g.shop_box.visible = true
	layout()
	refresh()
	g._update_pad_bar()
	g._update_title_prompts()
	g.btn_shop_back.grab_focus()

func hide() -> void:
	if g.shop_box != null:
		g.shop_box.visible = false
	if g.achievements_box != null:
		g.achievements_box.visible = false
	g.show_select()

func apply_upgrades() -> void:
	if g.save == null:
		return
	var aura_id: String = g.save.get_equipped_aura()
	var aura_data: Dictionary = g.AURAS.get(aura_id, g.AURAS["default"])
	if g.runner != null:
		g.runner.set_aura(aura_data.color, float(aura_data.strength), aura_data.get("rim_color", Color.WHITE), float(aura_data.get("rim_strength", 0.0)))
	var stone_id: String = g.save.get_equipped_stone()
	var st_data: Dictionary = g.STONE_STYLES.get(stone_id, g.STONE_STYLES["slate"])
	if g.stone_material != null:
		g.stone_material.set_shader_parameter("custom_dark", st_data.dark)
		g.stone_material.set_shader_parameter("custom_mid", st_data.mid)
		g.stone_material.set_shader_parameter("custom_rim", st_data.rim)
		g.stone_material.set_shader_parameter("custom_rim_alt", st_data.rim_alt)
	var ring_mix := 0.92 if stone_id == "slate" else 0.28
	for li in g.stone_lane_materials.size():
		var lmat: ShaderMaterial = g.stone_lane_materials[li]
		if lmat != null:
			lmat.set_shader_parameter("custom_dark", st_data.dark)
			lmat.set_shader_parameter("custom_mid", st_data.mid)
			lmat.set_shader_parameter("custom_rim", st_data.rim)
			lmat.set_shader_parameter("custom_rim_alt", st_data.rim_alt)
			lmat.set_shader_parameter("lane_ring_mix", ring_mix)
	for row in g.rows:
		if row.get("resolved", false):
			continue
		for stone in row.stones:
			var lab := stone.get_node_or_null("Kana") as Label3D
			if lab != null:
				lab.modulate = st_data.kana
				lab.outline_modulate = st_data.outline
	var ar = g.active_row()
	if ar != null and not ar.get("resolved", false):
		g._focus_row(ar)
	var stage_id: String = g.save.get_equipped_stage()
	var stage_data: Dictionary = g.STAGE_THEMES.get(stage_id, g.STAGE_THEMES["cyber_tokyo"])
	if g.street_rect != null and g.street_rect.material is ShaderMaterial:
		var sm := g.street_rect.material as ShaderMaterial
		sm.set_shader_parameter("sky_tint", stage_data.sky_tint)
		sm.set_shader_parameter("horizon_glow_col", stage_data.horizon)
	if g.cyber_street != null and g.cyber_street.has_method("apply_theme"):
		g.cyber_street.apply_theme(stage_data)
	if g.petals != null:
		g.petals.modulate = stage_data.get("petal", Color.WHITE)
	if g._power_assist():
		g.set_max_hp_bonus(g.save.get_upgrade_level("hp_level") * 20, false)
		g.set_damage_reduction(float(g.save.get_upgrade_level("armor_level")) * 15.0)
		var shield_lvl: int = g.save.get_upgrade_level("shield_level")
		if shield_lvl > 0:
			g.shield = maxi(g.shield, shield_lvl)
	elif applied_gear:
		g.set_max_hp_bonus(0, false)
		g.set_damage_reduction(float(g.cfg.get("hp", {}).get("damage_reduction_pct", 0.0)))
		g.shield = 0
	applied_gear = g._power_assist()

func refresh() -> void:
	if not is_instance_valid(g.shop_list):
		return
	for c in g.shop_list.get_children():
		g.shop_list.remove_child(c)
		c.queue_free()

	g.lbl_shop_points.text = I18n.t("SHOP_POINTS", "持有點數（金幣）：%d") % g.save.points()
	if g.progress_pending:
		g.lbl_shop_points.text += I18n.t("POINTS_PENDING", "・未存檔")
	g.add_save_retry(g.shop_list)
	var insets: Dictionary = g.get_safe_insets()
	var view: Vector2 = g.get_viewport().get_visible_rect().size
	var content_w: float = minf(520.0 * UiTheme.UI, view.x - 80.0 * UiTheme.UI - float(insets.left) - float(insets.right))

	var hint_lbl := Label.new()
	hint_lbl.text = I18n.t("SHOP_EARN_HINT", "通關與達成獎勵可獲得點數，購買永久服裝、石碑材質與關卡背景")
	hint_lbl.add_theme_font_override("font", Assets.FONT_HUD)
	hint_lbl.add_theme_font_size_override("font_size", int(14 * UiTheme.UI))
	hint_lbl.add_theme_color_override("font_color", Color("9eb4d6"))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.custom_minimum_size.x = content_w
	g.shop_list.add_child(hint_lbl)

	# Section 1: Runner Outfit & Aura
	_add_cosmetic_section(
		I18n.t("SHOP_SECTION_AURA", "【 跑者服裝與霓虹塗裝 】"),
		g.AURAS,
		g.save.get_equipped_aura(),
		content_w,
		func(k: String): return g.save.is_aura_unlocked(k),
		func(k: String, c: int): return g.save.unlock_aura(k, c),
		func(k: String): g.save.equip_aura(k),
		"custom_racer"
	)

	# Section 2: Stone Material
	_add_cosmetic_section(
		I18n.t("SHOP_SECTION_STONE", "【 石碑材質外觀 】"),
		g.STONE_STYLES,
		g.save.get_equipped_stone(),
		content_w,
		func(k: String): return g.save.is_stone_unlocked(k),
		func(k: String, c: int): return g.save.unlock_stone(k, c),
		func(k: String): g.save.equip_stone(k),
		"custom_racer"
	)

	# Section 3: Stage Theme Background
	_add_cosmetic_section(
		I18n.t("SHOP_SECTION_STAGE", "【 關卡背景主題 】"),
		g.STAGE_THEMES,
		g.save.get_equipped_stage(),
		content_w,
		func(k: String): return g.save.is_stage_unlocked(k),
		func(k: String, c: int): return g.save.unlock_stage(k, c),
		func(k: String): g.save.equip_stage(k),
		"custom_racer"
	)

	# Section 4: Tactical Upgrades
	var h2 := Label.new()
	h2.text = I18n.t("SHOP_SECTION_ASSIST", "輔助裝備（開啟後不計星）")
	h2.add_theme_font_override("font", Assets.FONT_HUD)
	h2.add_theme_font_size_override("font_size", int(22 * UiTheme.UI))
	h2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(h2)
	g.shop_list.add_child(h2)

	for upg_key in g.UPGRADES.keys():
		var u: Dictionary = g.UPGRADES[upg_key]
		var upg_id := str(upg_key)
		var cur_lvl: int = g.save.get_upgrade_level(upg_id)
		var max_lvl: int = int(u.max_level)

		var item_card := PanelContainer.new()
		item_card.add_theme_stylebox_override("panel", UiTheme.card_style(Color(0.35, 0.70, 0.95), cur_lvl > 0, 14.0, 8.0))
		item_card.custom_minimum_size.x = content_w
		g.shop_list.add_child(item_card)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		item_card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var l_name := Label.new()
		l_name.text = "%s (Lv.%d/%d)" % [I18n.t(str(u.get("name_key", "")), str(u.name)), cur_lvl, max_lvl]
		l_name.add_theme_font_override("font", Assets.FONT_HUD)
		l_name.add_theme_font_size_override("font_size", int(20 * UiTheme.UI))
		UiTheme.ink(l_name)
		info.add_child(l_name)

		var l_desc := Label.new()
		l_desc.text = I18n.t(str(u.get("desc_key", "")), str(u.desc))
		l_desc.add_theme_font_override("font", Assets.FONT_HUD)
		l_desc.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
		l_desc.add_theme_color_override("font_color", Color(0.75, 0.78, 0.88))
		info.add_child(l_desc)

		var btn: Button = g._button("")
		btn.custom_minimum_size = Vector2(130, 48) * UiTheme.UI
		btn.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
		row.add_child(btn)

		if cur_lvl >= max_lvl:
			btn.text = I18n.t("SHOP_MAXED", "已滿級")
			btn.disabled = true
			g._style_button(btn, "btn_small")
		else:
			var cost: int = int(u.costs[cur_lvl])
			btn.text = I18n.t("SHOP_COST", "%d 點") % cost
			btn.disabled = g.save.points() < cost
			g._style_button(btn, "btn_secondary" if btn.disabled else "btn_primary")
			btn.pressed.connect(func():
				if g.save.buy_upgrade(upg_id, max_lvl, cost):
					apply_upgrades()
					g.check_achievement("custom_racer", false)
					g._persist_progress()
					refresh()
			)

func _add_cosmetic_section(
	title: String,
	items: Dictionary,
	equipped_id: String,
	content_w: float,
	is_unlocked_fn: Callable,
	unlock_fn: Callable,
	equip_fn: Callable,
	achievement_id: String
) -> void:
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", Assets.FONT_HUD)
	head.add_theme_font_size_override("font_size", int(22 * UiTheme.UI))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.ink(head)
	g.shop_list.add_child(head)

	for item_key in items.keys():
		var a: Dictionary = items[item_key]
		var item_id := str(item_key)
		var accent: Color = a.get("color", Color("38d9ff"))
		var is_equipped: bool = equipped_id == item_id
		var is_unlocked: bool = bool(is_unlocked_fn.call(item_id))

		var item_card := PanelContainer.new()
		item_card.add_theme_stylebox_override("panel", UiTheme.card_style(accent, is_equipped, 14.0, 8.0))
		item_card.custom_minimum_size.x = content_w
		g.shop_list.add_child(item_card)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		item_card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var l_name := Label.new()
		l_name.text = I18n.t(a.get("name_key", ""), a.name)
		l_name.add_theme_font_override("font", Assets.FONT_HUD)
		l_name.add_theme_font_size_override("font_size", int(20 * UiTheme.UI))
		l_name.add_theme_color_override("font_color", accent)
		info.add_child(l_name)

		var l_desc := Label.new()
		l_desc.text = I18n.t(a.get("desc_key", ""), a.desc)
		l_desc.add_theme_font_override("font", Assets.FONT_HUD)
		l_desc.add_theme_font_size_override("font_size", int(15 * UiTheme.UI))
		l_desc.add_theme_color_override("font_color", Color(0.75, 0.78, 0.88))
		info.add_child(l_desc)

		var btn: Button = g._button("")
		btn.custom_minimum_size = Vector2(130, 48) * UiTheme.UI
		btn.add_theme_font_size_override("font_size", int(18 * UiTheme.UI))
		row.add_child(btn)

		if is_equipped:
			btn.text = I18n.t("SHOP_EQUIPPED", "已裝備")
			btn.disabled = true
			g._style_button(btn, "btn_small")
		elif is_unlocked:
			btn.text = I18n.t("SHOP_EQUIP", "裝備")
			g._style_button(btn, "btn_primary")
			btn.pressed.connect(func():
				equip_fn.call(item_id)
				g._persist_progress()
				apply_upgrades()
				refresh()
			)
		else:
			var cost: int = int(a.cost)
			btn.text = I18n.t("SHOP_COST", "%d 點") % cost
			btn.disabled = g.save.points() < cost
			g._style_button(btn, "btn_secondary" if btn.disabled else "btn_primary")
			btn.pressed.connect(func():
				if bool(unlock_fn.call(item_id, cost)):
					equip_fn.call(item_id)
					apply_upgrades()
					if not achievement_id.is_empty():
						g.check_achievement(achievement_id, false)
					g._persist_progress()
					refresh()
			)
