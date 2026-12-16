extends Node
## Test độ bền file save (user://save.json).
## Test trỏ GameState.save_path sang file riêng nên không bao giờ đụng save thật của người chơi.
##
## Chạy headless:
##   Godot --headless --path . res://tests/save_robustness_test.tscn

const SAVE_PATH := "user://save_robustness_test.json"
const DAMAGED_COPY := "user://save_robustness_test.hong.json"

var _failures: Array[String] = []
var _cases_run := 0


func _ready() -> void:
	GameState.save_path = SAVE_PATH
	GameState.disk_save_enabled = true
	_remove_test_files()

	var good_save := _create_baseline_save()
	_test_empty_and_corrupt_json()
	_test_missing_each_key(good_save)
	_test_wrong_types(good_save)
	_test_every_key_wrong_type(good_save)
	_test_wrong_types_inside_tables(good_save)
	_test_damaged_file_is_kept()
	_test_interrupted_write(good_save)
	_test_negative_and_huge_numbers(good_save)
	_test_nonexistent_ids(good_save)
	_test_legacy_active_pet(good_save)
	_test_duplicate_pet_two_owners(good_save)
	_test_duplicate_team_members(good_save)
	_test_clock_moved_backward(good_save)
	_test_battle_reward_saved_with_progress(good_save)

	GameState.disk_save_enabled = false
	_remove_test_files()

	print("SAVE_ROBUSTNESS_TEST: cases=%d, failures=%d" % [_cases_run, _failures.size()])
	for line in _failures:
		print("  [FAIL] %s" % line)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _remove_test_files() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak", DAMAGED_COPY]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_raw(text: String) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	assert(f != null, "Không ghi được file save thử")
	f.store_string(text)
	f.close()


func _write_dict(d: Dictionary) -> void:
	_write_raw(JSON.stringify(d, "\t"))


func _read_dict() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return parsed if parsed is Dictionary else {}


func _create_baseline_save() -> Dictionary:
	GameState.new_game()
	GameState.player_level = 25
	GameState.coins = 5432
	GameState.beri = 23456
	GameState.energy = 60
	var chars: Array = GameData.CHARACTERS.keys()
	for i in range(mini(6, chars.size())):
		var cid := String(chars[i])
		GameState.owned[cid] = 3
		GameState.character_levels[cid] = 20
	GameState.auto_assign_best_team()
	var eq_ids := GameData.equipment_ids_for_slot("Vũ khí")
	if not eq_ids.is_empty():
		var w := String(eq_ids[0])
		GameState.equipment_inventory[w] = 2
		GameState.equip_item(String(GameState.team[0]), "Vũ khí", w)
	var pets: Array = GameData.PETS.keys()
	if not pets.is_empty():
		var p0 := String(pets[0])
		GameState.pet_levels[p0] = 4
		GameState.equip_pet(String(GameState.team[0]), p0)
	GameState.items["bread"] = 7
	GameState.items["wood"] = 35
	GameState.save_game()
	return _read_dict()


func _snapshot_state() -> Dictionary:
	return {
		"player_level": GameState.player_level,
		"coins": GameState.coins,
		"beri": GameState.beri,
		"energy": GameState.energy,
		"owned": GameState.owned.duplicate(true),
		"team": GameState.team.duplicate(true),
		"team_positions": GameState.team_positions.duplicate(true),
		"equipment": GameState.equipment.duplicate(true),
		"pets_equipped": GameState.pets_equipped.duplicate(true),
		"items": GameState.items.duplicate(true),
	}


func _assert_roundtrip(label: String) -> void:
	var before := _snapshot_state()
	GameState.save_game()
	var ok := GameState.load_game()
	if not ok:
		_failures.append("%s: load_game() trả false sau khi save_game()" % label)
		return
	var after := _snapshot_state()
	if JSON.stringify(before) != JSON.stringify(after):
		_failures.append("%s: lưu rồi đọc lại cho kết quả khác nhau" % label)


func _test_empty_and_corrupt_json() -> void:
	for entry in [
		["file_rong", ""],
		["json_hong_giua_chung", "{\"version\": 15, \"coins\": 5000, \"owned\": {\"zoro\":"],
		["json_array_root", "[1, 2, 3]"],
		["json_string_root", "\"hello\""],
	]:
		_cases_run += 1
		_write_raw(String(entry[1]))
		var ok := GameState.load_game()
		if ok:
			_failures.append("%s: file hỏng nhưng load_game() vẫn trả true" % entry[0])


