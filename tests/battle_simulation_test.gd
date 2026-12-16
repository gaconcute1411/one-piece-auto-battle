extends Node
## Run with: godot --headless --path . res://tests/battle_simulation_test.tscn

var failures := 0


func _ready() -> void:
	_test_same_seed_same_battle()
	_test_seeds_change_the_battle()
	_test_every_character_can_fight()
	_test_full_six_vs_six()
	_test_enemy_scale()
	_test_simulation_leaves_game_state_alone()
	_test_speed_ties_use_combat_power()
	_test_speed_ties_use_player_growth()
	_test_mirror_ties_alternate_sides()
	if failures == 0:
		print("Battle simulation tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d battle simulation test(s) failed." % failures)
		get_tree().quit(1)


func _test_same_seed_same_battle() -> void:
	var a := BattleSimulator.simulate(["zoro", "chopper", "ace"], ["kaido", "law", "enel"], 1234)
	var b := BattleSimulator.simulate(["zoro", "chopper", "ace"], ["kaido", "law", "enel"], 1234)
	_check(bool(a.get("finished", false)), "Simulated battle must finish")
	_check(a["log"] == b["log"], "Same teams and seed must give the same battle log")
	_check(a["units"] == b["units"], "Same teams and seed must give the same final state")


func _test_seeds_change_the_battle() -> void:
	var logs := {}
	for seed in range(8):
		var r := BattleSimulator.simulate(["zoro", "sabo", "marco"], ["shanks", "jinbei", "reiju"], seed)
		logs["\n".join(r["log"])] = true
	_check(logs.size() > 1, "Different seeds should not all play out identically")


func _test_every_character_can_fight() -> void:
	var ids: Array = GameData.CHARACTER_IDS
	for i in ids.size():
		var team_a := [ids[i], ids[(i + 1) % ids.size()], ids[(i + 2) % ids.size()]]
		var team_b := [ids[(i + 3) % ids.size()], ids[(i + 7) % ids.size()], ids[(i + 11) % ids.size()]]
		var r := BattleSimulator.simulate(team_a, team_b, 100 + i)
		_check(bool(r.get("finished", false)), "%s vs %s did not finish" % [team_a, team_b])
		_check(int(r.get("rounds", 99)) <= 40, "%s vs %s ran past the round limit" % [team_a, team_b])
		var dealt := 0
		for unit in r.get("units", []):
			if unit["id"] == ids[i]:
				dealt = int(unit["damage_dealt"]) + int(unit["healing"])
		_check(dealt > 0, "%s neither dealt damage nor healed in a whole battle" % ids[i])


func _test_full_six_vs_six() -> void:
	var r := BattleSimulator.simulate(
		["kaido", "shanks", "zoro", "ace", "sabo", "chopper"],
		["marco", "aokiji", "enel", "akainu", "doflamingo", "garp"], 7)
	_check(bool(r.get("finished", false)), "6v6 battle must finish")
	_check(r.get("units", []).size() == 12, "6v6 battle must create 12 units")


func _test_enemy_scale() -> void:
	var r := BattleSimulator.simulate(["zoro"], ["zoro"], 3, {"enemy_scale": 2.0})
	var left: Dictionary = r["units"][0]
	var right: Dictionary = r["units"][1]
	_check(int(right["max_hp"]) == int(left["max_hp"]) * 2, "enemy_scale must scale the right team's HP")


func _test_simulation_leaves_game_state_alone() -> void:
	var before := [GameState.coins, GameState.beri, GameState.total_wins, GameState.campaign_stage, GameState.pending_battle.duplicate(true)]
	for seed in range(3):
		BattleSimulator.simulate(["zoro", "ace"], ["kaido"], seed)
	var after := [GameState.coins, GameState.beri, GameState.total_wins, GameState.campaign_stage, GameState.pending_battle.duplicate(true)]
	_check(before == after, "Simulations must not grant rewards or touch GameState")


