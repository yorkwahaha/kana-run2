extends Node3D
## Kana Run 2.0 - Level 1 prototype.
## Everything (world, HUD, audio) is built in code so the scene file stays
## trivial and easy to merge. Tunables live in config/game_config.json.

const GameConfig = preload("res://scripts/game_config.gd")
const SpeedController = preload("res://scripts/speed_controller.gd")
const Rules = preload("res://scripts/rules.gd")
const DevLogger = preload("res://scripts/dev_logger.gd")
const Assets = preload("res://scripts/asset_manifest.gd")
const SaveData = preload("res://scripts/save_data.gd")
const LevelDB = preload("res://scripts/level_db.gd")
const Art = preload("res://scripts/art_manifest.gd")
const RunnerSprite = preload("res://scripts/runner_sprite.gd")
const StoneTablet = preload("res://scripts/stone_tablet.gd")
const ChartData = preload("res://scripts/chart_data.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")
const Feedback = preload("res://scripts/feedback.gd")
const AudioHelper = preload("res://scripts/audio_helper.gd")
const ChartScreen = preload("res://scripts/chart_screen.gd")
const ShopScreen = preload("res://scripts/shop_screen.gd")
const AchievementsScreen = preload("res://scripts/achievements_screen.gd")
const EndlessScreen = preload("res://scripts/endless_screen.gd")
const TitleScreen = preload("res://scripts/title_screen.gd")
const TutorialScreen = preload("res://scripts/tutorial_screen.gd")
const SelectScreen = preload("res://scripts/select_screen.gd")
const ResultsScreen = preload("res://scripts/results_screen.gd")
const CyberStreet = preload("res://scripts/cyber_street.gd")
var cyber_street := CyberStreet.new()
var stone_mesh: Mesh
var stone_material: ShaderMaterial
var stone_lane_materials: Array[ShaderMaterial] = []
## Screen subsystems (own their widgets, keep the game node as the hub).
var chart: ChartScreen
var shop: ShopScreen
var achievements: AchievementsScreen
var endless: EndlessScreen
var title: TitleScreen
var tutorial: TutorialScreen
var select_screen: SelectScreen
var results: ResultsScreen

## HP hooks for later upgrades: (hp, max_hp, shield)
signal hp_changed(hp: int, max_hp: int, shield: int)
## Emitted when damage is taken (amount) or blocked by a shield (amount 0).
signal damaged(amount: int, blocked: bool)

enum State { SELECT, READY, RUNNING, PAUSED, CLEARED, FAILED, TITLE }

var level_id := "level_01"
var level_index := 0
var levels: Array = []
var save = SaveData.new()
## Tests point this at a scratch file.
var save_path := "user://save.json"
## Tests set this to skip the level-select screen on start.
var skip_select := false
## Tests set this to skip the title screen on start.
var skip_title := false
var instant_transitions := false
var is_transitioning := false
## Set by tools/smoke_test.gd: steers to the right lane and holds accelerate.
var autopilot := false
var force_dev_mode := false
var rng_seed := -1
## Safe area test/simulation override rect in physical window coordinates.
## If empty/zero, DisplayServer.get_display_safe_area() is used.
var safe_area_rect_override: Rect2i = Rect2i()
## Joypad / Gamepad analog axis and trigger tracking
var joy_axis_x_steered := false
var current_input_device: String = "keyboard"
var vibration_enabled := true
var btn_vibration: Button
var btn_hit_pitch: Button
var btn_motion: Button
var btn_show_kana: Button
var btn_assist_power: Button
var lbl_vol_head: Label
var lbl_opt_head: Label
var pad_bar: Label
var lbl_badge_accel: Label
var lbl_badge_brake: Label
var lbl_badge_lock: Label
var lbl_badge_voice: Label

var cfg: Dictionary
var lvl: Dictionary
var state: State = State.READY
var ctrl = SpeedController.new()
var logger = DevLogger.new()
var rng := RandomNumberGenerator.new()
var effects_rng := RandomNumberGenerator.new()
var dev_mode := false

# run state
var elapsed := 0.0
var penalty := 0.0
var shield_bonus := 0.0
var recovery_bonus := 0.0
const RECOVERY_SECONDS := 0.65
const RECOVERY_HP := 6
const DASH_SECONDS := 0.38
const DASH_SPEED_MULTIPLIER := 1.45
var endless_slow_timer := 0.0
var endless_drain_tick := 0.0
var correct := 0
var wrong := 0
var missed := 0
var player_dist := 0.0
var lane := 1
var player_x := 0.0
var rows: Array = []          # Array[Dictionary]
var next_row_dist := 0.0
var q_counter := 0
var question_draws := {}
var result_time := 0.0
var progress_pending := false
var last_saved_path := ""
var combo := 0
var best_combo := 0
var appearances := {}
var voice_only_announced := false
var requeue: Array = []
var hint_first_n := 3
var hint_ratio := 0.5
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_hits := 0
var perfect_hits := 0
var final_sprint_announced := false
var row_spawn_index := 0
var cam_kick_y := 0.0
var cam_x := 0.0
var cam_roll := 0.0
var fever_visual := 0.0
var boss_shield_mat: ShaderMaterial = null

# tunables (cached)
var lane_w := 2.2
var lane_count := 3
var lane_change_speed := 13.75
var swipe_min := 40.0
var player_w := 0.9
var stone_w := 1.2
var row_spacing := 24.0
var first_row := 30.0
var spawn_ahead := 80.0

# touch
## index -> {"role": "accel"|"brake"|"swipe", "anchor": Vector2}
var touches := {}
var accel_sources := {}
var brake_sources := {}
var pause_count := 0
## "race" (賽車) or "step" (點放). Saved in save.json settings. Tests may force it.
var speed_mode := "race"
var force_mode := ""
var btn_lock: Panel
var btn_mode_pause: Button
var btn_mode_pause_race: Button
var btn_mode_pause_step: Button
var settings_box: Control
var lbl_settings_mode: Label
var btn_settings: Button
var btn_mode_race: Button
var btn_mode_step: Button
var btn_vol_bgm: Button
var btn_vol_sfx: Button
var btn_vol_voice: Button
var btn_lang: Button
var btn_settings_back: Button
var rank_box: Control
var lbl_rank: Label
var shop_box: Control
var shop_scroll: ScrollContainer
var shop_list: VBoxContainer
var lbl_shop_points: Label
var btn_shop: Button
var btn_shop_back: Button
var achievements_box: Control
var achievements_scroll: ScrollContainer
var achievements_list: VBoxContainer
var lbl_achievements_count: Label
var btn_achievements: Button
var btn_achievements_back: Button
var btn_claim_all: Button = null
var is_endless := false
var is_daily := false
var btn_daily: Button
var endless_score := 0
var run_assisted := false
var daily_date := ""
var endless_tier := 0
var btn_endless: Button
var endless_box: Control
var endless_scroll: ScrollContainer
var endless_list: VBoxContainer
var btn_endless_start: Button
var btn_endless_back: Button
var achievement_toast: PanelContainer = null
var toast_lbl_name: Label = null
var toast_lbl_desc: Label = null
var toast_queue: Array = []
var toast_tween: Tween = null

const AURAS := {
	"default": {
		"name": "經典賽博藍紫",
		"name_key": "AURA_DEFAULT_NAME",
		"desc": "原廠俐落身法",
		"desc_key": "AURA_DEFAULT_DESC",
		"cost": 0,
		"color": Color(0.48, 0.44, 0.95),
		"strength": 0.0,
		"rim_color": Color(0.48, 0.44, 0.95),
		"rim_strength": 0.0,
		"trail_color": Color(0.35, 0.65, 1.0, 0.75)
	},
	"cyan": {
		"name": "澀谷霓虹藍",
		"name_key": "AURA_CYAN_NAME",
		"desc": "疾走電光殘影",
		"desc_key": "AURA_CYAN_DESC",
		"cost": 100,
		"color": Color(0.15, 0.95, 1.0),
		"strength": 0.55,
		"rim_color": Color(0.2, 0.95, 1.0),
		"rim_strength": 0.60,
		"trail_color": Color(0.18, 0.92, 1.0, 0.85)
	},
	"emerald": {
		"name": "駭客矩陣翠綠",
		"name_key": "AURA_EMERALD_NAME",
		"desc": "超頻數據流光",
		"desc_key": "AURA_EMERALD_DESC",
		"cost": 150,
		"color": Color(0.15, 1.0, 0.45),
		"strength": 0.58,
		"rim_color": Color(0.2, 1.0, 0.5),
		"rim_strength": 0.65,
		"trail_color": Color(0.2, 0.95, 0.4, 0.85)
	},
	"pink": {
		"name": "櫻花幻粉",
		"name_key": "AURA_PINK_NAME",
		"desc": "春櫻漫天流光",
		"desc_key": "AURA_PINK_DESC",
		"cost": 200,
		"color": Color(1.0, 0.42, 0.82),
		"strength": 0.55,
		"rim_color": Color(1.0, 0.5, 0.85),
		"rim_strength": 0.60,
		"trail_color": Color(1.0, 0.45, 0.85, 0.85)
	},
	"crimson": {
		"name": "赤紅浪人鬼斬",
		"name_key": "AURA_CRIMSON_NAME",
		"desc": "熾熱業火殘影",
		"desc_key": "AURA_CRIMSON_DESC",
		"cost": 250,
		"color": Color(1.0, 0.22, 0.26),
		"strength": 0.65,
		"rim_color": Color(1.0, 0.3, 0.35),
		"rim_strength": 0.70,
		"trail_color": Color(1.0, 0.2, 0.25, 0.9)
	},
	"synthwave": {
		"name": "落日合成波",
		"name_key": "AURA_SYNTHWAVE_NAME",
		"desc": "80s 復古霓虹雙色",
		"desc_key": "AURA_SYNTHWAVE_DESC",
		"cost": 350,
		"color": Color(0.95, 0.25, 0.90),
		"strength": 0.60,
		"rim_color": Color(1.0, 0.35, 0.8),
		"rim_strength": 0.65,
		"trail_color": Color(0.85, 0.20, 0.90, 0.85)
	},
	"white": {
		"name": "納米零度純白",
		"name_key": "AURA_WHITE_NAME",
		"desc": "冷冽超導體全息裝",
		"desc_key": "AURA_WHITE_DESC",
		"cost": 450,
		"color": Color(0.90, 0.96, 1.0),
		"strength": 0.50,
		"rim_color": Color(0.8, 0.95, 1.0),
		"rim_strength": 0.60,
		"trail_color": Color(0.92, 0.98, 1.0, 0.95)
	},
	"gold": {
		"name": "黃金王者",
		"name_key": "AURA_GOLD_NAME",
		"desc": "滿星傳奇耀光",
		"desc_key": "AURA_GOLD_DESC",
		"cost": 500,
		"color": Color(1.0, 0.86, 0.22),
		"strength": 0.60,
		"rim_color": Color(1.0, 0.9, 0.35),
		"rim_strength": 0.70,
		"trail_color": Color(1.0, 0.85, 0.2, 0.9)
	}
}

const UPGRADES := {
	"hp_level": {
		"name": "強化裝甲",
		"name_key": "UP_HP_NAME",
		"desc": "最大生命值提升 (+20 HP/級)",
		"desc_key": "UP_HP_DESC",
		"max_level": 2,
		"costs": [150, 300]
	},
	"shield_level": {
		"name": "防護力場",
		"name_key": "UP_SHIELD_NAME",
		"desc": "開局自帶護盾抵消失誤 (1 層/級)",
		"desc_key": "UP_SHIELD_DESC",
		"max_level": 2,
		"costs": [250, 500]
	},
	"armor_level": {
		"name": "緩衝減震",
		"name_key": "UP_ARMOR_NAME",
		"desc": "撞錯石碑扣血減少 (-15%/級)",
		"desc_key": "UP_ARMOR_DESC",
		"max_level": 2,
		"costs": [200, 400]
	}
}

const STONE_STYLES := {
	"slate": {
		"name": "賽博青岩（預設）",
		"desc": "深海玄武花崗岩配青紫霓虹邊光",
		"cost": 0,
		"color": Color("38d9ff"),
		"dark": Color(0.18, 0.21, 0.29),
		"mid": Color(0.35, 0.38, 0.46),
		"rim": Color(0.14, 0.65, 0.92),
		"rim_alt": Color(0.88, 0.24, 0.68),
		"kana": Color("dce6f7"),
		"outline": Color("0a0f24")
	},
	"obsidian": {
		"name": "黑曜晶刻碑",
		"desc": "黑曜晶礦紋理配紫電脈衝裂光",
		"cost": 60,
		"color": Color("a855f7"),
		"dark": Color("0b0c16"),
		"mid": Color("1e223d"),
		"rim": Color(0.68, 0.35, 1.0),
		"rim_alt": Color(0.15, 0.92, 1.0),
		"kana": Color("f3e8ff"),
		"outline": Color("120826")
	},
	"jade": {
		"name": "白玉金紋碑",
		"desc": "白玉大理石刻・高對比墨金假名",
		"cost": 100,
		"color": Color("f59e0b"),
		"dark": Color("98abc0"),
		"mid": Color("dde6f0"),
		"rim": Color(1.0, 0.76, 0.22),
		"rim_alt": Color(0.25, 0.75, 1.0),
		"kana": Color("141c2e"),
		"outline": Color("f8fafc")
	},
	"vermilion": {
		"name": "鳥居朱漆碑",
		"desc": "神社朱漆石柱配金色祥光邊框",
		"cost": 140,
		"color": Color("fb7185"),
		"dark": Color("3f1116"),
		"mid": Color("7d2027"),
		"rim": Color(1.0, 0.78, 0.24),
		"rim_alt": Color(1.0, 0.42, 0.56),
		"kana": Color("fff4d6"),
		"outline": Color("240608")
	}
}

const STAGE_THEMES := {
	"cyber_tokyo": {
		"name": "賽博東京夜街（預設）",
		"desc": "新宿雨夜星穹・電青霓虹雙軌",
		"cost": 0,
		"color": Color("22d3ee"),
		"sky_tint": Color(1.0, 1.0, 1.0),
		"horizon": Color(0.12, 0.45, 0.75),
		"fog": Color(0.055, 0.082, 0.22),
		"road": Color(0.032, 0.042, 0.095),
		"left_neon": Color(0.08, 0.92, 1.0),
		"right_neon": Color(1.0, 0.25, 0.68),
		"center_neon": Color(0.22, 0.58, 1.0),
		"bld_tint": Color(1.0, 1.0, 1.0),
		"petal": Color(1.0, 0.72, 0.86, 0.75)
	},
	"synth_sunset": {
		"name": "黃金落日合成波",
		"desc": "80s 紫金暮色・熱粉烈焰賽道",
		"cost": 80,
		"color": Color("f472b6"),
		"sky_tint": Color(1.22, 0.80, 1.08),
		"horizon": Color(0.95, 0.42, 0.28),
		"fog": Color(0.18, 0.075, 0.20),
		"road": Color(0.055, 0.025, 0.09),
		"left_neon": Color(1.0, 0.22, 0.72),
		"right_neon": Color(1.0, 0.76, 0.20),
		"center_neon": Color(1.0, 0.42, 0.35),
		"bld_tint": Color(1.12, 0.86, 1.05),
		"petal": Color(1.0, 0.80, 0.45, 0.78)
	},
	"crimson_shrine": {
		"name": "紅月櫻吹雪夜祭",
		"desc": "緋紅夜祭街道・金櫻漫天飛舞",
		"cost": 120,
		"color": Color("fb7185"),
		"sky_tint": Color(1.28, 0.74, 0.80),
		"horizon": Color(0.88, 0.24, 0.22),
		"fog": Color(0.16, 0.048, 0.075),
		"road": Color(0.055, 0.022, 0.034),
		"left_neon": Color(1.0, 0.34, 0.36),
		"right_neon": Color(1.0, 0.82, 0.28),
		"center_neon": Color(1.0, 0.52, 0.68),
		"bld_tint": Color(1.14, 0.84, 0.88),
		"petal": Color(1.0, 0.52, 0.70, 0.85)
	},
	"aurora_matrix": {
		"name": "極光翡翠超頻區",
		"desc": "極光翠綠天穹・超頻冰藍光軌",
		"cost": 160,
		"color": Color("34d399"),
		"sky_tint": Color(0.76, 1.16, 0.98),
		"horizon": Color(0.14, 0.82, 0.58),
		"fog": Color(0.03, 0.13, 0.14),
		"road": Color(0.02, 0.055, 0.062),
		"left_neon": Color(0.18, 1.0, 0.52),
		"right_neon": Color(0.22, 0.88, 1.0),
		"center_neon": Color(0.35, 1.0, 0.75),
		"bld_tint": Color(0.84, 1.10, 0.98),
		"petal": Color(0.45, 1.0, 0.78, 0.75)
	}
}

const ACHIEVEMENTS := {
	"first_step": {
		"title": "初試身手",
		"desc": "完成任意關卡首次通關",
		"reward": 50,
	},
	"tutorial_done": {
		"title": "起跑整備",
		"desc": "完整通過新手練習",
		"reward": 30,
	},
	"combo_10": {
		"title": "連鎖節奏",
		"desc": "單局達成 10 連擊",
		"reward": 50,
	},
	"combo_30": {
		"title": "心流疾馳",
		"desc": "單局達成 30 連擊",
		"reward": 100,
	},
	"combo_50": {
		"title": "極限連鎖",
		"desc": "單局達成 50 連擊",
		"reward": 200,
	},
	"flawless": {
		"title": "完美無傷",
		"desc": "以滿生命值通關任意關卡",
		"reward": 100,
	},
	"speed_demon": {
		"title": "閃電奔馳",
		"desc": "通關時保持時速 45 km/h 以上",
		"reward": 100,
	},
	"boss_breaker": {
		"title": "護盾粉碎者",
		"desc": "擊破任一 BOSS 關卡全部護盾通關",
		"reward": 150,
	},
	"three_stars": {
		"title": "滿星榮耀",
		"desc": "任意關卡獲得 3 星評級",
		"reward": 100,
	},
	"hira_master": {
		"title": "平假名精通",
		"desc": "通關全部 21 個平假名關卡",
		"reward": 300,
	},
	"kata_pioneer": {
		"title": "片假名先鋒",
		"desc": "解鎖並首次通關片假名關卡",
		"reward": 150,
	},
	"custom_racer": {
		"title": "改裝跑者",
		"desc": "在改裝商城購買任意光芒或升級",
		"reward": 100,
	},
	"endless_runner": {
		"title": "無盡開端",
		"desc": "在無盡極限挑戰中答對 10 題以上",
		"reward": 50,
	},
	"endless_survivor": {
		"title": "極限生還者",
		"desc": "在無盡極限挑戰中答對 30 題以上",
		"reward": 100,
	},
	"endless_marathon": {
		"title": "千里疾走",
		"desc": "在無盡極限挑戰中奔馳超過 1,000 公尺",
		"reward": 150,
	}
}
# HP
var hp := 100
var max_hp := 100
var base_max_hp := 100
var base_max_speed := 60.0 / 3.6
var base_accel_time := 3.0
var fever_active := false
var max_hp_bonus := 0         # hook: upgrades add max HP via set_max_hp_bonus(value)
var damage_reduction := 0.0   # hook: percent (0..90) taken off every hit
var shield := 0               # hook: a charm; each point blocks one whole hit
var wrong_damage := 35
var miss_damage := 0
var correct_heal := 5
var hp_delayed := 100.0       # the red "chunk" that drains after a short wait
var hp_delay_wait := 0.0
var bar_wait_s := 0.45
var bar_drain := 60.0
var fail_reason := ""     # "", "time_up", "hp_out"
var hearts_box: Control       # HP widget (heart icon + bar + number), top-left
var hp_flash_tween: Tween
var hp_shake_tween: Tween
var hp_heal_tween: Tween
var hp_shake_offset := 0.0
var hp_fill: ColorRect
var hp_chunk: ColorRect
var hp_cells_mat: ShaderMaterial = null
var hp_badge_lbl: Label = null
var speedo_arc_mat: ShaderMaterial = null
var timer_panel: Control
var combo_badge: Control
var speedo: Control
var lbl_lock_kmh: Label
var shield_box: Control
var judge: Label
var go_box: Label
var menu_shade: ColorRect
var res_stars: HBoxContainer
var res_badge: Panel
const INK := Color("f4f8ff")
const AMBER := Color("ffcf5c")
const MUTED := Color("9eb4d6")
var lbl_hp: Label
var lbl_shield: Label
# distance / points / review / boss shield
var distance := "short"
var force_distance := ""
var review_ratio := 0.2
var lookalikes := {}
var same_sound: Array = []
var shield_thresholds: Array = []
var shield_phase := 0         # how many thresholds have been triggered
var boss_shield_up := false
var break_chain := 2
var break_progress := 0
var shields_broken := 0
var last_points := 0
var last_record := {}
var review_asked := 0
const TUTORIAL_ROWS := [
	{"kana": ["い", "あ", "う"], "target": 1, "prompt_key": "TUT_1"},
	{"kana": ["い", "う", "あ"], "target": 0, "prompt_key": "TUT_2"},
	{"kana": ["あ", "い", "う"], "target": 2, "prompt_key": "TUT_3"},
]
var tutorial_step := -1
var tutorial_replayed := false
var tutorial_panel: PanelContainer
var tutorial_actions: HBoxContainer
var lbl_tutorial_title: Label
var lbl_tutorial: Label
var btn_tutorial: Button
var btn_tutorial_continue: Button
var select_tab := "hira"
var select_scroll: ScrollContainer
var btn_distance: Button
var btn_tab_hira: Button
var btn_tab_kata: Button
var lbl_points: Label
var lbl_boss: Label
var _js_visibility_cb   # keeps the JavaScriptBridge callback alive (web)

# title & transition nodes
var title_box: Control
var lbl_title_name: Label
var lbl_title_sub: Label
var lbl_title_press: Label
var btn_title_start: Button
var btn_title_tutorial: Button
var btn_title_settings: Button
var btn_title_quit: Button
var btn_to_title: Button
var press_start_tween: Tween
var transition_layer: CanvasLayer
var fade_rect: ColorRect

# kana chart & drill nodes
var is_drill := false
var btn_chart: Button
var btn_title_chart: Button
var chart_box: Control
var chart_scroll: ScrollContainer
var chart_content: VBoxContainer
var chart_tabs_hbox: HBoxContainer
var chart_tab_buttons: Dictionary = {}
var btn_chart_back: Button
var btn_drill_start: Button
var chart_tab := "hira"
var drill_selected_rows := {}
var drill_count_mode := "short"
var drill_speed_mode := "race"
var speed_before_drill := ""
var lbl_drill_count: Label = null
var lbl_drill_warn: Label = null

