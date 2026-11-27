extends Node
## Trạng thái người chơi + lưu/tải (autoload: GameState).

signal coins_changed(value: int)
signal beri_changed(value: int)
signal energy_changed(value: int)
signal items_changed
signal player_leveled_up(level: int)
signal roster_changed
signal team_changed
signal power_changed(character_id: String, personal_before: int, personal_after: int, team_before: int, team_after: int)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 9

var player_name: String = "Thuyền trưởng"
var coins: int = 0
var beri: int = 0
var energy: int = GameData.ENERGY_BASE_CAP
var energy_ts: int = 0
var player_level: int = 1
var player_exp: int = 0
var items: Dictionary = {}
var equipment_levels: Dictionary = {} # equipment_id -> enhancement level (shared by all copies)
var weapon_awakening_levels: Dictionary = {}
var breakthrough_levels: Dictionary = {}
var talent_levels: Dictionary = {}
var devil_fruit_inventory: Dictionary = {}
var devil_fruits_equipped: Dictionary = {}
var daily_progress: Dictionary = {}
var activity_points: int = 0
var activity_point_claimed: Dictionary = {}
var activity_date: String = ""
var activity_attempts: Dictionary = {}
var energy_purchases_today: int = 0
var energy_purchase_date: String = ""
var jar_pity_chest: int = 0
var jar_free_shakes_today: int = 0
var jar_paid_shakes_today: int = 0
var jar_date: String = ""
var campaign_first_clear_claimed: Dictionary = {}
var campaign_stage_stars: Dictionary = {} # stage number -> best star rating (0..3)
var owned: Dictionary = {}          # id -> số sao (1..MAX_STARS)
var character_levels: Dictionary = {} # id -> cấp nhân vật (1..MAX_CHARACTER_LEVEL)
var character_copies: Dictionary = {} # id -> bản sao dùng nâng sao
var character_shards: Dictionary = {} # id -> mảnh riêng của nhân vật
var team: Array = []                # đội hình chiến đấu, tối đa 6 nhân vật
var team_positions: Array = ["", "", "", "", "", ""] # sáu ô bố trận; ô trống được giữ nguyên
var pity_ur: int = 0                # số lượt triệu hồi liên tiếp chưa ra UR
var total_pulls: int = 0
var login_total: int = 0            # tổng số ngày đã nhận quà điểm danh
var last_login_date: String = ""    # "YYYY-MM-DD" ngày nhận gần nhất
var campaign_stage: int = 1
var total_wins: int = 0
var daily_wins: int = 0
var daily_date: String = ""
var quest_claimed: Dictionary = {}
var equipment: Dictionary = {}        # character_id -> slot -> equipment_id
var equipment_inventory: Dictionary = {} # equipment_id -> owned count (equipped items remain in this count)
var treasures: Dictionary = {}        # character_id -> treasure slot -> treasure_id
var gem_inventory: Dictionary = {}    # gem type -> counts for levels 1..10
var gems_equipped: Dictionary = {}    # character_id -> gem type -> level
var equipment_gem_sockets: Dictionary = {} # character_id -> slot -> {unlocked: int, gems: [{type, level}]}
var support_team: Array = []          # six non-combat supporters; each slot grants a stat bonus
var pet_levels: Dictionary = {}
var active_pet: String = "kung_fu_dugong"
var selected_character: String = ""
var login_event_streak: int = 0
var login_event_last_date: String = ""
var login_makeup_pending: bool = false
var login_makeup_week_id: String = ""
var login_streak_rewards_claimed: Dictionary = {}
var sp_choice_claimed: bool = false
var spend_event_total: int = 0
var spend_event_claimed: Dictionary = {}
var spend_event_cycle_id: String = ""
var _cp_missing_role_warnings: Dictionary = {}
var _cp_snapshot: Dictionary = {}
var _cp_tracking_ready: bool = false

# --- Dữ liệu tạm, KHÔNG lưu ---
var pending_battle: Dictionary = {}     # {"team_a": [...], "team_b": [...]}
var pending_activity_tab: String = ""   # Trang cần mở khi chuyển đến màn Hoạt động
var pending_event_tab: String = ""
var login_popup_shown: bool = false     # tự mở màn điểm danh tối đa 1 lần / phiên


func _ready() -> void:
	if not load_game():
		new_game()
	_cp_snapshot = _build_cp_snapshot()
	_cp_tracking_ready = true
	_refresh_daily_quests()
	refresh_spend_event_cycle()


# ======================================================================
#  LƯU / TẢI
# ======================================================================
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func new_game() -> void:
	player_name = "Thuyền trưởng"
	coins = GameData.STARTING_COINS
	beri = GameData.STARTING_BERI
	energy = GameData.ENERGY_BASE_CAP
	energy_ts = int(Time.get_unix_time_from_system())
	player_level = 1
	player_exp = 0
	items = {"devil_fruit_chest": 1}
	equipment_levels = {}
	weapon_awakening_levels = {}
	breakthrough_levels = {}
	talent_levels = {}
	devil_fruit_inventory = {}
	devil_fruits_equipped = {}
	daily_progress = {}
	activity_points = 0
	activity_point_claimed = {}
	activity_date = today()
	activity_attempts = {}
	energy_purchases_today = 0
	energy_purchase_date = today()
	jar_pity_chest = 0
	jar_free_shakes_today = 0
	jar_paid_shakes_today = 0
	jar_date = today()
	campaign_first_clear_claimed = {}
	campaign_stage_stars = {}
	owned = {}
	character_levels = {}
	character_copies = {}
	character_shards = {}
	for id in GameData.STARTER_TEAM:
		owned[id] = 1
		character_levels[id] = 1
	team = GameData.STARTER_TEAM.duplicate()
	team_positions = ["", "", "", "", "", ""]
	for i in range(mini(team.size(), GameData.TEAM_SIZE_MAX)):
		team_positions[i] = String(team[i])
	pity_ur = 0
	total_pulls = 0
	login_total = 0
	last_login_date = ""
	campaign_stage = 1
	total_wins = 0
	daily_wins = 0
	daily_date = today()
	quest_claimed = {}
	equipment = {}
	equipment_inventory = {}
	treasures = {}
	gem_inventory = {}
	for gem_type in GameData.GEMS:
		gem_inventory[gem_type] = [3, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	gems_equipped = {}
	equipment_gem_sockets = {}
	support_team = ["", "", "", "", "", ""]
	pet_levels = {}
	for pet_id in GameData.PETS:
		pet_levels[pet_id] = 1
	active_pet = "kung_fu_dugong"
	selected_character = GameData.STARTER_TEAM[0]
	login_event_streak = 0
	login_event_last_date = ""
	login_makeup_pending = false
	login_makeup_week_id = ""
	login_streak_rewards_claimed.clear()
	sp_choice_claimed = false
	spend_event_total = 0
	spend_event_claimed = {}
	spend_event_cycle_id = _current_spend_event_cycle_id()
	pending_battle = {}
	login_popup_shown = false
	save_game()
	coins_changed.emit(coins)
	roster_changed.emit()
	team_changed.emit()


func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"player_name": player_name,
		"coins": coins,
		"beri": beri,
		"energy": energy,
		"energy_ts": energy_ts,
		"player_level": player_level,
		"player_exp": player_exp,
		"items": items,
		"equipment_levels": equipment_levels,
		"weapon_awakening_levels": weapon_awakening_levels,
		"breakthrough_levels": breakthrough_levels,
		"talent_levels": talent_levels,
		"devil_fruit_inventory": devil_fruit_inventory,
		"devil_fruits_equipped": devil_fruits_equipped,
		"daily_progress": daily_progress,
		"activity_points": activity_points,
		"activity_point_claimed": activity_point_claimed,
		"activity_date": activity_date,
		"activity_attempts": activity_attempts,
		"energy_purchases_today": energy_purchases_today,
		"energy_purchase_date": energy_purchase_date,
		"jar_pity_chest": jar_pity_chest,
		"jar_free_shakes_today": jar_free_shakes_today,
		"jar_paid_shakes_today": jar_paid_shakes_today,
		"jar_date": jar_date,
		"campaign_first_clear_claimed": campaign_first_clear_claimed,
		"campaign_stage_stars": campaign_stage_stars,
		"owned": owned,
		"character_levels": character_levels,
		"character_copies": character_copies,
		"character_shards": character_shards,
		"team": team,
		"team_positions": team_positions,
		"pity_ur": pity_ur,
		"total_pulls": total_pulls,
		"login_total": login_total,
		"last_login_date": last_login_date,
		"campaign_stage": campaign_stage,
		"total_wins": total_wins,
		"daily_wins": daily_wins,
		"daily_date": daily_date,
		"quest_claimed": quest_claimed,
		"equipment": equipment,
		"equipment_inventory": equipment_inventory,
		"treasures": treasures,
		"gem_inventory": gem_inventory,
		"gems_equipped": gems_equipped,
		"equipment_gem_sockets": equipment_gem_sockets,
		"support_team": support_team,
		"pet_levels": pet_levels,
		"active_pet": active_pet,
		"login_event_streak": login_event_streak,
		"login_event_last_date": login_event_last_date,
		"login_makeup_pending": login_makeup_pending,
		"login_makeup_week_id": login_makeup_week_id,
		"login_streak_rewards_claimed": login_streak_rewards_claimed,
		"sp_choice_claimed": sp_choice_claimed,
		"spend_event_total": spend_event_total,
		"spend_event_claimed": spend_event_claimed,
		"spend_event_cycle_id": spend_event_cycle_id,
	}
	var full_path := ProjectSettings.globalize_path(SAVE_PATH)
	var temp_path := full_path + ".tmp"
	var backup_path := full_path + ".bak"
	var f := FileAccess.open(temp_path, FileAccess.WRITE)
	if f == null:
		push_error("Không ghi được save tạm: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_path)
	if FileAccess.file_exists(full_path):
		var backup_error := DirAccess.rename_absolute(full_path, backup_path)
		if backup_error != OK:
			push_error("Không thể giữ bản save trước khi thay thế: %s" % error_string(backup_error))
			return
	var replace_error := DirAccess.rename_absolute(temp_path, full_path)
	if replace_error != OK:
		if FileAccess.file_exists(backup_path):
			DirAccess.rename_absolute(backup_path, full_path)
		push_error("Không thể hoàn tất save an toàn: %s" % error_string(replace_error))
		return
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_path)
	_track_cp_changes()


func _build_cp_snapshot() -> Dictionary:
	var characters: Dictionary = {}
	for character_id in GameData.CHARACTERS:
		characters[String(character_id)] = calcCharacterCP(String(character_id))
	return {"characters": characters, "team": calcTeamCP(team)}


