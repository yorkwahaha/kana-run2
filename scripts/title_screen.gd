extends RefCounted
## Title screen + global fade transitions (標題畫面與過場).

const Assets = preload("res://scripts/asset_manifest.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")
const NIGHT_ROUTE := preload("res://art/ui/title_night_route.webp")

var g
var illustration: TextureRect
var shade: TextureRect
var logo: VBoxContainer
var menu: VBoxContainer
var route_mark: HBoxContainer

func _init(game) -> void:
	g = game

func build_transitions() -> void:
	g.transition_layer = CanvasLayer.new()
	g.transition_layer.layer = 100
	g.add_child(g.transition_layer)
	g.fade_rect = ColorRect.new()
	g.fade_rect.color = Color.BLACK
	g.fade_rect.modulate.a = 0.0
	g.fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.place_px(g.fade_rect, 0, 0, 1, 1, 0, 0, 0, 0)
	g.transition_layer.add_child(g.fade_rect)

func fade_transition(on_midpoint: Callable, fade_out := 0.22, fade_in := 0.22) -> void:
	if g.is_transitioning:
		return
	if g.instant_transitions or g.autopilot or not g.is_inside_tree() or g._reduced_motion() or fade_out <= 0.0:
		on_midpoint.call()
		return
	g.is_transitioning = true
	g.fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw: Tween = g.create_tween()
	tw.tween_property(g.fade_rect, "modulate:a", 1.0, fade_out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		on_midpoint.call()
	)
	tw.tween_property(g.fade_rect, "modulate:a", 0.0, fade_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(g.fade_rect):
			g.fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.is_transitioning = false
	)

func build() -> void:
	g.title_box = ColorRect.new()
	g.title_box.color = UiTheme.SIGN_INK
	g.title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.hud.add_child(g.title_box)
	g.title_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	illustration = TextureRect.new()
	illustration.texture = NIGHT_ROUTE
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.title_box.add_child(illustration)
	shade = TextureRect.new()
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.title_box.add_child(shade)

	logo = VBoxContainer.new()
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.title_box.add_child(logo)
	route_mark = HBoxContainer.new()
	route_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route_mark.add_theme_constant_override("separation", 6)
	logo.add_child(route_mark)
	for color in [UiTheme.SIGN_ACCENT, UiTheme.SIGN_PAPER, UiTheme.SIGN_MINT]:
		var lane_mark := ColorRect.new()
		lane_mark.color = color
		lane_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		route_mark.add_child(lane_mark)
	g.lbl_title_name = _title_label(logo, UiTheme.SIGN_PAPER)
	g.lbl_title_sub = _title_label(logo, UiTheme.SIGN_MINT)

	menu = VBoxContainer.new()
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.title_box.add_child(menu)
	g.btn_title_start = _menu_button(menu, true)
	var practice := HBoxContainer.new()
	practice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(practice)
	g.btn_title_tutorial = _menu_button(practice)
	g.btn_title_chart = _menu_button(practice)
	g.btn_title_tutorial.pressed.connect(func():
		g.fade_transition(func():
			g.title_box.hide()
			g.start_tutorial()
		)
	)

	var utility := HBoxContainer.new()
	utility.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(utility)
	g.btn_title_settings = _menu_button(utility)
	g.btn_title_quit = _menu_button(utility)
	g.btn_title_quit.visible = not OS.has_feature("web")
	g.lbl_title_press = _title_label(menu, UiTheme.SIGN_PAPER)

	g.btn_title_start.pressed.connect(start_from)
	g.btn_title_chart.pressed.connect(func(): g.show_chart())
	g.btn_title_settings.pressed.connect(g.show_settings)
	g.btn_title_quit.pressed.connect(func():
		g.get_tree().root.propagate_notification(g.NOTIFICATION_WM_CLOSE_REQUEST)
		g.get_tree().quit()
	)

	wire_focus()
	g.title_box.visible = false