# nodes
var player: Node3D
var player_mesh: MeshInstance3D
var runner          # RunnerSprite
var runner_trail: CPUParticles3D = null
var boss_shield_mesh: MeshInstance3D = null
var bg_layer: CanvasLayer
var street_rect: TextureRect
var fx_layer: CanvasLayer
var speedlines_rect: ColorRect = null
var speedlines_mat: ShaderMaterial = null
var speedlines_intensity: float = 0.0
var petals: CPUParticles2D = null
var speed_fill: ColorRect = null
var hit_flash: ColorRect = null
var cam: Camera3D
var voice: AudioStreamPlayer
var music: AudioStreamPlayer
var music_base_db := -12.0
var sfx_pool: Array = []
var hud: CanvasLayer
var lbl_time: Label
var lbl_count: Label
var lbl_speed: Label
var lbl_center: Label
var ready_box: Control
var ready_title: Label
var ready_knowledge: Label
var lbl_dev: Label
var lbl_float: Label
var lbl_hint: Label
var lbl_listen: Label
var lbl_dash_ready: Label
var route_progress: ProgressBar
var lbl_combo: Label
var lbl_notice: Label
var notice_tween: Tween
var judge_tween: Tween
var float_tween: Tween
var go_tween: Tween
var combo_tween: Tween
var results_box: Control
var lbl_result_heading: Label
var btn_retry: Button
var btn_next: Button
var btn_save_retry: Button
var btn_kata_next: Button
var btn_select: Button
var result_actions: GridContainer
var btn_review: Button
var res_split_box: BoxContainer
var res_left_deck: VBoxContainer
var res_right_deck: VBoxContainer
var res_chip_stage: Label
var res_cards_grid: GridContainer
var res_card_time: PanelContainer
var lbl_card_time_val: Label
var lbl_card_time_sub: Label
var res_card_acc: PanelContainer
var lbl_card_acc_val: Label
var lbl_card_acc_sub: Label
var res_card_combo: PanelContainer
var lbl_card_combo_val: Label
var lbl_card_combo_sub: Label
var res_card_pts: PanelContainer
var lbl_card_pts_val: Label
var lbl_card_pts_sub: Label
var res_weak_box: PanelContainer
var res_weak_tiles: HFlowContainer
var res_knowledge_box: PanelContainer
var lbl_res_knowledge: Label
var review_items := {}
var review_index := 0
var review_attempts := 0
var review_box: Control
var review_choices: Array[Button] = []
var lbl_review_progress: Label
var lbl_review_heading: Label
var lbl_review_feedback: Label
var btn_review_replay: Button
var btn_review_next: Button
var btn_review_back: Button
var select_box: Control
var select_list: VBoxContainer
var select_columns: BoxContainer
var select_toolbar: VBoxContainer
var select_footer: BoxContainer
var level_buttons: Array = []
var btn_accel: Panel
var btn_brake: Panel
var btn_pause: Panel
var btn_voice: Panel
var pause_box: Control
var lbl_pause_title: Label
var btn_resume: Button
var btn_restart: Button
var btn_quit: Button

func _ready() -> void:
	chart = ChartScreen.new(self)
	shop = ShopScreen.new(self)
	achievements = AchievementsScreen.new(self)
	endless = EndlessScreen.new(self)
	title = TitleScreen.new(self)
	tutorial = TutorialScreen.new(self)
	select_screen = SelectScreen.new(self)
	results = ResultsScreen.new(self)
	if not Assets.FONT_HUD.fallbacks.has(Assets.FONT_HUD_SC):
		Assets.FONT_HUD.fallbacks.append(Assets.FONT_HUD_SC)
	cfg = GameConfig.load_config()
	levels = GameConfig.levels(cfg)
	_romaji_cache = LevelDB.romaji_map(cfg)
	same_sound = LevelDB.sound_groups(_romaji_cache, cfg.get("same_sound", []))
	spoken_kana = _romaji_cache.keys().filter(func(k): return LevelDB.has_voice(_romaji_cache[k]))
	var HPc: Dictionary = cfg.get("hp", {})
	bar_wait_s = float(HPc.get("delayed_bar_wait_s", 0.45))
	bar_drain = float(HPc.get("delayed_bar_drain_per_s", 60.0))
	save.path = save_path
	save.load_file()
	ctrl.configure(cfg.get("speed", {}))
	var L: Dictionary = cfg.get("lanes", {})
	lane_count = int(L.get("count", 3))
	lane_w = float(L.get("lane_width_m", 2.2))
	lane_change_speed = lane_w / maxf(0.01, float(L.get("lane_change_time_s", 0.16)))
	swipe_min = float(L.get("swipe_min_px", 40))
	player_w = float(L.get("player_width_m", 0.9))
	stone_w = float(L.get("stone_width_m", 1.2))
	var T: Dictionary = cfg.get("track", {})
	var spacing := float(T.get("row_spacing_m", row_spacing))
	if is_finite(spacing) and spacing > 0.0:
		row_spacing = spacing
	first_row = float(T.get("first_row_m", 30.0))
	spawn_ahead = float(T.get("spawn_ahead_m", 80.0))
	dev_mode = force_dev_mode or bool(cfg.get("dev", {}).get("timing_mode", false)) \
		or OS.get_cmdline_user_args().has("--dev")
	_build_world()
	_build_hud()
	_build_tutorial_hud()
	_build_audio()
	_apply_audio_volumes()
	_setup_web_visibility()
	_setup_input_map()
	var saved_loc: String = str(save.get_setting("locale", "zh_TW"))
	set_language(saved_loc, false)
	vibration_enabled = bool(save.get_setting("vibration", true))
	_update_vibration_button()
	_update_input_prompts()
	var m: String = force_mode if force_mode != "" else str(save.get_setting("speed_mode", cfg.get("speed", {}).get("default_mode", "race")))
	set_speed_mode(m, false)
	lookalikes = cfg.get("kata_lookalikes", {})
	review_ratio = float(cfg.get("review", {}).get("ratio", 0.2))
	set_distance(force_distance if force_distance != "" else str(save.get_setting("distance", cfg.get("distances", {}).get("default", "short"))), false)
	set_level(level_index)
	reset_run()
	if not skip_select:
		if skip_title:
			show_select()
		else:
			show_title()

## Switch level. Effective data (kana pool, required count, limits) comes from LevelDB for the current distance.
func set_level(i: int) -> void:
	level_index = clampi(i, 0, levels.size() - 1)
	lvl = LevelDB.effective(cfg, levels, level_index, distance, _romaji_cache)
	level_id = str(lvl.get("id", "level_%02d" % (level_index + 1)))
	_apply_bgm()
	var H: Dictionary = cfg.get("hints", {})
	hint_first_n = int(lvl.get("romaji_first_n", H.get("romaji_first_n", 3)))
	hint_ratio = float(lvl.get("voice_only_after_progress", H.get("voice_only_after_progress", 0.5)))
	var HP: Dictionary = cfg.get("hp", {})
	base_max_hp = maxi(1, int(lvl.get("max_hp", HP.get("max_hp", 100))))
	wrong_damage = int(lvl.get("wrong_damage", HP.get("wrong_damage", 35)))
	miss_damage = int(lvl.get("miss_damage", HP.get("miss_damage", 0)))
	correct_heal = int(lvl.get("correct_heal", HP.get("correct_heal", 5)))
	damage_reduction = float(HP.get("damage_reduction_pct", 0.0)) if damage_reduction == 0.0 else damage_reduction
	var BS: Dictionary = cfg.get("boss_shield", {})
	shield_thresholds = []
	var typ := str(lvl.get("type", "normal"))
	if bool(BS.get("enabled", true)) and typ != "normal":
		shield_thresholds = lvl.get("shield_thresholds", BS.get("thresholds", [0.3, 0.6]))
		break_chain = int(BS.get("break_chain", {}).get(typ, 2))

func distance_name(d := "") -> String:
	var dist_key: String = d if d != "" else distance
	if I18n.current_locale == "zh_TW":
		return str(cfg.get("distances", {}).get("names", {}).get(dist_key, dist_key))
	var map := {
		"short": I18n.t("DIST_SHORT", "短程"),
		"mid": I18n.t("DIST_MID", "中程"),
		"long": I18n.t("DIST_LONG", "長程")
	}
	return str(map.get(dist_key, cfg.get("distances", {}).get("names", {}).get(dist_key, dist_key)))

func distance_multiplier(d := "") -> float:
	return float(cfg.get("distances", {}).get("points_multiplier", {}).get(d if d != "" else distance, 1.0))

## 短程 / 中程 / 長程. Saved as the last choice; re-derives the current level's count and limits.
func set_distance(d: String, persist := true) -> void:
	var order: Array = cfg.get("distances", {}).get("order", ["short", "mid", "long"])
	if not order.has(d):
		d = order[0]
	distance = d
	if persist:
		save.set_setting("distance", d)
		_persist_progress()
	if levels.size() > 0 and lvl.size() > 0:
		set_level(level_index)

# ---------------------------------------------------------------- build
func lane_x(i: int) -> float:
	return (i - (lane_count - 1) * 0.5) * lane_w

# Coordinates measured on the continuous 1536 × 1024 painting.
const STREET_VP := Vector2(773.0, 456.0)
const STREET_FOCAL_PX := 950.0
const STREET_CAMERA_HEIGHT := 3.55
const STREET_CAMERA_DISTANCE := 9.8
# 1:1 world meter scale keeps road, buildings, and stones perfectly synced without crowding.
const STREET_DISTANCE_SCALE := 1.0
const RUNNER_FOREGROUND_OFFSET := 1.8
const STREET_NEAR := 0.1

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CANVAS
	e.background_canvas_max_layer = -1
	env.environment = e
	add_child(env)
	bg_layer = CanvasLayer.new()
	bg_layer.layer = -5
	add_child(bg_layer)
	street_rect = TextureRect.new()
	street_rect.name = "NightRoad"
	street_rect.texture = Art.NIGHT_ROAD
	var street_motion := ShaderMaterial.new()
	street_motion.shader = preload("res://shaders/night_road_motion.gdshader")
	street_motion.set_shader_parameter("vanishing_px", STREET_VP)
	street_motion.set_shader_parameter("camera_height", STREET_CAMERA_HEIGHT)
	street_motion.set_shader_parameter("focal_px", STREET_FOCAL_PX)
	street_motion.set_shader_parameter("corridor", preload("res://art/stage/night_corridor.png"))
	street_motion.set_shader_parameter("sky_reveal", preload("res://art/stage/night_sky_reveal.png"))
	street_motion.set_shader_parameter("travel_m", 0.0)
	street_rect.material = street_motion
	street_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	street_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(street_rect)

	cyber_street.build(self, lane_w, Art.CYBER_FACADES, Art.CYBER_SIGNS, Art.CYBER_SAKURA)

	player = Node3D.new()
	add_child(player)
	player.add_child(_contact_shadow(Vector2(player_w * 1.65, 0.83)))
	player_mesh = MeshInstance3D.new()
	player.add_child(player_mesh)
	runner = RunnerSprite.new()
	player_mesh.add_child(runner)

	runner_trail = CPUParticles3D.new()
	runner_trail.name = "RunnerTrail"
	var trail_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for ty in 16:
		for tx in 16:
			var dist_c := Vector2(tx - 7.5, ty - 7.5).length() / 7.5
			var alpha_c := clampf(1.0 - dist_c, 0.0, 1.0)
			trail_img.set_pixel(tx, ty, Color(1.0, 1.0, 1.0, alpha_c * alpha_c))
	var trail_quad := QuadMesh.new()
	trail_quad.size = Vector2(0.18, 0.18)
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	trail_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.albedo_texture = ImageTexture.create_from_image(trail_img)
	trail_quad.material = trail_mat
	runner_trail.mesh = trail_quad
	runner_trail.amount = 20
	runner_trail.lifetime = 0.26
	runner_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	runner_trail.emission_box_extents = Vector3(0.24, 0.08, 0.06)
	runner_trail.direction = Vector3(0.0, 0.25, 1.0)
	runner_trail.spread = 18.0
	runner_trail.gravity = Vector3.ZERO
	runner_trail.initial_velocity_min = 1.6
	runner_trail.initial_velocity_max = 3.2
	runner_trail.color = Color(0.22, 0.94, 1.0, 0.65)
	runner_trail.position = Vector3(0.0, 0.14, 0.26)
	runner_trail.emitting = false
	player.add_child(runner_trail)

	boss_shield_mesh = MeshInstance3D.new()
	boss_shield_mesh.name = "BossShieldBarrier"
	var bsm := QuadMesh.new()
	bsm.size = Vector2(lane_w * 2.85, 2.15)
	boss_shield_mat = ShaderMaterial.new()
	boss_shield_mat.shader = preload("res://shaders/boss_shield.gdshader")
	boss_shield_mat.set_shader_parameter("damage_ratio", 0.0)
	boss_shield_mat.set_shader_parameter("pulse", 0.7)
	boss_shield_mesh.mesh = bsm
	boss_shield_mesh.material_override = boss_shield_mat
	boss_shield_mesh.visible = false
	add_child(boss_shield_mesh)

	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(cam)
	_layout_street()

	fx_layer = CanvasLayer.new()
	fx_layer.layer = 0
	add_child(fx_layer)

	speedlines_mat = ShaderMaterial.new()
	speedlines_mat.shader = preload("res://shaders/speedlines.gdshader")
	speedlines_mat.set_shader_parameter("intensity", 0.0)
	speedlines_mat.set_shader_parameter("inner_radius", 0.36)
	speedlines_mat.set_shader_parameter("outer_radius", 0.82)
	speedlines_mat.set_shader_parameter("line_density", 180.0)
	speedlines_rect = ColorRect.new()
	speedlines_rect.name = "SpeedLines"
	speedlines_rect.material = speedlines_mat
	speedlines_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speedlines_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_layer.add_child(speedlines_rect)

	petals = CPUParticles2D.new()
	petals.name = "SakuraPetals"
	var petal_img := Image.create(12, 8, false, Image.FORMAT_RGBA8)
	for py in 8:
		for px_i in 12:
			var dx := (float(px_i) - 5.5) / 5.5
			var dy := (float(py) - 3.5) / 3.5
			if dx * dx + dy * dy <= 1.0:
				petal_img.set_pixel(px_i, py, Color(1.0, 0.68, 0.88, 0.78))
	petals.texture = ImageTexture.create_from_image(petal_img)
	petals.amount = 10
	petals.lifetime = 6.5
	petals.preprocess = 3.0
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(960, 40)
	petals.position = Vector2(540, -20)
	petals.direction = Vector2(0.28, 1.0)
	petals.spread = 24.0
	petals.gravity = Vector2(8, 22)
	petals.initial_velocity_min = 30.0
	petals.initial_velocity_max = 65.0
	petals.angular_velocity_min = -95.0
	petals.angular_velocity_max = 95.0
	petals.scale_amount_min = 0.7
	petals.scale_amount_max = 1.4
	fx_layer.add_child(petals)

	hit_flash = ColorRect.new()
	hit_flash.name = "HitFlash"
	hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit_flash.color = Color.TRANSPARENT
	fx_layer.add_child(hit_flash)

func _contact_shadow(extent: Vector2) -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = extent
	shadow.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/night_contact.gdshader")
	shadow.material_override = mat
	return shadow

func _layout_street() -> float:
	var view := get_viewport().get_visible_rect().size
	var art_size := Art.NIGHT_ROAD.get_size()
	var usable_width := 2.0 * minf(STREET_VP.x, art_size.x - STREET_VP.x)
	var art_scale := maxf(view.x / usable_width, view.y / art_size.y)
	var horizon := Vector2(view.x * 0.5, view.y * 0.5 + (STREET_VP.y - art_size.y * 0.5) * art_scale)
	street_rect.size = art_size * art_scale
	street_rect.position = horizon - STREET_VP * art_scale
	var near_pixel := STREET_NEAR / (STREET_FOCAL_PX * art_scale)
	cam.set_frustum(view.y * near_pixel, Vector2(0.0, (horizon.y - view.y * 0.5) * near_pixel), STREET_NEAR, 240.0)
	return art_scale