func _track_cp_changes() -> void:
	var current := _build_cp_snapshot()
	if not _cp_tracking_ready:
		_cp_snapshot = current
		return
	var previous: Dictionary = _cp_snapshot
	_cp_snapshot = current
	var previous_characters: Dictionary = previous.get("characters", {})
	var current_characters: Dictionary = current.get("characters", {})
	var changed_ids: Array[String] = []
	for character_id in current_characters:
		if int(previous_characters.get(character_id, current_characters[character_id])) != int(current_characters[character_id]):
			changed_ids.append(String(character_id))
	var previous_team := int(previous.get("team", current.get("team", 0)))
	var current_team := int(current.get("team", 0))
	if changed_ids.is_empty() and previous_team == current_team:
		return
	var changed_character := ""
	if changed_ids.has(selected_character):
		changed_character = selected_character
	elif not changed_ids.is_empty():
		changed_character = changed_ids[0]
	var personal_before := int(previous_characters.get(changed_character, 0)) if changed_character != "" else 0
	var personal_after := int(current_characters.get(changed_character, 0)) if changed_character != "" else 0
	power_changed.emit(changed_character, personal_before, personal_after, previous_team, current_team)


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("File save hỏng, tạo save mới.")
		return false
	var d: Dictionary = parsed
	var saved_version := int(d.get("version", 0))
	player_name = String(d.get("player_name", "Thuyền trưởng"))
	coins = int(d.get("coins", 0))
	beri = int(d.get("beri", GameData.STARTING_BERI if saved_version < SAVE_VERSION else 0))
	player_level = clampi(int(d.get("player_level", 10 if saved_version < SAVE_VERSION else 1)), 1, GameData.MAX_PLAYER_LEVEL)
	if saved_version < SAVE_VERSION:
		player_level = maxi(player_level, 10)
	player_exp = maxi(0, int(d.get("player_exp", 0)))
	energy = clampi(int(d.get("energy", energy_cap())), 0, energy_cap() * GameData.ENERGY_HARD_CAP_MULT)
	energy_ts = int(d.get("energy_ts", int(Time.get_unix_time_from_system())))
	items = {}
	var raw_items: Dictionary = d.get("items", {})
	for item_id in raw_items:
		if GameData.ITEMS.has(item_id):
			items[item_id] = maxi(0, int(raw_items[item_id]))
	if saved_version < SAVE_VERSION:
		items["devil_fruit_chest"] = int(items.get("devil_fruit_chest", 0)) + 1
	equipment_levels = d.get("equipment_levels", {})
	for equipment_id in equipment_levels.duplicate().keys():
		if not GameData.EQUIPMENT.has(equipment_id):
			equipment_levels.erase(equipment_id)
		else:
			equipment_levels[equipment_id] = clampi(int(equipment_levels[equipment_id]), 0, GameData.EQUIPMENT_MAX_ENHANCEMENT)
	weapon_awakening_levels = d.get("weapon_awakening_levels", {})
	for equipment_id in weapon_awakening_levels.duplicate().keys():
		if not GameData.EQUIPMENT.has(equipment_id) or String(GameData.EQUIPMENT[equipment_id].get("slot", "")) != "Vũ khí":
			weapon_awakening_levels.erase(equipment_id)
		else:
			weapon_awakening_levels[equipment_id] = clampi(int(weapon_awakening_levels[equipment_id]), 0, GameData.WEAPON_AWAKENING_MAX_LEVEL)
	breakthrough_levels = d.get("breakthrough_levels", {})
	for character_id in breakthrough_levels.duplicate().keys():
		if not GameData.CHARACTERS.has(character_id):
			breakthrough_levels.erase(character_id)
		else:
			breakthrough_levels[character_id] = clampi(int(breakthrough_levels[character_id]), 0, GameData.BREAKTHROUGH_STAGES.size() - 1)
	talent_levels = d.get("talent_levels", {})
	for character_id in talent_levels.duplicate().keys():
		if not GameData.CHARACTERS.has(character_id):
			talent_levels.erase(character_id)
		else:
			var saved_talents: Dictionary = talent_levels[character_id]
			talent_levels[character_id] = {"basic": clampi(int(saved_talents.get("basic", 0)), 0, GameData.TALENT_MAX_LEVEL), "special": clampi(int(saved_talents.get("special", 0)), 0, GameData.TALENT_MAX_LEVEL)}
	devil_fruit_inventory = {}
	var saved_fruits: Dictionary = d.get("devil_fruit_inventory", {})
	for fruit_id in saved_fruits:
		if GameData.DEVIL_FRUITS.has(fruit_id):
			devil_fruit_inventory[fruit_id] = maxi(0, int(saved_fruits[fruit_id]))
	devil_fruits_equipped = {}
	var saved_equipped_fruits: Dictionary = d.get("devil_fruits_equipped", {})
	for character_id in saved_equipped_fruits:
		var fruit_id := String(saved_equipped_fruits[character_id])
		if GameData.CHARACTERS.has(character_id) and (fruit_id == "" or GameData.DEVIL_FRUITS.has(fruit_id)):
			devil_fruits_equipped[character_id] = fruit_id
	daily_progress = d.get("daily_progress", {})
	activity_points = maxi(0, int(d.get("activity_points", 0)))
	activity_point_claimed = d.get("activity_point_claimed", {})
	activity_date = String(d.get("activity_date", today()))
	activity_attempts = d.get("activity_attempts", {})
	energy_purchases_today = maxi(0, int(d.get("energy_purchases_today", 0)))
	energy_purchase_date = String(d.get("energy_purchase_date", today()))
	jar_pity_chest = maxi(0, int(d.get("jar_pity_chest", 0)))
	jar_free_shakes_today = maxi(0, int(d.get("jar_free_shakes_today", 0)))
	jar_paid_shakes_today = maxi(0, int(d.get("jar_paid_shakes_today", 0)))
	jar_date = String(d.get("jar_date", today()))
	campaign_first_clear_claimed = d.get("campaign_first_clear_claimed", {})
	campaign_stage_stars = {}
	var saved_campaign_stars: Dictionary = d.get("campaign_stage_stars", {})
	for stage_key in saved_campaign_stars:
		var parsed_stage := int(stage_key)
		if parsed_stage >= 1:
			campaign_stage_stars[str(parsed_stage)] = clampi(int(saved_campaign_stars[stage_key]), 0, 3)
	pity_ur = int(d.get("pity_ur", 0))
	total_pulls = int(d.get("total_pulls", 0))
	login_total = int(d.get("login_total", 0))
	login_event_streak = int(d.get("login_event_streak", 0))
	login_event_last_date = String(d.get("login_event_last_date", ""))
	login_makeup_pending = bool(d.get("login_makeup_pending", false))
	login_makeup_week_id = String(d.get("login_makeup_week_id", ""))
	login_streak_rewards_claimed = d.get("login_streak_rewards_claimed", {})
	sp_choice_claimed = bool(d.get("sp_choice_claimed", false))
	spend_event_total = int(d.get("spend_event_total", 0))
	spend_event_claimed = d.get("spend_event_claimed", {})
	spend_event_cycle_id = String(d.get("spend_event_cycle_id", _current_spend_event_cycle_id()))
	last_login_date = String(d.get("last_login_date", ""))
	campaign_stage = maxi(1, int(d.get("campaign_stage", 1)))
	total_wins = maxi(0, int(d.get("total_wins", 0)))
	daily_wins = maxi(0, int(d.get("daily_wins", 0)))
	daily_date = String(d.get("daily_date", today()))
	quest_claimed = d.get("quest_claimed", {})
	equipment = d.get("equipment", {})
	# Save cũ dùng ô "Bùa"; chuyển nguyên vật phẩm sang Nhẫn/Dây chuyền theo định nghĩa item.
	for character_id in equipment:
		var saved_slots: Dictionary = equipment[character_id]
		if saved_slots.has("Bùa"):
			var old_charm_id := String(saved_slots["Bùa"])
			if GameData.EQUIPMENT.has(old_charm_id):
				var migrated_slot := String(GameData.EQUIPMENT[old_charm_id].get("slot", "Nhẫn"))
				if not saved_slots.has(migrated_slot):
					saved_slots[migrated_slot] = old_charm_id
			saved_slots.erase("Bùa")
	equipment_inventory = {}
	var raw_equipment_inventory: Dictionary = d.get("equipment_inventory", {})
	for item_id in raw_equipment_inventory:
		if GameData.EQUIPMENT.has(item_id):
			equipment_inventory[item_id] = maxi(0, int(raw_equipment_inventory[item_id]))
	# Keep items already equipped in saves from before the shop was added.
	for character_id in equipment:
		for item_id in equipment[character_id].values():
			if GameData.EQUIPMENT.has(item_id):
				equipment_inventory[item_id] = maxi(equipment_item_use_count(String(item_id)), int(equipment_inventory.get(item_id, 0)))
	treasures = d.get("treasures", {})
	gems_equipped = {}
	var raw_equipped_gems: Dictionary = d.get("gems_equipped", {})
	for character_id in raw_equipped_gems:
		var migrated_gems: Dictionary = {}
		for gem_type in raw_equipped_gems[character_id]:
			var migrated_type: String = String(gem_type)
			if not GameData.GEMS.has(migrated_type) and GameData.GEMS.has(migrated_type + "_crystal"):
				migrated_type += "_crystal"
			if GameData.GEMS.has(migrated_type):
				migrated_gems[migrated_type] = int(raw_equipped_gems[character_id][gem_type])
		gems_equipped[character_id] = migrated_gems
	gem_inventory = {}
	var raw_gems: Dictionary = d.get("gem_inventory", {})
	for gem_type in GameData.GEMS:
		var legacy_type: String = String(gem_type).trim_suffix("_crystal")
		var raw_counts: Variant = raw_gems.get(gem_type, null)
		if raw_counts == null and String(gem_type).ends_with("_crystal"):
			raw_counts = raw_gems.get(legacy_type, null)
		var counts: Array = raw_counts.duplicate() if raw_counts is Array else [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		while counts.size() < GameData.GEM_LEVELS:
			counts.append(0)
		if counts.size() > GameData.GEM_LEVELS:
			counts.resize(GameData.GEM_LEVELS)
		gem_inventory[gem_type] = counts
	# Đổi ngọc đang lắp theo save cũ thành ngọc trong túi; từ nay ngọc chỉ lắp qua ô trang bị.
	for character_id in gems_equipped:
		var old_equipped: Dictionary = gems_equipped[character_id]
		for gem_type in old_equipped:
			var gem_key := String(gem_type)
			var gem_level := int(old_equipped[gem_type])
			if not gem_inventory.has(gem_key) or gem_level < 1 or gem_level > GameData.GEM_LEVELS:
				continue
			var refund_counts: Array = gem_inventory[gem_key]
			refund_counts[gem_level - 1] = int(refund_counts[gem_level - 1]) + 1
			gem_inventory[gem_key] = refund_counts
	gems_equipped = {}
	equipment_gem_sockets = {}
	var raw_sockets: Dictionary = d.get("equipment_gem_sockets", {})
	for character_id in raw_sockets:
		var slot_map: Dictionary = {}
		var raw_slots: Dictionary = raw_sockets[character_id]
		for slot_key in raw_slots:
			var slot := String(slot_key)
			if not GameData.EQUIPMENT_SLOTS.has(slot) or not GameData.EQUIPMENT.has(String(equipment.get(String(character_id), {}).get(slot, ""))):
				continue
			var entry: Dictionary = raw_slots[slot_key]
			var gems: Array = entry.get("gems", []) if entry.get("gems", []) is Array else []
			gems.resize(6)
			for socket_index in range(gems.size()):
				if not gems[socket_index] is Dictionary or not GameData.GEMS.has(String(gems[socket_index].get("type", ""))):
					gems[socket_index] = {}
			slot_map[slot] = {"unlocked": clampi(int(entry.get("unlocked", 1)), 1, 6), "gems": gems}
		if not slot_map.is_empty():
			equipment_gem_sockets[String(character_id)] = slot_map
	var legacy_pet_map := {"cove_cub": "kung_fu_dugong", "sky_gull": "karoo", "ember_drake": "nekomamushi"}
	var saved_pet_levels: Dictionary = d.get("pet_levels", {})
	pet_levels = {}
	for pet_id in GameData.PETS:
		var saved_level: Variant = saved_pet_levels.get(pet_id, null)
		if saved_level == null:
			for old_pet_id in legacy_pet_map:
				if String(legacy_pet_map[old_pet_id]) == String(pet_id) and saved_pet_levels.has(old_pet_id):
					saved_level = saved_pet_levels[old_pet_id]
					break
		pet_levels[pet_id] = clampi(int(saved_level) if saved_level != null else 1, 1, GameData.PET_MAX_LEVEL)
	active_pet = String(d.get("active_pet", "kung_fu_dugong"))
	active_pet = String(legacy_pet_map.get(active_pet, active_pet))
	if not GameData.PETS.has(active_pet):
		active_pet = "kung_fu_dugong"
	owned = {}
	character_copies = {}
	character_shards = {}
	var raw_owned: Dictionary = d.get("owned", {})
	for id in raw_owned:
		# Bỏ nhân vật không còn tồn tại trong GameData (đề phòng bạn đổi tên id)
		if GameData.CHARACTERS.has(id):
			owned[id] = clampi(int(raw_owned[id]), 1, GameData.MAX_STARS)
	character_levels = {}
	var raw_levels: Dictionary = d.get("character_levels", {})
	for id in owned:
		character_levels[id] = clampi(int(raw_levels.get(id, 1)), 1, GameData.MAX_CHARACTER_LEVEL)
	var raw_copies: Dictionary = d.get("character_copies", {})
	for id in raw_copies:
		if GameData.CHARACTERS.has(id):
			character_copies[id] = maxi(0, int(raw_copies[id]))
	var raw_shards: Dictionary = d.get("character_shards", {})
	for id in raw_shards:
		if GameData.CHARACTERS.has(id):
			character_shards[id] = maxi(0, int(raw_shards[id]))
	# Giữ quyền sở hữu mặc định của save cũ, nhưng không tự thêm nhân vật vào đội.
	for id in GameData.STARTER_TEAM:
		if not owned.has(id):
			owned[id] = 1
		if not character_levels.has(id):
			character_levels[id] = 1
	team = []
	for id in d.get("team", []):
		if owned.has(id) and not team.has(String(id)) and team.size() < GameData.TEAM_SIZE_MAX:
			team.append(String(id))
	if team.is_empty():
		_fill_default_team()
	team_positions = ["", "", "", "", "", ""]
	var saved_positions: Array = d.get("team_positions", [])
	for slot in range(mini(saved_positions.size(), GameData.TEAM_SIZE_MAX)):
		var id := String(saved_positions[slot])
		if team.has(id) and not team_positions.has(id):
			team_positions[slot] = id
	for id in team:
		if team_positions.has(id):
			continue
		var empty_slot := team_positions.find("")
		if empty_slot >= 0:
			team_positions[empty_slot] = id
	support_team = ["", "", "", "", "", ""]
	var raw_support: Array = d.get("support_team", [])
	for slot in range(mini(raw_support.size(), GameData.SUPPORT_SLOT_STATS.size())):
		var support_id: String = String(raw_support[slot])
		if support_id != "" and owned.has(support_id) and not team.has(support_id) and not support_team.has(support_id):
			support_team[slot] = support_id
	return true


func _fill_default_team() -> void:
	team = []
	for id in GameData.sorted_ids():
		if owned.has(id) and team.size() < GameData.TEAM_SIZE_MAX:
			team.append(id)
	team_positions = ["", "", "", "", "", ""]
	for i in range(mini(team.size(), GameData.TEAM_SIZE_MAX)):
		team_positions[i] = String(team[i])


# ======================================================================
#  COIN
# ======================================================================
func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)