func _test_missing_each_key(base: Dictionary) -> void:
	var keys := base.keys()
	for raw_k in keys:
		var k := String(raw_k)
		_cases_run += 1
		var copy := base.duplicate(true)
		copy.erase(k)
		_write_dict(copy)
		var ok := GameState.load_game()
		if not ok:
			_failures.append("missing_key(%s): load_game() trả false" % k)
			continue
		if k != "coins" and GameState.coins != int(base["coins"]):
			_failures.append("missing_key(%s): mất dữ liệu coins (mong đợi %d, nhận %d)" % [k, int(base["coins"]), GameState.coins])
		if k != "beri" and k != "version" and GameState.beri != int(base["beri"]):
			_failures.append("missing_key(%s): mất dữ liệu beri (mong đợi %d, nhận %d)" % [k, int(base["beri"]), GameState.beri])
		_assert_roundtrip("missing_key(%s)" % k)


func _test_wrong_types(base: Dictionary) -> void:
	var cases := [
		["coins", "not_a_number"],
		["beri", null],
		["player_level", "twenty"],
		["items", "not_a_dict"],
		["equipment_levels", [1, 2, 3]],
		["weapon_awakening_levels", 123],
		["breakthrough_levels", "bad"],
		["talent_levels", "bad"],
		["devil_fruit_inventory", 42],
		["devil_fruits_equipped", []],
		["campaign_stage_stars", "bad"],
		["owned", "bad"],
		["team", 999],
		["team_positions", {"a": 1}],
		["pets_equipped", ["kung_fu_dugong"]],
		["gem_inventory", "bad"],
	]
	for pair in cases:
		var key := String(pair[0])
		_cases_run += 1
		var copy := base.duplicate(true)
		copy[key] = pair[1]
		_write_dict(copy)
		var ok := GameState.load_game()
		if not ok:
			_failures.append("wrong_type(%s=%s): load_game() lỗi/trả false (gãy giữa chừng khi đọc kiểu sai)" % [key, str(pair[1])])
			continue
		if key != "coins" and GameState.coins != int(base["coins"]):
			_failures.append("wrong_type(%s): mất coins tốt còn lại (%d != %d)" % [key, GameState.coins, int(base["coins"])])
		_assert_roundtrip("wrong_type(%s)" % key)


## Mọi khóa trong save, lần lượt nhận từng kiểu sai: chỉ khóa đó được phép mất.
func _test_every_key_wrong_type(base: Dictionary) -> void:
	for raw_key in base:
		for bad in [null, "bad", -7, [1, null], {"x": null}, true]:
			if typeof(bad) == typeof(base[raw_key]) or (bad is int and base[raw_key] is float):
				continue
			_cases_run += 1
			var copy := base.duplicate(true)
			copy[raw_key] = bad
			_write_dict(copy)
			var label := "every_key(%s=%s)" % [raw_key, str(bad)]
			if not GameState.load_game():
				_failures.append("%s: load_game() trả false" % label)
				continue
			if raw_key != "coins" and GameState.coins != int(base["coins"]):
				_failures.append("%s: mất coins" % label)
			if raw_key not in ["owned", "team"] and GameState.team != base["team"]:
				_failures.append("%s: đội hình bị đổi" % label)
			_assert_roundtrip(label)