func _label(size: int, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> Label:
	return UiTheme.label(hud, size, align, font)

## Base canvas is 1080x1920 (art spec). Offsets/fonts written for the old 720-wide layout are scaled by UI.
const UI := 1.5
static func _place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	UiTheme.place(c, al, at, ar, ab, ol, ot, o_r, ob)

## Offsets in real canvas pixels (no UI scaling).
static func _place_px(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	UiTheme.place_px(c, al, at, ar, ab, ol, ot, o_r, ob)

## Computes safe area insets {left, top, right, bottom} in canvas coordinates.
func get_safe_insets() -> Dictionary:
	return UiTheme.get_safe_insets(safe_area_rect_override, get_viewport())

var last_focus_sfx_msec: int = 0

func _on_button_focus() -> void:
	var now := Time.get_ticks_msec()
	if now - last_focus_sfx_msec < 60:
		return
	last_focus_sfx_msec = now
	sfx("focus", 1.0, -10.0)

func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", Assets.FONT_HUD)
	b.add_theme_font_size_override("font_size", int(36 * UI))
	b.custom_minimum_size = Vector2(180, 72) * UI
	b.pressed.connect(func(): sfx("tap", 1.0, -8.0))
	b.focus_entered.connect(_on_button_focus)
	b.mouse_entered.connect(func():
		if current_input_device == "keyboard" and not b.has_focus():
			_on_button_focus()
	)
	return b

## The rectangular text surfaces use native styling and shared semantic states.
func _surface(fill: Color, edge := Color.TRANSPARENT, padding := 12.0, radius := 12) -> StyleBoxFlat:
	return UiTheme.surface(fill, edge, padding, radius)

func _paper_style(padding: float) -> StyleBox:
	return UiTheme.paper_style(padding)

func _control_style(variant: String, content_l := -1.0) -> StyleBox:
	return UiTheme.control_style(variant, content_l)

func _style_button(b: Button, prefix: String, content_l := -1.0) -> void:
	UiTheme.style_button(b, prefix, content_l)

func _ink(l: Control) -> void:
	UiTheme.ink(l)

func _panel_center(paper := true) -> Array:
	return UiTheme.panel_center(hud, paper)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	menu_shade = ColorRect.new()
	menu_shade.color = Color(0.027, 0.039, 0.07, 0.46)
	menu_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(menu_shade)
	menu_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	lbl_time = _label(26)
	lbl_count = _label(26)
	lbl_hp = _label(26)
	lbl_shield = _label(24, HORIZONTAL_ALIGNMENT_RIGHT)
	lbl_boss = _label(23)
	lbl_combo = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	timer_panel = lbl_time
	combo_badge = lbl_combo
	shield_box = lbl_boss
	lbl_time.add_theme_stylebox_override("normal", UiTheme.stat_pill_style(56.0, 14.0, 2.0))
	lbl_count.add_theme_stylebox_override("normal", UiTheme.stat_pill_style(56.0, 14.0, 2.0))
	lbl_boss.add_theme_stylebox_override("normal", UiTheme.stat_pill_style(16.0, 12.0, 2.0))
	lbl_combo.add_theme_stylebox_override("normal", UiTheme.stat_pill_style(16.0, 14.0, 2.0))

	var time_icon := TextureRect.new()
	time_icon.texture = UiTheme.TEX_ICON_CLOCK
	time_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	time_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	time_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_time.add_child(time_icon)
	_place_px(time_icon, 0, 0.08, 0, 0.92, 6, 0, 50, 0)

	var count_icon := TextureRect.new()
	count_icon.texture = UiTheme.TEX_ICON_TARGET
	count_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	count_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	count_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_count.add_child(count_icon)
	_place_px(count_icon, 0, 0.08, 0, 0.92, 6, 0, 50, 0)

	hearts_box = Control.new()
	hearts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hearts_box)
	var hp_panel := Panel.new()
	hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_panel.add_theme_stylebox_override("panel", UiTheme.stat_pill_style(8.0, 8.0, 2.0))
	hearts_box.add_child(hp_panel)
	_place_px(hp_panel, 0, 0, 1, 1, 0, 0, 0, 0)

	hp_badge_lbl = Label.new()
	hp_badge_lbl.text = "HP"
	hp_badge_lbl.add_theme_font_override("font", Assets.FONT_HUD)
	hp_badge_lbl.add_theme_font_size_override("font_size", int(24 * UI))
	hp_badge_lbl.add_theme_color_override("font_color", Color("5ef2ff"))
	hp_badge_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 0.95))
	hp_badge_lbl.add_theme_constant_override("outline_size", 6)
	hp_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts_box.add_child(hp_badge_lbl)
	_place_px(hp_badge_lbl, 0.02, 0.04, 0.22, 0.64, 0, 0, 0, 0)

	var hp_chassis_rect := TextureRect.new()
	hp_chassis_rect.texture = UiTheme.TEX_HP_CHASSIS
	hp_chassis_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_chassis_rect.stretch_mode = TextureRect.STRETCH_SCALE
	hp_chassis_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts_box.add_child(hp_chassis_rect)
	_place_px(hp_chassis_rect, 0.21, 0.04, 0.98, 0.66, 0, 0, 0, 0)

	var hp_cells_rect := TextureRect.new()
	hp_cells_rect.texture = UiTheme.TEX_HP_CELLS
	hp_cells_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_cells_rect.stretch_mode = TextureRect.STRETCH_SCALE
	hp_cells_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_cells_mat = ShaderMaterial.new()
	hp_cells_mat.shader = preload("res://shaders/hp_cells.gdshader")
	hp_cells_rect.material = hp_cells_mat
	hearts_box.add_child(hp_cells_rect)
	_place_px(hp_cells_rect, 0.21, 0.04, 0.98, 0.66, 0, 0, 0, 0)

	for text in [lbl_hp, lbl_shield]:
		text.reparent(hearts_box, false)
	_place_px(lbl_hp, 0.04, 0.62, 0.76, 0.98, 0, 0, 0, 0)
	_place_px(lbl_shield, 0.74, 0.62, 0.96, 0.98, 0, 0, 0, 0)
	hp_chunk = ColorRect.new()
	hp_chunk.color = Color(1.0, 0.4, 0.6, 0.0)
	hp_fill = ColorRect.new()
	hp_fill.color = Color(0.18, 0.93, 1.0, 0.0)
	for bar in [hp_chunk, hp_fill]:
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hearts_box.add_child(bar)
		_place_px(bar, 0, 0.85, 0, 0.96, 0, 0, 0, 0)
	for label in [lbl_time, lbl_count, lbl_hp, lbl_shield, lbl_boss, lbl_combo]:
		_ink(label)
		label.add_theme_color_override("font_color", INK)
	lbl_combo.add_theme_color_override("font_color", AMBER)

	lbl_speed = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_ink(lbl_speed)
	speedo = Panel.new()
	speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speedo.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hud.add_child(speedo)
	var dial_bg := TextureRect.new()
	dial_bg.texture = UiTheme.TEX_SPEEDO_BG
	dial_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dial_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dial_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speedo.add_child(dial_bg)
	_place_px(dial_bg, 0, 0, 1, 1, -28, -22, 28, 16)
	var dial_arc := TextureRect.new()
	dial_arc.texture = UiTheme.TEX_SPEEDO_ARC
	dial_arc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dial_arc.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dial_arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speedo_arc_mat = ShaderMaterial.new()
	speedo_arc_mat.shader = preload("res://shaders/speedo_arc.gdshader")
	dial_arc.material = speedo_arc_mat
	speedo.add_child(dial_arc)
	_place_px(dial_arc, 0, 0, 1, 1, -28, -22, 28, 16)
	speed_fill = ColorRect.new()
	speed_fill.color = Color(0.14, 0.82, 1.0, 0.24)
	speed_fill.visible = false
	speed_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speedo.add_child(speed_fill)
	_place_px(speed_fill, 0, 0.78, 0, 1, 6, 0, 6, -4)
	lbl_speed.reparent(speedo, false)
	_place_px(lbl_speed, 0.08, 0.28, 0.92, 0.86, 0, 0, 0, 0)

	lbl_notice = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_float = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_float.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	judge = _label(40, HORIZONTAL_ALIGNMENT_CENTER)
	judge.modulate.a = 0.0
	go_box = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	go_box.text = "GO"
	go_box.modulate.a = 0.0
	for label in [lbl_notice, lbl_float, judge, go_box]:
		_ink(label)

	lbl_listen = _label(25, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_hint = _label(49, HORIZONTAL_ALIGNMENT_CENTER, Assets.FONT_HUD)
	for label in [lbl_listen, lbl_hint]:
		_ink(label)
	lbl_hint.add_theme_stylebox_override("normal", UiTheme.cue_card_style())
	lbl_listen.add_theme_color_override("font_color", Color("36ecff"))
	lbl_listen.add_theme_stylebox_override("normal", UiTheme.listen_pill_style())
	lbl_dash_ready = _label(18, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_dash_ready.add_theme_color_override("font_color", UiTheme.SIGN_PAPER)
	lbl_dash_ready.add_theme_stylebox_override("normal", UiTheme.sign_style(UiTheme.SIGN_INK, UiTheme.SIGN_ACCENT))
	route_progress = ProgressBar.new()
	route_progress.show_percentage = false
	route_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route_progress.add_theme_stylebox_override("background", UiTheme.sign_style(Color("2e464a")))
	route_progress.add_theme_stylebox_override("fill", UiTheme.sign_style(UiTheme.SIGN_ACCENT))
	lbl_count.add_child(route_progress)
	_place_px(route_progress, 0, 1, 1, 1, 0, -4, 0, 0)

	var ready := _panel_center()
	ready_box = ready[0]
	ready_title = _label(38, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_center = _label(26, HORIZONTAL_ALIGNMENT_LEFT)
	ready_knowledge = _label(23, HORIZONTAL_ALIGNMENT_LEFT)
	for label in [ready_title, lbl_center, ready_knowledge]:
		label.reparent(ready[1], false)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ink(label)
	ready_title.add_theme_color_override("font_color", AMBER)
	ready_knowledge.add_theme_color_override("font_color", MUTED)
	ready_box.hide()

	lbl_dev = _label(22, HORIZONTAL_ALIGNMENT_LEFT, Assets.FONT_UI)
	_place(lbl_dev, 1, 0, 1, 0, -340, 300, -10, 600)
	lbl_dev.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	btn_brake = _touch_button("煞車", 28, "btn_brake")
	btn_accel = _touch_button("加速", 28, "btn_accel")
	btn_pause = _touch_button("暫停", 28, "btn_pause")
	btn_voice = _touch_button("重播", 28, "btn_secondary")
	btn_lock = _touch_button("鎖定", 26, "btn_lock")
	lbl_lock_kmh = Label.new()
	lbl_lock_kmh.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_lock_kmh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_lock_kmh.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_lock_kmh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink(lbl_lock_kmh)
	btn_lock.add_child(lbl_lock_kmh)
	_place_px(lbl_lock_kmh, 0.64, 0, 0.97, 1, 0, 0, 0, 0)
	lbl_badge_brake = _create_pad_badge(btn_brake, "B", "S", MUTED)
	lbl_badge_accel = _create_pad_badge(btn_accel, "A", "W", MUTED)
	lbl_badge_voice = _create_pad_badge(btn_voice, "Y", "E", MUTED)
	lbl_badge_lock = _create_pad_badge(btn_lock, "X", "F", MUTED)
	for badge in [lbl_badge_brake, lbl_badge_accel, lbl_badge_voice, lbl_badge_lock]:
		_place_px(badge, 0.05, 0, 0.23, 1, 0, 0, 0, 0)
	for button in [btn_accel, btn_brake, btn_voice]:
		_place_px(button.get_child(0), 0.24, 0, 0.96, 1, 0, 0, 0, 0)
	_place_px(btn_lock.get_child(0), 0.24, 0, 0.64, 1, 0, 0, 0, 0)

	pad_bar = _label(17, HORIZONTAL_ALIGNMENT_CENTER)
	pad_bar.name = "PadBar"
	_ink(pad_bar)
	pad_bar.hide()
	_layout_touch()
	get_viewport().size_changed.connect(_layout_touch)
	# pause menu
	var pm := _panel_center()
	pause_box = pm[0]
	var pt := Label.new()
	lbl_pause_title = pt
	pt.text = "暫停"
	pt.add_theme_font_override("font", Assets.FONT_HUD)
	pt.add_theme_font_size_override("font_size", int(48 * UI))
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_color_override("font_color", AMBER)
	pt.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 0.95))
	pt.add_theme_constant_override("outline_size", 6)
	pm[1].add_child(pt)
	btn_resume = _button("繼續"); btn_restart = _button("重來"); btn_quit = _button("回選關")
	btn_mode_pause = _button("")
	btn_mode_pause.visible = false
	pm[1].add_child(btn_mode_pause) # kept for automated tests / backward compatibility

	var mode_hbox := HBoxContainer.new()
	mode_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_hbox.add_theme_constant_override("separation", 12)
	mode_hbox.custom_minimum_size = Vector2.ZERO

	btn_mode_pause_race = Button.new()
	btn_mode_pause_race.text = "賽車 (按住)"
	btn_mode_pause_race.add_theme_font_override("font", Assets.FONT_HUD)
	btn_mode_pause_race.add_theme_font_size_override("font_size", 30)
	btn_mode_pause_race.custom_minimum_size = Vector2(284, 84)

	btn_mode_pause_step = Button.new()
	btn_mode_pause_step.text = "點放 ±5"
	btn_mode_pause_step.add_theme_font_override("font", Assets.FONT_HUD)
	btn_mode_pause_step.add_theme_font_size_override("font_size", 30)
	btn_mode_pause_step.custom_minimum_size = Vector2(284, 84)
	for button in [btn_mode_pause_race, btn_mode_pause_step]:
		button.pressed.connect(func(): sfx("tap", 1.0, -8.0))
		button.focus_entered.connect(_on_button_focus)

	var pause_mode_choices := ButtonGroup.new()
	for b in [btn_mode_pause_race, btn_mode_pause_step]:
		b.toggle_mode = true
		b.button_group = pause_mode_choices
		mode_hbox.add_child(b)

	_style_button(btn_resume, "btn_continue")
	_style_button(btn_restart, "btn_restart")
	_style_button(btn_quit, "btn_stage_select")

	pm[1].add_child(mode_hbox)
	for b in [btn_quit, btn_restart, btn_resume]:   # continue at the bottom (thumb zone)
		b.add_theme_font_size_override("font_size", 42)
		pm[1].add_child(b)
	btn_resume.pressed.connect(resume)
	btn_restart.pressed.connect(func(): reset_run())
	btn_quit.pressed.connect(leave_run)
	btn_mode_pause.pressed.connect(func(): set_speed_mode("step" if speed_mode == "race" else "race"))
	btn_mode_pause_race.pressed.connect(func():
		if speed_mode != "race": set_speed_mode("race"))
	btn_mode_pause_step.pressed.connect(func():
		if speed_mode != "step": set_speed_mode("step"))
	pause_box.visible = false
	# settings
	var st := _panel_center()
	settings_box = st[0]
	st[1].add_theme_constant_override("separation", 10)

	var pc_set := settings_box.get_child(0) as PanelContainer
	if pc_set != null:
		pc_set.add_theme_stylebox_override("panel", _paper_style(22.0))

	lbl_settings_mode = Label.new()
	lbl_settings_mode.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_settings_mode.add_theme_font_size_override("font_size", int(36 * UI))
	lbl_settings_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink(lbl_settings_mode)
	st[1].add_child(lbl_settings_mode)

	btn_mode_race = _button("賽車模式")
	btn_mode_step = _button("點放模式")
	btn_vol_bgm = _button("")
	btn_vol_sfx = _button("")
	btn_vol_voice = _button("")
	btn_settings_back = _button("返回確認")

	# Category 1: Control Mode Card
	var mode_card := PanelContainer.new()
	mode_card.add_theme_stylebox_override("panel", UiTheme.card_style(AMBER, false, 12.0, 10.0))
	st[1].add_child(mode_card)

	var mode_vb := VBoxContainer.new()
	mode_vb.add_theme_constant_override("separation", 6)
	mode_card.add_child(mode_vb)

	var lbl_mode_head := Label.new()
	lbl_mode_head.text = "【 操控方案 CONTROL MODE 】"
	lbl_mode_head.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_mode_head.add_theme_font_size_override("font_size", int(14 * UI))
	lbl_mode_head.add_theme_color_override("font_color", AMBER)
	mode_vb.add_child(lbl_mode_head)

	var mode_choices := ButtonGroup.new()
	for b in [btn_mode_race, btn_mode_step]:
		b.custom_minimum_size = Vector2(560, 72) * UI
		b.add_theme_font_size_override("font_size", int(24 * UI))
		b.toggle_mode = true
		b.button_group = mode_choices
		_style_button(b, "btn_primary")
		mode_vb.add_child(b)

	# Category 2: Audio Volume Card
	var vol_card := PanelContainer.new()
	vol_card.add_theme_stylebox_override("panel", UiTheme.card_style(Color(0.3, 0.95, 0.6), false, 12.0, 10.0))
	st[1].add_child(vol_card)

	var vol_vb := VBoxContainer.new()
	vol_vb.add_theme_constant_override("separation", 6)
	vol_card.add_child(vol_vb)

	lbl_vol_head = Label.new()
	lbl_vol_head.text = I18n.t("SET_VOL_HEAD", "音量")
	lbl_vol_head.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_vol_head.add_theme_font_size_override("font_size", int(14 * UI))
	lbl_vol_head.add_theme_color_override("font_color", Color(0.3, 0.95, 0.6))
	vol_vb.add_child(lbl_vol_head)

	var vol_hbox := HBoxContainer.new()
	vol_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vol_hbox.add_theme_constant_override("separation", 8)
	vol_vb.add_child(vol_hbox)
	for b in [btn_vol_bgm, btn_vol_sfx, btn_vol_voice]:
		b.custom_minimum_size = Vector2(180, 72) * UI
		b.add_theme_font_size_override("font_size", int(20 * UI))
		_style_button(b, "btn_secondary")
		vol_hbox.add_child(b)

	# Category 3: System Preferences Card
	var opt_card := PanelContainer.new()
	opt_card.add_theme_stylebox_override("panel", UiTheme.card_style(Color(0.85, 0.5, 1.0), false, 12.0, 10.0))
	st[1].add_child(opt_card)

	var opt_vb := VBoxContainer.new()
	opt_vb.add_theme_constant_override("separation", 6)
	opt_card.add_child(opt_vb)

	lbl_opt_head = Label.new()
	lbl_opt_head.text = I18n.t("SET_OPT_HEAD", "偏好")
	lbl_opt_head.add_theme_font_override("font", Assets.FONT_HUD)
	lbl_opt_head.add_theme_font_size_override("font_size", int(14 * UI))
	lbl_opt_head.add_theme_color_override("font_color", Color(0.85, 0.5, 1.0))
	opt_vb.add_child(lbl_opt_head)

	var opt_hbox := HBoxContainer.new()
	opt_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	opt_hbox.add_theme_constant_override("separation", 8)
	opt_vb.add_child(opt_hbox)

	btn_lang = _button("語言")
	btn_lang.custom_minimum_size = Vector2(180, 72) * UI
	btn_lang.add_theme_font_size_override("font_size", int(20 * UI))
	_style_button(btn_lang, "btn_secondary")
	opt_hbox.add_child(btn_lang)

	btn_vibration = _button("震動")
	btn_vibration.custom_minimum_size = Vector2(180, 72) * UI
	btn_vibration.add_theme_font_size_override("font_size", int(20 * UI))
	_style_button(btn_vibration, "btn_secondary")
	opt_hbox.add_child(btn_vibration)

	btn_hit_pitch = _button("")
	btn_hit_pitch.custom_minimum_size = Vector2(180, 72) * UI
	btn_hit_pitch.add_theme_font_size_override("font_size", int(20 * UI))
	_style_button(btn_hit_pitch, "btn_secondary")
	opt_hbox.add_child(btn_hit_pitch)

	var assist_hbox := HBoxContainer.new()
	assist_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	assist_hbox.add_theme_constant_override("separation", 8)
	opt_vb.add_child(assist_hbox)
	btn_motion = _button("")
	btn_show_kana = _button("")
	btn_assist_power = _button("")
	for button in [btn_motion, btn_show_kana, btn_assist_power]:
		button.custom_minimum_size = Vector2(180, 72) * UI
		button.add_theme_font_size_override("font_size", int(18 * UI))
		_style_button(button, "btn_secondary")
		assist_hbox.add_child(button)
	btn_motion.pressed.connect(func():
		save.set_setting("reduced_motion", not _reduced_motion())
		_persist_progress()
		_update_assist_buttons()
	)
	btn_show_kana.pressed.connect(func():
		save.set_setting("show_kana", not _show_kana_assist())
		_persist_progress()
		_update_assist_buttons()
	)
	btn_assist_power.pressed.connect(func():
		save.set_setting("assist_power", not _power_assist())
		if not _power_assist():
			set_max_hp_bonus(0, false)
			set_damage_reduction(0.0)
			shield = 0
			_emit_hp()
		_persist_progress()
		_apply_upgrades_from_save()
		_update_assist_buttons()
	)

	btn_settings_back.custom_minimum_size = Vector2(560, 76) * UI
	btn_settings_back.add_theme_font_size_override("font_size", int(26 * UI))
	_style_button(btn_settings_back, "btn_secondary")
	st[1].add_child(btn_settings_back)

	btn_mode_race.pressed.connect(func(): set_speed_mode("race"))
	btn_mode_step.pressed.connect(func(): set_speed_mode("step"))
	btn_vol_bgm.pressed.connect(func(): _cycle_vol("vol_bgm", 0.8))
	btn_vol_sfx.pressed.connect(func(): _cycle_vol("vol_sfx", 1.0))
	btn_vol_voice.pressed.connect(func(): _cycle_vol("vol_voice", 1.0))
	btn_lang.pressed.connect(func():
		var next_loc := I18n.cycle_locale()
		set_language(next_loc, true)
	)
	btn_vibration.pressed.connect(func():
		vibration_enabled = not vibration_enabled
		save.set_setting("vibration", vibration_enabled)
		_persist_progress()
		_update_vibration_button()
		if vibration_enabled:
			rumble(0.4, 0.4, 0.15)
	)
	btn_hit_pitch.pressed.connect(func():
		var modes := ["pentatonic", "random", "fixed"]
		var cur := str(save.get_setting("hit_pitch_mode", "pentatonic"))
		var next_idx := (modes.find(cur) + 1) % modes.size()
		var next_mode: String = modes[next_idx]
		save.set_setting("hit_pitch_mode", next_mode)
		_persist_progress()
		_update_hit_pitch_button()
		if next_mode == "pentatonic":
			sfx("shatter", 1.25992, 2.0)
			sfx("focus", 1.25, -2.0)
		elif next_mode == "random":
			sfx("shatter", 1.05, 2.0)
		else:
			sfx("shatter", 1.0, 2.0)
	)
	btn_settings_back.pressed.connect(hide_settings)
	_update_vol_buttons()
	_update_vibration_button()
	_update_hit_pitch_button()
	_update_assist_buttons()
	_wire_settings_focus()
	settings_box.visible = false
	_build_results()
	# level select
	var sp := _panel_center(false)
	select_box = sp[0]
	select_list = sp[1]
	select_box.visible = false
	get_viewport().size_changed.connect(_layout_select_scroll)
	_build_shop()
	_build_achievements()
	_build_endless()
	_build_chart()
	_build_achievement_toast()
	_build_title()
	_build_transitions()
	_layout_menus()
	get_viewport().size_changed.connect(_layout_menus)

func _layout_menus() -> void:
	var view := get_viewport().get_visible_rect().size
	var short_side := minf(view.x, view.y)
	var height := short_side * 0.115
	var wide := view.x >= view.y * 1.25
	var inset := get_safe_insets()
	var pause_w := short_side * (0.42 if wide else 0.71)
	var pause_left: float = float(inset.left) + short_side * 0.039 if wide else view.x * 0.5 - (pause_w + 64.0) * 0.5
	var pause_top: float = float(inset.top) + (view.y * 0.16 if wide else short_side * 0.075)
	_place_px(pause_box, 0, 0, 0, 0, pause_left, pause_top, pause_left + pause_w + 64.0, pause_top)
	lbl_pause_title.add_theme_font_size_override("font_size", roundi(short_side * 0.064))
	for button in [btn_resume, btn_restart, btn_quit]:
		button.custom_minimum_size = Vector2(pause_w, height)
		button.add_theme_font_size_override("font_size", roundi(short_side * 0.041))
	for button in [btn_mode_pause_race, btn_mode_pause_step]:
		button.custom_minimum_size = Vector2((pause_w - 12.0) * 0.5, height)
		button.add_theme_font_size_override("font_size", roundi(short_side * 0.030))
	lbl_settings_mode.add_theme_font_size_override("font_size", roundi(short_side * 0.06))
	for button in [btn_mode_race, btn_mode_step, btn_settings_back]:
		button.custom_minimum_size = Vector2(short_side * 0.88, height)
		button.add_theme_font_size_override("font_size", roundi(short_side * 0.042))
	var opt_w := (short_side * 0.88 - 16.0) / 3.0
	for button in [btn_lang, btn_vibration, btn_hit_pitch, btn_motion, btn_show_kana, btn_assist_power]:
		if button != null and is_instance_valid(button):
			button.custom_minimum_size = Vector2(opt_w, height)
			button.add_theme_font_size_override("font_size", roundi(short_side * 0.026))
	for button in [btn_vol_bgm, btn_vol_sfx, btn_vol_voice]:
		button.custom_minimum_size = Vector2(short_side * 0.28, height)
		button.add_theme_font_size_override("font_size", roundi(short_side * 0.034))
	if title_box != null:
		title.layout(view, inset)

func _result_label(text: String, font_size: int) -> Label:
	return UiTheme.result_label(text, font_size)

func _make_result_stat(title_text: String, accent := UiTheme.CYAN, show_divider := true) -> Array:
	return UiTheme.make_result_stat(title_text, accent, show_divider)

func _build_results() -> void:
	results.build()

func _layout_result_cards() -> void:
	results.layout_cards()

func _touch_button(text: String, size: int, art: String) -> Panel:
	return UiTheme.touch_button(hud, text, size, art)

func _create_pad_badge(parent: Control, pad_text: String, kb_text: String, col: Color) -> Label:
	return UiTheme.create_pad_badge(parent, pad_text, kb_text, col, current_input_device)

## Pressed art while held (lock: on / off). No modulate glow.
func _set_btn_lit(p: Panel, lit: bool) -> void:
	UiTheme.set_btn_lit(p, lit)

# ---------------------------------------------------------------- HP
## Upgrade hook: extra max HP (value). refill = also fill to the new max.
func set_max_hp_bonus(bonus: int, refill := true) -> void:
	max_hp_bonus = maxi(0, bonus)
	set_max_hp(base_max_hp + max_hp_bonus, refill)

func set_max_hp(n: int, refill := false) -> void:
	max_hp = maxi(1, n)
	hp = max_hp if refill else mini(hp, max_hp)
	hp_delayed = minf(hp_delayed, float(max_hp)) if not refill else float(hp)
	_emit_hp()

## Upgrade hook: percent of every hit that is ignored (clamped 0..90).
func set_damage_reduction(pct: float) -> void:
	damage_reduction = clampf(pct, 0.0, 90.0)

## Charm hook: each shield point blocks one whole future hit.
func add_shield(n := 1) -> void:
	shield = maxi(0, shield + n)
	_emit_hp()

## Heal hook (value), capped at max_hp.
func heal(n := 10) -> void:
	hp = mini(max_hp, hp + maxi(0, n))
	hp_delayed = maxf(hp_delayed, float(hp))
	_emit_hp()

## Damage after reduction (rounded, at least 1 if raw > 0).
func damage_after_reduction(n: int) -> int:
	if n <= 0:
		return 0
	return maxi(1, int(round(n * (1.0 - damage_reduction / 100.0))))

## Applies damage. Returns true if HP was actually lost. Ends the run at 0.
func take_damage(n := 35) -> bool:
	if n <= 0:
		return false
	if shield > 0:
		shield -= 1
		damaged.emit(0, true)
		_emit_hp()
		_hearts_fx(Color(0.6, 0.85, 1.0))
		return false
	var d := damage_after_reduction(n)
	hp = maxi(0, hp - d)
	hp_delay_wait = bar_wait_s
	damaged.emit(d, false)
	_emit_hp()
	_hearts_fx(Color(1.0, 0.25, 0.25))
	if hp <= 0 and state == State.RUNNING:
		_finish(false, "hp_out")
	return true

func _emit_hp() -> void:
	_refresh_hp_bar()
	hp_changed.emit(hp, max_hp, shield)

func _refresh_hp_bar() -> void:
	if hearts_box == null:
		return
	var width := hearts_box.size.x
	var hp_ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	var delay_ratio := clampf(hp_delayed / float(max_hp), 0.0, 1.0)
	hp_fill.offset_right = width * hp_ratio
	hp_chunk.offset_right = width * delay_ratio
	hp_fill.visible = hp > 0
	lbl_hp.text = "HP  %d / %d" % [hp, max_hp]
	var low_hp := hp_ratio <= 0.25
	hp_fill.color = Color(1.0, 0.30, 0.48, 0.0) if low_hp else Color(0.18, 0.93, 1.0, 0.0)
	if hp_cells_mat != null:
		hp_cells_mat.set_shader_parameter("hp_ratio", hp_ratio)
		hp_cells_mat.set_shader_parameter("delay_ratio", delay_ratio)
		hp_cells_mat.set_shader_parameter("fill_color", Color("ff5c7c") if low_hp else Color.WHITE)
	lbl_shield.text = ("盾%d" % shield) if shield > 0 else ""

## Flash + shake of the HP widget only (never the camera / screen).
func _hearts_fx(col: Color) -> void:
	if hearts_box == null:
		return
	if hp_flash_tween != null:
		hp_flash_tween.kill()
	if hp_shake_tween != null:
		hp_shake_tween.kill()
	_set_hp_shake(0.0)
	hearts_box.modulate = col * 1.6
	hp_flash_tween = create_tween()
	hp_flash_tween.tween_property(hearts_box, "modulate", Color.WHITE, 0.4)
	hp_shake_tween = create_tween()
	var previous := 0.0
	for d in [10.0, -8.0, 6.0, -4.0, 0.0]:
		hp_shake_tween.tween_method(_set_hp_shake, previous, d, 0.04)
		previous = d

func _set_hp_shake(offset: float) -> void:
	hearts_box.position.x += offset - hp_shake_offset
	hp_shake_offset = offset

## Subtle green pulse on HP text when naturally recovering HP on a correct hit.
func _hp_regen_pulse() -> void:
	if lbl_hp == null:
		return
	if hp_heal_tween != null and hp_heal_tween.is_valid():
		hp_heal_tween.kill()
	if _reduced_motion():
		lbl_hp.add_theme_color_override("font_color", INK)
		return
	var pulse_col := Color(0.45, 1.0, 0.72)
	lbl_hp.add_theme_color_override("font_color", pulse_col)
	hp_heal_tween = create_tween()
	hp_heal_tween.tween_method(func(c: Color):
		if is_instance_valid(lbl_hp):
			lbl_hp.add_theme_color_override("font_color", c),
		pulse_col, INK, 0.28)

# ---------------------------------------------------------------- pause
func pause_game() -> void:
	if state != State.RUNNING:
		return
	state = State.PAUSED
	pause_count += 1
	_release_inputs()
	lbl_hint.visible = false
	voice.stream_paused = true
	music.stream_paused = true
	pause_box.visible = true
	_update_pad_bar()
	_update_title_prompts()
	_refresh_tutorial()
	btn_resume.grab_focus()

func resume() -> void:
	if state != State.PAUSED:
		return
	_release_inputs()
	pause_box.visible = false
	_update_pad_bar()
	_update_title_prompts()
	lbl_hint.visible = true
	voice.stream_paused = false
	music.stream_paused = false
	state = State.RUNNING
	_refresh_tutorial()

func _release_inputs() -> void:
	ctrl.release_all()
	accel_sources.clear()
	brake_sources.clear()
	touches.clear()
	joy_axis_x_steered = false
	stop_rumble()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if state == State.RUNNING:
			pause_game()
		else:
			_release_inputs()

func _setup_web_visibility() -> void:
	if not OS.has_feature("web"):
		return
	var doc = JavaScriptBridge.get_interface("document")
	if doc == null:
		return
	_js_visibility_cb = JavaScriptBridge.create_callback(_on_js_visibility)
	doc.addEventListener("visibilitychange", _js_visibility_cb)

func _on_js_visibility(_args) -> void:
	var doc = JavaScriptBridge.get_interface("document")
	if doc != null and doc.hidden:
		_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)

