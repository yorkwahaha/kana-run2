extends RefCounted
## Guided tutorial (新手練習) HUD and step resolution.

const UiTheme = preload("res://scripts/ui_theme.gd")

var g

func _init(game) -> void:
	g = game

func is_active() -> bool:
	return g.tutorial_step >= 0

func start() -> void:
	if g.lane_count != 3:
		return
	g.is_endless = false
	g.is_daily = false
	g.is_drill = false
	g.set_level(0)
	g.tutorial_step = 0
	g.reset_run()

func end_tutorial() -> void:
	if not is_active():
		return
	g.tutorial_step = -1
	refresh()

func continue_from() -> void:
	if g._can_choose_level(0):
		g.choose_level(0)
	else:
		g.show_select()

func build() -> void:
	g.tutorial_panel = PanelContainer.new()
	g.tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := UiTheme.paper_style(20.0)
	panel_style.set_content_margin_all(24)
	g.tutorial_panel.add_theme_stylebox_override("panel", panel_style)
	g.hud.add_child(g.tutorial_panel)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 8)
	g.tutorial_panel.add_child(stack)
	g.lbl_tutorial_title = g._label(28, HORIZONTAL_ALIGNMENT_CENTER)
	g.lbl_tutorial = g._label(26, HORIZONTAL_ALIGNMENT_CENTER)
	for label in [g.lbl_tutorial_title, g.lbl_tutorial]:
		g.hud.remove_child(label)
		stack.add_child(label)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.ink(label)
	g.tutorial_actions = HBoxContainer.new()
	g.tutorial_actions.add_theme_constant_override("separation", 12)
	stack.add_child(g.tutorial_actions)
	var back: Button = g._button(I18n.t("BTN_SELECT", "回選關"))
	g._style_button(back, "btn_secondary")
	back.pressed.connect(g.show_select)
	g.btn_tutorial_continue = g._button(I18n.t("TUT_FIRST_STAGE"))
	g._style_button(g.btn_tutorial_continue, "btn_primary")
	g.btn_tutorial_continue.pressed.connect(continue_from)
	for button in [back, g.btn_tutorial_continue]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.tutorial_actions.add_child(button)
	g.tutorial_panel.hide()
	g.get_viewport().size_changed.connect(layout)

func layout() -> void:
	var viewport_size: Vector2 = g.get_viewport().get_visible_rect().size
	var short_side := minf(viewport_size.x, viewport_size.y)
	var insets: Dictionary = g.get_safe_insets()
	var width := short_side * (0.68 if g.tutorial_actions.visible else 0.62)
	var anchor_y := 0.40 if g.tutorial_actions.visible else 0.0
	var top: float = 0.0 if g.tutorial_actions.visible else (short_side * 0.027 + float(insets.top))
	UiTheme.place_px(g.tutorial_panel, 0.5, anchor_y, 0.5, anchor_y, -width * 0.5, top, width * 0.5, top)
	g.lbl_tutorial_title.add_theme_font_size_override("font_size", roundi(short_side * 0.045))
	g.lbl_tutorial.add_theme_font_size_override("font_size", roundi(short_side * 0.040))
	for button in g.tutorial_actions.get_children():
		button.custom_minimum_size = Vector2(0, short_side * 0.115)
		button.add_theme_font_size_override("font_size", roundi(short_side * 0.043))

func refresh(feedback := "") -> void:
	g.tutorial_panel.visible = is_active() and g.state != g.State.PAUSED
	if not g.tutorial_panel.visible:
		return
	var complete: bool = g.tutorial_step == g.TUTORIAL_ROWS.size()
	g.tutorial_actions.visible = complete
	if complete:
		g.lbl_tutorial_title.text = I18n.t("TUT_DONE_TITLE", "練習完成")
		g.lbl_tutorial.text = I18n.t("TUT_DONE_BODY", "正式關卡會計時，也能重播。")
		g.btn_tutorial_continue.text = I18n.t("TUT_FIRST_STAGE")
		g.tutorial_actions.get_child(0).text = I18n.t("BTN_SELECT", "回選關")
	else:
		g.lbl_tutorial_title.text = I18n.t("TUT_TITLE", "新手練習 %d / %d · 不計時") % [g.tutorial_step + 1, g.TUTORIAL_ROWS.size()]
		g.lbl_tutorial.text = feedback if feedback != "" else I18n.t(str(g.TUTORIAL_ROWS[g.tutorial_step].prompt_key), "")
		if g.tutorial_step == 0 and feedback == "":
			g.lbl_tutorial.text += "\n" + (I18n.t("TUT_STEP_HINT", "連按加速鍵或空白鍵來提速。") if g.speed_mode == "step" else I18n.t("TUT_RACE_HINT", "按住加速鍵或空白鍵。"))
	layout()

func resolve(row: Dictionary, hit: int) -> void:
	var needs_replay: bool = g.tutorial_step == g.TUTORIAL_ROWS.size() - 1 and not g.tutorial_replayed
	var feedback := ""
	var impact_lead := 0.0
	if needs_replay:
		feedback = I18n.t("TUT_REPLAY_FIRST")
	elif hit == row.target:
		impact_lead = g._fx_correct(row.stones[hit])
		g.tutorial_step += 1
	else:
		feedback = I18n.t("TUT_RETRY") % row.kana[row.target]
	if g.tutorial_step == g.TUTORIAL_ROWS.size():
		if not g.save.get_setting("tutorial_seen", false):
			g.save.set_setting("tutorial_seen", true)
			g.check_achievement("tutorial_done", false)
			g._persist_progress()
		g.state = g.State.SELECT
		g.result_time = 0.0
		g.ctrl.reset()
		g.touches.clear()
		g.voice.stop()
		refresh()
		g.btn_tutorial_continue.grab_focus()
		return
	refresh(feedback)
	g._spawn_rows()
	g._activate_next(impact_lead)
