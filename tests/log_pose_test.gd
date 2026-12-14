extends Node
## Log Pose: bản đồ, cổ vật trong trận, máu mang theo, tái chiến, mốc quay lại, lưu và thưởng.
## Run with: godot --headless --path . res://tests/log_pose_test.tscn
## Chỉ gọi hàm không ghi save; mọi biến GameState bị đổi đều được trả lại.

const BattleScript = preload("res://battle.gd")
const CREW := ["zoro", "jinbei", "chopper", "ace", "garp", "shanks", "marco", "law"]

var failures := 0


func _ready() -> void:
	_test_map()
	_test_relics_in_battle()
	_test_carried_hp()
	_test_run_rules()
	_test_side_nodes()
	_test_relic_bag()
	_test_checkpoint_and_rewards()
	_test_save_roundtrip()
	_test_same_fight()
	if failures == 0:
		print("Log Pose tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d log pose test(s) failed." % failures)
		get_tree().quit(1)


func _new_run(seed: int = 5) -> Dictionary:
	return LogPoseRun.create(1, CREW, seed, true)


func _test_map() -> void:
	_check(LogPoseData.battle_number(LogPoseData.STEPS.size() - 1) == LogPoseData.BATTLES, "The map must hold exactly ten battles")
	for tier in range(1, LogPoseData.TIERS.size() + 1):
		for seed in range(12):
			for step in range(LogPoseData.STEPS.size()):
				for option in range(LogPoseData.STEPS[step]["options"].size()):
					var node := LogPoseData.node(seed, tier, step, option)
					_check(node == LogPoseData.node(seed, tier, step, option), "The map must be stable")
					if not LogPoseData.is_battle(String(node["kind"])):
						continue
					var unique := {}
					for id in node["enemies"]:
						unique[id] = true
					_check(unique.size() == 6, "Six different enemies at step %d, got %s" % [step, node["enemies"]])
					_check(String(node["weather"]) == "" or BattleRules.WEATHERS.has(node["weather"]), "Unknown weather")
					if node["boss_rule"] != "":
						_check(BattleRules.BOSS_RULES.has(node["boss_rule"]), "Unknown boss rule")
					elif tier == 1:
						_check(node["enemies"].all(func(id): return GameData.char_tier(id) != "UR"), "Tier 1 has no UR outside bosses")
	for id in LogPoseData.RELICS:
		_check(ResourceLoader.exists(LogPoseData.RELICS[id]["icon"]), "Relic %s has no icon" % id)
	for kind in LogPoseData.NODES:
		_check(ResourceLoader.exists(LogPoseData.NODES[kind]["icon"]), "Node %s has no icon" % kind)


func _battle(relics: Array, hp: Dictionary = {}) -> Node:
	var b = BattleScript.new()
	b.simulating = true
	b.instant = true
	b.battle_context = {"seed": 1, "relics": relics, "hero_hp": hp}
	b.team_a_ids = ["zoro", "big_mom"]
	b.team_b_ids = ["zoro", "big_mom"]
	b.build_ui()
	b.setup_battle()
	return b