## Speed mode switch. Works mid-run (see SpeedController.set_mode) and is saved.
func set_speed_mode(m: String, persist := true) -> void:
	if m != "race" and m != "step":
		m = "race"
	speed_mode = m
	_release_inputs()
	ctrl.set_mode(m)
	if persist and is_drill:
		drill_speed_mode = m
	elif persist:
		save.set_setting("speed_mode", m)
		_persist_progress()
	_refresh_mode_buttons()

func mode_name(m := "") -> String:
	var sm: String = m if m != "" else speed_mode
	if sm == "step":
		return I18n.t("MODE_STEP_SHORT", "點放")
	return I18n.t("MODE_RACE_SHORT", "賽車")

func _refresh_mode_buttons() -> void:
	if btn_mode_pause == null:
		return
	btn_mode_pause.text = "模式：%s ⇄ %s" % [mode_name(), mode_name("race" if speed_mode == "step" else "step")]
	if btn_mode_pause_race != null and btn_mode_pause_step != null:
		_style_button(btn_mode_pause_race, "mode")
		_style_button(btn_mode_pause_step, "mode")
		(btn_mode_pause_race if speed_mode == "race" else btn_mode_pause_step).button_pressed = true
	(btn_mode_race if speed_mode == "race" else btn_mode_step).button_pressed = true
	lbl_settings_mode.text = I18n.t("SET_HEAD", "系統設定 · %s") % mode_name()
	if btn_mode_race != null:
		btn_mode_race.text = I18n.t("SET_RACE_ON", "賽車模式 · 已選用\n長按加速與煞車，可定速") if speed_mode == "race" else I18n.t("SET_RACE_OFF", "賽車模式\n長按加速與煞車，可定速")
	if btn_mode_step != null:
		btn_mode_step.text = I18n.t("SET_STEP_ON", "點放模式 · 已選用\n點一下增減 5 km/h") if speed_mode == "step" else I18n.t("SET_STEP_OFF", "點放模式\n點一下增減 5 km/h")
	_layout_select_scroll()

func show_settings() -> void:
	if title_box != null:
		title_box.visible = false
	select_box.visible = false
	settings_box.visible = true
	_refresh_mode_buttons()
	_update_vol_buttons()
	_update_vibration_button()
	_update_hit_pitch_button()
	_update_assist_buttons()
	if btn_lang != null:
		btn_lang.text = I18n.t("LANG_BUTTON_DYNAMIC", "語言\n%s") % I18n.LOCALE_NAMES.get(I18n.current_locale, I18n.current_locale)
	_wire_settings_focus()
	_update_pad_bar()
	_update_title_prompts()
	(btn_mode_step if speed_mode == "step" else btn_mode_race).grab_focus()

func set_language(loc: String, persist := true) -> void:
	I18n.set_locale(loc)
	if persist:
		save.set_setting("locale", loc)
		_persist_progress()
	if btn_lang != null:
		btn_lang.text = I18n.t("LANG_BUTTON_DYNAMIC", "語言\n%s") % I18n.LOCALE_NAMES.get(loc, loc)
	if lbl_vol_head != null:
		lbl_vol_head.text = I18n.t("SET_VOL_HEAD", "音量")
	if lbl_opt_head != null:
		lbl_opt_head.text = I18n.t("SET_OPT_HEAD", "偏好")
	if lbl_settings_mode != null:
		lbl_settings_mode.text = I18n.t("SET_HEAD", "系統設定 · %s") % mode_name()
	if btn_mode_race != null:
		btn_mode_race.text = I18n.t("SET_RACE_ON" if speed_mode == "race" else "SET_RACE_OFF", "")
	if btn_mode_step != null:
		btn_mode_step.text = I18n.t("SET_STEP_ON" if speed_mode == "step" else "SET_STEP_OFF", "")
	if btn_settings_back != null:
		btn_settings_back.text = I18n.t("BTN_SETTINGS_BACK", "返回確認")
	_update_vol_buttons()
	_update_vibration_button()
	_update_hit_pitch_button()
	_update_assist_buttons()
	_update_pad_bar()
	_update_title_prompts()
	# Pause menu
	if lbl_pause_title != null:
		lbl_pause_title.text = I18n.t("TITLE_PAUSE", "暫停")
	if btn_resume != null:
		btn_resume.text = I18n.t("BTN_RESUME", "繼續")
	if btn_restart != null:
		btn_restart.text = I18n.t("BTN_RESTART", "重來")
	if btn_quit != null:
		btn_quit.text = I18n.t("BTN_QUIT", "回選關")
	if btn_mode_pause_race != null:
		btn_mode_pause_race.text = I18n.t("MODE_PAUSE_RACE", "賽車 (按住)")
	if btn_mode_pause_step != null:
		btn_mode_pause_step.text = I18n.t("MODE_PAUSE_STEP", "點放 ±5")
	# In-game HUD touch buttons
	if lbl_listen != null:
		lbl_listen.text = I18n.t("HUD_LISTEN", "聽音")
	if btn_pause != null:
		btn_pause.get_child(0).text = I18n.t("TITLE_PAUSE", "暫停")
	if btn_accel != null and btn_accel.get_child_count() > 0:
		var la := btn_accel.get_child(0) as Label
		if la != null: la.text = I18n.t("HUD_ACCEL", "加速")
	if btn_brake != null and btn_brake.get_child_count() > 0:
		var lb := btn_brake.get_child(0) as Label
		if lb != null: lb.text = I18n.t("HUD_BRAKE", "煞車")
	if btn_lock != null and btn_lock.get_child_count() > 0:
		var ll := btn_lock.get_child(0) as Label
		if ll != null: ll.text = I18n.t("HUD_LOCK", "鎖定")
	if btn_voice != null and btn_voice.get_child_count() > 0:
		var lv := btn_voice.get_child(0) as Label
		if lv != null: lv.text = I18n.t("HUD_VOICE", "重播")
	# Level select / open submenus
	_refresh_mode_buttons()
	if select_box != null and select_box.visible:
		show_select()
	elif shop_box != null and shop_box.visible:
		_refresh_shop_ui()
	elif achievements_box != null and achievements_box.visible:
		_refresh_achievements_ui()
	elif endless_box != null and endless_box.visible:
		show_endless()

func hide_settings() -> void:
	settings_box.visible = false
	if state == State.TITLE:
		show_title()
	else:
		show_select()
		btn_settings.grab_focus()

func _update_vibration_button() -> void:
	if btn_vibration != null and is_instance_valid(btn_vibration):
		btn_vibration.text = I18n.t("VIB_ON" if vibration_enabled else "VIB_OFF", "")

func _update_hit_pitch_button() -> void:
	if btn_hit_pitch != null and is_instance_valid(btn_hit_pitch):
		var mode := str(save.get_setting("hit_pitch_mode", "pentatonic"))
		btn_hit_pitch.text = I18n.t("PITCH_" + mode.to_upper(), "")

func _update_assist_buttons() -> void:
	if btn_motion != null and is_instance_valid(btn_motion):
		btn_motion.text = I18n.t("MOTION_ON" if _reduced_motion() else "MOTION_OFF", "")
	if btn_show_kana != null and is_instance_valid(btn_show_kana):
		btn_show_kana.text = I18n.t("KANA_ON" if _show_kana_assist() else "KANA_OFF", "")
	if btn_assist_power != null and is_instance_valid(btn_assist_power):
		btn_assist_power.text = I18n.t("POWER_ON" if _power_assist() else "POWER_OFF", "")

func _wire_settings_focus() -> void:
	if btn_mode_race == null or btn_mode_step == null or btn_vol_bgm == null:
		return
	btn_mode_race.focus_neighbor_bottom = btn_mode_step.get_path()
	btn_mode_step.focus_neighbor_top = btn_mode_race.get_path()
	btn_mode_step.focus_neighbor_bottom = btn_vol_bgm.get_path()

	btn_vol_bgm.focus_neighbor_top = btn_mode_step.get_path()
	btn_vol_bgm.focus_neighbor_right = btn_vol_sfx.get_path()
	btn_vol_bgm.focus_neighbor_bottom = btn_lang.get_path()

	btn_vol_sfx.focus_neighbor_top = btn_mode_step.get_path()
	btn_vol_sfx.focus_neighbor_left = btn_vol_bgm.get_path()
	btn_vol_sfx.focus_neighbor_right = btn_vol_voice.get_path()
	btn_vol_sfx.focus_neighbor_bottom = btn_lang.get_path()

	btn_vol_voice.focus_neighbor_top = btn_mode_step.get_path()
	btn_vol_voice.focus_neighbor_left = btn_vol_sfx.get_path()
	btn_vol_voice.focus_neighbor_bottom = btn_vibration.get_path() if btn_vibration != null else btn_lang.get_path()

	if btn_lang != null:
		btn_lang.focus_neighbor_top = btn_vol_bgm.get_path()
		if btn_vibration != null:
			btn_lang.focus_neighbor_right = btn_vibration.get_path()
		btn_lang.focus_neighbor_bottom = btn_motion.get_path() if btn_motion != null else btn_settings_back.get_path()

	if btn_vibration != null:
		btn_vibration.focus_neighbor_top = btn_vol_voice.get_path()
		btn_vibration.focus_neighbor_left = btn_lang.get_path()
		if btn_hit_pitch != null:
			btn_vibration.focus_neighbor_right = btn_hit_pitch.get_path()
		btn_vibration.focus_neighbor_bottom = btn_show_kana.get_path() if btn_show_kana != null else btn_settings_back.get_path()

	if btn_hit_pitch != null:
		btn_hit_pitch.focus_neighbor_top = btn_vol_voice.get_path()
		btn_hit_pitch.focus_neighbor_left = btn_vibration.get_path()
		btn_hit_pitch.focus_neighbor_bottom = btn_motion.get_path() if btn_motion != null else btn_settings_back.get_path()

	if btn_motion != null:
		btn_motion.focus_neighbor_top = btn_lang.get_path()
		btn_motion.focus_neighbor_right = btn_show_kana.get_path()
		btn_motion.focus_neighbor_bottom = btn_settings_back.get_path()
	if btn_show_kana != null:
		btn_show_kana.focus_neighbor_top = btn_vibration.get_path()
		btn_show_kana.focus_neighbor_left = btn_motion.get_path()
		btn_show_kana.focus_neighbor_right = btn_assist_power.get_path()
		btn_show_kana.focus_neighbor_bottom = btn_settings_back.get_path()
	if btn_assist_power != null:
		btn_assist_power.focus_neighbor_top = btn_hit_pitch.get_path()
		btn_assist_power.focus_neighbor_left = btn_show_kana.get_path()
		btn_assist_power.focus_neighbor_bottom = btn_settings_back.get_path()

	if btn_settings_back != null:
		btn_settings_back.focus_neighbor_top = btn_motion.get_path() if btn_motion != null else btn_lang.get_path()

func rumble(weak := 0.4, strong := 0.4, duration := 0.2) -> void:
	AudioHelper.rumble(self, weak, strong, duration)

func stop_rumble() -> void:
	AudioHelper.stop_rumble(self)

func _set_input_device(device: String) -> void:
	if current_input_device != device:
		current_input_device = device
		_update_input_prompts()

func _update_input_prompts() -> void:
	for b in [lbl_badge_accel, lbl_badge_brake, lbl_badge_lock, lbl_badge_voice]:
		if b != null and is_instance_valid(b):
			b.text = b.get_meta("pad_text", "") if current_input_device == "joypad" else b.get_meta("kb_text", "")
			b.visible = current_input_device != "touch"
	_update_pad_bar()
	_update_title_prompts()
	if state == State.READY:
		var speed_help := ""
		if current_input_device == "joypad":
			if speed_mode == "step":
				var step := String.num(ctrl.step_size * 3.6, 2)
				speed_help = I18n.t("HUD_SPEED_HELP_STEP_PAD", "點加速 RT／A +%s／煞車 LT／B -%s km/h") % [step, step]
			else:
				speed_help = I18n.t("HUD_SPEED_HELP_RACE_PAD", "按住加速 RT／A・煞車 LT／B")
			lbl_center.text = I18n.t("HUD_CONTROLS_HELP_PAD", "%s\n左搖桿／十字鍵換線・Y 重播\n按 A 鍵或 RT 開始") % speed_help
		elif current_input_device == "touch":
			if speed_mode == "step":
				var step := String.num(ctrl.step_size * 3.6, 2)
				speed_help = I18n.t("HUD_SPEED_HELP_STEP_TOUCH", "點加速 +%s／煞車 -%s km/h") % [step, step]
			else:
				speed_help = I18n.t("HUD_SPEED_HELP_RACE_TOUCH", "按住加速／煞車")
			lbl_center.text = I18n.t("HUD_CONTROLS_HELP_TOUCH", "%s\n滑動換線・右上角重播\n點畫面開始") % speed_help
		else:
			if speed_mode == "step":
				var step := String.num(ctrl.step_size * 3.6, 2)
				speed_help = I18n.t("HUD_SPEED_HELP_STEP", "點加速 +%s／煞車 -%s km/h（W／S）") % [step, step]
			else:
				speed_help = I18n.t("HUD_SPEED_HELP_RACE", "按住加速／煞車（W／S）")
			lbl_center.text = I18n.t("HUD_CONTROLS_HELP", "%s\n滑動／← → 換線・E 重播\n點畫面或按空白鍵開始") % speed_help

func _update_pad_bar() -> void:
	if pad_bar == null or not is_instance_valid(pad_bar):
		return
	if current_input_device != "joypad":
		pad_bar.visible = false
		return
	pad_bar.visible = true
	if review_box != null and review_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_REVIEW", "[X/A/B] 選擇假名  [Y] 重播語音  [Back] 返回")
	elif results_box != null and results_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_RESULTS", "[A] 確認  [X] 重玩  [Y] 錯題練習  [B] 回選關")
	elif pause_box != null and pause_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_PAUSE", "[Start] 繼續  [X] 重來  [B] 回選關")
	elif settings_box != null and settings_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_SETTINGS", "[D-Pad] 移動  [A] 切換設定  [B] 返回選關")
	elif shop_box != null and shop_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_SHOP", "[D-Pad] 選擇商品  [A] 購買/裝備  [B] 返回選關")
	elif achievements_box != null and achievements_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_ACH", "[D-Pad] 瀏覽成就  [B] 返回選關")
	elif endless_box != null and endless_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_ENDLESS", "[A/Start] 出發挑戰！  [B] 返回選關")
	elif chart_box != null and chart_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_CHART", "[D-Pad] 移動  [A] 聽發音/勾選  [B] 返回")
	elif title_box != null and title_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_TITLE", "[A] 開始遊戲  [Y] 設定  [Back] 離開")
	elif select_box != null and select_box.visible:
		pad_bar.text = I18n.t("PAD_PROMPT_SELECT", "[D-Pad] 移動  [A] 開始  [LB/RB] 切換假名  [Y] 商城  [X] 成就  [Start] 極限")
	elif state == State.RUNNING:
		pad_bar.text = I18n.t("PAD_PROMPT_RUN", "[A/RT] 加速  [B/LT] 煞車  [X] 定速  [Y] 重播  [Start] 暫停")
	elif state == State.READY:
		pad_bar.text = I18n.t("PAD_PROMPT_READY", "[A/RT] 開始奔馳  [B] 回選關")
	else:
		pad_bar.visible = false

func _build_shop() -> void:
	shop.build()

func show_shop() -> void:
	shop.show()

func hide_shop() -> void:
	shop.hide()

func _apply_upgrades_from_save() -> void:
	shop.apply_upgrades()

func _refresh_shop_ui() -> void:
	shop.refresh()

func _build_achievements() -> void:
	achievements.build()

func show_achievements() -> void:
	achievements.show()

func hide_achievements() -> void:
	achievements.hide()

func _refresh_achievements_ui() -> void:
	achievements.refresh()

func _build_achievement_toast() -> void:
	achievements.build_toast()

func _build_transitions() -> void:
	title.build_transitions()

func fade_transition(on_midpoint: Callable, fade_out := 0.22, fade_in := 0.22) -> void:
	title.fade_transition(on_midpoint, fade_out, fade_in)

func _build_title() -> void:
	title.build()

func _update_title_prompts() -> void:
	title.update_prompts()

func show_title() -> void:
	title.show()

func start_from_title() -> void:
	title.start_from()

func _flush_toasts() -> void:
	achievements.flush()

func check_achievement(id: String, persist := true) -> void:
	achievements.check(id, persist)

func _build_endless() -> void:
	endless.build()

func show_endless() -> void:
	endless.show()

func hide_endless() -> void:
	endless.hide()

func _get_endless_pool_for_tier(t: int) -> Array:
	return endless.pool_for_tier(t)

func start_endless() -> void:
	_end_tutorial()
	leave_drill()
	if endless_box != null:
		endless_box.visible = false
	select_box.visible = false
	is_daily = false
	is_drill = false
	is_endless = true
	endless_score = 0
	endless_tier = 0

	var rm := LevelDB.romaji_map(cfg)
	var pool := _get_endless_pool_for_tier(0)
	lvl = {
		"id": "endless",
		"name": "無盡極限挑戰",
		"type": "endless",
		"script": "all",
		"target_correct": 999999,
		"time_limit_s": 999999.0,
		"wrong_penalty_s": 0.0,
		"miss_penalty_s": 0.0,
		"voice_locked": false,
		"kana": pool,
		"romaji": pool.map(func(k): return rm.get(k, "")),
		"review_kana": []
	}
	level_id = "endless"
	hint_first_n = 1
	hint_ratio = 0.02

	var HP: Dictionary = cfg.get("hp", {})
	base_max_hp = maxi(1, int(HP.get("max_hp", 100)))
	wrong_damage = 30
	miss_damage = 15
	correct_heal = 3
	damage_reduction = 0.0
	shield_thresholds = []
	boss_shield_up = false
	_apply_bgm()

	reset_run()

func _finish_endless(reason := "") -> void:
	fail_reason = reason
	state = State.FAILED
	result_time = 0.0
	ctrl.reset()
	music.stop()
	voice.stop()
	sfx("back")

	var ranked := not is_drill and not run_assisted
	rank_box.visible = ranked
	var rec_res := save.record_endless(endless_score, player_dist, correct, best_combo) if ranked else {}
	var new_best: bool = bool(rec_res.get("new_high_score", false))
	last_points = mini(15, correct / 3) if is_drill else int(sqrt(float(endless_score)) / 6.0) + correct / 2
	save.add_points(last_points)
	_persist_progress()

	if ranked:
		if correct >= 10: check_achievement("endless_runner")
		if correct >= 30: check_achievement("endless_survivor")
		if player_dist >= 1000.0: check_achievement("endless_marathon")

	lbl_result_heading.text = I18n.t("TITLE_ENDLESS_FINISH", "極限挑戰結束")
	var grade := "C"
	var grade_col := Color(0.65, 0.72, 0.85)
	if endless_score >= 8000:
		grade = "S+"
		grade_col = Color(1.0, 0.85, 0.2)
	elif endless_score >= 5000:
		grade = "S"
		grade_col = Color(1.0, 0.85, 0.2)
	elif endless_score >= 2500:
		grade = "A"
		grade_col = AMBER
	elif endless_score >= 1000:
		grade = "B"
		grade_col = Color(1.0, 0.45, 0.85)

	lbl_rank.text = grade
	lbl_rank.add_theme_color_override("font_color", grade_col)
	var sb := rank_box.get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		sb.border_color = grade_col

	res_badge.visible = new_best
	res_chip_stage.text = I18n.t("DRILL_TITLE", "假名特訓") if is_drill else I18n.t("BTN_ENDLESS", "無盡挑戰")
	if not ranked:
		res_chip_stage.text += " · " + I18n.t("RESULT_UNRANKED", "練習紀錄")
	lbl_card_time_val.text = I18n.t("RESULT_SCORE", "%d 分") % endless_score
	lbl_card_time_sub.text = I18n.t("RESULT_HIGH_SCORE", "最高分 %d") % save.get_endless_best_score() if ranked else I18n.t("RESULT_UNRANKED", "練習紀錄")
	lbl_card_acc_val.text = "WAVE %d" % (endless_tier + 1)
	lbl_card_acc_sub.text = I18n.t("RESULT_TRAVEL", "奔馳距離 %.1f 公尺") % player_dist
	lbl_card_acc_sub.remove_theme_color_override("font_color")
	lbl_card_combo_val.text = I18n.t("RESULT_CORRECT", "%d 題正解") % correct
	lbl_card_combo_sub.text = I18n.t("RESULT_COMBO", "最佳連擊 %d") % best_combo
	lbl_card_pts_val.text = I18n.t("RESULT_POINTS", "+%d 點") % last_points
	lbl_card_pts_sub.text = I18n.t("RESULT_BALANCE", "累計持有 %d 點") % save.points()
	res_weak_box.visible = false
	res_knowledge_box.visible = false
	for i in 3:
		var st_child := res_stars.get_child(i) as Label
		st_child.visible = false

	lbl_center.text = ""
	lbl_hint.text = ""
	btn_next.visible = false
	btn_kata_next.visible = false
	btn_review.visible = not review_items.is_empty()
	btn_retry.text = I18n.t("BTN_RETRY_DRILL", "再練一次") if is_drill else I18n.t("BTN_RETRY_ENDLESS", "再戰極限")
	btn_select.text = I18n.t("BTN_BACK_CHART", "回五十音表") if is_drill else I18n.t("BTN_SELECT", "回選關")
	if is_drill:
		lbl_result_heading.text = I18n.t("TITLE_RESULTS_HP", "體力耗盡")
	_refresh_save_notice()
	_layout_result_cards()
	pause_box.visible = false
	lbl_hint.visible = true
	touches.clear()
	results_box.visible = true
	results.play_reveal({
		"mode": "endless",
		"cleared": true,
		"grade": grade,
		"stars": 0,
		"score": endless_score,
		"wave": endless_tier + 1,
		"correct": correct,
		"points": last_points,
		"new_best": new_best,
		"perfect": false,
		"final_texts": [
			lbl_card_time_val.text,
			lbl_card_acc_val.text,
			lbl_card_combo_val.text,
			lbl_card_pts_val.text
		]
	})
	_flush_toasts()
	_update_pad_bar()
	(btn_save_retry if progress_pending else btn_retry).grab_focus()

func play_kana_voice(romaji: String) -> void:
	var r := romaji
	if r == "di": r = "ji"
	elif r == "du": r = "zu"
	var clip: AudioStream = Assets.VOICE.get(r, null)
	if clip != null:
		voice.stream = clip
		voice.play()
	else:
		sfx("focus")

