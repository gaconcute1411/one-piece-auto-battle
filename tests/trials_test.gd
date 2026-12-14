extends Node
## Kỳ thi Hải quân và Tháp Impel Down: dữ liệu, điều kiện đội hình, luật mới, phần thưởng.
## Run with: godot --headless --path . res://tests/trials_test.tscn
## Chỉ gọi hàm không ghi save; mọi biến GameState bị đổi đều được trả lại.

const BattleScript = preload("res://battle.gd")
const TEAM := ["jinbei", "zoro", "garp", "ace", "chopper", "shanks"]

var failures := 0


func _ready() -> void:
	_test_tower_floors()
	_test_exam_data()
	_test_exam_weeks()
	_test_new_rules()
	_test_base_stats_flag()
	_test_exam_rewards()
	if failures == 0:
		print("Trials tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d trials test(s) failed." % failures)
		get_tree().quit(1)


func _test_tower_floors() -> void:
	_check(TowerData.floor_info(0).is_empty() and TowerData.floor_info(101).is_empty(), "Floors outside 1..100 must not exist")
	for number in range(1, 101):
		var info := TowerData.floor_info(number)
		var enemies: Array = info["enemies"]
		var unique := {}
		for id in enemies:
			unique[id] = true
		_check(enemies.size() == 6 and unique.size() == 6, "Floor %d needs six different enemies, got %s" % [number, enemies])
		_check(BattleRules.ZONES.has(info["rule"]), "Floor %d: unknown zone rule" % number)
		_check(info["boss"] == (number % 10 == 0), "Floor %d: boss flag" % number)
		if info["boss"]:
			_check(enemies[0] == TowerData.BOSSES[number][0] and BattleRules.BOSS_RULES.has(info["boss_rule"]), "Floor %d: boss setup" % number)
		else:
			var ur := enemies.filter(func(id): return GameData.char_tier(id) == "UR").size()
			_check(ur <= int(TowerData.ZONES[info["zone"]]["ur"]), "Floor %d has too many UR enemies" % number)
		_check(TowerData.floor_info(number) == info, "Floor %d must be stable" % number)
		if number > 10:
			_check(TowerData.enemy_scale(number) > TowerData.enemy_scale(number - 10), "Floor %d must be harder than ten floors below" % number)
	for number in [10, 40, 60, 70, 90, 100]:
		var info := TowerData.floor_info(number)
		var r := BattleSimulator.simulate(TEAM, info["enemies"], number, {"weather": info["rule"], "boss_rule": info["boss_rule"], "enemy_scale": 0.8})
		_check(bool(r.get("finished", false)), "Floor %d did not finish" % number)


func _test_exam_data() -> void:
	for entry in ExamData.EXAMS:
		var id := String(entry["id"])
		_check(entry["enemies"].all(func(e): return GameData.CHARACTERS.has(e)), "%s: unknown enemy" % id)
		_check(entry["weather"] == "" or BattleRules.WEATHERS.has(entry["weather"]), "%s: unknown weather" % id)
		for rule in entry["rules"]:
			var text := ExamData.rule_text(rule)
			_check(not text.is_empty() and not "?" in text, "%s: rule has no text" % id)
	_check(not ExamData.team_allowed("iron_wall", TEAM), "Iron wall forbids healers")
	_check(not ExamData.team_allowed("tribunal", TEAM), "Tribunal forbids marines")
	_check(not ExamData.team_allowed("underdogs", TEAM), "Underdogs forbids UR")
	_check(ExamData.team_allowed("no_fruit", TEAM), "Jinbei, Zoro, Garp, Shanks have no devil fruit")
	_check(ExamData.team_allowed("swordsmen", ["zoro", "mihawk", "oden"]), "Three swordsmen are enough")
	_check(not ExamData.team_allowed("all_round", ["zoro", "oden"]), "Two warriors are one role")
	_check(not ExamData.team_allowed("rescue", []), "An empty team cannot enter")


func _test_exam_weeks() -> void:
	var seen := {}
	for week in range(8):
		var ids := ExamData.weekly_ids(week)
		_check(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "Each week offers three different exams")
		for id in ids:
			seen[id] = int(seen.get(id, 0)) + 1
	_check(seen.size() == 8, "Every exam must come around")


func _make_battle(context: Dictionary, team_b: Array) -> Node:
	var b = BattleScript.new()
	b.simulating = true
	b.instant = true
	b.battle_context = context
	b.team_a_ids = TEAM.duplicate()
	b.team_b_ids = team_b.duplicate()
	b.build_ui()
	b.setup_battle()
	b.current_uid = -1
	return b


