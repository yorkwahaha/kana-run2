extends SceneTree

var failed := 0
var checks := 0

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failed += 1
	print("PASS " if condition else "FAIL ", label)

func _initialize() -> void:
	var path := "res://scripts/rebuild/route.gd"
	if not ResourceLoader.exists(path):
		check(false, "rebuild route supports a seeded automatic three-lane run")
		quit(1)
		return
	var route_script: Script = load(path)
	var route = route_script.new()
	var prompts: Array = []
	var answers: Array = []
	var record_prompt := func(sounds): prompts.append({"index": route.index, "progress": route.progress, "sounds": sounds.duplicate()})
	var record_answer := func(answer): answers.append(answer.duplicate())
	route.prompt.connect(record_prompt)
	route.resolved.connect(record_answer)
	route.start(0)
	var original: Array = route.gates.duplicate(true)
	check(original.size() == 60, "first route contains sixty gates across four sections")
	check(original.all(func(g): return g.choices.size() == 3 and g.choices.count(g.kana) == 1), "three choices and one correct lane at every gate")
	check(original.slice(0, 5).map(func(g): return g.kana) == ["あ", "い", "う", "え", "お"], "each new vowel is introduced in order")
	check(original[59].seconds < original[55].seconds and original[55].seconds < original[45].seconds,
		"the final dual gates get progressively faster")
	route.progress = 0.9999
	route.lane = 0.5
	route.steer(0)
	route.step(route.TICK, false)
	check(route.missed == 1 and route.wrong == 0 and route.index == 1, "crossing a divider at contact counts as a miss")
	for fps in [20, 60]:
		prompts.clear()
		answers.clear()
		route.start(0)
		drive(route, fps, [1], false)
		check(route.finished and route.correct == 59 and route.wrong == 1, "%d FPS resilient run clears with one recorded error" % fps)
		var recovered: Array = answers.filter(func(a): return a.review and a.ok)
		check(recovered.size() == 1 and recovered[0].kana == "い" and recovered[0].index >= 4 and recovered[0].target != answers[1].target, "wrong kana returns several gates later in a different lane")
		check(route.first_correct == 58 and route.first_total == 59, "recovery stays separate from first-attempt accuracy")
		var saw_pairs: Array = prompts.filter(func(p): return p.sounds.size() == 2)
		check(saw_pairs.size() == 8 and saw_pairs.all(func(p): return p.sounds == [route.gates[p.index].kana, route.gates[p.index + 1].kana]), "eight dual broadcasts match consecutive gate order")
		check(prompts.all(func(p): return route.gates[p.index].mode != route.DUO_SECOND), "paired second gates wait for explicit replay")
	check(route.elapsed >= 240.0 and route.elapsed <= 320.0, "default first route runs in the four-to-five minute design range")
	var sight_prompts: Array = prompts.filter(func(p): return route.gates[p.index].mode == route.LOOK)
	check(sight_prompts.size() == 16 and sight_prompts.all(func(p): return p.progress >= 0.27), "look-before-listen gates reveal choices before the broadcast")
	route.start(0)
	check(route.gates == original, "retry restores the authored question order")
	drive(route, 60, [], false)
	var clean_score: int = route.score
	var clean_time: float = route.elapsed
	route.start(0)
	drive(route, 60, [], true)
	check(route.score > clean_score and route.elapsed < clean_time and route.sprint_hits > 0, "optional sprint exchanges time for points")
	route.start(1)
	check(route.gates.slice(0, 5).map(func(g): return g.kana) == ["か", "き", "く", "け", "こ"], "the next route introduces the K row")
	drive(route, 20, [], true)
	check(route.finished and route.correct == route.gates.size(), "K route can be run end to end")
	check_world_motion(route_script.new())
	check_quick_route(route_script.new())
	check_stations_and_skills(route_script.new())
	check_perfect_judgement(route_script.new())
	check_coins_and_combo_decay(route_script.new())
	check_curriculum_and_modes(route_script.new())
	for kana in route.ROMAJI:
		var sample := load("res://audio/kana/%s.mp3" % route.ROMAJI[kana]) as AudioStream
		check(sample != null and sample.get_length() > 0.1, "voiced sample exists for " + kana)
	route.prompt.disconnect(record_prompt)
	route.resolved.disconnect(record_answer)
	record_prompt = Callable()
	route = null
	print("REBUILD ROUTE: %d checks, %d failures" % [checks, failed])
	quit(int(failed > 0))