func _build_chart() -> void:
	chart.build()

func show_chart(tab := "") -> void:
	chart.show(tab)

func hide_chart() -> void:
	chart.hide()

func _refresh_chart_ui() -> void:
	chart.refresh()

func _calc_drill_pool_size() -> int:
	return chart.calc_pool_size()

func _quick_select_drill(mode: String) -> void:
	chart.quick_select(mode)

func start_custom_drill() -> void:
	chart.start_drill()

func leave_drill() -> void:
	if not speed_before_drill.is_empty():
		set_speed_mode(speed_before_drill, false)
		speed_before_drill = ""
	if is_drill:
		is_endless = false
	is_drill = false

func leave_run() -> void:
	if is_drill:
		show_chart("drill")
	else:
		show_select()

func start_daily_run() -> void:
	if is_transitioning:
		return
	_end_tutorial()
	leave_drill()
	if chart_box != null: chart_box.visible = false
	if endless_box != null: endless_box.visible = false
	select_box.visible = false
	is_daily = true
	is_endless = false
	is_drill = false

	var today := Time.get_date_string_from_system()
	daily_date = today
	var seed_val: int = int(abs(today.hash()))
	var drng := RandomNumberGenerator.new()
	drng.seed = seed_val

	var all_rows: Array = cfg.get("kana_rows", {}).keys()
	all_rows.sort()
	var r1: String = all_rows[drng.randi_range(0, all_rows.size() - 1)]
	var r2: String = all_rows[drng.randi_range(0, all_rows.size() - 1)]
	while r2 == r1 and all_rows.size() > 1:
		r2 = all_rows[drng.randi_range(0, all_rows.size() - 1)]

	var picked_rows: Array[String] = [r1]
	if r2 != r1:
		picked_rows.append(r2)
	for extra_r in all_rows:
		if LevelDB.pool_for_rows(cfg, picked_rows).size() >= 8:
			break
		if not picked_rows.has(extra_r):
			picked_rows.append(extra_r)
	var pool := LevelDB.pool_for_rows(cfg, picked_rows)
	if pool.size() < 3:
		pool = ["あ", "い", "う", "え", "お", "か", "き", "く", "け", "こ"]
	var rm := LevelDB.romaji_map(cfg)
	var lim: Dictionary = LevelDB.limits_for(cfg, {"type": "normal"}, 20)

	lvl = {
		"id": "daily",
		"name": I18n.t("DAILY_LEVEL_TITLE", "今日特快 · %s") % today,
		"type": "normal",
		"script": "mixed",
		"target_correct": 20,
		"time_limit_s": float(lim.time_limit_s),
		"star3_s": float(lim.star3_s),
		"star2_s": float(lim.star2_s),
		"wrong_penalty_s": 2.0,
		"miss_penalty_s": 1.0,
		"voice_locked": false,
		"kana": pool,
		"romaji": pool.map(func(k): return rm.get(k, "")),
		"review_kana": []
	}
	level_id = "daily"
	hint_first_n = 2
	hint_ratio = 0.35
	var HP: Dictionary = cfg.get("hp", {})
	base_max_hp = maxi(1, int(HP.get("max_hp", 100)))
	wrong_damage = 35
	miss_damage = 0
	correct_heal = int(HP.get("correct_heal", 5))
	damage_reduction = 0.0
	shield_thresholds = []
	boss_shield_up = false
	_apply_bgm()
	fade_transition(func():
		reset_run()
	, 0.2, 0.2)


func _meta_unlocked() -> bool:
	return save != null and save.cleared_any("1-BOSS")

func _show_kana_assist() -> bool:
	return save != null and bool(save.get_setting("show_kana", false))

func _power_assist() -> bool:
	return save != null and bool(save.get_setting("assist_power", false))

func _assist_run() -> bool:
	return _show_kana_assist() or _power_assist()

func _reduced_motion() -> bool:
	return save != null and bool(save.get_setting("reduced_motion", false))

func _layout_select_scroll() -> void:
	select_screen.layout_scroll()

func _layout_touch() -> void:
	_set_hp_shake(0.0)
	var view := get_viewport().get_visible_rect().size
	var inset := get_safe_insets()
	var wide := view.x >= view.y * 1.25
	var u := minf(view.x, view.y) / 1080.0
	var left: float = inset.left + 42.0 * u
	var right: float = view.x - inset.right - 42.0 * u
	var top: float = inset.top + 39.0 * u
	var bottom: float = view.y - inset.bottom - 56.0 * u
	var middle := view.x * 0.5
	var control_w := (244.0 if wide else 265.0) * u
	var control_h := 122.0 * u
	var top_w := 182.0 * u
	var top_h := 122.0 * u
	var voice_y := top + top_h + 13.0 * u
	var cue_y := maxf(top + 155.0 * u, view.y * (0.21 if wide else 0.23))
	var cue_w := 228.0 * u
	var listen_w := 190.0 * u

	_place_px(hearts_box, 0, 0, 0, 0, left, top, left + 304.0 * u, top + 78.0 * u)
	_place_px(timer_panel, 0, 0, 0, 0, left, top + 86.0 * u, left + 296.0 * u, top + 144.0 * u)
	_place_px(lbl_count, 0, 0, 0, 0, left, top + 152.0 * u, left + 260.0 * u, top + 210.0 * u)
	_place_px(shield_box, 0, 0, 0, 0, left, top + 218.0 * u, left + 296.0 * u, top + 270.0 * u)
	_place_px(combo_badge, 0, 0, 0, 0, right - 246.0 * u, voice_y + top_h + 16.0 * u, right, voice_y + top_h + 65.0 * u)

	_place_px(lbl_listen, 0, 0, 0, 0, middle - listen_w * 0.5, cue_y, middle + listen_w * 0.5, cue_y + 38.0 * u)
	_place_px(lbl_hint, 0, 0, 0, 0, middle - cue_w * 0.5, cue_y + 40.0 * u, middle + cue_w * 0.5, cue_y + 202.0 * u)
	_place_px(lbl_dash_ready, 0, 0, 0, 0, middle - 150.0 * u, cue_y + 209.0 * u, middle + 150.0 * u, cue_y + 254.0 * u)
	_place_px(go_box, 0, 0, 0, 0, middle - 85.0 * u, cue_y - 73.0 * u, middle + 85.0 * u, cue_y - 16.0 * u)
	_place_px(judge, 0, 0, 0, 0, middle - 85.0 * u, cue_y - 73.0 * u, middle + 85.0 * u, cue_y - 16.0 * u)
	# Auxiliary feedback occupies two rows above the listening card.
	_place_px(lbl_notice, 0, 0, 0, 0, middle - 172.0 * u, top, middle + 172.0 * u, top + 48.0 * u)
	_place_px(lbl_float, 0, 0, 0, 0, middle - 172.0 * u, top + 48.0 * u, middle + 172.0 * u, top + 91.0 * u)

	_place_px(btn_pause, 0, 0, 0, 0, right - top_w, top, right, top + top_h)
	_place_px(btn_voice, 0, 0, 0, 0, right - top_w, voice_y, right, voice_y + top_h)
	_place_px(btn_accel, 0, 0, 0, 0, right - control_w, bottom - control_h, right, bottom)
	_place_px(btn_brake, 0, 0, 0, 0, left, bottom - control_h, left + control_w, bottom)
	_place_px(btn_lock, 0, 0, 0, 0, right - control_w, bottom - control_h - 124.0 * u, right, bottom - control_h - 13.0 * u)
	var speed_w := 280.0 * u if wide else 356.0 * u
	var speed_h := 130.0 * u if wide else 156.0 * u
	var speed_left := left + control_w + 20.0 * u if wide else middle - speed_w * 0.5
	_place_px(speedo, 0, 0, 0, 0, speed_left, bottom - speed_h, speed_left + speed_w, bottom)
	_place_px(pad_bar, 0, 0, 0, 0, left, bottom + 4.0 * u, right, bottom + 46.0 * u)
	for entry in [[lbl_time, 34], [lbl_count, 34], [lbl_hp, 21], [lbl_shield, 21], [lbl_boss, 26],
			[lbl_combo, 26], [lbl_listen, 27], [lbl_hint, 80], [lbl_dash_ready, 25], [lbl_notice, 24], [lbl_float, 24],
			[go_box, 27], [judge, 42], [lbl_speed, 33], [pad_bar, 24], [lbl_lock_kmh, 25]]:
		entry[0].add_theme_font_size_override("font_size", roundi(float(entry[1]) * u))
	if hp_badge_lbl != null:
		hp_badge_lbl.add_theme_font_size_override("font_size", roundi(28.0 * u))
	for button in [btn_pause, btn_voice, btn_accel, btn_brake, btn_lock]:
		button.get_child(0).add_theme_font_size_override("font_size", roundi((27.0 if button == btn_lock else 33.0) * u))
	for badge in [lbl_badge_brake, lbl_badge_accel, lbl_badge_voice, lbl_badge_lock]:
		badge.add_theme_font_size_override("font_size", roundi(23.0 * u))

	var ready_w: float = (0.40 if wide else 0.80) * u * 1080.0
	var ready_left: float = left if wide else middle - ready_w * 0.5
	var ready_top: float = top + (220.0 if wide else 120.0) * u
	_place_px(ready_box, 0, 0, 0, 0, ready_left, ready_top, ready_left + ready_w, ready_top)
	for entry in [[ready_title, 46], [lbl_center, 34], [ready_knowledge, 28]]:
		var label: Label = entry[0]
		label.custom_minimum_size.x = ready_w - 64.0
		label.add_theme_font_size_override("font_size", roundi(float(entry[1]) * u))

func show_select() -> void:
	select_screen.show()

func _select_kana_tab(tab: String) -> void:
	select_screen.select_kana_tab(tab)

func choose_level(i: int) -> void:
	select_screen.choose_level(i)

func go_next_level() -> void:
	select_screen.go_next_level()

func can_go_next() -> bool:
	return select_screen.can_go_next()

func _can_choose_level(i: int, effective := {}) -> bool:
	return select_screen.can_choose_level(i, effective)

func is_tutorial_active() -> bool:
	return tutorial.is_active()

func start_tutorial() -> void:
	tutorial.start()

func _end_tutorial() -> void:
	tutorial.end_tutorial()

func _build_tutorial_hud() -> void:
	tutorial.build()

func _refresh_tutorial(feedback := "") -> void:
	tutorial.refresh(feedback)

func _resolve_tutorial(row: Dictionary, hit: int) -> void:
	tutorial.resolve(row, hit)

static func _stars_text(n: int) -> String:
	var t := ""
	for i in 3:
		t += "★" if i < n else "☆"
	return t

func _resolve_bgm() -> AudioStream:
	return AudioHelper.resolve_bgm(self)

func _apply_bgm() -> void:
	AudioHelper.apply_bgm(self)

func _build_audio() -> void:
	AudioHelper.build_audio(self)

func _apply_audio_volumes() -> void:
	AudioHelper.apply_audio_volumes(self)

func _update_vol_buttons() -> void:
	AudioHelper.update_vol_buttons(self)

func _cycle_vol(key: String, default_val: float) -> void:
	AudioHelper.cycle_vol(self, key, default_val)

func sfx(name: String, pitch := 1.0, vol := 0.0) -> bool:
	return AudioHelper.sfx(self, name, pitch, vol)

func _play_sfx(st: AudioStream, pitch: float, vol: float) -> bool:
	return AudioHelper.play_sfx(self, st, pitch, vol)

func _exit_tree() -> void:
	AudioHelper.exit_tree(self)

# ---------------------------------------------------------------- run
func reset_run() -> void:
	for chip in get_tree().get_nodes_in_group("shatter_chips"):
		chip.queue_free()
	runner.reset_pose()
	if hit_flash != null:
		hit_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	if hp_flash_tween != null:
		hp_flash_tween.kill()
	if hp_shake_tween != null:
		hp_shake_tween.kill()
	_set_hp_shake(0.0)
	hearts_box.modulate = Color.WHITE
	for r in rows:
		if is_instance_valid(r.node):
			r.node.queue_free()
	rows.clear()
	review_items.clear()
	review_box.visible = false
	if is_daily:
		rng.seed = daily_date.hash()
	elif rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	elapsed = 0.0; penalty = 0.0; shield_bonus = 0.0; correct = 0; wrong = 0; missed = 0
	recovery_bonus = 0.0
	endless_slow_timer = 0.0; endless_drain_tick = 0.0
	dash_timer = 0.0; dash_cooldown = 0.0; dash_hits = 0; perfect_hits = 0
	final_sprint_announced = false; row_spawn_index = 0
	cam_kick_y = 0.0; cam_x = 0.0; cam_roll = 0.0; fever_visual = 0.0
	if cam != null:
		cam.position.x = 0.0
		cam.rotation.z = 0.0
	if music != null:
		music.pitch_scale = 1.0
	player_dist = 0.0; lane = 1; player_x = lane_x(lane); q_counter = 0
	question_draws.clear()
	_release_inputs()
	ctrl.reset()
	next_row_dist = first_row
	appearances.clear(); requeue.clear(); voice_only_announced = false
	_set_combo(0); best_combo = 0
	fail_reason = ""
	shield = 0
	run_assisted = _assist_run()
	_apply_upgrades_from_save()
	max_hp = base_max_hp + max_hp_bonus
	hp = max_hp
	hp_delayed = float(hp); hp_delay_wait = 0.0
	shield_phase = 0; boss_shield_up = false; break_progress = 0; shields_broken = 0
	last_points = 0; last_record = {}; review_asked = 0
	lbl_boss.text = ""
	if hp_heal_tween != null and hp_heal_tween.is_valid():
		hp_heal_tween.kill()
	if lbl_hp != null:
		lbl_hp.add_theme_color_override("font_color", INK)
	_emit_hp()
	lbl_hint.text = ""; lbl_notice.text = ""
	judge.modulate.a = 0.0
	if is_tutorial_active():
		tutorial_step = 0
		tutorial_replayed = false
	state = State.READY
	if results != null:
		results.stop_reveal()
	results_box.visible = false
	select_box.visible = false
	settings_box.visible = false
	pause_box.visible = false
	if shop_box != null:
		shop_box.visible = false
	if achievements_box != null:
		achievements_box.visible = false
	if endless_box != null:
		endless_box.visible = false
	lbl_hint.visible = true
	voice.stream_paused = false
	music.stream_paused = false
	touches.clear()
	if is_endless:
		endless_score = 0
		endless_tier = 0
		base_max_speed = 38.0 / 3.6
		base_accel_time = float(cfg.get("speed", {}).get("accel_time_s", 3.0))
		fever_active = false
		_sync_speed_limits()
		row_spacing = 26.0
		if not is_drill:
			lvl["kana"] = _get_endless_pool_for_tier(0)
			lvl["romaji"] = lvl.kana.map(func(k): return _romaji(k))
		miss_damage = 15
		wrong_damage = 30
		correct_heal = 3
		ready_title.text = I18n.t("ENDLESS_READY_TITLE", "無盡極限挑戰\n生存極限・WAVE 1")
		ready_knowledge.text = I18n.t("ENDLESS_READY_BODY", "速度隨波次攀升。每 10 連擊恢復體力。")
	else:
		base_max_speed = float(cfg.get("speed", {}).get("max_speed_kmh", 60.0)) / 3.6
		base_accel_time = float(cfg.get("speed", {}).get("accel_time_s", 3.0))
		fever_active = false
		_sync_speed_limits()
		var spacing := float(cfg.get("track", {}).get("row_spacing_m", 24.0))
		if is_finite(spacing) and spacing > 0.0:
			row_spacing = spacing
		var context := mode_name() if is_drill else ("" if is_daily else distance_name())
		var count_label := str(int(lvl.target_correct)) + I18n.t("QUESTIONS_UNIT", "題")
		ready_title.text = "%s\n%s" % [str(lvl.get("name", "Level 1")), count_label if context.is_empty() else context + " · " + count_label]
		var knowledge := I18n.knowledge(str(lvl.get("id", "")), str(lvl.get("knowledge", "")))
		var target := I18n.t("RESULT_UNRANKED", "練習紀錄") if run_assisted else I18n.t("READY_STAR_TIME", "三星 · %.0f 秒") % float(lvl.get("star3_s", 32.0))
		if not is_daily and not is_drill:
			var best := float(save.get_record(level_id, distance).best_time)
			if best >= 0.0:
				target += " · " + I18n.t("READY_BEST_TIME", "最佳 %.2f 秒") % best
		ready_knowledge.text = target + ("\n" + knowledge if not knowledge.is_empty() else "")
	_spawn_rows()
	_update_input_prompts()
	lbl_float.text = ""
	voice.stop()
	if music.playing:
		music.stop()
	var preview = active_row()
	if preview != null:
		_focus_row(preview)
	_update_view(0.0)
	_update_hud()
	if is_tutorial_active():
		start_run()

func start_run() -> void:
	state = State.RUNNING
	if achievement_toast != null:
		achievement_toast.visible = false
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	select_box.visible = false
	results_box.visible = false
	lbl_center.text = ""
	logger.start(level_id)
	if is_tutorial_active():
		_refresh_tutorial()
		_activate_next()
		_update_hud()
		return
	_apply_bgm()
	if music.stream:
		music.play()
	_go_pop()
	_activate_next()
	_update_hud()

## Roadside start stamp, separate from the question and lane view.
func _go_pop() -> void:
	if go_tween != null and go_tween.is_running():
		go_tween.kill()
	go_box.modulate.a = 1.0
	go_tween = create_tween()
	go_tween.tween_property(go_box, "modulate:a", 0.0, 0.18).set_delay(0.25)

## ○ / × stamp beside the pronunciation cue.
func _judge(ok: bool) -> void:
	if judge_tween != null and judge_tween.is_running():
		judge_tween.kill()
	judge.text = "○" if ok else "×"
	judge.add_theme_color_override("font_color", AMBER if ok else Color("e2a899"))
	judge.modulate.a = 1.0
	judge_tween = create_tween().set_parallel(true)
	judge_tween.tween_property(judge, "modulate:a", 0.0, 0.22).set_delay(0.17)

func clock() -> float:
	return maxf(0.0, elapsed + penalty - shield_bonus - recovery_bonus)

func _spawn_rows() -> void:
	if is_tutorial_active():
		if tutorial_step < TUTORIAL_ROWS.size() and active_row() == null:
			var example: Dictionary = TUTORIAL_ROWS[tutorial_step]
			_add_row(example.kana, example.target, player_dist + 26.0)
		return
	if bool(lvl.get("voice_locked", false)):
		return
	var pool: Array = lvl.get("kana", ["あ"])
	var review: Array = lvl.get("review_kana", [])
	while next_row_dist < player_dist + spawn_ahead:
		var r: Dictionary
		var is_review := false
		var from_requeue := not requeue.is_empty()
		if from_requeue:
			var t: String = requeue.pop_front()
			is_review = review.has(t) and not pool.has(t)
			r = Rules.make_row_ex(review if is_review else pool, t, "", -1, rng, lane_count, lookalikes, same_sound, [], spoken_kana)
		else:
			is_review = review.size() >= 2 and rng.randf() < review_ratio
			var source := review if is_review else pool
			var previous: String = "" if rows.is_empty() else rows.back().kana[rows.back().target]
			var target := Rules.balanced_target(source, question_draws, previous, rng)
			question_draws[target] = int(question_draws.get(target, 0)) + 1
			r = Rules.make_row_ex(source, target, "", -1, rng, lane_count, lookalikes, same_sound, pool if is_review else [], spoken_kana)
		_add_row(r.kana, r.target, next_row_dist, is_review, from_requeue)
		next_row_dist += row_spacing

func _add_row(kana: Array, target: int, dist: float, is_review := false, from_requeue := false) -> void:
	var node := Node3D.new()
	node.position.z = RUNNER_FOREGROUND_OFFSET - dist * STREET_DISTANCE_SCALE
	add_child(node)
	var is_overclock := false
	if not is_tutorial_active():
		row_spawn_index += 1
		is_overclock = (row_spawn_index % 7 == 0)
	var stones: Array = []
	for i in kana.size():
		var st := _make_stone(str(kana[i]), i)
		st.position.x = lane_x(i)
		node.add_child(st)
		stones.append(st)
	var row := {"dist": dist, "kana": kana, "target": target, "node": node,
		"stones": stones, "resolved": false, "voice_t": -1.0, "lock_t": -1.0, "q": 0, "hint": false, "retry": false,
		"review": is_review, "from_requeue": from_requeue, "overclock": is_overclock}
	_apply_row_labels(row)
	rows.append(row)

## The solid part of the painted silhouette spans the configured collision width.
## A level camera keeps the tablet upright and the billboard glyph square.
func _current_stone_style() -> Dictionary:
	var st_id := str(save.get_equipped_stone()) if save != null else "slate"
	return STONE_STYLES.get(st_id, STONE_STYLES.slate)

const LANE_RING_COLORS := [Color(0.16, 0.92, 1.0), Color(1.0, 0.28, 0.84), Color(1.0, 0.78, 0.22)]

func _make_stone(k: String, lane_idx := 0) -> MeshInstance3D:
	var st := MeshInstance3D.new()
	var st_style := _current_stone_style()
	if stone_mesh == null:
		stone_mesh = StoneTablet.make_mesh()
		stone_material = ShaderMaterial.new()
		stone_material.shader = StoneTablet.SHADER
		stone_material.set_shader_parameter("custom_dark", st_style.dark)
		stone_material.set_shader_parameter("custom_mid", st_style.mid)
		stone_material.set_shader_parameter("custom_rim", st_style.rim)
		stone_material.set_shader_parameter("custom_rim_alt", st_style.rim_alt)
	if stone_lane_materials.is_empty():
		var st_id := str(save.get_equipped_stone()) if save != null else "slate"
		var ring_mix := 0.92 if st_id == "slate" else 0.28
		for li in 3:
			var sm := stone_material.duplicate() as ShaderMaterial
			sm.set_shader_parameter("lane_ring_col", LANE_RING_COLORS[li % 3])
			sm.set_shader_parameter("lane_ring_mix", ring_mix)
			stone_lane_materials.append(sm)
	st.mesh = stone_mesh
	st.material_override = stone_lane_materials[lane_idx % stone_lane_materials.size()]
	st.add_child(_contact_shadow(Vector2(StoneTablet.WIDTH * 1.15, 1.05)))

	var lab := Label3D.new()
	lab.name = "Kana"
	lab.font = Art.FONT_KANA
	lab.pixel_size = 0.0066
	lab.outline_size = 10
	lab.modulate = st_style.get("kana", Color("dce6f7"))
	lab.outline_modulate = st_style.get("outline", Color("0a0f24"))
	lab.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lab.position = Vector3(0.0, StoneTablet.HEIGHT * 0.57, StoneTablet.FRONT + 0.03)
	lab.text = k
	st.add_child(lab)

	var mark := Label3D.new()
	mark.name = "FocusFrame"
	mark.text = "━"
	mark.font = Art.FONT_KANA
	mark.font_size = 90
	mark.pixel_size = lab.pixel_size
	mark.outline_size = 0
	mark.modulate = Color("36ecff")
	mark.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	mark.position = Vector3(0.0, StoneTablet.HEIGHT * 0.14, StoneTablet.FRONT + 0.035)
	mark.hide()
	st.add_child(mark)
	return st

func _apply_row_labels(row: Dictionary) -> void:
	for i in row.stones.size():
		var lab := row.stones[i].get_node("Kana") as Label3D
		lab.text = row.kana[i] if i < row.kana.size() else ""
		lab.font_size = 114 if lab.text.length() < 2 else 68