func _test_relics_in_battle() -> void:
	var plain = _battle([])
	var rich = _battle(["war_compass", "ocean_heart", "conqueror", "arena_cup", "swift_sail", "will_flare"])
	var p: Dictionary = plain.units[0]
	var r: Dictionary = rich.units[0]
	_check(int(r["atk"]) == roundi(float(p["atk"]) * 1.10), "War compass raises ATK by 10%")
	_check(int(r["max_hp"]) == roundi(float(p["max_hp"]) * 1.15) and int(r["hp"]) == int(r["max_hp"]), "Ocean heart raises max HP and starts full")
	_check(is_equal_approx(float(r["crit"]), float(p["crit"]) + 0.10) and is_equal_approx(float(r["crit_dmg"]), float(p["crit_dmg"]) + 0.25), "Crit relics add points")
	_check(is_equal_approx(float(r["spd"]), float(p["spd"]) * 1.08), "Sail raises speed")
	_check(int(r["energy"]) == int(p["energy"]) + 15, "Flare gives 15 energy")
	for u in rich.units:
		if int(u["team"]) == 1 and u["id"] == "zoro":
			_check(int(u["atk"]) == int(p["atk"]) and int(u["energy"]) == 0, "Enemies get no relics")
	plain.free()
	rich.free()

	var b = _battle(["battle_plan", "haoshoku", "captain_coat", "phoenix", "guard_stone"])
	var ally := {"team": 0}
	var foe := {"team": 1}
	_check(is_equal_approx(BattleRules.damage_factor(b, {"skill_key": "basic"}, foe, ally), 1.12), "Battle plan boosts basic attacks")
	_check(is_equal_approx(BattleRules.damage_factor(b, {"skill_key": "ult"}, foe, ally), 1.15), "Haoshoku boosts ultimates")
	_check(is_equal_approx(BattleRules.damage_factor(b, {"skill_key": "s1"}, ally, foe), 0.90), "Coat cuts damage taken")
	_check(is_equal_approx(BattleRules.damage_factor(b, {"skill_key": "ult"}, ally, foe), 0.90), "Enemy ultimates are not boosted")
	_check(is_equal_approx(BattleRules.heal_factor(b, 0), 1.2) and is_equal_approx(BattleRules.heal_factor(b, 1), 1.0), "Phoenix heals only allies")
	_check(is_equal_approx(BattleRules.shield_factor(b, 0), 1.2) and is_equal_approx(BattleRules.shield_factor(b, 1), 1.0), "Shell shields only allies")
	b.free()

	b = _battle(["bloodstone"], {"zoro": 0.5})
	var hero: Dictionary = b.units[0]
	var before := int(hero["hp"])
	BattleRules.on_hit_landed(b, hero, 1000, {"skill_key": "s1"})
	_check(int(hero["hp"]) == before + 80, "Bloodstone heals 8% of the damage")
	BattleRules.on_hit_landed(b, hero, 1000, {"extra": true})
	_check(int(hero["hp"]) == before + 80, "Counters do not drain")
	b.free()


## Big Mom có nội tại đặt lại HP đầy lúc vào trận: máu mang theo phải áp sau nội tại.
func _test_carried_hp() -> void:
	var b = _battle([], {"zoro": 0.25, "big_mom": 0.5})
	for u in b.units:
		if int(u["team"]) == 1:
			_check(int(u["hp"]) == int(u["max_hp"]), "Enemies start full")
		else:
			var wanted := 0.25 if u["id"] == "zoro" else 0.5
			_check(absf(float(u["hp"]) / float(u["max_hp"]) - wanted) < 0.001, "%s must start at %s" % [u["id"], wanted])
	b.units[0]["alive"] = false
	_check(float(b.hero_hp_left()["zoro"]) == 0.0, "The fallen report zero HP")
	b.free()


func _win(run: Dictionary, hp: float = 0.5, option: int = 0) -> Dictionary:
	var fight := LogPoseRun.start_fight(run, option)
	_check(not fight.is_empty(), "A fight must start at step %d" % int(run["step"]))
	var left := {}
	for id in fight.get("team_a", []):
		left[id] = hp
	return LogPoseRun.finish_fight(run, true, left)


