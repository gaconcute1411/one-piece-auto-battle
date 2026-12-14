extends Node
## Run with: godot --headless --path . res://tests/stat_growth_test.tscn

var _failures: int = 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var old_owned := GameState.owned.duplicate(true)
	var old_levels := GameState.character_levels.duplicate(true)
	var old_team := GameState.team.duplicate()
	var old_positions := GameState.team_positions.duplicate()
	var old_eq := GameState.equipment.duplicate(true)
	var old_tr := GameState.treasures.duplicate(true)
	var old_gems := GameState.equipment_gem_sockets.duplicate(true)
	var old_bt := GameState.breakthrough_levels.duplicate(true)
	var old_tal := GameState.talent_levels.duplicate(true)
	var old_fr := GameState.devil_fruits_equipped.duplicate(true)
	var old_pet := GameState.active_pet
	var old_sup := GameState.support_team.duplicate()
	var old_ship := GameState.ship_crew.duplicate()

	_test_lv1_star1_zero_growth()
	_test_star2_exact_rate()
	_test_chopper_vs_zoro_atk_growth()
	_test_monotonic_star_and_level_cp()
	_test_double_primary_stats_doubles_cp()
	_test_final_stats_matches_battle_make_unit()

	GameState.owned = old_owned
	GameState.character_levels = old_levels
	GameState.team = old_team
	GameState.team_positions = old_positions
	GameState.equipment = old_eq
	GameState.treasures = old_tr
	GameState.equipment_gem_sockets = old_gems
	GameState.breakthrough_levels = old_bt
	GameState.talent_levels = old_tal
	GameState.devil_fruits_equipped = old_fr
	GameState.active_pet = old_pet
	GameState.support_team = old_sup
	GameState.ship_crew = old_ship

	if _failures == 0:
		print("Stat growth tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d stat growth test(s) failed." % _failures)
		get_tree().quit(1)


func _reset_clean() -> void:
	GameState.team = []
	GameState.team_positions = ["", "", "", "", "", ""]
	GameState.equipment = {}
	GameState.treasures = {}
	GameState.equipment_gem_sockets = {}
	GameState.breakthrough_levels = {}
	GameState.talent_levels = {}
	GameState.devil_fruits_equipped = {}
	GameState.active_pet = ""
	GameState.support_team = ["", "", "", "", "", ""]
	GameState.ship_crew = []


func _test_lv1_star1_zero_growth() -> void:
	_reset_clean()
	for id in ["zoro", "chopper", "kaido", "enel"]:
		GameState.owned[id] = 1
		GameState.character_levels[id] = 1
		var g := GameState.character_growth(id)
		for stat in ["hp", "atk", "mag", "def"]:
			_check(int(g[stat]) == 0, "%s lv1 s1 %s growth must be 0, got %d" % [id, stat, int(g[stat])])


func _test_star2_exact_rate() -> void:
	_reset_clean()
	for id in ["zoro", "chopper", "kaido"]:
		GameState.owned[id] = 2
		GameState.character_levels[id] = 1
		var g := GameState.character_growth(id)
		var base: Dictionary = GameData.BASE_STATS[id]
		for stat in ["hp", "atk", "mag", "def"]:
			var expected := int(round(float(base[stat]) * float(GameData.STAR_RATE_PER_STEP[stat])))
			_check(int(g[stat]) == expected, "%s s2 %s expected %d, got %d" % [id, stat, expected, int(g[stat])])


func _test_chopper_vs_zoro_atk_growth() -> void:
	_reset_clean()
	for id in ["zoro", "chopper"]:
		GameState.owned[id] = 5
		GameState.character_levels[id] = 40
	var g_zoro := GameState.character_growth("zoro")
	var g_chopper := GameState.character_growth("chopper")
	_check(int(g_chopper["atk"]) < int(g_zoro["atk"]), "Chopper ATK growth (%d) must be less than Zoro (%d)" % [int(g_chopper["atk"]), int(g_zoro["atk"])])


