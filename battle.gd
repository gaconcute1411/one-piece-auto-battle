extends Node2D
# Auto-battle 6v6 - Godot 4.x
# Có đủ nội tại + Skill 1 + Skill 2 + Ultimate theo bản nháp demo_character.docx
# CÁCH HOẠT ĐỘNG CỦA MỖI LƯỢT
#  - Đầu lượt: +25 năng lượng, giảm hồi chiêu, nhận sát thương theo thời gian (độc/cháy/chảy máu).
#  - Chọn kỹ năng theo thứ tự ưu tiên: Ultimate (đủ 100 năng lượng) > Skill 2 > Skill 1 > đánh thường.
#  - Bị đánh trúng được +10 năng lượng.
#  - Hiệu ứng giảm 1 lượt khi kết thúc lượt của chủ sở hữu.

const CHARACTER_ANIMATIONS = preload("res://scripts/character_animations.gd")
const BATTLE_HUD := preload("res://scripts/ui/battle_hud.gd")
# Set to false to restore the original static PNG sprites without changing combat mechanics.
const USE_CHARACTER_ANIMATIONS: bool = true
const MARCO_TEAM_FLASH: Texture2D = preload("res://animations/marco/ult_fx/team_flash.png")
const MARCO_TEAM_FIELD: Texture2D = preload("res://animations/marco/ult_fx/team_field.png")
const MARCO_HEAL_PULSE: Texture2D = preload("res://animations/marco/ult_fx/heal_pulse.png")
const MARCO_HEAL_FADE: Texture2D = preload("res://animations/marco/ult_fx/heal_fade.png")
const MARCO_S1_TEAM_FIELD: Texture2D = preload("res://animations/marco/skill_fx/s1_team_heal_field.png")
const MARCO_S2_SHIELD_WARD: Texture2D = preload("res://animations/marco/skill_fx/s2_shield_ward.png")
const MARCO_S2_SHIELD_PULSE: Texture2D = preload("res://animations/marco/skill_fx/s2_shield_activation_pulse.png")
const MARCO_HEALING_FEATHER: Texture2D = preload("res://animations/marco/skill_fx/marco_healing_feather.png")
const BACKGROUND_PATH = "res://background.jpg"
const BAR_W = 100.0
const BATTLE_ART_SCALE := 0.60
const BATTLE_ART_MAX_HEIGHT := 150.0
const ARENA_WIDTH := 1152.0

const MAX_ROUNDS = 40

# --- SÂN ĐẤU / VỊ TRÍ RA CHIÊU ---
# Godot viewport 1152 x 648; đây là vị trí CHÂN nhân vật ở giữa sân.
const ARENA_CAST_CENTER := Vector2(576.0, 398.0)
# Cách mục tiêu một khoảng để nhân vật không đè trực tiếp lên nhau.
const CAST_SINGLE_GAP_MIN := 83.0
const CAST_SINGLE_GAP_MAX := 115.0
# Thời gian di chuyển có giới hạn, không quá chậm với các slot ở xa.
const CAST_MOVE_PIXELS_PER_SECOND := 1150.0
# Approach speed and recoil by character (in viewport pixels, not texture pixels).
# The actor's texture scale is never touched by the movement system.
const MOTION_DEFAULT := {"windup": 0.095, "pullback": 7.0, "speed": 1250.0,
	"return_speed": 1500.0, "hit_push": 8.0, "backstep": 17.0}
const MOTION_SPECIAL := {
	"zoro": {"windup": 0.075, "pullback": 12.0, "speed": 2050.0,
		"return_speed": 1850.0, "hit_push": 14.0, "backstep": 30.0},
	"shanks": {"windup": 0.105, "pullback": 14.0, "speed": 1900.0,
		"return_speed": 1770.0, "hit_push": 15.0, "backstep": 32.0},
	"kaido": {"windup": 0.18, "pullback": 7.0, "speed": 925.0,
		"return_speed": 900.0, "hit_push": 12.0, "backstep": 20.0},
}


# Công thức sát thương theo thời gian (bản nháp chưa ghi số, bạn chỉnh tại đây)
const BLEED_PCT = 0.30    # Chảy máu mỗi lượt = 30% ATK của người gây
const BURN_PCT = 0.04     # Burn mỗi lượt = 4% HP tối đa của mục tiêu (kỹ năng có thể ghi đè bằng dmg_pct)
const BURN_CAP = 0.60     # ... nhưng không quá 60% chỉ số chính của người gây (ghi đè bằng cap_pct)
const MAGMA_PCT = 0.05    # Dung nham (Akainu) mỗi lượt = 5% HP tối đa của mục tiêu
const MAGMA_CAP = 0.70    # ... nhưng không quá 70% MAG của người gây
const FEAR_PCT = 0.40     # Sợ hãi: sát thương gây ra giảm 40%
const BACKROW_COVER = 0.20  # Hàng sau nhận ít hơn 20% sát thương khi hàng trước của đội còn người
const SINGLE_ENEMY_TARGETS = ["enemy", "enemy_low", "enemy_high_atk", "enemy_high_power", "enemy_high_atk_back", "enemy_high_hp", "enemy_high_shield", "enemy_garp_priority", "enemy_poisoned", "enemy_poisoned_or_low"]
const REDIRECT_CAP = 0.6  # Hộ vệ: tổng phần sát thương được chuyển sang người bảo vệ trong một đòn

const STACK_NAMES = {"ashura": "Ashura", "haki": "Haki", "heroic_haki": "Haki Anh Hùng", "flame": "Lửa", "water": "Thủy"}

# --- DỮ LIỆU NHÂN VẬT ---
# h: chiều cao hiển thị | faces_right: ảnh gốc nhìn sang phải | pixel: ảnh pixel art
# main: chỉ số chính dùng cho đánh thường | crit: tỉ lệ chí mạng | spd: tốc độ (tự gán)
# Kỹ năng: hits = danh sách hệ số sát thương mỗi đòn (1.0 = 100% ATK/MAG)
# Thông số trận đấu của từng nhân vật, nạp từ res://data/characters/<id>.tres
# qua GameData.battle_definition(). Thêm "training_dummy" cho chế độ huấn luyện.
var roster: Dictionary = {}
var draft_kits: Dictionary = {}
var action_summary: Dictionary = {}
var field_effects: Dictionary = {}

# Chọn đội hình (đổi id ở đây để thử các đội khác nhau)
var team_a_ids = ["kaido"]
var team_b_ids = ["sabo", "jinbei", "shanks"]
var team_a_position_by_id: Dictionary = {}

var units: Array = []
var log_lines: Array = []
var log_label: Label
var hud: Node2D = null   # BATTLE_HUD; null khi mô phỏng
var result_label: Label
var restart_button: Button
var stats_button: Button
var stats_layer: CanvasLayer = null
var speed_button: Button
var skip_button: Button
var skip_mode: bool = false
## Chế độ tức thì: logic trận chạy liền một mạch, không chờ hoạt ảnh và không tạo
## hiệu ứng hình ảnh. Bật khi bấm "Bỏ qua" hoặc khi chạy bằng BattleSimulator.
var instant: bool = false
## true khi trận do BattleSimulator chạy: không giao diện, không trao thưởng, không ghi save.
var simulating: bool = false
## Thông tin trận (đội hình, chế độ, seed...). Trận thường lấy từ GameState.pending_battle.
var battle_context: Dictionary = {}
# Phần của chỉ số phụ trong sức tấn công; test hệ số kỹ năng và báo cáo so sánh có thể đặt 0.
var attack_off_share: float = GameData.ATTACK_OFF_SHARE
## Bộ sinh số ngẫu nhiên riêng của trận: cùng seed + cùng đội hình = cùng diễn biến.
var rng := RandomNumberGenerator.new()
var battle_seed: int = 0
## Toàn bộ nhật ký trận (log_lines chỉ giữ 3 dòng cuối để hiển thị).
var battle_log: PackedStringArray = []
## Kết quả: -1 chưa xong, 0 đội trái thắng, 1 đội phải thắng, 2 hòa.
var winner_team: int = -1
var rounds_played: int = 0
var next_uid: int = 0
var current_uid: int = -1
var action_id: int = 0
var action_targets: Array = []   # mục tiêu của hành động đang diễn ra (dùng cho Hộ vệ theo hành động)
var action_blocks: Dictionary = {}   # {"action": id, "<uid mục tiêu>": uid người chặn} của hành động đang diễn ra
var cast_hit_index: int = 0   # chỉ số hit hiện tại trong cast() (dùng cho bonus_stat.per_hit)
var current_round: int = 1
var marco_ult_backdrop: ColorRect
var marco_ult_backdrop_tween: Tween

# =========================
# ULTIMATE CUT-IN
# =========================
var ulti_cutin_layer: CanvasLayer = null
var ulti_cutin_dim: ColorRect = null
var ulti_cutin_root: Node2D = null
var ulti_cutin_panel: Polygon2D = null
var ulti_cutin_glow: Line2D = null
var ulti_cutin_portrait: Polygon2D = null
var ulti_cutin_name: Label = null
var ulti_cutin_skill: Label = null      # tên chiêu chữ lửa
var ulti_cutin_lines: Node2D = null     # vệt tốc độ sau lưng nhân vật

## Đỉnh đầu nằm cao bao nhiêu lần chiều cao chuẩn, cho nhân vật có thế đứng khác thường.
const CUTIN_HEAD := {"zoro": 0.78, "chopper": 1.1, "nami": 1.1, "gaban": 1.08, "shiki": 1.11, "perona": 1.16}
## Màu khung chiêu cuối theo năng lực; nhân vật không có tên ở đây dùng đỏ.
const CUTIN_COLORS := {
	"marco": "38b6ff", "aokiji": "7fdcff", "enel": "ffd83a", "akainu": "ff4a1c", "garp": "4d7dff",
	"doflamingo": "ff5fb4", "jozu": "8fe3f5", "kizaru": "ffe045", "sengoku": "ffb62e", "shirahoshi": "ff8fc4",
	"kuma": "c79bff", "mansherry": "8ee06a", "oden": "e8562b", "big_mom": "ff5c9d", "boa_hancock": "ff3d7f",
	"vivi": "4fd0e8", "whitebeard": "e9e2c4", "mihawk": "a8d94a", "law": "ffd02e", "dragon": "3ddc84",
	"ivankov": "c15cff", "magellan": "a64dff", "buggy": "ff5a3c", "rayleigh": "e0b25a", "teach": "7a4dff",
	"luffy_gear5": "f2ebff", "roger": "f25252", "xebec": "a04de0", "bullet": "d98c40", "shiki": "f2c740", "gaban": "d99e52",
	"sanji": "ffc83a", "uta": "f27ab8", "katakuri": "d95fb8", "yamato": "8ce6f2", "kid": "e0482e", "beckman": "8c9eb8",
	"nami": "ff9e40", "robin": "bf73d9", "perona": "f28cd9",
}
const ULT_CUTIN_IN_TIME := 0.18
const ULT_CUTIN_HOLD_TIME := 0.62
const ULT_CUTIN_OUT_TIME := 0.20

func _audio() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null


func _ready() -> void:
	battle_context = GameState.pending_battle
	# Giữ tốc độ đã chọn nếu vào từ trận trước; mặc định lấy theo Cài đặt nếu có.
	var audio := _audio()
	var fallback_speed := int(audio.get("default_battle_speed")) if audio != null else int(round(Engine.time_scale))
	game_speed = clampi(fallback_speed, 1, 3)
	Engine.time_scale = float(game_speed)

	build_background()
	build_ui()
	if not setup_battle():
		return
	if hud != null:
		hud.show_formations()

	await _pause(1.0)
	await run_battle()


func _auto_formation_slots(ids: Array) -> Array:
	if draft_kits.is_empty():
		return GameData.auto_formation(ids)
	var slots: Array = []
	for i in ids.size():
		slots.append(i)
	if ids.size() <= 3:
		return slots
	var toughness := func(index: int) -> float:
		var cid := String(ids[index])
		if draft_kits.has(cid) and roster.has(cid):
			var r: Dictionary = roster[cid]
			return float(r.get("hp", 0)) * (1.0 + float(r.get("def", 0)) / 1000.0)
		var base: Dictionary = GameData.BASE_STATS.get(cid, {})
		return float(base.get("hp", 0)) * (1.0 + float(base.get("def", 0)) / 1000.0)
	var by_toughness := func(a: int, b: int) -> bool: return toughness.call(a) > toughness.call(b)
	var front: Array = []
	var back: Array = []
	for i in mini(ids.size(), 6):
		var cid := String(ids[i])
		var pref_front: bool = (String(roster.get(cid, {}).get("battle_role", "")) in CharacterData.FRONT_ROLES) if (draft_kits.has(cid) and roster.has(cid)) else GameData.prefers_front_row(cid)
		(front if pref_front else back).append(i)
	front.sort_custom(by_toughness)
	back.sort_custom(by_toughness)
	while back.size() > 3 or front.is_empty():
		front.append(back.pop_front())
	while front.size() > 3:
		back.push_front(front.pop_back())
	for i in front.size():
		slots[front[i]] = [4, 3, 5][i]
	for i in back.size():
		slots[back[i]] = [1, 0, 2][i]
	return slots


## Nạp đội hình, tạo nhân vật và kích hoạt nội tại đầu trận.
## Dùng chung cho trận thường và BattleSimulator; gọi sau khi đã đặt battle_context.
func setup_battle() -> bool:
	field_effects = {}
	initialize_character_roster()
	battle_seed = int(battle_context["seed"]) if battle_context.has("seed") else int(randi())
	rng.seed = battle_seed
	# [META] Nhận đội hình từ sảnh. Nếu chạy battle.tscn trực tiếp (F6) thì dùng đội mặc định ở trên.
	if battle_context.has("team_a"):
		team_a_ids = battle_context["team_a"].duplicate()
		team_b_ids = battle_context["team_b"].duplicate()
		var saved_positions: Array = battle_context.get("team_a_positions", [])
		for id in team_a_ids:
			var saved_slot: int = saved_positions.find(String(id))
			team_a_position_by_id[String(id)] = saved_slot if saved_slot >= 0 else team_a_position_by_id.size()

	# So nhan vat thuc su tham chien
	var count_a: int = team_a_ids.size()
	var count_b: int = team_b_ids.size()

	if count_a < 1 or count_b < 1:
		push_error("Moi doi phai co it nhat 1 nhan vat!")
		return false

	# Tạo đội hình linh hoạt đến 6v6. Đội không có vị trí lưu sẵn (đội địch, mô phỏng) được xếp tự động
	# theo vai trò: Tiên phong và Đấu sĩ đứng hàng trước (ô 3–5).
	var auto_slots_a: Array = _auto_formation_slots(team_a_ids)
	var auto_slots_b: Array = _auto_formation_slots(team_b_ids)
	for i in range(maxi(count_a, count_b)):
		if i < count_a:
			var player_slot: int = int(team_a_position_by_id.get(String(team_a_ids[i]), auto_slots_a[i]))
			units.append(
				make_unit(team_a_ids[i], 0, player_slot, GameData.TEAM_SIZE_MAX if not team_a_position_by_id.is_empty() else count_a)
			)

		if i < count_b:
			units.append(
				make_unit(team_b_ids[i], 1, int(auto_slots_b[i]), count_b)
			)

	BattleRules.setup(self)
	apply_start_passives()
	BattleRules.after_passives(self)

	for u in units:
		refresh_unit(u)

	add_log("Trận đấu sắp bắt đầu...")
	return true


## Chờ `seconds` giây theo thời gian trận; trả về ngay trong chế độ tức thì.
func _pause(seconds: float) -> void:
	if instant:
		return
	await get_tree().create_timer(seconds).timeout


## Chọn ngẫu nhiên một phần tử bằng bộ sinh số của trận.
func _pick(list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]


## Trận này có trao thưởng / ghi kết quả vào GameState không.
func _awards_rewards() -> bool:
	return battle_context.has("team_a") and not _is_training() and not simulating


## Sau khi "Bỏ qua" chạy xong: đưa hình ảnh về đúng trạng thái cuối trận, vì các
## hoạt ảnh và hiệu ứng (kể cả hoạt ảnh ngã xuống) đã bị bỏ qua.
func _finish_instant_skip() -> void:
	if not instant or simulating:
		return
	Engine.time_scale = float(game_speed)
	hit_stop_active = false
	if ulti_cutin_layer != null:
		ulti_cutin_layer.visible = false
	if marco_ult_backdrop != null:
		marco_ult_backdrop.visible = false
	for u in units:
		for tween_key in ["hit_recoil_tween", "strike_tween", "death_tween"]:
			var tween = u.get(tween_key)
			if tween is Tween and tween.is_valid():
				tween.kill()
		var node: Node2D = u["node"]
		node.position = u["home"]
		node.rotation = 0.0
		node.scale = Vector2.ONE
		node.modulate.a = 1.0
		node.z_index = 1 if node.position.y > 400.0 else 0
		node.visible = bool(u["alive"])
		if u["body"] is Node2D:
			u["body"].position = u["body_base"]
		refresh_unit(u)


## Kết quả gọn của trận (dùng cho BattleSimulator và test).
func simulation_result() -> Dictionary:
	var unit_results: Array = []
	for u in units:
		unit_results.append({
			"id": u["id"], "team": int(u["team"]), "slot": int(u["slot"]),
			"alive": bool(u["alive"]), "hp": int(u["hp"]), "max_hp": int(u["max_hp"]),
			"damage_dealt": int(u["combat_stats"].get("damage_dealt", 0)),
			"healing": int(u["combat_stats"].get("healing", 0)),
			"damage_taken": int(u["combat_stats"].get("damage_taken", 0)),
		})
	return {
		"seed": battle_seed,
		"finished": winner_team != -1,
		"winner": winner_team,
		"rounds": rounds_played,
		"units": unit_results,
		"log": battle_log,
	}

# ======================================================================
#  GIAO DIỆN
# ======================================================================
func build_background() -> void:
	var bg = ColorRect.new()
	bg.size = Vector2(1152, 648)
	bg.color = Color(0.12, 0.13, 0.18)
	bg.z_index = -100
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var battlefield_data := preload("res://scripts/data/battlefield_data.gd")
	var bg_path := String(battlefield_data.path_for(battle_context))
	var bg_tex: Texture2D = null
	if ResourceLoader.exists(bg_path):
		bg_tex = load(bg_path) as Texture2D
	if bg_tex == null and bg_path != BACKGROUND_PATH and ResourceLoader.exists(BACKGROUND_PATH):
		bg_path = BACKGROUND_PATH
		bg_tex = load(BACKGROUND_PATH) as Texture2D

	var marineford_overlay := get_node_or_null("Sprite2D") as Sprite2D
	if marineford_overlay != null:
		marineford_overlay.visible = (bg_path == BACKGROUND_PATH)

	if bg_tex != null:
		var pic = TextureRect.new()
		pic.texture = bg_tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.size = Vector2(1152, 648)
		pic.z_index = -99
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
	else:
		var line = ColorRect.new()
		line.size = Vector2(4, 648)
		line.position = Vector2(574, 0)
		line.color = Color(0.25, 0.27, 0.35)
		add_child(line)
		push_warning("Không tìm thấy background.jpg")


func build_ui() -> void:
	var title_text := ("HUẤN LUYỆN %d vs %d" if _is_training() else "AUTO BATTLE %d vs %d") % [
		battle_context.get("team_a", team_a_ids).size(),
		battle_context.get("team_b", team_b_ids).size()
	]
	match String(battle_context.get("mode", "")):
		"campaign":
			var stage_info := VoyageData.stage(int(battle_context.get("stage", 1)))
			if not stage_info.is_empty():
				title_text = "ẢI %s · %s" % [stage_info["label"], VoyageData.chapter(int(stage_info["chapter"]))["name"]]
		"tower":
			title_text = "NGỤC · TẦNG %d" % int(battle_context.get("stage", 1))
		"exam":
			title_text = "KỲ THI · %s" % String(ExamData.TIERS[int(battle_context.get("exam_tier", 1)) - 1]["name"])
		"logpose":
			title_text = "LOG POSE · %d/%d" % [int(battle_context.get("stage", 1)), LogPoseData.BATTLES]
		"event_boss":
			title_text = "SĂN BOSS · %s" % String(battle_context.get("event_boss_name", "THỦ LĨNH"))
		"arena":
			title_text = "ĐẤU TRƯỜNG · %s" % String(battle_context.get("arena_opponent_name", "ĐỐI THỦ"))
	_build_rules_label()
	if not simulating:
		# Đội hình lấy từ pending_battle vì build_ui chạy trước setup_battle.
		if battle_context.has("team_a"):
			team_a_ids = battle_context["team_a"].duplicate()
			team_b_ids = battle_context["team_b"].duplicate()
		var has_rules: bool = not BattleRules.weather(self).is_empty() or not BattleRules.boss_rule(self).is_empty()
		hud = BATTLE_HUD.new()
		add_child(hud)
		var leader_name := String(GameData.CHARACTERS.get(String(team_b_ids[0]), {}).get("name", "Đối thủ"))
		hud.setup(self, title_text, String(battle_context.get("arena_opponent_name", "Hình nộm" if _is_training() else "Băng " + leader_name)),
			"Thủ lĩnh" if String(battle_context.get("boss_rule", "")) != "" else "Đối thủ", has_rules)

	log_label = Label.new()
	# Nhật ký chữ chỉ hiện khi huấn luyện; trận thường đã có tên chiêu và số bay.
	log_label.visible = _is_training()
	log_label.position = Vector2(432, 520)
	log_label.size = Vector2(288, 70)
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 13)
	log_label.add_theme_constant_override("outline_size", 5)
	add_child(log_label)

	result_label = Label.new()
	result_label.position = Vector2(340, 250)
	result_label.add_theme_font_size_override("font_size", 56)
	result_label.add_theme_constant_override("outline_size", 10)
	result_label.z_index = 30
	result_label.visible = false
	add_child(result_label)

	restart_button = HakiUI.button("Chơi lại", "orange", Vector2(160, 48), 16)
	restart_button.size = Vector2(160, 48)
	restart_button.position = Vector2(496, 380)
	restart_button.z_index = 30
	restart_button.visible = false
	restart_button.pressed.connect(_restart_battle)
	add_child(restart_button)

	# Bốn nút nằm giữa mép dưới, nhường thanh trên cho HP hai đội.
	stats_button = HakiUI.button("THỐNG KÊ", "blue", Vector2(78, 32), 11)
	stats_button.size = Vector2(78, 32)
	stats_button.position = Vector2(407, 610)
	stats_button.z_index = 30
	stats_button.visible = true
	stats_button.pressed.connect(toggle_combat_stats)
	add_child(stats_button)

	speed_button = HakiUI.button("TỐC ĐỘ x%d" % game_speed, "orange", Vector2(78, 32), 11)
	speed_button.size = Vector2(78, 32)
	speed_button.position = Vector2(653, 610)
	speed_button.z_index = 30
	speed_button.pressed.connect(on_speed_pressed)
	add_child(speed_button)

	var formation_button := HakiUI.button("BỐ TRẬN", "blue", Vector2(78, 32), 11)
	formation_button.size = Vector2(78, 32)
	formation_button.position = Vector2(495, 610)
	formation_button.z_index = 30
	formation_button.pressed.connect(_open_formation)
	add_child(formation_button)

	if _is_training():
		var leave_button := HakiUI.button("KẾT THÚC", "red", Vector2(78, 32), 11)
		leave_button.size = Vector2(78, 32)
		leave_button.position = Vector2(574, 610)
		leave_button.z_index = 30
		leave_button.pressed.connect(_leave_training)
		add_child(leave_button)
	else:
		skip_button = HakiUI.button("BỎ QUA", "green", Vector2(78, 32), 11)
		skip_button.size = Vector2(78, 32)
		skip_button.position = Vector2(574, 610)
		skip_button.z_index = 30
		skip_button.pressed.connect(_skip_battle)
		add_child(skip_button)