func spend_coins(amount: int, count_for_event: bool = false) -> bool:
	if amount > coins:
		return false
	coins -= amount
	if count_for_event:
		refresh_spend_event_cycle()
		spend_event_total += amount
	coins_changed.emit(coins)
	return true


func add_beri(amount: int) -> void:
	if amount <= 0:
		return
	beri += amount
	beri_changed.emit(beri)


func spend_beri(amount: int) -> bool:
	if amount < 0 or amount > beri:
		return false
	beri -= amount
	beri_changed.emit(beri)
	return true


func add_item(item_id: String, amount: int = 1) -> void:
	if amount <= 0 or not GameData.ITEMS.has(item_id):
		return
	items[item_id] = int(items.get(item_id, 0)) + amount
	items_changed.emit()


## Trao mọi loại quà qua cùng một đường để các màn thưởng không lặp logic.
func grant_bundle(bundle: Dictionary) -> void:
	var coin_amount := int(bundle.get("coins", 0))
	var beri_amount := int(bundle.get("beri", 0))
	if coin_amount > 0:
		add_coins(coin_amount)
	if beri_amount > 0:
		add_beri(beri_amount)
	var item_bundle: Dictionary = bundle.get("items", {})
	for item_id in item_bundle:
		add_item(String(item_id), int(item_bundle[item_id]))
	var shard_bundle: Dictionary = bundle.get("shards", {})
	for character_id in shard_bundle:
		add_character_shards(String(character_id), int(shard_bundle[character_id]))
	var random_shards: Dictionary = bundle.get("random_shards", {})
	for tier in random_shards:
		award_random_character_shards(String(tier), int(random_shards[tier]))
	if int(bundle.get("choice_shards", 0)) > 0:
		add_item("sp_choice_shards", int(bundle["choice_shards"]))
	save_game()


func open_item(item_id: String, choice_character_id: String = "") -> Dictionary:
	if not GameData.ITEMS.has(item_id) or int(items.get(item_id, 0)) <= 0:
		return {}
	var item_data: Dictionary = GameData.ITEMS[item_id]
	var kind := String(item_data.get("kind", ""))
	if item_data.has("energy"):
		return {"used": use_food(item_id), "item_id": item_id}
	var result: Dictionary = {"item_id": item_id, "kind": kind}
	match kind:
		"equipment_chest":
			var equipment_pool: Array[String] = []
			for equipment_id in GameData.EQUIPMENT:
				if not bool(GameData.EQUIPMENT[equipment_id].get("legacy", false)):
					equipment_pool.append(String(equipment_id))
			if equipment_pool.is_empty():
				return {}
			var equipment_id: String = equipment_pool.pick_random()
			equipment_inventory[equipment_id] = equipment_count(equipment_id) + 1
			result["equipment_id"] = equipment_id
		"equipment_chest_rarity":
			var target_rarity := String(item_data.get("rarity", ""))
			var rarity_pool: Array[String] = []
			for equipment_id in GameData.EQUIPMENT:
				var equipment_data: Dictionary = GameData.EQUIPMENT[equipment_id]
				if String(equipment_data.get("rarity", "")) == target_rarity and not bool(equipment_data.get("legacy", false)):
					rarity_pool.append(String(equipment_id))
			if rarity_pool.is_empty():
				return {}
			var rarity_equipment_id: String = rarity_pool.pick_random()
			equipment_inventory[rarity_equipment_id] = equipment_count(rarity_equipment_id) + 1
			result["equipment_id"] = rarity_equipment_id
		"devil_fruit_chest":
			var fruit_ids: Array = GameData.DEVIL_FRUITS.keys()
			if fruit_ids.is_empty():
				return {}
			var fruit_id := String(fruit_ids.pick_random())
			devil_fruit_inventory[fruit_id] = int(devil_fruit_inventory.get(fruit_id, 0)) + 1
			result["fruit_id"] = fruit_id
		"character_chest":
			var tier := String(item_data.get("tier", ""))
			var character_pool := GameData.ids_by_tier(tier)
			if character_pool.is_empty():
				return {}
			var character_id := String(character_pool.pick_random())
			result.merge(add_character(character_id), true)
			result["character_id"] = character_id
		"choice_shards":
			if not GameData.SP_CHOICE_CHEST_IDS.has(choice_character_id):
				return {"needs_choice": true, "item_id": item_id}
			var shard_amount := 1
			character_shards[choice_character_id] = shards_of(choice_character_id) + shard_amount
			result["character_id"] = choice_character_id
			result["shards"] = shard_amount
		_:
			return {}
	items[item_id] = int(items[item_id]) - 1
	items_changed.emit()
	if kind == "character_chest":
		roster_changed.emit()
	save_game()
	return result


func breakthrough_level(id: String) -> int:
	return clampi(int(breakthrough_levels.get(id, 0)), 0, GameData.BREAKTHROUGH_STAGES.size() - 1)


func breakthrough_stone_id_for_next(id: String) -> String:
	var next_stage := breakthrough_level(id) + 1
	if next_stage >= GameData.BREAKTHROUGH_STAGES.size():
		return ""
	var tier := String(GameData.BREAKTHROUGH_STAGES[next_stage].get("tier", "green"))
	return "breakthrough_stone_%s" % (tier if tier != "" else "green")


func breakthrough_stone_cost(id: String) -> int:
	var next_stage := breakthrough_level(id) + 1
	if next_stage >= GameData.BREAKTHROUGH_STAGES.size():
		return 0
	var tier := String(GameData.BREAKTHROUGH_STAGES[next_stage].get("tier", "green"))
	var step_index := 0
	for i in range(1, next_stage + 1):
		if String(GameData.BREAKTHROUGH_STAGES[i].get("tier", "")) == tier:
			step_index += 1
	var tier_costs: Array = GameData.BREAKTHROUGH_STEP_COSTS.get(tier, [])
	return int(tier_costs[mini(step_index - 1, tier_costs.size() - 1)]) if not tier_costs.is_empty() else 100 * step_index


func breakthrough_cost(id: String) -> int:
	var stage := breakthrough_level(id)
	if stage >= GameData.BREAKTHROUGH_STAGES.size() - 1:
		return 0
	var stage_data: Dictionary = GameData.BREAKTHROUGH_STAGES[stage + 1]
	var tier := String(stage_data.get("tier", "green"))
	return 500 * (stage + 1)


func advance_breakthrough(id: String) -> bool:
	if not owned.has(id):
		return false
	var stage := breakthrough_level(id)
	if stage >= GameData.BREAKTHROUGH_STAGES.size() - 1:
		return false
	var stone_id := breakthrough_stone_id_for_next(id)
	var stone_cost := breakthrough_stone_cost(id)
	var cost := breakthrough_cost(id)
	if int(items.get(stone_id, 0)) < stone_cost or beri < cost:
		return false
	spend_beri(cost)
	items[stone_id] = int(items[stone_id]) - stone_cost
	breakthrough_levels[id] = stage + 1
	items_changed.emit()
	save_game()
	roster_changed.emit()
	return true


func talent_level(id: String, kind: String) -> int:
	var talents: Dictionary = talent_levels.get(id, {})
	return clampi(int(talents.get(kind, 0)), 0, GameData.TALENT_MAX_LEVEL)


func talent_stone_id(id: String, kind: String) -> String:
	var stage := breakthrough_level(id)
	var tier := String(GameData.BREAKTHROUGH_STAGES[stage].get("tier", "green"))
	if tier == "":
		tier = "green"
	return "talent_%s_stone_%s" % ["rare" if kind == "special" else "", tier] if kind == "special" else "talent_stone_%s" % tier


func talent_upgrade_cost(id: String, kind: String) -> int:
	var level := talent_level(id, kind)
	return GameData.TALENT_UPGRADE_BASE_COST * (level + 1) if level < GameData.TALENT_MAX_LEVEL else 0


func upgrade_talent(id: String, kind: String) -> bool:
	if not owned.has(id) or not ["basic", "special"].has(kind):
		return false
	if player_level < GameData.CHARACTER_TALENT_UNLOCK_LEVEL and breakthrough_level(id) < 2:
		return false
	var current := talent_level(id, kind)
	var cost := talent_upgrade_cost(id, kind)
	var stone_id := talent_stone_id(id, kind)
	var stone_cost := current + 1
	if cost <= 0 or beri < cost or int(items.get(stone_id, 0)) < stone_cost:
		return false
	spend_beri(cost)
	items[stone_id] = int(items[stone_id]) - stone_cost
	var talents: Dictionary = talent_levels.get(id, {"basic": 0, "special": 0}).duplicate(true)
	talents[kind] = current + 1
	talent_levels[id] = talents
	items_changed.emit()
	save_game()
	roster_changed.emit()
	return true


func equip_devil_fruit(id: String, fruit_id: String) -> bool:
	if not owned.has(id) or (fruit_id != "" and not GameData.DEVIL_FRUITS.has(fruit_id)):
		return false
	var current := String(devil_fruits_equipped.get(id, ""))
	if current == fruit_id:
		return true
	if fruit_id != "" and int(devil_fruit_inventory.get(fruit_id, 0)) <= 0:
		return false
	if current != "":
		devil_fruit_inventory[current] = int(devil_fruit_inventory.get(current, 0)) + 1
	if fruit_id == "":
		devil_fruits_equipped.erase(id)
	else:
		devil_fruit_inventory[fruit_id] = int(devil_fruit_inventory[fruit_id]) - 1
		devil_fruits_equipped[id] = fruit_id
	save_game()
	items_changed.emit()
	roster_changed.emit()
	return true


