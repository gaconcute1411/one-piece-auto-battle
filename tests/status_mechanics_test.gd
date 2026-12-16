extends Node
## Cơ chế trạng thái phải đúng như mô tả: tầng Chill của Aokiji, đòn kết liễu của Akainu.
## Run with: godot --headless --path . res://tests/status_mechanics_test.tscn

const BattleScript = preload("res://battle.gd")

var failures := 0


func _ready() -> void:
	_test_chill_stacks()
	await _test_akainu_execute()
	await _test_oden_mirror_lifesteal()
	print("STATUS_MECHANICS_TEST: failures=%d" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _make_battle(team_a: Array, team_b: Array) -> Node:
	var b = BattleScript.new()
	b.simulating = true
	b.instant = true
	b.battle_context = {"seed": 1}
	b.team_a_ids = team_a
	b.team_b_ids = team_b
	b.build_ui()
	b.setup_battle()
	b.current_uid = -1
	return b


func _test_chill_stacks() -> void:
	var b = _make_battle(["aokiji"], ["zoro"])
	var a: Dictionary = b.units[0]
	var t: Dictionary = b.units[1]
	var spd: float = b.get_stat(t, "spd")
	var atk: float = b.get_stat(t, "atk")
	var chill := {"t": "chill", "turns": 2, "chance": 1.0, "guaranteed": true}
	var expected := [1, 2, 2]
	for i in range(3):
		b.apply_status(a, t, chill.duplicate())
		_check(int(t["chill_stacks"]) == expected[i], "Chill lần %d phải có %d tầng" % [i + 1, expected[i]])
		_check(is_equal_approx(b.get_stat(t, "spd") / spd, 1.0 - 0.05 * expected[i]), "Chill lần %d: SPD sai" % (i + 1))
		_check(is_equal_approx((atk - b.get_stat(t, "atk")) / float(t["atk"]), 0.03 * expected[i]), "Chill lần %d: ATK sai" % (i + 1))
		b.end_turn(t)
	b.free()


## Oden đánh Oden phe địch: HP gây mất chỉ được tính một lần (hai bên dùng chung một kit).
func _test_oden_mirror_lifesteal() -> void:
	for enemy in ["zoro", "oden"]:
		for key in ["basic", "ult"]:
			var b = _make_battle(["oden"], [enemy])
			var a: Dictionary = b.units[0]
			var t: Dictionary = b.units[1]
			a["accuracy"] = 1.0
			t["evasion"] = 0.0
			t["max_hp"] = 100000000
			t["hp"] = 50000000
			var before := int(t["hp"])
			b.action_id += 1
			await b.perform(a, key)
			var lost := before - int(t["hp"])
			_check(lost > 0, "Oden %s phải gây sát thương lên %s" % [key, enemy])
			_check(int(a["oden_action_hp_loss"]) == lost, "Oden %s lên %s: ghi nhận %d HP, thực mất %d" % [key, enemy, int(a["oden_action_hp_loss"]), lost])
			b.free()


## Đòn bị né thì không được kết liễu; đòn trúng thì có.
func _test_akainu_execute() -> void:
	var b = _make_battle(["akainu"], ["zoro"])
	var a: Dictionary = b.units[0]
	var t: Dictionary = b.units[1]
	a["accuracy"] = 0.0
	t["max_hp"] = 100000000
	var execution := int(round(b.get_stat(a, "mag") * 3.0))
	var dodged := 0
	var landed := 0
	for evasion in [0.5, 0.0]:
		t["evasion"] = evasion
		for i in range(20):
			t["fx"].clear()
			t["hp"] = 5000000
			var before := int(t["hp"])
			b.action_id += 1
			await b.perform(a, "basic")
			var lost := before - int(t["hp"])
			if lost == 0:
				dodged += 1
			elif lost == execution:
				_check(false, "Akainu kết liễu dù đòn đánh bị né")
				break
			else:
				landed += 1
				_check(lost > execution, "Đòn trúng dưới 12%% HP phải kèm sát thương kết liễu (mất %d)" % lost)
	print("Akainu: né %d, trúng %d, kết liễu %d" % [dodged, landed, execution])
	_check(dodged > 0 and landed >= 20, "Phép thử phải có cả đòn né lẫn đòn trúng")
	b.free()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("  [FAIL] ", message)