## Wrong hit: the next row becomes the same question with the correct kana in a different lane.
func _retry_in_next_row(after_row: Dictionary, kana: String, avoid_lane: int) -> void:
	var idx := rows.find(after_row)
	for j in range(idx + 1, rows.size()):
		var nxt: Dictionary = rows[j]
		if nxt.resolved or nxt.voice_t >= 0.0:
			continue
		var pool: Array = lvl.get("kana", ["あ"])
		var review: Array = lvl.get("review_kana", [])
		var is_review := review.has(kana) and not pool.has(kana)
		var r := Rules.make_row_ex(review if is_review else pool, kana, "", avoid_lane, rng, lane_count, lookalikes, same_sound, [], spoken_kana)
		if nxt.from_requeue:
			requeue.push_front(nxt.kana[nxt.target])
		elif not nxt.retry:
			# This future question was reserved at spawn but never played.
			var displaced: String = nxt.kana[nxt.target]
			question_draws[displaced] = int(question_draws.get(displaced, 1)) - 1
		nxt.from_requeue = false
		nxt.kana = r.kana
		nxt.target = r.target
		nxt.retry = true
		nxt.review = is_review
		for st in nxt.stones:
			st.visible = false
		for ii in r.kana.size():
			if ii < nxt.stones.size():
				nxt.stones[ii].visible = true
		_apply_row_labels(nxt)
		return
	requeue.push_front(kana)

func active_row():
	for r in rows:
		if not r.resolved:
			return r
	return null

func _is_recovery_row(row: Dictionary) -> bool:
	return not is_daily and not is_drill and (row.retry or row.from_requeue)

func _focus_row(row: Dictionary) -> void:
	var st_style := _current_stone_style()
	var dark_ink := str(save.get_equipped_stone()) == "jade" if save != null else false
	for stone in row.stones:
		var ff := stone.get_node("FocusFrame") as Label3D
		ff.modulate = st_style.get("rim", Color("36ecff"))
		ff.visible = true
		var glyph := stone.get_node("Kana") as Label3D
		glyph.modulate = st_style.get("kana", Color("141c2e")) if dark_ink else Color("fff8e6")
		glyph.outline_modulate = st_style.get("outline", Color("0a0f24"))
		glyph.show()

func _activate_next(impact_lead := 0.0) -> void:
	var r = active_row()
	if r == null or r.voice_t >= 0.0:
		return
	q_counter += 1
	r.q = q_counter
	r.voice_t = elapsed
	r.lock_t = elapsed if lane == r.target else -1.0
	_focus_row(r)
	if impact_lead > 0.0:
		r.voice_due = elapsed + impact_lead
	else:
		play_voice(r)
	if is_tutorial_active():
		return
	var k: String = r.kana[r.target]
	if r.get("review", false):
		review_asked += 1
	var seen: int = appearances.get(k, 0)
	appearances[k] = seen + 1
	var progress := float(correct) / maxf(1.0, float(lvl.get("target_correct", 20)))
	r.hint = _show_kana_assist() or Rules.hint_visible(seen, hint_first_n, progress, hint_ratio)
	var announced_voice_only := false
	if not _show_kana_assist() and progress >= hint_ratio and not voice_only_announced:
		voice_only_announced = true
		announced_voice_only = true
		_notice(I18n.t("HUD_VOICE_ONLY", "聽音模式"))
	if bool(r.get("overclock", false)):
		if boss_shield_up:
			r.overclock = false
		else:
			for stone in r.stones:
				var om: ShaderMaterial = stone.material_override.duplicate()
				om.set_shader_parameter("overclock", 1.0)
				stone.material_override = om
			if not announced_voice_only:
				_notice(I18n.t("HUD_OVERCLOCK_ROW", "★ 超頻金碑！破碑獎勵！"))
				sfx("focus", 1.32, -3.0)
	lbl_hint.text = _romaji(k) if r.hint else "?"
	lbl_hint.modulate.a = 1.0

var _romaji_cache := {}
var spoken_kana: Array = []
func _romaji(k: String) -> String:
	if _romaji_cache.is_empty():
		_romaji_cache = LevelDB.romaji_map(cfg)
	return str(_romaji_cache.get(k, ""))

func _notice(t: String) -> void:
	if notice_tween != null and notice_tween.is_running():
		notice_tween.kill()
	lbl_notice.text = t
	lbl_notice.modulate.a = 1.0
	notice_tween = create_tween()
	notice_tween.tween_property(lbl_notice, "modulate:a", 0.0, 0.25).set_delay(1.3)

func _sync_speed_limits() -> void:
	if ctrl == null:
		return
	var mult := 1.2 if fever_active else 1.0
	ctrl.max_speed = base_max_speed * mult
	ctrl.accel_time = base_accel_time * (0.72 if fever_active else 1.0)
	if not fever_active:
		if ctrl.locked:
			ctrl.lock_speed = minf(ctrl.lock_speed, ctrl.max_speed)
		if ctrl.mode == "step":
			ctrl.target = minf(ctrl.target, ctrl.max_speed)
		ctrl.speed = minf(ctrl.speed, ctrl.max_speed)

func _set_combo(v: int) -> void:
	var increased := v > combo and v >= 2
	combo = v
	best_combo = maxi(best_combo, combo)
	if not run_assisted and not is_drill:
		if combo >= 50: check_achievement("combo_50")
		elif combo >= 30: check_achievement("combo_30")
		elif combo >= 10: check_achievement("combo_10")
	var want_fever := (not is_tutorial_active()) and combo >= 10
	if want_fever and not fever_active:
		fever_active = true
		_sync_speed_limits()
		if state == State.RUNNING:
			_notice(I18n.t("HUD_FEVER_ON", "★ FEVER MODE！極速 +20% ★"))
			sfx("star", 1.35, 2.0)
			_screen_flash(Color(1.0, 0.82, 0.25, 0.14), 0.24)
			if player != null:
				_spawn_shockwave(player.global_position + Vector3(0, 1.0, 0), AMBER, 95.0)
	elif not want_fever and fever_active:
		fever_active = false
		_sync_speed_limits()
	if fever_active:
		lbl_combo.text = I18n.t("HUD_COMBO_FEVER", "★ %d 連擊 FEVER") % combo
	else:
		lbl_combo.text = (I18n.t("HUD_COMBO", "%d 連擊") % combo) if combo >= 2 else ""
	if combo_tween != null:
		combo_tween.kill()
	lbl_combo.scale = Vector2.ONE
	if increased:
		lbl_combo.pivot_offset = lbl_combo.size * 0.5
		lbl_combo.scale = Vector2(1.12, 1.12)
		combo_tween = create_tween()
		combo_tween.tween_property(lbl_combo, "scale", Vector2.ONE, 0.16)

func play_voice(r) -> void:
	if r.erase("voice_due"):
		r.voice_t = elapsed
		r.lock_t = elapsed if lane == r.target else -1.0
	_play_kana(r.kana[r.target])

func _can_dash(row: Variant) -> bool:
	return state == State.RUNNING and not is_tutorial_active() and row != null \
		and dash_cooldown <= 0.0 and dash_timer <= 0.0 and ctrl.kmh() >= 18.0

func trigger_dash() -> bool:
	if not _can_dash(active_row()):
		return false
	dash_timer = DASH_SECONDS
	dash_cooldown = 0.65
	sfx("shift", 1.38, -1.0)
	sfx("focus", 1.45, -3.0)
	if runner != null and not runner.is_one_shot():
		runner.set_loop("accel")
	if player != null:
		_spawn_shockwave(player.global_position + Vector3(0, 0.9, 0), Color(0.24, 0.96, 1.0), 120.0)
	rumble(0.22, 0.35, 0.12)
	return true

func _play_kana(kana: String) -> void:
	voice.stream = Assets.VOICE.get(_romaji(kana))
	if voice.stream:
		voice.play()

## Delayed red HP chunk: waits bar_wait_s after a hit, then drains to the real HP.
func _tick_hp_bar(dt: float) -> void:
	if hp_delay_wait > 0.0:
		hp_delay_wait -= dt
	elif hp_delayed > float(hp):
		hp_delayed = maxf(float(hp), hp_delayed - bar_drain * dt)

func _process(dt: float) -> void:
	AudioHelper.duck_bgm(self, dt)
	_tick_hp_bar(dt)
	if state == State.RUNNING:
		_tick(dt)
	elif state == State.CLEARED or state == State.FAILED or tutorial_actions.is_visible_in_tree():
		result_time += dt
	_update_view(dt)
	_update_hud()

func _tick(dt: float) -> void:
	var time_limit := float(lvl.get("time_limit_s", 60.0))
	if not is_tutorial_active() and not is_endless:
		var remaining := time_limit - clock()
		if remaining <= 0.0:
			_finish(false, "time_up")
			return
		# Only advance as far as the deadline, even when a frame straddles it.
		dt = minf(dt, remaining)
	if autopilot:
		if speed_mode == "step":
			if ctrl.target < ctrl.max_speed: ctrl.tap_up()
		else:
			ctrl.holding = true
		var ar = active_row()
		if ar != null:
			lane = ar.target
	ctrl.step(dt)
	elapsed += dt
	dash_cooldown = maxf(0.0, dash_cooldown - dt)
	var dash_span := minf(dash_timer, dt)
	var dash_travel := maxf(ctrl.speed, ctrl.max_speed * DASH_SPEED_MULTIPLIER) * dash_span
	dash_timer = maxf(0.0, dash_timer - dt)
	var dist_before := player_dist
	player_dist += dash_travel + ctrl.speed * (dt - dash_span)
	player_x = move_toward(player_x, lane_x(lane), lane_change_speed * dt)
	var track_row = active_row()
	if track_row != null and track_row.voice_t >= 0.0 and not track_row.has("voice_due"):
		if lane == track_row.target:
			if float(track_row.get("lock_t", -1.0)) < 0.0:
				track_row.lock_t = elapsed
		else:
			track_row.lock_t = -1.0
	if is_endless:
		endless_score += floori(player_dist * 2.5) - floori(dist_before * 2.5)
		var current_tier: int = int(correct / 10)
		if current_tier > endless_tier:
			endless_tier = current_tier
			base_max_speed = minf(64.0 / 3.6, (38.0 + endless_tier * 4.5) / 3.6)
			_sync_speed_limits()
			row_spacing = maxf(20.0, 26.0 - endless_tier * 1.2)
			endless_score += 1000 * endless_tier
			if not is_drill:
				var rm := LevelDB.romaji_map(cfg)
				var pool := _get_endless_pool_for_tier(endless_tier)
				lvl["kana"] = pool
				lvl["romaji"] = pool.map(func(k): return rm.get(k, ""))
			_notice(I18n.t("HUD_ENDLESS_WAVE_BREAK", "★ WAVE %d 突破！極限提速！ ★") % (endless_tier + 1))
			sfx("star", 1.25, 3.0)
			_screen_flash(Color(AMBER, 0.06), 0.2)
			_spawn_shockwave(player.global_position + Vector3(0, 1.0, 0), AMBER, 90.0)
		if state == State.RUNNING:
			if ctrl.kmh() < 12.0:
				endless_slow_timer += dt
				if endless_slow_timer >= 2.5:
					endless_drain_tick += dt
					if endless_drain_tick >= 0.5:
						endless_drain_tick = 0.0
						take_damage(5)
						_screen_flash(Color(1.0, 0.15, 0.15, 0.22), 0.15)
						if state == State.RUNNING:
							_float_text(I18n.t("FLOAT_LOW_SPEED_WARN", "低速警告！ -5 HP"), Color(1.0, 0.3, 0.3))
						rumble(0.25, 0.35, 0.15)
						sfx("miss", 0.9, -2.0)
			else:
				endless_slow_timer = 0.0
				endless_drain_tick = 0.0
	if state != State.RUNNING:
		return
	_spawn_rows()
	var r = active_row()
	if r != null:
		if player_dist >= r.dist:
			_resolve(r, dash_span > 0.0 and float(r.dist) - dist_before <= dash_travel)
		elif elapsed >= float(r.get("voice_due", INF)):
			play_voice(r)
	# cleanup passed rows
	while rows.size() > 0 and rows[0].resolved and rows[0].dist < player_dist - 15.0:
		var old = rows.pop_front()
		if is_instance_valid(old.node):
			old.node.queue_free()
	if state != State.RUNNING or is_tutorial_active():
		return
	if is_endless:
		return
	if correct >= int(lvl.get("target_correct", 20)) and clock() <= time_limit:
		_finish(true)
	elif clock() >= time_limit:
		_finish(false, "time_up")

func _resolve(r, impact_dashing := false) -> void:
	# The simulation can step past a row in one frame. Align the break to the
	# runner's visible contact plane before emitting any fragments or recoil.
	r.node.position.z = RUNNER_FOREGROUND_OFFSET - player_dist * STREET_DISTANCE_SCALE
	r.resolved = true
	var lane_xs: Array = []
	for i in r.kana.size():
		lane_xs.append(lane_x(i))
	var hit := Rules.hit_lane(player_x, lane_xs, player_w, stone_w)
	var reveal_target_stone: bool = not is_tutorial_active() and hit != -1 and hit != r.target
	for i in r.stones.size():
		var stone: MeshInstance3D = r.stones[i]
		stone.get_node("FocusFrame").hide()
		stone.get_node("ContactShadow").hide()
		if reveal_target_stone and i == r.target:
			var glyph := stone.get_node("Kana") as Label3D
			glyph.modulate = AMBER
			glyph.show()
			Feedback.glow(self, stone, AMBER, 3.0, 0.42)
			var rfade: Tween = stone.create_tween()
			rfade.tween_property(stone, "transparency", 1.0, 0.20).set_delay(0.32)
			rfade.tween_callback(func():
				if is_instance_valid(stone):
					stone.get_node("Kana").hide()
					stone.hide()
			)
		else:
			stone.get_node("Kana").hide()
			var fade: Tween = stone.create_tween()
			fade.tween_property(stone, "transparency", 1.0, 0.22)
			fade.tween_callback(stone.hide)
	if is_tutorial_active():
		_resolve_tutorial(r, hit)
		return
	var was_dashing := impact_dashing or dash_timer > 0.0
	dash_timer = 0.0
	var reaction: float = elapsed - float(r.voice_t)
	var k: String = r.kana[r.target]
	var result := "miss"
	var damage := 0
	var impact_lead := 0.0
	if hit == -1:
		missed += 1
		var added_time := float(lvl.get("miss_penalty_s", 1.0))
		penalty += added_time
		requeue.append(k)          # comes back later (next newly spawned row)
		_set_combo(0)
		_fx_miss(added_time)
		break_progress = 0
		damage = miss_damage
		if is_endless:
			_float_text("漏答！ -%d" % damage_after_reduction(miss_damage), Color(1.0, 0.4, 0.4))
	elif hit == r.target:
		result = "correct"
		var shield_broke := false
		var is_overclock := bool(r.get("overclock", false)) and not boss_shield_up
		var lock_t := float(r.get("lock_t", -1.0))
		var is_flash := not was_dashing and not is_overclock and ctrl.kmh() >= 45.0 and lock_t >= 0.0 and (lock_t - float(r.voice_t)) <= 0.85
		if boss_shield_up:
			result = "shield"
			break_progress += 1
			if break_progress >= break_chain:
				boss_shield_up = false
				shield_broke = true
				shields_broken += 1
				var bonus_s := 4.5 if str(lvl.get("type", "")) == "ultimate" else 3.0
				shield_bonus += bonus_s
				dash_timer = 0.30
				rumble(0.8, 1.0, 0.35)
				_notice(I18n.t("HUD_SHIELD_BREAK_NOTICE", "護盾擊破！"))
				_float_text(I18n.t("FLOAT_TIME_BONUS", "時間獎勵 -%.1f 秒！") % bonus_s, Color(0.35, 1.0, 0.85))
				_spawn_shockwave(player.global_position + Vector3(0, 1.2, -1.0), AMBER, 110.0)
				_screen_flash(Color(AMBER, 0.06), 0.22)
		else:
			correct += 1
			_check_boss_shield()
			if not is_endless and int(lvl.get("target_correct", 20)) >= 10 and int(lvl.get("target_correct", 20)) - correct == 3 and not final_sprint_announced:
				final_sprint_announced = true
				_notice(I18n.t("HUD_FINAL_SPRINT", "★ 最後衝線！最後 3 題！"))
				sfx("star", 1.28, -2.0)
		_set_combo(combo + 1)
		if was_dashing:
			dash_hits += 1
		if is_flash:
			perfect_hits += 1
			if not ctrl.is_braking():
				ctrl.speed = minf(ctrl.max_speed, ctrl.speed + 3.5 / 3.6)
		impact_lead = Feedback.fx_correct(self, r.stones[hit], result == "shield", shield_broke, was_dashing or is_overclock)
		if is_endless:
			var hit_pts: int = int(120.0 * (1.0 + float(mini(combo, 30)) * 0.1) * (1.0 + ctrl.kmh() / 50.0) * (1.25 if is_flash else 1.0))
			var extra_pts := (150 if was_dashing else 0) + (300 if is_overclock else 0)
			endless_score += hit_pts + extra_pts
			if is_overclock:
				heal(10)
				_hearts_fx(Color(0.2, 1.0, 0.4))
				sfx("heal", 1.0, -6.0)
				_float_text(I18n.t("HUD_OVERCLOCK_ENDLESS", "超頻破碑！ +%d · HP +10") % (hit_pts + extra_pts), AMBER)
			elif was_dashing:
				_float_text(I18n.t("HUD_SONIC_SMASH_ENDLESS", "音速破碑！ +%d") % (hit_pts + extra_pts), Color(0.28, 0.96, 1.0))
			elif is_flash:
				_float_text(I18n.t("HUD_FLASH_HIT", "★ 神速命中！") + " +%d" % hit_pts, Color(0.55, 1.0, 0.85))
			else:
				_float_text("+%d" % hit_pts, Color(1.0, 0.9, 0.2))
			if combo > 0 and combo % 10 == 0:
				var heal_amt := 15
				hp_delay_wait = 0.0
				heal(heal_amt)
				_hearts_fx(Color(0.2, 1.0, 0.4))
				rumble(0.35, 0.5, 0.2)
				_notice(I18n.t("HUD_ENDLESS_HEAL", "連擊獎勵！HP +%d") % heal_amt)
				sfx("heal", 1.0, -6.0)
			elif correct_heal > 0 and hp < max_hp:
				heal(correct_heal)
				_hp_regen_pulse()
			if not is_drill and not run_assisted:
				if correct >= 10: check_achievement("endless_runner")
				if correct >= 30: check_achievement("endless_survivor")
				if player_dist >= 1000.0: check_achievement("endless_marathon")
		else:
			if was_dashing:
				shield_bonus += 0.35
			if is_overclock:
				shield_bonus += 1.0
			if not shield_broke:
				if is_overclock:
					_float_text(I18n.t("HUD_OVERCLOCK_CLEAR", "超頻破碑！ -%.1f 秒") % 1.0, AMBER)
				elif was_dashing:
					_float_text(I18n.t("HUD_SONIC_SMASH", "音速破碑！ -%.2f 秒") % 0.35, Color(0.28, 0.96, 1.0))
				elif is_flash:
					_float_text(I18n.t("HUD_FLASH_HIT", "★ 神速命中！"), Color(0.55, 1.0, 0.85))
			if combo > 0 and combo % 10 == 0 and hp < max_hp:
				heal(10)
				_hearts_fx(Color(0.2, 1.0, 0.4))
				sfx("heal", 1.0, -6.0)
				_notice(I18n.t("HUD_ENDLESS_HEAL", "連擊獎勵！HP +%d") % 10)
			elif correct_heal > 0 and hp < max_hp:
				heal(correct_heal)
				_hp_regen_pulse()
		if _is_recovery_row(r):
			if is_endless:
				var restore := mini(RECOVERY_HP, max_hp - hp)
				heal(restore)
				_notice(I18n.t("HUD_RECOVERY_HP", "回擊成功 · HP +%d") % restore)
			else:
				var recovered := minf(RECOVERY_SECONDS, maxf(0.0, penalty - recovery_bonus))
				recovery_bonus += recovered
				_notice(I18n.t("HUD_RECOVERY_TIME", "回擊成功 · -%.2f 秒") % recovered)
			sfx("heal", 1.10, -7.0)
	else:
		result = "wrong"
		wrong += 1
		var added_time := float(lvl.get("wrong_penalty_s", 2.0))
		penalty += added_time
		ctrl.scale_speed(float(cfg.get("speed", {}).get("wrong_hit_speed_factor", 0.5)))
		_set_combo(0)
		var wrong_k: String = str(r.kana[hit])
		var wrong_r: String = _romaji(wrong_k)
		_fx_wrong(r.stones[hit], added_time)
		_retry_in_next_row(r, k, r.target)
		break_progress = 0
		damage = wrong_damage
		if is_endless:
			_float_text(I18n.t("FLOAT_WRONG_KANA_ENDLESS", "× %s (%s)  -%d HP") % [wrong_k, wrong_r, damage_after_reduction(wrong_damage)], Color(1.0, 0.2, 0.2))
		else:
			_notice(I18n.t("FLOAT_WRONG_KANA", "× %s (%s)  %+.1f 秒") % [wrong_k, wrong_r, added_time])
	if result == "wrong" or result == "miss":
		var item: Dictionary = review_items.get(k, {"choices": r.kana.duplicate(), "wrong": 0, "missed": 0, "confused_with": ""})
		if result == "wrong":
			item.wrong += 1
			item.confused_with = r.kana[hit]
			item.choices = r.kana.duplicate()
		else:
			item.missed += 1
		review_items[k] = item
	if dev_mode:
		logger.add(r.q, k, result, reaction, ctrl.kmh(), clock())
	if not run_assisted:
		save.record_kana_stat(k, result, reaction)
	# Lethal damage writes the result log immediately.
	take_damage(damage)
	if state == State.RUNNING and (is_endless or (correct < int(lvl.get("target_correct", 20)) and clock() < float(lvl.get("time_limit_s", 60.0)))):
		_activate_next(impact_lead)

## Boss/ultimate: at each threshold of the required count, raise a shield that needs N correct in a row.
func _check_boss_shield() -> void:
	if shield_phase >= shield_thresholds.size():
		return
	var need := int(ceil(float(shield_thresholds[shield_phase]) * float(lvl.target_correct)))
	if correct >= need and correct < int(lvl.target_correct):
		shield_phase += 1
		boss_shield_up = true
		break_progress = 0
		_notice(I18n.t("HUD_SHIELD_RAISE_NOTICE", "護盾展開！"))
		sfx("focus", 0.65, 2.0)
		sfx("tab", 0.75, 1.0)
		_screen_flash(Color(1.0, 0.35, 0.65, 0.14), 0.24)
		rumble(0.45, 0.55, 0.22)