## Một mục hỏng trong bảng chỉ làm mất đúng mục đó.
func _test_wrong_types_inside_tables(base: Dictionary) -> void:
	var hero := String(base["team"][0])
	for key in GameState.SAVE_TABLE_TYPES:
		for bad in [null, "bad", [null], {"x": null}, {"x": {"y": [null]}}]:
			_cases_run += 1
			var copy := base.duplicate(true)
			var table: Dictionary = copy.get(key, {})
			table[hero] = bad
			table["muc_la"] = bad
			copy[key] = table
			_write_dict(copy)
			var label := "table(%s: %s)" % [key, str(bad)]
			if not GameState.load_game():
				_failures.append("%s: load_game() trả false" % label)
				continue
			if (key != "owned" and GameState.team != base["team"]) or GameState.coins != int(base["coins"]):
				_failures.append("%s: mất dữ liệu còn tốt" % label)
			GameState.calcTeamCP(GameState.team)
			_assert_roundtrip(label)
	_cases_run += 1
	var mixed := base.duplicate(true)
	mixed["team_positions"] = [null, 5, {}, "", "", ""]
	mixed["support_team"] = [null, [], 3]
	mixed["ship_crew"] = [null, {}]
	mixed["gem_inventory"] = {GameData.GEMS.keys()[0]: [null, "x", -4, 2]}
	mixed["equipment_gem_sockets"] = {hero: {"Vũ khí": {"unlocked": null, "gems": [null, 3, {"type": null}, {"type": GameData.GEMS.keys()[0], "level": null}]}}}
	mixed["log_run"] = {"seed": 4, "hp": {hero: null}, "path": [null], "offer": [null], "relics": "x", "team": [null], "fight": {"x": 1}}
	_write_dict(mixed)
	if not GameState.load_game():
		_failures.append("mixed_tables: load_game() trả false")
	elif GameState.team != base["team"] or int(GameState.gem_inventory[GameData.GEMS.keys()[0]][3]) != 2:
		_failures.append("mixed_tables: mất dữ liệu còn tốt")


## File hỏng không đọc được phải còn bản chép, vì game mới sẽ ghi đè file chính.
func _test_damaged_file_is_kept() -> void:
	_cases_run += 1
	_remove_test_files()
	var broken := "{\"version\": 9, \"coins\": 777, \"owned\": {\"zoro\":"
	_write_raw(broken)
	if GameState.load_game():
		_failures.append("damaged_copy: file hỏng nhưng load_game() trả true")
	GameState.new_game()
	if not FileAccess.file_exists(DAMAGED_COPY) or FileAccess.get_file_as_string(DAMAGED_COPY) != broken:
		_failures.append("damaged_copy: không giữ lại bản save hỏng")


## Máy tắt giữa lúc đổi tên file: file chính mất, chỉ còn bản .tmp và/hoặc .bak.
func _test_interrupted_write(base: Dictionary) -> void:
	for suffix in [".tmp", ".bak"]:
		_cases_run += 1
		_remove_test_files()
		var f := FileAccess.open(SAVE_PATH + suffix, FileAccess.WRITE)
		f.store_string(JSON.stringify(base))
		f.close()
		if not GameState.load_game() or GameState.coins != int(base["coins"]):
			_failures.append("interrupted_write(%s): không khôi phục được" % suffix)
		_assert_roundtrip("interrupted_write(%s)" % suffix)
	_cases_run += 1
	_remove_test_files()
	if GameState.load_game():
		_failures.append("no_file: không có save nhưng load_game() trả true")


func _test_negative_and_huge_numbers(base: Dictionary) -> void:
	_cases_run += 1
	var copy := base.duplicate(true)
	copy["coins"] = -9999
	copy["beri"] = -5000
	copy["player_level"] = -10
	copy["energy"] = -200
	copy["items"] = {"bread": -50, "wood": 10}
	copy["owned"]["zoro"] = -3
	_write_dict(copy)
	var ok := GameState.load_game()
	if not ok:
		_failures.append("negative_numbers: load_game() trả false")
	else:
		if GameState.coins < 0:
			_failures.append("negative_numbers: coins vẫn âm sau load (%d)" % GameState.coins)
		if GameState.beri < 0:
			_failures.append("negative_numbers: beri vẫn âm sau load (%d)" % GameState.beri)
		if GameState.player_level < 1:
			_failures.append("negative_numbers: player_level < 1 (%d)" % GameState.player_level)
		if GameState.energy < 0:
			_failures.append("negative_numbers: energy vẫn âm (%d)" % GameState.energy)
		if int(GameState.items.get("bread", 0)) < 0:
			_failures.append("negative_numbers: items.bread vẫn âm")
		if int(GameState.owned.get("zoro", 1)) < 1:
			_failures.append("negative_numbers: owned.zoro < 1 (%d)" % int(GameState.owned.get("zoro", 0)))
		_assert_roundtrip("negative_numbers")

	_cases_run += 1
	var huge := base.duplicate(true)
	huge["player_level"] = 999999
	huge["energy"] = 999999
	huge["owned"]["zoro"] = 999
	_write_dict(huge)
	if not GameState.load_game():
		_failures.append("huge_numbers: load_game() trả false")
	else:
		if GameState.player_level > GameData.MAX_PLAYER_LEVEL:
			_failures.append("huge_numbers: player_level vượt MAX (%d)" % GameState.player_level)
		if GameState.energy > GameState.energy_cap() * GameData.ENERGY_HARD_CAP_MULT:
			_failures.append("huge_numbers: energy vượt hard cap (%d)" % GameState.energy)
		if int(GameState.owned.get("zoro", 0)) > GameData.MAX_STARS:
			_failures.append("huge_numbers: owned.zoro vượt MAX_STARS (%d)" % int(GameState.owned.get("zoro", 0)))
		_assert_roundtrip("huge_numbers")