func weapon_awakening_level(equipment_id: String) -> int:
	return clampi(int(weapon_awakening_levels.get(equipment_id, 0)), 0, GameData.WEAPON_AWAKENING_MAX_LEVEL)


func awaken_weapon(equipment_id: String) -> bool:
	if not GameData.EQUIPMENT.has(equipment_id) or String(GameData.EQUIPMENT[equipment_id].get("slot", "")) != "Vũ khí" or equipment_count(equipment_id) <= 0:
		return false
	var level := weapon_awakening_level(equipment_id)
	if level >= GameData.WEAPON_AWAKENING_MAX_LEVEL:
		return false
	var cost := 1000 * (level + 1)
	if beri < cost or int(items.get("weapon_awakening_stone", 0)) < 1:
		return false
	spend_beri(cost)
	items["weapon_awakening_stone"] = int(items["weapon_awakening_stone"]) - 1
	weapon_awakening_levels[equipment_id] = level + 1
	items_changed.emit()
	save_game()
	roster_changed.emit()
	return true


func sweep_campaign_stage(stage: int, sweep_count: int = 1) -> Dictionary:
	if stage < 1 or stage >= campaign_stage or campaign_star_rating(stage) < 3:
		return {}
	sweep_count = clampi(sweep_count, 1, 10)
	var total_energy_cost := GameData.ENERGY_CAMPAIGN_COST * sweep_count
	refresh_energy()
	if energy < total_energy_cost or not spend_energy(total_energy_cost):
		return {}
	var tier := String(GameData.BREAKTHROUGH_STONE_BY_STAGE.get(stage, "orange" if stage > 30 else "purple"))
	var reward_items: Dictionary = {}
	for _attempt in range(sweep_count):
		var amount := randi_range(1, 3) * (2 if stage % 5 == 0 else 1)
		var stone_id := "breakthrough_stone_%s" % tier
		reward_items[stone_id] = int(reward_items.get(stone_id, 0)) + amount
	var beri_reward := 100 * stage * sweep_count
	grant_bundle({"beri": beri_reward, "items": reward_items})
	track("campaign_sweep", sweep_count)
	save_game()
	return {"items": reward_items, "beri": beri_reward, "count": sweep_count, "energy_cost": total_energy_cost}


func campaign_star_rating(stage: int) -> int:
	return clampi(int(campaign_stage_stars.get(str(stage), 0)), 0, 3)


func use_food(item_id: String) -> bool:
	if not GameData.ITEMS.has(item_id) or not GameData.ITEMS[item_id].has("energy") or int(items.get(item_id, 0)) <= 0:
		return false
	refresh_energy()
	var hard_cap := energy_cap() * GameData.ENERGY_HARD_CAP_MULT
	if energy >= hard_cap:
		return false
	items[item_id] = int(items[item_id]) - 1
	energy = mini(hard_cap, energy + int(GameData.ITEMS[item_id]["energy"]))
	energy_changed.emit(energy)
	items_changed.emit()
	save_game()
	return true


func energy_cap() -> int:
	return GameData.ENERGY_BASE_CAP + player_level - 1


func feature_unlock_level(feature: String) -> int:
	for level in GameData.CAPTAIN_FEATURE_UNLOCKS:
		if GameData.CAPTAIN_FEATURE_UNLOCKS[level].has(feature):
			return int(level)
	return 1


func is_feature_unlocked(feature: String) -> bool:
	return player_level >= feature_unlock_level(feature)


func refresh_energy() -> void:
	var now := int(Time.get_unix_time_from_system())
	if energy_ts <= 0 or now < energy_ts:
		energy_ts = now
		return
	var cap := energy_cap()
	if energy >= cap:
		energy_ts = now
		return
	var gained := floori(float(now - energy_ts) / GameData.ENERGY_REGEN_SECONDS)
	if gained <= 0:
		return
	energy = mini(cap, energy + gained)
	energy_ts = now if energy >= cap else energy_ts + gained * GameData.ENERGY_REGEN_SECONDS
	energy_changed.emit(energy)


func spend_energy(amount: int) -> bool:
	refresh_energy()
	if amount <= 0 or energy < amount:
		return false
	energy -= amount
	energy_changed.emit(energy)
	add_player_exp(amount)
	save_game()
	return true


func exp_to_next_player_level(level: int) -> int:
	return GameData.CAPTAIN_EXP_BASE + GameData.CAPTAIN_EXP_PER_LEVEL * level


func add_player_exp(amount: int) -> void:
	if amount <= 0:
		return
	player_exp += amount
	while player_level < GameData.MAX_PLAYER_LEVEL and player_exp >= exp_to_next_player_level(player_level):
		player_exp -= exp_to_next_player_level(player_level)
		player_level += 1
		energy = maxi(energy, energy_cap())
		energy_ts = int(Time.get_unix_time_from_system())
		add_beri(player_level * GameData.CAPTAIN_LEVEL_BERI_REWARD)
		if GameData.CAPTAIN_LEVEL_MILESTONES.has(player_level):
			grant_bundle(GameData.CAPTAIN_LEVEL_MILESTONES[player_level])
		player_leveled_up.emit(player_level)
	energy_changed.emit(energy)


func buy_energy() -> bool:
	_refresh_daily_counters()
	if energy_purchases_today >= GameData.ENERGY_PURCHASES_PER_DAY:
		return false
	var price_index := mini(energy_purchases_today, GameData.ENERGY_PURCHASE_PRICES.size() - 1)
	var price := int(GameData.ENERGY_PURCHASE_PRICES[price_index])
	refresh_energy()
	if energy >= energy_cap() * GameData.ENERGY_HARD_CAP_MULT or not spend_beri(price):
		return false
	energy = mini(energy_cap() * GameData.ENERGY_HARD_CAP_MULT, energy + GameData.ENERGY_PURCHASE_AMOUNT)
	energy_purchases_today += 1
	energy_changed.emit(energy)
	save_game()
	return true


# ======================================================================
#  NHÂN VẬT & ĐỘI HÌNH
# ======================================================================
func stars_of(id: String) -> int:
	return int(owned.get(id, 0))


func level_of(id: String) -> int:
	return int(character_levels.get(id, 1))


func level_up_cost(id: String) -> int:
	return level_of(id) * GameData.CHARACTER_LEVEL_BERI_BASE_COST


func level_up_character(id: String) -> bool:
	if not owned.has(id):
		return false
	var current_level: int = level_of(id)
	if current_level >= GameData.MAX_CHARACTER_LEVEL or not spend_beri(level_up_cost(id)):
		return false
	character_levels[id] = current_level + 1
	track("level_up", 1)
	save_game()
	roster_changed.emit()
	return true


func character_flat_bonus(id: String) -> Dictionary:
	var result: Dictionary = GameData.star_bonus(stars_of(id))
	var level_steps: int = maxi(0, level_of(id) - 1)
	for stat in GameData.CHARACTER_LEVEL_STAT_PER_STEP:
		result[stat] = int(result.get(stat, 0)) + int(GameData.CHARACTER_LEVEL_STAT_PER_STEP[stat]) * level_steps
	var slots: Dictionary = equipment.get(id, {})
	for slot in slots:
		var item_id: String = String(slots[slot])
		if not GameData.EQUIPMENT.has(item_id):
			continue
		var item_stats := equipment_effective_stats(item_id)
		for stat in ["hp", "atk", "mag", "def"]:
			result[stat] = int(result[stat]) + int(item_stats.get(stat, 0))
	var set_bonus := character_equipment_set_bonus(id)
	for stat in ["hp", "atk", "mag", "def"]:
		result[stat] = int(result.get(stat, 0)) + int(set_bonus.get(stat, 0))
	var treasure_slots: Dictionary = treasures.get(id, {})
	for treasure_slot in treasure_slots:
		var treasure_id: String = String(treasure_slots[treasure_slot])
		if not GameData.TREASURES.has(treasure_id):
			continue
		var treasure_stats: Dictionary = GameData.TREASURES[treasure_id]["stats"]
		for stat in ["hp", "atk", "mag", "def"]:
			result[stat] = int(result[stat]) + int(treasure_stats.get(stat, 0))
	for gem_entry in _character_gem_entries(id):
		var gem_type := String(gem_entry.get("type", ""))
		if not GameData.GEMS.has(gem_type):
			continue
		var gem_level: int = clampi(int(gem_entry.get("level", 0)), 0, GameData.GEM_LEVELS)
		var gem: Dictionary = GameData.GEMS[gem_type]
		var stat: String = String(gem["stat"])
		if String(gem["mode"]) == "flat" and result.has(stat):
			result[stat] = int(result[stat]) + int(gem["per_level"]) * gem_level
	if GameData.PETS.has(active_pet):
		var pet_data: Dictionary = GameData.PETS[active_pet]
		var level: int = int(pet_levels.get(active_pet, 1))
		var per_level: Dictionary = pet_data["per_level"]
		for stat in ["hp", "atk", "mag", "def"]:
			result[stat] = int(result[stat]) + int(per_level.get(stat, 0)) * level
	return result


func character_percent_bonus(id: String) -> Dictionary:
	var result: Dictionary = {"hp": 0.0, "atk": 0.0, "mag": 0.0, "def": 0.0, "crit": 0.0, "crit_dmg": 0.0}
	for gem_entry in _character_gem_entries(id):
		var gem_type := String(gem_entry.get("type", ""))
		if not GameData.GEMS.has(gem_type):
			continue
		var gem: Dictionary = GameData.GEMS[gem_type]
		if String(gem["mode"]) != "percent":
			continue
		var stat: String = String(gem["stat"])
		var level: int = clampi(int(gem_entry.get("level", 0)), 0, GameData.GEM_LEVELS)
		result[stat] = float(result.get(stat, 0.0)) + float(gem["per_level"]) * level
	var stage := breakthrough_level(id)
	for stat in ["hp", "atk", "mag", "def"]:
		result[stat] = float(result.get(stat, 0.0)) + stage * GameData.BREAKTHROUGH_RATE_PER_STEP
	var talents: Dictionary = talent_levels.get(id, {})
	var basic_level := int(talents.get("basic", 0))
	for stat in ["hp", "atk", "mag", "def"]:
		result[stat] = float(result.get(stat, 0.0)) + basic_level * GameData.TALENT_BASIC_RATE
	var fruit_id := String(devil_fruits_equipped.get(id, ""))
	if GameData.DEVIL_FRUITS.has(fruit_id):
		var fruit_stats: Dictionary = GameData.DEVIL_FRUITS[fruit_id].get("stats", {})
		for stat in ["hp", "atk", "mag", "def"]:
			result[stat] = float(result.get(stat, 0.0)) + float(fruit_stats.get(stat, 0.0))
	var resonance := resonance_bonus(id)
	for stat in ["hp", "atk", "mag", "def"]:
		result[stat] = float(result.get(stat, 0.0)) + float(resonance.get(stat, 0.0))
	return result


func character_secondary_flat_bonus(id: String) -> Dictionary:
	var result: Dictionary = {"spd": 0.0, "crit": 0.0, "crit_dmg": 0.0, "accuracy": 0.0, "evasion": 0.0, "effect_res": 0.0}
	var set_bonus := character_equipment_set_bonus(id)
	for stat in result:
		result[stat] = float(set_bonus.get(stat, 0.0))
	for gem_entry in _character_gem_entries(id):
		var gem_type := String(gem_entry.get("type", ""))
		if not GameData.GEMS.has(gem_type):
			continue
		var gem: Dictionary = GameData.GEMS[gem_type]
		var stat: String = String(gem["stat"])
		if String(gem["mode"]) == "flat" and result.has(stat):
			result[stat] = float(result[stat]) + float(gem["per_level"]) * int(gem_entry.get("level", 0))
	var talents: Dictionary = talent_levels.get(id, {})
	var special_level := int(talents.get("special", 0))
	for stat in result:
		result[stat] = float(result[stat]) + float(GameData.TALENT_SPECIAL_PER_LEVEL.get(stat, 0.0)) * special_level
	if GameData.PETS.has(active_pet):
		var pet_data: Dictionary = GameData.PETS[active_pet]
		var pet_bonus: Dictionary = pet_data.get("per_level", {})
		var pet_level := int(pet_levels.get(active_pet, 1))
		for stat in result:
			result[stat] = float(result[stat]) + float(pet_bonus.get(stat, 0.0)) * pet_level
	var fruit_id := String(devil_fruits_equipped.get(id, ""))
	if GameData.DEVIL_FRUITS.has(fruit_id):
		var fruit_stats: Dictionary = GameData.DEVIL_FRUITS[fruit_id].get("stats", {})
		for stat in result:
			result[stat] = float(result[stat]) + float(fruit_stats.get(stat, 0.0))
	var resonance := resonance_bonus(id)
	for stat in result:
		result[stat] = float(result[stat]) + float(resonance.get(stat, 0.0))
	return result


