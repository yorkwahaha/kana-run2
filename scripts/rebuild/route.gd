extends RefCounted
## Fixed-step simulation for the three-lane listening route.

signal section_changed(section: int)
signal prompt(sounds: Array)
signal resolved(answer: Dictionary)
signal completed
signal coin_taken(total: int)
signal coin_rush(total: int)
signal combo_expired

const LEARN := "learn"
const PREVIEW := "preview"
const LOOK := "look"
const DUO_FIRST := "duo_first"
const DUO_SECOND := "duo_second"
const TICK := 1.0 / 120.0
const BASE_SPEED := 8.0
const QUICK_SPEED := 16.0
const ARRIVAL_SECONDS := 1.0
const SKILL_CAPACITY := 4
enum Skill { RUSH, SHIELD }
const ROMAJI := {
	"あ": "a", "い": "i", "う": "u", "え": "e", "お": "o",
	"か": "ka", "き": "ki", "く": "ku", "け": "ke", "こ": "ko",
	"さ": "sa", "し": "shi", "す": "su", "せ": "se", "そ": "so",
	"た": "ta", "ち": "chi", "つ": "tsu", "て": "te", "と": "to",
	"な": "na", "に": "ni", "ぬ": "nu", "ね": "ne", "の": "no",
	"は": "ha", "ひ": "hi", "ふ": "fu", "へ": "he", "ほ": "ho",
	"ま": "ma", "み": "mi", "む": "mu", "め": "me", "も": "mo",
	"や": "ya", "ゆ": "yu", "よ": "yo",
	"ら": "ra", "り": "ri", "る": "ru", "れ": "re", "ろ": "ro",
	"わ": "wa", "を": "wo", "ん": "n",
	"ア": "a", "イ": "i", "ウ": "u", "エ": "e", "オ": "o",
	"カ": "ka", "キ": "ki", "ク": "ku", "ケ": "ke", "コ": "ko",
	"サ": "sa", "シ": "shi", "ス": "su", "セ": "se", "ソ": "so",
	"タ": "ta", "チ": "chi", "ツ": "tsu", "テ": "te", "ト": "to",
	"ナ": "na", "ニ": "ni", "ヌ": "nu", "ネ": "ne", "ノ": "no",
	"ハ": "ha", "ヒ": "hi", "フ": "fu", "ヘ": "he", "ホ": "ho",
	"マ": "ma", "ミ": "mi", "ム": "mu", "メ": "me", "モ": "mo",
	"ヤ": "ya", "ユ": "yu", "ヨ": "yo",
	"ラ": "ra", "リ": "ri", "ル": "ru", "レ": "re", "ロ": "ro",
	"ワ": "wa", "ヲ": "wo", "ン": "n",
	"きゃ": "kya", "きゅ": "kyu", "きょ": "kyo", "しゃ": "sha", "しゅ": "shu", "しょ": "sho",
	"ちゃ": "cha", "ちゅ": "chu", "ちょ": "cho", "にゃ": "nya", "にゅ": "nyu", "にょ": "nyo",
	"ひゃ": "hya", "ひゅ": "hyu", "ひょ": "hyo", "みゃ": "mya", "みゅ": "myu", "みょ": "myo",
	"りゃ": "rya", "りゅ": "ryu", "りょ": "ryo", "ぎゃ": "gya", "ぎゅ": "gyu", "ぎょ": "gyo",
	"じゃ": "ja", "じゅ": "ju", "じょ": "jo", "びゃ": "bya", "びゅ": "byu", "びょ": "byo",
	"ぴゃ": "pya", "ぴゅ": "pyu", "ぴょ": "pyo",
	"キャ": "kya", "キュ": "kyu", "キョ": "kyo", "シャ": "sha", "シュ": "shu", "ショ": "sho",
	"チャ": "cha", "チュ": "chu", "チョ": "cho", "ニャ": "nya", "ニュ": "nyu", "ニョ": "nyo",
	"ヒャ": "hya", "ヒュ": "hyu", "ヒョ": "hyo", "ミャ": "mya", "ミュ": "myu", "ミョ": "myo",
	"リャ": "rya", "リュ": "ryu", "リョ": "ryo", "ギャ": "gya", "ギュ": "gyu", "ギョ": "gyo",
	"ジャ": "ja", "ジュ": "ju", "ジョ": "jo", "ビャ": "bya", "ビュ": "byu", "ビョ": "byo",
	"ピャ": "pya", "ピュ": "pyu", "ピョ": "pyo",
}
const POOLS := [
	["あ", "い", "う", "え", "お"],
	["か", "き", "く", "け", "こ"],
	["さ", "し", "す", "せ", "そ"],
	["た", "ち", "つ", "て", "と"],
	["な", "に", "ぬ", "ね", "の"],
	["は", "ひ", "ふ", "へ", "ほ"],
	["ま", "み", "む", "め", "も"],
	["や", "ゆ", "よ"],
	["ら", "り", "る", "れ", "ろ"],
	["わ", "を", "ん"],
	["ア", "イ", "ウ", "エ", "オ"],
	["カ", "キ", "ク", "ケ", "コ"],
	["サ", "シ", "ス", "セ", "ソ"],
	["タ", "チ", "ツ", "テ", "ト"],
	["ナ", "ニ", "ヌ", "ネ", "ノ"],
	["ハ", "ヒ", "フ", "ヘ", "ホ"],
	["マ", "ミ", "ム", "メ", "モ"],
	["ヤ", "ユ", "ヨ"],
	["ラ", "リ", "ル", "レ", "ロ"],
	["ワ", "ヲ", "ン"],
	["きゃ", "きゅ", "きょ"],
	["しゃ", "しゅ", "しょ"],
	["ちゃ", "ちゅ", "ちょ"],
	["にゃ", "にゅ", "にょ"],
	["ひゃ", "ひゅ", "ひょ"],
	["みゃ", "みゅ", "みょ"],
	["りゃ", "りゅ", "りょ"],
	["ぎゃ", "ぎゅ", "ぎょ"],
	["じゃ", "じゅ", "じょ"],
	["びゃ", "びゅ", "びょ"],
	["ぴゃ", "ぴゅ", "ぴょ"],
	["キャ", "キュ", "キョ"],
	["シャ", "シュ", "ショ"],
	["チャ", "チュ", "チョ"],
	["ニャ", "ニュ", "ニョ"],
	["ヒャ", "ヒュ", "ヒョ"],
	["ミャ", "ミュ", "ミョ"],
	["リャ", "リュ", "リョ"],
	["ギャ", "ギュ", "ギョ"],
	["ジャ", "ジュ", "ジョ"],
	["ビャ", "ビュ", "ビョ"],
	["ピャ", "ピュ", "ピョ"],
]
const PERFECT_BONUS := 40
const PERFECT_WINDOW_S := 0.38
const SECTIONS := [
	{"name": "進站練跑", "cue": "聽到哪個音，就跑向同一個字", "seconds": 5.4, "mode": LEARN},
	{"name": "高架分流", "cue": "看遠一排，準備下一次換線", "seconds": 5.2, "mode": PREVIEW},
	{"name": "末班快線", "cue": "先看字，聽到音再選線", "seconds": 4.35, "mode": LOOK},
	{"name": "雙聲閘門", "cue": "聽兩個音，依序穿過兩道門", "seconds": 5.1, "mode": DUO_FIRST},
]
const LENGTHS := [[12, 16, 16, 16], [10, 8, 8, 8]]
const QUICK_PATTERNS := [[4, 6, 6, 4], [3, 7, 6, 4], [3, 5, 8, 4], [2, 6, 6, 6]]
const QUICK_BASE_SECONDS := [[1.8, 1.6, 1.7, 2.15], [1.75, 1.55, 1.7, 2.15], [1.7, 1.52, 1.72, 2.18], [1.65, 1.5, 1.72, 2.2]]
const FEVER_COMBO := 12
const ENDLESS_GATES := 240
const ENDLESS_LIVES := 3
const COMBO_WINDOW_QUICK := 6.0
const COMBO_WINDOW_TRAINING := 12.0
const COIN_TRAIL_CHANCE := 0.5
const COIN_TRAIL_LENGTH := 5
const COIN_VALUE := 3
const COIN_RUSH_LENGTH := 5
const COIN_RUSH_BONUS := 50
const CLOSE_BONUS := 30
const CLOSE_PROGRESS := 0.72

