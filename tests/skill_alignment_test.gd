extends Node
## Run with: godot --headless --path . res://tests/skill_alignment_test.tscn

const BattleScript = preload("res://battle.gd")
var failures := 0


func _ready() -> void:
	var battle = BattleScript.new()
	_test_all_characters_have_descriptions_and_runtime_kits(battle)
	_test_battle_definitions_are_independent_copies()
	_test_non_stacking_buffs(battle)
	_test_zoro_and_marco_rules(battle)
	battle.free()
	if failures == 0:
		print("Skill alignment tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d skill alignment test(s) failed." % failures)
		get_tree().quit(1)


func _test_all_characters_have_descriptions_and_runtime_kits(battle: Node) -> void:
	_check(GameData.CHARACTERS.size() == 33, "Expected 33 characters, got %d" % GameData.CHARACTERS.size())
	battle.initialize_character_roster()
	for id in GameData.CHARACTERS:
		var data: CharacterData = GameData.character(String(id))
		_check(data != null, "%s has no data file" % id)
		if data == null:
			continue
		for problem in data.validate():
			_check(false, problem)
		var profile: Dictionary = GameData.character_profile(String(id))
		for key in ["passive", "basic", "s1", "s2", "ult"]:
			_check(not String(profile.get(key, {}).get("description", "")).is_empty(), "%s is missing its %s description" % [id, key])
		var runtime: Dictionary = battle.roster[id]
		for key in ["basic", "s1", "s2", "ult"]:
			_check(runtime["skills"].has(key), "%s is missing runtime skill %s" % [id, key])
			_check(not String(runtime["skills"][key].get("name", "")).is_empty(), "%s has no name for %s" % [id, key])


func _test_battle_definitions_are_independent_copies() -> void:
	var first: Dictionary = GameData.battle_definition("zoro")
	first["skills"]["ult"]["hits"].append(99.0)
	first["hp"] = 1
	var second: Dictionary = GameData.battle_definition("zoro")
	_check(second["skills"]["ult"]["hits"].size() == 6, "Editing a battle definition must not change the character data")
	_check(int(second["hp"]) == GameData.character("zoro").hp, "Editing a battle definition must not change base stats")


func _test_non_stacking_buffs(battle: Node) -> void:
	var unit := {"fx": [
		{"t": "mod", "stat": "def", "pct": 0.1},
		{"t": "mod", "stat": "def", "pct": 0.25},
		{"t": "mod", "stat": "def", "pct": -0.05},
	]}
	_check(is_equal_approx(battle.fx_sum(unit, "def"), 0.2), "DEF buffs should select +25% and then apply the -5% debuff")
	unit["fx"] = [
		{"t": "mod", "stat": "taken", "pct": -0.1},
		{"t": "mod", "stat": "taken", "pct": -0.25},
	]
	_check(is_equal_approx(battle.fx_sum(unit, "taken"), -0.25), "Damage reduction buffs should keep only the strongest active value")


func _test_zoro_and_marco_rules(_battle: Node) -> void:
	var zoro: Dictionary = GameData.battle_definition("zoro")
	# Bản v3.1: Ultimate của Zoro không còn thêm lượt khi hạ gục, thay bằng +50 năng lượng.
	_check(not zoro["skills"]["ult"].has("extra_turn_on_kill"), "Zoro ultimate must no longer grant a repeat on a kill")
	_check(int(zoro["skills"]["ult"].get("energy_on_kill", 0)) == 50, "Zoro ultimate must grant 50 energy on a kill")
	var marco: Dictionary = GameData.battle_definition("marco")
	_check(is_equal_approx(float(marco["skills"]["ult"]["revive_ally"].get("pct", 0.0)), 0.4), "Marco ultimate must revive at 40% max HP")
	_check(bool(marco["skills"]["ult"]["revive_ally"].get("once", false)), "Marco revive must be limited to once per battle")


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error(message)
