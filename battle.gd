extends Node2D
# Auto-battle 6v6 - Godot 4.x
# Có đủ nội tại + Skill 1 + Skill 2 + Ultimate theo bản nháp demo_character.docx
# CÁCH HOẠT ĐỘNG CỦA MỖI LƯỢT
#  - Đầu lượt: +25 năng lượng, giảm hồi chiêu, nhận sát thương theo thời gian (độc/cháy/chảy máu).
#  - Chọn kỹ năng theo thứ tự ưu tiên: Ultimate (đủ 100 năng lượng) > Skill 2 > Skill 1 > đánh thường.
#  - Bị đánh trúng được +10 năng lượng.
#  - Hiệu ứng giảm 1 lượt khi kết thúc lượt của chủ sở hữu.

const CHARACTER_ANIMATIONS = preload("res://scripts/character_animations.gd")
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
const BURN_PCT = 0.30     # Bản v2: Burn lấy 30% chỉ số chính, tùy kỹ năng có thể ghi đè.
const FEAR_PCT = 0.40     # Sợ hãi: sát thương gây ra giảm 40%

const STACK_NAMES = {"ashura": "Ashura", "haki": "Haki", "flame": "Lửa", "water": "Thủy"}

# --- DỮ LIỆU NHÂN VẬT ---
# h: chiều cao hiển thị | faces_right: ảnh gốc nhìn sang phải | pixel: ảnh pixel art
# main: chỉ số chính dùng cho đánh thường | crit: tỉ lệ chí mạng | spd: tốc độ (tự gán)
# Kỹ năng: hits = danh sách hệ số sát thương mỗi đòn (1.0 = 100% ATK/MAG)
var roster = {
	"zoro": {
		"name": "Zoro", "hp": 22000, "atk": 3800, "mag": 800, "def": 1500, "spd": 12,
		"main": "atk", "crit": 0.25,
		"h": 150, "color": Color(0.3, 0.7, 0.3), "faces_right": true, "pixel": true,
		"skills": {
			"basic": {"name": "Chém thường", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Oni Giri", "cd": 2, "target": "enemy", "hits": [0.8, 0.8, 0.8],
				"on_hit": [{"t": "bleed", "chance": 0.3, "turns": 2}],
				"color": Color(0.5, 1.0, 0.6, 0.6)},
			"s2": {"name": "Rengoku Onigiri", "cd": 4, "target": "enemy", "hits": [2.8],
				"ignore_def": 0.25, "bonus_if": {"if": "bleed", "pct": 0.3},
				"color": Color(0.5, 1.0, 0.6, 0.6)},
			"ult": {"name": "ASHURA: Nine Sword Style", "target": "enemy", "hits": [1.0, 1.0, 1.0, 1.0, 2.5],
				"extra_turn_on_kill": true, "color": Color(0.7, 1.0, 0.4, 0.7)},
		},
	},
	"chopper": {
		"name": "Chopper", "hp": 27000, "atk": 900, "mag": 2400, "def": 2200, "spd": 15,
		"main": "mag", "crit": 0.10,
		"h": 100, "color": Color(0.9, 0.5, 0.6), "faces_right": false, "pixel": true,
		"skills": {
			"basic": {"name": "Đòn thường", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Emergency Treatment", "cd": 2, "target": "ally_low", "cond": "need_hurt",
				"heal": {"pct": 0.18, "cleanse": 1}, "color": Color(0.4, 1.0, 0.5, 0.6)},
			"s2": {"name": "Rumble Ball: Guard Point", "cd": 4, "target": "ally_all",
				"shield": {"pct": 0.12, "to": "allies"},
				"team_fx": [{"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "DEF+15%"}],
				"color": Color(0.5, 0.8, 1.0, 0.6)},
			"ult": {"name": "Monster Point: Medical Overdrive", "target": "ally_all", "cond": "need_hurt",
				"heal": {"pct": 0.25, "cleanse": 2},
				"team_fx": [{"t": "mod", "stat": "def", "pct": 0.20, "turns": 2, "label": "DEF+20%"}],
				"color": Color(0.4, 1.0, 0.5, 0.7)},
		},
	},
	"reiju": {
		"name": "Reiju", "hp": 20000, "atk": 1000, "mag": 3400, "def": 1300, "spd": 11,
		"main": "mag", "crit": 0.10,
		"h": 150, "color": Color(0.9, 0.4, 0.7), "faces_right": true, "pixel": true,
		"skills": {
			"basic": {"name": "Đòn thường", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Pink Poison", "cd": 2, "target": "enemy", "hits": [1.6],
				"on_hit": [{"t": "poison", "stacks": 2}], "color": Color(0.8, 0.3, 0.9, 0.6)},
			"s2": {"name": "Poison Absorption", "cd": 4, "target": "enemy_poisoned", "cond": "need_poison",
				"hits": [1.0], "lifesteal": 0.3, "color": Color(0.8, 0.3, 0.9, 0.6)},
			"ult": {"name": "Poison Pink: Venom Storm", "target": "enemy_all", "hits": [2.3],
				"on_hit": [{"t": "poison", "stacks": 2},
					{"t": "mod", "stat": "heal_in", "pct": -0.25, "turns": 2, "label": "Giảm hồi"}],
				"color": Color(0.8, 0.3, 0.9, 0.7)},
		},
	},
	"shanks": {
		"name": "Shanks", "hp": 24000, "atk": 4000, "mag": 1200, "def": 1700, "spd": 14,
		"main": "atk", "crit": 0.30,
		"h": 150, "color": Color(0.8, 0.2, 0.2), "faces_right": true, "pixel": true,
		"skills": {
			"basic": {"name": "Chém thường", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Divine Departure", "cd": 2, "target": "enemy", "hits": [2.2],
				"on_hit": [{"t": "stun", "chance": 0.3, "turns": 1}], "color": Color(1.0, 0.3, 0.3, 0.6)},
			"s2": {"name": "Observation Haki", "cd": 4, "target": "self", "set_next_bonus": 1.0,
				"self_fx": [{"t": "mod", "stat": "evasion", "pct": 0.3, "turns": 2, "label": "Né+30%", "counter": true}],
				"color": Color(1.0, 0.8, 0.3, 0.5)},
			"ult": {"name": "Kamusari", "target": "enemy_all", "hits": [3.5],
				"t_hp_below": {"hp": 0.3, "pct": 0.5},
				"on_hit": [{"t": "fear", "chance": 0.5, "turns": 1}], "color": Color(1.0, 0.2, 0.2, 0.7)},
		},
	},
	"sabo": {
		"name": "Sabo", "hp": 22000, "atk": 1100, "mag": 3700, "def": 1400, "spd": 13,
		"main": "mag", "crit": 0.10,
		"h": 150, "color": Color(0.9, 0.6, 0.2), "faces_right": true, "pixel": true,
		"skills": {
			"basic": {"name": "Đòn thường", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Dragon Claw", "cd": 2, "target": "enemy", "hits": [1.8],
				"on_hit": [{"t": "mod", "stat": "def", "pct": -0.15, "turns": 2, "label": "DEF-15%"}],
				"color": Color(1.0, 0.6, 0.2, 0.6)},
			"s2": {"name": "Fire Fist", "cd": 4, "target": "enemy", "hits": [2.2], "splash": 1.0, "fire": true,
				"on_hit": [{"t": "burn", "chance": 0.4, "turns": 2}], "color": Color(1.0, 0.5, 0.1, 0.7)},
			"ult": {"name": "Mera Mera: Flame Emperor", "target": "enemy_all", "hits": [3.2], "fire": true,
				"flame_bonus": 0.08, "on_hit": [{"t": "burn", "turns": 2}], "color": Color(1.0, 0.4, 0.1, 0.7)},
		},
	},
	"jinbei": {
		"name": "Jinbei", "hp": 38000, "atk": 2000, "mag": 1000, "def": 3500, "spd": 8,
		"main": "atk", "crit": 0.10,
		"h": 140, "color": Color(0.3, 0.5, 0.9), "faces_right": true, "pixel": true,
		"skills": {
			"basic": {"name": "Đòn thường", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Fish-Man Karate", "cd": 2, "target": "enemy", "hits": [1.3],
				"on_hit": [{"t": "mod", "stat": "atk", "pct": -0.15, "turns": 2, "label": "ATK-15%"}],
				"color": Color(0.3, 0.7, 1.0, 0.6)},
			"s2": {"name": "Ocean Current Shoulder Throw", "cd": 4, "target": "self",
				"team_fx": [{"t": "mod", "stat": "taken", "pct": -0.30, "turns": 1, "label": "Giảm ST 30%"}],
				"self_fx": [{"t": "counter", "mult": 0.8, "turns": 1, "label": "Phản công"}],
				"color": Color(0.3, 0.7, 1.0, 0.5)},
			"ult": {"name": "Vagabond Drill", "target": "enemy", "hits": [3.0], "splash": 1.2,
				"shield": {"pct": 0.15, "to": "allies"}, "color": Color(0.3, 0.7, 1.0, 0.7)},
		},
	},
	"ace": {
		"name": "Ace", "hp": 21000, "atk": 1000, "mag": 3900, "def": 1300, "spd": 14,
		"main": "mag", "crit": 0.10,
		"h": 150, "color": Color(1.0, 0.5, 0.1), "faces_right": false, "pixel": true,
		"skills": {
			"basic": {"name": "Đòn thường", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Hiken", "cd": 2, "target": "enemy", "hits": [1.8],
				"on_hit": [{"t": "burn", "turns": 2}], "color": Color(1.0, 0.5, 0.1, 0.6)},
			"s2": {"name": "Flame Mirror", "cd": 4, "target": "self",
				"self_fx": [{"t": "mod", "stat": "mag", "pct": 0.2, "turns": 2, "label": "MAG+20%"},
					{"t": "reflect", "pct": 0.5, "turns": 2, "label": "Phản lửa"}],
				"color": Color(1.0, 0.5, 0.1, 0.5)},
			"ult": {"name": "Dai Enkai: Entei", "target": "enemy", "hits": [4.0], "splash": 1.8,
				"bonus_if": {"if": "burn", "pct": 0.25}, "color": Color(1.0, 0.3, 0.0, 0.7)},
		},
	},
	"kaido": {
		"name": "Kaido", "hp": 48000, "atk": 3300, "mag": 1500, "def": 3800, "spd": 7,
		"main": "atk", "crit": 0.10,
		"h": 185, "color": Color(0.5, 0.3, 0.7), "faces_right": true, "pixel": true,
		"skills": {
			"basic": {"name": "Vung chùy", "target": "enemy", "hits": [1.0]},
			"s1": {"name": "Thunder Bagua", "cd": 2, "target": "enemy", "hits": [2.3],
				"on_hit": [{"t": "stun", "chance": 0.3, "turns": 1}], "color": Color(0.9, 0.9, 0.3, 0.6)},
			"s2": {"name": "Dragon Scales", "cd": 4, "target": "self",
				"shield": {"pct": 0.25, "to": "self"},
				"self_fx": [{"t": "mod", "stat": "def", "pct": 0.25, "turns": 2, "label": "DEF+25%"},
					{"t": "reflect", "pct": 0.5, "turns": 2, "label": "Phản đòn"}],
				"color": Color(0.5, 0.5, 1.0, 0.5)},
			"ult": {"name": "Blast Breath", "target": "enemy_all", "hits": [3.5],
				"self_hp_below": {"hp": 0.5, "pct": 0.3},
				"on_hit": [{"t": "burn", "turns": 2}], "color": Color(1.0, 0.4, 0.1, 0.7)},
		},
	},
}

# Chọn đội hình (đổi id ở đây để thử các đội khác nhau)
var team_a_ids = ["kaido"]
var team_b_ids = ["sabo", "jinbei", "shanks"]
var team_a_position_by_id: Dictionary = {}

var units: Array = []
var log_lines: Array = []
var log_label: Label
var banner_label: Label
var result_label: Label
var restart_button: Button
var stats_button: Button
var stats_layer: CanvasLayer = null
var speed_button: Button
var skip_button: Button
var skip_mode: bool = false
var next_uid: int = 0
var current_uid: int = -1
var action_id: int = 0
var current_round: int = 1
var round_team_damage: Dictionary = {0: 0, 1: 0}
var round_team_sustain: Dictionary = {0: 0, 1: 0}
var round_team_damage_forecast: Dictionary = {0: 0, 1: 0}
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

const ULT_CUTIN_IN_TIME := 0.18
const ULT_CUTIN_HOLD_TIME := 0.62
const ULT_CUTIN_OUT_TIME := 0.20

func _ready() -> void:
	initialize_character_roster()
	# [META] Nhận đội hình từ sảnh. Nếu chạy battle.tscn trực tiếp (F6) thì dùng đội mặc định ở trên.
	if GameState.pending_battle.has("team_a"):
		team_a_ids = GameState.pending_battle["team_a"].duplicate()
		team_b_ids = GameState.pending_battle["team_b"].duplicate()
		var saved_positions: Array = GameState.pending_battle.get("team_a_positions", [])
		for id in team_a_ids:
			var saved_slot: int = saved_positions.find(String(id))
			team_a_position_by_id[String(id)] = saved_slot if saved_slot >= 0 else team_a_position_by_id.size()

	# Giữ tốc độ đã chọn nếu vào từ trận trước; time_scale lỡ kẹt ở mức hit-stop thì về x1
	game_speed = clampi(int(round(Engine.time_scale)), 1, 3)
	Engine.time_scale = float(game_speed)

	build_background()
	build_ui()

	# So nhan vat thuc su tham chien
	var count_a: int = team_a_ids.size()
	var count_b: int = team_b_ids.size()

	if count_a < 1 or count_b < 1:
		push_error("Moi doi phai co it nhat 1 nhan vat!")
		return

	# Tạo đội hình linh hoạt đến 6v6
	for i in range(maxi(count_a, count_b)):
		if i < count_a:
			var player_slot: int = int(team_a_position_by_id.get(String(team_a_ids[i]), i))
			units.append(
				make_unit(team_a_ids[i], 0, player_slot, GameData.TEAM_SIZE_MAX if not team_a_position_by_id.is_empty() else count_a)
			)

		if i < count_b:
			units.append(
				make_unit(team_b_ids[i], 1, i, count_b)
			)

	apply_start_passives()

	for u in units:
		refresh_unit(u)

	add_log("Tran dau sap bat dau...")

	await get_tree().create_timer(1.0).timeout
	await run_battle()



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

	if ResourceLoader.exists(BACKGROUND_PATH):
		var pic = TextureRect.new()
		pic.texture = load(BACKGROUND_PATH)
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
	var title = Label.new()
	title.text = ("HUẤN LUYỆN %d vs %d" if _is_training() else "AUTO BATTLE %d vs %d") % [
		team_a_ids.size(),
		team_b_ids.size()
	]
	title.position = Vector2(440, 8)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_constant_override("outline_size", 6)
	add_child(title)

	banner_label = Label.new()
	banner_label.position = Vector2(0, 48)
	banner_label.size = Vector2(1152, 50)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_constant_override("outline_size", 8)
	banner_label.modulate.a = 0.0
	banner_label.z_index = 20
	add_child(banner_label)

	log_label = Label.new()
	log_label.position = Vector2(432, 564)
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

	restart_button = Button.new()
	restart_button.text = "Chơi lại"
	restart_button.size = Vector2(160, 50)
	restart_button.position = Vector2(496, 380)
	restart_button.z_index = 30
	restart_button.visible = false
	restart_button.pressed.connect(func(): get_tree().reload_current_scene())
	add_child(restart_button)

	stats_button = Button.new()
	stats_button.text = "THỐNG KÊ"
	stats_button.size = Vector2(132, 36)
	stats_button.position = Vector2(16, 8)
	stats_button.z_index = 30
	stats_button.visible = true
	stats_button.pressed.connect(toggle_combat_stats)
	add_child(stats_button)

	speed_button = Button.new()
	speed_button.text = "Tốc độ: x%d" % game_speed
	speed_button.size = Vector2(130, 36)
	speed_button.position = Vector2(1000, 8)
	speed_button.z_index = 30
	speed_button.pressed.connect(on_speed_pressed)
	add_child(speed_button)
	var formation_button := Button.new()
	formation_button.text = "BỐ TRẬN"
	formation_button.size = Vector2(132, 36)
	formation_button.position = Vector2(852, 8)
	formation_button.z_index = 30
	formation_button.add_theme_font_size_override("font_size", 15)
	formation_button.add_theme_stylebox_override("normal", UIKit.style(Color("315c70"), 8, Color("b5e7f1"), 1, 5.0))
	formation_button.add_theme_stylebox_override("hover", UIKit.style(Color("427c91"), 8, Color("e2f9ff"), 1, 5.0))
	formation_button.add_theme_stylebox_override("pressed", UIKit.style(Color("244657"), 8, Color("b5e7f1"), 1, 5.0))
	formation_button.pressed.connect(_open_formation)
	add_child(formation_button)
	if _is_training():
		var leave_button := Button.new()
		leave_button.text = "KẾT THÚC HUẤN LUYỆN"
		leave_button.size = Vector2(184, 36)
		leave_button.position = Vector2(654, 8)
		leave_button.z_index = 30
		leave_button.pressed.connect(_leave_training)
		add_child(leave_button)
	else:
		skip_button = Button.new()
		skip_button.text = "BỎ QUA ẢI"
		skip_button.size = Vector2(126, 36)
		skip_button.position = Vector2(708, 8)
		skip_button.z_index = 30
		skip_button.add_theme_font_size_override("font_size", 14)
		skip_button.add_theme_stylebox_override("normal", UIKit.style(Color("247746"), 8, Color("9df0ae"), 1, 4.0))
		skip_button.add_theme_stylebox_override("hover", UIKit.style(Color("329856"), 8, Color("d5ffdc"), 1, 4.0))
		skip_button.pressed.connect(_skip_battle)
		add_child(skip_button)


var game_speed: int = 1   # toc do nguoi choi chon (1..3), khong bi hit-stop lam sai lech

func on_speed_pressed() -> void:
	if skip_mode:
		return
	game_speed = game_speed % 3 + 1
	# Dang hit-stop thi de hit-stop tu khoi phuc ve game_speed khi xong
	if not hit_stop_active:
		Engine.time_scale = float(game_speed)
	speed_button.text = "Tốc độ: x%d" % game_speed


func _skip_battle() -> void:
	if skip_mode or battle_over:
		return
	skip_mode = true
	skip_button.disabled = true
	skip_button.text = "ĐANG BỎ QUA…"
	skip_button.add_theme_stylebox_override("disabled", UIKit.style(Color("285b3c"), 8, Color("82c991"), 1, 4.0))
	speed_button.disabled = true
	Engine.time_scale = 20.0
	add_log("Đang mô phỏng nhanh trận đấu…")


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func add_log(text: String) -> void:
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
	stats_layer = CanvasLayer.new()
	stats_layer.layer = 100
	add_child(stats_layer)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stats_layer.add_child(overlay)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.025, 0.035, 0.06, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(156.0, 58.0)
	panel.size = Vector2(840.0, 532.0)
	panel.add_theme_stylebox_override("panel", UIKit.style(Color("15263a"), 14, Color("75c9e8"), 2, 8.0))
	overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)

	var heading := Label.new()
	heading.text = "THỐNG KÊ TRẬN ĐẤU"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color("f5d77e"))
	content.add_child(heading)
	var note := Label.new()
	note.text = "Sát thương tính theo HP thực mất (không gồm sát thương bị khiên hấp thụ). Hồi phục tính lượng HP thực nhận."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color("c5d3df"))
	content.add_child(note)

	var header := HBoxContainer.new()
	content.add_child(header)
	header.add_child(_combat_stat_cell("NHÂN VẬT", 245.0, Color("a9dced"), HORIZONTAL_ALIGNMENT_LEFT, true))
	header.add_child(_combat_stat_cell("GÂY RA", 150.0, Color("ffb1a7"), HORIZONTAL_ALIGNMENT_RIGHT, true))
	header.add_child(_combat_stat_cell("HỒI PHỤC", 150.0, Color("a9f0bd"), HORIZONTAL_ALIGNMENT_RIGHT, true))
	header.add_child(_combat_stat_cell("SÁT THƯƠNG NHẬN", 170.0, Color("e0c7ff"), HORIZONTAL_ALIGNMENT_RIGHT, true))

	var separator := HSeparator.new()
	content.add_child(separator)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	scroll.add_child(rows)

	for team_id in [0, 1]:
		var team_title := Label.new()
		team_title.text = "ĐỘI %s" % ("A · TRÁI" if team_id == 0 else "B · PHẢI")
		team_title.add_theme_font_size_override("font_size", 16)
		team_title.add_theme_color_override("font_color", Color("76d9f5") if team_id == 0 else Color("ff9b91"))
		rows.add_child(team_title)
		for unit in units:
			if int(unit["team"]) != team_id:
				continue
			var stats: Dictionary = unit.get("combat_stats", {})
			var row := HBoxContainer.new()
			rows.add_child(row)
			var state_suffix := " · Gục" if not bool(unit["alive"]) else ""
			row.add_child(_combat_stat_cell(String(unit["name"]) + state_suffix, 245.0, Color("f1f4f7"), HORIZONTAL_ALIGNMENT_LEFT))
			row.add_child(_combat_stat_cell(_format_combat_number(int(stats.get("damage_dealt", 0))), 150.0, Color("ffd0c8"), HORIZONTAL_ALIGNMENT_RIGHT))
			var heal_text := _format_combat_number(int(stats.get("healing", 0))) if unit_has_healing_skill(unit) else "—"
			row.add_child(_combat_stat_cell(heal_text, 150.0, Color("c8f5d4"), HORIZONTAL_ALIGNMENT_RIGHT))
			row.add_child(_combat_stat_cell(_format_combat_number(int(stats.get("damage_taken", 0))), 170.0, Color("ddcaff"), HORIZONTAL_ALIGNMENT_RIGHT))

	var close_button := Button.new()
	close_button.text = "ĐÓNG"
	close_button.custom_minimum_size = Vector2(150.0, 38.0)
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
	banner_label.text = "%s - %s" % [u["name"], sk["name"]]
	banner_label.add_theme_font_size_override("font_size", 36 if is_ult else 26)
	banner_label.add_theme_color_override("font_color", Color(1, 0.85, 0.2) if is_ult else Color.WHITE)
	banner_label.modulate.a = 1.0
	var tw = create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(banner_label, "modulate:a", 0.0, 0.4)


