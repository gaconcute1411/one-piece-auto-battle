extends Node
## Tàu: chỉ số theo sao, mốc cấp, chỗ thuyền viên, dòng đặc biệt; và mọi vật phẩm đều có icon, mô tả.
## Run with: godot --headless --path . res://tests/ship_test.tscn
## Chỉ gọi hàm không ghi save; mọi biến GameState bị đổi đều được trả lại.

const BattleScript = preload("res://battle.gd")

var failures := 0


func _ready() -> void:
	_test_data()
	_test_bonus()
	_test_enemy_heal_cut()
	_test_item_art()
	if failures == 0:
		print("Ship tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d ship test(s) failed." % failures)
		get_tree().quit(1)


func _test_data() -> void:
	_check(ShipData.TIERS.size() == 5 and ShipData.SLOTS == 15, "Five stars and fifteen slots")
	_check(ShipData.unlocked_stats(1) == ["atk"] and ShipData.unlocked_stats(4) == ["atk", "mag", "def", "hp"], "Each star opens one stat")
	_check(int(ShipData.level_bonus(30, 1)["atk"]) > 0 and int(ShipData.level_bonus(30, 1)["hp"]) == 0, "Locked stats stay at zero")
	for level in [11, 21, 501]:
		var jump := int(ShipData.level_bonus(level, 5)["atk"]) - int(ShipData.level_bonus(level - 1, 5)["atk"])
		var normal := int(ShipData.level_bonus(level - 1, 5)["atk"]) - int(ShipData.level_bonus(level - 2, 5)["atk"])
		_check(jump == normal * ShipData.MILESTONE_MULT, "Level %d must be a big step" % level)
	_check(ShipData.slot_level(2) == 1 and ShipData.slot_level(3) == 11 and ShipData.slot_level(14) == 121, "Slot unlock levels")
	_check(ShipData.special_totals(500, 4).is_empty() and ShipData.special_totals(129, 5).is_empty(), "Special lines need five stars and ten levels")
	_check(is_equal_approx(float(ShipData.special_totals(130, 5)["enemy_heal"]), 0.05), "First line cuts enemy healing")
	_check(is_equal_approx(float(ShipData.special_totals(190, 5)["enemy_heal"]), 0.06), "A repeated line adds less")


func _test_bonus() -> void:
	var kept := [GameState.team, GameState.owned, GameState.ship_level, GameState.ship_stars, GameState.ship_slots, GameState.ship_crew, GameState.support_team]
	GameState.team = ["zoro"]
	GameState.owned = {"zoro": 1, "shanks": 1, "enel": 1}
	GameState.support_team = ["", "", "", "", "", ""]
	GameState.ship_level = 1
	GameState.ship_stars = 1
	GameState.ship_slots = 3
	GameState.ship_crew = ["shanks", "zoro", "shanks", "enel"]
	GameState._clean_ship_crew()
	_check(GameState.ship_crew.slice(0, 4) == ["shanks", "", "", ""], "No main team member, no duplicate, no locked slot")
	var expected := roundi(GameState.character_primary_stat("shanks", "atk") * ShipData.crew_rate(1))
	_check(int(GameState.ship_team_bonus()["atk"]) == expected and expected > 0, "Crew share of ATK")
	_check(int(GameState.team_stat_bonus()["hp"]) == 0, "HP waits for the fourth star")
	var evasion := float(GameState.character_secondary_flat_bonus("zoro")["evasion"])
	GameState.ship_stars = 5
	GameState.ship_level = 140
	_check(is_equal_approx(float(GameState.character_secondary_flat_bonus("zoro")["evasion"]), evasion + 0.05), "Evasion line reaches the main team")
	GameState.team = kept[0]
	GameState.owned = kept[1]
	GameState.ship_level = kept[2]
	GameState.ship_stars = kept[3]
	GameState.ship_slots = kept[4]
	GameState.ship_crew = kept[5]
	GameState.support_team = kept[6]


func _test_enemy_heal_cut() -> void:
	var b = BattleScript.new()
	b.battle_context = {"enemy_heal_cut": 0.05}
	_check(is_equal_approx(BattleRules.heal_factor(b, 1), 0.95) and is_equal_approx(BattleRules.heal_factor(b, 0), 1.0), "Only enemy healing is cut")
	b.free()


func _test_item_art() -> void:
	for group in [GameData.ITEMS, GameData.DEVIL_FRUITS, GameData.TREASURES]:
		for id in group:
			var entry: Dictionary = group[id]
			_check(ResourceLoader.exists(String(entry.get("icon", ""))), "%s has no icon file" % id)
	for id in GameData.ITEMS:
		_check(String(GameData.ITEMS[id].get("description", "")) != "", "%s has no description" % id)
	for tier in ShipData.TIERS:
		_check(ResourceLoader.exists(tier["icon"]), "%s has no art" % tier["name"])


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