func _test_run_rules() -> void:
	var run := _new_run()
	run["team"] = ["", "", "", "zoro", "ace", ""]
	var fight := LogPoseRun.start_fight(run, 0)
	_check(fight["team_a"] == ["zoro", "ace"] and is_equal_approx(float(fight["enemy_scale"]), 0.60 * 0.75), "The fight uses the chosen team and tier power")
	_check(LogPoseRun.start_fight(run, 0)["seed"] == fight["seed"], "An unfinished fight comes back unchanged")
	_check(not LogPoseRun.enter(run, 0), "No detours during a fight")
	run["hp"]["law"] = 0.4
	LogPoseRun.finish_fight(run, true, {"zoro": 0.5, "ace": 0.0})
	_check(is_equal_approx(float(run["hp"]["zoro"]), 0.55), "Fighters heal 5%")
	_check(is_equal_approx(float(run["hp"]["law"]), 0.50), "The bench heals 10%")
	_check(float(run["hp"]["ace"]) == 0.0 and not run["team"].has("ace"), "The fallen stay down and leave the team")
	_check(int(run["coins"]) == 30 and int(run["step"]) == 1, "A win pays coins and moves on")
	LogPoseRun.set_team(run, ["ace", "zoro", "zoro", "robin", "", ""])
	_check(run["team"] == ["", "zoro", "", "", "", ""], "Fallen, repeated and unknown members are refused")

	var before: Dictionary = run["hp"].duplicate()
	var first := LogPoseRun.start_fight(run, 0)
	LogPoseRun.finish_fight(run, false, {})
	_check(run["status"] == "lost" and run["hp"] == before and int(run["step"]) == 1, "A loss keeps HP from before the fight")
	_check(LogPoseRun.start_fight(run, 0).is_empty(), "A lost run cannot simply fight again")
	_check(LogPoseRun.use_retry(run) and not LogPoseRun.can_retry(run), "One retry per run")
	_check(LogPoseRun.start_fight(run, 0)["seed"] != first["seed"], "The retry is a new fight")


func _test_side_nodes() -> void:
	var run := _new_run()
	for id in run["hp"]:
		run["hp"][id] = 0.5
	run["hp"]["ace"] = 0.0
	run["step"] = 2
	run["path"] = [0, 0]
	var resting := run.duplicate(true)
	_check(LogPoseRun.enter(resting, 1) and not LogPoseRun.enter(resting, 0), "Entering a node locks the choice")
	_check(not LogPoseRun.rest(resting, "revive", "zoro"), "Only the fallen can be revived")
	_check(LogPoseRun.rest(resting, "revive", "ace") and is_equal_approx(float(resting["hp"]["ace"]), 0.40), "Rest revives at 40%")
	_check(int(resting["step"]) == 3 and not LogPoseRun.rest(resting, "heal"), "One action per rest stop")
	_check(LogPoseRun.enter(run, 0) and run["offer"].size() == 3 and int(run["step"]) == 3, "Treasure offers three relics")
	_check(LogPoseRun.start_fight(run, 0).is_empty(), "The offer must be settled first")

	var shop := _new_run()
	shop["step"] = 5
	shop["coins"] = 50
	shop["hp"]["zoro"] = 0.2
	LogPoseRun.enter(shop, 0)
	_check(LogPoseRun.buy(shop, "heal") and int(shop["coins"]) == 10 and is_equal_approx(float(shop["hp"]["zoro"]), 0.35), "The shop heals for 40 coins")
	_check(not LogPoseRun.buy(shop, "heal") and not LogPoseRun.buy(shop, "relic"), "Sold out or too poor")
	_check(LogPoseRun.leave_shop(shop) and int(shop["step"]) == 6, "Leaving moves on")

	for seed in range(10):
		var visit := _new_run(seed)
		visit["step"] = 5
		visit["coins"] = 100
		visit["hp"]["ace"] = 0.0
		visit["hp"]["zoro"] = 0.02
		LogPoseRun.enter(visit, 1)
		for index in range(LogPoseRun.event(visit)["choices"].size()):
			var copy := visit.duplicate(true)
			_check(LogPoseRun.choose_event(copy, index, "ace") != "", "Every event choice must work")
			_check(int(copy["step"]) == 6 and int(copy["coins"]) >= 0 and float(copy["hp"]["zoro"]) > 0.0, "Events never kill or leave debt")


func _test_relic_bag() -> void:
	var run := _new_run()
	run["relics"] = ["war_compass", "ohara_book", "seastone", "ocean_heart", "conqueror"]
	LogPoseRun._offer(run, "test")
	var wanted := String(run["offer"][0])
	_check(run["offer"].all(func(id): return not run["relics"].has(id)), "Held relics are never offered")
	_check(not LogPoseRun.take_relic(run, wanted) and not LogPoseRun.take_relic(run, "war_compass", "seastone"), "A full bag needs a swap, and only offered relics count")
	_check(LogPoseRun.take_relic(run, wanted, "seastone") and run["relics"].size() == 5 and not run["relics"].has("seastone"), "The swap keeps five relics")