func _test_monotonic_star_and_level_cp() -> void:
	_reset_clean()
	for id in ["zoro", "chopper", "kaido", "enel"]:
		GameState.owned[id] = 1
		GameState.character_levels[id] = 1
		var prev_cp := GameState.calcCharacterCP(id)
		for lv in [2, 10, 30, 60, 100]:
			GameState.character_levels[id] = lv
			var cp := GameState.calcCharacterCP(id)
			_check(cp >= prev_cp, "%s level %d CP dropped (%d -> %d)" % [id, lv, prev_cp, cp])
			prev_cp = cp
		GameState.character_levels[id] = 30
		prev_cp = GameState.calcCharacterCP(id)
		for st in range(2, GameData.MAX_STARS + 1):
			GameState.owned[id] = st
			var cp := GameState.calcCharacterCP(id)
			_check(cp >= prev_cp, "%s star %d CP dropped (%d -> %d)" % [id, st, prev_cp, cp])
			prev_cp = cp


func _test_double_primary_stats_doubles_cp() -> void:
	var base := {"name": "test", "role": "DPS", "hp": 10000.0, "atk": 1200.0, "mag": 300.0, "def": 500.0, "crit_rate": 0.2, "crit_dmg": 1.5, "evasion": 0.05, "spd": 100.0}
	var doubled := base.duplicate(true)
	for stat in ["hp", "atk", "mag", "def"]:
		doubled[stat] = float(base[stat]) * 2.0
	var cp1 := GameState.calcCharacterCP(base)
	var cp2 := GameState.calcCharacterCP(doubled)
	var ratio := float(cp2) / float(maxi(1, cp1))
	_check(ratio > 2.0 and ratio < 2.5, "Doubling 4 primary stats should slightly more than double CP, got ratio %.3f (%d -> %d)" % [ratio, cp1, cp2])


func _test_final_stats_matches_battle_make_unit() -> void:
	_reset_clean()
	GameState.owned["zoro"] = 6
	GameState.character_levels["zoro"] = 45
	GameState.owned["marco"] = 4
	GameState.character_levels["marco"] = 30
	GameState.team = ["zoro"]
	GameState.team_positions = ["zoro", "", "", "", "", ""]
	GameState.support_team = ["marco", "", "", "", "", ""]
	GameState.equipment = {"zoro": {"Vũ khí": "thunder_sword", "Giáp": "thunder_armor"}}
	GameState.breakthrough_levels["zoro"] = 5
	GameState.talent_levels["zoro"] = {"basic": 4, "special": 3}
	GameState.devil_fruits_equipped["zoro"] = "mera_mera"
	GameState.active_pet = "inuarashi"

	var expected := GameState.final_stats("zoro")
	var battle_script := load("res://battle.gd") as GDScript
	var b := battle_script.new() as Node2D
	b.simulating = true
	b.instant = true
	b.battle_context = {"team_a": ["zoro"], "team_b": ["kaido"], "mode": "campaign", "stage": 1}
	b.initialize_character_roster()
	var u: Dictionary = b.make_unit("zoro", 0, 0, 1)

	for stat in ["hp", "atk", "mag", "def"]:
		var u_val := int(u["max_hp"]) if stat == "hp" else int(u[stat])
		var e_val := roundi(float(expected[stat]))
		_check(absi(u_val - e_val) <= 1, "battle make_unit %s (%d) != final_stats (%d)" % [stat, u_val, e_val])
	_check(absf(float(u["spd"]) - float(expected["spd"])) <= 1.0, "battle spd mismatch")
	for sec in ["crit", "crit_dmg", "accuracy", "evasion", "effect_res"]:
		_check(absf(float(u[sec]) - float(expected[sec])) <= 0.001, "battle %s (%.4f) != final_stats (%.4f)" % [sec, float(u[sec]), float(expected[sec])])
	b.free()


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