func check_world_motion(route) -> void:
	if route.get("distance_m") == null:
		check(false, "route exposes a shared world position")
		return
	route.start(0)
	check(is_zero_approx(route.distance_m), "a fresh route starts at the world origin")
	route.index = 11
	route.progress = 0.9999
	route.steer(route.current().target)
	route.lane = float(route.target_lane)
	var contact: float = route.current().distance_m
	var contact_positions: Array[float] = []
	var record_contact := func(_answer): contact_positions.append(route.distance_m)
	route.resolved.connect(record_contact)
	var before: float = route.distance_m
	route.step(route.TICK, false)
	check(contact_positions == [contact] and is_equal_approx(route.distance_m, contact) and route.distance_m > before,
		"the gate resolves at its world position and the next section starts there")
	var preview: float = route.next_visible().distance_m
	var start: float = route.distance_m
	route.step(0.1, false)
	var normal: float = route.distance_m - start
	start = route.distance_m
	route.step(0.1, true)
	var boost: float = route.distance_m - start
	start = route.distance_m
	route.step(0.1, false)
	check(is_equal_approx(boost, normal * 1.31) and is_equal_approx(route.distance_m - start, normal),
		"world speed follows sprint and returns to cruise on release")
	route.progress = 0.9999
	route.steer((int(route.current().target) + 1) % 3)
	route.lane = float(route.target_lane)
	route.step(route.TICK, false)
	check(is_equal_approx(route.current().distance_m, preview), "the same preview gate becomes active without changing its position")
	start = route.distance_m
	route.step(0.1, true)
	check(route.wrong == 1 and not route.sprinting and is_equal_approx(route.distance_m - start, route.BASE_SPEED * 0.1 * 0.72),
		"a wrong answer slows the shared world even with sprint held")
	route.index = route.gates.size() - 1
	route.progress = 0.9999
	route.step(route.TICK, false)
	var finish: float = route.gates.back().distance_m
	check(route.finished and is_equal_approx(route.distance_m, finish) and is_equal_approx(contact_positions.back(), finish),
		"the finish resolves at the final stone without a position jump")
	var elapsed: float = route.elapsed
	route.advance_arrival(0.25)
	var first: float = route.distance_m
	route.advance_arrival(0.25)
	var second: float = route.distance_m
	route.advance_arrival(1.0)
	var stop: float = route.distance_m
	route.advance_arrival(1.0)
	check(first > finish and second > first and second - first < first - finish
		and stop > second and is_equal_approx(route.distance_m, stop) and is_equal_approx(route.elapsed, elapsed),
		"arrival coasts to a stop on the same road while preserving the recorded finish time")
	route.resolved.disconnect(record_contact)