func _finish(cleared: bool, reason := "") -> void:
	if is_endless:
		_finish_endless(reason)
		return
	fail_reason = "" if cleared else (reason if reason != "" else "time_up")
	state = State.CLEARED if cleared else State.FAILED
	result_time = 0.0
	# ctrl.reset() below zeroes the speed, so keep the clearing speed for the
	# "speed_demon" achievement (通關時保持時速 45 km/h 以上).
	var clear_speed_kmh := ctrl.kmh()
	ctrl.reset()
	music.stop()
	voice.stop()
	var stars := Rules.stars_for(clock(), lvl) if cleared else 0
	var new_best := false
	var first_hira_boss := cleared and level_id == "1-BOSS" and not save.cleared_any("1-BOSS")
	last_points = 0
	if cleared:
		if is_daily:
			var daily_res := save.record_daily_clear(100, daily_date)
			last_points = int(daily_res.points_awarded)
			sfx("star", 1.3, -8.0)
			if daily_res.first_today:
				_notice(I18n.t("HUD_DAILY_STREAK_POPUP", "★ 今日特快達成！連續第 %d 天！獲得 +100 點") % daily_res.streak)
		elif is_drill:
			last_points = 0 if lvl.get("focus_review", false) else mini(15, correct / 3)
			save.add_points(last_points)
			sfx("star", 1.0, -8.0)
		else:
			last_record = save.record(level_id, distance, stars, clock(), not run_assisted)
			new_best = bool(last_record.better)
			last_points = Rules.points_for(bool(last_record.first_clear), int(last_record.new_stars), distance_multiplier(), cfg.get("points", {}))
			save.add_points(last_points)
			sfx("star", 1.1, -8.0)
			check_achievement("first_step")
			if not run_assisted and stars == 3:
				check_achievement("three_stars")
			if not run_assisted and hp >= max_hp and wrong == 0 and missed == 0:
				check_achievement("flawless")
			if not run_assisted and clear_speed_kmh >= 45.0:
				check_achievement("speed_demon")
			if not run_assisted and not shield_thresholds.is_empty() and shields_broken >= shield_thresholds.size():
				check_achievement("boss_breaker")
			if str(lvl.get("script", "")) == "kata":
				check_achievement("kata_pioneer")
		var all_hira_cleared := true
		for l in levels:
			if str(l.get("script", "")) == "hira" and not save.cleared_any(str(l.get("id", ""))):
				all_hira_cleared = false
				break
		if all_hira_cleared:
			check_achievement("hira_master")
	else:
		sfx("back")
	if cleared or (not run_assisted and correct + wrong + missed + shields_broken > 0):
		_persist_progress()
	lbl_result_heading.text = I18n.t("TITLE_RESULTS_CLEAR", "通關成功") if cleared else (I18n.t("TITLE_RESULTS_HP", "體力耗盡") if fail_reason == "hp_out" else I18n.t("TITLE_RESULTS_TIME", "時間到"))
	rank_box.visible = not run_assisted
	var grade := "C"
	var grade_col := Color(0.65, 0.72, 0.85)
	if cleared:
		if stars == 3 and wrong == 0 and missed == 0:
			grade = "S+"
			grade_col = Color(1.0, 0.85, 0.2)
		elif stars == 3:
			grade = "S"
			grade_col = Color(1.0, 0.85, 0.2)
		elif stars == 2:
			grade = "A"
			grade_col = AMBER
		else:
			grade = "B"
			grade_col = Color(1.0, 0.45, 0.85)
	lbl_rank.text = grade
	lbl_rank.add_theme_color_override("font_color", grade_col)
	var sb := rank_box.get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		sb.border_color = grade_col
	var knowledge := I18n.knowledge(str(lvl.get("id", "")), str(lvl.get("knowledge", "")))
	res_badge.visible = new_best

	# Populate Visual Dashboard Cards
	if is_daily:
		res_chip_stage.text = str(lvl.name)
	elif is_drill:
		res_chip_stage.text = "★ %s · %s" % [I18n.t("DRILL_TITLE", "假名特訓"), mode_name()]
	else:
		res_chip_stage.text = I18n.t("RESULT_STAGE_MODE", "%s · %s · %s模式") % [str(lvl.get("name", "")), distance_name(), mode_name()]

	lbl_card_time_val.text = I18n.t("RESULT_TIME", "%.2f 秒") % clock()
	var time_subs: Array = []
	if penalty > 0.0:
		time_subs.append(I18n.t("RESULT_PENALTY", "+%.1f 秒罰時") % penalty)
	if shield_bonus + recovery_bonus > 0.0:
		time_subs.append(I18n.t("RESULT_TIME_BONUS", "-%.2f 秒獎勵") % (shield_bonus + recovery_bonus))
	if run_assisted:
		time_subs.append(I18n.t("RESULT_UNRANKED", "練習紀錄"))
	elif cleared and stars < 3:
		var next_limit := float(lvl.star2_s if stars < 2 else lvl.star3_s)
		time_subs.append(I18n.t("RESULTS_NEXT_STAR", "再快 %.2f 秒可達 %d 星").strip_edges() % [maxf(0.0, clock() - next_limit), stars + 1])
	lbl_card_time_sub.text = "  ".join(time_subs)

	lbl_card_acc_val.text = "%d / %d" % [correct, int(lvl.target_correct)]
	if cleared and wrong == 0 and missed == 0:
		lbl_card_acc_sub.text = I18n.t("RESULT_PERFECT", "完美過關")
		lbl_card_acc_sub.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	else:
		lbl_card_acc_sub.text = I18n.t("RESULT_MISTAKES", "答錯 %d・漏答 %d") % [wrong, missed]
		lbl_card_acc_sub.add_theme_color_override("font_color", Color(0.9, 0.6, 0.6))

	lbl_card_combo_val.text = "%d MAX" % best_combo
	if dash_hits > 0 or perfect_hits > 0:
		lbl_card_combo_sub.text = I18n.t("RESULT_COMBO_EXTRA", "體力 %d / %d · 音速 %d · 神速 %d") % [hp, max_hp, dash_hits, perfect_hits]
	else:
		lbl_card_combo_sub.text = I18n.t("RESULT_HP", "體力 %d / %d") % [hp, max_hp]

	lbl_card_pts_val.text = I18n.t("RESULT_POINTS", "+%d 點") % last_points
	var pts_sub_txt := I18n.t("RESULT_BALANCE", "累計持有 %d 點") % save.points()
	if is_daily and cleared:
		pts_sub_txt += I18n.t("DAILY_AWARDED", " · 連續 %d 天") % save.check_daily_status(daily_date).streak
	lbl_card_pts_sub.text = pts_sub_txt

	# Weak Kana Visual Tiles (clickable to hear native audio immediately)
	for child in res_weak_tiles.get_children():
		res_weak_tiles.remove_child(child)
		child.queue_free()

	if not review_items.is_empty():
		res_weak_box.visible = true
		for kana in review_items.keys().slice(0, 8):
			var tile := Button.new()
			var tsb := StyleBoxFlat.new()
			tsb.bg_color = Color(0.12, 0.05, 0.08, 0.90)
			tsb.border_width_left = 2; tsb.border_width_top = 2; tsb.border_width_right = 2; tsb.border_width_bottom = 2
			tsb.border_color = Color(1.0, 0.35, 0.25, 0.85)
			tsb.set_corner_radius_all(6)
			tsb.set_content_margin_all(4)
			var tsb_hov := tsb.duplicate() as StyleBoxFlat
			tsb_hov.bg_color = Color(0.22, 0.09, 0.14, 0.96)
			tsb_hov.border_color = AMBER
			var tsb_prs := tsb.duplicate() as StyleBoxFlat
			tsb_prs.bg_color = Color(0.30, 0.12, 0.18, 0.98)
			tsb_prs.border_color = Color("36ecff")
			tile.add_theme_stylebox_override("normal", tsb)
			tile.add_theme_stylebox_override("hover", tsb_hov)
			tile.add_theme_stylebox_override("pressed", tsb_prs)
			tile.add_theme_stylebox_override("focus", tsb_hov)
			tile.custom_minimum_size = Vector2(76, 82)

			var tvb := VBoxContainer.new()
			tvb.alignment = BoxContainer.ALIGNMENT_CENTER
			tvb.add_theme_constant_override("separation", 0)
			tvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tile.add_child(tvb)

			var klbl := Label.new()
			klbl.text = kana
			klbl.add_theme_font_override("font", Art.FONT_KANA)
			klbl.add_theme_font_size_override("font_size", 36)
			klbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
			klbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			klbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.add_child(klbl)

			var rlbl := Label.new()
			rlbl.text = _romaji(kana)
			rlbl.add_theme_font_override("font", Assets.FONT_HUD)
			rlbl.add_theme_font_size_override("font_size", 18)
			rlbl.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
			rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.add_child(rlbl)

			tile.pressed.connect(play_kana_voice.bind(_romaji(kana)))
			res_weak_tiles.add_child(tile)
	else:
		res_weak_box.visible = false

	# Knowledge capsule
	if not knowledge.is_empty():
		res_knowledge_box.visible = true
		lbl_res_knowledge.text = I18n.t("KNOW_LABEL", "小知識　%s") % knowledge
	else:
		res_knowledge_box.visible = false
	btn_retry.text = I18n.t("BTN_RETRY_DRILL", "再練一次") if is_drill else I18n.t("BTN_RETRY", "重來")
	btn_select.text = I18n.t("BTN_BACK_CHART", "回五十音表") if is_drill else I18n.t("BTN_SELECT", "回選關")
	if is_daily and cleared:
		lbl_result_heading.text = I18n.t("TITLE_DAILY_FINISH", "今日特快完成")
		btn_next.visible = false
		btn_kata_next.visible = false
	elif is_drill and cleared:
		lbl_result_heading.text = I18n.t("TITLE_DRILL_FINISH", "特訓完成")
		btn_next.visible = false
		btn_kata_next.visible = false
	for i in 3:
		var st_child := res_stars.get_child(i) as Label
		st_child.visible = not run_assisted
		st_child.pivot_offset = st_child.custom_minimum_size * 0.5
		st_child.text = "★" if (i < stars and not run_assisted) else "☆"
		st_child.scale = Vector2.ONE
	lbl_center.text = ""
	lbl_hint.text = ""
	var next_available := not is_daily and not is_drill and not is_endless and can_go_next()
	btn_next.visible = next_available
	btn_next.disabled = not next_available
	btn_next.text = I18n.t("BTN_NEXT_HIRA", "繼續平假名") if first_hira_boss else I18n.t("BTN_NEXT", "下一關")
	btn_kata_next.visible = first_hira_boss
	btn_kata_next.text = I18n.t("BTN_START_KATA", "開始片假名")
	_refresh_save_notice()
	btn_review.visible = not review_items.is_empty()
	btn_review.text = I18n.t("BTN_REVIEW", "錯題練習")
	result_actions.move_child(btn_review, 0 if btn_review.visible and not cleared else 2)
	_layout_result_cards()
	pause_box.visible = false
	lbl_hint.visible = true
	touches.clear()
	results_box.visible = true
	results.play_reveal({
		"mode": "normal",
		"cleared": cleared,
		"grade": grade,
		"stars": stars if not run_assisted else 0,
		"time_s": clock(),
		"correct": correct,
		"target": int(lvl.target_correct),
		"best_combo": best_combo,
		"points": last_points,
		"new_best": new_best,
		"perfect": cleared and wrong == 0 and missed == 0,
		"final_texts": [
			lbl_card_time_val.text,
			lbl_card_acc_val.text,
			lbl_card_combo_val.text,
			lbl_card_pts_val.text
		]
	})
	_flush_toasts()
	_update_pad_bar()
	_update_title_prompts()
	(btn_save_retry if progress_pending else (btn_review if btn_review.visible and not cleared else btn_retry)).grab_focus()
	if dev_mode:
		last_saved_path = logger.save("clear" if cleared else fail_reason, elapsed, clock(), stars, hp, speed_mode, distance, last_points, int(lvl.target_correct))
		print("[dev] timing saved: ", last_saved_path)
	lbl_boss.text = ""
	print("[result] %s %s %s%s clock=%.3f elapsed=%.3f penalty=%.1f correct=%d wrong=%d miss=%d stars=%d" % [
		level_id, distance, "CLEAR" if cleared else "FAIL", "" if cleared else "(" + fail_reason + ")", clock(), elapsed, penalty, correct, wrong, missed, stars])

func _persist_progress() -> bool:
	progress_pending = not save.save_file()
	_refresh_save_notice()
	return not progress_pending

func _refresh_save_notice() -> void:
	if btn_save_retry == null:
		return
	btn_save_retry.visible = progress_pending
	var unsaved_tag := I18n.t("UNSAVED_TAG", "（未存檔）")
	lbl_result_heading.text = lbl_result_heading.text.replace(unsaved_tag, "").replace("（未存檔）", "")
	if progress_pending:
		lbl_result_heading.text += unsaved_tag

func _retry_save() -> void:
	if not progress_pending:
		return
	_persist_progress()
	_layout_result_cards()
	if select_box.visible:
		show_select()
	elif shop_box.visible:
		_refresh_shop_ui()
	elif achievements_box.visible:
		_refresh_achievements_ui()
	elif not progress_pending:
		btn_retry.grab_focus()

func add_save_retry(parent: Container) -> void:
	if not progress_pending:
		return
	var retry := _button(I18n.t("BTN_SAVE_RETRY", "重試存檔"))
	_style_button(retry, "btn_small")
	retry.pressed.connect(_retry_save)
	parent.add_child(retry)
	if retry.is_visible_in_tree():
		retry.grab_focus()

func _start_katakana() -> void:
	for i in levels.size():
		if levels[i].get("script") == "kata":
			choose_level(i)
			return

func _open_review() -> void:
	results.open_review()

func _replay_review() -> void:
	results.replay_review()

func _answer_review(button: Button) -> void:
	results.answer_review(button)

func _close_review() -> void:
	results.close_review()

# ---------------------------------------------------------------- feedback
func _spawn_shockwave(at_3d: Vector3, col: Color = Color(0.35, 0.95, 1.0), max_r: float = 160.0) -> void:
	Feedback.spawn_shockwave(self, at_3d, col, max_r)

func _screen_flash(c: Color, duration: float = 0.12) -> void:
	Feedback.screen_flash(self, c, duration)

func _float_text(t: String, c: Color) -> void:
	Feedback.float_text(self, t, c)

func calc_hit_pitch(cmb: int) -> float:
	return Feedback.calc_hit_pitch(self, cmb)

func _fx_correct(st: MeshInstance3D, shield_hit := false, shield_broke := false, super_hit := false) -> float:
	return Feedback.fx_correct(self, st, shield_hit, shield_broke, super_hit)

## Multi-chunk 3D fracture trajectory with glowing break surfaces.
func _fx_wrong(st: MeshInstance3D, added_time: float) -> void:
	Feedback.fx_wrong(self, st, added_time)

func _fx_miss(added_time: float) -> void:
	Feedback.fx_miss(self, added_time)

# ---------------------------------------------------------------- view
func _update_view(dt: float) -> void:
	var scene_travel := player_dist * STREET_DISTANCE_SCALE
	var art_scale := _layout_street()
	var view_width := get_viewport().get_visible_rect().size.x
	var runner_depth := STREET_CAMERA_DISTANCE - RUNNER_FOREGROUND_OFFSET
	var usable_half_width := view_width * 0.48 * runner_depth / (STREET_FOCAL_PX * art_scale)
	var pose_half_width: float = Art.RUNNER_CELL.x * runner.px * 0.5
	var outer_lane := maxf(absf(lane_x(0)), absf(lane_x(lane_count - 1)))
	# The crop can narrow the presentation of the lanes without squeezing the glyphs.
	var lane_frame_scale := clampf((usable_half_width - pose_half_width) / maxf(lane_w, outer_lane), 0.6, 1.0)
	if state == State.RUNNING and not _reduced_motion():
		cam_x = lerpf(cam_x, player_x * lane_frame_scale * 0.12, minf(1.0, dt * 8.0))
		var bank_target := clampf((lane_x(lane) - player_x) / lane_w, -1.0, 1.0) * -0.016
		cam_roll = lerpf(cam_roll, bank_target, minf(1.0, dt * 12.0))
		cam_kick_y = move_toward(cam_kick_y, 0.0, dt * 0.65)
	else:
		cam_x = 0.0
		cam_roll = 0.0
		cam_kick_y = 0.0
	cam.position = Vector3(cam_x, STREET_CAMERA_HEIGHT + cam_kick_y, STREET_CAMERA_DISTANCE - scene_travel)
	cam.rotation.z = cam_roll
	(street_rect.material as ShaderMaterial).set_shader_parameter("travel_m", 0.0 if _reduced_motion() else scene_travel)
	cyber_street.update(scene_travel)
	fever_visual = move_toward(fever_visual, 1.0 if fever_active else 0.0, maxf(dt, 0.0) * 3.5)
	cyber_street.set_effects(player_x * lane_frame_scale, fever_visual, 1.0 if dash_timer > 0.0 else 0.0)
	player.position = Vector3(player_x * lane_frame_scale, 0.0, RUNNER_FOREGROUND_OFFSET - scene_travel)
	var active_r = active_row()
	var st_rim: Color = _current_stone_style().get("rim", Color("36ecff"))
	for row in rows:
		if not row.resolved:
			var is_active_row: bool = (active_r != null and row == active_r)
			for i in row.stones.size():
				var st: MeshInstance3D = row.stones[i]
				st.position.x = lane_x(i) * lane_frame_scale
				if is_active_row:
					var aimed := state == State.RUNNING and absf(player_x - lane_x(i)) < (player_w + stone_w) * 0.5
					var target_scale := Vector3(1.06, 1.06, 1.06) if aimed else Vector3.ONE
					st.scale = st.scale.lerp(target_scale, minf(1.0, dt * 16.0)) if dt > 0.0 else target_scale
					var ff := st.get_node_or_null("FocusFrame") as Label3D
					if ff != null:
						ff.modulate = Color(1.0, 0.96, 0.65) if aimed else st_rim
						ff.scale = Vector3(1.18, 1.18, 1.0) if aimed else Vector3.ONE
				else:
					st.scale = Vector3.ONE
	if boss_shield_mesh != null:
		var ar = active_r
		var show_barrier := state == State.RUNNING and boss_shield_up and ar != null
		boss_shield_mesh.visible = show_barrier
		if show_barrier:
			var pulse := 0.72 + 0.24 * sin(elapsed * 7.5)
			boss_shield_mesh.position = Vector3(0.0, 1.12, ar.node.position.z + 0.42)
			boss_shield_mesh.scale = Vector3(lane_frame_scale, 1.0, 1.0)
			if boss_shield_mat != null:
				boss_shield_mat.set_shader_parameter("damage_ratio", float(break_progress) / maxf(1.0, float(break_chain)))
				boss_shield_mat.set_shader_parameter("pulse", pulse)
	if runner != null:
		var lean := clampf((lane_x(lane) - player_x) / lane_w, -1.0, 1.0)
		runner.rotation.z = 0.0 if runner.anim.begins_with("lane") else -lean * 0.08
		if state != State.PAUSED:
			runner.tick(dt, ctrl.kmh() * (1.35 if dash_timer > 0.0 else 1.0))
		if state == State.RUNNING:
			var target_idle := ctrl.kmh() < 1.0
			if ctrl.is_braking() and ctrl.speed > 0.2:
				if runner.anim != "brake" and not runner.is_one_shot():
					runner.play_once("brake", true)
			else:
				if runner.is_one_shot() and runner.anim == "brake":
					runner.release_hold("idle" if target_idle else "run")
			if not runner.is_one_shot():
				if target_idle:
					runner.set_loop("idle")
				elif (ctrl.is_accelerating() and ctrl.speed < ctrl.max_speed - 0.01) or dash_timer > 0.0:
					runner.set_loop("accel")
				else:
					runner.set_loop("run")
		elif state != State.PAUSED:
			if runner.is_one_shot() and runner.anim == "brake":
				runner.release_hold("idle")
			runner.set_loop("idle")
	if runner_trail != null:
		var trail_on := state == State.RUNNING and (ctrl.kmh() > 16.0 or dash_timer > 0.0) and not _reduced_motion()
		runner_trail.emitting = trail_on
		if trail_on:
			if dash_timer > 0.0:
				runner_trail.color = Color(0.55, 0.98, 1.0, 0.98)
			elif fever_active:
				runner_trail.color = Color(1.0, 0.86, 0.25, 0.94)
			else:
				var aura_id := str(save.get_equipped_aura())
				var aura_data: Dictionary = AURAS.get(aura_id, AURAS.default)
				runner_trail.color = aura_data.get("trail_color", Color(0.22, 0.94, 1.0, 0.78))
	if petals != null:
		var view_size := get_viewport().get_visible_rect().size
		petals.position = Vector2(view_size.x * 0.5, -20.0)
		petals.emission_rect_extents = Vector2(maxf(480.0, view_size.x * 0.6), 40.0)
		petals.emitting = not _reduced_motion()
	if speedlines_mat != null:
		var kmh := ctrl.kmh()
		var target_intensity := 0.0
		if state == State.RUNNING and (kmh > 38.0 or fever_active or dash_timer > 0.0) and not _reduced_motion():
			if dash_timer > 0.0:
				target_intensity = 0.55
			else:
				target_intensity = clampf((kmh - 36.0) / 28.0, 0.0, 1.0) * (0.42 if fever_active else 0.28)
		speedlines_intensity = move_toward(speedlines_intensity, target_intensity, dt * (8.0 if dash_timer > 0.0 else 3.8))
		speedlines_mat.set_shader_parameter("intensity", speedlines_intensity)
		if dash_timer > 0.0:
			speedlines_mat.set_shader_parameter("line_color", Color(0.65, 0.98, 1.0, 0.95))
		elif fever_active or combo >= 10:
			speedlines_mat.set_shader_parameter("line_color", Color(1.0, 0.84, 0.26, 0.92))
		elif ctrl.locked:
			speedlines_mat.set_shader_parameter("line_color", Color(0.25, 1.0, 0.82, 0.82))
		else:
			speedlines_mat.set_shader_parameter("line_color", Color(0.22, 0.90, 1.0, 0.78))