func _title_label(parent: Control, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", Assets.FONT_HUD)
	label.add_theme_color_override("font_color", color)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _menu_button(parent: Container, primary := false) -> Button:
	var b: Button = g._button("")
	b.custom_minimum_size = Vector2.ZERO
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_sign_button(b, primary)
	parent.add_child(b)
	return b

func layout(view: Vector2, insets: Dictionary) -> void:
	var wide := view.x >= view.y * 1.25
	var s := minf(view.x, view.y)
	var left := float(insets.left) + s * (0.10 if wide else 0.07)
	var top := float(insets.top) + s * (0.20 if wide else 0.12)
	var right := minf(left + s * 0.68, view.x * 0.48) if wide else view.x - float(insets.right) - s * 0.07
	UiTheme.place_px(illustration, 0.40 if wide else 0.0, 0, 1, 1, 0, 0, 0, 0)
	UiTheme.place_px(shade, 0, 0, 1, 1, 0, 0, 0, 0)
	var wash := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.39, 0.59, 1.0] if wide else [0.0, 0.26, 0.58, 1.0])
	gradient.colors = PackedColorArray([UiTheme.SIGN_INK, UiTheme.SIGN_INK, Color(UiTheme.SIGN_INK, 0.03), Color(UiTheme.SIGN_INK, 0.03)] if wide else
		[Color(UiTheme.SIGN_INK, 0.59), Color(UiTheme.SIGN_INK, 0.0), Color(UiTheme.SIGN_INK, 0.0), UiTheme.SIGN_INK])
	wash.gradient = gradient
	wash.width = 256 if wide else 4
	wash.height = 4 if wide else 256
	wash.fill_to = Vector2.RIGHT if wide else Vector2.DOWN
	shade.texture = wash
	UiTheme.place_px(logo, 0, 0, 0, 0, left, top, right, top)
	g.lbl_title_name.add_theme_font_size_override("font_size", roundi(s * (0.095 if wide else 0.115)))
	g.lbl_title_sub.add_theme_font_size_override("font_size", roundi(s * 0.035))
	g.lbl_title_press.add_theme_font_size_override("font_size", roundi(s * 0.025))
	for lane_mark in route_mark.get_children():
		lane_mark.custom_minimum_size = Vector2(0.039, 0.008) * s
	var item_height := s * (0.084 if wide else 0.115)
	menu.add_theme_constant_override("separation", roundi(s * 0.012))
	for b in [g.btn_title_start, g.btn_title_tutorial, g.btn_title_chart, g.btn_title_settings, g.btn_title_quit]:
		b.custom_minimum_size.y = item_height
		b.add_theme_font_size_override("font_size", roundi(s * (0.039 if b == g.btn_title_start else 0.029)))
	var menu_y := view.y * 0.48 if wide else view.y - float(insets.bottom) - item_height * 3.0 - s * 0.16
	UiTheme.place_px(menu, 0, 0, 0, 0, left, menu_y, right, menu_y)

func wire_focus() -> void:
	if g.btn_title_start == null or g.btn_title_chart == null or g.btn_title_settings == null or g.btn_title_quit == null:
		return
	g.btn_title_start.focus_neighbor_bottom = g.btn_title_tutorial.get_path()
	g.btn_title_tutorial.focus_neighbor_top = g.btn_title_start.get_path()
	g.btn_title_tutorial.focus_neighbor_right = g.btn_title_chart.get_path()
	g.btn_title_tutorial.focus_neighbor_bottom = g.btn_title_settings.get_path()
	g.btn_title_chart.focus_neighbor_top = g.btn_title_start.get_path()
	g.btn_title_chart.focus_neighbor_left = g.btn_title_tutorial.get_path()
	g.btn_title_chart.focus_neighbor_bottom = (g.btn_title_quit if g.btn_title_quit.visible else g.btn_title_settings).get_path()
	g.btn_title_settings.focus_neighbor_top = g.btn_title_tutorial.get_path()
	if g.btn_title_quit.visible:
		g.btn_title_settings.focus_neighbor_right = g.btn_title_quit.get_path()
		g.btn_title_quit.focus_neighbor_top = g.btn_title_chart.get_path()
		g.btn_title_quit.focus_neighbor_left = g.btn_title_settings.get_path()