func _test_nonexistent_ids(base: Dictionary) -> void:
	_cases_run += 1
	var copy := base.duplicate(true)
	copy["owned"]["ghost_hero"] = 5
	copy["team"].append("ghost_hero")
	copy["equipment_inventory"]["ghost_sword"] = 3
	copy["equipment"]["ghost_hero"] = {"Vũ khí": "ghost_sword"}
	copy["pets_equipped"]["ghost_hero"] = "ghost_pet"
	var first_hero := String(base["team"][0])
	copy["pets_equipped"][first_hero] = "ghost_pet"
	copy["pet_levels"]["ghost_pet"] = 9
	_write_dict(copy)
	if not GameState.load_game():
		_failures.append("nonexistent_ids: load_game() trả false")
		return
	if GameState.owned.has("ghost_hero"):
		_failures.append("nonexistent_ids: ghost_hero vẫn còn trong owned")
	if GameState.team.has("ghost_hero"):
		_failures.append("nonexistent_ids: ghost_hero vẫn còn trong team")
	if GameState.equipment_inventory.has("ghost_sword"):
		_failures.append("nonexistent_ids: ghost_sword vẫn còn trong equipment_inventory")
	if GameState.pets_equipped.has("ghost_hero") or GameState.pet_of(first_hero) == "ghost_pet":
		_failures.append("nonexistent_ids: ghost_pet vẫn còn trong pets_equipped")
	if GameState.coins != int(base["coins"]):
		_failures.append("nonexistent_ids: mất dữ liệu coins còn tốt")
	_assert_roundtrip("nonexistent_ids")


func _test_legacy_active_pet(base: Dictionary) -> void:
	_cases_run += 1
	var copy := base.duplicate(true)
	copy.erase("pets_equipped")
	copy["active_pet"] = "kung_fu_dugong"
	_write_dict(copy)
	if not GameState.load_game():
		_failures.append("legacy_active_pet: load_game() trả false")
		return
	var owner := GameState.pet_owner("kung_fu_dugong")
	if owner == "":
		_failures.append("legacy_active_pet: không gán active_pet cho nhân vật mạnh nhất đội")
	_assert_roundtrip("legacy_active_pet")


func _test_duplicate_pet_two_owners(base: Dictionary) -> void:
	_cases_run += 1
	var copy := base.duplicate(true)
	var h0 := String(base["team"][0])
	var h1 := String(base["team"][1])
	copy["pets_equipped"] = {h0: "kung_fu_dugong", h1: "kung_fu_dugong"}
	_write_dict(copy)
	if not GameState.load_game():
		_failures.append("duplicate_pet: load_game() trả false")
		return
	var owners := 0
	for cid in GameState.pets_equipped:
		if String(GameState.pets_equipped[cid]) == "kung_fu_dugong":
			owners += 1
	if owners != 1:
		_failures.append("duplicate_pet: kung_fu_dugong đang gắn cho %d người (phải là 1)" % owners)
	_assert_roundtrip("duplicate_pet")