func quick_lengths(station: int) -> Array:
	return QUICK_PATTERNS[posmod(station, QUICK_PATTERNS.size())]

func quick_seconds(station: int) -> Array:
	var base: Array = QUICK_BASE_SECONDS[posmod(station, QUICK_BASE_SECONDS.size())]
	var scale := maxf(0.86, 1.0 - float(station) * 0.0035)
	var result: Array = []
	for value in base:
		result.append(float(value) * scale)
	return result

var gates: Array[Dictionary] = []
var route_id := 0
var quick := false
var index := 0
var progress := 0.0
var elapsed := 0.0
var lane := 1.0
var target_lane := 1
var combo := 0
var combo_tier: int:
	get:
		return mini(floori(combo / 3.0), 3) if quick else 0
var fever_active: bool:
	get:
		return quick and combo >= FEVER_COMBO
var romaji_mode := false
var endless := false
var lives := ENDLESS_LIVES
var best_combo := 0
var correct := 0
var wrong := 0
var missed := 0
var score := 0
var first_correct := 0
var first_total := 0
var sprint_hits := 0
var perfects := 0
var last_reaction_s := -1.0
var recovered: Dictionary = {}
var mistakes: Dictionary = {}
var sprinting := false
var speed_mps := 0.0
var combo_timer := 0.0
var coins: Array[Dictionary] = []
var coins_collected := 0
var skill_charge := 0
var rush_active := false
var shield_armed := false
var finished := true
var distance_m: float:
	get:
		if gates.is_empty():
			return 0.0
		if finished:
			var t := _arrival_time
			var base := _finish_distance if _finish_distance >= 0.0 else float(gates.back().distance_m)
			return base + _arrival_speed * t * (1.0 - 0.5 * t / ARRIVAL_SECONDS)
		var start_m := 0.0 if index == 0 else float(gates[index - 1].distance_m)
		return lerpf(start_m, float(gates[index].distance_m), progress)