func resonance_team() -> Array:
	if not pending_battle.is_empty() and pending_battle.has("team_a"):
		var active: Array = pending_battle.get("team_a", [])
		if not active.is_empty():
			return active
	return team


func resonance_group_count(group_id: String, team_ids: Array = []) -> int:
	var group: Dictionary = GameData.RESONANCE_GROUPS.get(group_id, {})
	var members: Array = group.get("members", [])
	var candidates := team_ids if not team_ids.is_empty() else resonance_team()
	var count := 0
	for character_id in candidates:
		if members.has(String(character_id)):
			count += 1
	return count


func resonance_tier(group_id: String, team_ids: Array = []) -> int:
	var count := resonance_group_count(group_id, team_ids)
	var group: Dictionary = GameData.RESONANCE_GROUPS.get(group_id, {})
	var tier := 0
	for threshold in group.get("tiers", {}):
		if count >= int(threshold):
			tier = maxi(tier, int(threshold))
	return mini(tier, int(group.get("max_tier", 4)))


func resonance_bonus(id: String, team_ids: Array = []) -> Dictionary:
	var result: Dictionary = {}
	var candidates := team_ids if not team_ids.is_empty() else resonance_team()
	if not candidates.has(id):
		return result
	for group_id in GameData.RESONANCE_GROUPS:
		var group: Dictionary = GameData.RESONANCE_GROUPS[group_id]
		if not group.get("members", []).has(id):
			continue
		var tier := resonance_tier(String(group_id), candidates)
		var tier_bonus: Dictionary = group.get("tiers", {}).get(tier, {})
		for stat in tier_bonus:
			result[stat] = float(result.get(stat, 0.0)) + float(tier_bonus[stat])
	for stat in ["hp", "atk", "mag", "def"]:
		result[stat] = minf(0.25, float(result.get(stat, 0.0)))
	return result


func resonance_summary(team_ids: Array = []) -> Array[Dictionary]:
	var summaries: Array[Dictionary] = []
	var candidates := team_ids if not team_ids.is_empty() else resonance_team()
	for group_id in GameData.RESONANCE_GROUPS:
		var count := resonance_group_count(String(group_id), candidates)
		if count < 1:
			continue
		var group: Dictionary = GameData.RESONANCE_GROUPS[group_id]
		var tier := resonance_tier(String(group_id), candidates)
		var next_tier := 0
		for threshold in group.get("tiers", {}):
			if int(threshold) > count:
				next_tier = mini(int(threshold), int(group.get("max_tier", 4)))
				break
		summaries.append({"name": group["name"], "count": count, "tier": tier, "next_tier": next_tier, "bonus": group["tiers"].get(tier, {})})
	return summaries


func character_equipment_set_counts(id: String) -> Dictionary:
	var counts: Dictionary = {}
	var equipped: Dictionary = equipment.get(id, {})
	for item_id in equipped.values():
		var item_key := String(item_id)
		if not GameData.EQUIPMENT.has(item_key):
			continue
		var set_id := String(GameData.EQUIPMENT[item_key].get("set_id", ""))
		if set_id != "":
			counts[set_id] = int(counts.get(set_id, 0)) + 1
	return counts


func character_equipment_set_bonus(id: String) -> Dictionary:
	var result: Dictionary = {}
	var counts := character_equipment_set_counts(id)
	for set_id in counts:
		var set_data: Dictionary = GameData.EQUIPMENT_SETS.get(set_id, {})
		var bonuses: Dictionary = set_data.get("bonuses", {})
		var piece_count := int(counts[set_id])
		for threshold_key in bonuses:
			if piece_count < int(threshold_key):
				continue
			var threshold_bonus: Dictionary = bonuses[threshold_key]
			for stat in threshold_bonus:
				result[stat] = float(result.get(stat, 0.0)) + float(threshold_bonus[stat])
	return result


func character_primary_stat(id: String, stat: String) -> float:
	if not GameData.BASE_STATS.has(id) or not ["hp", "atk", "mag", "def"].has(stat):
		return 0.0
	var base: Dictionary = GameData.BASE_STATS[id]
	var flat: Dictionary = character_flat_bonus(id)
	var pct: Dictionary = character_percent_bonus(id)
	return (float(base[stat]) + float(flat.get(stat, 0))) * (1.0 + float(pct.get(stat, 0.0)))


## Tính chiến lực trên chỉ số cuối cùng; nhận id hoặc dictionary chỉ số đã dựng sẵn.
func calcCharacterCP(character: Variant) -> int:
	var source: Dictionary = character if character is Dictionary else {}
	var id := String(character) if character is String else String(source.get("id", source.get("character_id", "")))
	var primary: Dictionary = {}
	var secondary: Dictionary = {}
	var role := String(source.get("cp_role", source.get("role", "")))
	if GameData.BASE_STATS.has(id):
		var base: Dictionary = GameData.BASE_STATS[id]
		var flat: Dictionary = character_flat_bonus(id)
		var percent: Dictionary = character_percent_bonus(id)
		var support: Dictionary = support_team_bonus() if team.has(id) else {}
		for stat in ["hp", "atk", "mag", "def"]:
			primary[stat] = maxf(0.0, (float(base.get(stat, 0)) + float(flat.get(stat, 0))) * (1.0 + float(percent.get(stat, 0.0))) + float(support.get(stat, 0)))
		secondary = GameData.SECONDARY_STATS.get(id, {})
		var secondary_flat: Dictionary = character_secondary_flat_bonus(id)
		var crit_percent: float = float(percent.get("crit", 0.0))
		var crit_dmg_percent: float = float(percent.get("crit_dmg", 0.0))
		secondary = secondary.duplicate(true)
		secondary["crit"] = float(secondary.get("crit", 0.0)) * (1.0 + crit_percent) + float(secondary_flat.get("crit", 0.0))
		secondary["crit_dmg"] = float(secondary.get("crit_dmg", 0.0)) * (1.0 + crit_dmg_percent) + float(secondary_flat.get("crit_dmg", 0.0))
		for stat in ["spd", "accuracy", "evasion", "effect_res"]:
			secondary[stat] = float(secondary.get(stat, 0.0)) + float(secondary_flat.get(stat, 0.0))
		role = String(GameData.CHARACTERS.get(id, {}).get("cp_role", role))
	else:
		for stat in ["hp", "atk", "mag", "def"]:
			primary[stat] = maxf(0.0, float(source.get(stat, 0.0)))
		secondary = source
	var warning_key := id if not id.is_empty() else String(source.get("name", "unknown_character"))
	if role == "" or not ["DPS", "Tank", "Healer"].has(role):
		if not _cp_missing_role_warnings.has(warning_key):
			push_warning("Nhân vật %s thiếu role chiến lực hợp lệ; tạm dùng DPS." % warning_key)
			_cp_missing_role_warnings[warning_key] = true
		role = "DPS"
	var config: Dictionary = GameData.CHARACTER_CP_CONFIG
	var crit_rate: float = clampf(maxf(0.0, float(secondary.get("crit", source.get("crit_rate", 0.0)))), 0.0, float(config["crit_rate_cap"]))
	var crit_damage: float = maxf(0.0, float(secondary.get("crit_dmg", source.get("crit_dmg", 0.0))))
	var evasion: float = clampf(maxf(0.0, float(secondary.get("evasion", source.get("evasion", 0.0)))), 0.0, float(config["evasion_cap"]))
	var speed: float = maxf(0.0, float(secondary.get("spd", source.get("spd", source.get("speed", 0.0)))))
	var role_multiplier: float = 1.0 if role == "DPS" else float(config["non_dps_role_multiplier"])
	var main_stat: float = maxf(float(primary.get("atk", 0.0)), float(primary.get("mag", 0.0)))
	var main: float = main_stat * (1.0 + crit_rate * (crit_damage - 1.0)) * role_multiplier
	main = maxf(0.0, main)
	var hp: float = maxf(0.0, float(primary.get("hp", 0.0)))
	var defense: float = maxf(0.0, float(primary.get("def", 0.0)))
	var ehp: float = hp * (1.0 + defense / float(config["defense_scale"])) / (1.0 - evasion)
	var speed_factor: float = maxf(0.0, 1.0 + (speed - 100.0) / float(config["speed_scale"]))
	var raw: float = sqrt(maxf(0.0, main * ehp)) * speed_factor
	return maxi(0, int(round(float(config["coefficient"]) * pow(raw, float(config["exponent"])))))


func teamBonus(_team: Array) -> float:
	return 0.0


func calcTeamCP(characters: Array) -> int:
	var total: int = 0
	for character in characters:
		if character == null or (character is String and String(character).is_empty()) or (character is Dictionary and character.is_empty()):
			continue
		total += calcCharacterCP(character)
	return maxi(0, int(round(float(total) * (1.0 + teamBonus(characters)))))


func campaign_enemy_scale(stage: int) -> float:
	# Giảm mạnh độ khó ải đầu; chỉ số quái tăng chậm và có trần cho chiến dịch.
	return clampf(0.32 + float(maxi(0, stage - 1)) * 0.035, 0.32, 1.30)


func recommended_campaign_cp(stage: int, mode: String = "campaign") -> int:
	var enemy_ids: Array = ["chopper", "jinbei", "reiju", "zoro", "sabo", "ace", "shanks", "kaido"]
	var enemy_team: Array = []
	var scale := 1.0
	if mode == "boss":
		enemy_team = ["kaido", "kaido", "shanks", "sabo", "ace", "reiju"]
		scale = 1.25
	else:
		var offset := posmod((stage - 1) * 2, enemy_ids.size())
		for i in range(GameData.TEAM_SIZE_MAX):
			enemy_team.append(enemy_ids[(offset + i) % enemy_ids.size()])
		scale = campaign_enemy_scale(stage) if mode == "campaign" else 1.0
	var cp := 0
	for id_variant in enemy_team:
		var id := String(id_variant)
		if not GameData.BASE_STATS.has(id):
			continue
		var base: Dictionary = GameData.BASE_STATS[id]
		var enemy_stats: Dictionary = {}
		for stat in ["hp", "atk", "mag", "def"]:
			enemy_stats[stat] = float(base.get(stat, 0)) * scale
		enemy_stats.merge(GameData.SECONDARY_STATS.get(id, {}), true)
		enemy_stats["cp_role"] = GameData.CHARACTERS.get(id, {}).get("cp_role", "DPS")
		cp += calcCharacterCP(enemy_stats)
	return cp


func campaign_difficulty_color(stage: int, mode: String = "campaign") -> Color:
	var recommended := maxi(1, recommended_campaign_cp(stage, mode))
	var ratio := float(calcTeamCP(team)) / float(recommended)
	if ratio >= 1.15:
		return Color("75df95")
	if ratio >= 0.90:
		return Color("ffdf78")
	return Color("ff7777")


