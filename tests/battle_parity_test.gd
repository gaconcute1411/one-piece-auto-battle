extends Node
## Trận thật (đủ hoạt ảnh, hiệu ứng, thời gian chờ) và BattleSimulator phải cho cùng
## một diễn biến khi cùng đội hình và seed. Đây là lưới an toàn khi sửa battle.gd.
##
## Run with (fixed fps để trận thật không phải chờ theo thời gian thực):
##   godot --headless --fixed-fps 60 --path . res://tests/battle_parity_test.tscn

const BATTLE_SCENE := preload("res://battle.tscn")
const CASES := [
	# Nhân vật mới (luật mới) trộn với nhân vật cũ; Kid đổi ô hai địch giữa trận.
	{"a": ["kid", "luffy_gear5", "yamato", "nami", "sanji", "beckman"], "b": ["kaido", "shiki", "marco", "zoro", "perona", "bullet"], "seed": 1612},
	{"a": ["roger", "xebec", "uta", "robin", "katakuri", "gaban"], "b": ["garp", "jozu", "shirahoshi", "kid", "akainu", "oden"], "seed": 1613},
	{"a": ["zoro", "chopper", "ace"], "b": ["kaido", "law", "enel"], "seed": 1234},
	{"a": ["marco", "shanks", "reiju"], "b": ["akainu", "doflamingo", "jinbei"], "seed": 77},
	{"a": ["sabo", "aokiji", "kuma"], "b": ["whitebeard", "magellan", "shirahoshi"], "seed": 5},
	{"a": ["garp", "rayleigh", "teach"], "b": ["kizaru", "sengoku", "jozu"], "seed": 2026},
]
## Bấm "Bỏ qua" sau số khung hình này (chỉ với các trận có "skip_after").
const SKIP_CASES := [
	{"a": ["zoro", "chopper", "ace"], "b": ["kaido", "law", "enel"], "seed": 1234, "skip_after": 400},
	{"a": ["marco", "shanks", "reiju"], "b": ["akainu", "doflamingo", "jinbei"], "seed": 77, "skip_after": 150},
]
const SKIP_NOTICE := "Đang mô phỏng nhanh trận đấu…"
const MAX_FRAMES_PER_BATTLE := 60 * 60 * 20

var failures := 0


func _ready() -> void:
	var saved_pending: Dictionary = GameState.pending_battle
	for case in CASES + SKIP_CASES:
		await _check_case(case)
	GameState.pending_battle = saved_pending
	Engine.time_scale = 1.0
	if failures == 0:
		print("Battle parity tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d battle parity test(s) failed." % failures)
		get_tree().quit(1)


func _check_case(case: Dictionary) -> void:
	var expected := BattleSimulator.simulate(case["a"], case["b"], int(case["seed"]))
	# Không có "team_a" trong pending_battle nên trận thật không trao thưởng.
	GameState.pending_battle = {"seed": int(case["seed"])}
	Engine.time_scale = 3.0
	var battle: Node2D = BATTLE_SCENE.instantiate()
	battle.team_a_ids = case["a"].duplicate()
	battle.team_b_ids = case["b"].duplicate()
	add_child(battle)
	var frames := 0
	var skip_after: int = int(case.get("skip_after", -1))
	var frames_after_skip := 0
	while int(battle.winner_team) == -1 and frames < MAX_FRAMES_PER_BATTLE:
		await get_tree().process_frame
		frames += 1
		if frames == skip_after:
			battle._skip_battle()
		if skip_after > 0 and frames > skip_after:
			frames_after_skip += 1
	if skip_after > 0 and frames_after_skip > 60 * 3:
		_fail("Skipping took %d frames; it should finish almost immediately" % frames_after_skip)
	var actual: Dictionary = battle.simulation_result()
	# Dòng thông báo khi bấm "Bỏ qua" chỉ có ở trận thật.
	var actual_log := PackedStringArray()
	for line in actual["log"]:
		if line != SKIP_NOTICE:
			actual_log.append(line)
	actual["log"] = actual_log
	battle.queue_free()
	await get_tree().process_frame
	var label := "%s vs %s seed %d%s" % [case["a"], case["b"], case["seed"], " (bỏ qua ở khung %d)" % skip_after if skip_after > 0 else ""]
	if not bool(actual["finished"]):
		_fail("%s: animated battle did not finish" % label)
		return
	if actual["log"] != expected["log"]:
		_fail("%s: animated battle log differs from the simulation" % label)
		for i in mini(actual["log"].size(), expected["log"].size()):
			if actual["log"][i] != expected["log"][i]:
				push_error("  first difference at line %d: '%s' vs '%s'" % [i, actual["log"][i], expected["log"][i]])
				break
	if actual["units"] != expected["units"]:
		_fail("%s: animated battle final state differs from the simulation" % label)
	print("%s: winner %d after %d rounds (%d frames)" % [label, actual["winner"], actual["rounds"], frames])


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