var _rng := RandomNumberGenerator.new()
var _pool: Array
var _accumulator := 0.0
var _drag := 0.0
var _sprint_progress := 0.0
var _prompted := false
var _prompt_heard := false
var _prompt_elapsed := 0.0
var _lock_elapsed := -1.0
var _lock_progress := 0.0
var _coin_cursor := 0
var _coin_streak := 0
var _arrival_speed := 0.0
var _arrival_time := 0.0
var _finish_distance := -1.0

func start(which: int, fast := false, romaji := false) -> void:
	romaji_mode = romaji and fast
	endless = false
	var max_station := 9 if romaji_mode else (POOLS.size() if fast else LENGTHS.size()) - 1
	route_id = clampi(which, 0, max_station)
	quick = fast
	_pool = POOLS[route_id]
	_rng.seed = 1187 + route_id + (7919 if romaji_mode else 0)
	lives = ENDLESS_LIVES
	gates.clear()
	var previous := ""
	var cycle: Array = []
	var gate_distance := 0.0
	var lengths: Array = quick_lengths(route_id) if quick else LENGTHS[route_id]
	var seconds_by_section: Array = quick_seconds(route_id) if quick else []
	for section in SECTIONS.size():
		var def: Dictionary = SECTIONS[section]
		var count: int = lengths[section]
		for beat in count:
			var guide: bool = (not quick and section == 0 and beat < _pool.size()) \
				or (quick and section == 0 and beat < 3 and (route_id >= 10 or romaji_mode))
			var kana: String
			if guide and not quick:
				kana = _pool[beat]
			else:
				kana = _next_kana(cycle, previous)
				if guide:
					cycle.erase(kana)
			var mode: String = def.mode
			if section == 3 and beat % 2 == 1:
				mode = DUO_SECOND
			var seconds: float = def.seconds
			if quick:
				seconds = float(seconds_by_section[section])
				if section == 3 and count - beat <= 2:
					seconds = 2.0
			elif section == 3 and count - beat <= 6:
				seconds = 4.55 if count - beat > 2 else 3.8
			gate_distance += (QUICK_SPEED if quick else BASE_SPEED) * seconds
			var gate := {"mode": mode, "section": section, "seconds": seconds, "distance_m": gate_distance,
				"guide": guide, "review": false}
			_set_choices(gate, kana)
			gates.append(gate)
			previous = kana
	_finish_distance = -1.0
	_spawn_coins()
	_reset_state()
	_open_gate()