func float_text(pos: Vector2, text: String, color: Color, size: int = 24) -> void:
	var lbl = Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.modulate = color
	lbl.z_index = 10
	add_child(lbl)
	var tw = create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 45, 0.8)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(lbl.queue_free)

func show_slash(a: Dictionary, dir: int, crit: bool) -> void:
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
	spawn_burst(u["node"].position + Vector2(0, -float(u["h"]) * 0.5), color, radius)


func flash(u: Dictionary, color: Color = Color(1, 0.4, 0.4)) -> void:
	u["body"].modulate = color
	var tw = create_tween()
	tw.tween_property(u["body"], "modulate", Color.WHITE, 0.25)


func shake(u: Dictionary) -> void:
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
	for id in GameData.CHARACTERS:
		if not roster.has(id):
			roster[id] = build_extra_character(id)
		var base: Dictionary = GameData.BASE_STATS[id]
		var secondary: Dictionary = GameData.SECONDARY_STATS[id]
		var entry: Dictionary = roster[id]
		for stat in ["hp", "atk", "mag", "def"]:
			entry[stat] = int(base[stat])
		entry["spd"] = int(secondary["spd"])
		entry["crit"] = float(secondary["crit"])
		entry["crit_dmg"] = float(secondary["crit_dmg"])
		entry["accuracy"] = float(secondary["accuracy"])
		entry["evasion"] = float(secondary["evasion"])
		entry["effect_res"] = float(secondary["effect_res"])
		entry["main"] = "atk" if int(base["atk"]) > int(base["mag"]) else "mag"
		entry["h"] = GameData.character_display_height(id)
		if GameData.SKILL_NAMES.has(id):
			var skill_keys := ["basic", "s1", "s2", "ult"]
			for i in range(skill_keys.size()):
				entry["skills"][skill_keys[i]]["name"] = GameData.SKILL_NAMES[id][i]
		apply_v2_skill_tuning(id, entry["skills"])
		apply_redesign_skill_tuning(id, entry["skills"])
		apply_pdf_v31_tuning(id, entry["skills"])
		apply_pdf_v31_effect_limits(id, entry["skills"])
	roster["training_dummy"] = {
		"name": "Hình nộm", "hp": 250000, "atk": 0, "mag": 0, "def": 0,
		"spd": 1, "main": "atk", "crit": 0.0, "crit_dmg": 1.0,
		"accuracy": 1.0, "evasion": 0.0, "effect_res": 0.0, "h": 150.0,
		"color": Color("b77a3b"), "faces_right": true, "pixel": true, "skills": {},
	}


func apply_v2_skill_tuning(id: String, skills: Dictionary) -> void:
	# Core multipliers/cooldowns from v2 replace the older prototype values.
	match id:
		"zoro":
			skills["basic"]["hits"] = [0.9]
			skills["s1"]["hits"] = [0.75, 0.75, 0.75]
			skills["s1"]["on_hit"] = [{"t": "bleed", "turns": 2, "chance": 0.3, "dmg_pct": 0.05}]
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 4, "target": "enemy_row", "hits": [1.7], "ignore_def": 0.2, "bonus_if": {"if": "bleed", "pct": 0.2}, "pre_fx": [{"t": "mod", "stat": "crit", "pct": 0.2, "turns": 1, "label": "Crit Rate+20%"}, {"t": "mod", "stat": "crit_dmg", "pct": 2.0, "turns": 1, "label": "Crit Damage+200%"}], "color": Color(0.5, 1.0, 0.6, 0.6)}
			skills["ult"]["target"] = "enemy_low"
			skills["ult"]["hits"] = [1.1, 1.1, 1.1, 1.1, 1.1, 1.1]
			skills["ult"]["force_crit_last"] = true
			skills["ult"]["last_crit_dmg_bonus"] = 2.5
			skills["ult"]["extra_turn_on_kill"] = true
		"chopper":
			skills["basic"]["hits"] = [0.7]
			skills["basic"]["heal_lowest_ally"] = 0.4
			skills["basic"]["heal_lowest_ally_scale"] = "mag"
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_low_two", "heal": {"pct": 1.2, "scale": "mag"}, "energy_to_highest_atk": 30, "cond": "need_hurt"}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_all", "shield": {"pct": 0.7, "scale": "mag", "to": "allies"}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.1, "turns": 1, "label": "DEF+10%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 2.3, "scale": "mag", "cleanse": 1}, "team_fx": [{"t": "heal_over_time", "pct": 0.35, "scale": "mag", "turns": 2, "label": "Hồi phục liên tục"}]}
		"reiju":
			skills["basic"]["hits"] = [0.8]
			skills["basic"]["on_hit"] = [{"t": "poison", "turns": 2, "chance": 0.5, "stacks": 1}]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_front", "hits": [1.2], "on_hit": [{"t": "poison", "turns": 2, "chance": 0.7, "stacks": 1}, {"t": "mod", "stat": "def", "pct": -0.12, "turns": 2, "label": "DEF-12%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_poisoned", "hits": [2.1], "bonus_if": {"if": "poison", "pct": 0.2}, "cond": "need_poison", "detonate_poison": true}
			skills["s2"]["cd"] = 3
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.1], "on_hit": [{"t": "poison", "turns": 2, "stacks": 1}, {"t": "mod", "stat": "heal_in", "pct": -0.2, "turns": 2, "label": "Giảm hồi phục"}]}
		"marco":
			skills["basic"]["hits"] = [0.7]
			skills["basic"]["heal_lowest_ally"] = 0.7
			skills["basic"]["heal_lowest_ally_scale"] = "mag"
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_all", "heal": {"pct": 1.2, "scale": "mag"}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "DEF+15%"}, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 2, "label": "Kháng hiệu ứng+10%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_high_atk_and_low_hp", "heal": {"pct": 0.8, "scale": "mag"}, "shield": {"pct": 0.15, "to": "targets"}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 3.8, "scale": "mag", "cleanse": 99}, "revive_ally": {"pct": 0.35, "once": true}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.1, "turns": 2, "label": "DEF+10%"}]}
		"shanks":
			skills["basic"]["hits"] = [0.9]
			skills["basic"]["self_fx"] = [{"t": "mod", "stat": "crit", "pct": 0.15, "turns": 1, "label": "Crit Rate+15%"}]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy", "hits": [2.1], "dispel": 1, "on_hit": [{"t": "silence", "turns": 1, "chance": 0.4}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 4, "target": "enemy_column", "hits": [1.8], "ignore_def": 0.2, "pre_fx": [{"t": "mod", "stat": "crit_dmg", "pct": 1.6, "turns": 1, "label": "Haki Flash"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy", "hits": [5.1], "ignore_def": 0.3, "splash": 1.4, "splash_if_kill": true, "energy_if_splash_kill": 30}
		"sabo":
			skills["basic"]["hits"] = [0.8]
			skills["basic"]["on_hit"] = [{"t": "burn", "turns": 2, "chance": 0.5}]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_row", "hits": [1.1], "on_hit": [{"t": "burn", "turns": 2, "chance": 0.7}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_all", "hits": [1.2], "bonus_if": {"if": "burn", "pct": 0.2}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.4], "on_hit": [{"t": "burn", "turns": 2}, {"t": "mod", "stat": "def", "pct": -0.15, "turns": 2, "label": "DEF-15%"}]}
		"jinbei":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.7], "shield": {"pct": 0.07, "to": "self"}}
			skills["s1"]["hits"] = [1.3]
			skills["s1"]["cd"] = 2
			skills["s1"]["on_hit"] = [{"t": "taunt", "turns": 1, "chance": 0.75}]
			skills["s1"]["self_fx"] = [{"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "DEF+15%"}]
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_all", "shield": {"pct": 0.11, "to": "allies"}, "cleanse_self": true}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [1.55], "bonus_stat": {"stat": "max_hp", "pct": 0.1}, "on_hit": [{"t": "stun", "chance": 0.5, "turns": 1}], "max_stun_targets": 2, "self_heal": 0.15}
		"ace":
			skills["basic"]["hits"] = [0.8]
			skills["basic"]["on_hit"] = [{"t": "burn", "chance": 0.6, "turns": 2}]
			skills["s1"]["hits"] = [1.8]
			skills["s1"]["target"] = "enemy"
			skills["s1"]["on_hit"] = [{"t": "burn", "chance": 0.75, "turns": 2}]
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_front", "hits": [1.3], "ignore_def_if": {"if": "burn", "pct": 0.15}, "crit_dmg_bonus_if": {"if": "burn", "pct": 0.2}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy", "hits": [3.2], "splash": 1.3, "detonate_burn": true}
		"kaido":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.9], "bonus_stat": {"stat": "max_hp", "pct": 0.04}, "on_hit": [{"t": "mod", "stat": "atk", "pct": -0.1, "turns": 1, "label": "ATK-10%"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_all", "hits": [1.1], "on_hit": [{"t": "burn", "chance": 0.6, "turns": 2}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "self", "shield": {"pct": 0.1, "to": "self"}, "shield_counter": true}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.0], "bonus_stat": {"stat": "max_hp", "pct": 0.1}, "shield": {"pct": 0.15, "to": "self"}}
		"doflamingo":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.75], "on_hit": [{"t": "bleed", "turns": 2, "chance": 0.5, "dmg_pct": 0.04, "cap_pct": 0.6, "scale": "mag"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy", "hits": [1.5], "on_hit": [{"t": "confusion", "turns": 1, "chance": 0.4}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_row", "hits": [1.2], "on_hit": [{"t": "bleed", "turns": 2, "chance": 0.6, "dmg_pct": 0.04, "cap_pct": 0.6, "scale": "mag"}], "bonus_if": {"if": "bleed", "pct": 0.2}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [0.7, 0.7, 0.7], "ignore_def": 0.2, "on_hit": [{"t": "bleed", "turns": 2, "dmg_pct": 0.04, "cap_pct": 0.6, "scale": "mag"}]}
		"garp":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.95], "on_hit": [{"t": "mod", "stat": "def", "pct": -0.12, "turns": 2, "label": "DEF-12%"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_row", "hits": [1.55], "dispel": 1}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [2.85], "on_hit": [{"t": "stun", "turns": 1, "chance": 0.65}, {"t": "mod", "stat": "taken", "pct": 0.15, "turns": 2, "label": "Nhận thêm sát thương"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy", "hits": [4.2], "ignore_def": 0.3, "force_crit": true, "splash": 1.5}
		"jozu":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.7], "bonus_stat": {"stat": "def", "pct": 0.15}, "self_fx": [{"t": "mod", "stat": "def", "pct": 0.12, "turns": 1, "label": "DEF+12%"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy", "hits": [1.25], "bonus_stat": {"stat": "def", "pct": 0.2}, "on_hit": [{"t": "taunt", "turns": 1, "chance": 0.75}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_self_low", "shield": {"pct": 0.16, "to": "targets"}, "target_fx": [{"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "DEF+15%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [1.65], "bonus_stat": {"stat": "def", "pct": 0.25}, "on_hit": [{"t": "mod", "stat": "crit", "pct": -0.15, "turns": 2, "label": "Crit Rate-15%"}, {"t": "mod", "stat": "atk", "pct": -0.15, "turns": 2, "label": "ATK-15%"}]}
		"rayleigh":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.9], "self_fx": [{"t": "mod", "stat": "crit_dmg", "pct": 0.1, "turns": 1, "label": "Crit Damage+10%"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy", "hits": [2.05], "ignore_def": 0.25, "on_hit": [{"t": "mod", "stat": "def", "pct": -0.12, "turns": 2, "label": "DEF-12%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_row", "hits": [1.25], "special_target_high_atk": {"t": "stun", "turns": 1, "chance": 0.5}, "on_hit": [{"t": "mod", "stat": "accuracy", "pct": -0.2, "turns": 1, "label": "Chính xác-20%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy", "hits": [4.9], "ignore_def": 0.3, "force_crit_below": 0.4, "energy_on_kill": 30}
		"kizaru":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.85], "on_hit": [{"t": "mod", "stat": "accuracy", "pct": -0.12, "turns": 1, "label": "Chính xác-12%"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_high_atk_back", "hits": [1.8], "on_hit": [{"t": "mod", "stat": "accuracy", "pct": -0.2, "turns": 1, "label": "Chính xác-20%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [1.05, 1.05], "second_hit_crit_if_hp_below": {"hp": 0.5, "crit": 0.35}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.3], "ignore_def": 0.2, "bonus_lowest": 1.2}
		"whitebeard":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.9], "splash": 0.3, "splash_adjacent": true}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_all", "hits": [1.45], "ignore_def": 0.2, "on_hit": [{"t": "stun", "turns": 1, "chance": 0.25}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [2.0], "break_shield": true, "on_hit": [{"t": "mod", "stat": "def", "pct": -0.2, "turns": 2, "label": "DEF-20%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.8], "missing_hp_bonus": 0.03, "energy_drain": 20}
		"shirahoshi":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "ally_low_two", "heal": {"pct": 0.45, "scale": "mag"}, "cleanse_lowest": 1}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_all", "heal": {"pct": 0.9, "scale": "mag"}, "team_fx": [{"t": "heal_over_time", "pct": 0.3, "scale": "mag", "turns": 2, "label": "Hồi phục liên tục"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_all", "enemy_fx": [{"t": "mod", "stat": "atk", "pct": -0.1, "turns": 1, "label": "ATK-10%"}], "team_shield": {"pct": 0.75, "scale": "mag"}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 2.15, "scale": "mag", "cleanse": 1}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "DEF+15%"}, {"t": "mod", "stat": "effect_res", "pct": 0.15, "turns": 2, "label": "Kháng hiệu ứng+15%"}]}
		"magellan":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.75], "on_hit": [{"t": "poison", "turns": 2, "chance": 0.5, "stacks": 1, "cap_pct": 0.6}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_front", "hits": [1.15], "on_hit": [{"t": "poison", "turns": 2, "chance": 0.7, "stacks": 1, "cap_pct": 0.6}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_poisoned_or_low", "hits": [1.9], "on_hit_if": {"if": "poison", "effects": [{"t": "stun", "turns": 1, "chance": 0.55}, {"t": "mod", "stat": "heal_in", "pct": -0.15, "turns": 2, "label": "Hồi phục nhận vào-15%"}]}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.15], "on_hit": [{"t": "poison", "turns": 2, "stacks": 1, "cap_pct": 0.6}, {"t": "mod", "stat": "heal_in", "pct": -0.4, "turns": 2, "label": "Hồi phục nhận vào-40%"}]}
		"kuma":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.75], "on_hit": [{"t": "mod", "stat": "spd", "pct": -0.12, "turns": 1, "label": "SPD-12%"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_front", "hits": [1.1], "on_hit": [{"t": "mod", "stat": "spd", "pct": -0.1, "turns": 2, "label": "SPD-10%", "chance": 0.4}], "shield": {"pct": 0.09, "to": "self"}}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_low", "heal": {"pct": 0.1, "scale": "max_hp"}, "heal_percent_of_caster_hp": true, "cleanse": 2, "pain_store_from_heal": 0.3}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [1.65], "release_pain_bubble": true, "on_hit": [{"t": "stun", "turns": 1, "chance": 0.3}]}
		"teach":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.8], "on_hit": [{"t": "mod", "stat": "heal_in", "pct": -1.0, "turns": 1, "label": "Khóa hồi phục", "chance": 0.2}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy", "hits": [1.65], "dispel": 1, "on_hit": [{"t": "silence", "turns": 1, "chance": 0.45}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_all", "hits": [1.3], "bonus_if_shielded": 0.2, "weaken_shield_pct": 0.2, "on_hit": [{"t": "mod", "stat": "shield_value", "pct": -0.2, "turns": 2, "label": "Khiên-20%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.5], "dispel": 1, "on_hit": [{"t": "absorb_hits", "count": 2, "reflect": 0.3, "ignore_ult": true, "turns": 2, "label": "Hắc Ám Hấp Thụ"}]}
		"aokiji":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.7], "on_hit": [{"t": "chill", "turns": 2}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_front", "hits": [1.1], "on_hit": [{"t": "chill", "turns": 2}], "on_hit_if": {"if": "chill", "effects": [{"t": "chill", "turns": 2, "chance": 0.7}]}}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [1.8], "on_hit": [{"t": "freeze", "turns": 1, "chance": 0.2}, {"t": "chill", "turns": 2}, {"t": "mod", "stat": "def", "pct": -0.2, "turns": 2, "label": "DEF-20%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_back", "hits": [2.3], "on_hit": [{"t": "chill", "turns": 2}], "freeze_if_chill": {"stacks": 2, "chance": 0.8}}
		"enel":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.75], "on_hit": [{"t": "shock", "turns": 2, "chance": 0.5}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_low", "hits": [1.8], "ignore_def": 0.15, "on_hit": [{"t": "shock", "turns": 2, "chance": 0.75}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_all", "hits": [1.3], "on_hit_if": {"if": "shock", "effects": [{"t": "paralyze", "turns": 1, "chance": 0.25}]}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.05], "on_hit": [{"t": "shock", "turns": 2}], "self_fx": [{"t": "mod", "stat": "crit", "pct": 0.15, "turns": 2, "label": "Crit Rate+15%"}]}
		"akainu":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.9], "on_hit": [{"t": "magma_scorch", "turns": 2, "chance": 0.6}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_front", "hits": [1.45], "weaken_shield_pct": 0.2, "on_hit": [{"t": "magma_scorch", "turns": 2}, {"t": "mod", "stat": "shield_value", "pct": -0.2, "turns": 2, "label": "Lá chắn-20%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [2.65], "ignore_def": 0.25, "bonus_crit_if_fx": {"effects": ["magma_scorch", "burn"], "crit": 0.25, "crit_dmg": 0.25}, "on_hit": [{"t": "magma_scorch", "turns": 2}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [3.0], "on_hit": [{"t": "magma_scorch", "turns": 2}], "break_shield": true}
		"law":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.75], "heal_lowest_ally": 0.35, "heal_lowest_ally_scale": "mag"}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_low_two", "heal": {"pct": 0.3, "scale": "mag", "cleanse": 1}, "target_fx": [{"t": "mod", "stat": "spd", "pct": 0.1, "turns": 1, "label": "SPD+10%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [1.4], "ignore_def": 0.2, "on_hit": [{"t": "mod", "stat": "heal_in", "pct": -0.2, "turns": 2, "label": "Hồi phục nhận vào-20%"}], "heal_lowest_ally": 0.6, "heal_lowest_ally_scale": "mag"}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_low", "hits": [1.8], "team_heal": {"pct": 1.75, "scale": "mag"}, "team_shield": {"pct": 0.6, "scale": "mag"}}
		"sengoku":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.75], "bonus_stat": {"stat": "max_hp", "pct": 0.04}, "on_hit": [{"t": "mod", "stat": "atk", "pct": -0.1, "turns": 1, "label": "ATK-10%"}]}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_front", "shield": {"pct": 0.12, "scale": "max_hp", "to": "targets"}, "self_fx": [{"t": "mod", "stat": "def", "pct": 0.15, "turns": 1, "label": "DEF+15%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_front", "hits": [1.4], "bonus_stat": {"stat": "max_hp", "pct": 0.06}, "dispel": 1, "on_hit": [{"t": "silence", "turns": 1, "chance": 0.5}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.1], "bonus_stat": {"stat": "max_hp", "pct": 0.1}, "on_hit": [{"t": "stun", "turns": 1, "chance": 0.4}], "self_heal": 0.15}