func _test_checkpoint_and_rewards() -> void:
	var kept := [GameState.log_run, GameState.log_best]
	GameState.log_best = {}
	var run := _new_run()
	GameState.log_run = run
	run["step"] = 6
	run["path"] = [0, 0, 0, 0, 0, 0]
	LogPoseRun.start_fight(run, 0)
	var bounty_before := GameState.bounty()
	var reward := GameState._finish_log_battle(true, {})
	_check(int(reward["coins"]) == 60 and int(reward["run_coins"]) == 80, "The mini boss pays its own reward")
	_check(GameState.bounty() - bounty_before == 5 * BountyData.PER_LOG_BATTLE, "Bounty follows the furthest battle")
	_check(run["status"] == "map" and not run["checkpoint"].is_empty(), "The mini boss saves a checkpoint")
	var relic := String(run["offer"][0])
	LogPoseRun.take_relic(run, relic)
	for id in run["hp"]:
		run["hp"][id] = 1.0
	run["checkpoint"]["hp"] = run["hp"].duplicate()
	LogPoseRun.set_team(run, LogPoseRun.formation(CREW.slice(0, 6)))
	LogPoseRun.start_fight(run, 0)
	_check(int(GameState._finish_log_battle(true, {"zoro": 1.0})["beri"]) == 350, "Battle 6 pays once")
	LogPoseRun.start_fight(run, 0)
	GameState._finish_log_battle(false, {})
	var restored := LogPoseRun.use_checkpoint(run)
	_check(int(restored["step"]) == 7 and restored["relics"] == [relic] and restored["offer"].is_empty(), "The checkpoint remembers the chosen relic")
	_check(not LogPoseRun.can_return({"status": "lost", "checkpoint": restored["checkpoint"]}), "The checkpoint works once")
	restored["rewarded"] = int(run["rewarded"])
	GameState.log_run = restored
	LogPoseRun.set_team(restored, LogPoseRun.formation(CREW.slice(0, 6)))
	LogPoseRun.start_fight(restored, 0)
	_check(not GameState._finish_log_battle(true, {"zoro": 1.0}).has("beri"), "Replayed battles pay nothing twice")

	GameState.log_best = {}
	var free := LogPoseRun.create(1, CREW, 9, false)
	free["step"] = 13
	GameState.log_run = free
	LogPoseRun.start_fight(free, 0)
	reward = GameState._finish_log_battle(true, {"zoro": 1.0})
	_check(not reward.has("beri") and int(reward["coins"]) == LogPoseData.first_clear_coins(1), "Practice runs pay only the first clear")
	_check(free["status"] == "won" and GameState.is_log_tier_cleared(1), "Battle ten finishes the run")
	GameState.log_run = kept[0]
	GameState.log_best = kept[1]


func _test_save_roundtrip() -> void:
	var run := _new_run()
	_win(run)
	LogPoseRun.start_fight(run, 0)
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(run))
	var restored := LogPoseRun.restore(loaded)
	var a := LogPoseRun.start_fight(run, 0)
	var b := LogPoseRun.start_fight(restored, 0)
	_check(a["seed"] == b["seed"] and a["team_b"] == b["team_b"] and a["team_a"] == b["team_a"], "A saved run resumes the same fight")
	_check(LogPoseRun.restore({}).is_empty() and LogPoseRun.restore({"tier": 1}).is_empty(), "Broken runs are dropped")


## Đội hình, máu, cổ vật và hạt giống giống nhau thì diễn biến phải giống nhau.
func _test_same_fight() -> void:
	var options := {"enemy_scale": 0.9, "relics": ["bloodstone", "haoshoku"], "hero_hp": {"zoro": 0.4, "marco": 0.7}}
	var a := BattleSimulator.simulate(["zoro", "marco", "jinbei"], ["kaido", "law", "enel"], 77, options)
	var b := BattleSimulator.simulate(["zoro", "marco", "jinbei"], ["kaido", "law", "enel"], 77, options)
	_check(bool(a["finished"]) and a["log"] == b["log"] and a["units"] == b["units"], "Same seed, same battle")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