func _reset_state() -> void:
	index = 0
	elapsed = 0.0
	_accumulator = 0.0
	lane = 1.0
	target_lane = 1
	combo = 0
	best_combo = 0
	correct = 0
	wrong = 0
	missed = 0
	score = 0
	first_correct = 0
	first_total = 0
	sprint_hits = 0
	perfects = 0
	last_reaction_s = -1.0
	recovered.clear()
	mistakes.clear()
	_drag = 0.0
	_arrival_speed = 0.0
	_arrival_time = 0.0
	_finish_distance = -1.0
	sprinting = false
	speed_mps = 0.0
	combo_timer = 0.0
	coins_collected = 0
	_coin_cursor = 0
	_coin_streak = 0
	_lock_progress = 0.0
	skill_charge = 0
	rush_active = false
	shield_armed = false
	finished = false

func _next_kana(cycle: Array, previous: String) -> String:
	if cycle.is_empty():
		cycle.assign(_pool)
	var candidates := cycle.filter(func(k): return k != previous)
	if candidates.is_empty():
		candidates = _pool.filter(func(k): return k != previous)
	var kana: String = candidates[_rng.randi_range(0, candidates.size() - 1)]
	cycle.erase(kana)
	return kana

func start_endless(which: int, romaji := false) -> void:
	romaji_mode = romaji
	endless = true
	var max_station := 9 if romaji else POOLS.size() - 1
	route_id = clampi(which, 0, max_station)
	quick = true
	_pool = POOLS[route_id]
	_rng.seed = 424243 + route_id
	lives = ENDLESS_LIVES
	gates.clear()
	var previous := ""
	var cycle: Array = []
	var gate_distance := 0.0
	var pattern := [0, 0, 1, 1, 2, 2, 1, 2, 3, 3]
	var seconds_by_section: Array = quick_seconds(route_id)
	var duo_beat := 0
	for i in ENDLESS_GATES:
		var section: int = pattern[i % pattern.size()]
		var mode: String = SECTIONS[section].mode
		if section == 3:
			mode = DUO_FIRST if duo_beat % 2 == 0 else DUO_SECOND
			duo_beat += 1
		var seconds: float = float(seconds_by_section[section]) * maxf(0.6, 1.0 - float(i) * 0.0016)
		if section == 3 and duo_beat % 2 == 0:
			seconds = maxf(seconds, 1.7)
		gate_distance += QUICK_SPEED * seconds
		var gate := {"mode": mode, "section": section, "seconds": seconds, "distance_m": gate_distance,
			"guide": route_id >= 10 and i < 3, "review": false}
		var kana := _next_kana(cycle, previous)
		_set_choices(gate, kana)
		gates.append(gate)
		previous = kana
	_spawn_coins()
	_reset_state()
	_open_gate()

func combo_window() -> float:
	return COMBO_WINDOW_QUICK if quick else COMBO_WINDOW_TRAINING

func _spawn_coins() -> void:
	coins.clear()
	for i in range(gates.size() - 1):
		if _rng.randf() > COIN_TRAIL_CHANCE:
			continue
		var from_m := float(gates[i].distance_m)
		var to_m := float(gates[i + 1].distance_m)
		var lane: int = int(gates[i + 1].target)
		if _rng.randf() < 0.42:
			lane = _rng.randi_range(0, 2)
		for j in COIN_TRAIL_LENGTH:
			var fraction := 0.20 + 0.15 * float(j)
			coins.append({"distance_m": lerpf(from_m, to_m, fraction), "lane": lane,
				"taken": false, "phase": float(j) * 0.7})
	coins.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.distance_m) < float(b.distance_m))

func _collect_coins() -> void:
	var dist := distance_m
	while _coin_cursor < coins.size():
		var coin: Dictionary = coins[_coin_cursor]
		var coin_m := float(coin.distance_m)
		if coin_m > dist + 0.8:
			break
		if coin_m < dist - 1.2:
			if not bool(coin.taken):
				_coin_streak = 0
			_coin_cursor += 1
			continue
		if not bool(coin.taken) and absf(lane - float(coin.lane)) <= 0.45:
			coin.taken = true
			coins[_coin_cursor] = coin
			coins_collected += 1
			_coin_streak += 1
			coin_taken.emit(coins_collected)
			if _coin_streak >= COIN_RUSH_LENGTH:
				_coin_streak = 0
				score += COIN_RUSH_BONUS
				coin_rush.emit(coins_collected)
		break