func apply_redesign_skill_tuning(id: String, skills: Dictionary) -> void:
	# Requested role and skill redesign. Values are percentages of the character's
	# documented scaling stat (MAG/ATK), not raw HP percentages unless stated.
	match id:
		"reiju":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.7], "on_hit": [{"t": "poison", "turns": 2, "chance": 0.4, "stacks": 1}], "heal_lowest_ally": 0.4, "heal_lowest_ally_scale": "mag"}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_low_two", "heal": {"pct": 1.1, "scale": "mag", "cleanse": 1}, "target_fx": [{"t": "poison_immune", "turns": 2}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_high_atk_and_low_hp", "shield": {"pct": 0.8, "scale": "mag", "to": "targets"}, "target_fx": [{"t": "poison_mirror", "turns": 2}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 1.9, "scale": "mag", "cleanse": 1}, "team_fx": [{"t": "heal_over_time", "pct": 0.3, "scale": "mag", "turns": 2}], "enemy_fx": [{"t": "poison", "turns": 2, "stacks": 1, "dmg_pct": 0.04, "cap_pct": 0.75, "scale": "mag"}, {"t": "mod", "stat": "heal_in", "pct": -0.15, "turns": 2, "label": "Hồi phục nhận vào-15%"}]}
		"marco":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.6], "heal_lowest_ally": 0.9, "heal_lowest_ally_scale": "mag"}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_all", "heal": {"pct": 1.3, "scale": "mag", "cleanse_lowest": 1}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.15, "turns": 2}, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 2}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_high_atk_and_low_hp", "heal": {"pct": 1.0, "scale": "mag"}, "shield": {"pct": 0.18, "scale": "max_hp", "to": "targets"}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 3.4, "scale": "mag", "cleanse": 99}, "revive_ally": {"pct": 0.4, "once": true}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.1, "turns": 2}]}
		"chopper":
			skills["basic"]["heal_lowest_ally"] = 0.5
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_low_two", "heal": {"pct": 1.3, "scale": "mag", "cleanse": 1}, "energy_to_highest_atk": 30, "cond": "need_hurt"}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_all", "shield": {"pct": 0.8, "scale": "mag", "to": "allies"}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.1, "turns": 2}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 2.6, "scale": "mag", "cleanse": 1}, "team_fx": [{"t": "heal_over_time", "pct": 0.35, "scale": "mag", "turns": 2}], "self_fx": [{"t": "mod", "stat": "mag", "pct": 0.25, "turns": 2}, {"t": "mod", "stat": "heal_out", "pct": 0.2, "turns": 2}]}
		"shirahoshi":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "ally_low_two", "heal": {"pct": 0.55, "scale": "mag"}, "cleanse_lowest": 1}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_all", "heal": {"pct": 1.0, "scale": "mag"}, "team_fx": [{"t": "heal_over_time", "pct": 0.35, "scale": "mag", "turns": 2}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_all", "team_shield": {"pct": 0.85, "scale": "mag"}, "enemy_fx": [{"t": "mod", "stat": "atk", "pct": -0.12, "turns": 1}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 3.6, "scale": "mag", "cleanse": 99}, "energy_to_all": 30, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.2, "turns": 2}, {"t": "mod", "stat": "effect_res", "pct": 0.2, "turns": 2}]}
		"mansherry":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.5], "heal_lowest_ally": 0.8, "heal_lowest_ally_scale": "mag"}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_all", "heal": {"pct": 0.95, "scale": "mag"}, "team_fx": [{"t": "heal_over_time", "pct": 0.3, "scale": "mag", "turns": 2}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_low", "heal": {"pct": 2.2, "scale": "mag", "cleanse": 99}, "shield": {"pct": 0.4, "scale": "mag", "to": "targets"}}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 3.4, "scale": "mag", "cleanse": 1}, "team_fx": [{"t": "heal_over_time", "pct": 0.35, "scale": "mag", "turns": 3}], "self_fx": [{"t": "exhaustion", "turns": 1}]}
		"mihawk":
			skills["basic"]["hits"] = [1.0]
			skills["basic"]["on_hit"] = [{"t": "mod", "stat": "def", "pct": -0.1, "turns": 2, "chance": 0.2, "label": "DEF-10%"}]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy", "hits": [1.4], "splash": 0.7}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [1.9], "ignore_def": 0.25, "crit_chance_bonus": 0.2}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_high_hp", "hits": [3.8], "ignore_def": 0.3, "force_crit": true, "energy_on_kill": 50}
		"oden":
			skills["basic"]["hits"] = [0.95]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy", "hits": [1.5], "self_damage_pct": 0.03, "on_hit": [{"t": "bleed", "turns": 2, "chance": 0.3, "dmg_pct": 0.05}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_row", "hits": [1.4], "on_hit": [{"t": "mod", "stat": "def", "pct": -0.1, "turns": 2, "label": "DEF-10%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_high_hp", "hits": [2.8], "ignore_def": 0.2, "splash": 1.2, "on_hit": [{"t": "mod", "stat": "def", "pct": -0.2, "turns": 2, "label": "DEF-20%"}]}
		"dragon":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.8], "energy_to_highest_atk": 10}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_all", "team_fx": [{"t": "mod", "stat": "spd", "pct": 0.2, "turns": 2}], "energy_to_all": 15}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_row", "hits": [1.3], "on_hit": [{"t": "mod", "stat": "spd", "pct": -0.15, "turns": 2, "label": "SPD-15%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [1.8], "on_hit": [{"t": "mod", "stat": "spd", "pct": -0.2, "turns": 2, "label": "SPD-20%"}], "team_fx": [{"t": "mod", "stat": "atk", "pct": 0.25, "turns": 2}, {"t": "mod", "stat": "spd", "pct": 0.2, "turns": 2}], "energy_to_all": 30}
		"big_mom":
			skills["basic"]["hits"] = [0.9]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_low", "hits": [1.4], "lifesteal": 0.5, "on_hit": [{"t": "mod", "stat": "atk", "pct": -0.15, "turns": 2, "chance": 0.4, "label": "ATK-15%"}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_row", "hits": [1.5], "on_hit": [{"t": "mod", "stat": "spd", "pct": -0.15, "turns": 2, "chance": 0.4, "label": "SPD-15%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.0], "on_hit": [{"t": "burn", "turns": 2, "dmg_pct": 0.04, "cap_pct": 0.6, "scale": "mag"}], "shield": {"pct": 0.25, "scale": "max_hp", "to": "self"}}
		"buggy":
			skills["basic"]["hits"] = [0.9]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_low_two", "hits": [1.2]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [1.8], "splash": 0.8}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.6], "on_hit": [{"t": "mod", "stat": "atk", "pct": -0.15, "turns": 2, "label": "ATK-15%"}]}
		"boa_hancock":
			skills["basic"]["hits"] = [0.85]
			skills["basic"]["on_hit"] = [{"t": "petrify", "turns": 1, "chance": 0.15}]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_front", "hits": [1.1], "on_hit": [{"t": "petrify", "turns": 1, "chance": 0.35}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_high_atk", "hits": [2.0], "bonus_if": {"if": "stun", "pct": 0.25}, "on_hit": [{"t": "mod", "stat": "def", "pct": -0.15, "turns": 2}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [1.7], "on_hit": [{"t": "petrify", "turns": 1, "chance": 0.5}]}
		"ivankov":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.75], "heal_lowest_ally": 0.45, "heal_lowest_ally_scale": "mag"}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_low_two", "heal": {"pct": 1.1, "scale": "mag"}, "team_fx": [{"t": "mod", "stat": "atk", "pct": 0.15, "turns": 2}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_all", "heal": {"pct": 0.9, "scale": "mag"}, "cleanse_lowest": 2}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 2.5, "scale": "mag"}, "team_fx": [{"t": "mod", "stat": "atk", "pct": 0.2, "turns": 2}, {"t": "mod", "stat": "crit_dmg", "pct": 0.2, "turns": 2}]}
		"vivi":
			skills["basic"] = {"name": GameData.SKILL_NAMES[id][0], "target": "enemy", "hits": [0.7], "heal_lowest_ally": 0.45, "heal_lowest_ally_scale": "mag"}
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_low_two", "heal": {"pct": 1.0, "scale": "mag"}, "target_fx": [{"t": "mod", "stat": "spd", "pct": 0.15, "turns": 2}]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "ally_all", "team_fx": [{"t": "heal_over_time", "pct": 0.3, "scale": "mag", "turns": 2}], "energy_to_all": 15}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "ally_all", "heal": {"pct": 2.1, "scale": "mag", "cleanse": 1}, "team_fx": [{"t": "mod", "stat": "spd", "pct": 0.2, "turns": 2}, {"t": "mod", "stat": "effect_res", "pct": 0.15, "turns": 2}], "enemy_fx": [{"t": "mod", "stat": "atk", "pct": -0.1, "turns": 1}]}