func _test_speed_ties_use_combat_power() -> void:
	# Ace và Marco cùng tốc độ, Marco có lực chiến cao hơn: Marco đi trước dù đứng bên nào, seed nào.
	_check(GameData.character("ace").spd == GameData.character("marco").spd, "Test needs Ace and Marco at equal speed")
	for seed in range(6):
		_check(_first_actor(BattleSimulator.simulate(["ace"], ["marco"], seed)) == "Marco", "Right Marco should act before Ace (seed %d)" % seed)
		_check(_first_actor(BattleSimulator.simulate(["marco"], ["ace"], seed)) == "Marco", "Left Marco should act before Ace (seed %d)" % seed)
	# Hệ số địch nâng lực chiến của Ace vượt Marco nên Ace đi trước.
	_check(_first_actor(BattleSimulator.simulate(["marco"], ["ace"], 11, {"enemy_scale": 3.0})) == "Ace", "enemy_scale must count toward combat power")


func _test_speed_ties_use_player_growth() -> void:
	# Ace của người chơi lên cấp, sao: lực chiến hiển thị vượt Marco địch nên Ace đi trước.
	var saved := [GameState.owned, GameState.character_levels, GameState.team]
	GameState.team = ["ace"]
	for grown in [false, true]:
		GameState.owned = {"ace": 5 if grown else 1}
		GameState.character_levels = {"ace": 40 if grown else 1}
		var battle: Node2D = BattleSimulator.BATTLE_SCRIPT.new()
		battle.simulating = true
		battle.instant = true
		battle.battle_context = {"seed": 11, "team_a": ["ace"], "team_b": ["marco"]}
		battle.team_a_ids = ["ace"]
		battle.team_b_ids = ["marco"]
		battle.build_ui()
		battle.setup_battle()
		var order: Array = battle.turn_order(1)
		var ace: Dictionary = battle.units.filter(func(u): return u["id"] == "ace")[0]
		var marco: Dictionary = battle.units.filter(func(u): return u["id"] == "marco")[0]
		_check(is_equal_approx(battle.get_stat(ace, "spd"), battle.get_stat(marco, "spd")), "Growth test needs equal speed")
		_check(int(ace["entry_cp"]) == GameState.calcCharacterCP("ace"), "In-battle power must equal the displayed power")
		_check(order[0]["id"] == ("ace" if grown else "marco"), "Higher displayed power must act first (grown=%s)" % grown)
		battle.free()
	GameState.owned = saved[0]
	GameState.character_levels = saved[1]
	GameState.team = saved[2]


func _test_mirror_ties_alternate_sides() -> void:
	# Cùng nhân vật ở hai đội: hòa cả SPD lẫn lực chiến, hai đội thay nhau đi trước mỗi hiệp.
	var left_starts := 0
	for seed in range(40):
		var battle: Node2D = BattleSimulator.BATTLE_SCRIPT.new()
		battle.simulating = true
		battle.instant = true
		battle.battle_context = {"seed": seed}
		battle.team_a_ids = ["kaido", "zoro"]
		battle.team_b_ids = ["kaido", "zoro"]
		battle.build_ui()
		battle.setup_battle()
		var first: Array = []
		for round_num in [1, 2, 3]:
			first.append(int(battle.turn_order(round_num)[0]["team"]))
		_check(first[0] != first[1] and first[0] == first[2], "Mirror ties must alternate sides each round (seed %d: %s)" % [seed, first])
		left_starts += int(first[0] == 0)
		battle.free()
	_check(left_starts >= 8 and left_starts <= 32, "Both sides should open round 1 across seeds (left opened %d/40)" % left_starts)
	var a := BattleSimulator.simulate(["kaido", "kaido"], ["kaido", "kaido"], 11)
	var b := BattleSimulator.simulate(["kaido", "kaido"], ["kaido", "kaido"], 11)
	_check(a["log"] == b["log"], "Turn order with equal speeds must be stable")


func _first_actor(result: Dictionary) -> String:
	for line in result["log"]:
		var at: int = line.find(" dùng ")
		if at > 0:
			return line.substr(0, at)
	return ""


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