func _set_choices(gate: Dictionary, kana: String, avoid := -1) -> void:
	var choices := _pool.filter(func(k): return k != kana)
	var a = choices.pop_at(_rng.randi_range(0, choices.size() - 1))
	var b = choices[_rng.randi_range(0, choices.size() - 1)]
	var target := _rng.randi_range(0, 2) if avoid < 0 else (avoid + _rng.randi_range(1, 2)) % 3
	var row := [a, b]
	row.insert(target, kana)
	var shown: Array = row.map(func(k): return ROMAJI[k]) if romaji_mode else row
	gate.merge({"kana": kana, "target": target, "choices": shown}, true)

func current() -> Dictionary:
	return gates[index] if not finished else {}

func next_visible() -> Dictionary:
	if finished or index + 1 >= gates.size():
		return {}
	return gates[index + 1] if current().mode in [PREVIEW, DUO_FIRST] else {}

func steer(destination: int) -> void:
	target_lane = clampi(destination, 0, 2)

func can_sprint() -> bool:
	if finished or not _prompted or _drag > 0.0:
		return false
	var mode: String = current().mode
	return mode in [PREVIEW, LOOK] or (quick and mode == LEARN)

func can_use_skill(skill: Skill) -> bool:
	if not quick or finished or skill_charge < SKILL_CAPACITY:
		return false
	if skill == Skill.SHIELD:
		return not shield_armed
	return not rush_active and progress <= 0.72 and can_sprint() and current().mode in [LEARN, PREVIEW]

func activate_skill(skill: Skill) -> bool:
	if not can_use_skill(skill):
		return false
	skill_charge = 0
	if skill == Skill.RUSH:
		rush_active = true
	else:
		shield_armed = true
	return true

func replay() -> void:
	if finished:
		return
	_prompted = true
	_emit_prompt()

func step(delta: float, sprint_held: bool) -> void:
	_accumulator += clampf(delta, 0.0, 0.15)
	while not finished and _accumulator + 0.00000001 >= TICK:
		_accumulator -= TICK
		_step_fixed(sprint_held)

func advance_arrival(delta: float) -> void:
	_arrival_time = minf(_arrival_time + delta, ARRIVAL_SECONDS)

func _step_fixed(sprint_held: bool) -> void:
	var gate := current()
	elapsed += TICK
	_drag = maxf(0.0, _drag - TICK)
	lane = move_toward(lane, float(target_lane), (10.0 if quick else 7.5) * TICK)
	if _prompt_heard and _lock_elapsed < 0.0 and _is_locked_in(gate):
		_set_lock()
	elif _lock_elapsed >= 0.0 and not _is_locked_in(gate):
		_lock_elapsed = -1.0
		_lock_progress = 0.0
	sprinting = (sprint_held or rush_active) and can_sprint()
	var speed := 1.0 + mini(combo, 10) * (0.006 if gate.mode == LEARN else 0.012)
	if quick:
		speed = 1.0 + combo_tier * 0.065
	if _drag > 0.0:
		speed *= 0.72
	if sprinting:
		speed *= 1.48 if rush_active else 1.31
	var advance := speed * TICK / float(gate.seconds)
	if sprinting:
		_sprint_progress += advance
	progress = minf(1.0, progress + advance)
	speed_mps = speed * (QUICK_SPEED if quick else BASE_SPEED)
	if combo > 0:
		if combo_timer <= 0.0:
			combo_timer = combo_window()
		# Freshness only drains while hesitating in the wrong lane after the
		# tone: committing to the line pauses the drain, so decisive play
		# keeps the streak and dawdling costs it (visible on the combo bar).
		if _prompt_heard and not _is_locked_in(gate):
			combo_timer -= TICK
			if combo_timer <= 0.0:
				combo = 0
				combo_timer = 0.0
				combo_expired.emit()
	_collect_coins()
	if not _prompted and progress >= 0.27:
		_prompted = true
		_emit_prompt()
	if progress >= 1.0:
		_close_gate(gate, speed * (QUICK_SPEED if quick else BASE_SPEED))

func _is_locked_in(gate: Dictionary) -> bool:
	return absf(lane - float(gate.target)) <= 0.30

func _set_lock() -> void:
	_lock_elapsed = elapsed
	_lock_progress = progress

