extends Node
## Đại Hải Trình: dữ liệu 60 ải, thời tiết, luật boss, sao và tiền truy nã.
## Run with: godot --headless --path . res://tests/voyage_test.tscn

const BattleScript = preload("res://battle.gd")
const TEAM_A := ["jinbei", "zoro", "garp", "ace", "chopper", "shanks"]
const TEAM_B := ["jozu", "kuma", "oden", "kizaru", "marco", "reiju"]

var failures := 0


func _ready() -> void:
	_test_stage_data()
	_test_stars()
	_test_rules_off_by_default()
	_test_weather_factors()
	_test_weather_and_bosses_run()
	_test_boss_rules()
	_test_bounty_formula()
	if failures == 0:
		print("Voyage tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d voyage test(s) failed." % failures)
		get_tree().quit(1)


func _test_stage_data() -> void:
	_check(VoyageData.stage_count() == 60, "Expected 60 stages")
	_check(VoyageData.stage(0).is_empty() and VoyageData.stage(61).is_empty(), "Stages outside 1..60 must not exist")
	var seen := {}
	for number in range(1, 61):
		var info := VoyageData.stage(number)
		var enemies: Array = info["enemies"]
		_check(enemies.size() >= 3 and enemies.size() <= 6, "Stage %s has %d enemies" % [info["label"], enemies.size()])
		var unique := {}
		for id in enemies:
			unique[id] = true
			_check(GameData.CHARACTERS.has(id), "Stage %s: unknown enemy %s" % [info["label"], id])
		_check(unique.size() == enemies.size(), "Stage %s repeats an enemy" % info["label"])
		_check(not seen.has(str(enemies)), "Stage %s copies another stage" % info["label"])
		seen[str(enemies)] = true
		_check(info["weather"] == "" or BattleRules.WEATHERS.has(info["weather"]), "Stage %s: unknown weather" % info["label"])
		_check(not VoyageData.goal_text(info["goal"]).is_empty() and not "?" in VoyageData.goal_text(info["goal"]), "Stage %s: goal has no text" % info["label"])
		var chapter: Dictionary = VoyageData.chapter(info["chapter"])
		_check(info["boss"] == (number % 10 == 0), "Stage %s: boss flag" % info["label"])
		if info["boss"]:
			_check(enemies[0] == chapter["boss"], "Stage %s: boss must come first" % info["label"])
			_check(BattleRules.BOSS_RULES.has(info["boss_rule"]), "Stage %s: unknown boss rule" % info["label"])
		if VoyageData.is_team_goal(info["goal"]):
			_check(_goal_is_reachable(info["goal"]), "Stage %s: goal cannot be met" % info["label"])


## Có thể đạt mục tiêu đội hình bằng 6 nhân vật khác nhau nào đó.
func _goal_is_reachable(goal: Dictionary) -> bool:
	var fits := GameData.CHARACTER_IDS.filter(func(id):
		match String(goal["type"]):
			"max_ur": return GameData.char_tier(id) != "UR"
			"group": return GameData.RESONANCE_GROUPS[goal["group"]]["members"].has(id)
			"role_max": return GameData.character(id).battle_role != goal["role"]
			"role_min": return GameData.character(id).battle_role == goal["role"]
		return false)
	return VoyageData.team_goal_met(goal, fits.slice(0, 6))


func _test_stars() -> void:
	# Ải 1-1: mục tiêu "không ai gục".
	_check(VoyageData.stars_mask(1, TEAM_A, 0, 5) == 7, "A flawless win gives three stars")
	_check(VoyageData.stars_mask(1, TEAM_A, 1, 5) == VoyageData.STAR_WIN | VoyageData.STAR_ALIVE, "One fallen keeps the second star only")
	_check(VoyageData.stars_mask(1, TEAM_A, 2, 5) == VoyageData.STAR_WIN, "Two fallen give one star")
	_check(VoyageData.goal_met({"type": "rounds", "value": 8}, TEAM_A, 3, 8), "Round goal counts its own limit")
	_check(not VoyageData.goal_met({"type": "rounds", "value": 8}, TEAM_A, 0, 9), "Round goal rejects a longer battle")
	_check(not VoyageData.goal_met({"type": "role_max", "role": "healer", "value": 0}, TEAM_A, 0, 5), "Chopper is a healer")
	_check(VoyageData.goal_met({"type": "group", "group": "straw_hat", "value": 3}, TEAM_A, 0, 5), "Zoro, Chopper, Jinbei are Straw Hats")