func update_prompts() -> void:
	if g.lbl_title_name != null and is_instance_valid(g.lbl_title_name):
		g.lbl_title_name.text = I18n.t("GAME_TITLE", "假名跑酷 2.0")
	if g.lbl_title_sub != null and is_instance_valid(g.lbl_title_sub):
		g.lbl_title_sub.text = I18n.t("GAME_SUBTITLE", "日語五十音聽力疾走")
	if g.lbl_title_press != null and is_instance_valid(g.lbl_title_press):
		if g.current_input_device == "joypad":
			g.lbl_title_press.text = I18n.t("TITLE_PRESS_START_PAD", "— 按 [A] 鍵開始遊戲 —")
		elif g.current_input_device == "touch":
			g.lbl_title_press.text = I18n.t("TITLE_PRESS_START_TOUCH", "— 點擊畫面開始 —")
		else:
			g.lbl_title_press.text = I18n.t("TITLE_PRESS_START_KEY", "— 點擊畫面 或 按空白鍵開始 —")
	if g.btn_title_start != null and is_instance_valid(g.btn_title_start):
		g.btn_title_start.text = I18n.t("BTN_START_GAME", "開始遊戲")
	if is_instance_valid(g.btn_title_tutorial):
		g.btn_title_tutorial.text = I18n.t("BTN_TUTORIAL")
		g.btn_title_tutorial.disabled = g.lane_count != 3
	if g.btn_title_chart != null and is_instance_valid(g.btn_title_chart):
		g.btn_title_chart.text = I18n.t("BTN_CHART", "五十音・特訓")
	if g.btn_title_settings != null and is_instance_valid(g.btn_title_settings):
		g.btn_title_settings.text = I18n.t("BTN_TITLE_SETTINGS", "設定")
	if g.btn_title_quit != null and is_instance_valid(g.btn_title_quit):
		g.btn_title_quit.text = I18n.t("BTN_TITLE_QUIT", "離開遊戲")

func show() -> void:
	g.state = g.State.TITLE
	if g.title_box != null:
		g.title_box.visible = true
	if g.chart_box != null:
		g.chart_box.visible = false
	if g.select_box != null:
		g.select_box.visible = false
	if g.results_box != null:
		g.results_box.visible = false
	if g.pause_box != null:
		g.pause_box.visible = false
	if g.settings_box != null:
		g.settings_box.visible = false
	if g.shop_box != null:
		g.shop_box.visible = false
	if g.achievements_box != null:
		g.achievements_box.visible = false
	if g.endless_box != null:
		g.endless_box.visible = false
	g.lbl_center.text = ""
	g.lbl_hint.text = ""
	update_prompts()
	g._update_pad_bar()
	if g.btn_title_start != null and is_instance_valid(g.btn_title_start):
		g.btn_title_start.grab_focus()

	if g.press_start_tween != null and g.press_start_tween.is_valid():
		g.press_start_tween.kill()
	g.lbl_title_press.modulate.a = 1.0
	if is_instance_valid(g.lbl_title_press) and not g._reduced_motion():
		g.press_start_tween = g.create_tween().set_loops()
		g.press_start_tween.tween_property(g.lbl_title_press, "modulate:a", 0.75, 0.7).set_trans(Tween.TRANS_SINE)
		g.press_start_tween.tween_property(g.lbl_title_press, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)

func start_from() -> void:
	if g.title_box == null or not g.title_box.visible:
		return
	g.sfx("star", 1.1, 1.0)
	g.fade_transition(func():
		g.title_box.visible = false
		g.show_select()
	, 0.22, 0.22)