## Dòng nhắc thời tiết và luật boss đang áp dụng (BattleRules); trận thường không có gì để hiện.
func _build_rules_label() -> void:
	if simulating:
		return
	var lines: Array[String] = []
	var names: Array[String] = []
	for rule in [BattleRules.weather(self), BattleRules.boss_rule(self)]:
		if not rule.is_empty():
			names.append(String(rule["name"]))
			lines.append("%s · %s" % [rule["name"], rule["description"]])
	if lines.is_empty():
		return
	var rules_box := HakiUI.inset(5.0, Color(0.12, 0.06, 0.03, 0.78))
	rules_box.position = Vector2(176, 90)
	rules_box.custom_minimum_size = Vector2(800, 0)
	rules_box.size = Vector2(800, 28)
	rules_box.z_index = 19
	var rules_label := HakiUI.wrapped("\n".join(lines), 13, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	rules_box.add_child(rules_label)
	add_child(rules_box)
	# Đọc xong thì thu về tên luật để không che đầu nhân vật hàng trên; di chuột vào xem lại đầy đủ.
	var chip := HakiUI.inset(3.0, Color(0.12, 0.06, 0.03, 0.78))
	chip.add_child(HakiUI.text("  ".join(names.map(func(n): return "◆ " + n)), 12, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	chip.tooltip_text = "\\n".join(lines)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.position = Vector2(436, 90)
	chip.custom_minimum_size = Vector2(280, 0)
	chip.z_index = 19
	chip.modulate.a = 0.0
	add_child(chip)
	var fold := rules_box.create_tween()
	fold.tween_interval(5.0)
	fold.tween_property(rules_box, "modulate:a", 0.0, 0.3)
	fold.parallel().tween_property(chip, "modulate:a", 1.0, 0.3)
	fold.tween_callback(rules_box.hide)


var game_speed: int = 1   # toc do nguoi choi chon (1..3), khong bi hit-stop lam sai lech

func on_speed_pressed() -> void:
	if skip_mode:
		return
	game_speed = game_speed % 3 + 1
	# Dang hit-stop thi de hit-stop tu khoi phuc ve game_speed khi xong
	if not hit_stop_active:
		Engine.time_scale = float(game_speed)
	speed_button.text = "TỐC ĐỘ x%d" % game_speed


func _skip_battle() -> void:
	if skip_mode or battle_over:
		return
	skip_mode = true
	skip_button.disabled = true
	skip_button.text = "ĐANG TUA…"
	skip_button.add_theme_stylebox_override("disabled", UIKit.style(Color("285b3c"), 8, Color("82c991"), 1, 4.0))
	speed_button.disabled = true
	add_log("Đang mô phỏng nhanh trận đấu…")
	# Phần còn lại của trận chạy tức thì. Hoạt ảnh đang dở (nếu có) được tua nhanh để kết thúc ngay.
	instant = true
	Engine.time_scale = 20.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func add_log(text: String) -> void:
	battle_log.append(text)
	log_lines.append(text)
	if log_lines.size() > 3:
		log_lines.pop_front()
	log_label.text = "\n".join(log_lines)


func toggle_combat_stats() -> void:
	if stats_layer != null and is_instance_valid(stats_layer):
		stats_layer.queue_free()
		stats_layer = null
		return
	show_combat_stats()


func show_combat_stats() -> void:
	if simulating:
		return
	stats_layer = CanvasLayer.new()
	stats_layer.layer = 100
	add_child(stats_layer)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stats_layer.add_child(overlay)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.01, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var panel := HakiUI.panel("wood_panel")
	panel.position = Vector2(146.0, 50.0)
	panel.size = Vector2(860.0, 548.0)
	overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)

	content.add_child(HakiUI.text("THỐNG KÊ TRẬN ĐẤU", 23, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(HakiUI.wrapped("Sát thương tính theo HP thực mất (không gồm sát thương bị khiên hấp thụ). Hồi phục tính lượng HP thực nhận.", 12, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	var table_box := HakiUI.inset(10.0)
	table_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(table_box)
	var table_col := VBoxContainer.new()
	table_col.add_theme_constant_override("separation", 5)
	table_box.add_child(table_col)

	var header := HBoxContainer.new()
	table_col.add_child(header)
	header.add_child(_combat_stat_cell("NHÂN VẬT", 245.0, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, true))
	header.add_child(_combat_stat_cell("GÂY RA", 150.0, Color("ffb1a7"), HORIZONTAL_ALIGNMENT_RIGHT, true))
	header.add_child(_combat_stat_cell("HỒI PHỤC", 150.0, HakiUI.GREEN, HORIZONTAL_ALIGNMENT_RIGHT, true))
	header.add_child(_combat_stat_cell("SÁT THƯƠNG NHẬN", 170.0, Color("e0c7ff"), HORIZONTAL_ALIGNMENT_RIGHT, true))

	var separator := HSeparator.new()
	table_col.add_child(separator)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	table_col.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	scroll.add_child(rows)

	for team_id in [0, 1]:
		var team_title := HakiUI.text("ĐỘI %s" % ("A · TRÁI" if team_id == 0 else "B · PHẢI"), 15, Color("76d9f5") if team_id == 0 else Color("ff9b91"))
		rows.add_child(team_title)
		for unit in units:
			if int(unit["team"]) != team_id:
				continue
			var stats: Dictionary = unit.get("combat_stats", {})
			var row := HBoxContainer.new()
			rows.add_child(row)
			var state_suffix := " · Gục" if not bool(unit["alive"]) else ""
			row.add_child(_combat_stat_cell(String(unit["name"]) + state_suffix, 245.0, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_LEFT))
			row.add_child(_combat_stat_cell(_format_combat_number(int(stats.get("damage_dealt", 0))), 150.0, Color("ffd0c8"), HORIZONTAL_ALIGNMENT_RIGHT))
			var heal_text := _format_combat_number(int(stats.get("healing", 0))) if (is_draft(unit) or unit_has_healing_skill(unit)) else "—"
			row.add_child(_combat_stat_cell(heal_text, 150.0, Color("c8f5d4"), HORIZONTAL_ALIGNMENT_RIGHT))
			row.add_child(_combat_stat_cell(_format_combat_number(int(stats.get("damage_taken", 0))), 170.0, Color("ddcaff"), HORIZONTAL_ALIGNMENT_RIGHT))

	var close_button := HakiUI.button("ĐÓNG", "orange", Vector2(160, 44), 16)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(toggle_combat_stats)
	content.add_child(close_button)


func _combat_stat_cell(text_value: String, width: float, color: Color, alignment: HorizontalAlignment, bold: bool = false) -> Label:
	var cell := Label.new()
	cell.text = text_value
	cell.custom_minimum_size.x = width
	cell.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cell.horizontal_alignment = alignment
	cell.add_theme_font_size_override("font_size", 14 if not bold else 13)
	cell.add_theme_color_override("font_color", color)
	if bold:
		cell.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.5))
		cell.add_theme_constant_override("shadow_offset_x", 1)
		cell.add_theme_constant_override("shadow_offset_y", 1)
	return cell


func _format_combat_number(value: int) -> String:
	var digits := str(maxi(0, value))
	var formatted := ""
	for i in range(digits.length()):
		if i > 0 and (digits.length() - i) % 3 == 0:
			formatted += ","
		formatted += digits.substr(i, 1)
	return formatted


func show_banner(u: Dictionary, sk: Dictionary, is_ult: bool) -> void:
	if instant or simulating:
		return
	var audio := _audio()
	if audio != null:
		audio.call("play_sfx", "ult" if is_ult else "skill")
		if is_ult:
			audio.call("play_sfx", "ult_boom")
	# Chiêu cuối đã có tên trong khung cắt chéo (play_ultimate_cutin).
	if hud != null and not is_ult:
		hud.show_skill(String(sk["name"]), int(u["team"]))


var float_recent: Array = []   # chữ bay vừa hiện: [{pos, ms}]

func float_text(pos: Vector2, text: String, color: Color, size: int = 24) -> void:
	if instant or simulating:
		return
	var audio := _audio()
	if audio != null:
		if text.begins_with("+"):
			audio.call("play_sfx", "heal")
		elif text.begins_with("Khiên"):
			audio.call("play_sfx", "shield")
		elif text.contains("CRIT") or (text.begins_with("-") and text.ends_with("!")):
			audio.call("play_sfx", "crit")
		elif text.begins_with("-"):
			audio.call("play_sfx", "hit")
		elif text == "GỤC!" or text == "K.O.":
			audio.call("play_sfx", "ko")
	# Số hiện sát nhau trong cùng khoảnh khắc thì xếp chồng lên, không đè chữ.
	var now := Time.get_ticks_msec()
	float_recent = float_recent.filter(func(entry): return now - int(entry["ms"]) < 420)
	for _try in 5:
		if not float_recent.any(func(entry): return absf(entry["pos"].x - pos.x) < 95.0 and absf(entry["pos"].y - pos.y) < 24.0):
			break
		pos.y -= 25.0
	float_recent.append({"pos": pos, "ms": now})
	var lbl = Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_override("font", HakiUI.display_font())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_constant_override("outline_size", 7)
	lbl.add_theme_color_override("font_outline_color", Color("1c0b04"))
	lbl.modulate = color
	lbl.z_index = 10
	add_child(lbl)
	var tw = create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 45, 0.8)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(lbl.queue_free)

func show_slash(a: Dictionary, dir: int, crit: bool) -> void:
	if instant:
		return
	var slash = Line2D.new()

	slash.width = 9.0 if crit else 5.0
	slash.default_color = Color(1, 0.85, 0.1) if crit else Color.WHITE
	slash.begin_cap_mode = Line2D.LINE_CAP_ROUND
	slash.end_cap_mode = Line2D.LINE_CAP_ROUND
	slash.z_index = 15

	var h = float(a["h"])

	slash.points = PackedVector2Array([
		Vector2(-35 * dir, -h * 0.35),
		Vector2(10 * dir, -h * 0.85),
		Vector2(40 * dir, -h * 0.45)
	])

	a["node"].add_child(slash)

	var tw = create_tween()
	tw.tween_property(slash, "modulate:a", 0.0, 0.2)
	tw.tween_callback(slash.queue_free)
	
func start_hit_recoil(t: Dictionary, dir: int, crit: bool) -> void:
	if instant:
		return
	if not t["alive"]:
		return

	var root: Node2D = t["node"] as Node2D
	var body: CanvasItem = t["body"] as CanvasItem

	if root == null or body == null:
		return

	# Hủy phản ứng cũ nếu đang nhận nhiều hit
	var old_recoil = t.get("hit_recoil_tween", null)
	if old_recoil is Tween and old_recoil.is_running():
		old_recoil.kill()

	var old_flash = t.get("hit_flash_tween", null)
	if old_flash is Tween and old_flash.is_running():
		old_flash.kill()

	# Không đẩy vị trí gốc khi nhân vật đang tung chiêu
	# hoặc đã rời đội hình.
	var home: Vector2 = t["home"]
	var can_recoil: bool = (
		root.position.distance_to(home) < 45.0
		and not bool(t.get("casting_animation", false))
	)

	# 1. Giật lùi theo hướng đòn đánh
	if can_recoil:
		var distance: float = 42.0 if crit else 26.0
		var recoil_x: float = home.x + float(dir) * distance
		var rebound_x: float = home.x - float(dir) * 4.0

		var recoil_tw: Tween = create_tween()
		t["hit_recoil_tween"] = recoil_tw

		# Bị đẩy ra sau
		recoil_tw.tween_property(
			root, "position:x", recoil_x,
			0.085 if crit else 0.065
		).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

		# Bật ngược lại một chút
		recoil_tw.tween_property(
			root, "position:x", rebound_x, 0.09
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		# Trở về vị trí đội hình
		recoil_tw.tween_property(
			root, "position:x", home.x, 0.12
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	else:
		t["hit_recoil_tween"] = null

	# 2. Nhấp nháy khi nhận sát thương
	var flash_tw: Tween = create_tween()
	t["hit_flash_tween"] = flash_tw

	body.modulate = Color(1.0, 0.30, 0.30)

	flash_tw.tween_property(
		body, "modulate", Color.WHITE, 0.14
	)

	# 3. Critical có thêm một lần lóe vàng
	if crit:
		flash_tw.tween_property(
			body,
			"modulate",
			Color(1.0, 0.85, 0.35),
			0.045
		)

		flash_tw.tween_property(
			body, "modulate", Color.WHITE, 0.11
	)



func popup_pos(u: Dictionary) -> Vector2:
	return u["node"].position + Vector2(randf_range(-35, 35) - 10, -float(u["h"]) - 15)


func spawn_burst(pos: Vector2, color: Color, radius: float) -> void:
	if instant:
		return
	var b = Burst.new()
	b.position = pos
	b.tint = color
	b.z_index = 5
	add_child(b)
	var tw = create_tween().set_parallel(true)
	tw.tween_property(b, "radius", radius, 0.35)
	tw.tween_property(b, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(b.queue_free)


func burst_on(u: Dictionary, color: Color, radius: float = 60.0) -> void:
	if instant:
		return
	spawn_burst(u["node"].position + Vector2(0, -float(u["h"]) * 0.5), color, radius)


func flash(u: Dictionary, color: Color = Color(1, 0.4, 0.4)) -> void:
	if instant:
		return
	u["body"].modulate = color
	var tw = create_tween()
	tw.tween_property(u["body"], "modulate", Color.WHITE, 0.25)


func shake(u: Dictionary) -> void:
	if instant:
		return
	var base: Vector2 = u["body_base"]
	var tw = create_tween()
	tw.tween_property(u["body"], "position:x", base.x + 10, 0.04)
	tw.tween_property(u["body"], "position:x", base.x - 10, 0.04)
	tw.tween_property(u["body"], "position:x", base.x, 0.04)


# ======================================================================
#  TẠO NHÂN VẬT
# ======================================================================

func battle_display_height(id: String) -> float:
	if id == "training_dummy":
		return 145.0
	return minf(GameData.character_display_height(id) * BATTLE_ART_SCALE, BATTLE_ART_MAX_HEIGHT)

func make_visual(id: String, d: Dictionary, team: int) -> CanvasItem:
	if id == "training_dummy":
		return make_training_dummy_visual()
	var sprite: AnimatedSprite2D = CHARACTER_ANIMATIONS.create_sprite(
		id,
		battle_display_height(id),
		team
	)
	if sprite != null:
		return sprite
	# Fallback artwork is used only when an animation library is missing.
	var art_path: String = "res://assets/characters_static/%s.png" % id
	if ResourceLoader.exists(art_path):
		var texture := load(art_path) as Texture2D
		if texture != null:
			var still := Sprite2D.new()
			still.name = "StaticCharacterArt_" + id
			still.texture = texture
			still.centered = false
			still.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			still.flip_h = team == 1
			var image_scale: float = battle_display_height(id) / texture.get_height()
			still.scale = Vector2.ONE * image_scale
			still.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
			return still
	# Missing art remains readable as a silhouette placeholder.
	var placeholder := Polygon2D.new()
	placeholder.polygon = PackedVector2Array([
		Vector2(-19, -88), Vector2(19, -88), Vector2(29, -54), Vector2(20, -15),
		Vector2(34, 0), Vector2(22, 5), Vector2(9, -3), Vector2(4, 0),
		Vector2(12, 38), Vector2(7, 48), Vector2(-7, 48), Vector2(-12, 38),
		Vector2(-4, 0), Vector2(-9, -3), Vector2(-22, 5), Vector2(-34, 0),
		Vector2(-20, -15), Vector2(-29, -54),
	])
	placeholder.color = Color(d.get("color", Color("8fa4c8")))
	return placeholder


func make_training_dummy_visual() -> Node2D:
	var dummy := Node2D.new()
	var shadow := Polygon2D.new()
	var shadow_points := PackedVector2Array()
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		shadow_points.append(Vector2(cos(angle) * 38.0, sin(angle) * 7.0 + 2.0))
	shadow.polygon = shadow_points
	shadow.color = Color(0.02, 0.02, 0.04, 0.55)
	dummy.add_child(shadow)
	var post := Polygon2D.new()
	post.polygon = PackedVector2Array([Vector2(-5, -64), Vector2(5, -64), Vector2(7, 0), Vector2(-7, 0)])
	post.color = Color("62452f")
	dummy.add_child(post)
	var torso := Polygon2D.new()
	torso.polygon = PackedVector2Array([Vector2(-24, -120), Vector2(24, -120), Vector2(30, -65), Vector2(20, -47), Vector2(-20, -47), Vector2(-30, -65)])
	torso.color = Color("b77a3b")
	dummy.add_child(torso)
	var head := Polygon2D.new()
	var head_points := PackedVector2Array()
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		head_points.append(Vector2(cos(angle) * 18.0, sin(angle) * 16.0) + Vector2(0, -137))
	head.polygon = head_points
	head.color = Color("c58e4c")
	dummy.add_child(head)
	var arms := Line2D.new()
	arms.points = PackedVector2Array([Vector2(-43, -107), Vector2(0, -94), Vector2(43, -107)])
	arms.width = 12.0
	arms.default_color = Color("936136")
	dummy.add_child(arms)
	for direction in [-1.0, 1.0]:
		var band := Line2D.new()
		band.points = PackedVector2Array([Vector2(-22, -111 if direction < 0.0 else -57), Vector2(22, -57 if direction < 0.0 else -111)])
		band.width = 5.0
		band.default_color = Color("e0b56a")
		dummy.add_child(band)
	return dummy


func initialize_character_roster() -> void:
	roster.clear()
	draft_kits.clear()
	for raw_id in battle_context.get("draft_kits", []):
		draft_kits[String(raw_id)] = true
	for id in GameData.CHARACTERS:
		var draft_path := "res://data/characters_draft/%s.tres" % id
		if draft_kits.has(id) and ResourceLoader.exists(draft_path):
			var data: CharacterData = load(draft_path) as CharacterData
			if data != null:
				roster[id] = {
					"name": data.display_name,
					"tier": data.tier,
					"battle_role": data.battle_role,
					"hp": data.hp, "atk": data.atk, "mag": data.mag, "def": data.def,
					"spd": data.spd, "crit": data.crit, "crit_dmg": data.crit_dmg,
					"accuracy": data.accuracy, "evasion": data.evasion, "effect_res": data.effect_res,
					"main": data.main_stat(),
					"h": GameData.character_display_height(id),
					"color": data.battle_color, "faces_right": data.faces_right, "pixel": data.pixel,
					"skills": data.skills.duplicate(true),
				}
				continue
		roster[id] = GameData.battle_definition(id)
	# Nhân vật chỉ tồn tại ở bản nháp (chưa có trong GameData.CHARACTERS).
	for raw_id in draft_kits.keys():
		var did := String(raw_id)
		if roster.has(did):
			continue
		var draft_path := "res://data/characters_draft/%s.tres" % did
		if ResourceLoader.exists(draft_path):
			var data: CharacterData = load(draft_path) as CharacterData
			if data != null:
				roster[did] = {
					"name": data.display_name,
					"tier": data.tier,
					"battle_role": data.battle_role,
					"hp": data.hp, "atk": data.atk, "mag": data.mag, "def": data.def,
					"spd": data.spd, "crit": data.crit, "crit_dmg": data.crit_dmg,
					"accuracy": data.accuracy, "evasion": data.evasion, "effect_res": data.effect_res,
					"main": data.main_stat(),
					"cp_role": data.cp_role,
					"h": 150.0,
					"color": data.battle_color, "faces_right": data.faces_right, "pixel": data.pixel,
					"skills": data.skills.duplicate(true),
				}
	roster["training_dummy"] = {
		"name": "Hình nộm", "hp": 250000, "atk": 0, "mag": 0, "def": 0,
		"spd": 1, "main": "atk", "crit": 0.0, "crit_dmg": 1.0,
		"accuracy": 1.0, "evasion": 0.0, "effect_res": 0.0, "h": 150.0,
		"color": Color("b77a3b"), "faces_right": true, "pixel": true, "skills": {},
	}


func formation_position(team: int, slot: int, team_size: int) -> Vector2:
	if team_size > 3:
		var column: int = floori(float(slot) / 3.0)
		var row: int = slot % 3
		var left_x := [105.0, 345.0]
		var row_y := [262.0, 422.0, 582.0]
		var x: float = float(left_x[column])
		if team == 1:
			x = ARENA_WIDTH - x
		var y: float = float(row_y[row])
		return Vector2(x, y)
	var x_positions := PackedFloat32Array()
	match team_size:
		1:
			x_positions = PackedFloat32Array([286.0])
		2:
			x_positions = PackedFloat32Array([190.0, 382.0])
		3:
			x_positions = PackedFloat32Array([100.0, 280.0, 460.0])
	var x: float = float(x_positions[slot])
	if team == 1:
		x = ARENA_WIDTH - x
	return Vector2(x, 455.0)

## Lực chiến lúc vào trận, dùng để phân thứ tự khi hòa SPD. Gọi trước nội tại và buff.
## Nhân vật của người chơi (player_stats): đúng con số hiển thị ngoài trận, gồm cấp, sao, trang bị, cổ vũ, tàu.
## Còn lại: tính trên chỉ số của u, đã nhân hệ số địch.
func entry_combat_power(id: String, u: Dictionary, player_stats: bool) -> int:
	if player_stats and not draft_kits.has(id) and GameData.BASE_STATS.has(id):
		return GameState.calcCharacterCP(id)
	# Không truyền "id", nếu không calcCharacterCP sẽ lấy chỉ số của người chơi cho địch.
	var source: Dictionary = {"role": String(u.get("cp_role", GameData.CHARACTERS.get(id, {}).get("cp_role", "DPS")))}
	for stat in ["hp", "atk", "mag", "def", "spd", "crit", "crit_dmg", "evasion"]:
		source[stat] = u.get(stat, 0.0)
	return GameState.calcCharacterCP(source)


func make_unit(id: String, team: int, slot: int, team_size: int) -> Dictionary:
	var d = roster[id]
	var u = d.duplicate()
	if id == "training_dummy":
		u["name"] = "Hình nộm %d" % (slot + 1)
	# [META] Cộng chỉ số theo số sao (chỉ đội người chơi, chỉ khi vào trận từ sảnh)
	var player_stats: bool = team == 0 and battle_context.has("team_a") and not bool(battle_context.get("base_stats", false))
	if player_stats:
		var bonus: Dictionary = GameState.character_flat_bonus(id)
		var percent_bonus: Dictionary = GameState.character_percent_bonus(id)
		var support_bonus: Dictionary = GameState.team_stat_bonus()
		for k in ["hp", "atk", "mag", "def"]:
			u[k] = int(round((float(d[k]) + float(bonus.get(k, 0))) * (1.0 + float(percent_bonus.get(k, 0.0))))) + int(support_bonus.get(k, 0))
		var secondary_flat: Dictionary = GameState.character_secondary_flat_bonus(id)
		u["crit"] = clampf(float(u["crit"]) * (1.0 + float(percent_bonus.get("crit", 0.0))) + float(secondary_flat.get("crit", 0.0)), 0.0, 1.0)
		u["crit_dmg"] = float(u["crit_dmg"]) * (1.0 + float(percent_bonus.get("crit_dmg", 0.0))) + float(secondary_flat.get("crit_dmg", 0.0))
		for stat in ["spd", "accuracy", "evasion", "effect_res"]:
			u[stat] = float(u.get(stat, 0.0)) + float(secondary_flat.get(stat, 0.0))
		u["evasion"] = clampf(float(u["evasion"]), 0.0, float(GameData.CHARACTER_CP_CONFIG["evasion_cap"]))
	elif team == 1 and battle_context.has("enemy_scale"):
		var enemy_scale: float = float(battle_context.get("enemy_scale", 1.0))
		for k in ["hp", "atk", "mag", "def"]:
			u[k] = int(round(float(d[k]) * enemy_scale))
	u["h"] = battle_display_height(id)
	u["id"] = id
	u["is_draft"] = draft_kits.has(id) or GameData.uses_new_rules(id)
	u["entry_cp"] = entry_combat_power(id, u, player_stats)
	u["uid"] = next_uid
	next_uid += 1
	u["team"] = team
	u["slot"] = slot
	u["max_hp"] = u["hp"]
	u["alive"] = true
	u["combat_stats"] = {"damage_dealt": 0, "healing": 0, "damage_taken": 0}
	u["fx"] = []
	u["stacks"] = {}
	if legacy(u, "zoro"):
		u["stacks"]["ashura"] = 1
	u["saved_once"] = false
	u["whitebeard_saved"] = false
	u["whitebeard_thresholds"] = []
	u["reiju_energy_this_round"] = 0
	u["sea_oath_last_round"] = -1
	u["last_law_shield_round"] = -1
	u["guard_last_round"] = -1
	u["chill_stacks"] = 0
	u["chill_immune_turns"] = 0
	u["acted_this_round"] = false
	u["venom_core_triggers_round"] = 0
	u["shield"] = 0
	u["shield_layers"] = []
	u["kaido_counter_ready"] = false
	u["kaido_passive_fx"] = null
	u["kaido_guard_fx"] = null
	u["kaido_burn_fx"] = null
	u["energy"] = 0
	u["cd"] = {"s1": 0, "s2": 2}
	u["extra_turn"] = false
	u["repeat_ult"] = false
	u["ult_repeated"] = false
	u["next_bonus"] = 0.0
	u["passive_count"] = 0
	u["phoenix_flames"] = 0
	u["revive_used"] = false
	u["low_flag"] = false
	u["casting_animation"] = false
	u["hit_recoil_tween"] = null
	u["strike_tween"] = null

	var root = Node2D.new()
	root.position = formation_position(team, slot, team_size)
	root.z_index = 1 if root.position.y > 400.0 else 0
	add_child(root)

	# Mô phỏng không cần hình: dùng node rỗng để không phải nạp hoạt ảnh.
	var body = Node2D.new() if simulating else make_visual(id, u, team)
	root.add_child(body)

	var name_label = Label.new()
	# "Chopper · Monster Point" → "Chopper": tên dạng dài sẽ tràn mép màn hình.
	name_label.text = String(u["name"]).get_slice(" · ", 0)
	name_label.size = Vector2(140, 18)
	name_label.position = Vector2(-70, -18)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", HakiUI.CREAM)
	name_label.add_theme_constant_override("outline_size", 5)
	name_label.z_index = 5
	root.add_child(name_label)

	var bar_bg = ColorRect.new()
	bar_bg.size = Vector2(BAR_W, 8)
	bar_bg.position = Vector2(-BAR_W / 2, 6)
	bar_bg.color = Color(0.2, 0.2, 0.2)
	bar_bg.z_index = 5
	root.add_child(bar_bg)

	var bar = ColorRect.new()
	bar.size = Vector2(BAR_W, 8)
	bar.position = bar_bg.position
	bar.color = Color(0.3, 0.9, 0.3)
	bar.z_index = 5
	root.add_child(bar)

	var shield_bar = ColorRect.new()
	shield_bar.size = Vector2(0, 3)
	shield_bar.position = Vector2(-BAR_W / 2, 2)
	shield_bar.color = Color(0.6, 0.85, 1.0)
	shield_bar.z_index = 5
	root.add_child(shield_bar)

	var energy_bar = ColorRect.new()
	energy_bar.size = Vector2(0, 4)
	energy_bar.position = Vector2(-BAR_W / 2, 16)
	energy_bar.color = Color(1.0, 0.8, 0.2)
	energy_bar.z_index = 5
	root.add_child(energy_bar)

	var status_label = Label.new()
	status_label.visible = false
	root.add_child(status_label)

	var status_box: HBoxContainer = null
	if not simulating:
		status_box = HBoxContainer.new()
		status_box.position = Vector2(-68, 22)
		status_box.size = Vector2(136, 20)
		status_box.alignment = BoxContainer.ALIGNMENT_CENTER
		status_box.add_theme_constant_override("separation", 3)
		status_box.z_index = 6
		root.add_child(status_box)

	u["node"] = root
	u["body"] = body
	u["body_base"] = body.position
	u["bar"] = bar
	u["shield_bar"] = shield_bar
	u["energy_bar"] = energy_bar
	u["status_label"] = status_label
	u["status_box"] = status_box
	u["_status_sig"] = ""
	u["home"] = root.position
	u["redirect_counts"] = {}
	u["store"] = 0
	u["store_pct"] = 0.0
	u["store_cap_pct"] = 0.0
	if id == "kaido":
		attach_kaido_aura(u, "kaido_passive", 6)
	kit(u).setup_unit(self, u)
	return u


func refresh_unit(u: Dictionary) -> void:
	u["bar"].size.x = BAR_W * float(u["hp"]) / float(u["max_hp"])
	u["shield_bar"].size.x = BAR_W * minf(1.0, float(u["shield"]) / float(u["max_hp"]))
	u["energy_bar"].size.x = BAR_W * float(u["energy"]) / 100.0
	if simulating:
		return
	var box: HBoxContainer = u.get("status_box")
	if not is_instance_valid(box):
		return
	if not u["alive"]:
		if String(u.get("_status_sig", "")) != "":
			u["_status_sig"] = ""
			for child in box.get_children():
				box.remove_child(child)
				child.queue_free()
		return
	var entries := _collect_status_entries(u)
	var sig_parts: Array[String] = []
	for e in entries:
		sig_parts.append("%s|%s|%s" % [e["icon"], e["count"], e["tip"]])
	var sig := ";".join(sig_parts)
	if sig == String(u.get("_status_sig", "")):
		return
	u["_status_sig"] = sig
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var shown := mini(entries.size(), 5)
	for i in range(shown):
		box.add_child(_make_status_badge(entries[i]))
	if entries.size() > 5:
		var extra_tips: Array[String] = []
		for i in range(5, entries.size()):
			extra_tips.append(String(entries[i]["tip"]))
		var more := PanelContainer.new()
		more.custom_minimum_size = Vector2(22, 18)
		more.mouse_filter = Control.MOUSE_FILTER_PASS
		more.tooltip_text = "\n".join(extra_tips)
		more.add_theme_stylebox_override("panel", UIKit.style(Color("2b190d", 0.9), 4, HakiUI.GOLD, 1, 1.0))
		more.add_child(HakiUI.text("+%d" % (entries.size() - 5), 10, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(more)


func _collect_status_entries(u: Dictionary) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for f in u["fx"]:
		if f.get("hidden", false):
			continue
		var t := String(f.get("t", ""))
		var label := String(f.get("label", t))
		var icon := "up"
		var tint := HakiUI.GREEN
		var count := ""
		if t == "poison":
			icon = "effect_res"
			tint = Color("6ce85a")
			count = str(int(f.get("stacks", 1)))
			label = "Độc ×%s" % count
		elif t in ["burn", "magma_scorch"]:
			icon = "rage"
			tint = Color("ff8238")
		elif t in ["stun", "freeze", "petrify", "silence", "taunt"]:
			icon = "lock"
			tint = Color("7fe3ff") if t == "freeze" else Color("ffd36a")
		elif t == "bleed":
			icon = "hp"
			tint = Color("ff5757")
		elif t in ["regen", "heal"]:
			icon = "hp"
			tint = HakiUI.GREEN
		elif t == "mod":
			var stat := String(f.get("stat", ""))
			var pct := float(f.get("pct", 0.0))
			icon = {"atk": "atk", "mag": "mag", "def": "def", "spd": "spd", "crit": "crit", "crit_dmg": "crit_dmg", "accuracy": "accuracy", "evasion": "evasion", "effect_res": "effect_res", "taken": "def"}.get(stat, "up")
			var is_good := (pct < 0.0) if stat == "taken" else (pct >= 0.0)
			tint = HakiUI.GREEN if is_good else Color("ff7070")
		entries.append({"icon": icon, "tint": tint, "count": count, "tip": label})
	for k in u["stacks"]:
		var n := int(u["stacks"][k])
		if n > 0:
			var sname := String(STACK_NAMES.get(k, k))
			entries.append({"icon": "star", "tint": HakiUI.GOLD, "count": str(n), "tip": "%s ×%d" % [sname, n]})
	if u["id"] == "garp" and int(u["stacks"].get("heroic_haki", 0)) >= 3:
		entries.append({"icon": "power", "tint": Color("ffb84d"), "count": "", "tip": "Toàn Lực"})
	if int(u["shield"]) > 0:
		entries.append({"icon": "def", "tint": Color("7be0ff"), "count": "", "tip": "Khiên: %s" % HakiUI.number(int(u["shield"]))})
	return entries


func _make_status_badge(entry: Dictionary) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(18, 18)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.tooltip_text = String(entry["tip"])
	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_theme_stylebox_override("panel", UIKit.style(Color("1c1008", 0.85), 4, entry["tint"], 1, 0.0))
	holder.add_child(bg)
	var icon := HakiUI.stat_icon(String(entry["icon"]), 14.0)
	icon.position = Vector2(2, 2)
	icon.modulate = entry["tint"]
	holder.add_child(icon)
	var count := String(entry["count"])
	if count != "":
		var lbl := HakiUI.text(count, 10, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
		lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		lbl.offset_top = -12
		lbl.offset_right = -1
		holder.add_child(lbl)
	return holder


func refresh_all() -> void:
	for u in units:
		refresh_unit(u)


# ======================================================================
#  TIỆN ÍCH
# ======================================================================
func hp_frac(u: Dictionary) -> float:
	return float(u["hp"]) / float(u["max_hp"])


func stack(u: Dictionary, key: String) -> int:
	return int(u["stacks"].get(key, 0))


func alive_units(team: int) -> Array:
	return units.filter(func(x): return x["alive"] and x["team"] == team)


func team_alive(team: int) -> int:
	return alive_units(team).size()


func has_fx(u: Dictionary, kind: String) -> bool:
	for f in u["fx"]:
		if f["t"] == kind:
			return true
		if kind == "burn" and f["t"] == "magma_scorch":
			return true
	return false


func fx_sum(u: Dictionary, stat: String) -> float:
	var additive := 0.0
	var best_buff := 0.0
	for f in u["fx"]:
		if f["t"] == "restraint" and stat == "spd":
			additive += float(f.get("spd_pct", -0.08))
			continue
		if f["t"] != "mod" or not (f["stat"] == stat or (f["stat"] == "atk_mag" and stat in ["atk", "mag"])):
			continue
		var pct := float(f["pct"])
		# Concurrent positive buffs to the same stat do not stack. Keep the
		# strongest active buff; penalties remain additive and still apply.
		var buff_is_negative := stat in ["taken", "taken_phys", "taken_direct"]
		var is_buff := pct < 0.0 if buff_is_negative else pct > 0.0
		if is_buff:
			if absf(pct) > absf(best_buff):
				best_buff = pct
		else:
			additive += pct
	return additive + best_buff


func strongest_buff(u: Dictionary, stat: String) -> float:
	var strongest := 0.0
	for effect in u["fx"]:
		if effect["t"] != "mod" or effect["stat"] != stat:
			continue
		var pct: float = float(effect["pct"])
		var beneficial := pct < 0.0 if stat in ["taken", "taken_phys", "taken_direct"] else pct > 0.0
		if beneficial and absf(pct) > absf(strongest):
			strongest = pct
	return strongest


func is_negative(f: Dictionary) -> bool:
	var k = f["t"]
	if k in ["bleed", "burn", "magma_scorch", "poison", "shock", "stun", "taunt", "silence", "confusion", "chill", "petrify", "exhaustion", "oden_scar", "oden_scar_draft", "restraint"]:
		return true
	if k == "mod":
		var p = float(f["pct"])
		if f["stat"] in ["taken", "taken_phys", "taken_direct"]:
			return p > 0.0
		return p < 0.0
	return false


func is_dot_effect(f: Dictionary) -> bool:
	return String(f.get("t", "")) in ["bleed", "burn", "magma_scorch", "poison", "shock"]


func is_dispellable_buff(f: Dictionary) -> bool:
	if is_negative(f):
		return false
	if bool(f.get("hidden", false)) or bool(f.get("undispellable", false)) or bool(f.get("permanent", false)):
		return false
	return int(f.get("turns", 0)) < 500


func is_cleansable_debuff(f: Dictionary) -> bool:
	if not is_negative(f):
		return false
	if bool(f.get("hidden", false)) or bool(f.get("undispellable", false)) or bool(f.get("permanent", false)):
		return false
	return true


func is_stat_debuff_effect(f: Dictionary) -> bool:
	if String(f.get("t", "")) != "mod" or not is_cleansable_debuff(f):
		return false
	return String(f.get("stat", "")) in ["atk", "mag", "atk_mag", "def", "spd", "crit", "crit_dmg", "accuracy", "evasion", "effect_res"]


func is_pierce_locked(u: Dictionary, sk: Dictionary) -> bool:
	return has_fx(u, "restraint") and bool(sk.get("pierce", false)) and String(sk.get("target", "")) in SINGLE_ENEMY_TARGETS


# Sức tấn công: 80% chỉ số chính + 20% chỉ số còn lại. Dùng cho mọi lượng sinh ra từ ATK/MAG
# (sát thương, DoT, hồi máu, Lá Chắn). So sánh, chọn mục tiêu và buff vẫn dùng get_stat().
func attack_power(u: Dictionary, stat: String) -> float:
	if stat != "atk" and stat != "mag":
		return get_stat(u, stat)
	var other: String = "mag" if stat == "atk" else "atk"
	return get_stat(u, stat) * (1.0 - attack_off_share) + get_stat(u, other) * attack_off_share


# Chỉ số thực tế = chỉ số gốc + hiệu ứng + nội tại
func get_stat(u: Dictionary, stat: String) -> float:
	if stat == "poison_out":
		return 1.0 + 0.08 * stack(u, "venom_core")
	var pct = fx_sum(u, stat)
	if stat == "def":
		pct += minf(fx_sum(u, "oden_s2_def_down"), -0.20 if (has_fx(u, "oden_scar") or has_fx(u, "oden_scar_draft")) else 0.0)
	if legacy(u, "zoro") and stat == "atk":
		pct += 0.05 * stack(u, "ashura")
	elif legacy(u, "zoro") and stat == "def":
		pct += 0.03 * stack(u, "ashura")
	elif legacy(u, "ace") and stat == "mag":
		pct += 0.05 * stack(u, "flame_ember")
	elif legacy(u, "ace") and stat == "crit":
		pct += 0.04 * stack(u, "flame_ember")
	elif legacy(u, "doflamingo") and stat in ["mag", "crit_dmg"]:
		pct += 0.04 * stack(u, "awakening_thread")
	elif legacy(u, "rayleigh") and stat == "atk":
		pct += 0.05 * stack(u, "haki_mastery")
	elif legacy(u, "rayleigh") and stat == "crit":
		pct += 0.04 * stack(u, "haki_mastery")
	elif legacy(u, "magellan") and stat == "poison_out":
		pct += 0.08 * stack(u, "venom_core")
	elif legacy(u, "reiju") and stat == "mag":
		pct += 0.03 * stack(u, "poison_absorption")
	elif legacy(u, "boa_hancock") and stat == "mag":
		pct += 0.03 * stack(u, "petrification_mastery")
	# Hormone của Ivankov: cộng cho bất kỳ đồng đội nào đang có tầng (mỗi tầng ATK+4%).
	if stat == "atk":
		pct += 0.04 * stack(u, "hormone")
	pct += kit(u).stat_bonus(self, u, stat)
	for ally_owner in units:
		if ally_owner["alive"] and int(ally_owner["team"]) == int(u["team"]) and int(ally_owner["uid"]) != int(u["uid"]):
			pct += kit(ally_owner).ally_stat_bonus(self, ally_owner, u, stat)
	if stat in ["crit", "crit_dmg", "accuracy", "evasion", "effect_res"]:
		return maxf(0.0, float(u[stat]) + pct)
	return float(u[stat]) * maxf(0.1, 1.0 + pct)


func lowest_hp(list: Array) -> Dictionary:
	var best = list[0]
	for x in list:
		if x["hp"] < best["hp"]:
			best = x
	return best


func lowest_ratio(list: Array) -> Dictionary:
	var best = list[0]
	for x in list:
		if hp_frac(x) < hp_frac(best):
			best = x
	return best


# Hàng trước là ô 3–5 (cột gần giữa sân, cột phải trong màn Đội hình); ô 0–2 là hàng sau.
# Đội 1–3 người không xếp chỗ đứng chung một hàng (ô 0–2) nên không ai che chắn ai.
static func is_front_slot(slot: int) -> bool:
	return slot >= 3


# Hàng trước che chắn hàng sau: còn ai ở hàng trước thì chỉ họ bị nhắm được.
func frontline(enemies: Array) -> Array:
	var front: Array = enemies.filter(func(e: Dictionary): return is_front_slot(int(e.get("slot", 0))))
	return front if not front.is_empty() else enemies


func pick_garp_priority(candidates: Array) -> Dictionary:
	if candidates.is_empty():
		return {}
	var has_shield: bool = false
	for candidate in candidates:
		if int(candidate.get("shield", 0)) > 0:
			has_shield = true
			break
	var best: Dictionary = candidates[0]
	for candidate in candidates:
		var candidate_value: float = float(candidate.get("shield", 0)) if has_shield else get_stat(candidate, "def")
		var best_value: float = float(best.get("shield", 0)) if has_shield else get_stat(best, "def")
		if candidate_value > best_value or (is_equal_approx(candidate_value, best_value) and (hp_frac(candidate) < hp_frac(best) or (is_equal_approx(hp_frac(candidate), hp_frac(best)) and int(candidate.get("slot", 0)) < int(best.get("slot", 0))))):
			best = candidate
	return best


func has_frontline(team: int) -> bool:
	for unit in units:
		if int(unit["team"]) == team and unit["alive"] and is_front_slot(int(unit.get("slot", 0))):
			return true
	return false


# ======================================================================
#  KỸ NĂNG RIÊNG (KIT) VÀ GÁNH SÁT THƯƠNG
#  Kit: scripts/kits/<id>.gd (xem CharacterKit). Bốn kiểu gánh sát thương dùng chung:
#  - Khiêu khích: hiệu ứng "taunt" (on_hit / enemy_fx), ép đòn đơn mục tiêu đánh vào người khiêu khích.
#  - Hộ vệ: khối "guard" trong kỹ năng, gắn hiệu ứng "guard" lên đồng đội; người hộ vệ nhận thay pct.
#  - Chặn đòn: khối "block", gắn hiệu ứng "block" lên người chặn; đỡ trọn đòn nhắm vào đồng đội.
#  - Tích sát thương: store_pct/store_cap_pct trên nhân vật (kit đặt), khối "release_store" để xả.
# ======================================================================
func is_draft(u: Dictionary) -> bool:
	return bool(u.get("is_draft", false))


func legacy(u: Dictionary, id: String) -> bool:
	return String(u.get("id", "")) == id and not bool(u.get("is_draft", false))


func legacy_in(u: Dictionary, ids: Array) -> bool:
	return String(u.get("id", "")) in ids and not bool(u.get("is_draft", false))


func kit(u: Dictionary) -> CharacterKit:
	return CharacterKit.for_character(String(u["id"]), bool(u.get("is_draft", false)))


func find_unit(uid: int) -> Dictionary:
	for unit in units:
		if int(unit["uid"]) == uid:
			return unit
	return {}


## Đồng đội hàng sau còn sống. Đội không còn ai ở hàng trước (hoặc 1–3 người đứng chung một hàng) thì là cả đội.
func back_row_allies(team: int) -> Array:
	var allies: Array = alive_units(team)
	var back: Array = allies.filter(func(ally: Dictionary): return not is_front_slot(int(ally.get("slot", 0))))
	return back if not back.is_empty() else allies


## Người đang khiêu khích u (còn sống, khác phe), hoặc {} nếu không có.
func taunt_source(u: Dictionary) -> Dictionary:
	for f in u["fx"]:
		if f["t"] != "taunt":
			continue
		var source: Dictionary = find_unit(int(f.get("source_uid", -1)))
		if not source.is_empty() and source["alive"] and int(source["team"]) != int(u["team"]):
			return source
	return {}


## Hệ số đổi sát thương đã tính trên giáp của t sang người bảo vệ p (theo DEF và giảm sát thương nhận vào của p).
func protector_factor(a: Dictionary, t: Dictionary, p: Dictionary, opts: Dictionary) -> float:
	var def_t: float = get_stat(t, "def")
	var def_p: float = get_stat(p, "def")
	var through_t: float = 1.0 - def_t / (def_t + 4000.0)
	var through_p: float = 1.0 - def_p / (def_p + 4000.0)
	var factor_opts: Dictionary = opts
	if p["id"] == "garp":
		factor_opts = opts.duplicate()
		factor_opts["guard_factor"] = true
	var taken_p: float = maxf(0.1, 1.0 + fx_sum(p, "taken") + kit(p).taken_bonus(self, a, p, factor_opts))
	return through_p / maxf(0.05, through_t) * taken_p


## Chuyển một đòn của a nhắm vào t sang người bảo vệ (Chặn đòn trước, rồi Hộ vệ). Trả về phần t còn phải nhận.
## Chọn người Chặn đòn hợp lệ cho `t` (chỉ đọc, không đổi trạng thái). Dùng chung cho redirect_damage và kit (vd. Katakuri).
func find_block_interceptor(t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	var team: int = int(t["team"])
	var single: bool = bool(opts.get("single_target_action", false))
	if int(action_blocks.get("action", -1)) == action_id and action_blocks.has(str(t["uid"])):
		var locked_blocker: Dictionary = find_unit(int(action_blocks[str(t["uid"])]))
		if locked_blocker.is_empty() or not locked_blocker["alive"]:
			return {"blocked_dead": true}
	for p in units:
		if not p["alive"] or int(p["team"]) != team or int(p["uid"]) == int(t["uid"]):
			continue
		for f in p["fx"]:
			if f["t"] != "block":
				continue
			var continuing: bool = bool(f.get("once_per_action", false)) and int(f.get("action", -1)) == action_id and int(f.get("blocked_uid", -1)) == int(t["uid"])
			if not continuing:
				if int(f.get("charges", 0)) <= 0:
					continue
				if bool(f.get("single_only", true)) and not single:
					continue
				if String(f.get("scope", "back")) == "back" and not back_row_allies(team).has(t):
					continue
				if bool(f.get("no_hard_cc", false)) and (has_fx(p, "stun") or has_fx(p, "freeze") or has_fx(p, "petrify") or has_fx(p, "paralyze")):
					continue
				var pool: String = String(f.get("label", "block")) + "@block"
				var limit: int = int(f.get("per_round", 0))
				if limit > 0 and int(p["redirect_counts"].get(pool, 0)) >= limit:
					continue
			return {"protector": p, "fx": f, "continuing": continuing}
	return {}


func redirect_damage(a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if bool(opts.get("extra", false)) or dmg <= 0:
		return dmg
	var team: int = int(t["team"])
	var single: bool = bool(opts.get("single_target_action", false))
	if int(action_blocks.get("action", -1)) != action_id:
		action_blocks = {"action": action_id}
	var intercept: Dictionary = find_block_interceptor(t, opts)
	if bool(intercept.get("blocked_dead", false)):
		return 0
	if intercept.has("protector"):
		var p: Dictionary = intercept["protector"]
		var f: Dictionary = intercept["fx"]
		var continuing: bool = bool(intercept.get("continuing", false))
		if not continuing:
			var pool: String = String(f.get("label", "block")) + "@block"
			var limit: int = int(f.get("per_round", 0))
			if limit > 0:
				p["redirect_counts"][pool] = int(p["redirect_counts"].get(pool, 0)) + 1
			f["charges"] = int(f["charges"]) - 1
			f["action"] = action_id
			f["blocked_uid"] = int(t["uid"])
		if bool(f.get("once_per_action", false)):
			action_blocks[str(t["uid"])] = int(p["uid"])
		var factor: float = 1.0 if bool(f.get("raw", false)) else protector_factor(a, t, p, opts)
		float_text(popup_pos(t), "Chặn đòn", Color(0.6, 0.85, 1.0), 18)
		var block_intercept_opts: Dictionary = opts.duplicate()
		block_intercept_opts["action_block_intercept"] = true
		take_redirected(a, p, int(round(float(dmg) * factor * (1.0 - float(f.get("reduce", 0.0))))), block_intercept_opts)
		return 0
	# Đồng đội bản nháp (vd. Jinbei nháp) hóa giải sát thương trước khi Hộ vệ (Sengoku) gánh phần còn lại.
	for ally in units:
		if ally["alive"] and is_draft(ally) and int(ally["team"]) == team and int(ally["uid"]) != int(t["uid"]):
			dmg = kit(ally).modify_ally_incoming(self, ally, a, t, dmg, opts)
	if dmg <= 0:
		return 0
	# Hộ vệ: nhận thay một phần, tổng không quá REDIRECT_CAP.
	var moved_pct: float = 0.0
	for f in t["fx"].duplicate():
		if f["t"] != "guard":
			continue
		if bool(f.get("single_only", false)) and not single:
			continue
		var p: Dictionary = find_unit(int(f.get("source_uid", -1)))
		if p.is_empty() or not p["alive"] or int(p["uid"]) == int(t["uid"]) or int(p["team"]) != team:
			continue
		var pool: String = String(f.get("pool", str(p["uid"])))
		var limit: int = int(f.get("per_round", 0))
		# once_per_action: một lần kích hoạt bảo vệ cả hành động (mọi hit) trên đúng một mục tiêu.
		# aoe_pick_lowest: đòn nhiều mục tiêu chỉ bảo vệ người có tỷ lệ HP thấp nhất trong số được bảo vệ.
		var per_action: bool = bool(f.get("once_per_action", false))
		var action_key: String = pool + "@action"
		var record: Dictionary = p["redirect_counts"].get(action_key, {})
		var continuing: bool = per_action and int(record.get("action", -1)) == action_id
		if continuing and int(record.get("uid", -1)) != int(t["uid"]):
			continue
		if not continuing:
			if per_action and bool(f.get("aoe_pick_lowest", false)) and guard_pick(t, p, pool) != int(t["uid"]):
				continue
			if limit > 0 and int(p["redirect_counts"].get(pool, 0)) >= limit:
				continue
		var pct: float = minf(float(f.get("pct", 0.0)), REDIRECT_CAP - moved_pct)
		if pct <= 0.0:
			break
		if not continuing:
			if limit > 0:
				p["redirect_counts"][pool] = int(p["redirect_counts"].get(pool, 0)) + 1
			if per_action:
				p["redirect_counts"][action_key] = {"action": action_id, "uid": int(t["uid"])}
		moved_pct += pct
		var share: int = int(round(float(dmg) * pct))
		var factor: float = 1.0 if bool(f.get("raw", false)) else protector_factor(a, t, p, opts)
		take_redirected(a, p, int(round(float(share) * factor)), opts)
	return dmg - int(round(float(dmg) * moved_pct))


## Trong các mục tiêu của hành động hiện tại, người được p bảo vệ (cùng pool) có tỷ lệ HP thấp nhất.
## Chọn một lần ở hit đầu tiên của hành động rồi giữ nguyên, để HP thay đổi giữa các hit không đổi người được chọn.
func guard_pick(t: Dictionary, p: Dictionary, pool: String) -> int:
	var cache_key: String = pool + "@pick"
	var cached: Dictionary = p["redirect_counts"].get(cache_key, {})
	if int(cached.get("action", -1)) == action_id:
		return int(cached["uid"])
	if not action_targets.has(t):
		return int(t["uid"])
	var best: Dictionary = {}
	for candidate in action_targets:
		if not candidate["alive"] or int(candidate["team"]) != int(t["team"]):
			continue
		var guarded: bool = false
		for f in candidate["fx"]:
			if f["t"] == "guard" and int(f.get("source_uid", -1)) == int(p["uid"]) and String(f.get("pool", str(p["uid"]))) == pool:
				guarded = true
				break
		if guarded and (best.is_empty() or hp_frac(candidate) < hp_frac(best)):
			best = candidate
	var pick: int = int(best["uid"]) if not best.is_empty() else int(t["uid"])
	p["redirect_counts"][cache_key] = {"action": action_id, "uid": pick}
	return pick


## Người bảo vệ p nhận phần sát thương được chuyển sang (qua kit của p, rồi Lá Chắn và HP).
func take_redirected(a: Dictionary, p: Dictionary, amount: int, opts: Dictionary) -> void:
	if amount <= 0 or not p["alive"]:
		return
	var hp_before_redirect: int = int(p["hp"])
	var redirected_opts: Dictionary = opts.duplicate()
	redirected_opts["redirected"] = true
	var dmg: int = kit(p).modify_incoming(self, a, p, amount, redirected_opts)
	var old_shield: int = int(p["shield"])
	apply_damage(p, dmg, false, int(a["uid"]), redirected_opts)
	var actual_redirected_hp_loss: int = maxi(0, hp_before_redirect - int(p["hp"]))
	var is_action_block: bool = bool(opts.get("action_block_intercept", false))
	if dmg > 0 and is_action_block and not bool(opts.get("extra", false)) and not bool(opts.get("zoro_followup", false)) and not action_summary.is_empty():
		if int(action_summary.get("actor_uid", -1)) == int(a["uid"]) and int(p["team"]) != int(a["team"]):
			action_summary["had_direct_hit"] = true
	if actual_redirected_hp_loss > 0 and not bool(opts.get("extra", false)) and not bool(opts.get("zoro_followup", false)) and not action_summary.is_empty():
		var rhl: Dictionary = action_summary.get("redirected_hp_lost_by_uid", {})
		rhl[int(p["uid"])] = int(rhl.get(int(p["uid"]), 0)) + actual_redirected_hp_loss
		action_summary["redirected_hp_lost_by_uid"] = rhl
		if not is_action_block and int(action_summary.get("actor_uid", -1)) == int(a["uid"]):
			action_summary["guard_redirect_hp_lost"] = int(action_summary.get("guard_redirect_hp_lost", 0)) + actual_redirected_hp_loss
	if actual_redirected_hp_loss > 0 and is_action_block and not bool(opts.get("extra", false)):
		var block_opts: Dictionary = opts.duplicate()
		block_opts.erase("redirected")
		kit(a).after_direct_hp_loss(self, a, p, actual_redirected_hp_loss, block_opts)
	kit(p).after_hit_taken(self, a, p, dmg, old_shield, redirected_opts)
	if dmg > 0 and not bool(opts.get("extra", false)):
		var k_a: CharacterKit = kit(a)
		if k_a.has_method("on_hit_dealt"):
			var rd_opts: Dictionary = redirected_opts.duplicate()
			rd_opts["target_old_shield"] = old_shield
			k_a.call("on_hit_dealt", self, a, p, dmg, rd_opts)
	if legacy(a, "garp") and not bool(opts.get("extra", false)) and ((old_shield > 0 and int(p["shield"]) <= 0) or not p["alive"]):
		a["garp_qualified_action_id"] = action_id
	float_text(popup_pos(p), str(dmg), Color(0.55, 0.8, 1.0), 20)
	refresh_unit(p)


## Khối "guard" của kỹ năng: {"to": "targets"|"back"|"allies"|"lowest", "pct", "turns", "per_round", "single_only"}.
func apply_guard_block(u: Dictionary, g: Dictionary, targets: Array, allies: Array) -> void:
	var team: int = int(u["team"])
	var to: String = String(g.get("to", "targets"))
	var others: Array = allies.filter(func(ally: Dictionary): return int(ally["uid"]) != int(u["uid"]))
	var recipients: Array = targets
	if to == "back":
		recipients = back_row_allies(team)
	elif to == "allies":
		recipients = others
	elif to == "lowest":
		recipients = [lowest_ratio(others)] if not others.is_empty() else []
	for r in recipients:
		if not r["alive"] or int(r["uid"]) == int(u["uid"]):
			continue
		add_guard(u, r, g)
		spawn_skill_vfx(unit_center(r), "shield", Color(0.95, 0.8, 0.4, 0.8), 70.0, 0.4)


## Gắn hiệu ứng Hộ vệ của protector lên ally (thay bản cũ cùng nguồn).
func add_guard(protector: Dictionary, ally: Dictionary, g: Dictionary) -> void:
	for f in ally["fx"].duplicate():
		if f["t"] == "guard" and int(f.get("source_uid", -1)) == int(protector["uid"]):
			ally["fx"].erase(f)
	var fx: Dictionary = {
		"t": "guard", "source_uid": int(protector["uid"]), "pct": float(g.get("pct", 0.3)),
		"turns": int(g.get("turns", 2)), "per_round": int(g.get("per_round", 0)),
		"single_only": bool(g.get("single_only", false)), "raw": bool(g.get("raw", false)),
		"label": "Hộ vệ · %s" % String(protector["name"]),
	}
	for passthrough in ["pool", "hidden", "undispellable", "once_per_action", "aoe_pick_lowest"]:
		if g.has(passthrough):
			fx[passthrough] = g[passthrough]
	add_fx(ally, fx)


## Khối "block" của kỹ năng: {"charges", "turns", "scope": "back"|"allies", "single_only", "reduce"}.
func apply_block_block(u: Dictionary, b: Dictionary) -> void:
	var label: String = String(b.get("label", "Chặn đòn"))
	for f in u["fx"]:
		if f["t"] == "block" and String(f.get("label", "")) == label:
			f["charges"] = maxi(int(f.get("charges", 0)), int(b.get("charges", 1)))
			f["turns"] = maxi(int(f["turns"]), int(b.get("turns", 2)))
			return
	var fx: Dictionary = b.duplicate()
	fx["t"] = "block"
	fx["label"] = label
	fx["charges"] = int(b.get("charges", 1))
	fx["turns"] = int(b.get("turns", 2))
	add_fx(u, fx)
	float_text(popup_pos(u), "%s x%d" % [label, int(fx["charges"])], Color(0.6, 0.85, 1.0), 18)


## Dồn sát thương vào kho của u (tối đa store_cap_pct × HP tối đa).
func add_store(u: Dictionary, amount: int) -> void:
	var cap: int = int(round(float(u["max_hp"]) * float(u.get("store_cap_pct", 0.0))))
	if cap <= 0 or amount <= 0:
		return
	u["store"] = mini(cap, int(u.get("store", 0)) + amount)


## Khối "release_store": {"to": "enemy_all"|"targets", "pct": 1.0, "split": true, "ignore_shield": true, "label"}.
func release_store(u: Dictionary, r: Dictionary, targets: Array) -> void:
	var amount: int = int(round(float(u.get("store", 0)) * float(r.get("pct", 1.0))))
	if amount <= 0:
		return
	var recipients: Array = alive_units(1 - int(u["team"]))
	if String(r.get("to", "enemy_all")) == "targets":
		recipients = targets.filter(func(x: Dictionary): return x["alive"] and int(x["team"]) != int(u["team"]))
	if recipients.is_empty():
		return
	u["store"] = int(u["store"]) - amount
	var each: int = int(ceil(float(amount) / float(recipients.size()))) if bool(r.get("split", true)) else amount
	var label: String = String(r.get("label", "Phản sát thương"))
	for enemy in recipients:
		apply_damage(enemy, each, bool(r.get("ignore_shield", true)), int(u["uid"]))
		float_text(popup_pos(enemy), "%s %d" % [label, each], Color(1.0, 0.55, 0.5), 20)


## Lá Chắn theo lớp: một phần của t["shield"] được theo dõi riêng, có thời hạn tính bằng lượt của chủ.
## Lớp đứng trước hấp thụ sát thương trước. Khi một lớp kết thúc, kit của chủ nhận on_shield_layer_end với lý do:
## "broken" (cạn vì sát thương), "expired" (hết hạn, phần còn lại bị trừ khỏi Lá Chắn),
## "removed" (Lá Chắn bị xóa/giảm bằng kỹ năng), "replaced" (dùng lại kỹ năng khi lớp cũ còn).
func add_shield_layer(t: Dictionary, id: String, amount: int, turns: int, first: bool = true) -> int:
	if not t["alive"]:
		return 0
	for layer in t["shield_layers"].duplicate():
		if String(layer["id"]) == id:
			t["shield"] = maxi(0, int(t["shield"]) - int(layer["amount"]))
			t["shield_layers"].erase(layer)
			kit(t).on_shield_layer_end(self, t, id, "replaced", -1)
	var before: int = int(t["shield"])
	add_shield(t, amount)
	var gained: int = int(t["shield"]) - before
	# Lớp tạo trong lượt của chính mình được tính từ lượt kế tiếp (giống add_fx).
	var layer_turns: int = turns + (1 if int(t["uid"]) == current_uid else 0)
	var layer: Dictionary = {"id": id, "amount": gained, "turns": layer_turns}
	if first:
		t["shield_layers"].push_front(layer)
	else:
		t["shield_layers"].append(layer)
	return gained


func shield_layer_amount(t: Dictionary, id: String) -> int:
	for layer in t.get("shield_layers", []):
		if String(layer["id"]) == id:
			return int(layer["amount"])
	return 0


func consume_shield_layers(t: Dictionary, absorbed: int, source_uid: int) -> void:
	var left: int = absorbed
	for layer in t["shield_layers"].duplicate():
		if left <= 0:
			break
		var take: int = mini(int(layer["amount"]), left)
		layer["amount"] = int(layer["amount"]) - take
		left -= take
		if int(layer["amount"]) <= 0:
			t["shield_layers"].erase(layer)
			kit(t).on_shield_layer_end(self, t, String(layer["id"]), "broken", source_uid)


## Sau khi Lá Chắn bị xóa hoặc giảm trực tiếp: cắt các lớp (từ lớp sau cùng) cho khớp Lá Chắn còn lại.
func trim_shield_layers(t: Dictionary) -> void:
	var total: int = 0
	for layer in t["shield_layers"]:
		total += int(layer["amount"])
	var excess: int = total - int(t["shield"])
	var index: int = t["shield_layers"].size() - 1
	while excess > 0 and index >= 0:
		var layer: Dictionary = t["shield_layers"][index]
		var cut: int = mini(int(layer["amount"]), excess)
		layer["amount"] = int(layer["amount"]) - cut
		excess -= cut
		if int(layer["amount"]) <= 0:
			t["shield_layers"].remove_at(index)
			kit(t).on_shield_layer_end(self, t, String(layer["id"]), "removed", -1)
		index -= 1


func tick_shield_layers(u: Dictionary) -> void:
	for layer in u["shield_layers"].duplicate():
		layer["turns"] = int(layer["turns"]) - 1
		if int(layer["turns"]) > 0:
			continue
		u["shield"] = maxi(0, int(u["shield"]) - int(layer["amount"]))
		u["shield_layers"].erase(layer)
		kit(u).on_shield_layer_end(self, u, String(layer["id"]), "expired", -1)
		refresh_unit(u)


func pick_enemy(enemies: Array, random_pick: bool) -> Dictionary:
	if random_pick:
		return _pick(enemies)
	return lowest_hp(enemies)


func move_to(u: Dictionary, pos: Vector2, t: float) -> void:
	if instant:
		return
	var tw = create_tween()
	tw.tween_property(u["node"], "position", pos, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


# Xác định skill ảnh hưởng nhiều đối tượng (kể cả skill có target="enemy"
# nhưng thêm splash, ví dụ Entei của Ace và Vagabond Drill của Jinbei).
func cast_is_area(sk: Dictionary, targets: Array) -> bool:
	var target_type: String = str(sk.get("target", "enemy"))
	if target_type in ["enemy_all", "ally_all", "enemy_row", "enemy_column", "enemy_oden_column", "enemy_front", "enemy_back", "enemy_low_two", "ally_low_two", "ally_high_atk_and_low_hp"]:
		return true
	if sk.has("splash"):
		return true
	if target_type == "enemy_poisoned" and targets.size() > 1:
		return true
	return false


# Target đơn => tiến sát người được chọn; AoE và self-buff => giữa sân.
# Ally đơn => tiến gần đồng đội về phía giữa sân, tránh chạy ra ngoài viewport.

func cast_destination(u: Dictionary, sk: Dictionary, targets: Array) -> Vector2:
	var target_type: String = str(sk.get("target", "enemy"))

	# Tat ca ky nang hoi mau deu ra giua san
	# Nguoi duoc hoi mau van do AI lua chon
	if sk.has("heal"):
		return ARENA_CAST_CENTER

	# AoE, buff ban than va buff ca doi ra giua san
	if cast_is_area(sk, targets) or target_type == "self":
		return ARENA_CAST_CENTER

	if targets.is_empty():
		return u["home"]

	var target: Dictionary = targets[0]

	# Ky nang don muc tieu nhung chon chinh minh
	if int(target["uid"]) == int(u["uid"]):
		return ARENA_CAST_CENTER

	var side: float = 1.0 if int(u["team"]) == 0 else -1.0

	var gap: float = clampf(
		(float(u["h"]) + float(target["h"])) * 0.40,
		CAST_SINGLE_GAP_MIN,
		CAST_SINGLE_GAP_MAX
	)

	var target_position: Vector2 = target["node"].position

	# Ho tro don muc tieu khac (neu co)
	if target_type == "ally_low":
		return target_position + Vector2(side * gap, 0.0)

	# Don tan cong: ap sat doi thu
	return target_position - Vector2(side * gap, 0.0)


func cast_motion_profile(u: Dictionary, sk: Dictionary, key: String, targets: Array) -> Dictionary:
	var motion: Dictionary = MOTION_DEFAULT.duplicate()
	if MOTION_SPECIAL.has(u["id"]):
		motion.merge(MOTION_SPECIAL[u["id"]], true)
	var is_area: bool = cast_is_area(sk, targets) or str(sk.get("target", "")) == "self"
	var is_support: bool = not sk.has("hits")
	motion["is_area"] = is_area
	motion["is_support"] = is_support
	motion["afterimage"] = (u["id"] == "zoro" or u["id"] == "shanks") and not is_support and not is_area
	if is_area or is_support:
		# AoE and buffs move into the arena deliberately rather than dashing
		# all the way into an enemy formation.
		motion["speed"] = minf(float(motion["speed"]), 1250.0)
		motion["pullback"] = float(motion["pullback"]) * 0.50
		motion["backstep"] = float(motion["backstep"]) * 0.55
	if key == "basic":
		motion["windup"] = 0.06
		motion["hit_push"] = 8.0
		motion["afterimage"] = false
	return motion


func cast_windup(u: Dictionary, motion: Dictionary) -> void:
	if instant:
		return
	if not u["alive"]:
		return
	var body: Node2D = u["body"] as Node2D
	if body == null:
		return
	var facing: float = 1.0 if int(u["team"]) == 0 else -1.0
	var body_home: Vector2 = u["body_base"]
	var duration: float = float(motion["windup"])
	var pullback: float = float(motion["pullback"])
	# Do not modify Sprite2D.scale: all animations retain the same apparent size.
	var tw := create_tween()
	tw.tween_property(body, "position", body_home + Vector2(-facing * pullback, 3.0), duration * 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position", body_home, duration * 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished


func cast_dash_afterimage(u: Dictionary) -> void:
	if instant:
		return
	var sprite: AnimatedSprite2D = u["body"] as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.flip_h = sprite.flip_h
	ghost.scale = sprite.scale
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(0.76, 0.9, 1.0, 0.34) if u["id"] == "zoro" else Color(1.0, 0.52, 0.58, 0.34)
	ghost.z_index = 4
	add_child(ghost)
	ghost.global_position = sprite.global_position
	var tw := create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.19)
	tw.tween_callback(ghost.queue_free)


func cast_approach(u: Dictionary, destination: Vector2, motion: Dictionary) -> void:
	if instant:
		return
	if not u["alive"]:
		return
	# A previous hit may still be finishing its short recoil tween.
	# Cancel it before starting this unit's own movement.
	var recoil = u.get("hit_recoil_tween", null)
	if recoil is Tween and recoil.is_running():
		recoil.kill()
		var root: Node2D = u["node"] as Node2D
		var formation: Vector2 = u["home"]
		if root != null:
			root.position.x = formation.x
	await cast_windup(u, motion)
	if not u["alive"]:
		return
	var current: Vector2 = u["node"].position
	var distance: float = current.distance_to(destination)
	if distance < 2.0:
		return
	var speed: float = float(motion["speed"])
	var duration: float = clampf(distance / speed, 0.10, 0.55)
	if bool(motion["afterimage"]):	
		cast_dash_afterimage(u)
	var tw := create_tween()
	var transition: Tween.TransitionType = Tween.TRANS_QUART
	var ease_type: Tween.EaseType = Tween.EASE_OUT
	if u["id"] == "kaido":
		transition = Tween.TRANS_QUAD
		ease_type = Tween.EASE_IN_OUT
	elif bool(motion["is_support"]):
		transition = Tween.TRANS_SINE
		ease_type = Tween.EASE_IN_OUT
	tw.tween_property(u["node"], "position", destination, duration).set_trans(transition).set_ease(ease_type)
	await tw.finished


func cast_strike_motion(u: Dictionary, motion: Dictionary) -> void:
	if instant:
		return
	if not u["alive"]:
		return
	var body: Node2D = u["body"] as Node2D
	if body == null:
		return
	var facing: float = 1.0 if int(u["team"]) == 0 else -1.0
	var body_home: Vector2 = u["body_base"]
	var dx: float = float(motion["hit_push"])
	if bool(motion["is_area"]) or bool(motion["is_support"]):
		dx *= 0.40
	# The damage occurs at the peak of the strike, while the body continues
	# to ease back. Cancel any earlier motion on the next hit in a combo.
	var previous = u.get("strike_tween", null)
	if previous is Tween and previous.is_running():
		previous.kill()
	body.position = body_home
	var tw := create_tween()
	u["strike_tween"] = tw
	tw.tween_property(body, "position", body_home + Vector2(facing * dx, -4.0), 0.045).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position", body_home, 0.078).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.045).timeout


func cast_recover(u: Dictionary, home: Vector2, motion: Dictionary) -> void:
	if instant:
		return
	if not u["alive"]:
		return
	var node: Node2D = u["node"]
	var body: Node2D = u["body"] as Node2D
	var strike = u.get("strike_tween", null)
	if strike is Tween and strike.is_running():
		strike.kill()
	if body != null:
		body.position = u["body_base"]
	var distance: float = node.position.distance_to(home)
	if distance < 2.0:
		node.position = home
		return
	# Fast swordsmen spring backwards, while Kaido takes one heavy retreating
	# step before returning to formation. All end at the exact saved home.
	var facing: float = 1.0 if int(u["team"]) == 0 else -1.0
	var backstep: float = float(motion["backstep"])
	var hop_target: Vector2 = node.position + Vector2(-facing * backstep, -5.0)
	var duration: float = clampf(distance / float(motion["return_speed"]), 0.16, 0.58)
	var tw := create_tween()
	tw.tween_property(node, "position", hop_target, 0.11 if u["id"] != "kaido" else 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position", home, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	node.position = home


# ======================================================================
#  HIỆU ỨNG TRẠNG THÁI
# ======================================================================
func add_fx(t: Dictionary, fx: Dictionary) -> void:
	var turns = int(fx["turns"])
	if t["uid"] == current_uid:
		turns += 1   # buff tự thêm lên mình trong lượt của mình: tính từ lượt kế
	fx["turns"] = turns
	var key = str(fx["t"]) + str(fx.get("stat", "")) + str(fx.get("label", ""))
	fx["key"] = key
	for f in t["fx"]:
		if f["key"] == key:
			f["turns"] = maxi(int(f["turns"]), turns)
			if fx.has("dmg"):
				if int(fx["dmg"]) > int(f["dmg"]) and fx.has("source_uid"):
					f["source_uid"] = fx["source_uid"]
				f["dmg"] = maxi(int(f["dmg"]), int(fx["dmg"]))
			if fx.has("pct"):
				f["pct"] = fx["pct"]
			return
	t["fx"].append(fx)


func has_acted_this_round(u: Dictionary) -> bool:
	return bool(u.get("acted_this_round", false))


## Hoán đổi ô đội hình giữa 2 nhân vật cùng đội (giữ nguyên HP, nộ, hiệu ứng, hồi chiêu, cờ đã hành động và lượt đã lên lịch).
func swap_unit_slots(u1: Dictionary, u2: Dictionary) -> void:
	if u1.is_empty() or u2.is_empty() or int(u1["uid"]) == int(u2["uid"]):
		return
	var tmp_slot: int = int(u1["slot"])
	u1["slot"] = int(u2["slot"])
	u2["slot"] = tmp_slot
	var tmp_home: Vector2 = u1["home"]
	u1["home"] = u2["home"]
	u2["home"] = tmp_home
	if u1.get("node") != null and is_instance_valid(u1["node"]):
		u1["node"].position = u1["home"]
	if u2.get("node") != null and is_instance_valid(u2["node"]):
		u2["node"].position = u2["home"]
	refresh_unit(u1)
	refresh_unit(u2)


func is_hard_cc_effect(fx: Dictionary) -> bool:
	return String(fx.get("t", "")) == "stun" and String(fx.get("label", "")) in ["Choáng", "Đóng Băng", "Hóa đá", "Tê Liệt"]


func apply_hard_cc(a: Dictionary, t: Dictionary, label: String, turns: int, guaranteed: bool = false) -> bool:
	if not t["alive"] or int(t.get("cc_immunity_turns", 0)) > 0:
		return false
	if label == "Đóng Băng" and kit(t).is_immune_to(self, t, "freeze"):
		return false
	add_fx(t, {"t": "stun", "turns": turns, "label": label})
	t["cc_chain_count"] = int(t.get("cc_chain_count", 0)) + 1
	if guaranteed:
		t["cc_immunity_turns"] = maxi(int(t.get("cc_immunity_turns", 0)), 1)
	for listener in units:
		kit(listener).on_hard_cc_applied(self, listener, a, t, label)
	return true


func tier_skill_multiplier(u: Dictionary) -> float:
	# Hệ số sát thương kỹ năng theo bậc (khoảng cách bậc "dốc", xem docs/balance_review_v4.md).
	var tier: String = String(u.get("tier", GameData.CHARACTERS.get(String(u.get("id", "")), {}).get("tier", "SSR")))
	return 1.22 if tier == "UR" else 1.08 if tier == "SP" else 1.0


func grant_external_energy(source: Dictionary, receiver: Dictionary, amount: int) -> void:
	if amount <= 0 or not receiver["alive"]:
		return
	var sources: Array = receiver.get("external_energy_sources", [])
	if has_fx(receiver, "exhaustion"):
		return
	var uid: int = int(source.get("uid", -1))
	var index: int = sources.find(uid)
	if index < 0:
		index = sources.size()
		if index >= 3:
			return
		sources.append(uid)
		receiver["external_energy_sources"] = sources
	var factor: float = [1.0, 0.5, 0.25][index]
	var granted: int = mini(35 - int(receiver.get("external_energy_round", 0)), int(round(float(amount) * factor)))
	if granted <= 0:
		return
	receiver["external_energy_round"] = int(receiver.get("external_energy_round", 0)) + granted
	receiver["energy"] = mini(100, int(receiver["energy"]) + granted)
	refresh_unit(receiver)


func grant_self_energy(unit: Dictionary, amount: int) -> void:
	if int(unit.get("self_energy_round", -1)) == current_round:
		return
	unit["self_energy_round"] = current_round
	unit["energy"] = mini(100, int(unit["energy"]) + amount)
	refresh_unit(unit)


func apply_poison(a: Dictionary, t: Dictionary, n: int, requested_cap: float = -1.0) -> void:
	var cap_pct: float = requested_cap if requested_cap >= 0.0 else 0.75 if legacy(a, "reiju") else 0.60
	var dmg: int = int(minf(float(t["max_hp"]) * 0.04, float(attack_power(a, "mag")) * cap_pct))
	var extra = 1 if t["uid"] == current_uid else 0
	for f in t["fx"]:
		if f["t"] == "poison":
			var srcs: Array = Array(f.get("sources", [])).duplicate()
			if srcs.is_empty():
				for _k in int(f.get("stacks", 1)):
					srcs.append(int(f.get("source_uid", -1)))
			for _k in n:
				srcs.append(int(a["uid"]))
			while srcs.size() > 3:
				srcs.pop_front()
			f["sources"] = srcs
			f["stacks"] = mini(3, int(f["stacks"]) + n)
			f["turns"] = 2 + extra
			f["dmg"] = maxi(int(f["dmg"]), dmg)
			f["source_uid"] = int(a["uid"])
			float_text(popup_pos(t), "Độc x%d" % f["stacks"], Color(0.8, 0.4, 1.0), 18)
			return
	var init_srcs: Array = []
	for _k in mini(3, n):
		init_srcs.append(int(a["uid"]))
	t["fx"].append({"t": "poison", "stacks": mini(3, n), "turns": 2 + extra, "dmg": dmg,
		"source_uid": int(a["uid"]), "sources": init_srcs, "label": "Độc", "key": "poison"})
	float_text(popup_pos(t), "Độc x%d" % mini(3, n), Color(0.8, 0.4, 1.0), 18)


func drain_energy(source: Dictionary, target: Dictionary, amount: int) -> int:
	if amount <= 0 or not target["alive"]:
		return 0
	var before: int = int(target["energy"])
	var after: int = maxi(0, before - amount)
	var drained: int = before - after
	if drained > 0:
		target["energy"] = after
		float_text(popup_pos(target), "-%d nộ" % drained, Color(0.75, 0.6, 1.0), 18)
		refresh_unit(target)
		if not action_summary.is_empty() and int(action_summary.get("actor_uid", -1)) == int(source.get("uid", -1)):
			action_summary["energy_drained_total"] = int(action_summary.get("energy_drained_total", 0)) + drained
	return drained


func status_chance_succeeds(a: Dictionary, t: Dictionary, base_chance: float, hard_cc: bool = false, acc_bonus: float = 0.0) -> bool:
	var chain_factor: float = 1.0
	if hard_cc:
		var chain_count: int = int(t.get("cc_chain_count", 0))
		chain_factor = 1.0 if chain_count == 0 else 0.5 if chain_count == 1 else 0.25
	var hit_chance: float = clampf(base_chance * chain_factor + get_stat(a, "accuracy") + acc_bonus - get_stat(t, "effect_res"), 0.05, 0.95)
	return rng.randf() <= hit_chance


func apply_status(a: Dictionary, t: Dictionary, st: Dictionary) -> void:
	if not t["alive"]:
		return
	var kind: String = String(st.get("t", ""))
	var hard_cc_attempt: bool = kind in ["stun", "freeze", "petrify", "paralyze"]
	if st.has("chance") and not bool(st.get("guaranteed", false)):
		# Skill status and Garp's dispel share base-chance/resistance handling.
		if not status_chance_succeeds(a, t, float(st["chance"]), hard_cc_attempt):
			return
	if kind == "poison_immune":
		add_fx(t, {"t": "poison_immune", "turns": int(st.get("turns", 2)), "label": "Miễn nhiễm độc"})
		return
	if kind == "poison_mirror":
		add_fx(t, {"t": "poison_mirror", "turns": int(st.get("turns", 2)), "source_uid": int(a["uid"]), "label": "Phản độc"})
		return
	if kind == "exhaustion":
		add_fx(t, {"t": "exhaustion", "turns": int(st.get("turns", 1)), "label": "Kiệt sức"})
		add_fx(t, {"t": "mod", "stat": "spd", "pct": -0.2, "turns": int(st.get("turns", 1)), "label": "Kiệt sức · SPD-20%"})
		return
	if kind == "absorb_hits":
		add_fx(t, {"t": "absorb_hits", "turns": int(st.get("turns", 2)), "stacks": int(st.get("count", 2)), "pct": float(st.get("reflect", 0.3)), "source_uid": int(a["uid"]), "ignore_ult": bool(st.get("ignore_ult", true)), "label": st.get("label", "Đòn đánh bị hấp thụ")})
		return
	if kind == "heal_over_time":
		add_fx(t, {"t": "heal_over_time", "turns": st["turns"], "pct": float(st.get("pct", 0.0)), "scale": String(st.get("scale", "mag")), "source_uid": a["uid"], "label": st.get("label", "Hồi phục liên tục")})
		return
	if kind == "bleed" or kind == "burn" or kind == "magma_scorch" or kind == "shock":
		if kind == "burn" and (legacy_in(t, ["marco", "sabo", "ace", "akainu"]) or kit(t).is_immune_to(self, t, "burn")):
			float_text(popup_pos(t), "Miễn nhiễm Burn", Color(1, 0.7, 0.3), 18)
			return
		var dmg: int
		if kind == "bleed":
			if st.has("source_pct"):
				var source_power: float = float(st.get("source_atk_snapshot", attack_power(a, String(st.get("scale", "atk")))))
				dmg = int(source_power * float(st["source_pct"]))
			else:
				var pct: float = float(st.get("dmg_pct", 0.05))
				var cap: float = INF
				if st.has("cap_pct"):
					cap = float(attack_power(a, String(st.get("scale", "atk")))) * float(st["cap_pct"])
				dmg = int(minf(float(t["max_hp"]) * pct, cap))
		elif kind == "shock":
			dmg = int(attack_power(a, "mag") * float(st.get("pct", 0.25)))
		else:
			var scale_stat: String = String(st.get("scale", "mag" if kind == "magma_scorch" else a["main"]))
			var dot_pct: float = float(st.get("dmg_pct", st.get("pct", MAGMA_PCT if kind == "magma_scorch" else BURN_PCT)))
			var dot_cap: float = attack_power(a, scale_stat) * float(st.get("cap_pct", MAGMA_CAP if kind == "magma_scorch" else BURN_CAP))
			dmg = int(minf(float(t["max_hp"]) * dot_pct, dot_cap))
		var label = "Chảy máu" if kind == "bleed" else "Dung nham thiêu đốt" if kind == "magma_scorch" else "Điện giật" if kind == "shock" else "Thiêu đốt"
		add_fx(t, {"t": kind, "turns": st["turns"], "dmg": dmg, "source_uid": int(a["uid"]), "label": label})
		if kind == "magma_scorch":
			add_fx(t, {"t": "mod", "stat": "def", "pct": -0.15, "turns": st["turns"], "label": "DEF-15% (Dung nham)"})
		float_text(popup_pos(t), label, Color(1, 0.5, 0.3), 18)
	elif kind == "poison":
		if legacy_in(t, ["reiju", "magellan"]) or has_fx(t, "poison_immune") or kit(t).is_immune_to(self, t, "poison"):
			float_text(popup_pos(t), "Miễn nhiễm Độc", Color(1, 0.7, 0.3), 18)
			return
		if st.has("dmg_pct"):
			var amount: int = int(minf(float(t["max_hp"]) * float(st["dmg_pct"]), attack_power(a, String(st.get("scale", "mag"))) * float(st.get("cap_pct", 0.6))))
			var existing_poison: Dictionary = {}
			for old_fx in t["fx"]:
				if old_fx["t"] == "poison":
					existing_poison = old_fx
					break
			var add_n: int = int(st.get("stacks", 1))
			if existing_poison.is_empty():
				var init_s: Array = []
				for _k in mini(3, add_n):
					init_s.append(int(a["uid"]))
				t["fx"].append({"t": "poison", "turns": int(st.get("turns", 2)), "stacks": mini(3, add_n), "dmg": amount, "source_uid": int(a["uid"]), "sources": init_s, "label": "Độc", "key": "poison"})
			else:
				var srcs: Array = Array(existing_poison.get("sources", [])).duplicate()
				if srcs.is_empty():
					for _k in int(existing_poison.get("stacks", 1)):
						srcs.append(int(existing_poison.get("source_uid", -1)))
				for _k in add_n:
					srcs.append(int(a["uid"]))
				while srcs.size() > 3:
					srcs.pop_front()
				existing_poison["sources"] = srcs
				existing_poison["turns"] = maxi(int(existing_poison["turns"]), int(st.get("turns", 2)))
				existing_poison["stacks"] = mini(3, int(existing_poison.get("stacks", 1)) + add_n)
				existing_poison["dmg"] = maxi(int(existing_poison["dmg"]), amount)
				existing_poison["source_uid"] = int(a["uid"])
		else:
			apply_poison(a, t, int(st["stacks"]), float(st.get("cap_pct", 0.6)))
	elif kind == "petrify":
		if int(t.get("petrify_immune_turns", 0)) > 0 or not apply_hard_cc(a, t, "Hóa đá", int(st.get("turns", 1)), bool(st.get("guaranteed", false))):
			return
		if legacy(a, "boa_hancock"):
			a["stacks"]["petrification_mastery"] = mini(4, int(a["stacks"].get("petrification_mastery", 0)) + 1)
			if int(a.get("boa_energy_round", -1)) != current_round:
				a["boa_energy_round"] = current_round
				a["energy"] = mini(100, int(a["energy"]) + 10)
				refresh_unit(a)
		float_text(popup_pos(t), "HÓA ĐÁ!", Color(0.85, 0.7, 1.0), 22)
	elif kind == "chill":
		if legacy(t, "dragon") or int(t.get("chill_immune_turns", 0)) > 0:
			return
		var chill_stacks: int = mini(3, int(t.get("chill_stacks", 0)) + 1)
		t["chill_stacks"] = chill_stacks
		# Mỗi tầng là một hiệu ứng riêng (giảm chỉ số cộng dồn). Tầng cũ có thể hết hạn trước nên phải lấy
		# số thứ tự còn trống; trùng nhãn thì add_fx chỉ làm mới tầng đang có.
		var chill_index: int = 1
		while t["fx"].any(func(f): return f["t"] == "chill" and f["label"] == "Nhiễm lạnh x%d" % chill_index):
			chill_index += 1
		add_fx(t, {"t": "chill", "turns": int(st.get("turns", 2)), "label": "Nhiễm lạnh x%d" % chill_index})
		add_fx(t, {"t": "mod", "stat": "spd", "pct": -0.05, "turns": int(st.get("turns", 2)), "label": "Nhiễm lạnh SPD x%d" % chill_index})
		add_fx(t, {"t": "mod", "stat": "atk", "pct": -0.03, "turns": int(st.get("turns", 2)), "label": "Nhiễm lạnh ATK x%d" % chill_index})
		if chill_stacks >= 3:
			t["chill_stacks"] = 0
			for effect in t["fx"].duplicate():
				if effect["t"] == "chill" or (effect["t"] == "mod" and String(effect.get("label", "")).begins_with("Nhiễm lạnh")):
					t["fx"].erase(effect)
			apply_hard_cc(a, t, "Đóng Băng", 1, true)
			float_text(popup_pos(t), "ĐÓNG BĂNG!", Color(0.5, 0.9, 1.0), 24)
	elif kind == "confusion":
		add_fx(t, {"t": "confusion", "turns": st["turns"], "label": "Hỗn Loạn"})
		float_text(popup_pos(t), "HỖN LOẠN!", Color(0.9, 0.55, 1.0), 22)
	elif kind in ["stun", "freeze", "paralyze"]:
		if kind == "freeze" and (legacy(t, "aokiji") or kit(t).is_immune_to(self, t, "freeze")):
			float_text(popup_pos(t), "Miễn nhiễm Đóng Băng", Color(0.7, 0.9, 1.0), 18)
			return
		var label: String = "Choáng" if kind == "stun" else "Đóng Băng" if kind == "freeze" else "Tê Liệt"
		if not apply_hard_cc(a, t, label, int(st["turns"]), bool(st.get("guaranteed", false))):
			return
		float_text(popup_pos(t), label + "!", Color(1, 1, 0.3), 22)
	elif kind == "taunt":
		add_fx(t, {"t": "taunt", "turns": st["turns"], "source_uid": a["uid"], "label": "Khiêu khích"})
		float_text(popup_pos(t), "Khiêu khích!", Color(1.0, 0.65, 0.35), 20)
	elif kind == "energy_down":
		t["energy"] = maxi(0, int(t["energy"]) - int(st.get("amount", 0)))
		float_text(popup_pos(t), "-%d nộ" % int(st.get("amount", 0)), Color(0.75, 0.6, 1.0), 18)
		refresh_unit(t)
	elif kind == "fear":
		add_fx(t, {"t": "mod", "stat": "dealt", "pct": -FEAR_PCT, "turns": st["turns"], "label": "Sợ hãi"})
		float_text(popup_pos(t), "Sợ hãi!", Color(0.8, 0.6, 1.0), 22)
	else:
		if kind == "mod" and (legacy(t, "dragon") or kit(t).is_immune_to(self, t, "spd_down")) and String(st.get("stat", "")) == "spd" and float(st.get("pct", 0.0)) < 0.0:
			return
		add_fx(t, st.duplicate())   # mod, reflect, counter...


## Xóa tối đa n hiệu ứng bất lợi theo thứ tự ưu tiên, kể cả khống chế cứng; trả về số hiệu ứng đã xóa.
## 1 Choáng/Đóng băng/Hóa đá/Tê liệt · 2 Câm lặng/Hỗn loạn/Khiêu khích · 3 Giảm hồi phục · 4 DoT · 5 còn lại.
func cleanse_ordered_list(t: Dictionary, n: int) -> Array:
	var ranked: Array = []
	for f in t["fx"]:
		if not is_cleansable_debuff(f):
			continue
		var k: String = String(f["t"])
		var rank: int = 5
		if is_hard_cc_effect(f) or k == "petrify":
			rank = 1
		elif k in ["silence", "confusion", "taunt"]:
			rank = 2
		elif k == "mod" and String(f.get("stat", "")) == "heal_in":
			rank = 3
		elif is_dot_effect(f):
			rank = 4
		ranked.append([rank, f])
	ranked.sort_custom(func(x: Array, y: Array): return x[0] < y[0])
	var removed_list: Array = []
	for entry in ranked:
		if removed_list.size() >= n:
			break
		t["fx"].erase(entry[1])
		removed_list.append(entry[1])
	if not removed_list.is_empty():
		float_text(popup_pos(t), "Giải hiệu ứng", Color(0.7, 1, 0.9), 18)
		trigger_law_cleanse_passive(t)
		trigger_reiju_cleanse_passive(int(t["team"]), removed_list.size())
	return removed_list


func cleanse_ordered(t: Dictionary, n: int) -> int:
	return cleanse_ordered_list(t, n).size()


func cleanse(t: Dictionary, n: int) -> void:
	var removed = 0
	var i = 0
	while removed < n and i < t["fx"].size():
		if is_negative(t["fx"][i]) and not is_hard_cc_effect(t["fx"][i]):
			t["fx"].remove_at(i)
			removed += 1
		else:
			i += 1
	if removed > 0:
		float_text(popup_pos(t), "Giải hiệu ứng", Color(0.7, 1, 0.9), 18)
		trigger_law_cleanse_passive(t)
		trigger_reiju_cleanse_passive(int(t["team"]), removed)


func cleanse_hard_cc(t: Dictionary, n: int) -> int:
	var removed := 0
	var i := 0
	while removed < n and i < t["fx"].size():
		if is_hard_cc_effect(t["fx"][i]):
			t["fx"].remove_at(i)
			removed += 1
		else:
			i += 1
	if removed > 0:
		float_text(popup_pos(t), "Giải khống chế", Color(0.7, 1, 0.9), 18)
		trigger_law_cleanse_passive(t)
	return removed


func dispel_list(t: Dictionary, n: int, priority_defensive: bool = false) -> Array:
	var ranked: Array = []
	for f in t["fx"]:
		if not is_dispellable_buff(f):
			continue
		var prio: int = 4
		if priority_defensive:
			var k: String = String(f.get("t", ""))
			if k == "mod":
				var st: String = String(f.get("stat", ""))
				var pct: float = float(f.get("pct", 0.0))
				if st in ["taken", "taken_phys", "taken_direct"] and pct < 0.0:
					prio = 0
				elif st == "def" and pct > 0.0:
					prio = 1
				elif st in ["effect_res", "evasion"] and pct > 0.0:
					prio = 2
			elif k in ["block", "guard"]:
				prio = 1
		ranked.append([prio, f])
	if priority_defensive:
		ranked.sort_custom(func(x: Array, y: Array): return x[0] < y[0])
	var removed_list: Array = []
	for entry in ranked:
		if removed_list.size() >= n:
			break
		t["fx"].erase(entry[1])
		removed_list.append(entry[1])
	if not removed_list.is_empty():
		float_text(popup_pos(t), "Xóa hiệu ứng có lợi", Color(1.0, 0.7, 0.35), 18)
		if not action_summary.is_empty():
			action_summary["dispelled_count"] = int(action_summary.get("dispelled_count", 0)) + removed_list.size()
	return removed_list


func dispel(t: Dictionary, n: int) -> void:
	var removed := 0
	var i := 0
	while removed < n and i < t["fx"].size():
		if not is_negative(t["fx"][i]) and not bool(t["fx"][i].get("undispellable", false)):
			t["fx"].remove_at(i)
			removed += 1
		else:
			i += 1
	if removed > 0:
		float_text(popup_pos(t), "Xóa hiệu ứng có lợi", Color(1.0, 0.7, 0.35), 18)


func dispel_garp_defensive(a: Dictionary, t: Dictionary) -> void:
	if not t["alive"] or not status_chance_succeeds(a, t, 1.0):
		return
	var best_index: int = -1
	var best_priority: int = 99
	for i in range(t["fx"].size()):
		var effect: Dictionary = t["fx"][i]
		if is_negative(effect) or bool(effect.get("hidden", false)) or bool(effect.get("undispellable", false)) or bool(effect.get("permanent", false)):
			continue
		var priority: int = 4
		if effect["t"] == "mod":
			var stat: String = String(effect.get("stat", ""))
			var pct: float = float(effect.get("pct", 0.0))
			if stat in ["taken", "taken_phys", "taken_direct"] and pct < 0.0:
				priority = 0
			elif stat == "def" and pct > 0.0:
				priority = 1
			elif stat == "effect_res" and pct > 0.0:
				priority = 2
			elif stat in ["atk", "mag", "spd", "crit", "crit_dmg"] and pct > 0.0:
				priority = 3
		if priority < best_priority:
			best_priority = priority
			best_index = i
	if best_index < 0:
		return
	var removed: Dictionary = t["fx"].pop_at(best_index)
	float_text(popup_pos(t), "Phá %s" % String(removed.get("label", "hiệu ứng có lợi")), Color(1.0, 0.7, 0.35), 18)


func detonate_dot(target: Dictionary, kind: String, label: String, color: Color) -> int:
	for effect in target["fx"]:
		if effect["t"] == kind:
			var burst: int = int(effect.get("dmg", 0)) * int(effect.get("stacks", 1))
			if burst > 0:
				apply_damage(target, burst, true, int(effect.get("source_uid", -1)))
				float_text(popup_pos(target), "%s %d" % [label, burst], color, 20)
			effect["turns"] = int(effect.get("turns", 1)) - 1
			if int(effect["turns"]) <= 0:
				target["fx"].erase(effect)
			return burst
	return 0


func unit_has_healing_skill(unit: Dictionary) -> bool:
	for skill in unit.get("skills", {}).values():
		if skill.has("heal") or skill.has("team_heal") or skill.has("self_heal") or skill.has("heal_lowest_ally") or skill.has("lifesteal"):
			return true
	return false


func heal_unit(src: Dictionary, t: Dictionary, amount: float) -> int:
	if not t["alive"]:
		return 0
	if amount <= 0.0:
		return 0
	var passive_heal_bonus: float = 0.15 if legacy(src, "marco") else 0.15 if (legacy(src, "chopper") or legacy(src, "ivankov")) else 0.25 if legacy(src, "mansherry") else 0.2 if legacy(src, "shirahoshi") else 0.12 if legacy(src, "vivi") else 0.0
	var vivi_trigger: bool = legacy(src, "vivi") and hp_frac(t) < 0.4 and int(src.get("vivi_shield_round", -1)) != current_round
	var target_heal_in: float = fx_sum(t, "heal_in") - (0.30 if has_fx(t, "oden_scar_draft") else 0.25 if has_fx(t, "oden_scar") else 0.0)
	var amt = amount * (1.0 + passive_heal_bonus + fx_sum(src, "heal_out")) * maxf(0.0, 1.0 + target_heal_in) * BattleRules.heal_factor(self, int(t["team"]))
	var gained = mini(int(amt), t["max_hp"] - t["hp"])
	t["hp"] += gained
	if gained > 0 and (is_draft(src) or unit_has_healing_skill(src)):
		src["combat_stats"]["healing"] = int(src["combat_stats"].get("healing", 0)) + gained
	if gained > 0 and legacy(src, "mansherry") and not bool(src.get("mansherry_hot_tick", false)):
		add_fx(t, {"t": "heal_over_time", "pct": 0.1, "scale": "mag", "turns": 1, "source_uid": int(src["uid"]), "label": "Giọt lệ tiên"})
	if gained > 0 and legacy(src, "ivankov"):
		var hormone_stacks: int = mini(3, int(t["stacks"].get("hormone", 0)) + 1)
		t["stacks"]["hormone"] = hormone_stacks
	if gained > 0 and vivi_trigger:
		src["vivi_shield_round"] = current_round
		add_shield(t, int(attack_power(src, "mag") * 0.3))
	refresh_unit(t)
	float_text(popup_pos(t), "+%d" % gained, Color(0.4, 1.0, 0.5), 24)
	return gained


func add_shield(t: Dictionary, amount: int) -> void:
	if not t["alive"]:
		return
	var gained: int = maxi(0, int(round(float(maxi(0, amount)) * maxf(0.0, 1.0 + fx_sum(t, "shield_value")) * BattleRules.shield_factor(self, int(t["team"])))))
	t["shield"] += gained
	refresh_unit(t)
	float_text(popup_pos(t), "Khiên +%d" % t["shield"], Color(0.6, 0.85, 1.0), 20)


# ======================================================================
#  SÁT THƯƠNG
# ======================================================================
func apply_damage(t: Dictionary, amount: int, ignore_shield: bool, source_uid: int = -1, opts: Dictionary = {}) -> void:
	var was_alive: bool = bool(t["alive"])
	var rem = amount
	# Tích sát thương: một phần sát thương nhận vào (trước Lá Chắn) dồn vào kho để xả ra sau.
	if float(t.get("store_pct", 0.0)) > 0.0 and source_uid >= 0 and source_uid != int(t["uid"]):
		add_store(t, int(round(float(amount) * float(t["store_pct"]))))
	if not ignore_shield and t["shield"] > 0:
		var shield_damage_mult: float = maxf(1.0, float(opts.get("shield_damage_mult", 1.0)))
		var shield_impact: int = int(round(float(rem) * shield_damage_mult))
		var absorbed = mini(t["shield"], shield_impact)
		t["shield"] -= absorbed
		if absorbed > 0 and not bool(opts.get("extra", false)) and source_uid >= 0 and not action_summary.is_empty() and int(action_summary.get("actor_uid", -1)) == source_uid:
			var shield_src: Dictionary = find_unit(source_uid)
			if not shield_src.is_empty() and int(shield_src["team"]) != int(t["team"]):
				action_summary["shield_dmg_total"] = int(action_summary.get("shield_dmg_total", 0)) + absorbed
		# Kabutowari's bonus improves shield impact; spillover remains bounded by base damage.
		rem = maxi(0, int(rem) - int(round(float(absorbed) / shield_damage_mult)))
		consume_shield_layers(t, absorbed, source_uid)
	if not ignore_shield and source_uid >= 0:
		for mirror in t["fx"]:
			if mirror["t"] != "poison_mirror":
				continue
			if bool(mirror.get("draft_mirror", false)):
				if bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
					continue
				var owner_u: Dictionary = find_unit(int(mirror.get("source_uid", -1)))
				if owner_u.is_empty() or int(owner_u.get("mirror_trigger_round", -1)) == current_round:
					continue
				var attacker_u: Dictionary = find_unit(source_uid)
				if not attacker_u.is_empty() and attacker_u["alive"] and int(attacker_u["team"]) != int(t["team"]):
					owner_u["mirror_trigger_round"] = current_round
					apply_status(owner_u, attacker_u, {"t": "poison", "turns": 2, "stacks": 1, "chance": float(mirror.get("chance", 0.85))})
					break
				continue
			if int(mirror.get("last_round", -1)) == current_round:
				continue
			for attacker in units:
				if int(attacker["uid"]) == source_uid and attacker["alive"]:
					mirror["last_round"] = current_round
					apply_status(t, attacker, {"t": "poison", "turns": 2, "stacks": 1})
					break
			break
	if rem > 0 and legacy(t, "zoro"):
		t["stacks"]["ashura"] = mini(3, stack(t, "ashura") + 1)
		if t["stacks"]["ashura"] > 1:
			float_text(popup_pos(t), "Ý chí x%d" % t["stacks"]["ashura"], Color(0.5, 1.0, 0.6), 16)
	var was_lethal: bool = rem >= int(t["hp"]) and int(t["hp"]) > 0
	if rem > 0:
		rem = kit(t).before_hp_loss(self, t, rem, source_uid)
	if rem > 0 and legacy(t, "marco") and int(t.get("phoenix_flames", 0)) > 0:
		t["phoenix_flames"] -= 1
		var phoenix_heal: int = int(round(float(rem) * 0.08))
		rem = 0
		heal_unit(t, t, phoenix_heal)
		var team_mates: Array = alive_units(int(t["team"]))
		team_mates.erase(t)
		if not team_mates.is_empty():
			heal_unit(t, lowest_ratio(team_mates), attack_power(t, "mag") * 0.4)
		float_text(popup_pos(t), "Phoenix Flame", Color(0.4, 0.9, 1.0), 18)
	if rem >= int(t["hp"]) and legacy(t, "zoro") and not t.get("saved_once", false):
		t["saved_once"] = true
		rem = maxi(0, int(t["hp"]) - 1)
		t["energy"] = mini(100, int(t["energy"]) + 50)
		cleanse(t, 99)
		add_log("Zoro kích hoạt Unbreakable Will, giữ lại 1 HP!")
	if was_lethal and rem < int(t["hp"]):
		t["death_save_action_id"] = action_id
	var hp_before_damage: int = int(t["hp"])
	t["hp"] = maxi(0, t["hp"] - rem)
	var hp_damage: int = maxi(0, hp_before_damage - int(t["hp"]))
	if hp_damage > 0:
		t["combat_stats"]["damage_taken"] = int(t["combat_stats"].get("damage_taken", 0)) + hp_damage
		if legacy(t, "big_mom") and hp_frac(t) < 0.4 and not bool(t.get("big_mom_rage", false)):
			t["big_mom_rage"] = true
			add_fx(t, {"t": "mod", "stat": "mag", "pct": 0.15, "turns": 999, "label": "Soul Rage · MAG+15%"})
			add_fx(t, {"t": "mod", "stat": "def", "pct": 0.1, "turns": 999, "label": "Soul Rage · DEF+10%"})
		for guardian in units:
			if legacy(guardian, "chopper") and guardian["alive"] and int(guardian["team"]) == int(t["team"]) and int(guardian.get("guard_point_used", 0)) == 0 and hp_frac(t) < 0.4:
				guardian["guard_point_used"] = 1
				add_shield(t, int(attack_power(guardian, "mag") * 1.1))
				add_fx(t, {"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "Guard Point · DEF+15%"})
				break
		if source_uid >= 0:
			for source in units:
				if int(source["uid"]) == source_uid:
					source["combat_stats"]["damage_dealt"] = int(source["combat_stats"].get("damage_dealt", 0)) + hp_damage
					break
		if source_uid >= 0:
			for source in units:
				if int(source["uid"]) == source_uid and source["alive"] and legacy(source, "big_mom"):
					heal_unit(source, source, float(hp_damage) * 0.05)
					break
	if hp_damage > 0 and was_alive:
		kit(t).after_hp_loss(self, t, hp_damage, source_uid)
	if _is_training() and t["id"] == "training_dummy" and t["hp"] <= 0:
		t["hp"] = t["max_hp"]
		t["shield"] = 0
		t["fx"].clear()
		t["stacks"].clear()
		refresh_unit(t)
		return
	if t["hp"] <= 0 and t["alive"]:
		t["alive"] = false  # Quan trọng: loại khỏi đội sống và không chọn làm mục tiêu nữa.
		t["killed_by_uid"] = source_uid
		for visual_key in ["kaido_burn_fx", "kaido_guard_fx", "kaido_passive_fx"]:
			var visual = t.get(visual_key, null)
			if visual is Node2D and is_instance_valid(visual):
				visual.queue_free()
			t[visual_key] = null
		var audio := _audio()
		if audio != null and not instant and not simulating:
			audio.call("play_sfx", "ko")
		animate_death(t)
		trigger_enemy_death_passives(t)
		t["shield_layers"] = []
		kit(t).on_death(self, t)
		if legacy(t, "law"):
			var aura_prefix: String = "ROOM"
			for ally in units:
				if int(ally["team"]) != int(t["team"]):
					continue
				for effect in ally["fx"].duplicate():
					if String(effect.get("label", "")).begins_with(aura_prefix):
						ally["fx"].erase(effect)
		if legacy(t, "marco"):
			var share_damage: int = int(round(float(amount) * 0.3 / maxi(1, alive_units(1 - int(t["team"])).size())))
			for enemy in alive_units(1 - int(t["team"])):
				apply_damage(enemy, share_damage, true, int(t["uid"]))
			add_log("Marco phản lại 30% sát thương nhận vào trước khi gục ngã!")
	refresh_unit(t)


func animate_death(t: Dictionary) -> void:
	if instant:
		return
	var node = t["node"]

	var tw = create_tween()
	tw.set_parallel(true)

	tw.tween_property(
		node,
		"modulate:a",
		0.0,
		0.6
	)

	tw.tween_property(
		node,
		"rotation",
		deg_to_rad(15),
		0.6
	)

	tw.tween_property(
		node,
		"position:y",
		node.position.y + 35,
		0.6
	)

	tw.tween_property(
		node,
		"scale",
		Vector2(0.7, 0.7),
		0.6
	)

	tw.chain().tween_callback(func():
		node.visible = false
	)
	t["death_tween"] = tw


func revive_ally(src: Dictionary, hp_pct: float, once: bool = true) -> bool:
	if once and bool(src.get("revive_used", false)):
		return false
	var fallen: Array = units.filter(func(unit: Dictionary):
		return int(unit["team"]) == int(src["team"]) and not bool(unit["alive"])
	)
	if fallen.is_empty():
		return false
	fallen.sort_custom(func(a: Dictionary, b: Dictionary): return int(a["slot"]) < int(b["slot"]))
	var target: Dictionary = fallen[0]
	var death_tween = target.get("death_tween")
	if death_tween is Tween and death_tween.is_running():
		death_tween.kill()
	target["alive"] = true
	target["hp"] = maxi(1, int(round(float(target["max_hp"]) * maxf(0.0, hp_pct))))
	if is_draft(src) or unit_has_healing_skill(src):
		src["combat_stats"]["healing"] = int(src["combat_stats"].get("healing", 0)) + int(target["hp"])
	target["shield"] = 0
	for effect in target["fx"].duplicate():
		if is_negative(effect):
			target["fx"].erase(effect)
	target["node"].visible = true
	target["node"].position = target["home"]
	target["node"].rotation = 0.0
	target["node"].scale = Vector2.ONE
	target["node"].modulate.a = 1.0
	if once:
		src["revive_used"] = true
	refresh_unit(target)
	if src["id"] == "marco":
		spawn_marco_ally_pulse(target)
	else:
		spawn_skill_vfx(unit_center(target), "heal", Color(0.4, 0.9, 1.0, 0.95), 110.0, 0.65)
	float_text(popup_pos(target), "HỒI SINH!", Color(0.5, 1.0, 0.9), 26)
	add_log("%s hồi sinh %s với %d%% HP!" % [src["name"], target["name"], round(hp_pct * 100.0)])
	return true


## Hồi sinh đúng một đồng đội đã gục với lượng HP xác định (không khôi phục quyền chống chí tử/nội tại 1 lần/trận).
func revive_specific_ally(src: Dictionary, target: Dictionary, hp_amount: float, once: bool = true) -> bool:
	if once and bool(src.get("revive_used", false)):
		return false
	if target.is_empty() or bool(target["alive"]) or int(target["team"]) != int(src["team"]):
		return false
	var death_tween = target.get("death_tween")
	if death_tween is Tween and death_tween.is_running():
		death_tween.kill()
	target["alive"] = true
	var revived_hp: int = clampi(int(round(hp_amount * BattleRules.heal_factor(self, int(target["team"])))), 1, int(target["max_hp"]))
	target["hp"] = revived_hp
	target["energy"] = 0
	if is_draft(src) or unit_has_healing_skill(src):
		src["combat_stats"]["healing"] = int(src["combat_stats"].get("healing", 0)) + revived_hp
	target["shield"] = 0
	target["shield_layers"] = []
	for effect in target["fx"].duplicate():
		if is_negative(effect):
			target["fx"].erase(effect)
	target["node"].visible = true
	target["node"].position = target["home"]
	target["node"].rotation = 0.0
	target["node"].scale = Vector2.ONE
	target["node"].modulate.a = 1.0
	if once:
		src["revive_used"] = true
	refresh_unit(target)
	if src["id"] == "marco":
		spawn_marco_ally_pulse(target)
	else:
		spawn_skill_vfx(unit_center(target), "heal", Color(0.4, 0.9, 1.0, 0.95), 110.0, 0.65)
	float_text(popup_pos(target), "HỒI SINH!", Color(0.5, 1.0, 0.9), 26)
	add_log("%s hồi sinh %s với %d HP!" % [src["name"], target["name"], revived_hp])
	return true


func trigger_doflamingo_thread(team: int) -> void:
	for unit in units:
		if legacy(unit, "doflamingo") and unit["alive"] and int(unit["team"]) == team:
			unit["stacks"]["awakening_thread"] = mini(4, int(unit["stacks"].get("awakening_thread", 0)) + 1)
			return


func trigger_enemy_death_passives(victim: Dictionary) -> void:
	for unit in units:
		if not unit["alive"] or int(unit["team"]) == int(victim["team"]):
			continue
		if legacy(unit, "teach"):
			var core: int = int(unit["stacks"].get("darkness_core", 0))
			if core < 3:
				unit["stacks"]["darkness_core"] = core + 1
				unit["mag"] += int(round(float(get_stat(victim, "mag")) * 0.15))
				float_text(popup_pos(unit), "Darkness Core x%d" % (core + 1), Color(0.55, 0.4, 0.9), 18)
		elif legacy(unit, "shanks"):
			grant_self_energy(unit, 25)


func trigger_reiju_cleanse_passive(team: int, removed: int) -> void:
	for reiju in units:
		if not legacy(reiju, "reiju") or not reiju["alive"] or int(reiju["team"]) != team:
			continue
		var used: int = int(reiju.get("reiju_cleanse_energy", 0))
		var gain: int = mini(removed * 4, 12 - used)
		if gain > 0:
			reiju["reiju_cleanse_energy"] = used + gain
			reiju["energy"] = mini(100, int(reiju["energy"]) + gain)
			reiju["stacks"]["poison_absorption"] = mini(4, int(reiju["stacks"].get("poison_absorption", 0)) + 1)
			refresh_unit(reiju)


func trigger_shirahoshi_oath(team: int) -> void:
	for princess in units:
		if not legacy(princess, "shirahoshi") or not princess["alive"] or int(princess["team"]) != team:
			continue
		var oath: int = int(princess["stacks"].get("sea_king_oath", 0))
		if oath < 3:
			princess["stacks"]["sea_king_oath"] = oath + 1
		if int(princess["stacks"].get("sea_king_oath", 0)) >= 3 and int(princess.get("sea_oath_last_round", -1)) != current_round:
			princess["stacks"]["sea_king_oath"] = 0
			princess["sea_oath_last_round"] = current_round
			for ally in alive_units(team):
				heal_unit(princess, ally, attack_power(princess, "mag") * 0.7)
			princess["energy"] = mini(100, int(princess["energy"]) + 15)
			add_log("Lời Thề Hải Vương hồi phục toàn đội!")


func trigger_law_cleanse_passive(target: Dictionary) -> void:
	for law in units:
		if not legacy(law, "law") or not law["alive"] or int(law["team"]) != int(target["team"]):
			continue
		if int(target.get("last_law_shield_round", -1)) == current_round:
			return
		target["last_law_shield_round"] = current_round
		add_shield(target, int(attack_power(law, "mag") * 0.45))
		return


func on_crit(a: Dictionary) -> void:
	if legacy(a, "shanks"):
		a["stacks"]["haki"] = mini(4, stack(a, "haki") + 1)
		float_text(popup_pos(a), "Haki x%d" % stack(a, "haki"), Color(1, 0.4, 0.4), 16)


# a đánh t. stat_key: "atk" hoặc "mag". opts: {"extra": true} = đòn phụ (phản đòn...), không né/chí mạng/kích nội tại
func deal_damage(a: Dictionary, t: Dictionary, stat_key: String, mult: float, ign: float, opts: Dictionary) -> int:
	if not t["alive"]:
		return 0
	if not opts.has("stat"):
		# Kit đọc opts.stat để phân biệt sát thương vật lý (atk) và phép (mag).
		opts = opts.duplicate()
		opts["stat"] = stat_key
	var is_extra = opts.get("extra", false)

	# Né tránh
	if not is_extra:
		var ev: float = clampf(get_stat(t, "evasion") - get_stat(a, "accuracy") + (0.22 if legacy(t, "buggy") else 0.0), 0.0, 0.8)
		if ev > 0.0 and rng.randf() < ev:
			float_text(popup_pos(t), "NÉ!", Color(0.6, 0.9, 1.0), 26)
			if legacy(t, "buggy"):
				if int(t.get("buggy_energy_round", -1)) != current_round:
					t["buggy_energy_round"] = current_round
					t["energy"] = mini(100, int(t["energy"]) + 10)
				try_buggy_dodge_counter(t, a)
				refresh_unit(t)
			kit(t).on_dodge(self, a, t, opts)
			if not bool(opts.get("zoro_followup", false)) and not action_summary.is_empty() and int(action_summary.get("actor_uid", -1)) == int(a["uid"]):
				action_summary["dodged_actor"] = true
			try_dodge_counter(t, a)
			return 0

	var out_mod: Dictionary = kit(a).modify_outgoing(self, a, t, opts)
	if float(out_mod.get("shield_damage_mult", 1.0)) > float(opts.get("shield_damage_mult", 1.0)):
		opts = opts.duplicate()
		opts["shield_damage_mult"] = float(out_mod["shield_damage_mult"])
	var eff_ign: float = ign + float(out_mod.get("ignore_def", 0.0))
	var base_power: float = float(out_mod["power_snapshot"]) if out_mod.has("power_snapshot") else float(opts.get("power_snapshot", attack_power(a, stat_key)))
	var power = base_power * mult * float(out_mod.get("mult_scale", 1.0))
	var def_eff = get_stat(t, "def") * (1.0 - clampf(eff_ign, 0.0, 0.9))
	var dmg = power * (1.0 - def_eff / (def_eff + 4000.0))
	var dealt = 1.0 + fx_sum(a, "dealt") + (fx_sum(a, "dealt_direct") if not is_extra else 0.0) + 0.05 * stack(a, "haki") + float(out_mod.get("dealt", 0.0))
	if not is_extra:
		for ally_owner in units:
			if int(ally_owner["team"]) == int(a["team"]) and int(ally_owner["uid"]) != int(a["uid"]):
				var ally_mod: Dictionary = kit(ally_owner).modify_ally_outgoing(self, ally_owner, a, t, opts)
				dealt += float(ally_mod.get("dealt", 0.0))
	var taken = 1.0 + fx_sum(t, "taken")
	# Che chắn: hàng sau nhận ít sát thương hơn khi hàng trước của đội còn người (trừ đòn xuyên hàng).
	if not is_front_slot(int(t.get("slot", 0))) and not bool(opts.get("pierce", false)) and has_frontline(int(t["team"])):
		taken -= BACKROW_COVER
	if not is_extra and not bool(opts.get("redirected", false)):
		taken += fx_sum(t, "taken_direct")
	if legacy(t, "buggy") and bool(opts.get("single_target_action", false)):
		taken -= 0.15
	taken += kit(t).taken_bonus(self, a, t, opts)
	if stat_key == "atk":
		taken += fx_sum(t, "taken_phys")
	dmg *= maxf(dealt, 0.1) * maxf(taken, 0.1) * BattleRules.damage_factor(self, opts, t, a)

	var crit = false
	var crit_aura_rate := 0.0
	var crit_aura_dmg := 0.0
	if not is_extra:
		var crit_target: Dictionary = t
		var blk_check: Dictionary = find_block_interceptor(t, opts)
		if blk_check.has("protector"):
			crit_target = blk_check["protector"]
		for aura_u in units:
			if aura_u["alive"] and int(aura_u["team"]) == int(crit_target["team"]):
				var cm: Dictionary = kit(aura_u).modify_ally_incoming_crit(self, aura_u, a, crit_target, opts)
				crit_aura_rate += float(cm.get("crit", 0.0))
				crit_aura_dmg += float(cm.get("crit_dmg", 0.0))
	var base_crit: float = float(out_mod["crit_snapshot"]) if out_mod.has("crit_snapshot") else float(opts.get("crit_snapshot", get_stat(a, "crit")))
	var crit_chance: float = clampf(base_crit + float(opts.get("crit_chance_bonus", 0.0)) + float(out_mod.get("crit", 0.0)) + crit_aura_rate, 0.0, 1.0)
	if bool(opts.get("force_crit", false)) or bool(out_mod.get("force_crit", false)) or rng.randf() < crit_chance:
		crit = true
		var base_cdmg: float = float(out_mod["crit_dmg_snapshot"]) if out_mod.has("crit_dmg_snapshot") else float(opts.get("crit_dmg_snapshot", get_stat(a, "crit_dmg")))
		dmg *= maxf(1.0, base_cdmg + float(opts.get("crit_dmg_bonus", 0.0)) + float(out_mod.get("crit_dmg", 0.0)) + crit_aura_dmg)
		on_crit(a)
	# flat_bonus: sát thương cộng thêm cố định (không nhân chí mạng), vẫn chịu DEF và các hệ số tăng/giảm sát thương.
	if opts.has("flat_bonus"):
		dmg += float(opts["flat_bonus"]) * (1.0 - def_eff / (def_eff + 4000.0)) * maxf(dealt, 0.1) * maxf(taken, 0.1)

	# Hiệu ứng chém kiếm ở người ra đòn (đòn phép dùng VFX riêng tại mục tiêu).
	if not is_extra and a["main"] == "atk" and not a.get("casting_animation", false):
		var dir = 1 if a["team"] == 0 else -1
		show_slash(a, dir, crit)
	dmg *= rng.randf_range(0.95, 1.05)
	var final_dmg = maxi(1, int(dmg))
	# Hắc Ám Hấp Thụ (Ultimate của Teach) gắn lên KẺ RA ĐÒN: các đòn tấn công kế tiếp của họ
	# nhắm vào đội của Teach bị hấp thụ và phản lại một phần sát thương cho chính họ.
	for absorb_fx in a["fx"].duplicate():
		if is_extra or absorb_fx["t"] != "absorb_hits" or (bool(absorb_fx.get("ignore_ult", true)) and bool(opts.get("is_ultimate", false))):
			continue
		var absorb_source: Dictionary = {}
		for candidate in units:
			if int(candidate["uid"]) == int(absorb_fx.get("source_uid", -1)):
				absorb_source = candidate
				break
		if absorb_source.is_empty() or int(absorb_source["team"]) != int(t["team"]):
			continue
		absorb_fx["stacks"] = int(absorb_fx.get("stacks", 1)) - 1
		if int(absorb_fx["stacks"]) <= 0:
			a["fx"].erase(absorb_fx)
		var reflected_damage: int = int(round(float(final_dmg) * float(absorb_fx.get("pct", 0.3))))
		if reflected_damage > 0:
			apply_damage(a, reflected_damage, true, int(absorb_source["uid"]))
			float_text(popup_pos(a), "Phản chấn %d" % reflected_damage, Color(0.55, 0.7, 1.0), 20)
		float_text(popup_pos(t), "Hấp thụ", Color(0.55, 0.4, 0.9), 18)
		refresh_unit(a)
		return 0

	var old_shield: int = int(t["shield"])
	# Gánh sát thương: Chặn đòn và Hộ vệ chuyển một phần (hoặc toàn bộ) đòn sang người bảo vệ.
	final_dmg = redirect_damage(a, t, final_dmg, opts)
	if final_dmg <= 0:
		return 0
	# Đồng đội của t có thể hóa giải bớt phần t phải nhận (trước Lá Chắn), ví dụ Hải Lưu Bảo Hộ của Jinbei.
	# (Đồng đội bản nháp đã chạy trước Hộ vệ ở redirect_damage.)
	for ally in units:
		if ally["alive"] and not is_draft(ally) and int(ally["team"]) == int(t["team"]) and int(ally["uid"]) != int(t["uid"]):
			final_dmg = kit(ally).modify_ally_incoming(self, ally, a, t, final_dmg, opts)
	if not is_extra and not bool(opts.get("redirected", false)):
		for aura_u in units:
			if aura_u["alive"] and int(aura_u["team"]) == int(t["team"]):
				final_dmg = kit(aura_u).modify_ally_post_redirect(self, aura_u, a, t, final_dmg, opts)
	final_dmg = kit(t).modify_incoming(self, a, t, final_dmg, opts)
	var hp_before_direct: int = int(t["hp"])
	apply_damage(t, final_dmg, false, int(a["uid"]), opts)
	var actual_hp_loss: int = maxi(0, hp_before_direct - int(t["hp"]))
	if actual_hp_loss > 0 and not bool(opts.get("extra", false)) and not bool(opts.get("redirected", false)):
		kit(t).after_direct_hp_loss(self, a, t, actual_hp_loss, opts)
		# Hai bên cùng một nhân vật thì dùng chung một kit, và kit đã xử lý cả hai vai ở lần gọi trên.
		if kit(a) != kit(t):
			kit(a).after_direct_hp_loss(self, a, t, actual_hp_loss, opts)
		BattleRules.on_hit_landed(self, a, actual_hp_loss, opts)
		if not bool(opts.get("zoro_followup", false)) and not action_summary.is_empty():
			var hl: Dictionary = action_summary.get("hp_lost_by_uid", {})
			hl[int(t["uid"])] = int(hl.get(int(t["uid"]), 0)) + actual_hp_loss
			action_summary["hp_lost_by_uid"] = hl
	kit(t).after_hit_taken(self, a, t, final_dmg, old_shield, opts)
	if final_dmg > 0 and not is_extra and not bool(opts.get("redirected", false)):
		if not bool(opts.get("zoro_followup", false)) and not action_summary.is_empty() and int(action_summary.get("actor_uid", -1)) == int(a["uid"]) and int(t["team"]) != int(a["team"]):
			action_summary["had_direct_hit"] = true
		var k_a: CharacterKit = kit(a)
		if k_a.has_method("on_hit_dealt"):
			var dealt_opts: Dictionary = opts.duplicate()
			dealt_opts["target_old_shield"] = old_shield
			k_a.call("on_hit_dealt", self, a, t, final_dmg, dealt_opts)
	if legacy(a, "garp") and not is_extra and ((old_shield > 0 and int(t["shield"]) <= 0) or not t["alive"]):
		# Attribute qualifying events to this cast; the passive pays out only once after it resolves.
		a["garp_qualified_action_id"] = action_id
	if crit:
		trigger_shirahoshi_oath(int(t["team"]))
	var audio := _audio()
	if audio != null and not instant and not simulating:
		audio.call("play_hit", String(a["id"]), String(a["main"]), crit)
		if crit and hud != null:
			hud.impact(unit_center(t), String(audio.call("hit_sound", String(a["id"]), String(a["main"]))))
	float_text(popup_pos(t), str(final_dmg) + (" !" if crit else ""),
		Color(1, 0.9, 0.2) if crit else Color.WHITE, 34 if crit else 24)
	
	
	# Phản ứng nhận sát thương
	if not is_extra and t["alive"]:
		var dir: int = 1 if a["team"] == 0 else -1
		start_hit_recoil(t, dir, crit)
	else:
		# Phản đòn hoặc đòn kết liễu: chỉ nhấp nháy
		flash(t)

	if not bool(opts.get("no_hit_energy", false)) and not bool(out_mod.get("no_hit_energy", false)):
		t["energy"] = mini(100, t["energy"] + 10)
	refresh_unit(t)

	if not is_extra:
		react_to_hit(a, t, final_dmg)
	return final_dmg


# Phản ứng sau khi t bị a đánh trúng
func react_to_hit(a: Dictionary, t: Dictionary, dmg: int) -> void:
	# Reiju: 25% gây độc khi đánh trúng
	if legacy(a, "reiju") and t["alive"] and rng.randf() < 0.25:
		apply_poison(a, t, 1)
	if not t["alive"]:
		return
	kit(t).on_hit_by(self, a, t, dmg)
	if not t["alive"]:
		return
	for f in t["fx"].duplicate():
		if not a["alive"]:
			break
		if f["t"] == "reflect":
			var rd = int(dmg * float(f["pct"]))
			if rd > 0:
				apply_damage(a, rd, false, int(t["uid"]))
				float_text(popup_pos(a), str(rd), Color(1, 0.5, 0.2), 20)
				flash(a, Color(1, 0.6, 0.2))
		elif f["t"] == "counter" and int(f.get("last", -1)) != action_id:
			f["last"] = action_id
			float_text(popup_pos(t), "Phản công!", Color(0.5, 0.9, 1.0), 22)
			deal_damage(t, a, "atk", float(f["mult"]), 0.0, {"extra": true})


# Shanks né thành công -> phản công
func try_dodge_counter(t: Dictionary, a: Dictionary) -> void:
	for f in t["fx"]:
		if f["t"] == "mod" and f.get("counter", false) and int(f.get("last", -1)) != action_id and a["alive"]:
			f["last"] = action_id
			float_text(popup_pos(t), "Phản công!", Color(1, 0.8, 0.3), 22)
			deal_damage(t, a, "atk", 1.0, 0.0, {"extra": true})
			break


func try_buggy_dodge_counter(buggy: Dictionary, attacker: Dictionary) -> void:
	if int(buggy.get("buggy_counter_round", -1)) == current_round or not attacker["alive"]:
		return
	buggy["buggy_counter_round"] = current_round
	float_text(popup_pos(buggy), "Phản kích né tránh!", Color(1.0, 0.8, 0.3), 18)
	deal_damage(buggy, attacker, "atk", 1.2, 0.0, {"extra": true})


func skill_mult(u: Dictionary, t: Dictionary, sk: Dictionary, base: float) -> float:
	var m = base
	if sk.has("bonus_stat"):
		var bonus: Dictionary = sk["bonus_stat"]
		var main_stat: String = String(u["main"])
		# per_hit: hệ số cộng thêm riêng cho từng hit (thay cho pct áp đều mọi hit).
		var bonus_pct: float = float(bonus.get("pct", 0.0))
		if bonus.has("per_hit"):
			var per_hit: Array = bonus["per_hit"]
			bonus_pct = float(per_hit[clampi(cast_hit_index, 0, per_hit.size() - 1)])
		var bonus_damage: float = attack_power(u, String(bonus["stat"])) * bonus_pct
		if String(bonus["stat"]) == "max_hp":
			var hp_bonus_cap: float = get_stat(u, "atk") * float(sk.get("max_hp_bonus_cap_atk", 0.7))
			bonus_damage = minf(bonus_damage, hp_bonus_cap)
		m += bonus_damage / maxf(1.0, attack_power(u, main_stat))
	if sk.has("bonus_target_max_hp_pct"):
		var target_hp_bonus: float = float(t["max_hp"]) * float(sk["bonus_target_max_hp_pct"])
		target_hp_bonus = minf(target_hp_bonus, get_stat(u, "atk") * float(sk.get("max_hp_bonus_cap_atk", 0.7)))
		m += target_hp_bonus / maxf(1.0, attack_power(u, String(u["main"])))
	if sk.has("bonus_if") and has_fx(t, sk["bonus_if"]["if"]):
		m *= 1.0 + float(sk["bonus_if"]["pct"])
	if sk.get("bonus_if_shielded", 0.0) > 0.0 and int(t.get("shield", 0)) > 0:
		m *= 1.0 + float(sk["bonus_if_shielded"])
	if sk.has("t_hp_below") and hp_frac(t) < float(sk["t_hp_below"]["hp"]):
		m *= 1.0 + float(sk["t_hp_below"]["pct"])
	if sk.has("self_hp_below") and hp_frac(u) < float(sk["self_hp_below"]["hp"]):
		m *= 1.0 + float(sk["self_hp_below"]["pct"])
	if sk.has("flame_bonus"):
		m *= 1.0 + float(sk["flame_bonus"]) * stack(u, "flame")
	if sk.has("missing_hp_bonus"):
		m *= 1.0 + float(sk["missing_hp_bonus"]) * (1.0 - hp_frac(u)) * 100.0
	if legacy(u, "boa_hancock") and has_fx(t, "stun"):
		m *= 1.15
	if legacy(u, "whitebeard") and String(sk.get("_key", "")) == "ult":
		var hp_pct_at_cast: float = float(u.get("whitebeard_ult_hp_pct", hp_frac(u))) * 100.0
		var lost_hp_steps: int = maxi(0, floori((100.0 - hp_pct_at_cast) / 3.0 + 0.00001))
		return 1.5 * (1.0 + 0.1 * float(lost_hp_steps)) * float(u.get("repeat_ult_scale", 1.0))
	var tiered: float = m * tier_skill_multiplier(u) * float(sk.get("_runtime_damage_scale", 1.0))
	if String(sk.get("target", "")).begins_with("enemy_") and String(sk.get("target", "")) == "enemy_all":
		var target_count: int = int(u.get("garp_enemy_count_at_cast_start", 0)) if legacy(u, "garp") else (int(action_summary.get("enemy_count_at_start", alive_units(1 - int(u["team"])).size())) if is_draft(u) else alive_units(1 - int(u["team"])).size())
		if target_count >= 5:
			var has_dot_or_utility: bool = not sk.get("on_hit", []).is_empty() or sk.has("enemy_fx") or bool(sk.get("has_utility", false))
			tiered *= 0.48 if has_dot_or_utility else 0.62
	var cap: float = 1.5 if String(sk.get("_key", "")) == "s1" else 2.1 if String(sk.get("_key", "")) == "s2" else 4.2
	return tiered if u["id"] in ["garp", "oden"] or (legacy(u, "whitebeard") and String(sk.get("_key", "")) == "ult") else minf(tiered, cap)


# ======================================================================
#  VÒNG LẶP TRẬN ĐẤU
# ======================================================================
func apply_start_passives() -> void:
	for u in units:
		kit(u).on_battle_start(self, u)
		if legacy(u, "shanks"):
			add_fx(u, {"t": "mod", "stat": "accuracy", "pct": 0.15, "turns": 999, "hidden": true, "label": "Chính xác+15%"})
			add_log("Haki Bá Vương của Shanks làm đối thủ run sợ!")
			for e in units:
				if e["team"] != u["team"]:
					add_fx(e, {"t": "mod", "stat": "atk", "pct": -0.1, "turns": 2, "label": "ATK-10%"})
					add_fx(e, {"t": "mod", "stat": "mag", "pct": -0.1, "turns": 2, "label": "MAG-10%"})
		elif legacy(u, "marco"):
			u["phoenix_flames"] = 3
		elif legacy(u, "reiju"):
			add_fx(u, {"t": "poison_immune", "turns": 999, "hidden": true, "label": "Miễn nhiễm độc"})
			for ally in units:
				if int(ally["team"]) == int(u["team"]):
					add_fx(ally, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 999, "hidden": true, "label": "Kháng hiệu ứng+10% · Reiju"})
		elif legacy(u, "shirahoshi"):
			u["stacks"]["sea_king_oath"] = 1
		elif legacy(u, "mihawk"):
			add_fx(u, {"t": "mod", "stat": "crit", "pct": 0.15, "turns": 999, "hidden": true, "label": "Chí mạng+15%"})
		elif legacy(u, "dragon"):
			for ally in units:
				if int(ally["team"]) == int(u["team"]):
					add_fx(ally, {"t": "mod", "stat": "atk", "pct": 0.08, "turns": 999, "hidden": true, "label": "Cách mạng · ATK+8%"})
					add_fx(ally, {"t": "mod", "stat": "spd", "pct": 0.08, "turns": 999, "hidden": true, "label": "Cách mạng · SPD+8%"})
		elif legacy(u, "big_mom"):
			u["max_hp"] = int(round(float(u["max_hp"]) * 1.08))
			u["hp"] = u["max_hp"]
		elif legacy(u, "law"):
			for ally in units:
				if ally["team"] == u["team"]:
					add_fx(ally, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 999, "hidden": true, "label": "ROOM · Kháng+10%"})
					add_fx(ally, {"t": "mod", "stat": "heal_in", "pct": 0.1, "turns": 999, "hidden": true, "label": "ROOM · Hồi phục+10%"})
		elif legacy(u, "rayleigh"):
			add_fx(u, {"t": "mod", "stat": "crit", "pct": 0.12, "turns": 999, "hidden": true, "label": "Crit Rate+12%"})
			add_fx(u, {"t": "mod", "stat": "accuracy", "pct": 0.15, "turns": 999, "hidden": true, "label": "Chính xác+15%"})
		elif legacy(u, "kizaru"):
			add_fx(u, {"t": "mod", "stat": "spd", "pct": 0.12, "turns": 999, "hidden": true, "label": "SPD+12%"})
		elif legacy(u, "enel"):
			add_fx(u, {"t": "mod", "stat": "spd", "pct": 0.15, "turns": 999, "hidden": true, "label": "Mantra · SPD+15%"})
			add_fx(u, {"t": "mod", "stat": "evasion", "pct": 0.1, "turns": 999, "hidden": true, "label": "Mantra · Né+10%"})
		elif legacy(u, "magellan"):
			add_fx(u, {"t": "mod", "stat": "mag", "pct": 0.12, "turns": 999, "hidden": true, "label": "MAG+12%"})
		elif legacy(u, "teach"):
			add_fx(u, {"t": "mod", "stat": "mag", "pct": 0.12, "turns": 999, "hidden": true, "label": "MAG+12%"})
			add_fx(u, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 999, "hidden": true, "label": "Kháng hiệu ứng+10%"})
		elif legacy(u, "aokiji"):
			u["freeze_immune"] = true


func run_battle() -> void:
	var round_num = 1
	while round_num <= MAX_ROUNDS or _is_training():
		current_round = round_num
		for unit in units:
			unit["acted_this_round"] = false
			unit["reiju_energy_this_round"] = 0
			unit["venom_core_triggers_round"] = 0
			if legacy(unit, "marco") and round_num > 1 and unit["alive"]:
				unit["phoenix_flames"] = mini(3, int(unit.get("phoenix_flames", 0)) + 1)
			unit["reiju_cleanse_energy"] = 0
			unit["external_energy_round"] = 0
			unit["external_energy_sources"] = []
			unit["redirect_counts"] = {}
			kit(unit).on_round_start(self, unit, round_num)
		for dragon in units:
			if legacy(dragon, "dragon") and dragon["alive"]:
				var dragon_allies: Array = alive_units(int(dragon["team"]))
				if not dragon_allies.is_empty():
					var priority_ally: Dictionary = dragon_allies[0]
					for ally in dragon_allies:
						if get_stat(ally, "atk") > get_stat(priority_ally, "atk"):
							priority_ally = ally
					grant_external_energy(dragon, priority_ally, 35)
		add_log("--- Lượt %d ---" % round_num)
		rounds_played = round_num
		BattleRules.on_round_start(self, round_num)
		for u in turn_order(round_num):
			if not u["alive"]:
				continue
			if team_alive(0) == 0 or team_alive(1) == 0:
				break
			await take_turn(u)
			if check_end():
				return
		round_num += 1
	winner_team = 2
	_finish_instant_skip()
	result_label.text = "HÒA!"
	result_label.visible = true
	if skip_button != null:
		skip_button.hide()
	if speed_button != null:
		speed_button.hide()
	restart_button.visible = true
	stats_button.visible = true
	if _awards_rewards():
		show_battle_rewards("draw")


## Thứ tự lượt của một hiệp:
##  1. SPD thực tế cao hơn (đã tính buff/debuff ở đầu hiệp).
##  2. Hòa SPD: lực chiến lúc vào trận cao hơn (gồm cấp, sao, trang bị, hệ số địch).
##  3. Vẫn hòa (thường là cùng nhân vật ở hai đội): ai vào đội sớm hơn; cùng thứ tự thì hai đội
##     thay nhau đi trước mỗi hiệp, đội mở đầu suy từ seed. Không dùng rng để giữ nguyên chuỗi ngẫu nhiên.
func turn_order(round_num: int) -> Array:
	var first_team: int = posmod(hash(battle_seed) + round_num, 2)
	var keys := {}
	var joined := [0, 0]
	for x in units:
		var team: int = int(x["team"])
		keys[int(x["uid"])] = {
			"spd": get_stat(x, "spd"),
			"cp": int(x["entry_cp"]),
			"entry": int(joined[team]) * 2 + (0 if team == first_team else 1),
		}
		joined[team] += 1
	var order: Array = units.filter(func(x): return x["alive"])
	order.sort_custom(func(a, b):
		var key_a: Dictionary = keys[int(a["uid"])]
		var key_b: Dictionary = keys[int(b["uid"])]
		if not is_equal_approx(key_a["spd"], key_b["spd"]):
			return key_a["spd"] > key_b["spd"]
		if key_a["cp"] != key_b["cp"]:
			return key_a["cp"] > key_b["cp"]
		return key_a["entry"] < key_b["entry"]
	)
	return order


func take_turn(u: Dictionary) -> void:
	if _is_training() and int(u["team"]) == 1:
		await _pause(0.2)
		return
	current_uid = u["uid"]
	if team_alive(1 - u["team"]) == 0:
		return
	u["acted_this_round"] = true
	u["energy"] = mini(100, u["energy"] + 25 + BattleRules.turn_energy(self))
	for k in ["s1", "s2"]:
		if u["cd"][k] > 0:
			u["cd"][k] -= 1
	tick_dots(u)
	if not u["alive"]:
		passive_checks()
		return
	refresh_unit(u)

	if has_fx(u, "stun"):
		float_text(popup_pos(u), "Choáng!", Color(1, 1, 0.3), 28)
		add_log("%s bị choáng, mất lượt!" % u["name"])
		trigger_doflamingo_thread(1 - int(u["team"]))
		for listener in units:
			kit(listener).on_hard_cc_turn_lost(self, listener, u)
		await _pause(0.6)
		end_turn(u)
		return

	await perform(u, choose_action(u))
	if u["alive"] and u["extra_turn"] and team_alive(1 - u["team"]) > 0:
		u["extra_turn"] = false
		add_log("%s nhận thêm một lượt!" % u["name"])
		await _pause(0.4)
		if u.get("repeat_ult", false):
			await perform(u, "ult")
		else:
			await perform(u, choose_action(u))
	u["extra_turn"] = false
	u["cc_chain_count"] = 0
	end_turn(u)


func end_turn(u: Dictionary) -> void:
	var keep = []
	var freeze_ended := false
	var petrify_ended := false
	tick_shield_layers(u)
	if u["alive"]:
		kit(u).on_turn_end(self, u)
	for f in u["fx"]:
		f["turns"] = int(f["turns"]) - 1
		if f["turns"] > 0:
			keep.append(f)
		elif f["t"] == "stun" and String(f.get("label", "")) == "Đóng Băng":
			freeze_ended = true
		elif f["t"] == "stun" and String(f.get("label", "")) == "Hóa đá":
			petrify_ended = true
	u["fx"] = keep
	u["chill_stacks"] = 0
	for f in keep:
		if f["t"] == "chill":
			u["chill_stacks"] += 1
	if freeze_ended:
		u["chill_immune_turns"] = 1
	elif int(u.get("chill_immune_turns", 0)) > 0:
		u["chill_immune_turns"] -= 1
	if petrify_ended:
		u["petrify_immune_turns"] = 2
	elif int(u.get("petrify_immune_turns", 0)) > 0:
		u["petrify_immune_turns"] -= 1
	if int(u.get("cc_immunity_turns", 0)) > 0:
		u["cc_immunity_turns"] -= 1
	# Chỉ bản nháp: bản thật (Râu Trắng) vẫn kiểm tra ở cuối hành động như cũ.
	if u["alive"] and is_draft(u):
		kit(u).on_passive_check(self, u)
	if has_fx(u, "burn"):
		attach_kaido_aura(u, "kaido_burn", 4)
	elif u.get("kaido_burn_fx") is Node2D and is_instance_valid(u["kaido_burn_fx"]):
		u["kaido_burn_fx"].queue_free()
		u["kaido_burn_fx"] = null
	refresh_unit(u)
	current_uid = -1


func tick_dots(u: Dictionary) -> void:
	for f in u["fx"].duplicate():
		if f["t"] == "heal_over_time":
			var source: Dictionary = u
			for candidate in units:
				if int(candidate["uid"]) == int(f.get("source_uid", -1)):
					source = candidate
					break
			if u["alive"]:
				if legacy(source, "mansherry") and String(f.get("label", "")) == "Giọt lệ tiên":
					source["mansherry_hot_tick"] = true
				var hot_amount: float = float(f["fixed_amount"]) if f.has("fixed_amount") else attack_power(source, String(f.get("scale", "mag"))) * float(f.get("pct", 0.0))
				heal_unit(source, u, hot_amount)
				if legacy(source, "mansherry") and String(f.get("label", "")) == "Giọt lệ tiên":
					source["mansherry_hot_tick"] = false
		if f["t"] == "bleed" or f["t"] == "burn" or f["t"] == "magma_scorch" or f["t"] == "poison" or f["t"] == "shock":
			var source: Dictionary = u
			for candidate in units:
				if int(candidate["uid"]) == int(f.get("source_uid", -1)):
					source = candidate
					break
			var dmg: int = int(f["dmg"]) * int(f.get("stacks", 1))
			var dot_kind: String = String(f["t"])
			if dot_kind == "poison":
				if legacy(source, "magellan"):
					var triggers: int = int(source.get("venom_core_triggers_round", 0))
					if triggers < 2:
						source["venom_core_triggers_round"] = triggers + 1
						source["stacks"]["venom_core"] = mini(4, int(source["stacks"].get("venom_core", 0)) + 1)
					dmg = int(round(float(dmg) * get_stat(source, "poison_out")))
				# Hỗ trợ kit nháp nhân sát thương riêng cho các tầng độc của mình.
				var p_srcs: Array = Array(f.get("sources", []))
				if not p_srcs.is_empty():
					var base_per_stack: int = int(f["dmg"])
					var total_scaled: int = 0
					for s_uid in p_srcs:
						var su: Dictionary = find_unit(int(s_uid))
						if not su.is_empty():
							total_scaled += kit(su).modify_dot_damage(self, su, u, dot_kind, base_per_stack)
						else:
							total_scaled += base_per_stack
					if not legacy(source, "magellan"):
						dmg = total_scaled
			else:
				dmg = kit(source).modify_dot_damage(self, source, u, dot_kind, dmg)
			if dot_kind in ["bleed", "poison"]:
				trigger_doflamingo_thread(int(source["team"]))
			apply_damage(u, dmg, true, int(source.get("uid", -1)))
			# Thông báo on_dot_tick cho từng chủ nguồn (với Poison: mọi chủ nguồn còn tầng trong f["sources"]).
			if dot_kind == "poison" and not Array(f.get("sources", [])).is_empty():
				var notified := {}
				for s_uid in Array(f.get("sources", [])):
					var suid: int = int(s_uid)
					if notified.has(suid):
						continue
					notified[suid] = true
					var su: Dictionary = find_unit(suid)
					if not su.is_empty():
						kit(su).on_dot_tick(self, su, u, dot_kind, dmg)
			else:
				kit(source).on_dot_tick(self, source, u, dot_kind, dmg)
			for listener in units:
				kit(listener).on_unit_dot_tick(self, listener, u, dot_kind, dmg)
			var col = Color(1, 0.4, 0.4)
			if f["t"] == "burn" or f["t"] == "magma_scorch":
				col = Color(1, 0.6, 0.2)
			elif f["t"] == "poison":
				col = Color(0.8, 0.4, 1.0)
			elif f["t"] == "shock":
				col = Color(0.5, 0.8, 1.0)
			float_text(popup_pos(u), str(dmg), col, 20)
			flash(u, col)
			if not u["alive"]:
				return


func skill_ok(u: Dictionary, sk: Dictionary) -> bool:
	var cond = sk.get("cond", "")
	if cond == "need_poison":
		for e in alive_units(1 - u["team"]):
			if has_fx(e, "poison"):
				return true
		return false
	if cond == "need_hurt":
		for a in alive_units(u["team"]):
			if hp_frac(a) < 0.9:
				return true
			for f in a["fx"]:
				if is_negative(f):
					return true
		return false
	return true


func choose_action(u: Dictionary) -> String:
	var sk = u["skills"]
	if has_fx(u, "silence"):
		return "basic"
	for f in u["fx"]:
		if f["t"] == "confusion" and bool(f.get("basic_only", false)):
			return "basic"
	if u["energy"] >= 100 and skill_ok(u, sk["ult"]) and kit(u).can_cast(self, u, "ult", sk["ult"]):
		return "ult"
	if u["cd"]["s2"] == 0 and skill_ok(u, sk["s2"]) and kit(u).can_cast(self, u, "s2", sk["s2"]):
		return "s2"
	if u["cd"]["s1"] == 0 and skill_ok(u, sk["s1"]) and kit(u).can_cast(self, u, "s1", sk["s1"]):
		return "s1"
	return "basic"


func perform(u: Dictionary, key: String) -> void:
	var sk = u["skills"][key]
	sk["_key"] = key
	if legacy(u, "whitebeard") and key == "ult":
		u["whitebeard_ult_hp_pct"] = hp_frac(u)
		u["whitebeard_ult_atk"] = attack_power(u, "atk")
	var base_skill_damage: float = 0.0
	for hit_value in sk.get("hits", []):
		base_skill_damage += float(hit_value)
	base_skill_damage += float(sk.get("splash", 0.0))
	var skill_cap: float = 1.0 if key == "basic" else 1.5 if key == "s1" else 2.1 if key == "s2" else 4.2
	if u["id"] in ["garp", "oden"]:
		# Preserve approved coefficients after applying the shared UR multiplier once.
		skill_cap = 4.2
	var area_factor: float = 1.0
	if String(sk.get("target", "")) == "enemy_all" and alive_units(1 - int(u["team"])).size() >= 5:
		area_factor = 0.48 if not sk.get("on_hit", []).is_empty() or sk.has("enemy_fx") else 0.62
	if legacy(u, "whitebeard") and key == "ult":
		area_factor = 1.0
		sk["_runtime_damage_scale"] = 1.0
	else:
		sk["_runtime_damage_scale"] = minf(1.0, skill_cap / maxf(0.001, base_skill_damage * tier_skill_multiplier(u) * area_factor))
	var is_repeat_ult: bool = key == "ult" and bool(u.get("repeat_ult", false))
	if key == "ult" and not is_repeat_ult:
		# Reset per-chain guard whenever a fresh ultimate starts; a later turn
		# can therefore earn its own single repeat after a kill.
		u["ult_repeated"] = false
	u["repeat_ult_scale"] = 0.3 if is_repeat_ult else 1.0
	if is_repeat_ult:
		u["repeat_ult"] = false
	action_id += 1
	var hp_before_map := {}
	for snap_u in units:
		if snap_u["alive"]:
			hp_before_map[int(snap_u["uid"])] = int(snap_u["hp"])
	action_summary = {
		"action_id": action_id,
		"actor_uid": int(u["uid"]),
		"actor_team": int(u["team"]),
		"skill_key": key,
		"had_direct_hit": false,
		"hp_lost_by_uid": {},
		"redirected_hp_lost_by_uid": {},
		"guard_redirect_hp_lost": 0,
		"hp_before_by_uid": hp_before_map,
		"dodged_actor": false,
		"energy_drained_total": 0,
		"shield_dmg_total": 0,
		"dispelled_count": 0,
		"ally_count_at_start": alive_units(int(u["team"])).size(),
		"enemy_count_at_start": alive_units(1 - int(u["team"])).size(),
	}
	kit(u).on_action_start(self, u, key)
	if legacy(u, "oden"):
		u["oden_action_atk"] = attack_power(u, "atk")
		u["oden_action_crit"] = get_stat(u, "crit")
		u["oden_action_crit_dmg"] = get_stat(u, "crit_dmg")
		u["oden_action_hp_loss"] = 0
	if legacy(u, "garp"):
		u["garp_haki_at_cast_start"] = int(u["stacks"].get("heroic_haki", 0))
		u["garp_qualified_action_id"] = -1
		u["garp_enemy_count_at_cast_start"] = alive_units(1 - int(u["team"])).size()
	if key == "s1" or key == "s2":
		u["cd"][key] = sk["cd"]
	if key == "ult":
		u["energy"] = 0
		refresh_unit(u)
	if key != "basic":
		show_banner(u, sk, key == "ult")
		add_log("%s dùng %s" % [u["name"], sk["name"]])
		await _pause(0.8 if key == "ult" else 0.5)
	await cast(u, key)
	var finished_action_id: int = action_id
	for action_unit in units:
		kit(action_unit).on_action_end(self, action_unit, finished_action_id)
	var resolved_summary: Dictionary = action_summary
	for action_unit in units:
		kit(action_unit).on_action_resolved(self, action_unit, u, resolved_summary)
	passive_checks()
	refresh_all()

func cast(u: Dictionary, key: String) -> void:
	var sk = u["skills"][key]
	var enemies = alive_units(1 - u["team"])
	var allies = alive_units(u["team"])
	var tgt = sk.get("target", "enemy")
	var main = {}
	var targets = []
	# Hàng trước che chắn: kỹ năng đơn mục tiêu chỉ với tới hàng trước khi hàng trước còn người,
	# trừ kỹ năng có "pierce" (xuyên hàng: Sát thủ, đòn tầm xa).
	var reachable: Array = enemies if bool(sk.get("pierce", false)) else frontline(enemies)
	var custom_targets: Array = kit(u).pick_targets(self, u, key, sk)

	if not custom_targets.is_empty():
		targets = custom_targets.duplicate()
		main = targets[0]
	elif tgt == "enemy":
		if enemies.is_empty():
			return
		main = pick_enemy(reachable, key == "basic")
		targets = [main]
	elif tgt == "enemy_all":
		targets = enemies.duplicate()
		if legacy(u, "garp") and key == "ult":
			main = pick_garp_priority(reachable)
		elif legacy(u, "oden") and key == "ult":
			main = lowest_ratio(reachable)
			if not main.is_empty():
				targets.erase(main)
				targets.push_front(main)
	elif tgt == "enemy_front" or tgt == "enemy_back":
		var want_front: bool = tgt == "enemy_front"
		for e in enemies:
			if is_front_slot(int(e.get("slot", 0))) == want_front:
				targets.append(e)
		if targets.is_empty():
			targets = enemies.duplicate()
	elif tgt == "ally_front":
		for ally in allies:
			if is_front_slot(int(ally.get("slot", 0))):
				targets.append(ally)
		if targets.is_empty():
			targets = allies.duplicate()
	elif tgt == "ally_back":
		targets = back_row_allies(int(u["team"]))
		if targets.is_empty():
			targets = allies.duplicate()
	elif tgt == "ally_self_low":
		var lowest_ally: Dictionary = lowest_ratio(allies)
		targets = [u]
		if not lowest_ally.is_empty() and int(lowest_ally["uid"]) != int(u["uid"]):
			targets.append(lowest_ally)
	elif tgt == "enemy_row" or tgt == "enemy_column":
		if enemies.is_empty():
			return
		main = lowest_hp(reachable)
		for e in enemies:
			var same_axis: bool = floori(float(int(e.get("slot", 0))) / 3.0) == floori(float(int(main.get("slot", 0))) / 3.0) if tgt == "enemy_row" else int(e.get("slot", 0)) % 3 == int(main.get("slot", 0)) % 3
			if same_axis:
				targets.append(e)
	elif tgt == "enemy_oden_column":
		if enemies.is_empty():
			return
		main = pick_enemy(reachable, false)
		if main.is_empty():
			return
		targets = [main]
		if is_front_slot(int(main.get("slot", 0))):
			var rear_slot: int = int(main.get("slot", 0)) - 3
			for enemy in enemies:
				if int(enemy.get("slot", -1)) == rear_slot:
					targets.append(enemy)
					break
	elif tgt == "enemy_high_atk":
		main = reachable[0]
		for e in reachable:
			if get_stat(e, "atk") > get_stat(main, "atk"):
				main = e
		targets = [main]
	elif tgt == "enemy_high_power":
		# Kẻ địch có chỉ số Công (ATK với nhân vật vật lý, MAG với nhân vật phép) cao nhất, bỏ qua chặn hàng trước;
		# bằng nhau thì tỷ lệ HP thấp hơn, rồi ô đội hình nhỏ hơn. Không xuyên hàng (vẫn bị giảm 20% ở hàng sau).
		main = enemies[0]
		for e in enemies:
			var power: float = get_stat(e, String(e["main"]))
			var best_power: float = get_stat(main, String(main["main"]))
			if power > best_power or (is_equal_approx(power, best_power) and (hp_frac(e) < hp_frac(main) or (is_equal_approx(hp_frac(e), hp_frac(main)) and int(e.get("slot", 0)) < int(main.get("slot", 0))))):
				main = e
		targets = [main]
	elif tgt == "enemy_high_shield":
		main = reachable[0]
		for e in reachable:
			if int(e.get("shield", 0)) > int(main.get("shield", 0)) or (int(e.get("shield", 0)) == int(main.get("shield", 0)) and get_stat(e, "def") > get_stat(main, "def")):
				main = e
		if int(main.get("shield", 0)) <= 0:
			for e in reachable:
				if get_stat(e, "def") > get_stat(main, "def"):
					main = e
		targets = [main]
	elif tgt == "enemy_garp_priority":
		if reachable.is_empty():
			return
		main = pick_garp_priority(reachable)
		targets = [main]
	elif tgt == "enemy_high_atk_back":
		var backline: Array = enemies.filter(func(enemy: Dictionary): return not is_front_slot(int(enemy.get("slot", 0))))
		var candidates: Array = backline if not backline.is_empty() else enemies
		main = candidates[0]
		for enemy in candidates:
			if get_stat(enemy, "atk") > get_stat(main, "atk"):
				main = enemy
		targets = [main]
	elif tgt == "enemy_high_hp":
		main = reachable[0]
		for e in reachable:
			if int(e["hp"]) > int(main["hp"]):
				main = e
		targets = [main]
	elif tgt == "enemy_low_two":
		var sorted_enemies: Array = reachable.duplicate()
		sorted_enemies.sort_custom(func(a: Dictionary, b: Dictionary): return hp_frac(a) < hp_frac(b))
		targets = sorted_enemies.slice(0, mini(2, sorted_enemies.size()))
		main = targets[0] if not targets.is_empty() else {}
	elif tgt == "enemy_low":
		main = lowest_ratio(reachable)
		targets = [main]
	elif tgt == "enemy_poisoned":
		var most_poisoned: Dictionary = {}
		var highest_stacks: int = -1
		for e in reachable:
			for effect in e["fx"]:
				if effect["t"] == "poison" and int(effect.get("stacks", 1)) > highest_stacks:
					most_poisoned = e
					highest_stacks = int(effect.get("stacks", 1))
		if not most_poisoned.is_empty():
			main = most_poisoned
			targets = [main]
	elif tgt == "enemy_poisoned_or_low":
		var most_poisoned: Dictionary = {}
		var highest_stacks: int = -1
		for enemy in reachable:
			for effect in enemy["fx"]:
				if effect["t"] == "poison" and int(effect.get("stacks", 1)) > highest_stacks:
					most_poisoned = enemy
					highest_stacks = int(effect.get("stacks", 1))
		main = most_poisoned if not most_poisoned.is_empty() else lowest_ratio(reachable)
		if not main.is_empty():
			targets = [main]
	elif tgt == "ally_low":
		main = lowest_ratio(allies)
		targets = [main]
	elif tgt == "ally_low_two":
		var sorted_allies := allies.duplicate()
		sorted_allies.sort_custom(func(a: Dictionary, b: Dictionary): return hp_frac(a) < hp_frac(b))
		targets = sorted_allies.slice(0, mini(2, sorted_allies.size()))
	elif tgt == "ally_front":
		for ally in allies:
			if is_front_slot(int(ally.get("slot", 0))):
				targets.append(ally)
		if targets.is_empty():
			targets = allies.duplicate()
	elif tgt == "ally_high_atk_and_low_hp":
		if allies.is_empty():
			return
		var highest_attack: Dictionary = allies[0]
		main = lowest_ratio(allies)
		for ally in allies:
			if get_stat(ally, "atk") > get_stat(highest_attack, "atk"):
				highest_attack = ally
		targets = [highest_attack]
		if int(main["uid"]) != int(highest_attack["uid"]):
			targets.append(main)
	elif tgt == "ally_all":
		targets = allies.duplicate()
	else:
		targets = [u]
	# Restraint: khóa Xuyên hàng của đòn đơn Xuyên hàng khi hàng trước địch còn người -> chọn lại mục tiêu hàng trước hợp lệ.
	if is_pierce_locked(u, sk) and has_frontline(1 - int(u["team"])) and not targets.is_empty():
		if not is_front_slot(int(targets[0].get("slot", 0))):
			var front_pool: Array = frontline(alive_units(1 - int(u["team"])))
			if not front_pool.is_empty():
				main = pick_enemy(front_pool, false)
				targets = [main]
	# Khiêu khích: mọi đòn đơn mục tiêu (kể cả xuyên hàng, chọn theo HP/ATK) phải đánh vào người khiêu khích.
	if tgt in SINGLE_ENEMY_TARGETS or tgt == "enemy_low_two":
		var taunter: Dictionary = taunt_source(u)
		if not taunter.is_empty() and not targets.is_empty() and int(targets[0]["uid"]) != int(taunter["uid"]):
			if targets.has(taunter):
				targets.erase(taunter)
				targets.push_front(taunter)
			else:
				targets[0] = taunter
			main = taunter
	if has_fx(u, "confusion") and sk.has("hits"):
		var mistaken_targets: Array = alive_units(int(u["team"]))
		mistaken_targets.erase(u)
		if not mistaken_targets.is_empty():
			enemies = mistaken_targets
			main = _pick(mistaken_targets)
			targets = [main]
			tgt = "enemy"
			add_log("%s bị Hỗn Loạn và đánh nhầm đồng đội %s!" % [u["name"], main["name"]])

	if targets.is_empty():
		return
	if legacy(u, "oden") and key == "s1":
		var requested_cost: int = int(round(float(u["max_hp"]) * 0.04))
		var paid_cost: int = mini(requested_cost, maxi(0, int(u["hp"]) - 1))
		if paid_cost > 0:
			u["hp"] -= paid_cost
			u["oden_resolve_action_id"] = action_id
			refresh_unit(u)
			float_text(popup_pos(u), "Enma -%d HP" % paid_cost, Color(1.0, 0.35, 0.3), 18)
			add_log("Oden trả %d HP để giải phóng Enma." % paid_cost)

	# Hien Ultimate Cut-in truoc khi nhan vat di chuyen ra chieu
	if key == "ult":
		await play_ultimate_cutin(u, String(sk["name"]))

		if not u["alive"]:
			return

	var fx_color = sk.get("color", Color(1, 1, 1, 0.6))

	var home = u["home"]

	# --- di chuyển theo VÙNG ẢNH HƯỞNG, không theo loại projectile ---
	# Skill đơn: áp sát mục tiêu (địch hoặc đồng đội).
	# AoE, splash, buff self/team: ra đúng giữa sân.
	var destination: Vector2 = cast_destination(u, sk, targets)
	var motion: Dictionary = cast_motion_profile(u, sk, key, targets)
	u["node"].z_index = 8  # Ensure foreground during approach and attack.
	await cast_approach(u, destination, motion)
	if not u["alive"]:
		u["casting_animation"] = false
		u["node"].z_index = 0
		return
	if sk.get("break_shield_all", false):
		for enemy in alive_units(1 - int(u["team"])):
			enemy["shield"] = 0
			trim_shield_layers(enemy)
			refresh_unit(enemy)

	# --- chuẩn bị skill: aura được phát trước khi tính damage ---
	await play_skill_charge(u, key, sk)
	if not u["alive"]:
		u["casting_animation"] = false
		u["node"].z_index = 0
		return
	for pre_effect in sk.get("pre_fx", []):
		apply_status(u, u, pre_effect)

	# --- gây sát thương ---

	var damaged = []
	var damaged_ids = {}
	var chill_before: Dictionary = {}
	for target in targets:
		chill_before[int(target["uid"])] = int(target.get("chill_stacks", 0))
	var total = 0

	# Một kỹ năng chỉ kích hoạt cinematic impact một lần.
	var cinematic_hit_used: bool = false

	# Kỹ năng hỗ trợ có kèm sát thương (vd. Ultimate của Reiju): phần sát thương đánh vào toàn bộ
	# kẻ địch, còn hồi máu/Lá Chắn phía sau vẫn dùng mục tiêu đồng đội đã chọn.
	var support_targets: Array = []
	var support_main: Dictionary = {}
	if sk.has("hits") and String(tgt).begins_with("ally"):
		support_targets = targets
		support_main = main
		targets = enemies.duplicate()
		main = {}

	if sk.has("hits"):
		action_targets = targets.duplicate()
		var store_share: float = 0.0
		if bool(sk.get("store_bonus", false)) and int(u.get("store", 0)) > 0:
			var alive_targets: int = targets.filter(func(x: Dictionary): return x["alive"]).size()
			store_share = float(u["store"]) / float(maxi(1, alive_targets))
			u["store"] = 0
		var stat_key = u["main"]
		var ign = float(sk.get("ignore_def", 0.0))
		if legacy(u, "whitebeard") and key == "ult" and float(u.get("whitebeard_ult_hp_pct", hp_frac(u))) < 0.35:
			ign += 0.2
		if legacy(u, "rayleigh"):
			ign += 0.15
		elif legacy(u, "shanks"):
			ign += 0.2
		var extra = float(u["next_bonus"])
		u["next_bonus"] = 0.0
		var hits = sk["hits"]
		for i in hits.size():
			if not u["alive"]:
				break
			if legacy(u, "zoro") and key == "ult" and not main.is_empty() and not main["alive"]:
				var retargets: Array = alive_units(1 - int(u["team"]))
				if retargets.is_empty():
					break
				main = lowest_ratio(retargets)
				targets = [main]
			await wait_for_hit_frame(u, key, i, hits.size())
			if not u["alive"]:
				break
			await cast_strike_motion(u, motion)
			if u["id"] == "kaido" and i == 0 and key in ["s1", "ult"]:
				await play_kaido_action_vfx(u, key, targets)
			
			# Ghi nhận lượng damage trước hit hiện tại
			var damage_before_hit: int = total
			
			var base_mult = float(hits[i]) * float(u.get("repeat_ult_scale", 1.0))
			cast_hit_index = i
			if i == 0:
				base_mult += extra
			var hit_any = false
			for t in targets:
				if not t["alive"]:
					continue
				hit_any = true
				await play_skill_impact(u, t, key, sk, i)
				if not u["alive"] or not t["alive"]:
					continue
				var akainu_execute_ready: bool = legacy(u, "akainu") and hp_frac(t) < 0.12
				var hit_opts: Dictionary = {}
				var hit_ign: float = ign
				var target_base_mult: float = base_mult
				if legacy(u, "oden") and key in ["s2", "ult"]:
					var is_primary: bool = int(t["uid"]) == int(main.get("uid", -1))
					if key == "s2":
						target_base_mult = 1.35 if is_primary else 0.80
						if has_fx(t, "bleed"):
							target_base_mult *= 1.20
					else:
						target_base_mult = 2.50 if is_primary else 1.10
						if is_primary and has_fx(t, "bleed"):
							hit_ign = 0.25
				if legacy(u, "garp") and key == "ult":
					var full_power: bool = int(u.get("garp_haki_at_cast_start", 0)) >= 3
					target_base_mult = (2.6 if int(t["uid"]) == int(main.get("uid", -1)) else 1.0) * (1.25 if full_power else 1.0)
					hit_ign = 0.4 if int(t["uid"]) == int(main.get("uid", -1)) else 0.2
					if int(t["uid"]) == int(main.get("uid", -1)):
						hit_opts["force_crit"] = true
				hit_opts["is_ultimate"] = key == "ult"
				hit_opts["skill_key"] = key
				hit_opts["hit_index"] = i
				hit_opts["hit_count"] = hits.size()
				hit_opts["area"] = cast_is_area(sk, targets)
				hit_opts["is_multi_target_skill"] = tgt in ["enemy_row", "enemy_front", "enemy_column", "enemy_all", "enemy_low_two", "enemy_oden_column"] or float(sk.get("splash", 0.0)) > 0.0
				hit_opts["splash_if_kill"] = bool(sk.get("splash_if_kill", false))
				hit_opts["pierce"] = bool(sk.get("pierce", false)) and not is_pierce_locked(u, sk)
				if sk.has("shield_damage_mult"):
					hit_opts["shield_damage_mult"] = float(sk["shield_damage_mult"])
				if legacy(u, "garp"):
					hit_opts["shield_damage_mult"] = 1.30
				if legacy(u, "whitebeard") and key == "ult":
					hit_opts["power_snapshot"] = float(u.get("whitebeard_ult_atk", attack_power(u, "atk")))
				if legacy(u, "oden"):
					hit_opts["power_snapshot"] = float(u.get("oden_action_atk", attack_power(u, "atk")))
					hit_opts["crit_snapshot"] = float(u.get("oden_action_crit", get_stat(u, "crit")))
					hit_opts["crit_dmg_snapshot"] = float(u.get("oden_action_crit_dmg", get_stat(u, "crit_dmg")))
				# store_bonus: kho tích trữ (Pain Bubble) chia đều cho số kẻ địch còn sống lúc bắt đầu, cộng vào hit đầu.
				if i == 0 and store_share > 0.0:
					hit_opts["flat_bonus"] = store_share
				hit_opts["single_target_action"] = targets.size() == 1 and tgt in SINGLE_ENEMY_TARGETS
				if legacy(u, "sabo") and has_fx(t, "burn"):
					hit_opts["crit_chance_bonus"] = maxf(0.0, 0.12 - strongest_buff(u, "crit"))
					hit_ign += 0.15
				if legacy(u, "kizaru"):
					var speed_edges: int = clampi(floori((get_stat(u, "spd") - get_stat(t, "spd")) / 10.0), 0, 5)
					hit_opts["crit_chance_bonus"] = maxf(0.0, 0.04 * speed_edges - strongest_buff(u, "crit"))
					hit_opts["crit_dmg_bonus"] = maxf(0.0, 0.08 * speed_edges - strongest_buff(u, "crit_dmg"))
				if sk.has("ignore_def_if") and has_fx(t, String(sk["ignore_def_if"].get("if", ""))):
					hit_ign += float(sk["ignore_def_if"].get("pct", 0.0))
				if sk.has("crit_dmg_bonus_if") and has_fx(t, String(sk["crit_dmg_bonus_if"].get("if", ""))):
					hit_opts["crit_dmg_bonus"] = float(hit_opts.get("crit_dmg_bonus", 0.0)) + float(sk["crit_dmg_bonus_if"].get("pct", 0.0))
				if sk.has("crit_chance_bonus"):
					hit_opts["crit_chance_bonus"] = float(hit_opts.get("crit_chance_bonus", 0.0)) + float(sk["crit_chance_bonus"])
				var force_crit: bool = bool(hit_opts.get("force_crit", false)) or bool(sk.get("force_crit", false)) or (bool(sk.get("force_crit_last", false)) and i == hits.size() - 1)
				if sk.has("force_crit_below") and hp_frac(t) < float(sk["force_crit_below"]):
					force_crit = true
				if i == 1 and sk.has("second_hit_crit_if_hp_below") and hp_frac(t) < float(sk["second_hit_crit_if_hp_below"].get("hp", 0.5)):
					var requested_crit: float = float(sk["second_hit_crit_if_hp_below"].get("crit", 0.0))
					hit_opts["crit_chance_bonus"] = maxf(float(hit_opts.get("crit_chance_bonus", 0.0)), maxf(0.0, requested_crit - strongest_buff(u, "crit")))
				if sk.has("bonus_crit_if_fx"):
					var crit_fx: Dictionary = sk["bonus_crit_if_fx"]
					for fx_name in crit_fx.get("effects", []):
						if has_fx(t, String(fx_name)):
							var wanted_cd: float = float(crit_fx.get("crit_dmg", 0.0))
							var wanted_cr: float = float(crit_fx.get("crit", 0.0))
							hit_opts["crit_dmg_bonus"] = maxf(float(hit_opts.get("crit_dmg_bonus", 0.0)), maxf(0.0, wanted_cd - strongest_buff(u, "crit_dmg")))
							hit_opts["crit_chance_bonus"] = maxf(float(hit_opts.get("crit_chance_bonus", 0.0)), maxf(0.0, wanted_cr - strongest_buff(u, "crit")))
							break
				if force_crit:
					hit_opts["force_crit"] = true
				if bool(sk.get("force_crit_last", false)) and i == hits.size() - 1:
					hit_opts["force_crit"] = true
					hit_opts["crit_dmg_bonus"] = float(sk.get("last_crit_dmg_bonus", 0.0))
				var dealt_hit: int = deal_damage(u, t, stat_key, skill_mult(u, t, sk, target_base_mult), hit_ign, hit_opts)
				if legacy(u, "oden") and key == "s1" and i == 1:
					var bleed_target: Dictionary = t
					if dealt_hit <= 0 and int(action_blocks.get("action", -1)) == action_id and action_blocks.has(str(t["uid"])):
						var oden_blocker: Dictionary = find_unit(int(action_blocks[str(t["uid"])]))
						if not oden_blocker.is_empty():
							bleed_target = oden_blocker
					if (dealt_hit > 0 or bleed_target != t) and bleed_target["alive"]:
						apply_status(u, bleed_target, {"t": "bleed", "turns": 2, "source_pct": 0.30, "source_atk_snapshot": float(u.get("oden_action_atk", attack_power(u, "atk"))), "scale": "atk", "chance": 0.60, "label": "Chảy máu · Enma"})
				if legacy(u, "oden") and key == "ult" and int(t["uid"]) == int(main.get("uid", -1)) and dealt_hit > 0 and t["alive"]:
					kit(u).apply_scar(self, u, t)
				if akainu_execute_ready and dealt_hit > 0 and t["alive"]:
					var execution_damage: int = mini(int(round(float(t["max_hp"]) * 0.12)), int(round(attack_power(u, "mag") * 3.0)))
					apply_damage(t, execution_damage, true, int(u["uid"]))
					float_text(popup_pos(t), "Kết liễu %d" % execution_damage, Color(1.0, 0.2, 0.1), 20)
				if legacy(u, "enel") and has_fx(t, "shock") and int(u.get("enel_last_action_id", -1)) != action_id:
					u["energy"] = mini(100, int(u["energy"]) + 10)
					u["enel_last_action_id"] = action_id
					refresh_unit(u)
				total += dealt_hit
				if bool(sk.get("break_shield", false)) and int(t.get("shield", 0)) > 0:
					t["shield"] = 0
					trim_shield_layers(t)
					refresh_unit(t)
				if sk.get("detonate_poison", false) and i == 0:
					detonate_dot(t, "poison", "Kích nổ độc", Color(0.85, 0.45, 1.0))
				if sk.get("detonate_burn", false) and i == 0:
					detonate_dot(t, "burn", "Kích nổ Burn", Color(1.0, 0.55, 0.2))

				if dealt_hit > 0 and not damaged_ids.has(t["uid"]):
					damaged_ids[t["uid"]] = true
					damaged.append(t)
				# Đòn bị Chặn đòn: hiệu ứng đi kèm (on_hit) áp lên người chặn thay cho mục tiêu ban đầu.
				if dealt_hit <= 0 and int(action_blocks.get("action", -1)) == action_id and action_blocks.has(str(t["uid"])):
					var blocker: Dictionary = find_unit(int(action_blocks[str(t["uid"])]))
					if not blocker.is_empty() and blocker["alive"] and not damaged_ids.has(blocker["uid"]):
						damaged_ids[blocker["uid"]] = true
						damaged.append(blocker)
			var splash_condition_met: bool = not bool(sk.get("splash_if_kill", false)) or (not main.is_empty() and not main["alive"])
			if i == 0 and sk.has("splash") and u["alive"] and splash_condition_met:
				for o in enemies:
					if (not main.is_empty() and o["uid"] == main["uid"]) or not o["alive"]:
						continue
					if sk.get("splash_adjacent", false):
						var same_row: bool = floori(float(int(o.get("slot", 0))) / 3.0) == floori(float(int(main.get("slot", 0))) / 3.0)
						var next_column: bool = absi((int(o.get("slot", 0)) % 3) - (int(main.get("slot", 0)) % 3)) == 1
						if not same_row or not next_column:
							continue
					elif sk.get("splash_same_row", false):
						var same_row: bool = is_front_slot(int(o.get("slot", 0))) == is_front_slot(int(main.get("slot", 0)))
						if not same_row:
							continue
					await play_skill_impact(u, o, key, sk, 0)
					if not u["alive"] or not o["alive"]:
						continue
					var splash_damage: int = deal_damage(u, o, stat_key, skill_mult(u, o, sk, float(sk["splash"])), float(sk.get("splash_ignore_def", ign)), {"is_ultimate": key == "ult", "skill_key": key, "area": true, "pierce": bool(sk.get("splash_pierce", sk.get("pierce", false)))})
					total += splash_damage
					if splash_damage > 0 and not damaged_ids.has(o["uid"]):
						damaged_ids[o["uid"]] = true
						damaged.append(o)
				if sk.has("energy_if_splash_kill") and not main.is_empty() and not main["alive"]:
					u["energy"] = mini(100, int(u["energy"]) + int(sk["energy_if_splash_kill"]))
						
						
			# Chỉ tạo cinematic impact khi hit thực sự gây damage.
			if total > damage_before_hit and not cinematic_hit_used:

				if key == "ult":
					cinematic_hit_used = true
					
					if u["id"] == "kaido":
						# Xác định tâm vụ nổ giữa các mục tiêu
						var blast_center: Vector2 = Vector2.ZERO

						for target in targets:
							blast_center += unit_center(target)

						if not targets.is_empty():
							blast_center /= float(targets.size())
						else:
							blast_center = ARENA_CAST_CENTER

						# Hiệu ứng va chạm lớn tại vị trí mục tiêu
						spawn_skill_vfx(
							blast_center,
							"impact",
							Color(1.0, 0.55, 0.15, 0.95),
							155.0,
							0.32
						)

						# Kaido: điểm nổ nặng hơn, nhưng vẫn giữ rung gọn để không che trận đấu.
						shake_screen(12.0)
						await play_hit_stop(0.12, 0.05)

					else:
						# Ultimate: hit-stop rõ hơn để nhấn khoảnh khắc trúng đòn.
						shake_screen(8.0)
						await play_hit_stop(0.11, 0.08)

				elif key == "s2":
					cinematic_hit_used = true

					shake_screen(5.0)
					await play_hit_stop(0.085, 0.14)

				elif key == "s1":
					cinematic_hit_used = true
					shake_screen(3.5)
					await play_hit_stop(0.075, 0.20)

				else:
					# Đòn thường cũng có một nhịp va chạm nhẹ, không dừng nhịp trận.
					cinematic_hit_used = true
					shake_screen(2.5)
					await play_hit_stop(0.055, 0.25)

			if not hit_any:
				break

			if not has_character_animation(u, key):
				await _pause(0.15)

		var highest_attack_enemy: Dictionary = {}
		var stun_applied := 0
		if sk.has("special_target_high_atk"):
			for enemy in targets:
				if highest_attack_enemy.is_empty() or get_stat(enemy, "atk") > get_stat(highest_attack_enemy, "atk"):
					highest_attack_enemy = enemy
		var lowest_hard_cc_target: Dictionary = lowest_ratio(enemies) if not enemies.is_empty() else {}
		for t in damaged:
			if t["alive"] and u["alive"]:
				if sk.has("weaken_shield_pct"):
					t["shield"] = int(round(float(t["shield"]) * (1.0 - float(sk["weaken_shield_pct"]))))
					trim_shield_layers(t)
					refresh_unit(t)
				if sk.has("on_hit_if") and has_fx(t, String(sk["on_hit_if"].get("if", ""))):
					for st in sk["on_hit_if"].get("effects", []):
						apply_status(u, t, st)
				for st in sk.get("on_hit", []):
					if legacy(u, "oden") and key == "s1":
						continue
					if sk.has("special_target_lowest_hard_cc") and String(st.get("t", "")) == "petrify" and not lowest_hard_cc_target.is_empty() and int(t["uid"]) == int(lowest_hard_cc_target["uid"]):
						continue
					if st.get("t", "") == "stun" and sk.has("max_stun_targets") and stun_applied >= int(sk["max_stun_targets"]):
						continue
					if sk.has("special_target_high_atk") and st.get("stat", "") == "accuracy" and int(t["uid"]) == int(highest_attack_enemy.get("uid", -1)):
						continue
					var had_stun: bool = has_fx(t, "stun")
					apply_status(u, t, st)
					if u["id"] == "kaido" and key == "s1" and st.get("t", "") == "burn" and has_fx(t, "burn"):
						attach_kaido_aura(t, "kaido_burn", 5)
					if st.get("t", "") == "stun" and not had_stun and has_fx(t, "stun"):
						stun_applied += 1
				if sk.has("special_target_high_atk") and int(t["uid"]) == int(highest_attack_enemy.get("uid", -1)):
					apply_status(u, t, sk["special_target_high_atk"])
				if sk.has("special_target_lowest_hard_cc") and not lowest_hard_cc_target.is_empty() and int(t["uid"]) == int(lowest_hard_cc_target["uid"]):
					apply_status(u, t, sk["special_target_lowest_hard_cc"])
				if sk.has("freeze_if_chill"):
					var previous_chill: int = int(chill_before.get(int(t["uid"]), 0))
					var threshold: int = int(sk["freeze_if_chill"].get("stacks", 2))
					var freeze_chance: float = 1.0 if previous_chill >= threshold else float(sk["freeze_if_chill"].get("chance", 1.0))
					apply_status(u, t, {"t": "freeze", "turns": 1, "chance": freeze_chance, "guaranteed": bool(sk["freeze_if_chill"].get("guaranteed", false)) and previous_chill >= threshold})
				if sk.get("dispel_priority", "") == "defensive":
					dispel_garp_defensive(u, t)
				elif int(sk.get("dispel", 0)) > 0:
					dispel(t, int(sk["dispel"]))
		if legacy(u, "oden") and u["alive"] and key == "basic":
			var basic_heal: float = minf(float(u.get("oden_action_hp_loss", 0)) * 0.20, float(u["max_hp"]) * 0.03)
			if basic_heal > 0.0:
				heal_unit(u, u, basic_heal)
		if legacy(u, "oden") and u["alive"] and key == "ult":
			var ultimate_heal: float = minf(float(u.get("oden_action_hp_loss", 0)) * 0.15, float(u["max_hp"]) * 0.12)
			if ultimate_heal > 0.0:
				heal_unit(u, u, ultimate_heal)
		if sk.has("lifesteal") and total > 0 and u["alive"]:
			heal_unit(u, u, total * float(sk["lifesteal"]))
		if sk.has("self_damage_pct") and u["alive"]:
			var self_damage: int = mini(int(u["hp"]) - 1, mini(int(round(float(u["max_hp"]) * float(sk["self_damage_pct"]))), int(round(get_stat(u, "atk") * 1.1))))
			if self_damage > 0:
				apply_damage(u, self_damage, true, int(u["uid"]))
		if total > 0 and legacy(u, "ace"):
			u["stacks"]["flame_ember"] = mini(3, int(u["stacks"].get("flame_ember", 0)) + 1)
		if total > 0 and legacy(u, "rayleigh") and key in ["s1", "s2"]:
			u["stacks"]["haki_mastery"] = mini(3, int(u["stacks"].get("haki_mastery", 0)) + 1)
		if sk.get("extra_turn_on_kill", false) and tgt in ["enemy", "enemy_low"] and not main["alive"] and not u.get("ult_repeated", false):
			u["extra_turn"] = true
			u["repeat_ult"] = true
			u["ult_repeated"] = true

	if not support_targets.is_empty():
		targets = support_targets
		main = support_main

	# Counter/reflect can kill the caster during a multi-hit skill.
	# Stop the action without allowing a dead unit to apply heals or buffs.
	if not u["alive"]:
		u["casting_animation"] = false
		u["node"].z_index = 0
		return

	# Support skills do not have damage hit frames, but still need a casting beat.
	if not sk.has("hits") and u["alive"]:
		await cast_strike_motion(u, motion)

	# --- hồi máu / giải hiệu ứng ---
	var marco_ult_heal: bool = u["id"] == "marco" and key == "ult" and has_character_animation(u, key)
	var marco_s1_heal: bool = u["id"] == "marco" and key == "s1"
	var marco_s2_heal: bool = u["id"] == "marco" and key == "s2"
	if marco_s1_heal and u["alive"]:
		# S1: the blue flame field opens first, then feather-light pulses land on the team.
		spawn_marco_team_heal_vfx(u, true)
		spawn_marco_bluebird_threads(u, targets)
		await _pause(marco_healing_travel_time(targets))
	elif marco_s2_heal and u["alive"]:
		# S2: Phoenix light travels only to its two selected allies before the ward forms.
		spawn_marco_bluebird_threads(u, targets)
		await _pause(marco_healing_travel_time(targets))
	if marco_ult_heal and u["alive"]:
		# Frame 18 is the healing release: phoenix light reaches the allies here.
		await wait_for_character_frame(u, key, 17)
		spawn_marco_team_heal_vfx(u)
	if sk.has("heal"):
		var hl = sk["heal"]
		for t in targets:
			if not t["alive"]:
				continue
			if marco_ult_heal or marco_s1_heal or marco_s2_heal:
				spawn_marco_ally_pulse(t)
			else:
				spawn_skill_vfx(unit_center(t), "heal", fx_color, 75.0, 0.42)
			var heal_basis: float = float(t["max_hp"])
			if hl.has("scale"):
				heal_basis = float(attack_power(u, String(hl["scale"])))
			var healing: int = heal_unit(u, t, heal_basis * float(hl["pct"]))
			if sk.has("store_from_heal"):
				add_store(u, int(round(float(healing) * float(sk["store_from_heal"]))))
			cleanse(t, int(hl.get("cleanse", 0)))
			if marco_ult_heal:
				await _pause(0.045)
	if sk.has("hard_cc_cleanse") or sk.has("hard_cc_cleanse_lowest") or sk.has("hard_cc_cleanse_highest_atk"):
		var hard_targets: Array = alive_units(int(u["team"]))
		if sk.has("hard_cc_cleanse_lowest") and not hard_targets.is_empty():
			hard_targets = [lowest_ratio(hard_targets)]
		elif sk.has("hard_cc_cleanse_highest_atk") and not hard_targets.is_empty():
			var highest_cc_target: Dictionary = hard_targets[0]
			for ally in hard_targets:
				if get_stat(ally, "atk") > get_stat(highest_cc_target, "atk"):
					highest_cc_target = ally
			hard_targets = [highest_cc_target]
		var cc_limit: int = int(sk.get("hard_cc_cleanse", sk.get("hard_cc_cleanse_lowest", sk.get("hard_cc_cleanse_highest_atk", 0))))
		for target_unit in hard_targets:
			cleanse_hard_cc(target_unit, cc_limit)
	if sk.get("energy_exhaust_self", false):
		apply_status(u, u, {"t": "exhaustion", "turns": 1})
	if sk.has("cleanse_lowest") and not allies.is_empty():
		cleanse(lowest_ratio(allies), int(sk["cleanse_lowest"]))
	if sk.has("revive_ally") and u["alive"]:
		var revive: Dictionary = sk["revive_ally"]
		revive_ally(u, float(revive.get("pct", 0.35)), bool(revive.get("once", true)))
		allies = alive_units(u["team"])
	if sk.has("self_heal") and u["alive"]:
		heal_unit(u, u, float(u["max_hp"]) * float(sk["self_heal"]))
	if sk.has("heal_lowest_ally") and not allies.is_empty():
		var heal_target: Dictionary = lowest_ratio(allies)
		var heal_stat: String = String(sk.get("heal_lowest_ally_scale", "mag"))
		heal_unit(u, heal_target, get_stat(u, heal_stat) * float(sk["heal_lowest_ally"]))
	if sk.has("cleanse_lowest") and not allies.is_empty():
		cleanse(lowest_ratio(allies), int(sk["cleanse_lowest"]))
	if sk.get("cleanse_self", false):
		cleanse(u, 1)

	# --- khiên ---
	if sk.has("shield"):
		var sh = sk["shield"]
		var shield_basis: float = float(u["max_hp"])
		if sh.has("scale"):
			shield_basis = float(attack_power(u, String(sh["scale"])))
		var amt = int(shield_basis * float(sh["pct"]))
		var recips = allies if sh.get("to", "self") == "allies" else targets if sh.get("to", "self") == "targets" else [u]
		for t in recips:
			if not t["alive"]:
				continue
			if u["id"] == "marco" and key == "s2":
				spawn_marco_shield_ward(t)
			elif u["id"] == "kaido" and key == "s2":
				spawn_kaido_vfx("kaido_guard_flash", unit_center(t), 94.0, 0.36)
			else:
				spawn_skill_vfx(unit_center(t), "shield", Color(0.5, 0.8, 1.0, 0.8), 82.0, 0.48)
			add_shield(t, amt)
	# --- gánh sát thương (khối dùng chung) ---
	if sk.has("guard") and u["alive"]:
		apply_guard_block(u, sk["guard"], targets, allies)
	if sk.has("block") and u["alive"]:
		apply_block_block(u, sk["block"])
	if sk.has("max_hp_increase_pct_once") and not bool(u.get("kaido_max_hp_s2_used", false)):
		var max_hp_gain: int = int(round(float(u["max_hp"]) * float(sk["max_hp_increase_pct_once"])))
		u["max_hp"] = int(u["max_hp"]) + max_hp_gain
		u["hp"] = int(u["hp"]) + max_hp_gain
		u["kaido_max_hp_s2_used"] = true
	if sk.has("team_heal"):
		var team_heal: Dictionary = sk["team_heal"]
		var team_heal_basis: float = attack_power(u, String(team_heal.get("scale", "mag")))
		for ally in alive_units(u["team"]):
			heal_unit(u, ally, team_heal_basis * float(team_heal.get("pct", 0.0)))
	if sk.has("team_shield"):
		var team_shield: Dictionary = sk["team_shield"]
		var team_shield_basis: float = attack_power(u, String(team_shield.get("scale", "mag")))
		for ally in alive_units(u["team"]):
			add_shield(ally, int(team_shield_basis * float(team_shield.get("pct", 0.0))))
	if sk.has("energy_to_all"):
		for ally in alive_units(u["team"]):
			grant_external_energy(u, ally, int(sk["energy_to_all"]))
	for enemy_effect in sk.get("enemy_fx", []):
		for enemy in alive_units(1 - int(u["team"])):
			apply_status(u, enemy, enemy_effect)
	if sk.has("release_store") and u["alive"]:
		release_store(u, sk["release_store"], targets)
	for target_effect in sk.get("target_fx", []):
		for target_unit in targets:
			if target_unit["alive"]:
				apply_status(u, target_unit, target_effect)
	if sk.has("energy_drain"):
		for target_unit in enemies:
			if target_unit["alive"]:
				target_unit["energy"] = maxi(0, int(target_unit["energy"]) - int(sk["energy_drain"]))
				refresh_unit(target_unit)
	if sk.has("bonus_lowest") and u["alive"]:
		var remaining_enemies: Array = alive_units(1 - int(u["team"]))
		if not remaining_enemies.is_empty():
			var bonus_target: Dictionary = lowest_ratio(remaining_enemies)
			var bonus_damage: int = deal_damage(u, bonus_target, String(u["main"]), float(sk["bonus_lowest"]), float(sk.get("ignore_def", 0.0)), {"is_ultimate": key == "ult", "skill_key": key, "area": cast_is_area(sk, targets)})
			if bonus_damage > 0 and not damaged_ids.has(bonus_target["uid"]):
				damaged_ids[bonus_target["uid"]] = true
				damaged.append(bonus_target)
	if sk.has("energy_to_highest_atk"):
		var energy_target: Dictionary = allies[0]
		for ally in allies:
			if get_stat(ally, "atk") > get_stat(energy_target, "atk"):
				energy_target = ally
		grant_external_energy(u, energy_target, int(sk["energy_to_highest_atk"]))
	if sk.has("energy_to_top_two"):
		var ranked_allies: Array = allies.duplicate()
		ranked_allies.sort_custom(func(a: Dictionary, b: Dictionary): return get_stat(a, "atk") > get_stat(b, "atk"))
		for energy_target in ranked_allies.slice(0, mini(2, ranked_allies.size())):
			grant_external_energy(u, energy_target, int(sk["energy_to_top_two"]))

	# --- buff bản thân / cả đội ---
	if u["alive"]:
		for st in sk.get("self_fx", []):
			apply_status(u, u, st)
		if sk.has("self_fx") or sk.has("team_fx"):
			spawn_skill_vfx(unit_center(u), "aura", fx_color, 72.0, 0.48)
	for t in allies:
		if t["alive"]:
			for st in sk.get("team_fx", []):
				apply_status(u, t, st)
			if u["id"] == "marco" and key == "s1":
				spawn_marco_guard_spark(t)
	if sk.has("energy_on_kill") and not main.is_empty() and not main["alive"]:
		if legacy(u, "zoro"):
			grant_self_energy(u, int(sk["energy_on_kill"]))
		else:
			u["energy"] = mini(100, int(u["energy"]) + int(sk["energy_on_kill"]))
			refresh_unit(u)
	if sk.has("energy_on_cast"):
		u["energy"] = mini(100, int(u["energy"]) + int(sk["energy_on_cast"]))
		refresh_unit(u)

	if sk.has("set_next_bonus"):
		u["next_bonus"] = float(sk["set_next_bonus"])
		float_text(popup_pos(u), "Sẵn sàng!", Color(1, 0.8, 0.3), 20)
	if sk.get("fire", false):
		u["stacks"]["flame"] = mini(5, stack(u, "flame") + 1)
	if u["alive"]:
		kit(u).on_cast(self, u, key, sk, targets)

	if has_character_animation(u, key):
		await finish_character_animation(u, key)
	else:
		await _pause(0.2)
	u["casting_animation"] = false
	if u["alive"]:
		await cast_recover(u, home, motion)
	# Always reset layering, including if death happened while returning.
	u["node"].z_index = 0

# ======================================================================
#  VFX TUNG CHIEU (khong can asset / particle / shader ben ngoai)
# ======================================================================
func unit_center(u: Dictionary) -> Vector2:
	return u["node"].position + Vector2(0.0, -float(u["h"]) * 0.55)


func attach_kaido_aura(u: Dictionary, kind: String, layer_order: int = 6) -> void:
	if instant:
		return
	if not u.has("node") or not is_instance_valid(u["node"]):
		return
	var ref_key: String = "kaido_guard_fx" if kind == "kaido_guard" else "kaido_burn_fx" if kind == "kaido_burn" else "kaido_passive_fx"
	var existing = u.get(ref_key, null)
	if existing is Node2D and is_instance_valid(existing):
		return
	var aura := BattleVFX.new()
	aura.kind = kind
	aura.radius = 58.0 if kind == "kaido_burn" else 68.0
	aura.persistent = true
	aura.z_index = layer_order
	aura.position = Vector2(0.0, -float(u["h"]) * 0.55)
	u["node"].add_child(aura)
	u[ref_key] = aura


func spawn_kaido_vfx(kind: String, pos: Vector2, radius: float, duration: float, from_pos: Vector2 = Vector2.ZERO, to_pos: Vector2 = Vector2.ZERO) -> void:
	if instant:
		return
	var fx := BattleVFX.new()
	fx.kind = kind
	fx.tint = Color(0.10, 0.72, 1.0, 0.92)
	fx.radius = radius
	fx.position = pos
	fx.from_point = from_pos - pos
	fx.to_point = to_pos - pos
	fx.z_index = 26
	add_child(fx)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fx, "progress", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(fx.queue_free)


func play_kaido_action_vfx(u: Dictionary, key: String, targets: Array) -> void:
	if instant:
		return
	var destination: Vector2 = ARENA_CAST_CENTER
	if not targets.is_empty():
		destination = Vector2.ZERO
		for target in targets:
			destination += unit_center(target)
		destination /= float(targets.size())
	var origin: Vector2 = unit_center(u)
	if key == "s1":
		var breath_start: Vector2 = origin + Vector2((1.0 if int(u["team"]) == 0 else -1.0) * 18.0, -18.0)
		spawn_kaido_vfx("kaido_transform", origin, 104.0, 0.30)
		spawn_kaido_vfx("kaido_breath", destination, 245.0, 0.48, breath_start, destination)
		await get_tree().create_timer(0.22).timeout
	elif key == "ult":
		var dragon_entry: Vector2 = destination + Vector2(0.0, -300.0)
		spawn_kaido_vfx("kaido_crash", destination, 250.0, 0.66, dragon_entry, destination)
		shake_screen(9.0)
		await get_tree().create_timer(0.28).timeout
	
func ensure_ultimate_cutin_layer() -> void:
	if ulti_cutin_layer != null:
		return

	ulti_cutin_layer = CanvasLayer.new()
	ulti_cutin_layer.layer = 50
	add_child(ulti_cutin_layer)

	# Nen toi nhe. QUAN TRONG: phai IGNORE chuot, neu khong ColorRect phu kin man hinh
	# se chan moi cu click (ke ca nut Toc do) ngay ca khi no trong suot.
	ulti_cutin_dim = ColorRect.new()
	ulti_cutin_dim.color = Color(0, 0, 0, 0.0)
	ulti_cutin_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ulti_cutin_dim.visible = false
	ulti_cutin_layer.add_child(ulti_cutin_dim)

	ulti_cutin_root = Node2D.new()
	ulti_cutin_root.visible = false
	ulti_cutin_layer.add_child(ulti_cutin_root)

	# Nen khung hinh chu nhat cat cheo
	ulti_cutin_panel = Polygon2D.new()
	ulti_cutin_root.add_child(ulti_cutin_panel)

	ulti_cutin_lines = BATTLE_HUD.CutinLines.new()
	ulti_cutin_root.add_child(ulti_cutin_lines)

	# Anh nhan vat: Polygon2D co texture, nen tu dong bi cat dung theo khung
	ulti_cutin_portrait = Polygon2D.new()
	ulti_cutin_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ulti_cutin_root.add_child(ulti_cutin_portrait)

	# Vien sang quanh khung
	ulti_cutin_glow = Line2D.new()
	ulti_cutin_glow.closed = true
	ulti_cutin_glow.width = 6.0
	ulti_cutin_glow.joint_mode = Line2D.LINE_JOINT_SHARP
	ulti_cutin_root.add_child(ulti_cutin_glow)

	# Ten nhan vat (nam trong root de truot cung khung)
	ulti_cutin_name = Label.new()
	ulti_cutin_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ulti_cutin_name.add_theme_font_size_override("font_size", 34)
	ulti_cutin_name.add_theme_color_override("font_color", Color.WHITE)
	ulti_cutin_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	ulti_cutin_name.add_theme_constant_override("outline_size", 8)
	ulti_cutin_name.add_theme_font_override("font", HakiUI.display_font())
	ulti_cutin_root.add_child(ulti_cutin_name)
	ulti_cutin_skill = BATTLE_HUD.fire_text("", 38)
	ulti_cutin_root.add_child(ulti_cutin_skill)


func character_display_name(uid: String) -> String:
	match uid:
		"zoro":
			return "Zoro"
		"sabo":
			return "Sabo"
		"reiju":
			return "Reiju"
		"shanks":
			return "Shanks"
		"jinbei":
			return "Jinbei"
		"kaido":
			return "Kaido"
		"chopper":
			return "Chopper"
		"ace":
			return "Ace"
		_:
			return uid.capitalize()


func play_ultimate_cutin(u: Dictionary, skill_name: String = "") -> void:
	if instant:
		return
	ensure_ultimate_cutin_layer()

	var view_size: Vector2 = get_viewport_rect().size
	ulti_cutin_dim.size = view_size
	ulti_cutin_dim.visible = true

	var from_left: bool = int(u["team"]) == 0

	# --- Khung: chiem khoang NUA SAN ben phe dang tung chieu, hinh chu nhat cat cheo ---
	var half_w: float = view_size.x * 0.5
	var skew: float = 70.0
	var y_top: float = view_size.y * 0.20
	var y_bottom: float = view_size.y * 0.80
	var x0: float = 0.0 if from_left else half_w
	var x1: float = half_w if from_left else view_size.x

	var pts: PackedVector2Array
	if from_left:
		# canh cat cheo la canh phia trong (ben phai)
		pts = PackedVector2Array([
			Vector2(x0, y_top), Vector2(x1, y_top),
			Vector2(x1 - skew, y_bottom), Vector2(x0 - skew, y_bottom)])
	else:
		pts = PackedVector2Array([
			Vector2(x0, y_top), Vector2(x1, y_top),
			Vector2(x1 + skew, y_bottom), Vector2(x0 + skew, y_bottom)])

	# --- Mau theo nhan vat ---
	var dark_color := Color(0.04, 0.04, 0.05, 0.94)
	var accent_color := Color(1.00, 0.20, 0.20, 0.95)
	match str(u["id"]):
		"zoro":
			accent_color = Color(0.22, 0.95, 0.45, 0.95)
		"sabo":
			accent_color = Color(1.00, 0.45, 0.12, 0.95)
		"reiju":
			accent_color = Color(0.95, 0.35, 0.85, 0.95)
		"shanks":
			accent_color = Color(1.00, 0.20, 0.20, 0.95)
		"jinbei":
			accent_color = Color(0.25, 0.70, 1.00, 0.95)
		"kaido":
			accent_color = Color(0.65, 0.35, 1.00, 0.95)
		"chopper":
			accent_color = Color(0.45, 1.00, 0.50, 0.95)
		"ace":
			accent_color = Color(1.00, 0.55, 0.10, 0.95)
		_:
			accent_color = Color(String(CUTIN_COLORS.get(str(u["id"]), "ff3333")))

	ulti_cutin_panel.polygon = pts
	ulti_cutin_panel.color = Color.WHITE
	# Nền đổ màu theo nhân vật, tối dần xuống chân để chữ dễ đọc.
	var glow_color := accent_color.darkened(0.25)
	var deep_color := accent_color.lerp(dark_color, 0.72)
	ulti_cutin_panel.vertex_colors = PackedColorArray([glow_color, glow_color, deep_color, deep_color])
	ulti_cutin_lines.setup(pts, accent_color.lightened(0.45))
	ulti_cutin_glow.points = pts
	ulti_cutin_glow.default_color = accent_color

	# --- Anh nhan vat: lay frame dau cua clip dung yen de cat vung than nguoi ---
	var portrait_tex: Texture2D = null
	var actor_sprite: AnimatedSprite2D = u.get("body") as AnimatedSprite2D
	if actor_sprite != null and actor_sprite.sprite_frames != null:
		var frames: SpriteFrames = actor_sprite.sprite_frames
		var standing_clip: String = CHARACTER_ANIMATIONS.standing_clip(frames)
		if not standing_clip.is_empty():
			portrait_tex = frames.get_frame_texture(standing_clip, 0)

	if portrait_tex != null:
		# Hop bao cua khung
		var min_x: float = minf(pts[0].x, pts[3].x)
		var max_x: float = maxf(pts[1].x, pts[2].x)
		var bb_pos := Vector2(min_x, y_top)
		var bb_size := Vector2(max_x - min_x, y_bottom - y_top)
		var aspect: float = bb_size.x / bb_size.y

		# Crop is character-specific after transparent margins were trimmed from idle frames.
		var canvas: Vector2 = portrait_tex.get_size()
		var pivot: Vector2 = CHARACTER_ANIMATIONS.IDLE_PIVOTS.get(str(u["id"]), Vector2(canvas.x * 0.5, canvas.y))
		var body_px: float = float(CHARACTER_ANIMATIONS.BODY_REFERENCE_PX.get(str(u["id"]), 250.0))
		var src_h: float = minf(body_px * 1.2, minf(canvas.y, canvas.x / aspect))
		var src_w: float = src_h * aspect
		var src_x: float = clampf(pivot.x - src_w * 0.5, 0.0, canvas.x - src_w)
		# Canh theo đỉnh đầu: khung rộng nên chỉ chứa nửa người trên, phải thấy mặt.
		var src_y: float = clampf(pivot.y - body_px * float(CUTIN_HEAD.get(str(u["id"]), 1.04)), 0.0, canvas.y - src_h)

		# Map the selected portrait crop directly onto the cut-in panel.
		var k := Vector2.ONE

		var uvs := PackedVector2Array()
		for p in pts:
			var fx: float = (p.x - bb_pos.x) / bb_size.x
			var fy: float = (p.y - bb_pos.y) / bb_size.y
			if not from_left:
				fx = 1.0 - fx    # phe phai: lat guong de nhan vat huong vao giua san
			uvs.append(Vector2((src_x + src_w * fx) * k.x, (src_y + src_h * fy) * k.y))

		ulti_cutin_portrait.texture = portrait_tex
		ulti_cutin_portrait.polygon = pts
		ulti_cutin_portrait.uv = uvs
		ulti_cutin_portrait.visible = true
	else:
		ulti_cutin_portrait.visible = false

	# --- Ten nhan vat o day khung ---
	ulti_cutin_name.text = character_display_name(str(u["id"]))
	ulti_cutin_name.add_theme_font_size_override("font_size", 22)
	ulti_cutin_name.size = Vector2(420.0, 34.0)
	ulti_cutin_skill.text = skill_name
	# Tên chiêu dài thì thu nhỏ cho vừa khung.
	ulti_cutin_skill.add_theme_font_size_override("font_size", clampi(int(38.0 * 20.0 / maxf(20.0, skill_name.length())), 18, 38))
	ulti_cutin_skill.size = Vector2(480.0, 56.0)
	ulti_cutin_skill.position = Vector2(x0 + 12.0 if from_left else x1 - 492.0, y_bottom - 62.0)
	if from_left:
		ulti_cutin_name.position = Vector2(x0 + 40.0, y_bottom - 92.0)
		ulti_cutin_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		ulti_cutin_name.position = Vector2(x1 - 460.0, y_bottom - 92.0)
		ulti_cutin_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# --- Trang thai dau + truot vao ---
	ulti_cutin_root.visible = true
	ulti_cutin_dim.color.a = 0.0
	ulti_cutin_root.modulate.a = 0.0
	var slide: float = half_w * 1.1
	ulti_cutin_root.position = Vector2(-slide if from_left else slide, 0.0)

	var t_in := create_tween()
	t_in.set_parallel(true)
	t_in.tween_property(ulti_cutin_dim, "color:a", 0.30, ULT_CUTIN_IN_TIME)
	t_in.tween_property(ulti_cutin_root, "position:x", 0.0, ULT_CUTIN_IN_TIME)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t_in.tween_property(ulti_cutin_root, "modulate:a", 1.0, ULT_CUTIN_IN_TIME)
	await t_in.finished

	await get_tree().create_timer(ULT_CUTIN_HOLD_TIME).timeout

	var t_out := create_tween()
	t_out.set_parallel(true)
	t_out.tween_property(ulti_cutin_dim, "color:a", 0.0, ULT_CUTIN_OUT_TIME)
	t_out.tween_property(ulti_cutin_root, "position:x", slide if from_left else -slide, ULT_CUTIN_OUT_TIME)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t_out.tween_property(ulti_cutin_root, "modulate:a", 0.0, ULT_CUTIN_OUT_TIME)
	await t_out.finished

	ulti_cutin_root.visible = false
	ulti_cutin_dim.visible = false


func skill_style(u: Dictionary, key: String) -> String:
	if key == "basic":
		return "slash" if u["main"] == "atk" else "impact"
	match u["id"]:
		"zoro", "shanks":
			return "slash" 
		"sabo":
			return "slash" if key == "s1" else "fire"
		"ace":
			return "shield" if key == "s2" else "fire"
		"reiju":
			return "poison"
		"chopper":
			return "shield" if key == "s2" else "heal"
		"jinbei":
			return "shield" if key == "s2" else "water"
		"kaido":
			return "kaido_kanabo" if key == "basic" else "fire"
	return "impact"


func has_projectile(u: Dictionary, key: String) -> bool:
	if key == "basic":
		return false
	match u["id"]:
		"reiju":
			return true
		"ace":
			return key == "s1" or key == "ult"
		"sabo":
			return key == "s2" or key == "ult"
		"jinbei":
			return key == "s1" or key == "ult"
	return false


func spawn_skill_vfx(pos: Vector2, kind: String, color: Color, radius: float = 65.0, duration: float = 0.32) -> void:
	if instant:
		return
	var fx = BattleVFX.new()
	fx.kind = kind
	fx.tint = color
	fx.radius = radius
	fx.position = pos
	fx.z_index = 25
	add_child(fx)
	var tw = create_tween().set_parallel(true)
	tw.tween_property(fx, "progress", 1.0, duration).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(fx, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(fx.queue_free)


func spawn_marco_team_heal_vfx(src: Dictionary, is_skill: bool = false) -> void:
	if instant:
		return
	var team_units: Array = alive_units(int(src["team"]))
	if team_units.is_empty():
		return
	var field_texture: Texture2D = MARCO_S1_TEAM_FIELD if is_skill else MARCO_TEAM_FIELD
	var center := Vector2.ZERO
	var left: float = INF
	var right: float = -INF
	for ally in team_units:
		var foot: Vector2 = ally["home"]
		center += foot
		left = minf(left, foot.x)
		right = maxf(right, foot.x)
	center /= float(team_units.size())
	var spread: float = maxf(300.0, right - left + 190.0)
	var field_scale: float = clampf(spread / field_texture.get_width(), 0.24, 0.38)
	var field := Sprite2D.new()
	field.texture = field_texture
	field.centered = true
	field.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	field.scale = Vector2.ONE * field_scale
	field.position = center + Vector2(0.0, -52.0)
	field.z_index = 9
	field.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(field)
	var field_tw := create_tween().set_parallel(true)
	field_tw.tween_property(field, "modulate:a", 0.86, 0.20).set_trans(Tween.TRANS_SINE)
	field_tw.tween_property(field, "scale", Vector2.ONE * field_scale * 1.035, 0.85).set_trans(Tween.TRANS_SINE)
	field_tw.chain().tween_property(field, "modulate:a", 0.0, 0.45)
	field_tw.chain().tween_callback(field.queue_free)

	var flash := Sprite2D.new()
	flash.texture = MARCO_TEAM_FLASH
	flash.centered = true
	flash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	flash.scale = Vector2.ONE * clampf(spread / MARCO_TEAM_FLASH.get_width(), 0.22, 0.36)
	flash.position = center + Vector2(0.0, -72.0)
	flash.z_index = 10
	flash.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(flash)
	var flash_tw := create_tween()
	flash_tw.tween_property(flash, "modulate:a", 0.92, 0.10).set_trans(Tween.TRANS_SINE)
	flash_tw.tween_property(flash, "modulate:a", 0.0, 0.42).set_trans(Tween.TRANS_QUAD)
	flash_tw.tween_callback(flash.queue_free)


func spawn_marco_ally_pulse(ally: Dictionary) -> void:
	if instant:
		return
	if not is_instance_valid(ally.get("node")):
		return
	var pulse := Sprite2D.new()
	pulse.texture = MARCO_HEAL_PULSE
	pulse.centered = true
	pulse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var pulse_scale: float = clampf(float(ally["h"]) * 1.25 / MARCO_HEAL_PULSE.get_width(), 0.105, 0.16)
	pulse.scale = Vector2.ONE * pulse_scale * 0.82
	pulse.position = ally["node"].position + Vector2(0.0, -55.0)
	pulse.z_index = 12
	pulse.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(pulse)
	var tw := create_tween()
	tw.tween_property(pulse, "modulate:a", 0.98, 0.10).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(pulse, "scale", Vector2.ONE * pulse_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.10)
	tw.tween_callback(func():
		if is_instance_valid(pulse):
			pulse.texture = MARCO_HEAL_FADE
	)
	tw.tween_property(pulse, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(pulse.queue_free)


func spawn_marco_guard_spark(ally: Dictionary) -> void:
	if instant:
		return
	if not is_instance_valid(ally.get("node")):
		return
	var ring := Line2D.new()
	ring.name = "MarcoBlueBirdGuardRing"
	ring.closed = true
	ring.width = 2.4
	ring.default_color = Color(0.28, 0.93, 1.0, 0.92)
	ring.antialiased = true
	var radius_x: float = float(ally["h"]) * 0.48
	var radius_y: float = float(ally["h"]) * 0.16
	var points := PackedVector2Array()
	for i in range(33):
		var angle: float = TAU * float(i) / 32.0
		points.append(Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	ring.points = points
	ring.position = ally["node"].position + Vector2(0.0, -float(ally["h"]) * 0.44)
	ring.z_index = 11
	ring.modulate.a = 0.0
	add_child(ring)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "modulate:a", 0.9, 0.10).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ring, "scale", Vector2(1.18, 1.25), 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "rotation", TAU * 0.5, 0.52).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(ring, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(ring.queue_free)


func spawn_marco_bluebird_threads(src: Dictionary, recipients: Array) -> void:
	if instant:
		return
	var start: Vector2 = unit_center(src) + Vector2(0.0, -8.0)
	for index in range(recipients.size()):
		var ally: Dictionary = recipients[index]
		if not ally["alive"] or not is_instance_valid(ally.get("node")):
			continue
		var end: Vector2 = unit_center(ally) + Vector2(0.0, -18.0)
		var feather := Sprite2D.new()
		feather.name = "MarcoBlueBirdHealingFeather"
		feather.texture = MARCO_HEALING_FEATHER
		feather.centered = true
		feather.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var feather_scale: float = clampf(float(ally["h"]) * 0.66 / float(MARCO_HEALING_FEATHER.get_width()), 0.045, 0.09)
		feather.scale = Vector2.ONE * feather_scale * 0.78
		feather.position = start
		feather.rotation = (end - start).angle() + 0.72
		feather.z_index = 10
		add_child(feather)
		var travel := create_tween().set_parallel(true)
		var stagger: float = float(index) * 0.055
		travel.tween_property(feather, "position", end, 0.42).set_delay(stagger).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		travel.tween_property(feather, "scale", Vector2.ONE * feather_scale, 0.42).set_delay(stagger).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		travel.tween_property(feather, "rotation", feather.rotation + 0.42, 0.42).set_delay(stagger).set_trans(Tween.TRANS_SINE)
		travel.tween_property(feather, "modulate:a", 0.0, 0.34).set_delay(stagger + 0.12).set_trans(Tween.TRANS_QUAD)
		travel.chain().tween_callback(feather.queue_free)


func marco_healing_travel_time(recipients: Array) -> float:
	# Let the last feather finish its short stagger before HP and shield results land.
	return 0.44 + float(maxi(recipients.size() - 1, 0)) * 0.055


func spawn_marco_shield_ward(target: Dictionary) -> void:
	if instant:
		return
	if not is_instance_valid(target.get("node")):
		return
	var pulse := Sprite2D.new()
	pulse.name = "MarcoBlueFlameShieldActivationPulse"
	pulse.texture = MARCO_S2_SHIELD_PULSE
	pulse.centered = true
	pulse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var pulse_scale: float = clampf(float(target["h"]) * 1.9 / float(MARCO_S2_SHIELD_PULSE.get_width()), 0.12, 0.20)
	pulse.scale = Vector2.ONE * pulse_scale * 0.78
	pulse.position = target["node"].position + Vector2(0.0, -float(target["h"]) * 0.53)
	pulse.z_index = 9
	pulse.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(pulse)
	var pulse_tw := create_tween().set_parallel(true)
	pulse_tw.tween_property(pulse, "modulate:a", 0.82, 0.08).set_trans(Tween.TRANS_SINE)
	pulse_tw.tween_property(pulse, "scale", Vector2.ONE * pulse_scale, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pulse_tw.chain().tween_property(pulse, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD)
	pulse_tw.tween_callback(pulse.queue_free)

	var ward := Sprite2D.new()
	ward.name = "MarcoBlueFlameShieldWard"
	ward.texture = MARCO_S2_SHIELD_WARD
	ward.centered = true
	ward.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ward_scale: float = clampf(float(target["h"]) * 1.8 / float(MARCO_S2_SHIELD_WARD.get_width()), 0.11, 0.24)
	ward.scale = Vector2.ONE * ward_scale * 0.78
	ward.position = target["node"].position + Vector2(0.0, -float(target["h"]) * 0.53)
	ward.rotation = -0.05
	ward.z_index = 10
	ward.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(ward)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ward, "modulate:a", 0.95, 0.12).set_delay(0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ward, "scale", Vector2.ONE * ward_scale, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ward, "rotation", 0.05, 0.42).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_interval(0.28)
	tw.tween_property(ward, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(ward.queue_free)


func show_marco_ult_backdrop() -> void:
	if instant:
		return
	if is_instance_valid(marco_ult_backdrop_tween) and marco_ult_backdrop_tween.is_running():
		marco_ult_backdrop_tween.kill()
	if is_instance_valid(marco_ult_backdrop):
		marco_ult_backdrop.queue_free()
	marco_ult_backdrop = ColorRect.new()
	marco_ult_backdrop.name = "MarcoUltimateDimmer"
	marco_ult_backdrop.color = Color(0.015, 0.025, 0.045, 0.0)
	marco_ult_backdrop.position = Vector2.ZERO
	marco_ult_backdrop.size = get_viewport_rect().size
	marco_ult_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco_ult_backdrop.z_index = 7
	add_child(marco_ult_backdrop)
	marco_ult_backdrop_tween = create_tween()
	marco_ult_backdrop_tween.tween_property(marco_ult_backdrop, "color:a", 0.36, 0.42).set_trans(Tween.TRANS_SINE)


func hide_marco_ult_backdrop() -> void:
	if instant:
		return
	if not is_instance_valid(marco_ult_backdrop):
		return
	if is_instance_valid(marco_ult_backdrop_tween) and marco_ult_backdrop_tween.is_running():
		marco_ult_backdrop_tween.kill()
	marco_ult_backdrop_tween = create_tween()
	marco_ult_backdrop_tween.tween_property(marco_ult_backdrop, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE)
	marco_ult_backdrop_tween.tween_callback(marco_ult_backdrop.queue_free)


func has_character_animation(u: Dictionary, key: String) -> bool:
	if not USE_CHARACTER_ANIMATIONS or not (u.get("body") is AnimatedSprite2D):
		return false
	var spr: AnimatedSprite2D = u["body"]
	return spr.sprite_frames != null and spr.sprite_frames.has_animation(key)


func wait_for_character_frame(u: Dictionary, key: String, frame_number: int) -> void:
	if instant:
		return
	if not has_character_animation(u, key):
		return
	var spr: AnimatedSprite2D = u["body"]
	# Use the actual SpriteFrames playback clock; no fixed-delay / frame-count guesses.
	while spr.animation == StringName(key) and spr.is_playing() and spr.frame < frame_number:
		await spr.frame_changed


func wait_for_hit_frame(u: Dictionary, key: String, hit_index: int, hit_count: int) -> void:
	if instant:
		return
	if not has_character_animation(u, key):
		return
	var begin: int = 4 if key == "ult" else 2
	var finish: int = 10 if key == "ult" else 4
	if u["id"] == "zoro" and key == "basic":
		begin = 4 # Zoro lands the normal-attack hit on frame 5.
		finish = 4
	elif u["id"] == "kaido" and key == "s1":
		begin = 3
		finish = 4
	elif u["id"] == "kaido" and key == "ult":
		begin = 10
		finish = 11
	elif u["id"] in ["garp", "mihawk", "whitebeard"] and key == "ult":
		begin = 8 # Cú va chạm nằm ở khung thứ 9.
		finish = 9

	var scheduled_frame: int = begin
	if hit_count > 1:
			scheduled_frame = int(round(lerpf(float(begin), float(finish), float(hit_index) / float(hit_count - 1))))
	await wait_for_character_frame(u, key, scheduled_frame)



func finish_character_animation(u: Dictionary, key: String) -> void:
	if instant:
		return
	if not has_character_animation(u, key):
		return

	var spr: AnimatedSprite2D = u["body"]

	if not is_instance_valid(spr):
		return

	# Cho animation phat den khi ket thuc thuc su
	if spr.animation == StringName(key) and spr.is_playing():
		await spr.animation_finished
	if u["id"] == "marco" and key == "ult":
		await hide_marco_ult_backdrop()

	# Chi quay ve Battle Loop neu nhan vat con song
	if u["alive"] and is_instance_valid(spr):
		if spr.animation == StringName(key):
			var standing_clip: String = CHARACTER_ANIMATIONS.standing_clip(spr.sprite_frames)
			if not standing_clip.is_empty():
				spr.play(standing_clip)

func play_skill_charge(u: Dictionary, key: String, sk: Dictionary) -> void:
	if instant:
		return
	if key == "basic" and not has_character_animation(u, key):
		return

	if has_character_animation(u, key):
		var spr: AnimatedSprite2D = u["body"]

		# Thoi gian phat animation
		var duration: float = 0.64 if key == "basic" else 1.0

		if key == "ult":
			duration = 2.25
			if u["id"] == "kaido":
				duration = 3.35
		if u["id"] == "marco" and key == "ult":
			duration = 5.80

		# Respect intentional holds (impact / landing) when choosing playback speed.
		var frame_count: int = spr.sprite_frames.get_frame_count(key)
		var frame_units: float = 0.0
		for frame_index in range(frame_count):
			frame_units += spr.sprite_frames.get_frame_duration(key, frame_index)
		var fps: float = frame_units / duration

		# Cap nhat toc do animation
		spr.sprite_frames.set_animation_speed(key, fps)
		spr.speed_scale = 1.0

		u["casting_animation"] = true
		u["node"].z_index = 8

		# Phat animation ky nang
		if u["id"] == "marco" and key == "ult":
			show_marco_ult_backdrop()
		spr.play(key)

		# Cho den frame charge
		await wait_for_character_frame(
			u,
			key,
			3 if key == "ult" else 1
		)
		return

	# VFX du phong
	var col: Color = sk.get(
		"color",
		Color(0.8, 0.9, 1.0, 0.9)
	)

	var pos = unit_center(u)
	if u["id"] == "marco" and key in ["s1", "s2"]:
		await play_marco_support_windup(u, key, col)
		return

	spawn_skill_vfx(
		pos, "aura", col,
		95.0 if key == "ult" else 62.0,
		0.42
	)

	if key == "ult":
		spawn_skill_vfx(
			pos,
			skill_style(u, key),
			col,
			95.0,
			0.52
		)

	await get_tree().create_timer(
		0.28 if key == "ult" else 0.16
	).timeout


func play_marco_support_windup(u: Dictionary, key: String, tint: Color) -> void:
	if instant:
		return
	var body: Node2D = u.get("body") as Node2D
	if body == null or not is_instance_valid(body):
		await get_tree().create_timer(0.16).timeout
		return
	var home_position: Vector2 = u.get("body_base", body.position)
	var home_scale: Vector2 = body.scale
	var rise: float = -9.0 if key == "s1" else -7.0
	var aura_radius: float = 78.0 if key == "s1" else 70.0
	var charge_color: Color = tint.lerp(Color(0.25, 0.84, 1.0, 0.82), 0.25)
	charge_color.a = 0.82
	spawn_skill_vfx(unit_center(u), "aura", charge_color, aura_radius, 0.48)
	var tw := create_tween()
	tw.tween_property(body, "position", home_position + Vector2(0.0, rise), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "scale", home_scale * Vector2(1.015, 0.99), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position", home_position + Vector2(0.0, rise * 0.35), 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(body, "scale", home_scale, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(body, "position", home_position, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished



func fly_skill_orb(from_pos: Vector2, to_pos: Vector2, col: Color, time: float) -> void:
	if instant:
		return
	var ball = BattleVFX.new()
	ball.kind = "orb"
	ball.tint = col
	ball.radius = 23.0
	ball.position = from_pos
	ball.z_index = 28
	add_child(ball)
	var tw = create_tween().set_parallel(true)
	tw.tween_property(ball, "position", to_pos, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(ball, "progress", 1.0, time)
	await tw.finished
	ball.queue_free()


func play_skill_impact(u: Dictionary, t: Dictionary, key: String, sk: Dictionary, hit_index: int) -> void:
	if instant:
		return
	var col: Color = sk.get("color", Color(1.0, 0.95, 0.7, 0.9))
	if has_character_animation(u, key):
		# The full slash/fire/water/poison effect is already baked into the actor's frames.
		# Only show a small impact indicator on the TARGET. Avoid double projectiles.
		spawn_skill_vfx(unit_center(t), "impact", col, 34.0, 0.18)
		await get_tree().create_timer(0.025).timeout
		return
	var kind = skill_style(u, key)
	if u["id"] == "kaido" and key == "basic":
		spawn_kaido_vfx("kaido_kanabo", unit_center(t), 64.0, 0.30)
		await get_tree().create_timer(0.055).timeout
		return
	if has_projectile(u, key) and hit_index == 0:
		if u["id"] == "reiju" and key == "s2":
			await fly_skill_orb(unit_center(t), unit_center(u), col, 0.22)
		else:
			await fly_skill_orb(unit_center(u), unit_center(t), col, 0.23)
	var r = 80.0 if key == "ult" else 57.0
	spawn_skill_vfx(unit_center(t), kind, col, r, 0.36)
	await get_tree().create_timer(0.075).timeout

var hit_stop_active: bool = false


func play_hit_stop(duration: float = 0.07, slow_scale: float = 0.08) -> void:
	if instant:
		return
	if skip_mode:
		return
	if hit_stop_active:
		return

	hit_stop_active = true

	# Làm chậm thời gian trong khoảnh khắc va chạm
	Engine.time_scale = clampf(slow_scale, 0.01, 1.0)

	# Chờ theo thời gian thực
	await get_tree().create_timer(
		duration,
		true,
		false,
		true
	).timeout

	# Khôi phục về tốc độ người chơi đang chọn (kể cả khi vừa bấm nút trong lúc hit-stop)
	Engine.time_scale = float(game_speed)
	hit_stop_active = false

var screen_shake_tween: Tween


func shake_screen(strength: float = 6.0) -> void:
	var audio := _audio()
	if instant or simulating or (audio != null and not bool(audio.get("screen_shake_enabled"))):
		return
	# Hủy rung cũ để tránh nhiều Tween điều khiển cùng vị trí.
	if screen_shake_tween != null:
		if screen_shake_tween.is_running():
			screen_shake_tween.kill()

	# Project hiện tại sử dụng Node2D gốc tại (0, 0).
	position = Vector2.ZERO

	screen_shake_tween = create_tween()

	# Camera shake vẫn chạy theo thời gian thực khi có hit-stop.
	screen_shake_tween.set_ignore_time_scale(true)

	screen_shake_tween.tween_property(
		self, "position",
		Vector2(strength, -strength * 0.5),
		0.035
	)

	screen_shake_tween.tween_property(
		self, "position",
		Vector2(-strength * 0.85, strength * 0.45),
		0.04
	)

	screen_shake_tween.tween_property(
		self, "position",
		Vector2(strength * 0.4, -strength * 0.3),
		0.04
	)

	screen_shake_tween.tween_property(
		self, "position",
		Vector2(-strength * 0.2, strength * 0.15),
		0.035
	)

	# Luôn trả về vị trí ban đầu.
	screen_shake_tween.tween_property(
		self, "position",
		Vector2.ZERO,
		0.055
	)

# No texture needed. All effects are vector primitives drawn on a Node2D canvas.
class BattleVFX extends Node2D:
	var kind: String = "impact"
	var tint: Color = Color.WHITE
	var radius: float = 64.0
	var persistent: bool = false
	var from_point: Vector2 = Vector2.ZERO
	var to_point: Vector2 = Vector2.ZERO
	var progress: float = 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _process(delta: float) -> void:
		if persistent:
			progress = fposmod(progress + delta * 0.55, 1.0)

	func _draw() -> void:
		var p = clampf(progress, 0.0, 1.0)
		var r = radius * (0.68 + 0.48 * p)
		var light = Color(1.0, 1.0, 1.0, 0.9)
		var core = Color(tint.r, tint.g, tint.b, 0.88)
		var haze = Color(tint.r, tint.g, tint.b, 0.28)
		match kind:
			"aura":
				draw_circle(Vector2.ZERO, r * 0.68, haze)
				draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 50, core, 4.0, true)
				for i in range(8):
					var ang = TAU * float(i) / 8.0 + p
					var a = Vector2.RIGHT.rotated(ang) * (r * 0.74)
					var b = Vector2.RIGHT.rotated(ang) * (r * 1.16)
					draw_line(a, b, core, 3.0, true)
			"slash":
				draw_line(Vector2(-r, r * 0.56), Vector2(r, -r * 0.65), core, 15.0, true)
				draw_line(Vector2(-r, r * 0.56), Vector2(r, -r * 0.65), light, 5.0, true)
				draw_line(Vector2(-r * 0.6, -r * 0.72), Vector2(r * 0.72, r * 0.65), core, 10.0, true)
				draw_line(Vector2(-r * 0.6, -r * 0.72), Vector2(r * 0.72, r * 0.65), light, 3.0, true)
				draw_arc(Vector2.ZERO, r * 0.95, -1.9, 0.72, 35, core, 4.0, true)
			"fire":
				draw_circle(Vector2.ZERO, r * 0.53, haze)
				for i in range(8):
					var ang = TAU * float(i) / 8.0 + p * 1.2
					var direction = Vector2.RIGHT.rotated(ang)
					var side = direction.orthogonal()
					var base = direction * (r * 0.2)
					var tip = direction * (r * (0.85 + (i % 3) * 0.1))
					draw_colored_polygon(PackedVector2Array([base + side * r * 0.23, tip, base - side * r * 0.23]), core)
				draw_circle(Vector2.ZERO, r * 0.34, Color(1.0, 0.85, 0.3, 0.87))
				draw_circle(Vector2.ZERO, r * 0.16, light)
			"poison":
				for i in range(9):
					var angle = TAU * float(i) / 9.0 + p * 0.7
					var dist = r * (0.2 + (i % 3) * 0.2)
					var bubble = Vector2.RIGHT.rotated(angle) * dist
					draw_circle(bubble, r * (0.19 + float(i % 3) * 0.045), haze)
					draw_arc(bubble, r * 0.17, 0.0, TAU, 20, core, 2.5, true)
				draw_arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 42, core, 3.0, true)
			"lightning":
				draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 32, haze, 10.0, true)
				for i in range(4):
					var angle = TAU * float(i) / 4.0 + p * 0.2
					var dir = Vector2.RIGHT.rotated(angle)
					var side = dir.orthogonal()
					var points = PackedVector2Array([dir * -r * 0.12, dir * r * 0.23 + side * r * 0.18, dir * r * 0.47 - side * r * 0.14, dir * r * 0.95])
					draw_polyline(points, core, 10.0, true)
					draw_polyline(points, light, 3.0, true)
			"water":
				draw_circle(Vector2.ZERO, r * 0.5, haze)
				for i in range(4):
					var y = float(i - 2) * r * 0.21
					draw_arc(Vector2(0, y), r * (0.65 - i * 0.07), 0.12, PI - 0.12, 26, core, 5.0, true)
				draw_arc(Vector2.ZERO, r * 0.9, 0.0, TAU, 40, light, 2.5, true)
			"heal":
				draw_circle(Vector2.ZERO, r * 0.45, haze)
				draw_arc(Vector2.ZERO, r * 0.72, 0.0, TAU, 48, core, 5.0, true)
				draw_line(Vector2(-r * 0.38, 0), Vector2(r * 0.38, 0), light, 13.0, true)
				draw_line(Vector2(0, -r * 0.38), Vector2(0, r * 0.38), light, 13.0, true)
			"shield":
				draw_circle(Vector2.ZERO, r * 0.55, haze)
				var verts = PackedVector2Array()
				for i in range(7):
					verts.append(Vector2.RIGHT.rotated(TAU * float(i) / 6.0) * r * 0.8)
				draw_polyline(verts, core, 6.0, true)
				draw_arc(Vector2.ZERO, r * 0.52, 0.0, TAU, 36, light, 3.0, true)
			"orb":
				draw_circle(Vector2.ZERO, r * 0.95, haze)
				draw_circle(Vector2.ZERO, r * 0.62, core)
				draw_circle(Vector2.ZERO, r * 0.28, light)
				draw_arc(Vector2.ZERO, r * 1.16, 0.0, TAU, 30, core, 3.0, true)
			"kaido_passive":
				var passive := Color(0.08, 0.72, 1.0, 0.24 + 0.08 * sin(p * TAU))
				draw_arc(Vector2(0.0, 4.0), r * 0.84, PI * 1.08, PI * 1.92, 36, passive, 4.0, true)
				for i in range(5):
					var x: float = float(i - 2) * r * 0.24
					var y: float = -r * (0.36 + 0.08 * sin(p * TAU + float(i)))
					draw_arc(Vector2(x, y), r * 0.12, PI, TAU, 12, Color(0.44, 0.85, 1.0, 0.35), 2.0, true)
			"kaido_guard", "kaido_guard_flash":
				var guard_alpha: float = 0.48 if persistent else 0.82 * (1.0 - p)
				var guard_color := Color(0.12, 0.66, 1.0, guard_alpha)
				draw_arc(Vector2.ZERO, r * (0.86 + 0.025 * sin(p * TAU)), PI * 1.08, PI * 1.92, 44, guard_color, 5.0, true)
				for i in range(9):
					var ang: float = PI * 1.12 + PI * 0.76 * float(i) / 8.0
					var c: Vector2 = Vector2.RIGHT.rotated(ang) * r * 0.72
					var scale_pts := PackedVector2Array([c + Vector2(0, -r * 0.12), c + Vector2(r * 0.11, -r * 0.02), c + Vector2(r * 0.08, r * 0.11), c + Vector2(0, r * 0.17), c + Vector2(-r * 0.08, r * 0.11), c + Vector2(-r * 0.11, -r * 0.02), c + Vector2(0, -r * 0.12)])
					draw_colored_polygon(scale_pts, Color(0.14, 0.56, 0.96, guard_alpha * 0.22))
					draw_polyline(scale_pts, Color(0.58, 0.91, 1.0, guard_alpha), 2.2, true)
				if not persistent:
					draw_circle(Vector2.ZERO, r * (0.18 + p * 0.55), Color(0.78, 0.95, 1.0, 0.22 * (1.0 - p)))
			"kaido_burn":
				for i in range(5):
					var ang: float = TAU * float(i) / 5.0 + p * TAU
					var c: Vector2 = Vector2.RIGHT.rotated(ang) * r * 0.52
					var flame := PackedVector2Array([c + Vector2(-r * 0.10, r * 0.12), c + Vector2(-r * 0.07, -r * 0.06), c + Vector2(0, -r * (0.30 + 0.08 * sin(p * TAU + i))), c + Vector2(r * 0.07, -r * 0.04), c + Vector2(r * 0.10, r * 0.12)])
					draw_colored_polygon(flame, Color(0.05, 0.62, 1.0, 0.24))
					draw_polyline(flame, Color(1.0, 0.76, 0.25, 0.66), 2.4, true)
			"kaido_transform":
				var coil := PackedVector2Array()
				for i in range(28):
					var t: float = float(i) / 27.0
					var angle: float = t * TAU * 1.18 - p * 0.8
					var coil_center := Vector2(cos(angle) * r * 0.48, sin(angle) * r * 0.28 - r * 0.10)
					coil.append(coil_center + Vector2(0.0, sin(t * PI) * r * 0.09))
				draw_polyline(coil, Color(0.04, 0.24, 0.73, 0.88 * (1.0 - p)), r * 0.22, true)
				draw_polyline(coil, Color(0.08, 0.72, 1.0, 0.95 * (1.0 - p)), r * 0.14, true)
				draw_polyline(coil, Color(1.0, 0.83, 0.36, 0.9 * (1.0 - p)), r * 0.04, true)
				var head_pos := Vector2(r * 0.45, -r * (0.45 + 0.14 * p))
				# Các điểm đi vòng quanh đầu rồng (thứ tự sai làm đa giác tự cắt và không vẽ được).
				var head := PackedVector2Array([head_pos + Vector2(r * 0.25, 0), head_pos + Vector2(r * 0.08, r * 0.17), head_pos + Vector2(-r * 0.08, r * 0.17), head_pos - Vector2(r * 0.20, r * 0.10)])
				draw_colored_polygon(head, Color(0.06, 0.48, 0.97, 0.94 * (1.0 - p)))
				draw_line(head_pos + Vector2(-r * 0.06, -r * 0.08), head_pos + Vector2(-r * 0.18, -r * 0.29), Color(1.0, 0.86, 0.43, 0.95 * (1.0 - p)), 3.0, true)
				draw_line(head_pos + Vector2(r * 0.02, -r * 0.08), head_pos + Vector2(r * 0.12, -r * 0.28), Color(1.0, 0.86, 0.43, 0.95 * (1.0 - p)), 3.0, true)
			"kaido_scale_stack":
				var pulse_radius: float = r * (0.35 + 0.7 * p)
				draw_arc(Vector2.ZERO, pulse_radius, 0.0, TAU, 40, Color(0.23, 0.82, 1.0, 0.72 * (1.0 - p)), 4.0, true)
				for i in range(4):
					var c: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / 4.0 + p) * r * 0.48
					draw_arc(c, r * 0.15, 0.0, TAU, 16, Color(0.72, 0.91, 1.0, 0.78 * (1.0 - p)), 2.0, true)
			"kaido_breath":
				var delta_line: Vector2 = to_point - from_point
				var axis: Vector2 = delta_line.normalized()
				var normal: Vector2 = axis.orthogonal()
				var reach: float = delta_line.length() * (0.35 + 0.72 * p)
				var width: float = r * (0.10 + 0.20 * sin(PI * p))
				for lane in range(3):
					var points := PackedVector2Array()
					for step in range(15):
						var t: float = float(step) / 14.0
						var wave: float = sin(t * TAU * 1.35 - p * 5.0 + float(lane) * 1.1) * width * t
						points.append(from_point + axis * (reach * t) + normal * wave)
					draw_polyline(points, core if lane != 1 else Color(0.16, 0.78, 1.0, 0.92), width * (0.54 if lane == 1 else 0.8), true)
					draw_polyline(points, Color(1.0, 0.88, 0.43, 0.88), width * 0.16, true)
				draw_arc(to_point, r * (0.2 + 0.42 * p), -PI, PI, 32, Color(1.0, 0.83, 0.33, 0.8 * (1.0 - p)), 3.0, true)
			"kaido_crash":
				var dir: Vector2 = (to_point - from_point).normalized()
				var side: Vector2 = dir.orthogonal()
				var head_pos: Vector2 = from_point.lerp(to_point, p)
				var body_points := PackedVector2Array()
				for i in range(18):
					var t: float = float(i) / 17.0
					var wiggle: float = sin(t * TAU * 2.2 + p * 2.0) * r * 0.11
					body_points.append(from_point.lerp(head_pos, t) + side * wiggle)
				draw_polyline(body_points, Color(0.04, 0.25, 0.77, 0.9), r * 0.30, true)
				draw_polyline(body_points, Color(0.08, 0.72, 1.0, 0.94), r * 0.20, true)
				draw_polyline(body_points, Color(1.0, 0.82, 0.35, 0.93), r * 0.055, true)
				var head := PackedVector2Array([head_pos + dir * r * 0.22, head_pos + side * r * 0.16, head_pos - dir * r * 0.22, head_pos - side * r * 0.16, head_pos + dir * r * 0.22])
				draw_colored_polygon(head, Color(0.05, 0.43, 0.96, 0.96))
				for horn_side in [-1.0, 1.0]:
					draw_line(head_pos + side * horn_side * r * 0.10, head_pos - dir * r * 0.15 + side * horn_side * r * 0.27, Color(0.95, 0.88, 0.57, 0.95), r * 0.045, true)
				var impact_scale: float = 0.25 + 1.0 * p
				draw_arc(to_point, r * 0.70 * impact_scale, 0.0, TAU, 48, Color(0.08, 0.72, 1.0, 0.88 * (1.0 - p)), 9.0, true)
				draw_arc(to_point, r * 0.48 * impact_scale, 0.0, TAU, 42, Color(1.0, 0.78, 0.28, 0.9 * (1.0 - p)), 4.0, true)
			"kaido_kanabo":
				var club_start := Vector2(-r * 0.55, r * 0.55)
				var club_end := Vector2(r * 0.56, -r * 0.48)
				draw_line(club_start, club_end, Color(0.17, 0.08, 0.1, 0.95), r * 0.22, true)
				draw_line(club_start, club_end, Color(0.65, 0.37, 0.22, 0.98), r * 0.12, true)
				for i in range(4):
					var t: float = 0.52 + float(i) * 0.12
					var c: Vector2 = club_start.lerp(club_end, t)
					draw_circle(c, r * 0.075, Color(0.9, 0.74, 0.4, 0.95))
				draw_arc(Vector2.ZERO, r * (0.72 + p * 0.3), -2.0, 0.45, 28, Color(0.72, 0.24, 0.17, 0.84 * (1.0 - p)), 7.0, true)
			"kaido_counter":
				draw_arc(Vector2.ZERO, r * (0.42 + p * 0.68), -2.6, 1.05, 36, Color(0.1, 0.72, 1.0, 0.82 * (1.0 - p)), 8.0, true)
				draw_line(Vector2(-r * 0.55, r * 0.28), Vector2(r * 0.52, -r * 0.3), Color(1.0, 0.83, 0.36, 0.94 * (1.0 - p)), 5.0, true)
			"kaido_shatter":
				for i in range(10):
					var ang: float = TAU * float(i) / 10.0
					var dir: Vector2 = Vector2.RIGHT.rotated(ang)
					var c: Vector2 = dir * r * (0.22 + p * 0.68)
					var shard := PackedVector2Array([c, c + dir * r * 0.2 + dir.orthogonal() * r * 0.07, c + dir * r * 0.35])
					draw_colored_polygon(shard, Color(0.22, 0.83, 1.0, 0.75 * (1.0 - p)))
					draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[0]]), Color(0.86, 0.96, 1.0, 0.9 * (1.0 - p)), 2.0, true)
			"kaido_rebirth":
				draw_circle(Vector2.ZERO, r * (0.20 + p * 0.5), Color(0.12, 0.67, 1.0, 0.18 * (1.0 - p)))
				draw_arc(Vector2.ZERO, r * (0.35 + p * 0.72), 0.0, TAU, 48, Color(0.42, 0.9, 1.0, 0.88 * (1.0 - p)), 7.0, true)
				draw_arc(Vector2.ZERO, r * (0.18 + p * 0.46), 0.0, TAU, 40, Color(1.0, 0.76, 0.25, 0.88 * (1.0 - p)), 3.5, true)
				for i in range(12):
					var dir: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / 12.0)
					draw_line(dir * r * 0.36, dir * r * (0.68 + p * 0.42), Color(0.84, 0.95, 1.0, 0.78 * (1.0 - p)), 3.0, true)
			_:
				draw_circle(Vector2.ZERO, r * 0.53, haze)
				draw_arc(Vector2.ZERO, r * 0.9, 0.0, TAU, 44, core, 5.0, true)
				for i in range(8):
					var ang = TAU * float(i) / 8.0
					draw_line(Vector2.RIGHT.rotated(ang) * r * 0.45, Vector2.RIGHT.rotated(ang) * r * 1.1, light, 2.5, true)

# Nội tại theo ngưỡng HP (Sengoku, Whitebeard). Guard Point của Chopper nằm trong apply_damage.
func passive_checks() -> void:
	for c in units:
		if c["alive"]:
			kit(c).on_passive_check(self, c)
	BattleRules.on_passive_check(self)


func check_end() -> bool:
	var alive_a = team_alive(0)
	var alive_b = team_alive(1)
	if alive_a > 0 and alive_b > 0:
		return false
	var from_lobby: bool = _awards_rewards()
	var outcome := "draw"
	winner_team = 2
	if alive_b == 0 and alive_a > 0:
		winner_team = 0
	elif alive_a == 0 and alive_b > 0:
		winner_team = 1
	_finish_instant_skip()
	if alive_a == 0 and alive_b == 0:
		result_label.text = "HÒA!"
	elif alive_b == 0:
		outcome = "win"
		result_label.text = "CHIẾN THẮNG!" if from_lobby else "ĐỘI TRÁI THẮNG!"
	else:
		outcome = "lose"
		result_label.text = "THẤT BẠI" if from_lobby else "ĐỘI PHẢI THẮNG!"
	result_label.visible = true
	if skip_button != null:
		skip_button.hide()
	if speed_button != null:
		speed_button.hide()
	restart_button.visible = true
	stats_button.visible = true
	if from_lobby:
		show_battle_rewards(outcome)
	return true


# [META] Trả thưởng coin và hiện nút "Về sảnh". outcome: "win" | "lose" | "draw"
var battle_over: bool = false

func _is_training() -> bool:
	return String(battle_context.get("mode", "")) == "training"


func _open_formation() -> void:
	GameState.pending_battle = {}
	SceneManager.change_scene(GameData.SCENE_FORMATION)


## "Chơi lại": trận có trao thưởng phải vào lại qua GameState để trừ năng lượng / lượt như lần đầu.
var next_tower_floor: bool = false   # thắng tháp: nút "Chơi lại" thành "Tầng kế"

func _restart_battle() -> void:
	if not _awards_rewards():
		get_tree().reload_current_scene()
		return
	if not GameState.retry_battle(next_tower_floor):
		UIKit.toast(get_tree().current_scene, "Không đủ năng lượng hoặc đã hết lượt hôm nay.")


func _leave_training() -> void:
	GameState.pending_battle = {}
	SceneManager.change_scene(GameData.SCENE_LOBBY)


## Tỉ lệ HP còn lại của đội người chơi {id: 0..1}; người đã gục là 0.
func hero_hp_left() -> Dictionary:
	var result := {}
	for u in units:
		if int(u["team"]) == 0:
			result[String(u["id"])] = float(u["hp"]) / float(u["max_hp"]) if u["alive"] else 0.0
	return result


func show_battle_rewards(outcome: String) -> void:
	if battle_over:
		return
	battle_over = true
	Engine.time_scale = 1.0
	if battle_context.has("hero_hp"):
		battle_context["result_hp"] = hero_hp_left()
	var rewards: Dictionary = GameState.finish_battle(outcome, team_alive(0), rounds_played)
	if simulating:
		return
	var audio := _audio()
	if audio != null:
		audio.call("duck_music")
		audio.call("play_sfx", "win" if outcome == "win" else "lose")

	result_label.visible = false
	restart_button.visible = false

	var result_layer := CanvasLayer.new()
	result_layer.layer = 35
	add_child(result_layer)

	var overlay := ColorRect.new()
	overlay.color = Color(0.03, 0.02, 0.01, 0.62)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_layer.add_child(overlay)

	var frame := HakiUI.panel("wood_panel")
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -370
	frame.offset_right = 370
	frame.offset_top = -225
	frame.offset_bottom = 280
	overlay.add_child(frame)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	frame.add_child(col)

	var top_pad := Control.new()
	top_pad.custom_minimum_size.y = 12
	col.add_child(top_pad)

	# Sao / huy chương / truy nã
	var earned_stars := int(rewards.get("stars_earned", 0))
	if earned_stars > 0:
		var star_row := HBoxContainer.new()
		star_row.alignment = BoxContainer.ALIGNMENT_CENTER
		star_row.add_theme_constant_override("separation", 10)
		star_row.add_child(HakiUI.stars(earned_stars, 3, 28))
		var best_stars := int(rewards.get("best_stars", earned_stars))
		star_row.add_child(HakiUI.text("Kỷ lục %d/3 sao" % best_stars, 15, HakiUI.GOLD))
		col.add_child(star_row)

	var meta_parts: Array[String] = []
	if int(rewards.get("medal", 0)) > 0:
		meta_parts.append("Huy chương %s" % String(ExamData.TIERS[int(rewards["medal"]) - 1]["name"]))
	if int(rewards.get("bounty_gained", 0)) > 0:
		meta_parts.append("Truy nã +%s triệu" % String.num(float(rewards["bounty_gained"]) / 1000000.0, 1).trim_suffix(".0").replace(".", ","))
	if int(rewards.get("arena_rank_up", 0)) > 0:
		meta_parts.append("Lên hạng #%d (+%d bậc)" % [int(rewards["arena_new_rank"]), int(rewards["arena_rank_up"])])
	if not meta_parts.is_empty():
		col.add_child(HakiUI.text(" · ".join(meta_parts), 16, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_result_level_bar())
	col.add_child(_result_team_box(outcome != "lose"))

	# Phần thưởng bằng icon (HakiUI.reward_row)
	var icons := HakiUI.reward_row(rewards, 68) as HBoxContainer
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	if int(rewards.get("run_coins", 0)) > 0:
		icons.add_child(HakiUI.item_icon("res://assets/items/tui_beri.png", "purple", 68, "+%d xu" % int(rewards["run_coins"])))
	for character_id in rewards.get("shards", {}):
		var cid := String(character_id)
		var face_icon := HakiUI.face(cid, 68, false)
		var count_lbl := HakiUI.text("x%d" % int(rewards["shards"][character_id]), 14, HakiUI.GREEN, HORIZONTAL_ALIGNMENT_RIGHT)
		count_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		count_lbl.offset_top = -22
		count_lbl.offset_right = -2
		face_icon.add_child(count_lbl)
		icons.add_child(face_icon)

	if icons.get_child_count() > 0:
		var reward_box := HakiUI.inset(10.0)
		var reward_center := CenterContainer.new()
		reward_center.add_child(icons)
		reward_box.add_child(reward_center)
		col.add_child(reward_box)
	elif outcome == "lose":
		var tips := GameState.suggest_power_upgrades()
		var tip_box := HakiUI.inset(10.0)
		var tip_col := VBoxContainer.new()
		tip_col.add_theme_constant_override("separation", 6)
		tip_box.add_child(tip_col)
		tip_col.add_child(HakiUI.text("GỢI Ý TĂNG SỨC MẠNH NGAY", 14, HakiUI.GOLD))
		for tip in tips:
			var t_row := HBoxContainer.new()
			t_row.add_theme_constant_override("separation", 8)
			t_row.add_child(HakiUI.wrapped("• " + String(tip["text"]), 13, HakiUI.CREAM))
			var go_btn := HakiUI.button(String(tip["btn"]), "blue", Vector2(124, 38), 13)
			var target_scene := String(tip["scene"])
			go_btn.pressed.connect(func(): SceneManager.change_scene(target_scene))
			t_row.add_child(go_btn)
			tip_col.add_child(t_row)
		col.add_child(tip_box)
	else:
		col.add_child(HakiUI.text("Không nhận phần thưởng", 16, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	# Các nút gỗ giữ đúng điều kiện hiện có
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	col.add_child(btn_row)

	var back: Dictionary = {
		"campaign": ["Hải đồ", GameData.SCENE_ACTIVITIES],
		"tower": ["Impel Down", GameData.SCENE_TOWER],
		"exam": ["Kỳ thi", GameData.SCENE_EXAM],
		"logpose": ["Tiếp tục", GameData.SCENE_LOG_POSE],
		"event_boss": ["Săn Boss", GameData.SCENE_EVENTS],
		"arena": ["Đấu Trường", GameData.SCENE_ARENA],
	}
	var mode := String(battle_context.get("mode", ""))
	var is_next_floor := mode == "tower" and outcome == "win" and TowerData.has_floor(int(battle_context.get("stage", 1)) + 1)
	if is_next_floor:
		next_tower_floor = true

	# Săn boss: hết lượt trong ngày thì không mời chơi lại.
	var can_replay := mode != "logpose" and mode != "arena"
	if mode == "event_boss" and GameState.event_boss_attempts_left() <= 0:
		can_replay = false
	if can_replay:
		var replay_btn := HakiUI.button("TẦNG KẾ" if is_next_floor else "CHƠI LẠI", "green" if is_next_floor else "orange", Vector2(164, 48), 16)
		replay_btn.pressed.connect(_restart_battle)
		btn_row.add_child(replay_btn)

	if back.has(mode):
		var map_button := HakiUI.button(String(back[mode][0]).to_upper(), "blue", Vector2(164, 48), 16)
		map_button.pressed.connect(func(): SceneManager.change_scene(String(back[mode][1])))
		btn_row.add_child(map_button)

	var detail_button := HakiUI.button("THỐNG KÊ", "blue", Vector2(150, 48), 16)
	detail_button.pressed.connect(toggle_combat_stats)
	btn_row.add_child(detail_button)

	var lobby_button := HakiUI.button("VỀ SẢNH", "grey", Vector2(150, 48), 16)
	lobby_button.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	btn_row.add_child(lobby_button)

	# Băng tiêu đề CHIẾN THẮNG / THẤT BẠI / HÒA
	var banner_text := "CHIẾN THẮNG" if outcome == "win" else ("THẤT BẠI" if outcome == "lose" else "HÒA")
	var ribbon := HakiUI.picture(HakiUI.DIR + "ribbon.png", Vector2(450, 102))
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ribbon.offset_left = -270
	ribbon.offset_right = 270
	ribbon.offset_top = -316
	ribbon.offset_bottom = -194
	if outcome == "win":
		var rays := VictoryRays.new()
		rays.position = Vector2(576, 70)
		rays.material = CanvasItemMaterial.new()
		rays.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		overlay.add_child(rays)
		overlay.move_child(rays, 0)
	overlay.add_child(ribbon)
	var heading: Label = BATTLE_HUD.fire_text(banner_text, 40) if outcome == "win" else HakiUI.text(banner_text, 30, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading.offset_bottom = -22
	ribbon.add_child(heading)


## Thanh cấp thuyền trưởng trên bảng kết quả.
func _result_level_bar() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.add_child(HakiUI.text("Cấp %d" % GameState.player_level, 15, HakiUI.GOLD))
	var need := maxi(1, GameState.exp_to_next_player_level(GameState.player_level))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(300, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = need
	bar.value = GameState.player_exp
	bar.add_theme_stylebox_override("background", UIKit.style(Color("24100a"), 6, Color("c98b2b"), 1, 0.0))
	bar.add_theme_stylebox_override("fill", UIKit.style(Color("7ed321"), 6, Color("7ed321"), 0, 0.0))
	row.add_child(bar)
	row.add_child(HakiUI.text("%s/%s XP" % [HakiUI.number(GameState.player_exp), HakiUI.number(need)], 13, HakiUI.CREAM))
	return row


## Đội ra trận kèm phần đóng góp (sát thương + hồi máu); người cao nhất là MVP.
func _result_team_box(show_support: bool) -> Control:
	var box := HakiUI.inset(8.0)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	box.add_child(rows)
	var heroes := units.filter(func(u): return int(u["team"]) == 0)
	var total := 0
	var best := -1
	var mvp_uid := -1
	for u in heroes:
		var score := _contribution(u)
		total += score
		if score > best:
			best = score
			mvp_uid = int(u["uid"])
	var hero_row := HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 14)
	rows.add_child(hero_row)
	for u in heroes:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var is_mvp: bool = int(u["uid"]) == mvp_uid and best > 0
		cell.add_child(HakiUI.text("MVP" if is_mvp else " ", 14, Color("ffd94a"), HORIZONTAL_ALIGNMENT_CENTER))
		var face := HakiUI.face(String(u["id"]), 70, false)
		if not u["alive"]:
			face.modulate = Color(0.45, 0.45, 0.5)
		if is_mvp:
			HakiUI.select_glow(face)
		cell.add_child(face)
		var share := roundi(100.0 * float(_contribution(u)) / float(maxi(1, total)))
		cell.add_child(HakiUI.text("%d%%" % share, 14, HakiUI.GOLD if is_mvp else HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
		hero_row.add_child(cell)
	var supporters: Array = GameState.support_team.filter(func(id): return String(id) != "")
	if show_support and not supporters.is_empty():
		var support_row := HBoxContainer.new()
		support_row.alignment = BoxContainer.ALIGNMENT_CENTER
		support_row.add_theme_constant_override("separation", 6)
		support_row.add_child(HakiUI.text("Cổ vũ", 14, HakiUI.GOLD))
		for id in supporters:
			support_row.add_child(HakiUI.face(String(id), 40, false))
		rows.add_child(support_row)
	return box


func _contribution(u: Dictionary) -> int:
	return int(u["combat_stats"].get("damage_dealt", 0)) + int(u["combat_stats"].get("healing", 0))


## Tia sáng xoay chậm sau băng CHIẾN THẮNG.
class VictoryRays extends Node2D:
	func _process(delta: float) -> void:
		rotation += delta * 0.18

	func _draw() -> void:
		for i in 16:
			var a := TAU * i / 16.0
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - 0.1) * 620.0, Vector2.from_angle(a + 0.1) * 620.0]),
				PackedColorArray([Color(1.0, 0.85, 0.35, 0.5), Color(1.0, 0.7, 0.2, 0.0), Color(1.0, 0.7, 0.2, 0.0)]))


# Hiệu ứng vòng tròn mở rộng khi kỹ năng trúng
class Burst extends Node2D:
	var radius: float = 10.0:
		set(value):
			radius = value
			queue_redraw()
	var tint: Color = Color(1, 1, 1, 0.6)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, tint)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 3.0)