func check_quick_route(route) -> void:
	if route.get("quick") == null:
		check(false, "experienced players can choose a shorter, faster route")
		return
	route.start(0, true)
	var gates: Array = route.gates.duplicate(true)
	check(route.quick and gates.size() == 20 and gates.all(func(g): return not g.guide)
		and gates.filter(func(g): return g.mode == route.DUO_FIRST).size() == 2,
		"the arcade route opens on an unassisted gate, with twenty gates and two listening pairs")
	route.step(0.1, false)
	var cruise_m: float = route.distance_m
	route.step(0.1, true)
	check(is_equal_approx(cruise_m, 1.6) and route.sprinting
		and is_equal_approx(route.distance_m - cruise_m, cruise_m * 1.31),
		"arcade cruise starts at 16 m/s with sprint available from the first gate")
	if route.get("combo_tier") == null:
		check(false, "correct-answer streaks boost arcade world speed")
		return
	var answers: Array[Dictionary] = []
	var record := func(answer): answers.append(answer)
	route.resolved.connect(record)
	route.start(0, true)
	drive(route, 60, [], false)
	check(route.finished and route.correct == 20 and route.elapsed >= 27.0 and route.elapsed <= 35.0,
		"a clean arcade run without held sprint finishes in roughly thirty seconds")
	var surges := answers.filter(func(a): return a.surge)
	check(surges.map(func(a): return a.index) == [2, 5, 8] and surges[1].points > surges[0].points,
		"three, six and nine consecutive correct hits add a visible scoring tier")
	check(route.coins.size() > 20 and route.coins.all(func(c): return int(c.lane) in [0, 1, 2])
		and route.coins_collected > 0,
		"coin trails spawn between gates and staying on the target line collects some")
	var cruise_time: float = route.elapsed
	route.start(0, true)
	check(route.gates == gates, "quick retry keeps the seeded route")
	route.combo = 6
	route.step(0.1, false)
	check(is_equal_approx(route.distance_m, 1.6 * 1.13), "two clean-hit tiers speed up all world objects")
	route.start(0, true)
	drive(route, 20, [2], true)
	check(route.finished and route.correct == 19 and route.elapsed < cruise_time and route.sprint_hits > 0
		and route.recovered.size() == 1, "quick sprint and review still work after a mistake")
	route.start(0, true)
	route.combo = 6
	route.progress = 0.9999
	route.steer((int(route.current().target) + 1) % 3)
	route.lane = float(route.target_lane)
	route.step(route.TICK, false)
	var after_contact: float = route.distance_m
	route.step(0.1, true)
	check(route.combo_tier == 0 and not route.sprinting and is_equal_approx(route.distance_m - after_contact, 1.6 * 0.72),
		"a wrong hit clears the multiplier and briefly slows the world")
	route.start(0)
	route.step(0.1, true)
	check(not route.quick and route.gates.size() == 60 and not route.sprinting and is_equal_approx(route.distance_m, 0.8),
		"training keeps sixty gates and its original opening speed")
	route.start(1, true)
	check(route.quick and route.gates.size() == 20 and route.current().kana in route.POOLS[1],
		"the next station stays in arcade mode with K-row questions")
	route.start(1)
	check(not route.quick and route.gates.size() == 34, "training still opens the original K-row layout")
	route.resolved.disconnect(record)

func check_stations_and_skills(route) -> void:
	if route.POOLS.size() < 4 or route.get("skill_charge") == null:
		check(false, "four fast stations have earned active skills")
		return
	for station in [2, 3]:
		route.start(station, true)
		drive(route, 60, [], false)
		check(route.finished and route.correct == 20 and route.gates.all(func(g): return g.kana in route.POOLS[station]),
			"the additional station plays through using its own kana")
	route.start(0, true)
	for _i in route.SKILL_CAPACITY:
		contact_gate(route, true)
	check(route.skill_charge == route.SKILL_CAPACITY and route.activate_skill(route.Skill.RUSH)
		and not route.activate_skill(route.Skill.SHIELD), "correct hits fill one shared charge and rush spends it once")
	var before: float = route.distance_m
	route.step(0.1, false)
	check(route.rush_active and route.distance_m - before > route.QUICK_SPEED * 0.1 * 1.31,
		"rush accelerates the world without held sprint")
	contact_gate(route, true)
	check(not route.rush_active and route.skill_charge == 2, "rush expires at contact and the perfect hit recharges two")
	for _i in range(1, route.SKILL_CAPACITY):
		contact_gate(route, true)
	check(route.activate_skill(route.Skill.SHIELD) and route.shield_armed, "shield can be armed for one mistake")
	var combo: int = route.combo
	contact_gate(route, false)
	check(route.wrong == 1 and route.combo == combo and not route.shield_armed and route._drag == 0.0
		and route.mistakes.size() == 1, "shield saves the streak while a wrong kana stays in the learning record")
	contact_gate(route, false)
	check(route.wrong == 2 and route.combo == 0 and route._drag > 0.0, "the next unshielded mistake still breaks the streak")
	route.start(0, true)
	check(route.skill_charge == 0 and not route.rush_active and not route.shield_armed,
		"a restart clears the temporary skill state")
	route.start(3, false)
	check(route.route_id == 1 and not route.can_use_skill(route.Skill.SHIELD),
		"practice keeps its original two stations and pace")