func apply_pdf_v31_tuning(id: String, skills: Dictionary) -> void:
	# Final combat values from the approved v3.1 character-mechanics brief.
	match id:
		"shanks":
			skills["basic"]["hits"] = [0.8]
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy", "hits": [3.2], "ignore_def": 0.25, "splash": 1.1, "splash_if_kill": true}
		"garp":
			skills["s2"]["hits"] = [2.25]
			skills["s2"]["on_hit"] = [{"t": "stun", "turns": 1, "chance": 0.4}, {"t": "mod", "stat": "taken", "pct": 0.12, "turns": 2, "label": "Nhận thêm sát thương"}]
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy", "hits": [3.8], "ignore_def": 0.25, "splash": 1.3}
		"whitebeard":
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_all", "hits": [1.15]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [2.6], "missing_hp_bonus": 0.018, "energy_on_cast": 20}
		"kaido":
			skills["s2"]["max_hp_increase_pct_once"] = 0.15
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [0.6], "bonus_target_max_hp_pct": 0.04, "max_hp_bonus_cap_atk": 0.5, "on_hit": [{"t": "burn", "turns": 2}]}
		"shirahoshi":
			skills["ult"]["heal"]["pct"] = 3.4
			skills["ult"]["hard_cc_cleanse"] = 99
			skills["ult"]["energy_to_all"] = 20
		"dragon":
			skills["basic"]["hits"] = [0.8]
			skills["basic"]["energy_to_highest_atk"] = 10
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "ally_all", "team_fx": [{"t": "mod", "stat": "spd", "pct": 0.18, "turns": 2}], "energy_to_top_two": 10}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy_row", "hits": [1.2], "on_hit": [{"t": "mod", "stat": "spd", "pct": -0.12, "turns": 2, "label": "SPD-12%"}]}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_all", "hits": [1.75], "on_hit": [{"t": "mod", "stat": "spd", "pct": -0.15, "turns": 2, "label": "SPD-15%"}], "team_fx": [{"t": "mod", "stat": "atk", "pct": 0.15, "turns": 2}, {"t": "mod", "stat": "spd", "pct": 0.15, "turns": 2}], "energy_to_all": 10}
		"mihawk":
			skills["s1"]["hits"] = [1.25]
			skills["s1"]["ignore_def"] = 0.25
			skills["s1"]["bonus_target_max_hp_pct"] = 0.04
			skills["s2"]["hits"] = [1.55]
			skills["s2"]["ignore_def"] = 0.35
			skills["s2"]["bonus_target_max_hp_pct"] = 0.04
			skills["ult"]["hits"] = [3.2]
			skills["ult"]["ignore_def"] = 0.4
			skills["ult"]["bonus_target_max_hp_pct"] = 0.04
			skills["ult"]["break_shield"] = true
		"oden":
			skills["basic"]["hits"] = [0.85]
			skills["s1"]["hits"] = [1.45]
			skills["s1"]["ignore_def"] = 0.15
			skills["s1"]["self_damage_pct"] = 0.05
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_high_hp", "hits": [3.0], "ignore_def": 0.25, "splash": 1.2, "on_hit": [{"t": "bleed", "turns": 2, "chance": 0.4, "dmg_pct": 0.04, "cap_pct": 0.6}]}
		"buggy":
			skills["basic"]["hits"] = [0.8]
			skills["s1"] = {"name": GameData.SKILL_NAMES[id][1], "cd": 2, "target": "enemy_low_two", "hits": [1.15]}
			skills["s2"] = {"name": GameData.SKILL_NAMES[id][2], "cd": 3, "target": "enemy", "hits": [1.6], "splash": 0.7}
			skills["ult"] = {"name": GameData.SKILL_NAMES[id][3], "target": "enemy_column", "hits": [1.9], "on_hit": [{"t": "mod", "stat": "accuracy", "pct": -0.15, "turns": 2}, {"t": "mod", "stat": "taken", "pct": 0.1, "turns": 2}]}
		"teach":
			skills["s2"]["hits"] = [1.15]
			skills["s2"]["weaken_shield_pct"] = 0.18
			skills["ult"]["hits"] = [2.2]
			skills["ult"]["on_hit"] = [{"t": "absorb_hits", "count": 2, "reflect": 0.25, "ignore_ult": true, "turns": 2, "label": "Hắc Ám Hấp Thụ"}]
			skills["s2"]["break_shield_all"] = true
			skills["ult"]["break_shield_all"] = true
		"big_mom":
			skills["s1"]["hits"] = [1.25]
			skills["s1"]["lifesteal"] = 0.45
			skills["ult"]["hits"] = [1.7]
			skills["ult"]["shield"]["pct"] = 0.2
		"akainu":
			skills["basic"]["on_hit"] = [{"t": "magma_scorch", "turns": 2}]
			skills["s1"]["ignore_def"] = 0.12
			skills["s2"]["hits"] = [2.0]
			skills["s2"]["ignore_def"] = 0.12
			skills["ult"]["hits"] = [1.7]
			skills["ult"]["ignore_def"] = 0.12
		"sabo":
			skills["s1"]["hits"] = [1.15]
			skills["s2"]["hits"] = [0.85]
			skills["ult"]["hits"] = [1.7]
			for effect in skills["ult"].get("on_hit", []):
				if effect.get("t", "") == "mod" and effect.get("stat", "") == "def":
					effect["pct"] = -0.2
		"ace":
			skills["s1"]["detonate_burn"] = true
			skills["ult"]["detonate_burn"] = true
		"magellan":
			skills["s2"]["on_hit_if"]["effects"][0]["chance"] = 0.4
			skills["ult"]["hits"] = [1.7]
			for effect in skills["ult"].get("on_hit", []):
				if effect.get("t", "") == "mod" and effect.get("stat", "") == "heal_in":
					effect["pct"] = -0.4
		"sengoku":
			skills["s1"]["hits"] = [1.2]
			skills["s2"]["hits"] = [1.35]
			skills["ult"]["hits"] = [1.65]
			skills["ult"]["bonus_target_max_hp_pct"] = 0.3
			skills["ult"]["max_hp_bonus_cap_atk"] = 0.7
		"marco":
			skills["ult"]["hard_cc_cleanse"] = 99
			skills["ult"]["heal"]["pct"] = 1.9
		"mansherry":
			skills["s2"]["heal"]["pct"] = 1.0
			skills["s2"]["hard_cc_cleanse_lowest"] = 1
			skills["ult"]["heal"]["pct"] = 2.6
			skills["ult"]["hard_cc_cleanse"] = 99
			skills["ult"]["energy_exhaust_self"] = true
		"zoro":
			skills["ult"]["hits"] = [0.5, 0.5, 0.5, 0.5, 0.5, 0.5]
			skills["ult"]["energy_on_kill"] = 50
			skills["ult"].erase("extra_turn_on_kill")
		"jinbei":
			skills["basic"]["hits"] = [0.7]
			skills["ult"]["hits"] = [1.2]
			skills["ult"]["on_hit"] = []
		"jozu":
			skills["basic"]["hits"] = [0.65]
			skills["ult"]["hits"] = [1.2]
		"reiju":
			skills["ult"]["hits"] = [1.7]
			for effect in skills["ult"].get("on_hit", []):
				if effect.get("t", "") == "mod" and effect.get("stat", "") == "heal_in":
					effect["pct"] = -0.25
		"boa_hancock":
			skills["ult"]["hits"] = [1.5]
			skills["ult"]["on_hit"] = [{"t": "petrify", "turns": 1, "chance": 0.4}]
			skills["ult"]["special_target_lowest_hard_cc"] = {"t": "petrify", "turns": 1, "guaranteed": true}
		"aokiji":
			skills["ult"].erase("freeze_if_chill")
		"ivankov":
			skills["s2"]["target"] = "ally_low"
			skills["s2"]["hard_cc_cleanse_lowest"] = 1
			skills["s2"]["heal"]["pct"] = 2.2
		"law":
			skills["s1"]["hard_cc_cleanse_highest_atk"] = 1
		"kizaru":
			skills["ult"]["hits"] = [1.9]
			skills["ult"]["target"] = "enemy_high_atk"
			skills["ult"]["on_hit"] = [{"t": "mod", "stat": "accuracy", "pct": -0.15, "turns": 2, "label": "Chính xác-15%"}]


func apply_pdf_v31_effect_limits(id: String, skills: Dictionary) -> void:
	# SP skills may carry at most two rider effects; the primary action stays intact.
	if GameData.char_tier(id) != "SP":
		return
	for skill in skills.values():
		var remaining: int = 2
		for key in ["on_hit", "team_fx", "enemy_fx", "target_fx", "self_fx", "pre_fx"]:
			if not skill.has(key) or not skill[key] is Array:
				continue
			if skill[key].size() > remaining:
				skill[key] = skill[key].slice(0, maxi(0, remaining))
			remaining = maxi(0, remaining - skill[key].size())


func build_extra_character(id: String) -> Dictionary:
	var base: Dictionary = GameData.BASE_STATS[id]
	var secondary: Dictionary = GameData.SECONDARY_STATS[id]
	var names: Array = GameData.SKILL_NAMES[id]
	var main_stat: String = "atk" if int(base["atk"]) > int(base["mag"]) else "mag"
	var accent := Color(0.45, 0.68, 0.88)
	var status: Dictionary = {"t": "stun", "turns": 1, "chance": 0.35}
	if id in ["akainu", "sabo", "ace"]:
		status = {"t": "burn", "turns": 2, "chance": 0.55}
	elif id in ["magellan", "reiju"]:
		status = {"t": "poison", "turns": 2, "chance": 0.65, "stacks": 1}
	elif id == "doflamingo":
		status = {"t": "bleed", "turns": 2, "chance": 0.5}
	var skills := {
		"basic": {"name": names[0], "target": "enemy", "hits": [0.85]},
		"s1": {"name": names[1], "cd": 2, "target": "enemy_all", "hits": [1.05], "on_hit": [status.duplicate()], "color": Color(0.4, 0.8, 1.0, 0.6)},
		"s2": {"name": names[2], "cd": 3, "target": "enemy", "hits": [1.7], "ignore_def": 0.12, "on_hit": [status.duplicate()], "color": Color(0.8, 0.55, 1.0, 0.6)},
		"ult": {"name": names[3], "target": "enemy_all", "hits": [2.25], "on_hit": [status.duplicate()], "color": Color(1.0, 0.55, 0.25, 0.7)},
	}
	if id in ["marco", "chopper", "law", "shirahoshi"]:
		skills["s1"] = {"name": names[1], "cd": 2, "target": "ally_all", "heal": {"pct": 0.10}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.08, "turns": 2, "label": "DEF+8%"}], "color": Color(0.4, 1.0, 0.65, 0.6)}
		skills["s2"] = {"name": names[2], "cd": 3, "target": "ally_all", "shield": {"pct": 0.08, "to": "allies"}, "color": Color(0.45, 0.8, 1.0, 0.6)}
		skills["ult"] = {"name": names[3], "target": "ally_all", "heal": {"pct": 0.24, "cleanse": 1}, "team_fx": [{"t": "mod", "stat": "def", "pct": 0.12, "turns": 2, "label": "DEF+12%"}], "color": Color(0.5, 1.0, 0.75, 0.7)}
	elif id in ["jinbei", "kaido", "jozu", "sengoku", "kuma"]:
		skills["s2"] = {"name": names[2], "cd": 3, "target": "self", "shield": {"pct": 0.18, "to": "allies"}, "self_fx": [{"t": "mod", "stat": "taken", "pct": -0.1, "turns": 2, "label": "Giảm ST"}], "color": Color(0.45, 0.8, 1.0, 0.6)}
	return {"name": GameData.char_name(id), "hp": base["hp"], "atk": base["atk"], "mag": base["mag"], "def": base["def"], "spd": secondary["spd"], "main": main_stat, "crit": secondary["crit"], "crit_dmg": secondary["crit_dmg"], "accuracy": secondary["accuracy"], "evasion": secondary["evasion"], "effect_res": secondary["effect_res"], "h": 150, "color": accent, "faces_right": true, "pixel": true, "skills": skills}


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

func make_unit(id: String, team: int, slot: int, team_size: int) -> Dictionary:
	var d = roster[id]
	var u = d.duplicate()
	if id == "training_dummy":
		u["name"] = "Hình nộm %d" % (slot + 1)
	# [META] Cộng chỉ số theo số sao (chỉ đội người chơi, chỉ khi vào trận từ sảnh)
	if team == 0 and GameState.pending_battle.has("team_a"):
		var bonus: Dictionary = GameState.character_flat_bonus(id)
		var percent_bonus: Dictionary = GameState.character_percent_bonus(id)
		var support_bonus: Dictionary = GameState.support_team_bonus()
		for k in ["hp", "atk", "mag", "def"]:
			u[k] = int(round((float(d[k]) + float(bonus.get(k, 0))) * (1.0 + float(percent_bonus.get(k, 0.0))))) + int(support_bonus.get(k, 0))
		var secondary_flat: Dictionary = GameState.character_secondary_flat_bonus(id)
		u["crit"] = clampf(float(u["crit"]) * (1.0 + float(percent_bonus.get("crit", 0.0))) + float(secondary_flat.get("crit", 0.0)), 0.0, 1.0)
		u["crit_dmg"] = float(u["crit_dmg"]) * (1.0 + float(percent_bonus.get("crit_dmg", 0.0))) + float(secondary_flat.get("crit_dmg", 0.0))
		for stat in ["spd", "accuracy", "evasion", "effect_res"]:
			u[stat] = float(u.get(stat, 0.0)) + float(secondary_flat.get(stat, 0.0))
		u["evasion"] = clampf(float(u["evasion"]), 0.0, float(GameData.CHARACTER_CP_CONFIG["evasion_cap"]))
	elif team == 1 and GameState.pending_battle.has("enemy_scale"):
		var enemy_scale: float = float(GameState.pending_battle.get("enemy_scale", 1.0))
		for k in ["hp", "atk", "mag", "def"]:
			u[k] = int(round(float(d[k]) * enemy_scale))
	u["h"] = battle_display_height(id)
	u["id"] = id
	u["uid"] = next_uid
	next_uid += 1
	u["team"] = team
	u["slot"] = slot
	u["max_hp"] = u["hp"]
	u["alive"] = true
	u["combat_stats"] = {"damage_dealt": 0, "healing": 0, "damage_taken": 0}
	u["fx"] = []
	u["stacks"] = {}
	if id == "zoro":
		u["stacks"]["ashura"] = 1
	u["saved_once"] = false
	u["whitebeard_saved"] = false
	u["kaido_triggered"] = false
	u["sengoku_triggered"] = false
	u["whitebeard_thresholds"] = []
	u["reiju_energy_this_round"] = 0
	u["sea_oath_last_round"] = -1
	u["last_law_shield_round"] = -1
	u["guard_last_round"] = -1
	u["paw_pad"] = 0
	u["pain_bubble"] = 0
	u["chill_stacks"] = 0
	u["chill_immune_turns"] = 0
	u["venom_core_triggers_round"] = 0
	u["shield"] = 0
	u["kaido_ult_shield_remaining"] = 0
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
	u["guard_triggered"] = false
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

	var body = make_visual(id, u, team)
	root.add_child(body)

	var name_label = Label.new()
	name_label.text = u["name"]
	name_label.position = Vector2(-BAR_W / 2, -float(u["h"]) - 26)
	name_label.add_theme_constant_override("outline_size", 5)
	root.add_child(name_label)

	var bar_bg = ColorRect.new()
	bar_bg.size = Vector2(BAR_W, 8)
	bar_bg.position = Vector2(-BAR_W / 2, 6)
	bar_bg.color = Color(0.2, 0.2, 0.2)
	root.add_child(bar_bg)

	var bar = ColorRect.new()
	bar.size = Vector2(BAR_W, 8)
	bar.position = bar_bg.position
	bar.color = Color(0.3, 0.9, 0.3)
	root.add_child(bar)

	var shield_bar = ColorRect.new()
	shield_bar.size = Vector2(0, 3)
	shield_bar.position = Vector2(-BAR_W / 2, 2)
	shield_bar.color = Color(0.6, 0.85, 1.0)
	root.add_child(shield_bar)

	var energy_bar = ColorRect.new()
	energy_bar.size = Vector2(0, 4)
	energy_bar.position = Vector2(-BAR_W / 2, 16)
	energy_bar.color = Color(1.0, 0.8, 0.2)
	root.add_child(energy_bar)

	var status_label = Label.new()
	status_label.size = Vector2(BAR_W * 2, 16)
	status_label.position = Vector2(-BAR_W, 21)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_constant_override("outline_size", 4)
	root.add_child(status_label)

	u["node"] = root
	u["body"] = body
	u["body_base"] = body.position
	u["bar"] = bar
	u["shield_bar"] = shield_bar
	u["energy_bar"] = energy_bar
	u["status_label"] = status_label
	u["home"] = root.position
	if id == "kaido":
		attach_kaido_aura(u, "kaido_passive", 6)
	return u


func refresh_unit(u: Dictionary) -> void:
	u["bar"].size.x = BAR_W * float(u["hp"]) / float(u["max_hp"])
	u["shield_bar"].size.x = BAR_W * minf(1.0, float(u["shield"]) / float(u["max_hp"]))
	u["energy_bar"].size.x = BAR_W * float(u["energy"]) / 100.0
	if not u["alive"]:
		u["status_label"].text = ""
		return
	var parts = []
	for f in u["fx"]:
		if f.get("hidden", false):
			continue
		if f["t"] == "poison":
			parts.append("Độc x%d" % f["stacks"])
		else:
			parts.append(str(f.get("label", f["t"])))
	for k in u["stacks"]:
		if u["stacks"][k] > 0:
			parts.append("%s x%d" % [STACK_NAMES.get(k, k), u["stacks"][k]])
	if u["shield"] > 0:
		parts.append("Khiên")
	u["status_label"].text = " ".join(parts)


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
		if f["t"] != "mod" or f["stat"] != stat:
			continue
		var pct := float(f["pct"])
		# Concurrent positive buffs to the same stat do not stack. Keep the
		# strongest active buff; penalties remain additive and still apply.
		var buff_is_negative := stat in ["taken", "taken_phys"]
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
		var beneficial := pct < 0.0 if stat in ["taken", "taken_phys"] else pct > 0.0
		if beneficial and absf(pct) > absf(strongest):
			strongest = pct
	return strongest


func is_negative(f: Dictionary) -> bool:
	var k = f["t"]
	if k in ["bleed", "burn", "magma_scorch", "poison", "shock", "stun", "taunt", "silence", "confusion", "chill", "petrify", "exhaustion"]:
		return true
	if k == "mod":
		var p = float(f["pct"])
		if f["stat"] == "taken" or f["stat"] == "taken_phys":
			return p > 0.0
		return p < 0.0
	return false


# Chỉ số thực tế = chỉ số gốc + hiệu ứng + nội tại
func get_stat(u: Dictionary, stat: String) -> float:
	if stat == "poison_out":
		return 1.0 + 0.08 * stack(u, "venom_core")
	var pct = fx_sum(u, stat)
	var lost = 1.0 - hp_frac(u)
	var lost_steps = int(floor(lost / 0.1 + 0.0001))   # mỗi 10% HP đã mất
	if u["id"] == "zoro" and stat == "atk":
		pct += 0.05 * stack(u, "ashura")
	elif u["id"] == "zoro" and stat == "def":
		pct += 0.03 * stack(u, "ashura")
	elif u["id"] == "ace" and stat == "mag":
		pct += 0.05 * stack(u, "flame_ember")
	elif u["id"] == "ace" and stat == "crit":
		pct += 0.04 * stack(u, "flame_ember")
	elif u["id"] == "doflamingo" and stat in ["mag", "crit_dmg"]:
		pct += 0.04 * stack(u, "awakening_thread")
	elif u["id"] == "garp" and stat == "crit_dmg":
		pct += 0.12 * stack(u, "heroic_haki")
	elif u["id"] == "jozu" and stat == "def":
		pct += 0.04 * stack(u, "diamond_facet")
	elif u["id"] == "rayleigh" and stat == "atk":
		pct += 0.05 * stack(u, "haki_mastery")
	elif u["id"] == "rayleigh" and stat == "crit":
		pct += 0.04 * stack(u, "haki_mastery")
	elif u["id"] == "oden" and stat == "atk":
		pct += 0.04 * mini(6, lost_steps)
	elif u["id"] == "oden" and stat == "crit":
		pct += 0.03 * mini(6, lost_steps)
	elif u["id"] == "oden" and stat == "crit_dmg":
		pct += 0.06 * mini(6, lost_steps)
	elif u["id"] == "whitebeard" and stat == "atk":
		pct += 0.1 * stack(u, "quake_counter")
	elif u["id"] == "magellan" and stat == "poison_out":
		pct += 0.08 * stack(u, "venom_core")
	elif u["id"] == "reiju" and stat == "mag":
		pct += 0.03 * stack(u, "poison_absorption")
	elif u["id"] == "ivankov" and stat == "atk":
		pct += 0.04 * stack(u, "hormone")
	elif u["id"] == "boa_hancock" and stat == "mag":
		pct += 0.03 * stack(u, "petrification_mastery")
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