## Không khai báo luật nào thì diễn biến phải y hệt trận thường.
func _test_rules_off_by_default() -> void:
	var plain := BattleSimulator.simulate(TEAM_A, TEAM_B, 77)
	var empty := BattleSimulator.simulate(TEAM_A, TEAM_B, 77, {"weather": "", "boss_rule": ""})
	_check(plain["log"] == empty["log"] and plain["units"] == empty["units"], "Empty rules must not change a battle")


func _test_weather_factors() -> void:
	var b = BattleScript.new()
	var basic := {"skill_key": "basic", "area": false}
	var area := {"skill_key": "ult", "area": true}
	_check(BattleRules.damage_factor(b, basic) == 1.0 and BattleRules.turn_energy(b) == 0, "No weather means no change")
	b.battle_context = {"weather": "heat"}
	_check(is_equal_approx(BattleRules.damage_factor(b, basic), 1.15), "Heat boosts basic attacks")
	_check(is_equal_approx(BattleRules.damage_factor(b, area), 1.0), "Heat leaves skills alone")
	_check(is_equal_approx(BattleRules.heal_factor(b), 0.7), "Heat weakens healing")
	b.battle_context = {"weather": "fog"}
	_check(is_equal_approx(BattleRules.damage_factor(b, basic), 1.15), "Fog boosts single-target hits")
	_check(is_equal_approx(BattleRules.damage_factor(b, area), 0.8), "Fog weakens area hits")
	_check(is_equal_approx(BattleRules.damage_factor(b, {"extra": true, "skill_key": "s1"}), 1.0), "Fog ignores extra damage")
	_check(is_equal_approx(BattleRules.damage_factor(b, {}), 1.0), "Fog ignores counters")
	b.battle_context = {"weather": "storm"}
	_check(BattleRules.turn_energy(b) == 10 and is_equal_approx(BattleRules.shield_factor(b), 0.8), "Storm gives energy and weakens shields")
	b.free()


func _test_weather_and_bosses_run() -> void:
	var plain := BattleSimulator.simulate(TEAM_A, TEAM_B, 5)
	for weather in BattleRules.WEATHERS:
		var r := BattleSimulator.simulate(TEAM_A, TEAM_B, 5, {"weather": weather})
		var again := BattleSimulator.simulate(TEAM_A, TEAM_B, 5, {"weather": weather})
		_check(bool(r["finished"]) and r["log"] == again["log"], "%s: battle must finish and repeat exactly" % weather)
		_check(r["units"] != plain["units"], "%s: weather must change the battle" % weather)
	for number in range(1, 61):
		var info := VoyageData.stage(number)
		var r := BattleSimulator.simulate(TEAM_A, info["enemies"], number, {
			"weather": info["weather"], "boss_rule": info["boss_rule"], "enemy_scale": GameState.campaign_enemy_scale(number)})
		_check(bool(r.get("finished", false)), "Stage %s did not finish" % info["label"])