func check_perfect_judgement(route) -> void:
	var answers: Array[Dictionary] = []
	var record := func(answer): answers.append(answer)
	route.resolved.connect(record)
	route.start(0, true)
	drive(route, 60, [], false)
	check(route.finished and route.correct == 20 and route.perfects >= 12,
		"locking the lane promptly after the prompt earns perfect judgement: %d perfects" % route.perfects)
	check(answers.size() == 20 and answers.all(func(a): return a.has("judge") and a.has("reaction_s") and a.has("perfect")),
		"every answer carries judgement, reaction time and the perfect flag")
	answers.clear()
	route.start(0, true)
	var first_target: int = int(route.current().target)
	var wrong_lane := (first_target + 1) % 3
	route.steer(wrong_lane)
	route.lane = float(wrong_lane)
	for i in 11:
		route.step(0.05, false)
	route.steer(int(route.current().target))
	for i in 6:
		route.step(0.05, false)
	route.progress = 0.9999
	route.step(route.TICK, false)
	check(route.perfects == 0 and not answers.is_empty() and answers.back().judge == "good"
		and answers.back().reaction_s > route.PERFECT_WINDOW_S,
		"locking the lane late still scores as good, not perfect")
	route.resolved.disconnect(record)
	for station in range(4, route.POOLS.size()):
		route.start(station, true)
		check(route.gates.size() == 20 and route.gates.all(func(g): return g.kana in route.POOLS[station]),
			"station %d quick route uses its own kana row" % (station + 1))
		drive(route, 60, [], false)
		check(route.finished and route.correct == 20, "station %d quick route completes clean" % (station + 1))
	check(route.POOLS.size() == 42 and route.ROMAJI.size() == 158,
		"forty-two stations cover hiragana, katakana and both yoon sets")

func check_curriculum_and_modes(route) -> void:
	for station in [10, 19, 20, 30, 31, 41]:
		route.start(station, true)
		check(route.gates.size() == 20 and route.gates.all(func(g): return g.kana in route.POOLS[station])
			and route.gates[0].guide and route.gates[1].guide
			and route.gates.filter(func(g): return g.section > 0).all(func(g): return not g.guide),
			"station %d teaches its glyphs with romaji guides only at the opening" % (station + 1))
	for station in [20, 41]:
		route.start(station, true)
		drive(route, 60, [], false)
		check(route.finished and route.correct == 20, "yoon station %d completes clean" % (station + 1))
	var answers: Array[Dictionary] = []
	var record := func(answer): answers.append(answer)
	route.resolved.connect(record)
	route.start(0, true, true)
	check(route.romaji_mode and route.gates.all(func(g): return g.choices.all(func(c): return c in route.ROMAJI.values())),
		"romaji mode shows romaji choices for the voiced glyph")
	drive(route, 60, [], false)
	check(route.finished and route.correct == 20, "romaji mode completes through normal steering")
	route.start(41, true, true)
	check(route.route_id == 9, "romaji mode stays on the ten basic hiragana stations")
	answers.clear()
	route.start(0, true)
	drive(route, 60, [], false)
	var fever_starts := answers.filter(func(a): return a.get("fever_start", false))
	check(fever_starts.size() == 1 and fever_starts[0].index == 11 and route.fever_active,
		"fever ignites exactly on the twelfth consecutive hit")
	check(answers[11].points > answers[10].points * 1.5, "fever doubles the hit score")
	route.resolved.disconnect(record)
	route.start_endless(0)
	check(route.endless and route.gates.size() == route.ENDLESS_GATES and route.lives == 3,
		"endless builds a long route with three lives")
	var end_distance: float = route.gates[2].distance_m
	drive(route, 60, [0, 1, 2], false)
	check(route.finished and route.lives == 0 and route.correct == 0 and route.first_total == 3,
		"endless ends after three unshielded mistakes")
	route.advance_arrival(0.5)
	check(route.distance_m < route.gates[10].distance_m and route.distance_m >= end_distance,
		"early endless finish coasts from the contact point without teleporting")
	route.start_endless(20)
	for _i in 60 * 120:
		if route.finished or route.index >= 25:
			break
		route.steer(int(route.current().target))
		route.step(1.0 / 60.0, false)
	check(not route.finished and route.index >= 25 and route.lives == 3,
		"endless survives deep into the route while answers stay correct")