func pick_enemy(enemies: Array, random_pick: bool) -> Dictionary:
	if random_pick:
		return enemies.pick_random()
	return lowest_hp(enemies)


func move_to(u: Dictionary, pos: Vector2, t: float) -> void:
	var tw = create_tween()
	tw.tween_property(u["node"], "position", pos, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


# Xác định skill ảnh hưởng nhiều đối tượng (kể cả skill có target="enemy"
# nhưng thêm splash, ví dụ Entei của Ace và Vagabond Drill của Jinbei).
func cast_is_area(sk: Dictionary, targets: Array) -> bool:
	var target_type: String = str(sk.get("target", "enemy"))
	if target_type in ["enemy_all", "ally_all", "enemy_row", "enemy_column", "enemy_front", "enemy_back", "enemy_low_two", "ally_low_two", "ally_high_atk_and_low_hp"]:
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
				f["dmg"] = maxi(int(f["dmg"]), int(fx["dmg"]))
			if fx.has("pct"):
				f["pct"] = fx["pct"]
			return
	t["fx"].append(fx)


func is_hard_cc_effect(fx: Dictionary) -> bool:
	return String(fx.get("t", "")) == "stun" and String(fx.get("label", "")) in ["Choáng", "Đóng Băng", "Hóa đá", "Tê Liệt"]


func apply_hard_cc(a: Dictionary, t: Dictionary, label: String, turns: int, guaranteed: bool = false) -> bool:
	if not t["alive"] or int(t.get("cc_immunity_turns", 0)) > 0:
		return false
	add_fx(t, {"t": "stun", "turns": turns, "label": label})
	t["cc_chain_count"] = int(t.get("cc_chain_count", 0)) + 1
	if guaranteed:
		t["cc_immunity_turns"] = maxi(int(t.get("cc_immunity_turns", 0)), 1)
	return true


func tier_skill_multiplier(u: Dictionary) -> float:
	var character: Dictionary = GameData.CHARACTERS.get(String(u.get("id", "")), {})
	var tier: String = String(character.get("tier", "SSR"))
	if tier == "SSR":
		return 1.0
	if tier == "SP":
		return 1.08
	return 1.16 if String(character.get("tier_variant", "Tier 1")) == "Tier 2" else 1.24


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


func remaining_sustain_budget(team: int) -> int:
	var opposing_team: int = 1 - team
	var opposing_output: int = maxi(int(round_team_damage.get(opposing_team, 0)), int(round_team_damage_forecast.get(opposing_team, 0)))
	var allowed: int = int(floor(float(opposing_output) * 0.5))
	return maxi(0, allowed - int(round_team_sustain.get(team, 0)))


func forecast_team_damage_output(team: int) -> int:
	var attackers: Array = alive_units(team)
	var defenders: Array = alive_units(1 - team)
	if attackers.is_empty() or defenders.is_empty():
		return 0
	var average_defense: float = 0.0
	for defender in defenders:
		average_defense += get_stat(defender, "def")
	average_defense /= float(defenders.size())
	var expected: float = 0.0
	for attacker in attackers:
		var power: float = get_stat(attacker, String(attacker["main"])) * 0.85
		expected += power * (1.0 - average_defense / (average_defense + 4000.0))
	return int(round(expected))


func apply_poison(a: Dictionary, t: Dictionary, n: int, requested_cap: float = -1.0) -> void:
	var cap_pct: float = requested_cap if requested_cap >= 0.0 else 0.75 if a["id"] == "reiju" else 0.60
	var dmg: int = int(minf(float(t["max_hp"]) * 0.04, float(get_stat(a, "mag")) * cap_pct))
	var extra = 1 if t["uid"] == current_uid else 0
	for f in t["fx"]:
		if f["t"] == "poison":
			f["stacks"] = mini(3, int(f["stacks"]) + n)
			f["turns"] = 2 + extra
			f["dmg"] = maxi(int(f["dmg"]), dmg)
			f["source_uid"] = int(a["uid"])
			float_text(popup_pos(t), "Độc x%d" % f["stacks"], Color(0.8, 0.4, 1.0), 18)
			return
	t["fx"].append({"t": "poison", "stacks": mini(3, n), "turns": 2 + extra, "dmg": dmg,
		"source_uid": int(a["uid"]), "label": "Độc", "key": "poison"})
	float_text(popup_pos(t), "Độc x%d" % mini(3, n), Color(0.8, 0.4, 1.0), 18)


func apply_status(a: Dictionary, t: Dictionary, st: Dictionary) -> void:
	if not t["alive"]:
		return
	var kind: String = String(st.get("t", ""))
	var hard_cc_attempt: bool = kind in ["stun", "freeze", "petrify", "paralyze"]
	if st.has("chance") and not bool(st.get("guaranteed", false)):
		# Skill descriptions give the base proc chance; accuracy/effect resistance
		# adjust it as modifiers instead of treating baseline accuracy as +100%.
		var chain_factor: float = 1.0
		if hard_cc_attempt:
			var chain_count: int = int(t.get("cc_chain_count", 0))
			chain_factor = 1.0 if chain_count == 0 else 0.5 if chain_count == 1 else 0.25
		var hit_chance: float = clampf(float(st["chance"]) * chain_factor + get_stat(a, "accuracy") - get_stat(t, "effect_res"), 0.05, 0.95)
		if randf() > hit_chance:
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
		if kind == "burn" and t["id"] in ["marco", "sabo", "ace", "akainu"]:
			float_text(popup_pos(t), "Miễn nhiễm Burn", Color(1, 0.7, 0.3), 18)
			return
		var dmg: int
		if kind == "bleed":
			var pct: float = float(st.get("dmg_pct", 0.05))
			var cap: float = INF
			if st.has("cap_pct"):
				cap = float(get_stat(a, String(st.get("scale", "atk")))) * float(st["cap_pct"])
			dmg = int(minf(float(t["max_hp"]) * pct, cap))
		elif kind == "shock":
			dmg = int(get_stat(a, "mag") * float(st.get("pct", 0.25)))
		else:
			var scale_stat: String = String(st.get("scale", "mag" if kind == "magma_scorch" else a["main"]))
			var dot_pct: float = float(st.get("dmg_pct", st.get("pct", 0.3 if kind == "magma_scorch" else BURN_PCT)))
			var dot_cap: float = INF
			if st.has("cap_pct"):
				dot_cap = get_stat(a, scale_stat) * float(st["cap_pct"])
			dmg = int(minf(float(t["max_hp"]) * dot_pct, dot_cap))
		var label = "Chảy máu" if kind == "bleed" else "Dung nham thiêu đốt" if kind == "magma_scorch" else "Điện giật" if kind == "shock" else "Thiêu đốt"
		add_fx(t, {"t": kind, "turns": st["turns"], "dmg": dmg, "source_uid": int(a["uid"]), "label": label})
		if kind == "magma_scorch":
			add_fx(t, {"t": "mod", "stat": "def", "pct": -0.15, "turns": st["turns"], "label": "DEF-15% (Dung nham)"})
		float_text(popup_pos(t), label, Color(1, 0.5, 0.3), 18)
	elif kind == "poison":
		if t["id"] in ["reiju", "magellan"] or has_fx(t, "poison_immune"):
			float_text(popup_pos(t), "Miễn nhiễm Độc", Color(1, 0.7, 0.3), 18)
			return
		if st.has("dmg_pct"):
			var amount: int = int(minf(float(t["max_hp"]) * float(st["dmg_pct"]), get_stat(a, String(st.get("scale", "mag"))) * float(st.get("cap_pct", 0.6))))
			var existing_poison: Dictionary = {}
			for old_fx in t["fx"]:
				if old_fx["t"] == "poison":
					existing_poison = old_fx
					break
			if existing_poison.is_empty():
				t["fx"].append({"t": "poison", "turns": int(st.get("turns", 2)), "stacks": mini(3, int(st.get("stacks", 1))), "dmg": amount, "source_uid": int(a["uid"]), "label": "Độc", "key": "poison"})
			else:
				existing_poison["turns"] = maxi(int(existing_poison["turns"]), int(st.get("turns", 2)))
				existing_poison["stacks"] = mini(3, int(existing_poison.get("stacks", 1)) + int(st.get("stacks", 1)))
				existing_poison["dmg"] = maxi(int(existing_poison["dmg"]), amount)
				existing_poison["source_uid"] = int(a["uid"])
		else:
			apply_poison(a, t, int(st["stacks"]), float(st.get("cap_pct", 0.6)))
	elif kind == "petrify":
		if int(t.get("petrify_immune_turns", 0)) > 0 or not apply_hard_cc(a, t, "Hóa đá", int(st.get("turns", 1)), bool(st.get("guaranteed", false))):
			return
		if a["id"] == "boa_hancock":
			a["stacks"]["petrification_mastery"] = mini(4, int(a["stacks"].get("petrification_mastery", 0)) + 1)
			if int(a.get("boa_energy_round", -1)) != current_round:
				a["boa_energy_round"] = current_round
				a["energy"] = mini(100, int(a["energy"]) + 10)
				refresh_unit(a)
		float_text(popup_pos(t), "HÓA ĐÁ!", Color(0.85, 0.7, 1.0), 22)
	elif kind == "chill":
		if t["id"] == "dragon" or int(t.get("chill_immune_turns", 0)) > 0:
			return
		var chill_stacks: int = mini(3, int(t.get("chill_stacks", 0)) + 1)
		t["chill_stacks"] = chill_stacks
		add_fx(t, {"t": "chill", "turns": int(st.get("turns", 2)), "label": "Nhiễm lạnh x%d" % chill_stacks})
		add_fx(t, {"t": "mod", "stat": "spd", "pct": -0.05, "turns": int(st.get("turns", 2)), "label": "Nhiễm lạnh SPD x%d" % chill_stacks})
		add_fx(t, {"t": "mod", "stat": "atk", "pct": -0.03, "turns": int(st.get("turns", 2)), "label": "Nhiễm lạnh ATK x%d" % chill_stacks})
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
		if kind == "freeze" and t["id"] == "aokiji":
			float_text(popup_pos(t), "Miễn nhiễm Đóng Băng", Color(0.7, 0.9, 1.0), 18)
			return
		var label: String = "Choáng" if kind == "stun" else "Đóng Băng" if kind == "freeze" else "Tê Liệt"
		if not apply_hard_cc(a, t, label, int(st["turns"]), bool(st.get("guaranteed", false))):
			return
		float_text(popup_pos(t), label + "!", Color(1, 1, 0.3), 22)
	elif kind == "taunt":
		add_fx(t, {"t": "taunt", "turns": st["turns"], "source_uid": a["uid"], "label": "Khiêu khích"})
		float_text(popup_pos(t), "Khiêu khích!", Color(1.0, 0.65, 0.35), 20)
	elif kind == "fear":
		add_fx(t, {"t": "mod", "stat": "dealt", "pct": -FEAR_PCT, "turns": st["turns"], "label": "Sợ hãi"})
		float_text(popup_pos(t), "Sợ hãi!", Color(0.8, 0.6, 1.0), 22)
	else:
		if kind == "mod" and t["id"] == "dragon" and String(st.get("stat", "")) == "spd" and float(st.get("pct", 0.0)) < 0.0:
			return
		add_fx(t, st.duplicate())   # mod, reflect, counter...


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


func dispel(t: Dictionary, n: int) -> void:
	var removed := 0
	var i := 0
	while removed < n and i < t["fx"].size():
		if not is_negative(t["fx"][i]):
			t["fx"].remove_at(i)
			removed += 1
		else:
			i += 1
	if removed > 0:
		float_text(popup_pos(t), "Xóa hiệu ứng có lợi", Color(1.0, 0.7, 0.35), 18)


func detonate_dot(target: Dictionary, kind: String, label: String, color: Color) -> void:
	for effect in target["fx"]:
		if effect["t"] == kind:
			var burst: int = int(effect.get("dmg", 0)) * int(effect.get("stacks", 1))
			if burst > 0:
				apply_damage(target, burst, true, int(effect.get("source_uid", -1)))
				float_text(popup_pos(target), "%s %d" % [label, burst], color, 20)
			effect["turns"] = int(effect.get("turns", 1)) - 1
			if int(effect["turns"]) <= 0:
				target["fx"].erase(effect)
			return


func unit_has_healing_skill(unit: Dictionary) -> bool:
	for skill in unit.get("skills", {}).values():
		if skill.has("heal") or skill.has("team_heal") or skill.has("self_heal") or skill.has("heal_lowest_ally") or skill.has("lifesteal"):
			return true
	return false


func heal_unit(src: Dictionary, t: Dictionary, amount: float) -> int:
	if not t["alive"]:
		return 0
	amount = minf(amount, float(remaining_sustain_budget(int(t["team"]))))
	if amount <= 0.0:
		return 0
	var passive_heal_bonus: float = 0.25 if src["id"] == "marco" else 0.15 if src["id"] in ["chopper", "ivankov"] else 0.25 if src["id"] == "mansherry" else 0.2 if src["id"] == "shirahoshi" else 0.12 if src["id"] == "vivi" else 0.0
	var vivi_trigger: bool = src["id"] == "vivi" and hp_frac(t) < 0.4 and int(src.get("vivi_shield_round", -1)) != current_round
	var amt = amount * (1.0 + passive_heal_bonus + fx_sum(src, "heal_out")) * maxf(0.0, 1.0 + fx_sum(t, "heal_in"))
	var gained = mini(mini(int(amt), t["max_hp"] - t["hp"]), remaining_sustain_budget(int(t["team"])))
	t["hp"] += gained
	if gained > 0:
		round_team_sustain[int(t["team"])] = int(round_team_sustain.get(int(t["team"]), 0)) + gained
	if gained > 0 and unit_has_healing_skill(src):
		src["combat_stats"]["healing"] = int(src["combat_stats"].get("healing", 0)) + gained
	if gained > 0 and src["id"] == "mansherry" and not bool(src.get("mansherry_hot_tick", false)):
		add_fx(t, {"t": "heal_over_time", "pct": 0.1, "scale": "mag", "turns": 1, "source_uid": int(src["uid"]), "label": "Giọt lệ tiên"})
	if gained > 0 and src["id"] == "ivankov":
		var hormone_stacks: int = mini(3, int(t["stacks"].get("hormone", 0)) + 1)
		t["stacks"]["hormone"] = hormone_stacks
	if gained > 0 and vivi_trigger:
		src["vivi_shield_round"] = current_round
		add_shield(t, int(get_stat(src, "mag") * 0.3))
	refresh_unit(t)
	float_text(popup_pos(t), "+%d" % gained, Color(0.4, 1.0, 0.5), 24)
	return gained


func add_shield(t: Dictionary, amount: int) -> void:
	if not t["alive"]:
		return
	var allowed: int = mini(maxi(0, amount), remaining_sustain_budget(int(t["team"])))
	var gained: int = mini(remaining_sustain_budget(int(t["team"])), maxi(0, int(round(float(allowed) * maxf(0.0, 1.0 + fx_sum(t, "shield_value"))))))
	t["shield"] += gained
	round_team_sustain[int(t["team"])] = int(round_team_sustain.get(int(t["team"]), 0)) + gained
	refresh_unit(t)
	float_text(popup_pos(t), "Khiên +%d" % t["shield"], Color(0.6, 0.85, 1.0), 20)


# ======================================================================
#  SÁT THƯƠNG
# ======================================================================
func apply_damage(t: Dictionary, amount: int, ignore_shield: bool, source_uid: int = -1) -> void:
	var was_alive: bool = bool(t["alive"])
	var rem = amount
	var kaido_stacks_before: int = int(t["stacks"].get("drunken_dragon", 0)) if t["id"] == "kaido" else 0
	if not ignore_shield and t["shield"] > 0:
		var absorbed = mini(t["shield"], rem)
		t["shield"] -= absorbed
		rem -= absorbed
		if int(t.get("kaido_ult_shield_remaining", 0)) > 0:
			t["kaido_ult_shield_remaining"] = maxi(0, int(t["kaido_ult_shield_remaining"]) - absorbed)
	if not ignore_shield and source_uid >= 0:
		for mirror in t["fx"]:
			if mirror["t"] != "poison_mirror" or int(mirror.get("last_round", -1)) == current_round:
				continue
			for attacker in units:
				if int(attacker["uid"]) == source_uid and attacker["alive"]:
					mirror["last_round"] = current_round
					apply_status(t, attacker, {"t": "poison", "turns": 2, "stacks": 1})
					break
			break
	if rem > 0 and t["id"] == "zoro":
		t["stacks"]["ashura"] = mini(3, stack(t, "ashura") + 1)
		if t["stacks"]["ashura"] > 1:
			float_text(popup_pos(t), "Ý chí x%d" % t["stacks"]["ashura"], Color(0.5, 1.0, 0.6), 16)
	if rem > 0 and t["id"] == "kaido":
		t["stacks"]["drunken_dragon"] = mini(3, int(t["stacks"].get("drunken_dragon", 0)) + 1)
		if int(t["stacks"]["drunken_dragon"]) > kaido_stacks_before:
			spawn_kaido_vfx("kaido_scale_stack", unit_center(t) + Vector2(0.0, -8.0), 74.0, 0.28)
	if rem > 0 and t["id"] == "marco" and int(t.get("phoenix_flames", 0)) > 0:
		t["phoenix_flames"] -= 1
		var phoenix_heal: int = int(round(float(rem) * 0.08))
		rem = 0
		heal_unit(t, t, phoenix_heal)
		var team_mates: Array = alive_units(int(t["team"]))
		team_mates.erase(t)
		if not team_mates.is_empty():
			heal_unit(t, lowest_ratio(team_mates), get_stat(t, "mag") * 0.4)
		float_text(popup_pos(t), "Phoenix Flame", Color(0.4, 0.9, 1.0), 18)
	if rem >= int(t["hp"]) and t["id"] == "zoro" and not t.get("saved_once", false):
		t["saved_once"] = true
		rem = maxi(0, int(t["hp"]) - 1)
		t["energy"] = mini(100, int(t["energy"]) + 50)
		cleanse(t, 99)
		add_log("Zoro kích hoạt Unbreakable Will, giữ lại 1 HP!")
	if rem >= int(t["hp"]) and t["id"] == "whitebeard" and not bool(t.get("whitebeard_saved", false)):
		t["whitebeard_saved"] = true
		rem = maxi(0, int(t["hp"]) - 1)
		t["shield"] += int(round(float(t["max_hp"]) * 0.2))
		for ally in alive_units(int(t["team"])):
			ally["energy"] = mini(100, int(ally["energy"]) + 20)
			refresh_unit(ally)
		add_log("Whitebeard kích hoạt Bất Khuất, giữ lại 1 HP và tiếp sức toàn đội!")
	var hp_before_damage: int = int(t["hp"])
	t["hp"] = maxi(0, t["hp"] - rem)
	var hp_damage: int = maxi(0, hp_before_damage - int(t["hp"]))
	if hp_damage > 0:
		t["combat_stats"]["damage_taken"] = int(t["combat_stats"].get("damage_taken", 0)) + hp_damage
		if t["id"] == "big_mom" and hp_frac(t) < 0.4 and not bool(t.get("big_mom_rage", false)):
			t["big_mom_rage"] = true
			add_fx(t, {"t": "mod", "stat": "mag", "pct": 0.25, "turns": 999, "label": "Soul Rage · MAG+25%"})
			add_fx(t, {"t": "mod", "stat": "def", "pct": 0.15, "turns": 999, "label": "Soul Rage · DEF+15%"})
		for guardian in units:
			if guardian["id"] == "chopper" and guardian["alive"] and int(guardian["team"]) == int(t["team"]) and int(guardian.get("guard_point_used", 0)) == 0 and hp_frac(t) < 0.4:
				guardian["guard_point_used"] = 1
				add_shield(t, int(get_stat(guardian, "mag") * 1.1))
				add_fx(t, {"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "Guard Point · DEF+15%"})
				break
		if source_uid >= 0:
			for source in units:
				if int(source["uid"]) == source_uid:
					source["combat_stats"]["damage_dealt"] = int(source["combat_stats"].get("damage_dealt", 0)) + hp_damage
					if int(source["team"]) != int(t["team"]):
						round_team_damage[int(source["team"])] = int(round_team_damage.get(int(source["team"]), 0)) + hp_damage
					break
		if source_uid >= 0:
			for source in units:
				if int(source["uid"]) == source_uid and source["alive"] and source["id"] == "big_mom":
					heal_unit(source, source, float(hp_damage) * 0.08)
					break
	if t["id"] == "kaido" and hp_frac(t) < 0.3 and not bool(t.get("kaido_triggered", false)):
		t["kaido_triggered"] = true
		t["hp"] = mini(int(t["max_hp"]), int(t["hp"]) + int(round(float(t["max_hp"]) * 0.22)))
		t["energy"] = mini(100, int(t["energy"]) + 40)
		cleanse(t, 99)
		spawn_kaido_vfx("kaido_rebirth", unit_center(t), 145.0, 0.72)
		float_text(popup_pos(t), "Long Lân Bất Hoại · +22% HP · +40 Nộ", Color(0.55, 0.95, 1.0), 20)
		refresh_unit(t)
		add_log("Kaido kích hoạt Long Lân Bất Hoại, hồi 22% HP và 40 nộ!")
	if _is_training() and t["id"] == "training_dummy" and t["hp"] <= 0:
		t["hp"] = t["max_hp"]
		t["shield"] = 0
		t["fx"].clear()
		t["stacks"].clear()
		refresh_unit(t)
		return
	if t["hp"] <= 0 and t["alive"]:
		t["alive"] = false  # Quan trọng: loại khỏi đội sống và không chọn làm mục tiêu nữa.
		for visual_key in ["kaido_burn_fx", "kaido_guard_fx", "kaido_passive_fx"]:
			var visual = t.get(visual_key, null)
			if visual is Node2D and is_instance_valid(visual):
				visual.queue_free()
			t[visual_key] = null
		animate_death(t)
		trigger_enemy_death_passives(t)
		if t["id"] in ["law", "sengoku"]:
			var aura_prefix: String = "ROOM" if t["id"] == "law" else "Fleet Command"
			for ally in units:
				if int(ally["team"]) != int(t["team"]):
					continue
				for effect in ally["fx"].duplicate():
					if String(effect.get("label", "")).begins_with(aura_prefix):
						ally["fx"].erase(effect)
		if t["id"] == "marco":
			var share_damage: int = int(round(float(amount) * 0.3 / maxi(1, alive_units(1 - int(t["team"])).size())))
			for enemy in alive_units(1 - int(t["team"])):
				apply_damage(enemy, share_damage, true, int(t["uid"]))
			add_log("Marco phản lại 30% sát thương nhận vào trước khi gục ngã!")
	refresh_unit(t)


func animate_death(t: Dictionary) -> void:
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
	if unit_has_healing_skill(src):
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


func trigger_garp_haki(garp: Dictionary) -> void:
	var stacks: int = int(garp["stacks"].get("heroic_haki", 0))
	if stacks >= 3:
		return
	garp["stacks"]["heroic_haki"] = stacks + 1
	grant_self_energy(garp, 15)
	float_text(popup_pos(garp), "Heroic Haki x%d" % (stacks + 1), Color(1.0, 0.82, 0.3), 20)


func trigger_doflamingo_thread(team: int) -> void:
	for unit in units:
		if unit["id"] == "doflamingo" and unit["alive"] and int(unit["team"]) == team:
			unit["stacks"]["awakening_thread"] = mini(4, int(unit["stacks"].get("awakening_thread", 0)) + 1)
			return


func trigger_enemy_death_passives(victim: Dictionary) -> void:
	for unit in units:
		if not unit["alive"] or int(unit["team"]) == int(victim["team"]):
			continue
		if unit["id"] == "teach":
			var core: int = int(unit["stacks"].get("darkness_core", 0))
			if core < 3:
				unit["stacks"]["darkness_core"] = core + 1
				unit["mag"] += int(round(float(get_stat(victim, "mag")) * 0.15))
				float_text(popup_pos(unit), "Darkness Core x%d" % (core + 1), Color(0.55, 0.4, 0.9), 18)
		elif unit["id"] == "shanks":
			grant_self_energy(unit, 25)


func trigger_reiju_cleanse_passive(team: int, removed: int) -> void:
	for reiju in units:
		if reiju["id"] != "reiju" or not reiju["alive"] or int(reiju["team"]) != team:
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
		if princess["id"] != "shirahoshi" or not princess["alive"] or int(princess["team"]) != team:
			continue
		var oath: int = int(princess["stacks"].get("sea_king_oath", 0))
		if oath < 3:
			princess["stacks"]["sea_king_oath"] = oath + 1
		if int(princess["stacks"].get("sea_king_oath", 0)) >= 3 and int(princess.get("sea_oath_last_round", -1)) != current_round:
			princess["stacks"]["sea_king_oath"] = 0
			princess["sea_oath_last_round"] = current_round
			for ally in alive_units(team):
				heal_unit(princess, ally, get_stat(princess, "mag") * 0.7)
			princess["energy"] = mini(100, int(princess["energy"]) + 15)
			add_log("Lời Thề Hải Vương hồi phục toàn đội!")


func trigger_law_cleanse_passive(target: Dictionary) -> void:
	for law in units:
		if law["id"] != "law" or not law["alive"] or int(law["team"]) != int(target["team"]):
			continue
		if int(target.get("last_law_shield_round", -1)) == current_round:
			return
		target["last_law_shield_round"] = current_round
		add_shield(target, int(get_stat(law, "mag") * 0.45))
		return


func on_crit(a: Dictionary) -> void:
	if a["id"] == "shanks":
		a["stacks"]["haki"] = mini(4, stack(a, "haki") + 1)
		float_text(popup_pos(a), "Haki x%d" % stack(a, "haki"), Color(1, 0.4, 0.4), 16)


# a đánh t. stat_key: "atk" hoặc "mag". opts: {"extra": true} = đòn phụ (phản đòn...), không né/chí mạng/kích nội tại
func deal_damage(a: Dictionary, t: Dictionary, stat_key: String, mult: float, ign: float, opts: Dictionary) -> int:
	if not t["alive"]:
		return 0
	var is_extra = opts.get("extra", false)

	# Né tránh
	if not is_extra:
		var ev: float = clampf(get_stat(t, "evasion") - get_stat(a, "accuracy") + (0.22 if t["id"] == "buggy" else 0.0), 0.0, 0.8)
		if ev > 0.0 and randf() < ev:
			float_text(popup_pos(t), "NÉ!", Color(0.6, 0.9, 1.0), 26)
			if t["id"] == "buggy":
				if int(t.get("buggy_energy_round", -1)) != current_round:
					t["buggy_energy_round"] = current_round
					t["energy"] = mini(100, int(t["energy"]) + 10)
				try_buggy_dodge_counter(t, a)
				refresh_unit(t)
			try_dodge_counter(t, a)
			return 0

	var power = get_stat(a, stat_key) * mult
	var def_eff = get_stat(t, "def") * (1.0 - clampf(ign, 0.0, 0.9))
	var dmg = power * (1.0 - def_eff / (def_eff + 4000.0))
	var dealt = 1.0 + fx_sum(a, "dealt") + 0.05 * stack(a, "haki")
	var taken = 1.0 + fx_sum(t, "taken")
	if t["id"] == "buggy" and bool(opts.get("single_target_action", false)):
		taken -= 0.15
	if t["id"] == "kaido":
		taken -= 0.03 * mini(3, stack(t, "drunken_dragon"))
	if stat_key == "atk":
		taken += fx_sum(t, "taken_phys")
	dmg *= maxf(dealt, 0.1) * maxf(taken, 0.1)

	var crit = false
	var crit_chance: float = clampf(get_stat(a, "crit") + float(opts.get("crit_chance_bonus", 0.0)), 0.0, 1.0)
	if bool(opts.get("force_crit", false)) or randf() < crit_chance:
		crit = true
		dmg *= maxf(1.0, get_stat(a, "crit_dmg") + float(opts.get("crit_dmg_bonus", 0.0)))
		on_crit(a)

	# Hiệu ứng chém kiếm ở người ra đòn (đòn phép dùng VFX riêng tại mục tiêu).
	if not is_extra and a["main"] == "atk" and not a.get("casting_animation", false):
		var dir = 1 if a["team"] == 0 else -1
		show_slash(a, dir, crit)
	dmg *= randf_range(0.95, 1.05)
	var final_dmg = maxi(1, int(dmg))
	for incoming_fx in t["fx"].duplicate():
		if incoming_fx["t"] != "absorb_hits" or (bool(incoming_fx.get("ignore_ult", true)) and bool(opts.get("is_ultimate", false))):
			continue
		incoming_fx["stacks"] = int(incoming_fx.get("stacks", 1)) - 1
		var reflect_source: Dictionary = t
		for candidate in units:
			if int(candidate["uid"]) == int(incoming_fx.get("source_uid", -1)):
				reflect_source = candidate
				break
		var reflected_damage: int = int(round(float(final_dmg) * float(incoming_fx.get("pct", 0.3))))
		if reflected_damage > 0 and reflect_source["alive"]:
			apply_damage(a, reflected_damage, true, int(t["uid"]))
			float_text(popup_pos(a), "Phản chấn %d" % reflected_damage, Color(0.55, 0.7, 1.0), 20)
		if int(incoming_fx["stacks"]) <= 0:
			t["fx"].erase(incoming_fx)
		refresh_unit(t)
		return 0

	var old_shield: int = int(t["shield"])
	if not is_extra and bool(opts.get("single_target_action", false)):
		for protector in units:
			if protector["id"] != "jinbei" or not protector["alive"] or int(protector["team"]) != int(t["team"]) or int(protector["uid"]) == int(t["uid"]):
				continue
			if int(protector.get("guard_intercepts_round", 0)) >= 2:
				break
			var shared: int = int(round(float(final_dmg) * 0.4))
			final_dmg -= shared
			protector["guard_intercepts_round"] = int(protector.get("guard_intercepts_round", 0)) + 1
			apply_damage(protector, shared, false, int(a["uid"]))
			heal_unit(protector, protector, float(protector["max_hp"]) * 0.06)
			break
	if t["id"] == "jozu" and not is_extra:
		final_dmg = int(round(float(final_dmg) * (1.0 - minf(0.25, 0.05 * float(stack(t, "diamond_facet"))))))
	if t["id"] == "kuma" and int(t.get("paw_pad", 0)) > 0 and not is_extra:
		var absorbed_paw: int = int(round(float(final_dmg) * 0.5))
		final_dmg -= absorbed_paw
		t["paw_pad"] = maxi(0, int(t["paw_pad"]) - 1)
		t["pain_bubble"] = mini(int(round(float(t["max_hp"]) * 0.25)), int(t.get("pain_bubble", 0)) + absorbed_paw)
	apply_damage(t, final_dmg, false, int(a["uid"]))
	if t["id"] == "kaido" and t["alive"] and old_shield > 0 and int(t["shield"]) <= 0:
		if t.get("kaido_guard_fx") is Node2D and is_instance_valid(t["kaido_guard_fx"]):
			t["kaido_guard_fx"].queue_free()
		t["kaido_guard_fx"] = null
		if int(t.get("kaido_ult_shield_remaining", 0)) > 0:
			t["kaido_ult_shield_remaining"] = 0
		for shield_fx in t["fx"].duplicate():
			if shield_fx["t"] == "kaido_ult_shield":
				t["fx"].erase(shield_fx)
		if bool(t.get("kaido_counter_ready", false)):
			t["kaido_counter_ready"] = false
			spawn_kaido_vfx("kaido_shatter", unit_center(t), 74.0, 0.36)
			if a["alive"]:
				spawn_kaido_vfx("kaido_counter", unit_center(a), 66.0, 0.30)
			var counter_sk: Dictionary = t["skills"]["basic"]
			var counter_mult: float = skill_mult(t, a, counter_sk, float(counter_sk["hits"][0]))
			var counter_dmg: int = deal_damage(t, a, "atk", counter_mult, 0.0, {"extra": true})
			if counter_dmg > 0 and a["alive"]:
				for counter_fx in counter_sk.get("on_hit", []):
					apply_status(t, a, counter_fx)
			apply_status(t, a, {"t": "silence", "turns": 1, "chance": 0.2})
	if a["id"] == "garp" and ((old_shield > 0 and int(t["shield"]) <= 0) or not t["alive"]):
		trigger_garp_haki(a)
	if crit:
		trigger_shirahoshi_oath(int(t["team"]))
	if t["id"] == "jozu" and not is_extra:
		t["stacks"]["diamond_facet"] = mini(5, int(t["stacks"].get("diamond_facet", 0)) + 1)
		var actual_received: int = maxi(0, final_dmg - mini(old_shield, final_dmg))
		var reflected: int = mini(int(round(float(get_stat(t, "def")) * 0.8)), int(round(float(actual_received) * 0.12)))
		if reflected > 0 and a["alive"]:
				apply_damage(a, reflected, true, int(t["uid"]))
	float_text(popup_pos(t), str(final_dmg) + (" !" if crit else ""),
		Color(1, 0.9, 0.2) if crit else Color.WHITE, 34 if crit else 24)
	
	
	# Phản ứng nhận sát thương
	if not is_extra and t["alive"]:
		var dir: int = 1 if a["team"] == 0 else -1
		start_hit_recoil(t, dir, crit)
	else:
		# Phản đòn hoặc đòn kết liễu: chỉ nhấp nháy
		flash(t)

	t["energy"] = mini(100, t["energy"] + 10)
	refresh_unit(t)

	if not is_extra:
		react_to_hit(a, t, final_dmg)
	return final_dmg


# Phản ứng sau khi t bị a đánh trúng
func react_to_hit(a: Dictionary, t: Dictionary, dmg: int) -> void:
	# Reiju: 25% gây độc khi đánh trúng
	if a["id"] == "reiju" and t["alive"] and randf() < 0.25:
		apply_poison(a, t, 1)
	if not t["alive"]:
		return
	# Jinbei: 20% nhận 1 tầng Water Guard khi bị đánh
	if t["id"] == "jinbei" and randf() < 0.2:
		t["stacks"]["water"] = mini(3, stack(t, "water") + 1)
		float_text(popup_pos(t), "Water Guard x%d" % stack(t, "water"), Color(0.4, 0.8, 1.0), 16)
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
	deal_damage(buggy, attacker, "atk", 0.9, 0.0, {"extra": true})


func skill_mult(u: Dictionary, t: Dictionary, sk: Dictionary, base: float) -> float:
	var m = base
	if sk.has("bonus_stat"):
		var bonus: Dictionary = sk["bonus_stat"]
		var main_stat: String = String(u["main"])
		var bonus_damage: float = get_stat(u, String(bonus["stat"])) * float(bonus["pct"])
		if String(bonus["stat"]) == "max_hp":
			var hp_bonus_cap: float = get_stat(u, "atk") * float(sk.get("max_hp_bonus_cap_atk", 0.7))
			bonus_damage = minf(bonus_damage, hp_bonus_cap)
		m += bonus_damage / maxf(1.0, get_stat(u, main_stat))
	if sk.has("bonus_target_max_hp_pct"):
		var target_hp_bonus: float = float(t["max_hp"]) * float(sk["bonus_target_max_hp_pct"])
		target_hp_bonus = minf(target_hp_bonus, get_stat(u, "atk") * float(sk.get("max_hp_bonus_cap_atk", 0.7)))
		m += target_hp_bonus / maxf(1.0, get_stat(u, String(u["main"])))
	if sk.has("bonus_if") and has_fx(t, sk["bonus_if"]["if"]):
		m *= 1.0 + float(sk["bonus_if"]["pct"])
	if sk.get("bonus_if_shielded", 0.0) > 0.0 and int(t.get("shield", 0)) > 0:
		m *= 1.0 + float(sk["bonus_if_shielded"])
	if u["id"] == "garp" and int(t.get("shield", 0)) > 0:
		m *= 1.2
	if sk.has("t_hp_below") and hp_frac(t) < float(sk["t_hp_below"]["hp"]):
		m *= 1.0 + float(sk["t_hp_below"]["pct"])
	if sk.has("self_hp_below") and hp_frac(u) < float(sk["self_hp_below"]["hp"]):
		m *= 1.0 + float(sk["self_hp_below"]["pct"])
	if sk.has("flame_bonus"):
		m *= 1.0 + float(sk["flame_bonus"]) * stack(u, "flame")
	if sk.has("missing_hp_bonus"):
		m *= 1.0 + float(sk["missing_hp_bonus"]) * (1.0 - hp_frac(u)) * 100.0
	if u["id"] == "boa_hancock" and has_fx(t, "stun"):
		m *= 1.15
	var tiered: float = m * tier_skill_multiplier(u) * float(sk.get("_runtime_damage_scale", 1.0))
	if String(sk.get("target", "")).begins_with("enemy_") and String(sk.get("target", "")) == "enemy_all":
		var target_count: int = alive_units(1 - int(u["team"])).size()
		if target_count >= 5:
			var has_dot_or_utility: bool = not sk.get("on_hit", []).is_empty() or sk.has("enemy_fx")
			tiered *= 0.48 if has_dot_or_utility else 0.62
	var cap: float = 1.5 if String(sk.get("_key", "")) == "s1" else 2.1 if String(sk.get("_key", "")) == "s2" else 4.2
	return minf(tiered, cap)


# ======================================================================
#  VÒNG LẶP TRẬN ĐẤU
# ======================================================================
func apply_start_passives() -> void:
	for u in units:
		if u["id"] == "kaido":
			add_fx(u, {"t": "mod", "stat": "taken", "pct": -0.15, "turns": 999, "hidden": true, "label": "Vảy rồng"})
			add_fx(u, {"t": "mod", "stat": "effect_res", "pct": 0.3, "turns": 999, "hidden": true, "label": "Kháng hiệu ứng+30%"})
		elif u["id"] == "jinbei":
			add_fx(u, {"t": "mod", "stat": "taken", "pct": -0.15, "turns": 999, "hidden": true, "label": "Bản lĩnh người lái tàu"})
		elif u["id"] == "shanks":
			add_fx(u, {"t": "mod", "stat": "accuracy", "pct": 0.15, "turns": 999, "hidden": true, "label": "Chính xác+15%"})
			add_log("Haki Bá Vương của Shanks làm đối thủ run sợ!")
			for e in units:
				if e["team"] != u["team"]:
					add_fx(e, {"t": "mod", "stat": "atk", "pct": -0.1, "turns": 2, "label": "ATK-10%"})
					add_fx(e, {"t": "mod", "stat": "mag", "pct": -0.1, "turns": 2, "label": "MAG-10%"})
		elif u["id"] == "marco":
			u["phoenix_flames"] = 3
		elif u["id"] == "reiju":
			add_fx(u, {"t": "poison_immune", "turns": 999, "hidden": true, "label": "Miễn nhiễm độc"})
			for ally in units:
				if int(ally["team"]) == int(u["team"]):
					add_fx(ally, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 999, "hidden": true, "label": "Kháng hiệu ứng+10% · Reiju"})
		elif u["id"] == "shirahoshi":
			u["stacks"]["sea_king_oath"] = 1
		elif u["id"] == "mihawk":
			add_fx(u, {"t": "mod", "stat": "crit", "pct": 0.15, "turns": 999, "hidden": true, "label": "Chí mạng+15%"})
		elif u["id"] == "oden":
			add_fx(u, {"t": "mod", "stat": "atk", "pct": 0.1, "turns": 999, "hidden": true, "label": "ATK+10%"})
		elif u["id"] == "dragon":
			for ally in units:
				if int(ally["team"]) == int(u["team"]):
					add_fx(ally, {"t": "mod", "stat": "atk", "pct": 0.08, "turns": 999, "hidden": true, "label": "Cách mạng · ATK+8%"})
					add_fx(ally, {"t": "mod", "stat": "spd", "pct": 0.08, "turns": 999, "hidden": true, "label": "Cách mạng · SPD+8%"})
		elif u["id"] == "big_mom":
			u["max_hp"] = int(round(float(u["max_hp"]) * 1.15))
			u["hp"] = u["max_hp"]
		elif u["id"] == "sengoku":
			add_fx(u, {"t": "mod", "stat": "taken", "pct": -0.15, "turns": 999, "hidden": true, "label": "Kim thân"})
			for ally in units:
				if ally["team"] == u["team"]:
					add_fx(ally, {"t": "mod", "stat": "def", "pct": 0.08, "turns": 999, "hidden": true, "label": "Fleet Command · DEF+8%"})
					add_fx(ally, {"t": "mod", "stat": "effect_res", "pct": 0.12, "turns": 999, "hidden": true, "label": "Fleet Command · Kháng+12%"})
		elif u["id"] == "law":
			for ally in units:
				if ally["team"] == u["team"]:
					add_fx(ally, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 999, "hidden": true, "label": "ROOM · Kháng+10%"})
					add_fx(ally, {"t": "mod", "stat": "heal_in", "pct": 0.1, "turns": 999, "hidden": true, "label": "ROOM · Hồi phục+10%"})
		elif u["id"] == "jozu":
			add_fx(u, {"t": "mod", "stat": "def", "pct": 0.18, "turns": 999, "hidden": true, "label": "Giáp kim cương+18%"})
		elif u["id"] == "rayleigh":
			add_fx(u, {"t": "mod", "stat": "crit", "pct": 0.12, "turns": 999, "hidden": true, "label": "Crit Rate+12%"})
			add_fx(u, {"t": "mod", "stat": "accuracy", "pct": 0.15, "turns": 999, "hidden": true, "label": "Chính xác+15%"})
		elif u["id"] == "kizaru":
			add_fx(u, {"t": "mod", "stat": "spd", "pct": 0.12, "turns": 999, "hidden": true, "label": "SPD+12%"})
		elif u["id"] == "enel":
			add_fx(u, {"t": "mod", "stat": "spd", "pct": 0.15, "turns": 999, "hidden": true, "label": "Mantra · SPD+15%"})
			add_fx(u, {"t": "mod", "stat": "evasion", "pct": 0.1, "turns": 999, "hidden": true, "label": "Mantra · Né+10%"})
		elif u["id"] == "magellan":
			add_fx(u, {"t": "mod", "stat": "mag", "pct": 0.12, "turns": 999, "hidden": true, "label": "MAG+12%"})
		elif u["id"] == "teach":
			add_fx(u, {"t": "mod", "stat": "mag", "pct": 0.12, "turns": 999, "hidden": true, "label": "MAG+12%"})
			add_fx(u, {"t": "mod", "stat": "effect_res", "pct": 0.1, "turns": 999, "hidden": true, "label": "Kháng hiệu ứng+10%"})
		elif u["id"] == "whitebeard":
			u["max_hp"] = int(round(float(u["max_hp"]) * 1.15))
			u["hp"] = u["max_hp"]
			add_fx(u, {"t": "mod", "stat": "def", "pct": 0.2, "turns": 999, "hidden": true, "label": "DEF+20%"})
		elif u["id"] == "kuma":
			u["paw_pad"] = 2
		elif u["id"] == "aokiji":
			u["freeze_immune"] = true


func run_battle() -> void:
	var round_num = 1
	while round_num <= MAX_ROUNDS or _is_training():
		current_round = round_num
		round_team_damage = {0: 0, 1: 0}
		round_team_sustain = {0: 0, 1: 0}
		round_team_damage_forecast = {0: forecast_team_damage_output(0), 1: forecast_team_damage_output(1)}
		for unit in units:
			unit["reiju_energy_this_round"] = 0
			unit["venom_core_triggers_round"] = 0
			if unit["id"] == "marco" and round_num > 1 and unit["alive"]:
				unit["phoenix_flames"] = mini(3, int(unit.get("phoenix_flames", 0)) + 1)
			unit["reiju_cleanse_energy"] = 0
			unit["external_energy_round"] = 0
			unit["external_energy_sources"] = []
			if unit["id"] == "kaido":
				unit["stacks"]["drunken_dragon"] = 0
			if unit["id"] == "jinbei":
				unit["guard_intercepts_round"] = 0
			if unit["id"] == "kuma" and round_num > 1 and round_num % 2 == 1:
				unit["paw_pad"] = 2
		for dragon in units:
			if dragon["id"] == "dragon" and dragon["alive"]:
				var dragon_allies: Array = alive_units(int(dragon["team"]))
				if not dragon_allies.is_empty():
					var priority_ally: Dictionary = dragon_allies[0]
					for ally in dragon_allies:
						if get_stat(ally, "atk") > get_stat(priority_ally, "atk"):
							priority_ally = ally
					grant_external_energy(dragon, priority_ally, 35)
		add_log("--- Lượt %d ---" % round_num)
		var order = units.filter(func(x): return x["alive"])
		order.sort_custom(func(a, b): return a["spd"] > b["spd"])
		for u in order:
			if not u["alive"]:
				continue
			if team_alive(0) == 0 or team_alive(1) == 0:
				break
			await take_turn(u)
			if check_end():
				return
		round_num += 1
	result_label.text = "HÒA!"
	result_label.visible = true
	if skip_button != null:
		skip_button.hide()
	if speed_button != null:
		speed_button.hide()
	restart_button.visible = true
	stats_button.visible = true
	if GameState.pending_battle.has("team_a"):
		show_battle_rewards("draw")


func take_turn(u: Dictionary) -> void:
	if _is_training() and int(u["team"]) == 1:
		await get_tree().create_timer(0.2).timeout
		return
	current_uid = u["uid"]
	if team_alive(1 - u["team"]) == 0:
		return
	u["energy"] = mini(100, u["energy"] + 25)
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
		await get_tree().create_timer(0.6).timeout
		end_turn(u)
		return

	await perform(u, choose_action(u))
	if u["alive"] and u["extra_turn"] and team_alive(1 - u["team"]) > 0:
		u["extra_turn"] = false
		add_log("%s nhận thêm một lượt!" % u["name"])
		await get_tree().create_timer(0.4).timeout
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
	for f in u["fx"]:
		if f["t"] == "kaido_ult_shield":
			f["turns"] = int(f["turns"]) - 1
			if f["turns"] > 0:
				keep.append(f)
			else:
				var expiring_shield: int = int(u.get("kaido_ult_shield_remaining", 0))
				u["shield"] = maxi(0, int(u["shield"]) - expiring_shield)
				u["kaido_ult_shield_remaining"] = 0
				if expiring_shield > 0:
					spawn_kaido_vfx("kaido_shatter", unit_center(u), 70.0, 0.32)
				if u.get("kaido_guard_fx") is Node2D and is_instance_valid(u["kaido_guard_fx"]):
					u["kaido_guard_fx"].queue_free()
				u["kaido_guard_fx"] = null
			refresh_unit(u)
			continue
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
				if source["id"] == "mansherry" and String(f.get("label", "")) == "Giọt lệ tiên":
					source["mansherry_hot_tick"] = true
				heal_unit(source, u, get_stat(source, String(f.get("scale", "mag"))) * float(f.get("pct", 0.0)))
				if source["id"] == "mansherry" and String(f.get("label", "")) == "Giọt lệ tiên":
					source["mansherry_hot_tick"] = false
		if f["t"] == "bleed" or f["t"] == "burn" or f["t"] == "magma_scorch" or f["t"] == "poison" or f["t"] == "shock":
			var source: Dictionary = u
			for candidate in units:
				if int(candidate["uid"]) == int(f.get("source_uid", -1)):
					source = candidate
					break
			var dmg: int = int(f["dmg"]) * int(f.get("stacks", 1))
			if f["t"] == "poison":
				if source["id"] == "magellan":
					var triggers: int = int(source.get("venom_core_triggers_round", 0))
					if triggers < 2:
						source["venom_core_triggers_round"] = triggers + 1
						source["stacks"]["venom_core"] = mini(4, int(source["stacks"].get("venom_core", 0)) + 1)
					dmg = int(round(float(dmg) * get_stat(source, "poison_out")))
			if f["t"] in ["bleed", "poison"]:
				trigger_doflamingo_thread(int(source["team"]))
			apply_damage(u, dmg, true, int(source.get("uid", -1)))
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
	if u["energy"] >= 100 and skill_ok(u, sk["ult"]):
		return "ult"
	if u["cd"]["s2"] == 0 and skill_ok(u, sk["s2"]):
		return "s2"
	if u["cd"]["s1"] == 0 and skill_ok(u, sk["s1"]):
		return "s1"
	return "basic"


func perform(u: Dictionary, key: String) -> void:
	var sk = u["skills"][key]
	sk["_key"] = key
	var base_skill_damage: float = 0.0
	for hit_value in sk.get("hits", []):
		base_skill_damage += float(hit_value)
	base_skill_damage += float(sk.get("splash", 0.0))
	var skill_cap: float = 1.0 if key == "basic" else 1.5 if key == "s1" else 2.1 if key == "s2" else 4.2
	var area_factor: float = 1.0
	if String(sk.get("target", "")) == "enemy_all" and alive_units(1 - int(u["team"])).size() >= 5:
		area_factor = 0.48 if not sk.get("on_hit", []).is_empty() or sk.has("enemy_fx") else 0.62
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
	if key == "s1" or key == "s2":
		u["cd"][key] = sk["cd"]
	if key == "ult":
		u["energy"] = 0
		refresh_unit(u)
	if key != "basic":
		show_banner(u, sk, key == "ult")
		add_log("%s dùng %s" % [u["name"], sk["name"]])
		await get_tree().create_timer(0.8 if key == "ult" else 0.5).timeout
	await cast(u, key)
	passive_checks()
	refresh_all()

func cast(u: Dictionary, key: String) -> void:
	var sk = u["skills"][key]
	var enemies = alive_units(1 - u["team"])
	var allies = alive_units(u["team"])
	var tgt = sk.get("target", "enemy")
	var main = {}
	var targets = []

	if tgt == "enemy":
		if enemies.is_empty():
			return
		main = pick_enemy(enemies, key == "basic")
		for fx in u["fx"]:
			if fx["t"] == "taunt":
				for enemy in enemies:
					if int(enemy["uid"]) == int(fx.get("source_uid", -1)):
						main = enemy
						break
		targets = [main]
	elif tgt == "enemy_all":
		targets = enemies.duplicate()
	elif tgt == "enemy_front" or tgt == "enemy_back":
		var wanted_row: int = 0 if tgt == "enemy_front" else 1
		for e in enemies:
			if floori(float(int(e.get("slot", 0))) / 3.0) == wanted_row:
				targets.append(e)
		if targets.is_empty():
			targets = enemies.duplicate()
	elif tgt == "ally_front":
		for ally in allies:
			if floori(float(int(ally.get("slot", 0))) / 3.0) == 0:
				targets.append(ally)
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
		main = lowest_hp(enemies)
		for e in enemies:
			var same_axis: bool = floori(float(int(e.get("slot", 0))) / 3.0) == floori(float(int(main.get("slot", 0))) / 3.0) if tgt == "enemy_row" else int(e.get("slot", 0)) % 3 == int(main.get("slot", 0)) % 3
			if same_axis:
				targets.append(e)
	elif tgt == "enemy_high_atk":
		main = enemies[0]
		for e in enemies:
			if get_stat(e, "atk") > get_stat(main, "atk"):
				main = e
		targets = [main]
	elif tgt == "enemy_high_atk_back":
		var backline: Array = enemies.filter(func(enemy: Dictionary): return floori(float(int(enemy.get("slot", 0))) / 3.0) == 1)
		var candidates: Array = backline if not backline.is_empty() else enemies
		main = candidates[0]
		for enemy in candidates:
			if get_stat(enemy, "atk") > get_stat(main, "atk"):
				main = enemy
		targets = [main]
	elif tgt == "enemy_high_hp":
		main = enemies[0]
		for e in enemies:
			if int(e["hp"]) > int(main["hp"]):
				main = e
		targets = [main]
	elif tgt == "enemy_low_two":
		var sorted_enemies: Array = enemies.duplicate()
		sorted_enemies.sort_custom(func(a: Dictionary, b: Dictionary): return hp_frac(a) < hp_frac(b))
		targets = sorted_enemies.slice(0, mini(2, sorted_enemies.size()))
		main = targets[0] if not targets.is_empty() else {}
	elif tgt == "enemy_low":
		main = lowest_ratio(enemies)
		targets = [main]
	elif tgt == "enemy_poisoned":
		var most_poisoned: Dictionary = {}
		var highest_stacks: int = -1
		for e in enemies:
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
		for enemy in enemies:
			for effect in enemy["fx"]:
				if effect["t"] == "poison" and int(effect.get("stacks", 1)) > highest_stacks:
					most_poisoned = enemy
					highest_stacks = int(effect.get("stacks", 1))
		main = most_poisoned if not most_poisoned.is_empty() else lowest_ratio(enemies)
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
			if floori(float(int(ally.get("slot", 0))) / 3.0) == 0:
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
	if has_fx(u, "confusion") and sk.has("hits"):
		var mistaken_targets: Array = alive_units(int(u["team"]))
		mistaken_targets.erase(u)
		if not mistaken_targets.is_empty():
			enemies = mistaken_targets
			main = mistaken_targets.pick_random()
			targets = [main]
			tgt = "enemy"
			add_log("%s bị Hỗn Loạn và đánh nhầm đồng đội %s!" % [u["name"], main["name"]])

	if targets.is_empty():
		return

	# Hien Ultimate Cut-in truoc khi nhan vat di chuyen ra chieu
	if key == "ult":
		await play_ultimate_cutin(u)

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

	if sk.has("hits"):
		var stat_key = u["main"]
		var ign = float(sk.get("ignore_def", 0.0))
		if u["id"] == "garp":
			ign += 0.2
		elif u["id"] == "rayleigh":
			ign += 0.15
		elif u["id"] == "shanks":
			ign += 0.2
		var extra = float(u["next_bonus"])
		u["next_bonus"] = 0.0
		var hits = sk["hits"]
		for i in hits.size():
			if not u["alive"]:
				break
			if u["id"] == "zoro" and key == "ult" and not main.is_empty() and not main["alive"]:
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
				var akainu_execute_ready: bool = u["id"] == "akainu" and hp_frac(t) < 0.12
				var hit_opts: Dictionary = {}
				var hit_ign: float = ign
				hit_opts["is_ultimate"] = key == "ult"
				hit_opts["single_target_action"] = targets.size() == 1 and tgt in ["enemy", "enemy_low", "enemy_high_atk", "enemy_high_atk_back", "enemy_high_hp", "enemy_poisoned", "enemy_poisoned_or_low"]
				if u["id"] == "sabo" and has_fx(t, "burn"):
					hit_opts["crit_chance_bonus"] = maxf(0.0, 0.12 - strongest_buff(u, "crit"))
					hit_ign += 0.15
				if u["id"] == "kizaru":
					var speed_edges: int = clampi(floori((get_stat(u, "spd") - get_stat(t, "spd")) / 10.0), 0, 5)
					hit_opts["crit_chance_bonus"] = maxf(0.0, 0.04 * speed_edges - strongest_buff(u, "crit"))
					hit_opts["crit_dmg_bonus"] = maxf(0.0, 0.08 * speed_edges - strongest_buff(u, "crit_dmg"))
				if sk.has("ignore_def_if") and has_fx(t, String(sk["ignore_def_if"].get("if", ""))):
					hit_ign += float(sk["ignore_def_if"].get("pct", 0.0))
				if sk.has("crit_dmg_bonus_if") and has_fx(t, String(sk["crit_dmg_bonus_if"].get("if", ""))):
					hit_opts["crit_dmg_bonus"] = float(hit_opts.get("crit_dmg_bonus", 0.0)) + float(sk["crit_dmg_bonus_if"].get("pct", 0.0))
				if sk.has("crit_chance_bonus"):
					hit_opts["crit_chance_bonus"] = float(hit_opts.get("crit_chance_bonus", 0.0)) + float(sk["crit_chance_bonus"])
				var force_crit: bool = bool(sk.get("force_crit", false)) or (bool(sk.get("force_crit_last", false)) and i == hits.size() - 1)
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
				var dealt_hit: int = deal_damage(u, t, stat_key, skill_mult(u, t, sk, base_mult), hit_ign, hit_opts)
				if akainu_execute_ready and t["alive"]:
					var execution_damage: int = mini(mini(int(round(float(t["max_hp"]) * 0.12)), int(round(get_stat(u, "mag") * 3.0))), int(round(get_stat(u, "atk") * 0.8)))
					apply_damage(t, execution_damage, true, int(u["uid"]))
					float_text(popup_pos(t), "Kết liễu %d" % execution_damage, Color(1.0, 0.2, 0.1), 20)
				if u["id"] == "enel" and has_fx(t, "shock") and int(u.get("enel_last_action_id", -1)) != action_id:
					u["energy"] = mini(100, int(u["energy"]) + 10)
					u["enel_last_action_id"] = action_id
					refresh_unit(u)
				total += dealt_hit
				if bool(sk.get("break_shield", false)) and int(t.get("shield", 0)) > 0:
					t["shield"] = 0
					refresh_unit(t)
				if sk.get("detonate_poison", false) and i == 0:
					detonate_dot(t, "poison", "Kích nổ độc", Color(0.85, 0.45, 1.0))
				if sk.get("detonate_burn", false) and i == 0:
					detonate_dot(t, "burn", "Kích nổ Burn", Color(1.0, 0.55, 0.2))

				if dealt_hit > 0 and not damaged_ids.has(t["uid"]):
					damaged_ids[t["uid"]] = true
					damaged.append(t)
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
					await play_skill_impact(u, o, key, sk, 0)
					if not u["alive"] or not o["alive"]:
						continue
					var splash_damage: int = deal_damage(u, o, stat_key, skill_mult(u, o, sk, float(sk["splash"])), ign, {"is_ultimate": key == "ult"})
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
				await get_tree().create_timer(0.15).timeout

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
					refresh_unit(t)
				if sk.has("on_hit_if") and has_fx(t, String(sk["on_hit_if"].get("if", ""))):
					for st in sk["on_hit_if"].get("effects", []):
						apply_status(u, t, st)
				for st in sk.get("on_hit", []):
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
				if int(sk.get("dispel", 0)) > 0:
					dispel(t, int(sk["dispel"]))
		if sk.has("lifesteal") and total > 0 and u["alive"]:
			heal_unit(u, u, total * float(sk["lifesteal"]))
		if sk.has("self_damage_pct") and u["alive"]:
			var self_damage: int = mini(int(u["hp"]) - 1, mini(int(round(float(u["max_hp"]) * float(sk["self_damage_pct"]))), int(round(get_stat(u, "atk") * 1.1))))
			if self_damage > 0:
				apply_damage(u, self_damage, true, int(u["uid"]))
		if total > 0 and u["id"] == "ace":
			u["stacks"]["flame_ember"] = mini(3, int(u["stacks"].get("flame_ember", 0)) + 1)
		if total > 0 and u["id"] == "rayleigh" and key in ["s1", "s2"]:
			u["stacks"]["haki_mastery"] = mini(3, int(u["stacks"].get("haki_mastery", 0)) + 1)
		if sk.get("extra_turn_on_kill", false) and tgt in ["enemy", "enemy_low"] and not main["alive"] and not u.get("ult_repeated", false):
			u["extra_turn"] = true
			u["repeat_ult"] = true
			u["ult_repeated"] = true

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
		await get_tree().create_timer(marco_healing_travel_time(targets)).timeout
	elif marco_s2_heal and u["alive"]:
		# S2: Phoenix light travels only to its two selected allies before the ward forms.
		spawn_marco_bluebird_threads(u, targets)
		await get_tree().create_timer(marco_healing_travel_time(targets)).timeout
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
				heal_basis = float(get_stat(u, String(hl["scale"])))
			var healing: int = heal_unit(u, t, heal_basis * float(hl["pct"]))
			if sk.has("pain_store_from_heal"):
				var pain_cap: int = int(round(float(u["max_hp"]) * 0.25))
				u["pain_bubble"] = mini(pain_cap, int(u.get("pain_bubble", 0)) + int(round(float(healing) * float(sk["pain_store_from_heal"]))))
			cleanse(t, int(hl.get("cleanse", 0)))
			if marco_ult_heal:
				await get_tree().create_timer(0.045).timeout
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
			shield_basis = float(get_stat(u, String(sh["scale"])))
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
			var shield_before: int = int(t["shield"])
			add_shield(t, amt)
			if sk.get("shield_counter", false) and t["id"] == "kaido":
				t["kaido_counter_ready"] = true
				attach_kaido_aura(t, "kaido_guard", 7)
			if u["id"] == "kaido" and key == "ult":
				var gained_ult_shield: int = maxi(0, int(t["shield"]) - shield_before)
				t["kaido_ult_shield_remaining"] = int(t.get("kaido_ult_shield_remaining", 0)) + gained_ult_shield
				add_fx(t, {"t": "kaido_ult_shield", "turns": 2, "hidden": true, "label": "Flame Dragon shield"})
				attach_kaido_aura(t, "kaido_guard", 7)
	if sk.has("max_hp_increase_pct_once") and not bool(u.get("kaido_max_hp_s2_used", false)):
		var max_hp_gain: int = int(round(float(u["max_hp"]) * float(sk["max_hp_increase_pct_once"])))
		u["max_hp"] = int(u["max_hp"]) + max_hp_gain
		u["hp"] = int(u["hp"]) + max_hp_gain
		u["kaido_max_hp_s2_used"] = true
	if sk.has("team_heal"):
		var team_heal: Dictionary = sk["team_heal"]
		var team_heal_basis: float = get_stat(u, String(team_heal.get("scale", "mag")))
		for ally in alive_units(u["team"]):
			heal_unit(u, ally, team_heal_basis * float(team_heal.get("pct", 0.0)))
	if sk.has("team_shield"):
		var team_shield: Dictionary = sk["team_shield"]
		var team_shield_basis: float = get_stat(u, String(team_shield.get("scale", "mag")))
		for ally in alive_units(u["team"]):
			add_shield(ally, int(team_shield_basis * float(team_shield.get("pct", 0.0))))
	if sk.has("energy_to_all"):
		for ally in alive_units(u["team"]):
			grant_external_energy(u, ally, int(sk["energy_to_all"]))
	for enemy_effect in sk.get("enemy_fx", []):
		for enemy in alive_units(1 - int(u["team"])):
			apply_status(u, enemy, enemy_effect)
	if sk.get("release_pain_bubble", false) and int(u.get("pain_bubble", 0)) > 0:
		var enemy_targets: Array = alive_units(1 - int(u["team"]))
		if not enemy_targets.is_empty():
			var total_pain: int = int(u["pain_bubble"])
			u["pain_bubble"] = 0
			var each_pain: int = int(ceil(float(total_pain) / float(enemy_targets.size())))
			for enemy in enemy_targets:
				apply_damage(enemy, each_pain, true, int(u["uid"]))
				float_text(popup_pos(enemy), "Đau đớn %d" % each_pain, Color(1.0, 0.55, 0.5), 20)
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
			var bonus_damage: int = deal_damage(u, bonus_target, String(u["main"]), float(sk["bonus_lowest"]), float(sk.get("ignore_def", 0.0)), {"is_ultimate": key == "ult"})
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
		if u["id"] == "zoro":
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

	if has_character_animation(u, key):
		await finish_character_animation(u, key)
	else:
		await get_tree().create_timer(0.2).timeout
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
	ulti_cutin_root.add_child(ulti_cutin_name)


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


func play_ultimate_cutin(u: Dictionary) -> void:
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

	ulti_cutin_panel.polygon = pts
	ulti_cutin_panel.color = dark_color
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
		var src_y: float = clampf(pivot.y + src_h * 0.06 - src_h, 0.0, canvas.y - src_h)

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
	ulti_cutin_name.text = character_display_name(str(u["id"])) + "  \u2022  ULTIMATE"
	ulti_cutin_name.size = Vector2(420.0, 48.0)
	if from_left:
		ulti_cutin_name.position = Vector2(x0 + 40.0, y_bottom - 64.0)
		ulti_cutin_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		ulti_cutin_name.position = Vector2(x1 - 460.0, y_bottom - 64.0)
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
	if not has_character_animation(u, key):
		return
	var spr: AnimatedSprite2D = u["body"]
	# Use the actual SpriteFrames playback clock; no fixed-delay / frame-count guesses.
	while spr.animation == StringName(key) and spr.is_playing() and spr.frame < frame_number:
		await spr.frame_changed


func wait_for_hit_frame(u: Dictionary, key: String, hit_index: int, hit_count: int) -> void:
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

	var scheduled_frame: int = begin
	if hit_count > 1:
			scheduled_frame = int(round(lerpf(float(begin), float(finish), float(hit_index) / float(hit_count - 1))))
	await wait_for_character_frame(u, key, scheduled_frame)



func finish_character_animation(u: Dictionary, key: String) -> void:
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
				var head := PackedVector2Array([head_pos + Vector2(r * 0.25, 0), head_pos + Vector2(r * 0.08, r * 0.17), head_pos - Vector2(r * 0.20, r * 0.10), head_pos - Vector2(r * 0.08, -r * 0.17), head_pos + Vector2(r * 0.25, 0)])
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

# Chopper tự động bật Guard Point lần đầu đồng đội xuống dưới 40% HP.
func passive_checks() -> void:
	for c in units:
		if c["id"] == "sengoku" and c["alive"] and not bool(c.get("sengoku_triggered", false)) and hp_frac(c) < 0.35:
			c["sengoku_triggered"] = true
			add_shield(c, int(round(float(c["max_hp"]) * 0.4)))
			cleanse(c, 99)
			add_log("Sengoku hóa thân Đại Phật, nhận khiên và giải hiệu ứng xấu!")
		if c["id"] == "whitebeard" and c["alive"]:
			for threshold in [0.7, 0.35]:
				var key: String = str(threshold)
				if hp_frac(c) <= threshold and not c["whitebeard_thresholds"].has(key):
					c["whitebeard_thresholds"].append(key)
					c["stacks"]["quake_counter"] = mini(2, int(c["stacks"].get("quake_counter", 0)) + 1)
					for enemy in alive_units(1 - int(c["team"])):
						deal_damage(c, enemy, "atk", 0.4, 0.0, {"extra": true})
					add_log("Whitebeard giải phóng Quake Counter!")
		if c["id"] != "chopper" or not c["alive"]:
			continue
		for ally in units:
			if ally["team"] != c["team"] or not ally["alive"] or ally["uid"] == c["uid"]:
				continue
			if hp_frac(ally) < 0.4 and not c.get("guard_triggered", false):
				c["guard_triggered"] = true
				add_shield(ally, int(get_stat(c, "mag") * 0.9))
				add_fx(ally, {"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "Guard Point · DEF+15%"})
				add_log("Chopper kích hoạt Guard Point cho %s!" % ally["name"])
				break


func check_end() -> bool:
	var alive_a = team_alive(0)
	var alive_b = team_alive(1)
	if alive_a > 0 and alive_b > 0:
		return false
	var from_lobby: bool = GameState.pending_battle.has("team_a") and not _is_training()
	var outcome := "draw"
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
	return String(GameState.pending_battle.get("mode", "")) == "training"


func _open_formation() -> void:
	GameState.pending_battle = {}
	SceneManager.change_scene(GameData.SCENE_FORMATION)


func _leave_training() -> void:
	GameState.pending_battle = {}
	SceneManager.change_scene(GameData.SCENE_LOBBY)


func show_battle_rewards(outcome: String) -> void:
	if battle_over:
		return
	battle_over = true
	Engine.time_scale = 1.0
	var rewards: Dictionary = GameState.finish_battle(outcome, team_alive(0))

	result_label.position = Vector2(0, 240)
	result_label.size = Vector2(1152, 80)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var reward_label := Label.new()
	var reward_parts: Array[String] = []
	if int(rewards.get("stars_earned", 0)) > 0:
		var earned_stars := int(rewards["stars_earned"])
		var best_stars := int(rewards.get("best_stars", earned_stars))
		reward_parts.append("Đánh giá %s · kỷ lục %s" % ["★".repeat(earned_stars), "★".repeat(best_stars)])
	if int(rewards.get("coins", 0)) > 0:
		reward_parts.append("+%d coin" % int(rewards["coins"]))
	if int(rewards.get("beri", 0)) > 0:
		reward_parts.append("+%d Beri" % int(rewards["beri"]))
	for item_id in rewards.get("items", {}):
		var item_name := String(GameData.ITEMS.get(item_id, {}).get("name", item_id))
		reward_parts.append("%s ×%d" % [item_name, int(rewards["items"][item_id])])
	for character_id in rewards.get("shards", {}):
		reward_parts.append("%s · %d mảnh" % [GameData.char_name(String(character_id)), int(rewards["shards"][character_id])])
	reward_label.text = " · ".join(reward_parts) if not reward_parts.is_empty() else "Không nhận phần thưởng"
	reward_label.position = Vector2(0, 322)
	reward_label.size = Vector2(1152, 40)
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_label.add_theme_font_size_override("font_size", 30)
	reward_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45) if rewards.has("coins") else Color("9be0b5"))
	reward_label.add_theme_constant_override("outline_size", 8)
	reward_label.z_index = 30
	add_child(reward_label)

	restart_button.position = Vector2(400, 380)
	var lobby_button := Button.new()
	lobby_button.text = "Về sảnh"
	lobby_button.size = Vector2(160, 50)
	lobby_button.position = Vector2(592, 380)
	lobby_button.z_index = 30
	lobby_button.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	add_child(lobby_button)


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
