extends Node
## Đo độ khó Log Pose bằng cách chạy trọn nhiều chuyến với một người chơi máy đơn giản.
## Run with: godot --headless --path . res://tools/log_pose_report.tscn -- --runs=40 --growth=1.0,1.5
##
## growth: đội người chơi mạnh gấp mấy lần chỉ số gốc (chia vào hệ số địch). Không ghi save.

func _ready() -> void:
	var runs := 30
	var growths := [1.0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			runs = int(arg.trim_prefix("--runs="))
		elif arg.begins_with("--growth="):
			growths = Array(arg.trim_prefix("--growth=").split(",")).map(func(x): return float(x))
	print("cấp | sức đội | hoàn thành | trận thắng TB | thua ở trận")
	for growth in growths:
		for tier in range(1, LogPoseData.TIERS.size() + 1):
			_measure(tier, growth, runs)
	get_tree().quit(0)


func _measure(tier: int, growth: float, runs: int) -> void:
	var finished := 0
	var wins := 0
	var lost := {}
	for i in range(runs):
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + i
		var ids: Array = GameData.CHARACTER_IDS.duplicate()
		var crew: Array = []
		while crew.size() < LogPoseData.ROSTER_MAX:
			crew.append(ids.pop_at(rng.randi_range(0, ids.size() - 1)))
		var run := play(LogPoseRun.create(tier, crew, 7000 + i, true), growth)
		wins += int(run["wins"])
		if run["status"] == "won":
			finished += 1
		else:
			var number := LogPoseData.battle_number(int(run["step"]))
			lost[number] = int(lost.get(number, 0)) + 1
	lost.sort()
	print("%d | x%.2f | %d%% | %.1f | %s" % [tier, growth, roundi(100.0 * finished / runs), float(wins) / runs, lost])


## Người chơi máy: đội khỏe nhất ra trận, đánh tinh anh khi còn khỏe, dùng hết lượt cứu.
static func play(run: Dictionary, growth: float) -> Dictionary:
	for _guard in range(200):
		if not run["offer"].is_empty():
			if run["relics"].size() < LogPoseData.RELIC_MAX:
				LogPoseRun.take_relic(run, run["offer"][0])
			else:
				LogPoseRun.skip_relic(run)
			continue
		if run["status"] == "lost":
			if LogPoseRun.use_retry(run):
				continue
			var back := LogPoseRun.use_checkpoint(run)
			if back.is_empty():
				return run
			run = back
			continue
		if run["status"] == "won":
			return run
		_act(run, growth)
	return run


static func health(run: Dictionary) -> float:
	var total := 0.0
	for id in run["hp"]:
		total += float(run["hp"][id])
	return total / run["hp"].size()


static func _act(run: Dictionary, growth: float) -> void:
	var kinds := LogPoseRun.options(run)
	var weak := health(run) < 0.7
	if int(run["option"]) < 0:
		var pick := 0
		for i in range(kinds.size()):
			if kinds[i] == ("elite" if not weak else "rest") or (weak and kinds[i] == "shop"):
				pick = i
		if not LogPoseData.is_battle(kinds[pick]):
			LogPoseRun.enter(run, pick)
			return
		var ids := LogPoseRun.alive_ids(run)
		ids.sort_custom(func(a, b): return _worth(run, a) > _worth(run, b))
		LogPoseRun.set_team(run, LogPoseRun.formation(ids.slice(0, 6)))
		var fight := LogPoseRun.start_fight(run, pick)
		var r := BattleSimulator.simulate(fight["team_a"], fight["team_b"], int(fight["seed"]), {
			"weather": fight["weather"], "boss_rule": fight["boss_rule"], "enemy_scale": float(fight["enemy_scale"]) / growth,
			"relics": fight["relics"], "hero_hp": fight["hero_hp"],
		})
		var left := {}
		for u in r["units"]:
			if int(u["team"]) == 0:
				left[u["id"]] = float(u["hp"]) / float(u["max_hp"]) if u["alive"] else 0.0
		LogPoseRun.finish_fight(run, int(r["winner"]) == 0, left)
		return
	var fallen := LogPoseRun.fallen_ids(run)
	match String(kinds[int(run["option"])]):
		"rest":
			if fallen.size() > 3:
				LogPoseRun.rest(run, "revive", fallen[0])
			else:
				LogPoseRun.rest(run, "heal")
		"shop":
			if not fallen.is_empty():
				LogPoseRun.buy(run, "revive", fallen[0])
			LogPoseRun.buy(run, "heal")
			LogPoseRun.buy(run, "relic")
			if run["offer"].is_empty():
				LogPoseRun.leave_shop(run)
		"event":
			var choices: Array = LogPoseRun.event(run)["choices"]
			for i in range(choices.size()):
				if LogPoseRun.choose_event(run, i, fallen[0] if not fallen.is_empty() else "") != "":
					return


static func _worth(run: Dictionary, id: String) -> float:
	var base: Dictionary = GameData.BASE_STATS[id]
	return (0.35 + float(run["hp"][id])) * (float(base["hp"]) / 10.0 + maxf(float(base["atk"]), float(base["mag"])))