func _test_duplicate_team_members(base: Dictionary) -> void:
	_cases_run += 1
	var copy := base.duplicate(true)
	var h0 := String(base["team"][0])
	var h1 := String(base["team"][1])
	copy["team"] = [h0, h0, h1, h0]
	copy["team_positions"] = [h0, h0, "", h1, h0, ""]
	_write_dict(copy)
	if not GameState.load_game():
		_failures.append("duplicate_team: load_game() trả false")
		return
	var seen_team: Dictionary = {}
	for cid in GameState.team:
		var s := String(cid)
		if seen_team.has(s):
			_failures.append("duplicate_team: team vẫn chứa nhân vật trùng %s" % s)
			break
		seen_team[s] = true
	var seen_pos: Dictionary = {}
	for cid in GameState.team_positions:
		var s := String(cid)
		if s == "":
			continue
		if seen_pos.has(s):
			_failures.append("duplicate_team: team_positions vẫn chứa nhân vật trùng %s" % s)
			break
		seen_pos[s] = true
	_assert_roundtrip("duplicate_team")


func _test_clock_moved_backward(base: Dictionary) -> void:
	_cases_run += 1
	var copy := base.duplicate(true)
	var future_ts := int(Time.get_unix_time_from_system()) + 86400 * 30
	copy["energy"] = 20
	copy["energy_ts"] = future_ts
	copy["activity_date"] = "2099-12-31"
	copy["last_login_date"] = "2099-12-31"
	_write_dict(copy)
	if not GameState.load_game():
		_failures.append("clock_backward: load_game() trả false")
		return
	GameState.refresh_energy()
	if GameState.energy < 0 or GameState.energy > GameState.energy_cap() * GameData.ENERGY_HARD_CAP_MULT:
		_failures.append("clock_backward: energy ngoài biên hợp lệ (%d)" % GameState.energy)
	var now_ts := int(Time.get_unix_time_from_system())
	if GameState.energy_ts > now_ts + 60:
		_failures.append("clock_backward: energy_ts vẫn nằm ở tương lai (%d > %d), sẽ làm kẹt hồi năng lượng" % [GameState.energy_ts, now_ts])
	_assert_roundtrip("clock_backward")


## Game tắt đột ngột giữa lúc trao thưởng: file save không được ghi "đã thắng/đã nhận" khi quà chưa vào túi.
func _test_battle_reward_saved_with_progress(good_save: Dictionary) -> void:
	var boss_id := String(GameState.EVENT_DATA.EVENT_BOSSES[0]["id"])
	var cases := [
		{"label": "hải trình ải 10", "battle": {"mode": "campaign", "stage": 10, "team_a": ["zoro"]},
			"done": func(d: Dictionary) -> bool: return bool(Dictionary(d.get("campaign_first_clear_claimed", {})).get("10", false))},
		{"label": "boss sự kiện", "battle": {"mode": "event_boss", "event_boss_id": boss_id},
			"done": func(d: Dictionary) -> bool: return int(d.get("event_boss_wins_today", 0)) > 0},
	]
	for c in cases:
		_cases_run += 1
		_write_dict(good_save)
		GameState.load_game()
		GameState.campaign_stage = 10
		GameState.campaign_first_clear_claimed = {}
		GameState.event_boss_wins_today = 0
		GameState.pending_battle = c["battle"].duplicate(true)
		GameState.save_game()
		var granting := [false]
		var early := [false]
		# Tín hiệu đầu tiên phát ra khi quà vừa bắt đầu vào túi: đọc file đang nằm trên đĩa lúc đó.
		var watch := func(_v: Variant = null) -> void:
			if not granting[0]:
				granting[0] = true
				early[0] = c["done"].call(_read_dict())
		GameState.beri_changed.connect(watch)
		var beri_before := GameState.beri
		var reward := GameState.finish_battle("win", 1, 5)
		GameState.beri_changed.disconnect(watch)
		if not granting[0] or int(reward.get("beri", 0)) <= 0:
			_failures.append("Thưởng %s: test không bắt được lúc trao quà" % c["label"])
		if early[0]:
			_failures.append("Thưởng %s: đã lưu tiến độ trước khi trao quà, tắt game lúc này là mất quà" % c["label"])
		var saved := _read_dict()
		if int(saved.get("beri", -1)) != beri_before + int(reward.get("beri", 0)):
			_failures.append("Thưởng %s: quà chưa nằm trong file save" % c["label"])
		if not c["done"].call(saved):
			_failures.append("Thưởng %s: tiến độ chưa nằm trong file save" % c["label"])