func support_team_bonus() -> Dictionary:
	var result: Dictionary = {"hp": 0, "atk": 0, "mag": 0, "def": 0}
	var fractional: Dictionary = {"hp": 0.0, "atk": 0.0, "mag": 0.0, "def": 0.0}
	for slot in range(mini(support_team.size(), GameData.SUPPORT_SLOT_STATS.size())):
		var id: String = String(support_team[slot])
		if id == "" or not owned.has(id):
			continue
		var stat: String = String(GameData.SUPPORT_SLOT_STATS[slot])
		fractional[stat] = float(fractional[stat]) + character_primary_stat(id, stat) * GameData.SUPPORT_STAT_RATE
	for stat in fractional:
		result[stat] = int(round(float(fractional[stat])))
	return result


func raise_character_star(id: String) -> bool:
	if not owned.has(id):
		return false
	var current: int = stars_of(id)
	if current >= GameData.MAX_STARS:
		return false
	var next_star: int = current + 1
	var copy_cost: int = int(GameData.STAR_COPY_COST.get(next_star, 0))
	if copies_of(id) < copy_cost:
		return false
	character_copies[id] = copies_of(id) - copy_cost
	owned[id] = current + 1
	save_game()
	roster_changed.emit()
	return true


func equip_item(id: String, slot: String, item_id: String) -> bool:
	if not owned.has(id) or (item_id != "" and not GameData.EQUIPMENT.has(item_id)):
		return false
	if item_id != "" and String(GameData.EQUIPMENT[item_id]["slot"]) != slot:
		return false
	var slots: Dictionary = equipment.get(id, {}).duplicate(true)
	if item_id != "" and String(slots.get(slot, "")) != item_id and equipment_item_use_count(item_id) >= equipment_count(item_id):
		return false
	var previous_item := String(slots.get(slot, ""))
	if previous_item != item_id:
		_return_equipment_socket_gems(id, slot)
	if item_id == "":
		slots.erase(slot)
	else:
		slots[slot] = item_id
	equipment[id] = slots
	save_game()
	roster_changed.emit()
	return true


func equipment_count(item_id: String) -> int:
	return int(equipment_inventory.get(item_id, 0))


func equipment_enhancement_level(item_id: String) -> int:
	return clampi(int(equipment_levels.get(item_id, 0)), 0, GameData.EQUIPMENT_MAX_ENHANCEMENT)


func equipment_upgrade_cost(item_id: String) -> int:
	var level := equipment_enhancement_level(item_id)
	return GameData.EQUIPMENT_ENHANCEMENT_BASE_COST * (level + 1) if level < GameData.EQUIPMENT_MAX_ENHANCEMENT else 0


func equipment_effective_stats(item_id: String) -> Dictionary:
	if not GameData.EQUIPMENT.has(item_id):
		return {}
	var base: Dictionary = GameData.EQUIPMENT[item_id]["stats"]
	var multiplier := 1.0 + GameData.EQUIPMENT_ENHANCEMENT_RATE * equipment_enhancement_level(item_id)
	if String(GameData.EQUIPMENT[item_id].get("slot", "")) == "Vũ khí":
		multiplier += GameData.WEAPON_AWAKENING_RATE * weapon_awakening_level(item_id)
	var result: Dictionary = {}
	for stat in base:
		result[stat] = int(round(float(base[stat]) * multiplier))
	return result


func upgrade_equipment(item_id: String) -> bool:
	if not GameData.EQUIPMENT.has(item_id) or equipment_count(item_id) <= 0:
		return false
	var cost := equipment_upgrade_cost(item_id)
	if cost <= 0 or not spend_beri(cost):
		return false
	equipment_levels[item_id] = equipment_enhancement_level(item_id) + 1
	save_game()
	roster_changed.emit()
	return true


func equipment_item_use_count(item_id: String) -> int:
	var count := 0
	for character_id in equipment:
		for equipped_id in equipment[character_id].values():
			if String(equipped_id) == item_id:
				count += 1
	return count