func _test_boss_rules() -> void:
	for chapter in VoyageData.CHAPTERS:
		var rule_id := String(chapter["boss_rule"])
		var b = BattleScript.new()
		b.simulating = true
		b.instant = true
		b.battle_context = {"seed": 1, "boss_rule": rule_id}
		b.team_a_ids = TEAM_A.duplicate()
		b.team_b_ids = chapter["stages"][9]["enemies"].duplicate()
		b.build_ui()
		_check(b.setup_battle(), "%s: battle setup failed" % rule_id)
		var rule: Dictionary = BattleRules.BOSS_RULES[rule_id]
		var boss := BattleRules.boss_unit(b)
		_check(String(boss.get("id", "")) == String(chapter["boss"]), "%s: wrong boss unit" % rule_id)
		if rule.has("below"):
			var shield_before := int(boss["shield"])
			var atk_before: float = b.get_stat(boss, "atk")
			b.passive_checks()
			_check(not boss["boss_triggered"], "%s: must not trigger at full HP" % rule_id)
			boss["hp"] = int(float(boss["max_hp"]) * (float(rule["below"]) - 0.05))
			b.passive_checks()
			_check(boss["boss_triggered"], "%s: must trigger below the threshold" % rule_id)
			if rule.has("shield"):
				var shield_after := int(boss["shield"])
				_check(shield_after > shield_before, "%s: boss gains a shield" % rule_id)
				b.passive_checks()
				_check(int(boss["shield"]) == shield_after, "%s: only once per battle" % rule_id)
			else:
				_check(b.get_stat(boss, "atk") > atk_before, "%s: boss gains ATK" % rule_id)
		match rule_id:
			"doflamingo_strings":
				b.current_uid = -1
				BattleRules.on_round_start(b, 3)
				for u in b.alive_units(0):
					var tied: bool = u["fx"].any(func(f): return String(f.get("label", "")).begins_with("Tơ"))
					_check(tied != BattleScript.is_front_slot(int(u["slot"])), "Strings must only hit the back row")
			"enel_thunder":
				boss["energy"] = 90
				BattleRules.on_round_start(b, 2)
				_check(int(boss["energy"]) == 90, "Enel gains nothing in round 2")
				BattleRules.on_round_start(b, 3)
				_check(int(boss["energy"]) == 100, "Enel's energy is capped at 100")
			"magellan_venom":
				for u in b.alive_units(0):
					u["hp"] = 2
				BattleRules.on_round_start(b, 1)
				BattleRules.on_round_start(b, 2)
				BattleRules.on_round_start(b, 3)
				for u in b.alive_units(0):
					_check(int(u["hp"]) == (1 if BattleScript.is_front_slot(int(u["slot"])) else 2), "Venom hits the front row and never kills")
		b.free()


## Chỉ đọc/ghi biến trong bộ nhớ rồi trả lại; không gọi hàm nào ghi save.
func _test_bounty_formula() -> void:
	var kept := [GameState.campaign_stage, GameState.campaign_stage_stars, GameState.owned, GameState.tower_floor, GameState.exam_medals]
	var kept_log: Dictionary = GameState.log_best
	GameState.log_best = {}
	GameState.tower_floor = 0
	GameState.exam_medals = {}
	GameState.owned = {"zoro": 1, "ace": 1}
	GameState.campaign_stage = 1
	GameState.campaign_stage_stars = {}
	_check(GameState.bounty() == 32_000_000, "New captain: base bounty plus characters")
	GameState.campaign_stage = 11
	for stage in range(1, 11):
		GameState.campaign_stage_stars[str(stage)] = 3
	# 30 + 2 nhân vật + 10 ải × 2 + 30 sao × 0,5 + boss 20 + trọn sao 10 = 97 triệu
	_check(GameState.bounty() == 97_000_000, "Perfect chapter 1 should give 97M, got %d" % GameState.bounty())
	GameState.campaign_stage = 61
	GameState.owned = {}
	for id in GameData.CHARACTER_IDS:
		GameState.owned[id] = 1
	for stage in range(1, 61):
		GameState.campaign_stage_stars[str(stage)] = 3
	GameState.tower_floor = 100
	for entry in ExamData.EXAMS:
		GameState.exam_medals[entry["id"]] = 3
	for tier in range(1, LogPoseData.TIERS.size() + 1):
		GameState.log_best[str(tier)] = LogPoseData.BATTLES
	_check(GameState.bounty() >= int(BountyData.MILESTONES[-1]["value"]), "Every milestone must be reachable")
	GameState.log_best = kept_log
	GameState.tower_floor = kept[3]
	GameState.exam_medals = kept[4]
	GameState.campaign_stage = kept[0]
	GameState.campaign_stage_stars = kept[1]
	GameState.owned = kept[2]
	_check(BountyData.format(97_000_000) == "97.000.000" and BountyData.format(50) == "50", "Bounty format")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