func _open_gate() -> void:
	progress = 0.0
	_sprint_progress = 0.0
	_lock_elapsed = -1.0
	_lock_progress = 0.0
	_prompt_heard = false
	_prompt_elapsed = elapsed
	rush_active = false
	var gate := current()
	if index == 0 or gate.section != gates[index - 1].section:
		section_changed.emit(gate.section)
	_prompted = gate.mode != LOOK
	if _prompted and gate.mode != DUO_SECOND:
		_emit_prompt()

func _emit_prompt() -> void:
	var gate := current()
	_prompt_heard = true
	_prompt_elapsed = elapsed
	if _lock_elapsed < 0.0 and _is_locked_in(gate):
		_set_lock()
	var sounds := [gate.kana]
	if gate.mode == DUO_FIRST:
		sounds.append(gates[index + 1].kana)
	prompt.emit(sounds)

func _close_gate(gate: Dictionary, contact_speed: float) -> void:
	var selected := roundi(lane)
	var did_miss := absf(lane - float(selected)) > 0.32
	var ok: bool = not did_miss and selected == gate.target
	var sprint_hit := ok and _sprint_progress >= 0.40
	var points := 0
	var previous_tier := combo_tier
	var guarded := false
	var perfect := false
	var close := false
	var reaction := -1.0
	var skill_ready := false
	if not gate.review:
		first_total += 1
		first_correct += int(ok)
	if ok:
		correct += 1
		combo += 1
		combo_timer = combo_window()
		best_combo = maxi(best_combo, combo)
		sprint_hits += int(sprint_hit)
		if _lock_elapsed >= 0.0:
			reaction = maxf(0.0, _lock_elapsed - _prompt_elapsed)
			last_reaction_s = reaction
			perfect = reaction <= maxf(PERFECT_WINDOW_S, float(gate.seconds) * 0.20)
		if perfect:
			perfects += 1
		close = not perfect and _lock_elapsed >= 0.0 and _lock_progress >= CLOSE_PROGRESS
		if quick:
			var charge_before := skill_charge
			skill_charge = mini(skill_charge + (2 if perfect or close else 1), SKILL_CAPACITY)
			skill_ready = charge_before < SKILL_CAPACITY and skill_charge >= SKILL_CAPACITY
		points = (100 + mini(combo, 10) * 10 + (60 if sprint_hit else 0) + (100 if rush_active else 0) + (PERFECT_BONUS if perfect else 0) + (CLOSE_BONUS if close else 0)) * (1 + combo_tier) * (2 if fever_active else 1)
		score += points
		if gate.review:
			recovered[gate.kana] = true
	else:
		_coin_streak = 0
		guarded = shield_armed
		if guarded:
			shield_armed = false
			combo_timer = combo_window()
		else:
			combo = 0
			_drag = 0.6 if quick else 1.25
			if endless:
				lives -= 1
		if did_miss:
			missed += 1
		else:
			wrong += 1
		mistakes[gate.kana] = int(mistakes.get(gate.kana, 0)) + 1
		_schedule_review(gate.kana, gate.target)
	resolved.emit({"index": index, "ok": ok, "kana": gate.kana, "selected": "" if did_miss else gate.choices[selected],
		"target": gate.target, "selected_lane": -1 if did_miss else selected, "review": gate.review, "points": points,
		"sprint": sprint_hit, "surge": combo_tier > previous_tier, "guarded": guarded, "rush": rush_active,
		"perfect": perfect, "close": close, "judge": "perfect" if perfect else ("close" if close else ("good" if ok else "")), "reaction_s": reaction,
		"skill_ready": skill_ready, "fever": fever_active, "fever_start": fever_active and combo == FEVER_COMBO,
		"lives": lives})
	index += 1
	if index == gates.size() or (endless and lives <= 0):
		_finish_distance = float(gate.distance_m)
		finished = true
		sprinting = false
		_arrival_speed = contact_speed
		completed.emit()
	else:
		_open_gate()

func _schedule_review(kana: String, previous_lane: int) -> void:
	for i in range(index + 3, gates.size()):
		var future := gates[i]
		if future.guide or future.review or future.mode in [DUO_FIRST, DUO_SECOND]:
			continue
		future.review = true
		_set_choices(future, kana, previous_lane)
		return