func _character_gem_entries(id: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var legacy: Dictionary = gems_equipped.get(id, {})
	for gem_type in legacy:
		if GameData.GEMS.has(String(gem_type)) and int(legacy[gem_type]) > 0:
			entries.append({"type": String(gem_type), "level": int(legacy[gem_type])})
	var character_sockets: Dictionary = equipment_gem_sockets.get(id, {})
	for slot in character_sockets:
		var data: Dictionary = character_sockets[slot]
		var gems: Array = data.get("gems", [])
		for index in range(mini(int(data.get("unlocked", 1)), gems.size())):
			if not gems[index] is Dictionary:
				continue
			var gem_type := String(gems[index].get("type", ""))
			var level := int(gems[index].get("level", 0))
			if GameData.GEMS.has(gem_type) and level > 0:
				entries.append({"type": gem_type, "level": level})
	return entries


func equipment_socket_data(id: String, slot: String) -> Dictionary:
	if not GameData.EQUIPMENT_SLOTS.has(slot) or not GameData.EQUIPMENT.has(String(equipment.get(id, {}).get(slot, ""))):
		return {}
	var character_sockets: Dictionary = equipment_gem_sockets.get(id, {})
	var data: Dictionary = character_sockets.get(slot, {"unlocked": 1, "gems": [{}, {}, {}, {}, {}, {}]}).duplicate(true)
	var gems: Array = data.get("gems", [])
	while gems.size() < 6:
		gems.append({})
	data["gems"] = gems
	data["unlocked"] = clampi(int(data.get("unlocked", 1)), 1, 6)
	return data


func equipment_socket_unlock_cost(id: String, slot: String) -> int:
	var data := equipment_socket_data(id, slot)
	var unlocked := int(data.get("unlocked", 0))
	if data.is_empty() or unlocked >= 6:
		return 0
	return [1, 2, 4, 8, 16][unlocked - 1]


func equipment_gem_compatible(id: String, slot: String, gem_type: String) -> bool:
	var item_id := String(equipment.get(id, {}).get(slot, ""))
	if not GameData.EQUIPMENT.has(item_id) or not GameData.GEMS.has(gem_type):
		return false
	var gem: Dictionary = GameData.GEMS[gem_type]
	var stat := String(gem.get("stat", ""))
	if stat in ["crit", "crit_dmg"]:
		if slot not in ["Nhẫn", "Dây chuyền"]:
			return false
		var item: Dictionary = GameData.EQUIPMENT[item_id]
		var rarity := String(item.get("rarity", "legacy"))
		var set_id := String(item.get("set_id", ""))
		var set_data: Dictionary = GameData.EQUIPMENT_SETS.get(set_id, {})
		return GameData.EQUIPMENT_RARITY_ORDER.find(rarity) >= GameData.EQUIPMENT_RARITY_ORDER.find("orange") and int(set_data.get("piece_count", 0)) == 6
	var slot_stat := String({"Vũ khí": "atk", "Mũ": "hp", "Giáp": "def", "Giày": "mag"}.get(slot, ""))
	return slot_stat != "" and stat == slot_stat


func unlock_equipment_gem_socket(id: String, slot: String) -> bool:
	var data := equipment_socket_data(id, slot)
	var cost := equipment_socket_unlock_cost(id, slot)
	if data.is_empty() or cost <= 0 or int(items.get("gem_pickaxe", 0)) < cost:
		return false
	items["gem_pickaxe"] = int(items.get("gem_pickaxe", 0)) - cost
	data["unlocked"] = int(data["unlocked"]) + 1
	_set_equipment_socket_data(id, slot, data)
	save_game()
	items_changed.emit()
	return true


func set_equipment_socket_gem(id: String, slot: String, socket_index: int, gem_type: String, level: int) -> bool:
	var data := equipment_socket_data(id, slot)
	if data.is_empty() or socket_index < 0 or socket_index >= int(data.get("unlocked", 0)) or level < 0 or level > GameData.GEM_LEVELS:
		return false
	var gems: Array = data["gems"]
	var old: Dictionary = gems[socket_index] if gems[socket_index] is Dictionary else {}
	var old_type := String(old.get("type", ""))
	var old_level := int(old.get("level", 0))
	if gem_type != "" and (not equipment_gem_compatible(id, slot, gem_type) or gem_count(gem_type, level) <= 0):
		return false
	if old_type == gem_type and old_level == level:
		return true
	if old_level > 0 and gem_inventory.has(old_type):
		var old_counts: Array = gem_inventory[old_type]
		old_counts[old_level - 1] = int(old_counts[old_level - 1]) + 1
		gem_inventory[old_type] = old_counts
	if gem_type != "" and level > 0:
		var counts: Array = gem_inventory[gem_type]
		counts[level - 1] = int(counts[level - 1]) - 1
		gem_inventory[gem_type] = counts
		gems[socket_index] = {"type": gem_type, "level": level}
	else:
		gems[socket_index] = {}
	data["gems"] = gems
	_set_equipment_socket_data(id, slot, data)
	save_game()
	items_changed.emit()
	roster_changed.emit()
	return true


func _set_equipment_socket_data(id: String, slot: String, data: Dictionary) -> void:
	var character_sockets: Dictionary = equipment_gem_sockets.get(id, {}).duplicate(true)
	character_sockets[slot] = data
	equipment_gem_sockets[id] = character_sockets


func _return_equipment_socket_gems(id: String, slot: String) -> void:
	var character_sockets: Dictionary = equipment_gem_sockets.get(id, {}).duplicate(true)
	if not character_sockets.has(slot):
		return
	var data: Dictionary = character_sockets[slot]
	for gem_entry in data.get("gems", []):
		if not gem_entry is Dictionary:
			continue
		var gem_type := String(gem_entry.get("type", ""))
		var level := int(gem_entry.get("level", 0))
		if not GameData.GEMS.has(gem_type) or level < 1 or level > GameData.GEM_LEVELS:
			continue
		var counts: Array = gem_inventory.get(gem_type, [])
		if counts.size() == GameData.GEM_LEVELS:
			counts[level - 1] = int(counts[level - 1]) + 1
			gem_inventory[gem_type] = counts
	character_sockets.erase(slot)
	if character_sockets.is_empty(): equipment_gem_sockets.erase(id)
	else: equipment_gem_sockets[id] = character_sockets


func buy_equipment(item_id: String) -> bool:
	if not GameData.EQUIPMENT.has(item_id):
		return false
	var price: int = int(GameData.SHOP_EQUIPMENT_PRICES.get(item_id, 0))
	if price <= 0 or not spend_beri(price):
		return false
	equipment_inventory[item_id] = equipment_count(item_id) + 1
	save_game()
	return true


func buy_gem(gem_type: String) -> bool:
	if not GameData.GEMS.has(gem_type):
		return false
	var gem: Dictionary = GameData.GEMS[gem_type]
	var price: int = GameData.SHOP_GEM_FLAT_PRICE if String(gem["mode"]) == "flat" else GameData.SHOP_GEM_PERCENT_PRICE
	if not spend_beri(price):
		return false
	if not gem_inventory.has(gem_type):
		gem_inventory[gem_type] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var counts: Array = gem_inventory[gem_type]
	counts[0] = int(counts[0]) + 1
	gem_inventory[gem_type] = counts
	save_game()
	return true


func equip_treasure(id: String, slot: String, treasure_id: String) -> bool:
	if not owned.has(id) or not GameData.TREASURE_SLOTS.has(slot):
		return false
	if treasure_id != "" and not GameData.TREASURES.has(treasure_id):
		return false
	var slots: Dictionary = treasures.get(id, {}).duplicate(true)
	if treasure_id == "":
		slots.erase(slot)
	else:
		slots[slot] = treasure_id
	treasures[id] = slots
	save_game()
	roster_changed.emit()
	return true


func copies_of(id: String) -> int:
	return int(character_copies.get(id, 0))


func shards_of(id: String) -> int:
	return int(character_shards.get(id, 0))


func add_character_shards(id: String, amount: int) -> void:
	if not GameData.CHARACTERS.has(id) or amount <= 0:
		return
	character_shards[id] = shards_of(id) + amount
	save_game()
	roster_changed.emit()


func exchange_character_shards(id: String) -> bool:
	if not GameData.CHARACTERS.has(id):
		return false
	var tier: String = GameData.char_tier(id)
	var cost: int = int(GameData.CHARACTER_SHARD_COST[tier])
	if shards_of(id) < cost:
		return false
	character_shards[id] = shards_of(id) - cost
	if owned.has(id):
		character_copies[id] = copies_of(id) + 1
	else:
		owned[id] = 1
		character_levels[id] = 1
		if team.size() < GameData.TEAM_SIZE_MAX:
			team.append(id)
			_clear_support_for_combat_team()
			team_changed.emit()
	save_game()
	roster_changed.emit()
	return true


func award_random_character_shards(tier: String, amount: int) -> String:
	var pool: Array = GameData.ids_by_tier(tier)
	if pool.is_empty():
		return ""
	var id: String = String(pool.pick_random())
	character_shards[id] = shards_of(id) + amount
	return id


func gem_count(gem_type: String, level: int) -> int:
	if not gem_inventory.has(gem_type) or level < 1 or level > GameData.GEM_LEVELS:
		return 0
	return int(gem_inventory[gem_type][level - 1])


func combine_gems(gem_type: String, level: int) -> bool:
	if not GameData.GEMS.has(gem_type) or level < 1 or level >= GameData.GEM_LEVELS:
		return false
	var counts: Array = gem_inventory[gem_type]
	if int(counts[level - 1]) < 3:
		return false
	counts[level - 1] = int(counts[level - 1]) - 3
	counts[level] = int(counts[level]) + 1
	gem_inventory[gem_type] = counts
	save_game()
	return true


func equip_gem(id: String, gem_type: String, level: int) -> bool:
	if not owned.has(id) or not GameData.GEMS.has(gem_type) or level < 0 or level > GameData.GEM_LEVELS:
		return false
	var equipped: Dictionary = gems_equipped.get(id, {}).duplicate(true)
	var previous: int = int(equipped.get(gem_type, 0))
	if previous == level:
		return true
	if level > 0 and gem_count(gem_type, level) <= 0:
		return false
	var counts: Array = gem_inventory[gem_type]
	if previous > 0:
		counts[previous - 1] = int(counts[previous - 1]) + 1
	if level > 0:
		counts[level - 1] = int(counts[level - 1]) - 1
		equipped[gem_type] = level
	else:
		equipped.erase(gem_type)
	gem_inventory[gem_type] = counts
	gems_equipped[id] = equipped
	save_game()
	roster_changed.emit()
	return true


func equip_pet(pet_id: String) -> bool:
	if not GameData.PETS.has(pet_id):
		return false
	active_pet = pet_id
	save_game()
	return true


func upgrade_pet(pet_id: String) -> bool:
	if not GameData.PETS.has(pet_id):
		return false
	var level: int = int(pet_levels.get(pet_id, 1))
	if level >= GameData.PET_MAX_LEVEL:
		return false
	var cost: int = int(GameData.PET_UPGRADE_COST.get(level, 0))
	if not spend_beri(cost):
		return false
	pet_levels[pet_id] = level + 1
	save_game()
	return true


## Thêm nhân vật vào kho. Trả về {is_new, star_up, stars, refund}.
func add_character(id: String) -> Dictionary:
	var res := {"is_new": false, "star_up": false, "copy": false, "stars": 1, "refund": 0}
	if not owned.has(id):
		owned[id] = 1
		character_levels[id] = 1
		res["is_new"] = true
		if team.size() < GameData.TEAM_SIZE_MAX:
			team.append(id)
			team_changed.emit()
	else:
		character_copies[id] = copies_of(id) + 1
		res["copy"] = true
	res["stars"] = int(owned[id])
	roster_changed.emit()
	return res


## Bật/tắt nhân vật trong đội. Đội có tối đa 6 người và luôn giữ ít nhất 1.
func toggle_team_member(id: String) -> bool:
	if not owned.has(id):
		return false
	if team.has(id):
		if team.size() <= 1:
			return false
		team.erase(id)
		var old_slot := team_positions.find(id)
		if old_slot >= 0:
			team_positions[old_slot] = ""
	else:
		if team.size() >= GameData.TEAM_SIZE_MAX:
			return false
		team.append(id)
		var empty_slot := team_positions.find("")
		if empty_slot < 0:
			team_positions = _team_positions_from_active_team(team)
			empty_slot = team_positions.find("")
		if empty_slot >= 0:
			team_positions[empty_slot] = id
	_clear_support_for_combat_team()
	save_game()
	team_changed.emit()
	return true


## Gán nhân vật vào một vị trí cố định. Ô trống được giữ nguyên; tướng đã có trong
## đội sẽ đổi vị trí với tướng ở ô đích, hoặc chuyển sang ô trống.
func assign_team_slot(slot: int, id: String) -> bool:
	if slot < 0 or slot >= GameData.TEAM_SIZE_MAX or not owned.has(id):
		return false
	var updated: Array = build_team_slots_after_assignment(team_positions, team, slot, id, owned)
	if updated.size() != GameData.TEAM_SIZE_MAX:
		return false
	team_positions = updated
	team = _active_team_from_positions(team_positions)
	_clear_support_for_combat_team()
	save_game()
	team_changed.emit()
	return true


func build_team_slots_after_assignment(current_slots: Array, current_team: Array, slot: int, id: String, available_owned: Dictionary) -> Array:
	if slot < 0 or slot >= GameData.TEAM_SIZE_MAX or not available_owned.has(id):
		return []
	var slots: Array = []
	while slots.size() < GameData.TEAM_SIZE_MAX:
		slots.append("")
	for position in range(mini(current_slots.size(), GameData.TEAM_SIZE_MAX)):
		var current_id := String(current_slots[position])
		if current_team.has(current_id) and available_owned.has(current_id) and not slots.has(current_id):
			slots[position] = current_id
	for current_id_variant in current_team:
		var current_id := String(current_id_variant)
		if not available_owned.has(current_id) or slots.has(current_id):
			continue
		var open_slot := slots.find("")
		if open_slot >= 0:
			slots[open_slot] = current_id
	if not current_team.has(id) and current_team.size() >= GameData.TEAM_SIZE_MAX:
		return []
	var existing_slot: int = slots.find(id)
	var displaced_id := String(slots[slot])
	slots[slot] = id
	if existing_slot >= 0 and existing_slot != slot:
		slots[existing_slot] = displaced_id
	return slots


func _team_positions_from_active_team(active_team: Array) -> Array:
	var slots: Array = ["", "", "", "", "", ""]
	for i in range(mini(active_team.size(), GameData.TEAM_SIZE_MAX)):
		slots[i] = String(active_team[i])
	return slots


func _active_team_from_positions(slots: Array) -> Array:
	var active: Array = []
	for id_variant in slots:
		var id := String(id_variant)
		if not id.is_empty() and not active.has(id):
			active.append(id)
	return active


func has_valid_team() -> bool:
	if team.is_empty() or team.size() > GameData.TEAM_SIZE_MAX:
		return false
	var seen: Dictionary = {}
	for id_variant in team:
		var id := String(id_variant)
		if not owned.has(id) or seen.has(id):
			return false
		seen[id] = true
	return true


func set_support_slot(slot: int, id: String) -> bool:
	if slot < 0 or slot >= GameData.SUPPORT_SLOT_STATS.size():
		return false
	if id != "" and (not owned.has(id) or team.has(id)):
		return false
	var existing_slot: int = support_team.find(id) if id != "" else -1
	if existing_slot == slot:
		return true
	var displaced_id: String = String(support_team[slot])
	support_team[slot] = id
	if existing_slot >= 0:
		support_team[existing_slot] = displaced_id
	save_game()
	roster_changed.emit()
	return true


func _clear_support_for_combat_team() -> void:
	for slot in range(support_team.size()):
		if team.has(String(support_team[slot])):
			support_team[slot] = ""


# ======================================================================
#  ĐIỂM DANH TÍCH LŨY
# ======================================================================
func today() -> String:
	return Time.get_date_string_from_system()


func can_claim_login() -> bool:
	return is_feature_unlocked("login") and last_login_date != today()


## Số ngày đã nhận trong vòng 30 ngày hiện tại (0..30).
func login_claimed_in_cycle() -> int:
	var pos: int = login_total % GameData.LOGIN_CYCLE
	if pos == 0 and login_total > 0 and not can_claim_login():
		return GameData.LOGIN_CYCLE    # vừa nhận xong ngày 30
	return pos


## Ngày (1..30) sẽ nhận nếu bấm nhận lúc này.
func login_next_day() -> int:
	return (login_total % GameData.LOGIN_CYCLE) + 1


## Nhận quà hôm nay. Trả về {day, coins} hoặc {} nếu hôm nay đã nhận.
func claim_login() -> Dictionary:
	if not can_claim_login():
		return {}
	var day: int = login_next_day()
	var amount: int = GameData.login_reward_for_day(day)
	login_total += 1
	last_login_date = today()
	var today_unix: int = int(Time.get_unix_time_from_datetime_string(today() + "T00:00:00"))
	var previous_unix: int = int(Time.get_unix_time_from_datetime_string(login_event_last_date + "T00:00:00")) if not login_event_last_date.is_empty() else 0
	if previous_unix > 0 and today_unix - previous_unix == 86400:
		login_event_streak += 1
	elif previous_unix > 0 and today_unix - previous_unix == 172800 and login_makeup_pending:
		login_event_streak += 1
	else:
		login_event_streak = 1
	login_event_last_date = today()
	login_makeup_pending = false
	add_coins(amount)
	var milestone_bundle: Dictionary = GameData.LOGIN_MILESTONES.get(day, {})
	var streak_bundle: Dictionary = {}
	var streak_key := str(login_event_streak)
	if login_event_streak >= 7 and login_event_streak % 7 == 0 and not bool(login_streak_rewards_claimed.get(streak_key, false)):
		streak_bundle = {"items": {"meat": 5, "jar_ticket": 3}}
		login_streak_rewards_claimed[streak_key] = true
	if not milestone_bundle.is_empty():
		grant_bundle(milestone_bundle)
	if not streak_bundle.is_empty():
		grant_bundle(streak_bundle)
	save_game()
	return {"day": day, "coins": amount, "event_streak": login_event_streak, "milestone": milestone_bundle, "streak_bundle": streak_bundle}


func can_makeup_login_day() -> bool:
	if not can_claim_login() or login_event_last_date.is_empty():
		return false
	var now_unix := int(Time.get_unix_time_from_datetime_string(today() + "T00:00:00"))
	var previous_unix := int(Time.get_unix_time_from_datetime_string(login_event_last_date + "T00:00:00"))
	return now_unix - previous_unix == 172800 and login_makeup_week_id != _current_spend_event_cycle_id()


func makeup_login_day() -> bool:
	if not can_makeup_login_day() or not spend_coins(50):
		return false
	login_makeup_pending = true
	login_makeup_week_id = _current_spend_event_cycle_id()
	save_game()
	return true


func claim_sp_choice(character_id: String) -> bool:
	if not is_feature_unlocked("login") or sp_choice_claimed or login_event_streak < 3 or not GameData.SP_CHOICE_CHEST_IDS.has(character_id):
		return false
	sp_choice_claimed = true
	add_character(character_id)
	save_game()
	return true


func can_claim_sp_choice() -> bool:
	return is_feature_unlocked("login") and login_event_streak >= 3 and not sp_choice_claimed


func has_claimable_spend_event() -> bool:
	refresh_spend_event_cycle()
	for milestone in GameData.SPEND_EVENT_MILESTONES:
		var threshold: int = int(milestone["threshold"])
		if spend_event_total >= threshold and not bool(spend_event_claimed.get(str(threshold), false)):
			return true
	return false


func claim_spend_event_milestone(threshold: int) -> Dictionary:
	refresh_spend_event_cycle()
	if spend_event_total < threshold or bool(spend_event_claimed.get(str(threshold), false)):
		return {}
	var bundle: Dictionary = {}
	for milestone in GameData.SPEND_EVENT_MILESTONES:
		if int(milestone["threshold"]) == threshold:
			bundle = milestone.get("bundle", {})
			break
	if bundle.is_empty():
		return {}
	spend_event_claimed[str(threshold)] = true
	grant_bundle(bundle)
	save_game()
	return bundle


# ======================================================================
#  TRẬN ĐẤU
# ======================================================================
## Mở trận giao hữu 6v6; các chế độ chiến dịch và hoạt động gọi begin_battle trực tiếp.
func start_battle() -> bool:
	return begin_battle("skirmish", 1)


func begin_training_battle(selected_ids: Array) -> bool:
	if selected_ids.is_empty() or selected_ids.size() > GameData.TEAM_SIZE_MAX:
		return false
	var seen: Dictionary = {}
	for id_variant in selected_ids:
		var id := String(id_variant)
		if not GameData.CHARACTERS.has(id) or seen.has(id):
			return false
		seen[id] = true
	var dummies: Array = []
	for i in range(GameData.TEAM_SIZE_MAX):
		dummies.append("training_dummy")
	pending_battle = {
		"team_a": selected_ids.duplicate(),
		"team_b": dummies,
		"mode": "training",
		"training": true,
	}
	SceneManager.change_scene(GameData.SCENE_BATTLE)
	return true


func begin_battle(mode: String, stage: int = 1) -> bool:
	if not has_valid_team():
		return false
	var battle_weekday := int(Time.get_datetime_dict_from_system().get("weekday", 0))
	if mode == "campaign":
		if stage < 1 or stage > campaign_stage or not spend_energy(GameData.ENERGY_CAMPAIGN_COST):
			return false
	elif mode == "weekday_dungeon":
		if not is_feature_unlocked("weekday_dungeon") or not spend_energy(GameData.ENERGY_DUNGEON_COST):
			return false
	elif mode in ["trial", "boss"]:
		if (mode == "trial" and not is_feature_unlocked("trial")) or (mode == "boss" and (not is_feature_unlocked("boss") or campaign_stage < 3)):
			return false
		if not begin_activity(mode):
			return false
	var enemies: Array = ["chopper", "jinbei", "reiju", "zoro", "sabo", "ace", "shanks", "kaido"]
	var enemy_team: Array = []
	var offset: int = posmod((stage - 1) * 2, enemies.size())
	for i in range(GameData.TEAM_SIZE_MAX):
		enemy_team.append(enemies[(offset + i) % enemies.size()])
	if mode == "boss":
		enemy_team = ["kaido", "kaido", "shanks", "sabo", "ace", "reiju"]
	pending_battle = {
		"team_a": team.duplicate(),
		"team_a_positions": team_positions.duplicate(),
		"team_b": enemy_team,
		"mode": mode,
		"stage": stage,
		"battle_weekday": battle_weekday,
		"enemy_scale": campaign_enemy_scale(stage) if mode == "campaign" else (1.25 if mode == "boss" else 1.0),
	}
	SceneManager.change_scene(GameData.SCENE_BATTLE)
	return true


func open_activities() -> void:
	SceneManager.change_scene(GameData.SCENE_ACTIVITIES)


func _refresh_daily_quests() -> void:
	_refresh_daily_counters()


func _refresh_daily_counters() -> void:
	var current_date := today()
	if daily_date == current_date and activity_date == current_date and jar_date == current_date and energy_purchase_date == current_date:
		return
	var reset_quests := daily_date != current_date
	daily_date = current_date
	activity_date = current_date
	jar_date = current_date
	energy_purchase_date = current_date
	daily_wins = 0
	daily_progress = {}
	activity_points = 0
	activity_point_claimed = {}
	activity_attempts = {}
	jar_free_shakes_today = 0
	jar_paid_shakes_today = 0
	energy_purchases_today = 0
	if reset_quests:
		for quest_id in quest_claimed.duplicate().keys():
			if String(quest_id).begins_with("daily_"):
				quest_claimed.erase(quest_id)
	save_game()


func _current_spend_event_cycle_id() -> String:
	var unix_day := floori(float(Time.get_unix_time_from_datetime_string(today() + "T00:00:00")) / 86400.0)
	return str(floori(float(unix_day) / float(GameData.SPEND_EVENT_CYCLE_DAYS)))


func spend_event_days_left() -> int:
	var unix_day := floori(float(Time.get_unix_time_from_datetime_string(today() + "T00:00:00")) / 86400.0)
	return GameData.SPEND_EVENT_CYCLE_DAYS - posmod(unix_day, GameData.SPEND_EVENT_CYCLE_DAYS)


func refresh_spend_event_cycle() -> void:
	var cycle_id := _current_spend_event_cycle_id()
	if spend_event_cycle_id == cycle_id:
		return
	spend_event_cycle_id = cycle_id
	spend_event_total = 0
	spend_event_claimed = {}


func track(event_name: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	_refresh_daily_counters()
	for quest in GameData.DAILY_QUESTS:
		if String(quest["event"]) != event_name:
			continue
		var quest_id := String(quest["id"])
		daily_progress[quest_id] = mini(int(quest["target"]), int(daily_progress.get(quest_id, 0)) + amount)
	save_game()


func claim_daily_quest(quest_id: String) -> bool:
	_refresh_daily_counters()
	if not is_feature_unlocked("quests") or bool(quest_claimed.get(quest_id, false)):
		return false
	for quest in GameData.DAILY_QUESTS:
		if String(quest["id"]) != quest_id or int(daily_progress.get(quest_id, 0)) < int(quest["target"]):
			continue
		quest_claimed[quest_id] = true
		activity_points += int(quest["points"])
		grant_bundle(quest["bundle"])
		save_game()
		return true
	return false


func claim_activity_point_milestone(threshold: int) -> bool:
	_refresh_daily_counters()
	var claim_id := "daily_pts_%d" % threshold
	if not is_feature_unlocked("quests") or activity_points < threshold or bool(activity_point_claimed.get(str(threshold), false)):
		return false
	for milestone in GameData.ACTIVITY_POINT_MILESTONES:
		if int(milestone["points"]) != threshold:
			continue
		activity_point_claimed[str(threshold)] = true
		quest_claimed[claim_id] = true
		grant_bundle(milestone["bundle"])
		save_game()
		return true
	return false


func attempts_left(mode: String) -> int:
	_refresh_daily_counters()
	var limit := int(GameData.ACTIVITY_DAILY_LIMITS.get(mode, 0))
	return maxi(0, limit - int(activity_attempts.get(mode, 0)))


func begin_activity(mode: String) -> bool:
	if not GameData.ACTIVITY_DAILY_LIMITS.has(mode) or not has_valid_team() or attempts_left(mode) <= 0:
		return false
	activity_attempts[mode] = int(activity_attempts.get(mode, 0)) + 1
	save_game()
	return true


func buy_jar_ticket() -> bool:
	_refresh_daily_counters()
	if not is_feature_unlocked("jar") or jar_paid_shakes_today >= GameData.JAR_DAILY_PAID_LIMIT or not spend_coins(GameData.JAR_PAID_SHAKE_COST):
		return false
	jar_paid_shakes_today += 1
	add_item("jar_ticket", 1)
	save_game()
	return true


func shake_jar() -> Dictionary:
	_refresh_daily_counters()
	if not is_feature_unlocked("jar"):
		return {}
	if jar_free_shakes_today < GameData.JAR_DAILY_FREE_SHAKES:
		jar_free_shakes_today += 1
	elif int(items.get("jar_ticket", 0)) > 0:
		items["jar_ticket"] = int(items["jar_ticket"]) - 1
	else:
		return {}
	var prize: Dictionary
	if jar_pity_chest >= GameData.JAR_PITY_CHEST:
		prize = {"weight": 0, "bundle": {"items": {"chest_ssr": 1}}}
	else:
		prize = _pick_jar_prize()
	if _jar_prize_has_character_chest(prize):
		jar_pity_chest = 0
	else:
		jar_pity_chest += 1
	grant_bundle(prize["bundle"])
	items_changed.emit()
	return prize


func _pick_jar_prize() -> Dictionary:
	var total_weight := 0
	for prize in GameData.JAR_PRIZES:
		total_weight += int(prize["weight"])
	var roll := randi_range(1, maxi(1, total_weight))
	for prize in GameData.JAR_PRIZES:
		roll -= int(prize["weight"])
		if roll <= 0:
			return prize
	return GameData.JAR_PRIZES[0]


func _jar_prize_has_character_chest(prize: Dictionary) -> bool:
	var prize_items: Dictionary = prize.get("bundle", {}).get("items", {})
	return prize_items.has("chest_ssr") or prize_items.has("chest_sp") or prize_items.has("chest_ur")


func claim_quest(quest_id: String, target: int, reward: int) -> bool:
	if bool(quest_claimed.get(quest_id, false)):
		return false
	var progress: int = daily_wins if quest_id.begins_with("daily_") else total_wins
	if progress < target:
		return false
	quest_claimed[quest_id] = true
	add_coins(reward)
	save_game()
	return true


## Gọi khi trận kết thúc. outcome: "win" | "lose" | "draw". Trả về số coin nhận.
func finish_battle(outcome: String, surviving_heroes: int = -1) -> Dictionary:
	var reward_bundle: Dictionary = {}
	var mode: String = String(pending_battle.get("mode", "skirmish"))
	if bool(pending_battle.get("training", false)):
		return reward_bundle
	if outcome == "win":
		total_wins += 1
		daily_wins += 1
		track("win", 1)
		match mode:
			"campaign":
				var completed_stage := int(pending_battle.get("stage", 1))
				reward_bundle["beri"] = 120 + completed_stage * 12
				var team_ids: Array = pending_battle.get("team_a", [])
				var total_heroes := team_ids.size()
				var fallen_heroes := maxi(0, total_heroes - maxi(0, surviving_heroes)) if surviving_heroes >= 0 else total_heroes
				var earned_stars := 3 if fallen_heroes == 0 else (2 if fallen_heroes == 1 else 1)
				var best_stars := maxi(campaign_star_rating(completed_stage), earned_stars)
				campaign_stage_stars[str(completed_stage)] = best_stars
				reward_bundle["stars_earned"] = earned_stars
				reward_bundle["best_stars"] = best_stars
				var stage_key := str(completed_stage)
				if not bool(campaign_first_clear_claimed.get(stage_key, false)):
					campaign_first_clear_claimed[stage_key] = true
					reward_bundle["coins"] = 100 + completed_stage * 20
				campaign_stage = maxi(campaign_stage, completed_stage + 1)
			"trial":
				reward_bundle["beri"] = int(GameData.ACTIVITY_BERI_REWARDS["trial"])
				track("trial_win", 1)
			"boss":
				reward_bundle["beri"] = int(GameData.ACTIVITY_BERI_REWARDS["boss"])
				reward_bundle["items"] = {"meat": 1}
			"weekday_dungeon":
				var weekday := int(pending_battle.get("battle_weekday", 0))
				var stone_stage := clampi(campaign_stage - 1, 1, 30)
				var stone_tier := String(GameData.BREAKTHROUGH_STONE_BY_STAGE.get(stone_stage, "purple"))
				var talent_rewards: Dictionary = {}
				for talent_kind in GameData.WEEKDAY_DUNGEON_TALENT_STONES.get(weekday, []):
					var talent_item := ("talent_rare_stone_" if String(talent_kind) == "special" else "talent_stone_") + stone_tier
					talent_rewards[talent_item] = int(talent_rewards.get(talent_item, 0)) + 1
				reward_bundle["items"] = talent_rewards
				if weekday >= 1 and weekday <= 5:
					var shard_pool: Array = GameData.WEEKDAY_DUNGEON_SHARDS.get(weekday, [])
					if not shard_pool.is_empty():
						var shard_character := String(shard_pool.pick_random())
						reward_bundle["shards"] = {shard_character: randi_range(8, 12)}
				else:
					reward_bundle["beri"] = GameData.WEEKDAY_DUNGEON_BERI_REWARD * 2
					reward_bundle["items"]["equipment_chest"] = 1
			"skirmish":
				pass
	if not reward_bundle.is_empty():
		grant_bundle(reward_bundle)
	save_game()
	return reward_bundle