func _update_hud() -> void:
	var tutorial := is_tutorial_active()
	var running := state == State.RUNNING and not tutorial
	for stat in [timer_panel, lbl_count, hearts_box]:
		stat.visible = running
	_refresh_hp_bar()
	shield_box.visible = running and not shield_thresholds.is_empty()
	if shield_box.visible:
		lbl_boss.text = (I18n.t("HUD_SHIELD_CHAIN", "護盾・連對 %d/%d") % [break_progress, break_chain]) if boss_shield_up else (I18n.t("HUD_SHIELD_BROKEN_CNT", "護盾・已破 %d/%d") % [shields_broken, shield_thresholds.size()])
		lbl_boss.add_theme_color_override("font_color", AMBER if boss_shield_up else MUTED)
	combo_badge.visible = running and not lbl_combo.text.is_empty()
	lbl_listen.visible = running
	var question = active_row() if running else null
	var recovering: bool = question != null and _is_recovery_row(question)
	lbl_listen.text = I18n.t("HUD_RETRY_CUE", "回擊") if recovering else I18n.t("HUD_LISTEN", "聽音")
	lbl_listen.add_theme_color_override("font_color", UiTheme.SIGN_ACCENT if recovering else UiTheme.SIGN_PAPER)
	var dash_range := maxf(ctrl.speed, ctrl.max_speed * DASH_SPEED_MULTIPLIER) * DASH_SECONDS
	var dash_distance: float = float(question.dist) - player_dist if question != null else INF
	lbl_dash_ready.visible = running and _can_dash(question) and dash_distance > 0.0 and dash_distance <= dash_range
	if lbl_dash_ready.visible:
		var shortcut := "R3" if current_input_device == "joypad" else ("↑" if current_input_device == "touch" else "Shift")
		lbl_dash_ready.text = "%s  ·  %s" % [I18n.t("HUD_DASH_READY", "突進"), shortcut]
	var goal := int(lvl.get("target_correct", 20))
	route_progress.visible = running and not is_endless
	route_progress.max_value = maxi(1, goal)
	route_progress.value = correct
	lbl_hint.visible = running
	lbl_notice.visible = running
	lbl_float.visible = running
	judge.visible = running
	ready_box.visible = state == State.READY and not tutorial
	menu_shade.visible = title_box.visible or results_box.visible or review_box.visible or chart_box.visible or select_box.visible or settings_box.visible or (shop_box != null and shop_box.visible) or (achievements_box != null and achievements_box.visible) or (endless_box != null and endless_box.visible)
	go_box.visible = running and clock() < 0.5
	var playing := state == State.RUNNING or state == State.READY
	var road_visible := playing or state == State.PAUSED
	player.visible = road_visible
	for row in rows:
		row.node.visible = road_visible
	for b in [btn_accel, btn_brake]:
		b.visible = playing
	btn_pause.visible = state == State.RUNNING
	btn_voice.visible = state == State.RUNNING
	btn_lock.visible = running and speed_mode == "race"
	speedo.visible = playing and not tutorial
	lbl_lock_kmh.text = ("%d" % roundi(ctrl.lock_kmh())) if ctrl.locked else ""
	_set_btn_lit(btn_lock, ctrl.locked)
	_set_btn_lit(btn_accel, ctrl.is_accelerating())
	_set_btn_lit(btn_brake, ctrl.is_braking())
	if is_endless:
		lbl_time.text = "%d 分・%.0fm" % [endless_score, player_dist]
		lbl_count.text = "擊破 %d・W%d" % [correct, endless_tier + 1]
	else:
		var limit := float(lvl.get("time_limit_s", 60.0))
		lbl_time.text = "%.1f / %d" % [clock(), int(limit)]
		lbl_count.text = "%d / %d" % [correct, goal]
	if speed_mode == "step":
		lbl_speed.text = "%d → %d\nkm/h" % [roundi(ctrl.kmh()), roundi(ctrl.target_kmh())]
	else:
		lbl_speed.text = "%d km/h" % roundi(ctrl.kmh())
	lbl_speed.add_theme_color_override("font_color", AMBER if fever_active else INK)
	if speed_fill != null and speedo != null:
		var top_kmh := maxf(60.0, ctrl.max_speed * 3.6)
		var spd_ratio := clampf(ctrl.kmh() / top_kmh, 0.0, 1.0)
		speed_fill.offset_right = maxf(6.0, (speedo.size.x - 12.0) * spd_ratio + 6.0)
		if fever_active:
			speed_fill.color = Color(1.0, 0.82, 0.22, 0.56 + 0.14 * sin(elapsed * 12.0))
		else:
			speed_fill.color = Color(1.0, 0.35, 0.65, 0.38) if spd_ratio >= 0.78 else Color(0.14, 0.86, 1.0, 0.30)
		if speedo_arc_mat != null:
			var arc_col := Color(1.0, 0.84, 0.24) if fever_active else (Color(0.24, 0.98, 0.80) if ctrl.locked else (Color(1.0, 0.36, 0.72) if spd_ratio >= 0.78 else Color(0.22, 0.94, 1.0)))
			speedo_arc_mat.set_shader_parameter("speed_ratio", spd_ratio)
			speedo_arc_mat.set_shader_parameter("arc_color", arc_col)
			speedo_arc_mat.set_shader_parameter("glow_boost", 1.18 if fever_active else 1.0)
	lbl_dev.visible = dev_mode
	if dev_mode:
		var last := ""
		if logger.entries.size() > 0:
			var e: Dictionary = logger.entries[-1]
			last = "last Q%d %s %s %.2fs" % [e.q, e.target, e.result, e.reaction_s]
		lbl_dev.text = "[DEV TIMING]\nrun %.2f  pen %.1f\ndist %.1f m\nspeed %.1f km/h\n%s\navg ok %.2fs\nW%d M%d\n%s" % [
			elapsed, penalty, player_dist, ctrl.kmh(), last, logger.avg_reaction("success"), wrong, missed,
			("saved: " + last_saved_path.get_file()) if last_saved_path != "" else ""]

# ---------------------------------------------------------------- input
func change_lane(dir: int) -> void:
	var n := clampi(lane + dir, 0, lane_count - 1)
	if n != lane:
		if runner != null and not runner.is_one_shot():
			runner.play_once("lane_left" if dir < 0 else "lane_right")
		lane = n
		sfx("shift", 1.0, -4.0)

func replay_voice() -> void:
	if state == State.RUNNING:
		var r = active_row()
		if r != null:
			if is_tutorial_active() and tutorial_step == TUTORIAL_ROWS.size() - 1:
				tutorial_replayed = true
				_refresh_tutorial(I18n.t("TUT_REPLAY_DONE"))
			play_voice(r)

func _hit(c: Control, pos: Vector2) -> bool:
	return c.visible and c.get_global_rect().grow(8.0).has_point(pos)

func _set_pedal(brake: bool, source: String, pressed: bool) -> void:
	var sources := brake_sources if brake else accel_sources
	if pressed:
		if sources.has(source):
			return
		sources[source] = true
		if brake:
			ctrl.brake_press()
		else:
			ctrl.press()
	elif sources.erase(source) and sources.is_empty():
		if brake:
			ctrl.brake_release()
		else:
			ctrl.release()

## Multi-touch: each finger is tracked by index. A finger that starts on a
## button drives that button; any other finger swipes. The accelerate finger
## can also swipe sideways to change lanes while staying on the gas.
func _touch(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if title_box != null and title_box.visible:
				start_from_title(); return
			if state == State.RUNNING and _hit(btn_pause, ev.position):
				pause_game(); return
			if state == State.RUNNING and _hit(btn_voice, ev.position):
				replay_voice(); return
			if state == State.RUNNING and _hit(btn_lock, ev.position):
				ctrl.toggle_lock(); return
			var started_on_track := state == State.RUNNING
			if state == State.READY:
				start_run()
			if state != State.RUNNING:
				return
			var role := "swipe"
			if _hit(btn_accel, ev.position): role = "accel"
			elif _hit(btn_brake, ev.position): role = "brake"
			touches[ev.index] = {"role": role, "anchor": ev.position, "allow_tap": started_on_track}
			if role != "swipe":
				_set_pedal(role == "brake", "touch:%d" % ev.index, true)
		else:
			if not touches.has(ev.index):
				return
			var t: Dictionary = touches[ev.index]
			touches.erase(ev.index)
			if t.role != "swipe":
				_set_pedal(t.role == "brake", "touch:%d" % ev.index, false)
			elif state == State.RUNNING and t.get("allow_tap", false) and not ev.canceled and ev.position.distance_to(t.anchor) < swipe_min * 0.5:
				var view := get_viewport().get_visible_rect()
				var relative: Vector2 = (ev.position - view.position) / view.size
				if relative.y >= 0.3 and relative.y <= 0.82:
					if relative.x < 0.32:
						change_lane(-1)
					elif relative.x > 0.68:
						change_lane(1)
	elif ev is InputEventScreenDrag:
		if state != State.RUNNING or not touches.has(ev.index):
			return
		var t: Dictionary = touches[ev.index]
		if t.role == "brake":
			return
		var dx: float = ev.position.x - t.anchor.x
		var dy: float = ev.position.y - t.anchor.y
		if Vector2(dx, dy).length() >= swipe_min * 0.5:
			t.allow_tap = false
		if absf(dx) >= swipe_min and absf(dx) > absf(dy) * 1.5:
			change_lane(1 if dx > 0 else -1)
			t.anchor = ev.position
		elif t.role == "swipe" and dy <= -swipe_min * 1.4 and absf(dy) > absf(dx) * 1.6:
			trigger_dash()
			t.anchor = ev.position

func _input(ev: InputEvent) -> void:
	if is_transitioning:
		get_viewport().set_input_as_handled()
		return
	if results_box != null and results_box.visible and results != null and results.is_revealing() and result_time > 0.18:
		var skip_tap: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
			or (ev is InputEventScreenTouch and ev.pressed) \
			or (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_SPACE, KEY_ENTER]) \
			or (ev is InputEventJoypadButton and ev.pressed and ev.button_index in [JOY_BUTTON_A, JOY_BUTTON_START])
		if skip_tap:
			var focus: Control = get_viewport().gui_get_focus_owner()
			var choosing_action := false
			if result_time > 0.4:
				if ev is InputEventMouseButton or ev is InputEventScreenTouch:
					for button in result_actions.get_children():
						if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(ev.position):
							choosing_action = true
							break
				elif ev.is_action("ui_accept"):
					choosing_action = focus != null and result_actions.is_ancestor_of(focus)
			results.skip_reveal()
			if choosing_action:
				return
			sfx("tap", 1.1, -8.0)
			get_viewport().set_input_as_handled()
			return
	if (results_box.visible or tutorial_actions.is_visible_in_tree()) and result_time <= 0.4 and ev.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventJoypadButton and review_box.visible and btn_review_next.disabled \
			and ev.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT]:
		_set_input_device("joypad")
		_handle_joy_button(ev)
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		# Real touchscreen input (not mouse emulation) switches the prompts to touch.
		if ev is InputEventScreenTouch and ev.pressed and DisplayServer.is_touchscreen_available():
			_set_input_device("touch")
		if state == State.TITLE:
			# "點擊畫面開始": a tap outside the menu buttons starts the game.
			if ev is InputEventScreenTouch and ev.pressed:
				var over_button := false
				for b in [btn_title_start, btn_title_tutorial, btn_title_chart, btn_title_settings, btn_title_quit]:
					if b != null and is_instance_valid(b) and _hit(b, ev.position):
						over_button = true
						break
				if not over_button:
					start_from_title()
					get_viewport().set_input_as_handled()
			return
		if state == State.READY or state == State.RUNNING:
			_touch(ev)
			get_viewport().set_input_as_handled()

func _setup_input_map() -> void:
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	InputMap.action_add_event(&"ui_accept", confirm)
	var bindings: Dictionary = {
		"game_accelerate": [
			{"type": "key", "key": KEY_SPACE},
			{"type": "key", "key": KEY_W},
			{"type": "key", "key": KEY_UP},
			{"type": "key", "key": KEY_ENTER},
			{"type": "joy_button", "button": JOY_BUTTON_A},
			{"type": "joy_button", "button": JOY_BUTTON_RIGHT_SHOULDER},
			{"type": "joy_axis", "axis": JOY_AXIS_TRIGGER_RIGHT, "axis_value": 1.0}
		],
		"game_brake": [
			{"type": "key", "key": KEY_S},
			{"type": "key", "key": KEY_DOWN},
			{"type": "joy_button", "button": JOY_BUTTON_B},
			{"type": "joy_button", "button": JOY_BUTTON_LEFT_SHOULDER},
			{"type": "joy_axis", "axis": JOY_AXIS_TRIGGER_LEFT, "axis_value": 1.0}
		],
		"game_lane_left": [
			{"type": "key", "key": KEY_A},
			{"type": "key", "key": KEY_LEFT},
			{"type": "joy_button", "button": JOY_BUTTON_DPAD_LEFT}
		],
		"game_lane_right": [
			{"type": "key", "key": KEY_D},
			{"type": "key", "key": KEY_RIGHT},
			{"type": "joy_button", "button": JOY_BUTTON_DPAD_RIGHT}
		],
		"game_lock": [
			{"type": "key", "key": KEY_F},
			{"type": "joy_button", "button": JOY_BUTTON_X},
			{"type": "joy_button", "button": JOY_BUTTON_LEFT_STICK}
		],
		"game_dash": [
			{"type": "key", "key": KEY_SHIFT},
			{"type": "key", "key": KEY_K},
			{"type": "joy_button", "button": JOY_BUTTON_RIGHT_STICK}
		],
		"game_voice": [
			{"type": "key", "key": KEY_E},
			{"type": "joy_button", "button": JOY_BUTTON_Y}
		],
		"game_pause": [
			{"type": "key", "key": KEY_ESCAPE},
			{"type": "key", "key": KEY_P},
			{"type": "joy_button", "button": JOY_BUTTON_START}
		]
	}
	for action_name: String in bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for entry: Dictionary in bindings[action_name]:
			var ev: InputEvent = null
			if entry.type == "key":
				var k := InputEventKey.new()
				k.keycode = entry.key
				ev = k
			elif entry.type == "joy_button":
				var jb := InputEventJoypadButton.new()
				jb.button_index = entry.button
				ev = jb
			elif entry.type == "joy_axis":
				var ja := InputEventJoypadMotion.new()
				ja.axis = entry.axis
				ja.axis_value = entry.axis_value
				ev = ja
			if ev != null:
				InputMap.action_add_event(action_name, ev)

func _handle_joy_motion(ev: InputEventJoypadMotion) -> void:
	match ev.axis:
		JOY_AXIS_LEFT_X:
			if ev.axis_value < -0.5:
				if not joy_axis_x_steered:
					joy_axis_x_steered = true
					if state == State.RUNNING:
						change_lane(-1)
			elif ev.axis_value > 0.5:
				if not joy_axis_x_steered:
					joy_axis_x_steered = true
					if state == State.RUNNING:
						change_lane(1)
			elif absf(ev.axis_value) < 0.25:
				joy_axis_x_steered = false
		JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT:
			var brake := ev.axis == JOY_AXIS_TRIGGER_LEFT
			var source := "trigger:%d:%d" % [ev.device, ev.axis]
			if ev.axis_value > 0.3:
				if not brake and state == State.READY:
					start_run()
				if state == State.RUNNING:
					_set_pedal(brake, source, true)
			elif ev.axis_value < 0.15:
				_set_pedal(brake, source, false)

func _handle_joy_button(ev: InputEventJoypadButton) -> void:
	var source := "pad:%d:%d" % [ev.device, ev.button_index]
	var in_result := state == State.CLEARED or state == State.FAILED
	var in_subpanel := (settings_box != null and settings_box.visible) \
		or (shop_box != null and shop_box.visible) \
		or (achievements_box != null and achievements_box.visible) \
		or (endless_box != null and endless_box.visible) \
		or (chart_box != null and chart_box.visible)
	match ev.button_index:
		JOY_BUTTON_A:
			if ev.pressed:
				if title_box != null and title_box.visible:
					if get_viewport().gui_get_focus_owner() == null:
						start_from_title()
				elif endless_box != null and endless_box.visible:
					start_endless()
				elif chart_box != null and chart_box.visible and chart_tab == "drill" and btn_drill_start != null and btn_drill_start.has_focus():
					start_custom_drill()
				elif review_box.visible:
					if review_choices.size() > 1 and review_choices[1].visible and not review_choices[1].disabled:
						_answer_review(review_choices[1])
				elif state == State.READY:
					start_run()
					_set_pedal(false, source, true)
				elif state == State.RUNNING:
					_set_pedal(false, source, true)
				elif state == State.PAUSED:
					resume()
				elif in_result:
					if results != null and results.is_revealing():
						if result_time > 0.18:
							results.skip_reveal()
							sfx("tap", 1.1, -8.0)
					elif btn_kata_next.visible:
						_start_katakana()
					elif btn_next.visible:
						go_next_level()
					else:
						reset_run()
			else:
				if state == State.RUNNING:
					_set_pedal(false, source, false)
		JOY_BUTTON_RIGHT_SHOULDER:
			if ev.pressed:
				if select_box.visible and not in_subpanel:
					_select_kana_tab("kata")
				elif state == State.READY:
					start_run()
					_set_pedal(false, source, true)
				elif state == State.RUNNING:
					_set_pedal(false, source, true)
			else:
				if state == State.RUNNING:
					_set_pedal(false, source, false)
		JOY_BUTTON_B:
			if ev.pressed:
				if chart_box != null and chart_box.visible:
					hide_chart()
				elif achievements_box != null and achievements_box.visible:
					hide_achievements()
				elif shop_box != null and shop_box.visible:
					hide_shop()
				elif endless_box != null and endless_box.visible:
					hide_endless()
				elif review_box.visible:
					_close_review()
				elif state == State.RUNNING:
					_set_pedal(true, source, true)
				elif state == State.PAUSED:
					leave_run()
				elif settings_box.visible:
					hide_settings()
				elif in_result or state == State.READY:
					leave_run()
			else:
				if state == State.RUNNING:
					_set_pedal(true, source, false)
		JOY_BUTTON_LEFT_SHOULDER:
			if ev.pressed:
				if select_box.visible and not in_subpanel:
					_select_kana_tab("hira")
				elif state == State.RUNNING:
					_set_pedal(true, source, true)
			else:
				if state == State.RUNNING:
					_set_pedal(true, source, false)
		JOY_BUTTON_DPAD_UP:
			if ev.pressed:
				if state == State.READY:
					start_run()
					_set_pedal(false, source, true)
				elif state == State.RUNNING:
					_set_pedal(false, source, true)
			else:
				if state == State.RUNNING:
					_set_pedal(false, source, false)
		JOY_BUTTON_DPAD_DOWN:
			if ev.pressed:
				if review_box.visible:
					if review_choices.size() > 1 and review_choices[1].visible and not review_choices[1].disabled:
						_answer_review(review_choices[1])
				elif state == State.RUNNING:
					_set_pedal(true, source, true)
			else:
				if state == State.RUNNING:
					_set_pedal(true, source, false)
		JOY_BUTTON_DPAD_LEFT:
			if ev.pressed:
				if review_box.visible:
					if review_choices.size() > 0 and review_choices[0].visible and not review_choices[0].disabled:
						_answer_review(review_choices[0])
				elif state == State.RUNNING:
					change_lane(-1)
		JOY_BUTTON_DPAD_RIGHT:
			if ev.pressed:
				if review_box.visible:
					if review_choices.size() > 2 and review_choices[2].visible and not review_choices[2].disabled:
						_answer_review(review_choices[2])
				elif state == State.RUNNING:
					change_lane(1)
		JOY_BUTTON_X, JOY_BUTTON_LEFT_STICK:
			if ev.pressed:
				if review_box.visible:
					if review_choices.size() > 0 and review_choices[0].visible and not review_choices[0].disabled:
						_answer_review(review_choices[0])
				elif state == State.RUNNING:
					ctrl.toggle_lock()
				elif in_result or state == State.PAUSED:
					reset_run()
				elif select_box.visible and not in_subpanel and _meta_unlocked():
					show_achievements()
		JOY_BUTTON_RIGHT_STICK:
			if ev.pressed and state == State.RUNNING:
				trigger_dash()
		JOY_BUTTON_Y:
			if ev.pressed:
				if title_box != null and title_box.visible:
					show_settings()
				elif review_box.visible:
					_replay_review()
				elif state == State.RUNNING:
					replay_voice()
				elif in_result:
					if btn_review.visible:
						_open_review()
				elif select_box.visible and not in_subpanel:
					show_shop()
		JOY_BUTTON_START:
			if ev.pressed:
				if title_box != null and title_box.visible:
					start_from_title()
				elif endless_box != null and endless_box.visible:
					start_endless()
				elif state == State.RUNNING:
					pause_game()
				elif state == State.PAUSED:
					resume()
				elif select_box.visible and not in_subpanel and _meta_unlocked():
					show_endless()
		JOY_BUTTON_BACK:
			if ev.pressed:
				if chart_box != null and chart_box.visible:
					hide_chart()
				elif title_box != null and title_box.visible:
					get_tree().quit()
				elif achievements_box != null and achievements_box.visible:
					hide_achievements()
				elif shop_box != null and shop_box.visible:
					hide_shop()
				elif endless_box != null and endless_box.visible:
					hide_endless()
				elif review_box.visible:
					_close_review()
				elif settings_box.visible:
					hide_settings()
				elif select_box.visible and not in_subpanel:
					fade_transition(func(): show_title(), 0.2, 0.2)
				elif state == State.RUNNING:
					pause_game()
				elif state == State.PAUSED or in_result:
					leave_run()

func _unhandled_input(ev: InputEvent) -> void:
	if is_transitioning:
		return
	if ev is InputEventJoypadMotion:
		if absf(ev.axis_value) > 0.35:
			_set_input_device("joypad")
		_handle_joy_motion(ev)
		return
	if ev is InputEventJoypadButton:
		_set_input_device("joypad")
		_handle_joy_button(ev)
		return
	if (ev is InputEventKey and not ev.echo) or (ev is InputEventMouseButton and ev.pressed):
		_set_input_device("keyboard")
	if not (ev is InputEventKey) or ev.echo:
		return
	if review_box.visible:
		if ev.pressed and ev.keycode == KEY_ESCAPE:
			_close_review()
		elif ev.pressed and ev.keycode == KEY_E:
			_replay_review()
		elif ev.pressed and ev.keycode in [KEY_1, KEY_2, KEY_3]:
			var choice := review_choices[ev.keycode - KEY_1]
			if choice.visible and not choice.disabled:
				_answer_review(choice)
		return
	var in_result := state == State.CLEARED or state == State.FAILED
	if title_box != null and title_box.visible:
		if ev.pressed and (ev.keycode == KEY_SPACE or ev.keycode == KEY_ENTER):
			if get_viewport().gui_get_focus_owner() == null:
				start_from_title()
			return
		elif ev.pressed and ev.keycode == KEY_ESCAPE:
			get_tree().quit()
			return
	var source := "key:%d" % ev.keycode
	match ev.keycode:
		KEY_SPACE:
			if ev.pressed:
				if in_result:
					if results != null and results.is_revealing():
						if result_time > 0.18:
							results.skip_reveal()
							sfx("tap", 1.1, -8.0)
					elif result_time > 0.4:
						reset_run()
				elif state == State.READY:
					start_run(); _set_pedal(false, source, true)
				elif state == State.RUNNING:
					_set_pedal(false, source, true)
			else:
				_set_pedal(false, source, false)
		KEY_W, KEY_UP:
			if ev.pressed:
				if state == State.READY:
					start_run(); _set_pedal(false, source, true)
				elif state == State.RUNNING:
					_set_pedal(false, source, true)
			else:
				_set_pedal(false, source, false)
		KEY_S, KEY_DOWN:
			if ev.pressed and state == State.RUNNING: _set_pedal(true, source, true)
			elif not ev.pressed: _set_pedal(true, source, false)
		KEY_A, KEY_LEFT:
			if ev.pressed and state == State.RUNNING: change_lane(-1)
		KEY_D, KEY_RIGHT:
			if ev.pressed and state == State.RUNNING: change_lane(1)
		KEY_F:
			if ev.pressed and state == State.RUNNING: ctrl.toggle_lock()
		KEY_SHIFT, KEY_K:
			if ev.pressed and state == State.RUNNING: trigger_dash()
		KEY_E:
			if ev.pressed: replay_voice()
		KEY_ESCAPE, KEY_P:
			if ev.pressed:
				if state == State.RUNNING: pause_game()
				elif state == State.PAUSED: resume()
				elif ev.keycode == KEY_ESCAPE:
					if chart_box != null and chart_box.visible: hide_chart()
					elif achievements_box != null and achievements_box.visible: hide_achievements()
					elif shop_box != null and shop_box.visible: hide_shop()
					elif endless_box != null and endless_box.visible: hide_endless()
					elif settings_box.visible: hide_settings()
					elif not select_box.visible and state != State.SELECT: leave_run()
		KEY_R:
			if ev.pressed and state == State.PAUSED: reset_run()
		KEY_Q:
			if ev.pressed and state == State.PAUSED: leave_run()
		KEY_B:
			if ev.pressed and (in_result or state == State.READY):
				leave_run()
		KEY_N:
			if ev.pressed and in_result and btn_next.visible and not btn_next.disabled:
				go_next_level()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var index: int = ev.keycode - KEY_1
			if ev.pressed and select_box.visible and index < level_buttons.size():
				choose_level(int(level_buttons[index].get_meta("level_index")))
		KEY_F3:
			if ev.pressed: dev_mode = not dev_mode