func check_coins_and_combo_decay(route) -> void:
	route.start(0, true)
	route.combo = 5
	route.combo_timer = 0.05
	route.steer((int(route.current().target) + 1) % 3)
	route.lane = float(route.target_lane)
	route.step(0.1, false)
	check(route.combo == 0 and route.combo_timer == 0.0,
		"hesitating in the wrong lane after the tone drains and expires the combo")
	route.start(0, true)
	route.combo = 5
	route.combo_timer = 0.05
	route.steer(int(route.current().target))
	route.lane = float(route.target_lane)
	route.step(0.1, false)
	check(route.combo == 5 and route.combo_timer > 0.04,
		"committing to the target line pauses the combo drain")
	route.start(0, true)
	var rush_hits := [0]
	route.coin_rush.connect(func(_t: int): rush_hits[0] += 1)
	route.coins.clear()
	var coin_base: float = route.distance_m
	for i in 5:
		route.coins.append({"distance_m": coin_base + 0.3 + 0.3 * float(i), "lane": 1, "taken": false, "phase": 0.0})
	route.steer(1)
	route.lane = 1.0
	var score_before_rush: int = route.score
	for _i in 240:
		route.step(1.0 / 60.0, false)
		if rush_hits[0] > 0:
			break
	check(rush_hits[0] == 1 and route.score >= score_before_rush + route.COIN_RUSH_BONUS,
		"collecting a five-coin trail in a row pays the coin rush bonus")
	route.start(0, true)
	var answers: Array = []
	route.resolved.connect(func(a: Dictionary): answers.append(a))
	while route.progress < 0.8:
		route.steer((int(route.current().target) + 1) % 3)
		route.lane = float(route.target_lane)
		route.step(route.TICK, false)
	route.steer(int(route.current().target))
	route.lane = float(route.target_lane)
	for _i in 6:
		route.step(route.TICK, false)
	route.progress = 0.9999
	route.step(route.TICK, false)
	check(not answers.is_empty() and bool(answers[0].get("close", false)) and not bool(answers[0].get("perfect", false))
		and answers[0].judge == "close" and int(answers[0].points) >= 100 + route.CLOSE_BONUS,
		"committing to the correct line at the last moment earns the close bonus")
	route.start(0, true)
	contact_gate(route, true)
	check(route.combo == 1 and route.combo_timer > 5.0,
		"a correct hit refreshes the combo timer to the quick window")
	route.start(0)
	contact_gate(route, true)
	check(route.combo_timer > 11.0,
		"training hits refresh the longer combo timer")

func contact_gate(route, correct: bool) -> void:
	var lane: int = int(route.current().target) + int(not correct)
	route.steer(lane % 3)
	route.lane = float(route.target_lane)
	route.progress = 0.9999
	route.step(route.TICK, false)

func drive(route, fps: int, wrong_at: Array, sprint: bool) -> void:
	for _i in range(fps * 420):
		if route.finished:
			return
		var gate: Dictionary = route.current()
		route.steer((int(gate.target) + int(wrong_at.has(route.index))) % 3)
		route.step(1.0 / fps, sprint)
