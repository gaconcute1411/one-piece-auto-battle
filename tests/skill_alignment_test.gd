extends Node
## Run with: godot --headless --path . res://tests/skill_alignment_test.tscn

const BattleScript = preload("res://battle.gd")
var failures := 0


func _ready() -> void:
	var battle = BattleScript.new()
	_test_all_characters_have_descriptions_and_runtime_kits(battle)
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
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_skills_v2.json"))
	_check(parsed is Dictionary, "Could not read character skill descriptions")
	if not parsed is Dictionary:
		return
	_check(parsed.size() == 24, "Expected 24 character skill profiles, got %d" % parsed.size())
	for id in GameData.CHARACTERS:
		_check(parsed.has(id), "%s is missing its description profile" % id)
		var runtime: Dictionary = battle.build_extra_character(String(id))
		battle.apply_v2_skill_tuning(String(id), runtime["skills"])
		for key in ["basic", "s1", "s2", "ult"]:
			_check(runtime["skills"].has(key), "%s is missing runtime skill %s" % [id, key])
			_check(not String(runtime["skills"][key].get("name", "")).is_empty(), "%s has no name for %s" % [id, key])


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


func _test_zoro_and_marco_rules(battle: Node) -> void:
	var zoro: Dictionary = battle.build_extra_character("zoro")
	battle.apply_v2_skill_tuning("zoro", zoro["skills"])
	_check(bool(zoro["skills"]["ult"].get("extra_turn_on_kill", false)), "Zoro ultimate must grant its one repeat on a kill")
	var marco: Dictionary = battle.build_extra_character("marco")
	battle.apply_v2_skill_tuning("marco", marco["skills"])
	_check(float(marco["skills"]["ult"]["revive_ally"].get("pct", 0.0)) == 0.35, "Marco ultimate must revive at 35% max HP")
	_check(bool(marco["skills"]["ult"]["revive_ally"].get("once", false)), "Marco revive must be limited to once per battle")


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error(message)