func _test_new_rules() -> void:
	var b = BattleScript.new()
	b.battle_context = {"weather": "beast"}
	var hit := {"skill_key": "s1", "area": false}
	_check(is_equal_approx(BattleRules.damage_factor(b, hit, {"slot": 4}), 1.12), "Beast hell hurts the front row")
	_check(is_equal_approx(BattleRules.damage_factor(b, hit, {"slot": 1}), 1.0), "Beast hell spares the back row")
	b.battle_context = {"weather": "freezing"}
	_check(BattleRules.turn_energy(b) == -5, "Freezing hell slows energy")
	b.free()

	b = _make_battle({"seed": 1, "boss_rule": "whitebeard_quake"}, ["whitebeard"])
	for u in b.alive_units(0):
		u["hp"] = 2
	BattleRules.on_round_start(b, 2)
	_check(b.alive_units(0).all(func(u): return int(u["hp"]) == 2), "The quake waits for round 3")
	BattleRules.on_round_start(b, 3)
	BattleRules.on_round_start(b, 6)
	_check(b.team_alive(0) == 6 and b.alive_units(0).all(func(u): return int(u["hp"]) == 1), "The quake never kills")
	b.free()

	b = _make_battle({"seed": 1, "boss_rule": "big_mom_soul"}, ["big_mom"])
	var big_mom := BattleRules.boss_unit(b)
	big_mom["hp"] = int(big_mom["max_hp"]) / 2
	var hp_before := int(big_mom["hp"])
	BattleRules.on_round_start(b, 3)
	_check(int(big_mom["hp"]) > hp_before, "Big Mom heals in round 3")
	b.free()

	b = _make_battle({"seed": 1, "boss_rule": "akainu_magma"}, ["akainu"])
	var before: float = b.fx_sum(b.alive_units(0)[0], "heal_in")
	BattleRules.on_round_start(b, 3)
	_check(is_equal_approx(b.fx_sum(b.alive_units(0)[0], "heal_in"), before - 0.4), "Magma cuts healing received")
	b.free()

	b = _make_battle({"seed": 1, "boss_rule": "teach_darkness"}, ["teach"])
	var target: Dictionary = b.alive_units(0)[0]
	target["fx"] = [{"t": "mod", "stat": "atk", "pct": 0.2, "turns": 3, "label": "thử"}]
	BattleRules.on_round_start(b, 3)
	_check(target["fx"].is_empty(), "Darkness removes one buff")
	b.free()


## Kỳ thi bỏ qua mọi nâng cấp: hai đội có cùng chỉ số gốc.
func _test_base_stats_flag() -> void:
	var levels: Dictionary = GameState.character_levels
	GameState.character_levels = {"zoro": 50}
	var context := {"seed": 1, "team_a": ["zoro"], "team_b": ["zoro"], "enemy_scale": 1.0}
	var upgraded = _make_battle(context, ["zoro"])
	context["base_stats"] = true
	var plain = _make_battle(context, ["zoro"])
	_check(int(upgraded.units[0]["max_hp"]) > int(upgraded.units[1]["max_hp"]), "Normal battles use upgrades")
	_check(int(plain.units[0]["max_hp"]) == int(plain.units[1]["max_hp"]), "Exams ignore upgrades")
	upgraded.free()
	plain.free()
	GameState.character_levels = levels


func _test_exam_rewards() -> void:
	var kept := [GameState.exam_medals, GameState.exam_week, GameState.exam_week_best, GameState.tower_floor]
	GameState.exam_medals = {}
	GameState.exam_week = -1
	GameState.exam_week_best = {}
	var weekly := String(GameState.weekly_exam_ids()[0])
	var other := ""
	for entry in ExamData.EXAMS:
		if not GameState.weekly_exam_ids().has(entry["id"]):
			other = String(entry["id"])
	_check(GameState.is_exam_tier_unlocked(weekly, 1) and not GameState.is_exam_tier_unlocked(weekly, 2), "Tier 2 needs the tier 1 medal")
	var bounty_before := GameState.bounty()
	var first: Dictionary = GameState._finish_exam(weekly, 1)
	_check(int(first["coins"]) == 60 + 30 and int(first["medal"]) == 1, "First pass pays medal and weekly reward")
	_check(GameState.bounty() - bounty_before == BountyData.PER_MEDAL, "A medal raises the bounty once")
	_check(int(GameState._finish_exam(weekly, 1)["coins"]) == 0, "Passing again pays nothing")
	_check(int(GameState._finish_exam(weekly, 2)["coins"]) == 120 + 60, "Tier 2 pays only its own part")
	GameState.exam_week -= 1
	_check(GameState.exam_week_tier(weekly) == 0, "A new week resets weekly progress")
	_check(int(GameState._finish_exam(weekly, 2)["coins"]) == 30 + 60, "A new week pays both weekly tiers again")
	_check(int(GameState._finish_exam(other, 1)["coins"]) == 60, "Exams outside the week pay only the medal")
	_check(GameState.bounty() - bounty_before == BountyData.PER_MEDAL * 3, "Medals stay after the week ends")
	GameState.exam_medals = kept[0]
	GameState.exam_week = kept[1]
	GameState.exam_week_best = kept[2]


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
