extends Node
## Dữ liệu tĩnh của game (autoload: GameData).
## Muốn cân bằng kinh tế / tỉ lệ gacha / phần thưởng thì chỉ cần sửa file này.
## Chỉ số chiến đấu của nhân vật vẫn nằm trong `roster` của battle.gd.

const GAME_TITLE := "ONE PIECE AUTO BATTLE"
const GAME_VERSION := "0.7.0"

# ---- Đường dẫn scene ----
const SCENE_TITLE := "res://scenes/title_screen.tscn"
const SCENE_LOBBY := "res://scenes/lobby.tscn"
const SCENE_GACHA := "res://scenes/gacha.tscn"
const SCENE_ROSTER := "res://scenes/roster.tscn"
const SCENE_FORMATION := "res://scenes/formation.tscn"
const SCENE_LOGIN := "res://scenes/login_rewards.tscn"
const SCENE_ACTIVITIES := "res://scenes/activities.tscn"
const SCENE_EVENTS := "res://scenes/events.tscn"
const SCENE_INVENTORY := "res://scenes/inventory.tscn"
const SCENE_CHARACTER_DETAIL := "res://scenes/character_detail.tscn"
const SCENE_TRAINING := "res://scenes/training.tscn"
const SCENE_CHARACTER := "res://scenes/character_detail.tscn"
const SCENE_PETS := "res://scenes/pets.tscn"
const SCENE_EQUIPMENT := "res://scenes/equipment.tscn"
const SCENE_SHOP := "res://scenes/shop.tscn"
const SCENE_SUPPORT_FORMATION := "res://scenes/support_formation.tscn"
const SCENE_BATTLE := "res://battle.tscn"

# ---- Bậc nhân vật: thứ tự từ cao xuống thấp ----
const TIER_ORDER := ["UR", "SP", "SSR"]
const TIER_RANK := {"UR": 3, "SP": 2, "SSR": 1}

# Kích thước ảnh theo bảng tham khảo, quy đổi theo Garp = 1.00 (~287.5 px).
const CHARACTER_ART_SCALE := {
	"chopper": 0.48,
	"zoro": 0.95, "reiju": 0.80, "ace": 0.80, "sabo": 0.80, "rayleigh": 0.80,
	"law": 0.80, "shanks": 0.90, "marco": 0.80, "teach": 0.80, "enel": 0.80,
	"sengoku": 1.00, "garp": 1.00, "aokiji": 1.00, "jinbei": 1.00, "kizaru": 1.00,
	"doflamingo": 1.00, "akainu": 1.00, "jozu": 1.00, "kuma": 1.00, "magellan": 1.00,
	"whitebeard": 1.12, "kaido": 1.12, "shirahoshi": 1.12,
	"mihawk": 1.00, "oden": 1.12, "dragon": 1.00, "big_mom": 1.15,
	"buggy": 0.90, "boa_hancock": 1.00, "mansherry": 0.72,
	"ivankov": 1.00, "vivi": 0.90,
}
const CHARACTER_ART_REFERENCE_HEIGHT := 287.5

# Tỉ lệ ra mỗi bậc (tổng = 1.0)
const TIER_RATES := {"UR": 0.02, "SP": 0.13, "SSR": 0.85}

# ---- Gacha ----
const PULL_COST_1 := 160
const PULL_COST_10 := 1500            # rẻ hơn 100 coin so với 10 lần đơn
const PITY_UR := 50                   # đủ 50 lượt không ra UR -> lượt thứ 50 chắc chắn UR
const TEN_PULL_MIN_TIER := "SP"       # lượt cuối của x10 ít nhất bậc này nếu chưa có
const MAX_STARS := 15
const MAX_CHARACTER_LEVEL := 100
const CHARACTER_LEVEL_UP_BASE_COST := 25
const CHARACTER_LEVEL_STAT_PER_STEP := {"hp": 220, "atk": 20, "mag": 20, "def": 14}

# Công thức chiến lực; tách riêng để tiện cân bằng mà không chạm chỉ số chiến đấu.
const CHARACTER_CP_CONFIG := {
	"defense_scale": 2000.0,
	"non_dps_role_multiplier": 0.9,
	"evasion_cap": 0.75,
	"crit_rate_cap": 1.0,
	"speed_scale": 200.0,
	"coefficient": 103.35,
	"exponent": 0.429,
}
# Bản sao cần để lên bậc sao kế tiếp, khóa theo số sao đích.
const STAR_COPY_COST := {2: 1, 3: 1, 4: 2, 5: 2, 6: 3, 7: 3, 8: 4, 9: 4, 10: 5, 11: 5, 12: 6, 13: 6, 14: 7, 15: 8}
const STAR_STAT_PER_STEP := {"hp": 650, "atk": 70, "mag": 70, "def": 45}

const CHARACTER_SHARD_COST := {"SSR": 90, "SP": 120, "UR": 150}
const SP_CHOICE_CHEST_IDS := ["teach", "shirahoshi", "magellan", "enel", "aokiji"]
const SPEND_EVENT_CYCLE_DAYS := 7
const SPEND_EVENT_MILESTONES := [
	{"threshold": 500, "bundle": {"items": {"bread": 4, "meat": 2, "jar_ticket": 1}}},
	{"threshold": 1000, "bundle": {"beri": 5000, "items": {"chest_sp": 1}, "random_shards": {"UR": 60}}},
	{"threshold": 1500, "bundle": {"items": {"equipment_chest_orange": 1, "feast": 1}, "random_shards": {"UR": 90}}},
	{"threshold": 2000, "bundle": {"items": {"chest_ssr": 1, "meat": 5}, "random_shards": {"UR": 120}}},
	{"threshold": 3000, "bundle": {"items": {"equipment_chest_red": 1}, "random_shards": {"UR": 180}, "choice_shards": 30}},
	{"threshold": 5000, "bundle": {"items": {"chest_ur": 1, "feast": 2, "meat": 10}, "random_shards": {"UR": 300}}},
	{"threshold": 8000, "bundle": {"items": {"equipment_chest_apex": 1, "chest_ur": 1, "feast": 3}}},
]

# Kinh tế ngoài trận. Beri là tiền nâng cấp; coin giữ cho triệu hồi/sự kiện.
const ENERGY_BASE_CAP := 80
const ENERGY_HARD_CAP_MULT := 2
const ENERGY_REGEN_SECONDS := 300
const ENERGY_CAMPAIGN_COST := 6
const ENERGY_DUNGEON_COST := 10
const ENERGY_PURCHASE_AMOUNT := 60
const ENERGY_PURCHASE_PRICES := [100, 150, 200, 250, 300]
const ENERGY_PURCHASES_PER_DAY := 5
const MAX_PLAYER_LEVEL := 60
const CAPTAIN_EXP_BASE := 30
const CAPTAIN_EXP_PER_LEVEL := 10
const CAPTAIN_LEVEL_BERI_REWARD := 100
const CHARACTER_LEVEL_BERI_BASE_COST := 25
const EQUIPMENT_MAX_ENHANCEMENT := 10
const EQUIPMENT_ENHANCEMENT_RATE := 0.06
const EQUIPMENT_ENHANCEMENT_BASE_COST := 150
const WEAPON_AWAKENING_MAX_LEVEL := 5
const WEAPON_AWAKENING_RATE := 0.04
const TALENT_MAX_LEVEL := 10
const TALENT_BASIC_RATE := 0.015
const TALENT_SPECIAL_PER_LEVEL := {"crit": 0.005, "crit_dmg": 0.02}
const TALENT_UPGRADE_BASE_COST := 300
const BREAKTHROUGH_RATE_PER_STEP := 0.03
const BREAKTHROUGH_STAGES := [
	{"label": "Chưa đột phá", "tier": ""},
	{"label": "Lục +1", "tier": "green"}, {"label": "Lục +2", "tier": "green"},
	{"label": "Lam", "tier": "blue"}, {"label": "Lam +1", "tier": "blue"}, {"label": "Lam +2", "tier": "blue"}, {"label": "Lam +3", "tier": "blue"},
	{"label": "Tím", "tier": "purple"}, {"label": "Tím +1", "tier": "purple"}, {"label": "Tím +2", "tier": "purple"}, {"label": "Tím +3", "tier": "purple"},
	{"label": "Cam", "tier": "orange"}, {"label": "Cam +1", "tier": "orange"}, {"label": "Cam +2", "tier": "orange"}, {"label": "Cam +3", "tier": "orange"},
	{"label": "Đỏ", "tier": "red"}, {"label": "Đỏ +1", "tier": "red"}, {"label": "Đỏ +2", "tier": "red"}, {"label": "Đỏ +3", "tier": "red"},
	{"label": "Cực phẩm", "tier": "apex"}, {"label": "Cực phẩm +1", "tier": "apex"}, {"label": "Cực phẩm +2", "tier": "apex"}, {"label": "Cực phẩm +3", "tier": "apex"},
]
const BREAKTHROUGH_STONE_BY_STAGE := {1: "green", 2: "green", 3: "green", 4: "green", 5: "green", 6: "green", 7: "green", 8: "green", 9: "green", 10: "green", 11: "blue", 12: "blue", 13: "blue", 14: "blue", 15: "blue", 16: "blue", 17: "blue", 18: "blue", 19: "blue", 20: "blue", 21: "purple", 22: "purple", 23: "purple", 24: "purple", 25: "purple", 26: "purple", 27: "purple", 28: "purple", 29: "purple", 30: "purple"}
const BREAKTHROUGH_TIER_CAPS := {"": 0, "green": 3, "blue": 7, "purple": 12, "orange": 17, "red": 21, "apex": 24}
const BREAKTHROUGH_STEP_COSTS := {"green": [10, 20, 30], "blue": [15, 30, 45, 60], "purple": [20, 40, 60, 80, 100]}
const BREAKTHROUGH_LEVEL_CAP := 100
const CHARACTER_TALENT_UNLOCK_LEVEL := 15
const RESONANCE_GROUPS := {
	"whitebeard_crew": {"name": "Băng Râu Trắng", "members": ["whitebeard", "marco", "ace", "jozu"], "tiers": {2: {"hp": 0.06}, 3: {"hp": 0.08, "def": 0.06}, 4: {"hp": 0.10, "def": 0.08}}},
	"marines": {"name": "Hải Quân", "members": ["garp", "sengoku", "aokiji", "kizaru", "akainu"], "tiers": {2: {"def": 0.06}, 3: {"def": 0.06, "atk": 0.05, "mag": 0.05}, 4: {"def": 0.08, "atk": 0.08, "mag": 0.08}}},
	"yonko": {"name": "Tứ Hoàng", "members": ["kaido", "shanks", "teach", "whitebeard"], "tiers": {2: {"atk": 0.05, "mag": 0.05}, 3: {"atk": 0.08, "mag": 0.08, "crit_dmg": 0.10}, 4: {"atk": 0.12, "mag": 0.12, "crit_dmg": 0.20}}},
	"warlords": {"name": "Thất Vũ Hải", "members": ["jinbei", "law", "doflamingo", "kuma", "teach"], "tiers": {2: {"hp": 0.05}, 3: {"hp": 0.06, "atk": 0.05, "mag": 0.05}, 4: {"hp": 0.08, "atk": 0.08, "mag": 0.08}}},
	"straw_hat": {"name": "Mũ Rơm", "members": ["zoro", "chopper", "jinbei"], "max_tier": 3, "tiers": {2: {"atk": 0.05, "mag": 0.05}, 3: {"atk": 0.08, "mag": 0.08, "hp": 0.08}}},
	"revolutionary": {"name": "Quân Cách Mạng", "members": ["sabo", "kuma"], "max_tier": 2, "tiers": {2: {"atk": 0.06, "mag": 0.06, "crit": 0.05}}},
	"logia": {"name": "Logia", "members": ["ace", "sabo", "aokiji", "kizaru", "akainu", "enel", "teach"], "tiers": {2: {"mag": 0.04}, 3: {"mag": 0.06, "hp": 0.04}, 4: {"mag": 0.10, "hp": 0.06}}},
	"zoan": {"name": "Zoan", "members": ["kaido", "chopper", "marco", "sengoku"], "tiers": {2: {"hp": 0.05}, 3: {"hp": 0.08, "atk": 0.04}, 4: {"hp": 0.12, "atk": 0.06}}},
	"paramecia": {"name": "Paramecia", "members": ["whitebeard", "jozu", "doflamingo", "law", "magellan", "kuma"], "tiers": {2: {"atk": 0.04, "mag": 0.04}, 3: {"atk": 0.06, "mag": 0.06, "crit": 0.03}, 4: {"atk": 0.09, "mag": 0.09, "crit": 0.05}}},
	"martial": {"name": "Võ thuật", "members": ["zoro", "shanks", "garp", "rayleigh", "jinbei", "reiju", "shirahoshi"], "tiers": {2: {"atk": 0.05}, 3: {"atk": 0.08, "crit_dmg": 0.10}, 4: {"atk": 0.12, "crit": 0.05, "crit_dmg": 0.15}}},
}
const DEVIL_FRUITS := {
	"mera_mera": {"name": "Mera Mera no Mi", "description": "Lửa bùng mạnh, tăng ATK và MAG.", "stats": {"atk": 0.04, "mag": 0.04, "crit_dmg": 0.05}},
	"goro_goro": {"name": "Goro Goro no Mi", "description": "Lôi điện tăng MAG, tốc độ và chính xác.", "stats": {"mag": 0.08, "spd": 5, "accuracy": 0.03}},
	"hie_hie": {"name": "Hie Hie no Mi", "description": "Băng giá tăng HP, DEF và kháng hiệu ứng.", "stats": {"hp": 0.05, "def": 0.05, "effect_res": 0.04}},
	"suna_suna": {"name": "Suna Suna no Mi", "description": "Cát chuyển động linh hoạt, tăng né tránh và DEF.", "stats": {"def": 0.04, "evasion": 0.04, "accuracy": 0.02}},
	"yami_yami": {"name": "Yami Yami no Mi", "description": "Bóng tối khuếch đại MAG và sát thương chí mạng.", "stats": {"mag": 0.06, "crit": 0.025, "crit_dmg": 0.08}},
	"tori_tori_phoenix": {"name": "Tori Tori no Mi · Phượng hoàng", "description": "Ngọn lửa hồi sinh tăng HP và hiệu quả hồi phục.", "stats": {"hp": 0.06, "mag": 0.04, "effect_res": 0.03}},
}
const ACTIVITY_DAILY_LIMITS := {"trial": 3, "boss": 1}
const ACTIVITY_BERI_REWARDS := {"trial": 1500, "boss": 4000}
const WEEKDAY_DUNGEON_BERI_REWARD := 1500
const JAR_DAILY_FREE_SHAKES := 1
const JAR_PAID_SHAKE_COST := 30
const JAR_DAILY_PAID_LIMIT := 10
const JAR_PITY_CHEST := 30
const JAR_PRIZES := [
	{"weight": 3000, "bundle": {"beri": 1000}},
	{"weight": 2200, "bundle": {"items": {"bread": 2}}},
	{"weight": 1500, "bundle": {"items": {"meat": 1}}},
	{"weight": 1200, "bundle": {"coins": 50}},
	{"weight": 800, "bundle": {"beri": 5000}},
	{"weight": 600, "bundle": {"items": {"equipment_chest": 1}}},
	{"weight": 400, "bundle": {"random_shards": {"SP": 10}}},
	{"weight": 200, "bundle": {"items": {"chest_ssr": 1}}},
	{"weight": 80, "bundle": {"items": {"chest_sp": 1}}},
	{"weight": 20, "bundle": {"items": {"chest_ur": 1}}},
]
const LOGIN_MILESTONES := {
	7: {"items": {"meat": 3}, "beri": 3000},
	21: {"choice_shards": 30},
	30: {"items": {"chest_sp": 1}},
}
const DAILY_QUESTS := [
	{"id": "daily_win_1", "event": "win", "target": 1, "bundle": {"coins": 30, "beri": 1000}, "points": 10},
	{"id": "daily_win_3", "event": "win", "target": 3, "bundle": {"coins": 80, "items": {"bread": 2}}, "points": 20},
	{"id": "daily_trial_1", "event": "trial_win", "target": 1, "bundle": {"coins": 40, "beri": 1500}, "points": 20},
	{"id": "daily_pull_1", "event": "pull", "target": 1, "bundle": {"coins": 50}, "points": 20},
	{"id": "daily_level_1", "event": "level_up", "target": 1, "bundle": {"coins": 50, "items": {"meat": 1}}, "points": 10},
]
const ACTIVITY_POINT_MILESTONES := [
	{"points": 30, "bundle": {"coins": 50, "items": {"bread": 3}}},
	{"points": 60, "bundle": {"coins": 50, "beri": 2000, "items": {"jar_ticket": 1}}},
	{"points": 80, "bundle": {"coins": 50, "items": {"meat": 2, "equipment_chest": 1}}},
]
const CAPTAIN_FEATURE_UNLOCKS := {
	1: ["campaign", "gacha", "formation"],
	3: ["quests", "login"],
	5: ["trial", "jar"],
	8: ["equipment"],
	10: ["pets", "shop"],
	12: ["weekday_dungeon"],
	20: ["boss"],
}
const CAPTAIN_LEVEL_MILESTONES := {
	10: {"items": {"chest_ssr": 1}},
	20: {"choice_shards": 20},
	30: {"items": {"chest_sp": 1}},
	40: {"choice_shards": 30},
	50: {"items": {"chest_sp": 1}},
	60: {"items": {"chest_ur": 1}},
}
const WEEKDAY_DUNGEON_SHARDS := {
	1: ["zoro", "chopper"], 2: ["ace", "sabo"], 3: ["jinbei", "reiju"],
	4: ["shanks", "marco"], 5: ["kaido", "law"],
}
const WEEKDAY_DUNGEON_TALENT_STONES := {1: ["basic"], 2: ["special"], 3: ["basic"], 4: ["special"], 5: ["basic"], 6: ["special"], 0: ["basic", "special"]}
const ITEMS := {
	"bread": {"name": "Bánh mì", "description": "Dùng để hồi 20 năng lượng.", "energy": 20, "icon": "res://assets/items/banh_mi.png"},
	"meat": {"name": "Thịt", "description": "Dùng để hồi 50 năng lượng.", "energy": 50, "icon": "res://assets/items/thit.png"},
	"feast": {"name": "Bữa tiệc hải tặc", "description": "Bữa tiệc lớn hồi 120 năng lượng.", "energy": 120, "icon": "res://assets/items/tiec_hai_tac.png"},
	"jar_ticket": {"name": "Vé lắc hũ", "description": "Dùng cho một lượt lắc hũ kho báu.", "icon": "res://assets/items/ve_hu.png"},
	"equipment_chest": {"name": "Rương trang bị", "kind": "equipment_chest"},
	"equipment_chest_orange": {"name": "Rương trang bị Cam", "description": "Rương trang bị phẩm Cam.", "kind": "equipment_chest_rarity", "rarity": "orange", "icon": "res://assets/items/trang_bi_cam.png"},
	"equipment_chest_red": {"name": "Rương trang bị Đỏ", "description": "Rương trang bị phẩm Đỏ.", "kind": "equipment_chest_rarity", "rarity": "red", "icon": "res://assets/items/trang_bi_do.png"},
	"equipment_chest_apex": {"name": "Rương trang bị Cực phẩm", "description": "Rương trang bị phẩm Cực phẩm.", "kind": "equipment_chest_rarity", "rarity": "apex", "icon": "res://assets/items/trang_bi_cuc_pham.png"},
	"chest_ssr": {"name": "Rương tướng SSR", "description": "Mở để nhận ngẫu nhiên một nhân vật bậc SSR.", "kind": "character_chest", "tier": "SSR", "icon": "res://assets/items/ruong_ssr.png"},
	"chest_sp": {"name": "Rương tướng SP", "description": "Mở để nhận ngẫu nhiên một nhân vật bậc SP.", "kind": "character_chest", "tier": "SP", "icon": "res://assets/items/ruong_sp.png"},
	"chest_ur": {"name": "Rương tướng UR", "description": "Mở để nhận ngẫu nhiên một nhân vật bậc UR.", "kind": "character_chest", "tier": "UR", "icon": "res://assets/items/ruong_ur.png"},
	"sp_choice_shards": {"name": "Mảnh SP chỉ định", "kind": "choice_shards", "tier": "SP"},
	"devil_fruit_chest": {"name": "Rương trái ác quỷ", "kind": "devil_fruit_chest"},
	"weapon_awakening_stone": {"name": "Đá thức tỉnh vũ khí"},
	"gem_pickaxe": {"name": "Cuốc khai ngọc", "description": "Dùng để mở thêm ô ngọc trên trang bị."},
	"breakthrough_stone_green": {"name": "Đá đột phá Lục", "kind": "breakthrough_stone", "tier": "green"},
	"breakthrough_stone_blue": {"name": "Đá đột phá Lam", "kind": "breakthrough_stone", "tier": "blue"},
	"breakthrough_stone_purple": {"name": "Đá đột phá Tím", "kind": "breakthrough_stone", "tier": "purple"},
	"breakthrough_stone_orange": {"name": "Đá đột phá Cam", "kind": "breakthrough_stone", "tier": "orange"},
	"breakthrough_stone_red": {"name": "Đá đột phá Đỏ", "kind": "breakthrough_stone", "tier": "red"},
	"breakthrough_stone_apex": {"name": "Đá đột phá Cực phẩm", "kind": "breakthrough_stone", "tier": "apex"},
	"talent_stone_green": {"name": "Đá thiên phú thường · Lục"}, "talent_stone_blue": {"name": "Đá thiên phú thường · Lam"},
	"talent_stone_purple": {"name": "Đá thiên phú thường · Tím"}, "talent_stone_orange": {"name": "Đá thiên phú thường · Cam"},
	"talent_stone_red": {"name": "Đá thiên phú thường · Đỏ"}, "talent_stone_apex": {"name": "Đá thiên phú thường · Cực phẩm"},
	"talent_rare_stone_green": {"name": "Đá thiên phú hiếm · Lục"}, "talent_rare_stone_blue": {"name": "Đá thiên phú hiếm · Lam"},
	"talent_rare_stone_purple": {"name": "Đá thiên phú hiếm · Tím"}, "talent_rare_stone_orange": {"name": "Đá thiên phú hiếm · Cam"},
	"talent_rare_stone_red": {"name": "Đá thiên phú hiếm · Đỏ"}, "talent_rare_stone_apex": {"name": "Đá thiên phú hiếm · Cực phẩm"},
}

# Trang bị có 4 ô chỉ số chính và 2 ô phụ dành cho bộ trang bị cao phẩm chất.
const EQUIPMENT_SLOTS := ["Vũ khí", "Mũ", "Giáp", "Giày", "Nhẫn", "Dây chuyền"]
const EQUIPMENT_RARITY_ORDER := ["green", "blue", "purple", "orange", "red", "apex"]
const EQUIPMENT_RARITY_NAMES := {"green": "Xanh lục", "blue": "Xanh lam", "purple": "Tím", "orange": "Cam", "red": "Đỏ", "apex": "Cực phẩm", "legacy": "Trang bị cũ"}
const EQUIPMENT_RARITY_COLORS := {"green": "49d870", "blue": "45a8ff", "purple": "b16cff", "orange": "ff9a36", "red": "ff5265", "apex": "ffe27a", "legacy": "aab2c5"}

# bonuses dùng mốc món đã mặc, ví dụ {3: {"spd": 8, "crit": 0.04}}.
# Các mốc cộng dồn; hiện tại chỉ có set Xanh lục/Xanh lam/Tím từ bảng ảnh.
# Khung này hỗ trợ khai báo mốc 3/4/5 cho các set Cam/Đỏ/Cực phẩm khi có thông số cân bằng.
const EQUIPMENT_SETS := {
	"green_rookie": {"name": "Hải Tặc Tập Sự", "rarity": "green", "piece_count": 4, "bonuses": {}},
	"blue_hunter": {"name": "Thợ Săn Hải Lưu", "rarity": "blue", "piece_count": 4, "bonuses": {}},
	"purple_thunder": {"name": "Lôi Vân", "rarity": "purple", "piece_count": 4, "bonuses": {}},
	"purple_volcano": {"name": "Hỏa Sơn", "rarity": "purple", "piece_count": 4, "bonuses": {}},
}
const EQUIPMENT := {
	"rookie_cutlass": {"name": "Dao Găm Cướp Biển", "slot": "Vũ khí", "rarity": "green", "set_id": "green_rookie", "icon": "res://assets/equipment/01_dao_gam_cuop_bien.png", "stats": {"atk": 16}},
	"rookie_sailor_hat": {"name": "Mũ Vải Buồm Cũ", "slot": "Mũ", "rarity": "green", "set_id": "green_rookie", "icon": "res://assets/equipment/02_mu_vai_buom_cu.png", "stats": {"hp": 110}},
	"rookie_leather_coat": {"name": "Áo Da Thủy Thủ", "slot": "Giáp", "rarity": "green", "set_id": "green_rookie", "icon": "res://assets/equipment/09_ao_da_thuy_thu.png", "stats": {"def": 12}},
	"rookie_deck_boots": {"name": "Ủng Boong Tàu", "slot": "Giày", "rarity": "green", "set_id": "green_rookie", "icon": "res://assets/equipment/10_ung_boong_tau.png", "stats": {"mag": 12}},
	"blue_hail_sword": {"name": "Kiếm Hải Lưu", "slot": "Vũ khí", "rarity": "blue", "set_id": "blue_hunter", "icon": "res://assets/equipment/03_kiem_hai_luu.png", "stats": {"atk": 31}},
	"blue_storm_hat": {"name": "Mũ Chắn Bão", "slot": "Mũ", "rarity": "blue", "set_id": "blue_hunter", "icon": "res://assets/equipment/04_mu_chan_bao.png", "stats": {"hp": 220}},
	"blue_swordfish_armor": {"name": "Giáp Vảy Cá Kiếm", "slot": "Giáp", "rarity": "blue", "set_id": "blue_hunter", "icon": "res://assets/equipment/11_giap_vay_ca_kiem.png", "stats": {"def": 24}},
	"blue_sea_boots": {"name": "Ủng Gió Biển", "slot": "Giày", "rarity": "blue", "set_id": "blue_hunter", "icon": "res://assets/equipment/12_ung_gio_bien.png", "stats": {"mag": 25}},
	"thunder_sword": {"name": "Kiếm Lôi Điện", "slot": "Vũ khí", "rarity": "purple", "set_id": "purple_thunder", "icon": "res://assets/equipment/05_kiem_loi_dien.png", "stats": {"atk": 52}},
	"thunder_hat": {"name": "Mũ Thiên Lôi", "slot": "Mũ", "rarity": "purple", "set_id": "purple_thunder", "icon": "res://assets/equipment/06_mu_thien_loi.png", "stats": {"hp": 360}},
	"thunder_armor": {"name": "Giáp Bão Tố", "slot": "Giáp", "rarity": "purple", "set_id": "purple_thunder", "icon": "res://assets/equipment/13_giap_bao_to.png", "stats": {"def": 38}},
	"thunder_boots": {"name": "Ủng Lôi Ảnh", "slot": "Giày", "rarity": "purple", "set_id": "purple_thunder", "icon": "res://assets/equipment/14_ung_loi_anh.png", "stats": {"mag": 58}},
	"volcano_blade": {"name": "Dao Hỏa Ngục", "slot": "Vũ khí", "rarity": "purple", "set_id": "purple_volcano", "icon": "res://assets/equipment/07_dao_hoa_nguc.png", "stats": {"atk": 60}},
	"volcano_hat": {"name": "Mũ Hỏa Sơn", "slot": "Mũ", "rarity": "purple", "set_id": "purple_volcano", "icon": "res://assets/equipment/08_mu_hoa_son.png", "stats": {"hp": 330}},
	"volcano_armor": {"name": "Giáp Dung Nham", "slot": "Giáp", "rarity": "purple", "set_id": "purple_volcano", "icon": "res://assets/equipment/15_giap_dung_nham.png", "stats": {"def": 44}},
	"volcano_boots": {"name": "Ủng Hỏa Diệm", "slot": "Giày", "rarity": "purple", "set_id": "purple_volcano", "icon": "res://assets/equipment/16_ung_hoa_diem.png", "stats": {"mag": 50}},
	# Giữ trang bị cũ để save hiện tại không mất chỉ số; không bán mới trong cửa hàng.
	"iron_blade": {"name": "Kiếm thép (cũ)", "slot": "Vũ khí", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 0, "atk": 180, "mag": 0, "def": 25}},
	"storm_staff": {"name": "Trượng giông (cũ)", "slot": "Vũ khí", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 0, "atk": 0, "mag": 180, "def": 25}},
	"guardian_vest": {"name": "Giáp hộ vệ (cũ)", "slot": "Giáp", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 900, "atk": 0, "mag": 0, "def": 90}},
	"captain_coat": {"name": "Áo thuyền trưởng (cũ)", "slot": "Giáp", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 550, "atk": 80, "mag": 80, "def": 45}},
	"ruby_charm": {"name": "Bùa hồng ngọc (cũ)", "slot": "Nhẫn", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 250, "atk": 90, "mag": 90, "def": 0}},
	"tide_charm": {"name": "Bùa thủy triều (cũ)", "slot": "Dây chuyền", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 600, "atk": 0, "mag": 0, "def": 60}},
	"swift_boots": {"name": "Giày lướt sóng (cũ)", "slot": "Giày", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 200, "atk": 60, "mag": 60, "def": 20}},
	"anchor_boots": {"name": "Ủng mỏ neo (cũ)", "slot": "Giày", "rarity": "legacy", "legacy": true, "set_id": "", "stats": {"hp": 500, "atk": 0, "mag": 0, "def": 70}},
}
const TREASURE_SLOTS := ["Bảo vật"]
const TREASURES := {
	"eternal_compass": {"name": "La bàn vĩnh cửu", "stats": {"hp": 500, "atk": 0, "mag": 0, "def": 45}},
	"phoenix_feather": {"name": "Lông phượng hoàng", "stats": {"hp": 300, "atk": 0, "mag": 130, "def": 0}},
	"conqueror_medal": {"name": "Huy chương Bá Vương", "stats": {"hp": 0, "atk": 130, "mag": 0, "def": 20}},
	"sea_prism": {"name": "Thạch biển sâu", "stats": {"hp": 250, "atk": 0, "mag": 80, "def": 35}},
	"ancient_map": {"name": "Bản đồ cổ đại", "stats": {"hp": 0, "atk": 70, "mag": 70, "def": 0}},
}
const GEM_LEVELS := 10
const GEMS := {
	"atk_crystal": {"name": "Ngọc ATK Pha Lê", "stat": "atk", "mode": "flat", "per_level": 25, "color": "ff9a32", "shape": "◆", "label": "ATK + cố định"},
	"atk_hex": {"name": "Ngọc ATK Lục Giác", "stat": "atk", "mode": "percent", "per_level": 0.012, "color": "ff9a32", "shape": "⬡", "label": "ATK +%"},
	"mag_crystal": {"name": "Ngọc MAG Pha Lê", "stat": "mag", "mode": "flat", "per_level": 25, "color": "b879ff", "shape": "◆", "label": "MAG + cố định"},
	"mag_hex": {"name": "Ngọc MAG Lục Giác", "stat": "mag", "mode": "percent", "per_level": 0.012, "color": "b879ff", "shape": "⬡", "label": "MAG +%"},
	"def_crystal": {"name": "Ngọc DEF Pha Lê", "stat": "def", "mode": "flat", "per_level": 18, "color": "59c978", "shape": "◆", "label": "DEF + cố định"},
	"def_hex": {"name": "Ngọc DEF Lục Giác", "stat": "def", "mode": "percent", "per_level": 0.012, "color": "59c978", "shape": "⬡", "label": "DEF +%"},
	"hp_crystal": {"name": "Ngọc HP Pha Lê", "stat": "hp", "mode": "flat", "per_level": 260, "color": "ef4d59", "shape": "◆", "label": "HP + cố định"},
	"hp_hex": {"name": "Ngọc HP Lục Giác", "stat": "hp", "mode": "percent", "per_level": 0.012, "color": "ef4d59", "shape": "⬡", "label": "HP +%"},
	"crit_crystal": {"name": "Ngọc Crit Rate Pha Lê", "stat": "crit", "mode": "flat", "per_level": 0.006, "color": "aeb8c3", "shape": "◆", "label": "Crit Rate + điểm %"},
	"crit_hex": {"name": "Ngọc Crit Rate Lục Giác", "stat": "crit", "mode": "percent", "per_level": 0.04, "color": "aeb8c3", "shape": "⬡", "label": "Crit Rate +% tương đối"},
	"crit_dmg_crystal": {"name": "Ngọc Crit Damage Pha Lê", "stat": "crit_dmg", "mode": "flat", "per_level": 0.03, "color": "373b42", "shape": "◆", "label": "Crit Damage + điểm %"},
	"crit_dmg_hex": {"name": "Ngọc Crit Damage Lục Giác", "stat": "crit_dmg", "mode": "percent", "per_level": 0.03, "color": "373b42", "shape": "⬡", "label": "Crit Damage +% tương đối"},
}
const SUPPORT_SLOT_STATS := ["hp", "hp", "atk", "mag", "def", "def"]
const SUPPORT_STAT_RATE := 0.05
const SHOP_EQUIPMENT_PRICES := {
	"rookie_cutlass": 4000, "rookie_sailor_hat": 4000, "rookie_leather_coat": 4000, "rookie_deck_boots": 4000,
	"blue_hail_sword": 4600, "blue_storm_hat": 4600, "blue_swordfish_armor": 4600, "blue_sea_boots": 4600,
	"thunder_sword": 5200, "thunder_hat": 5200, "thunder_armor": 5200, "thunder_boots": 5200,
	"volcano_blade": 5200, "volcano_hat": 5200, "volcano_armor": 5200, "volcano_boots": 5200,
}
const SHOP_GEM_FLAT_PRICE := 1200
const SHOP_GEM_PERCENT_PRICE := 1800
const PET_MAX_LEVEL := 5
const PET_UPGRADE_COST := {1: 1200, 2: 2200, 3: 3600, 4: 5500}
const PETS := {
	"inuarashi": {"name": "Inuarashi", "tier": "SS", "role": "Công đơn mục tiêu · Bạo kích", "description": "Vua ban ngày của tộc Mink, thành viên Cửu Hồng Bao.", "per_level": {"atk": 45, "crit": 0.012}},
	"nekomamushi": {"name": "Nekomamushi", "tier": "SS", "role": "Sát thương diện rộng · Thiêu đốt", "description": "Vua ban đêm của tộc Mink, thành viên Cửu Hồng Bao.", "per_level": {"mag": 45, "crit_dmg": 0.02}},
	"bepo": {"name": "Bepo Nhỏ", "tier": "S", "role": "Cận chiến · Tăng tốc độ đánh", "description": "Hoa tiêu của băng Hải tặc Heart.", "per_level": {"atk": 18, "spd": 2}},
	"hattori": {"name": "Hattori", "tier": "S", "role": "Sát thủ · Xuyên giáp", "description": "Chú chim bồ câu luôn đi cùng Rob Lucci.", "per_level": {"atk": 18, "accuracy": 0.02}},
	"karoo": {"name": "Karoo", "tier": "A", "role": "Tăng tốc độ · Né tránh", "description": "Đội trưởng Đội Vịt Siêu Tốc, thú cưỡi thân thiết của Vivi.", "per_level": {"spd": 3, "evasion": 0.01}},
	"kung_fu_dugong": {"name": "Dugong Võ Sĩ", "tier": "A", "role": "Đỡ đòn · Tạo khiên bảo vệ", "description": "Bò biển biết võ thuật và từng nhận Luffy làm sư phụ.", "per_level": {"hp": 240, "def": 22}},
	"sky_fox_su": {"name": "Cáo Trời Su", "tier": "A", "role": "Hỗ trợ · Hồi phục HP", "description": "Cáo mây đặc trưng trên Đảo Trên Trời, thú cưng của Conis.", "per_level": {"hp": 140, "mag": 20}},
	"chouchou": {"name": "Chouchou", "tier": "B", "role": "Tăng phòng thủ · Kháng khống chế", "description": "Chú chó trung thành canh giữ cửa hàng của người chủ cũ.", "per_level": {"hp": 120, "def": 18, "effect_res": 0.01}},
	"papagu": {"name": "Papagu", "tier": "B", "role": "Hỗ trợ · Tăng tài nguyên rơi ra", "description": "Sao biển biết nói, nhà thiết kế thời trang và bạn của Camie.", "per_level": {"atk": 15}},
}
const BASE_STATS := {
	"zoro": {"hp": 10400, "atk": 1480, "mag": 260, "def": 500}, "marco": {"hp": 13500, "atk": 260, "mag": 1720, "def": 600},
	"chopper": {"hp": 8800, "atk": 180, "mag": 1180, "def": 380}, "reiju": {"hp": 8800, "atk": 200, "mag": 1220, "def": 400},
	"shanks": {"hp": 11500, "atk": 1700, "mag": 320, "def": 560}, "sabo": {"hp": 10000, "atk": 260, "mag": 1460, "def": 470},
	"jinbei": {"hp": 12400, "atk": 950, "mag": 200, "def": 640}, "ace": {"hp": 9800, "atk": 260, "mag": 1480, "def": 450},
	"kaido": {"hp": 15500, "atk": 1350, "mag": 260, "def": 760}, "aokiji": {"hp": 10400, "atk": 260, "mag": 1350, "def": 500},
	"enel": {"hp": 9400, "atk": 250, "mag": 1440, "def": 420}, "akainu": {"hp": 11200, "atk": 300, "mag": 1680, "def": 520},
	"doflamingo": {"hp": 8900, "atk": 210, "mag": 1240, "def": 410}, "garp": {"hp": 13200, "atk": 1560, "mag": 280, "def": 700},
	"jozu": {"hp": 12200, "atk": 900, "mag": 180, "def": 700}, "rayleigh": {"hp": 11600, "atk": 1640, "mag": 320, "def": 570},
	"kizaru": {"hp": 8800, "atk": 1240, "mag": 200, "def": 400}, "law": {"hp": 10200, "atk": 240, "mag": 1340, "def": 480},
	"sengoku": {"hp": 15000, "atk": 1250, "mag": 280, "def": 800}, "whitebeard": {"hp": 13800, "atk": 1480, "mag": 280, "def": 700},
	"shirahoshi": {"hp": 11000, "atk": 200, "mag": 1380, "def": 460}, "magellan": {"hp": 11200, "atk": 260, "mag": 1380, "def": 520},
	"kuma": {"hp": 12000, "atk": 1000, "mag": 200, "def": 600}, "teach": {"hp": 10200, "atk": 260, "mag": 1480, "def": 480},
	# Base-level starting stats for the nine new characters; tuned to the existing tier bands.
	"mansherry": {"hp": 12400, "atk": 200, "mag": 1600, "def": 560},
	"mihawk": {"hp": 12000, "atk": 1820, "mag": 320, "def": 590},
	"oden": {"hp": 13400, "atk": 1700, "mag": 320, "def": 660},
	"dragon": {"hp": 12800, "atk": 300, "mag": 1500, "def": 620},
	"big_mom": {"hp": 17200, "atk": 420, "mag": 1450, "def": 850},
	"buggy": {"hp": 11200, "atk": 1510, "mag": 300, "def": 520},
	"boa_hancock": {"hp": 9800, "atk": 220, "mag": 1470, "def": 450},
	"ivankov": {"hp": 10300, "atk": 280, "mag": 1430, "def": 490},
	"vivi": {"hp": 10100, "atk": 420, "mag": 1320, "def": 480},
}

# ---- Kinh tế khởi đầu & chiến đấu ----
const STARTING_COINS := 1600          # vừa đủ 1 lần x10
const STARTING_BERI := 10000
const STARTER_TEAM := ["chopper", "jinbei", "reiju", "zoro", "sabo", "ace"]
const TEAM_SIZE_MAX := 6

# ---- Điểm danh tích lũy (không cần liên tục), 30 ngày rồi lặp lại ----
const LOGIN_CYCLE := 30
const LOGIN_REWARDS := [
	100, 100, 150, 150, 200, 200, 500,      # ngày 1-7
	150, 150, 200, 200, 250, 250, 600,      # ngày 8-14
	200, 200, 250, 250, 300, 300, 800,      # ngày 15-21
	250, 250, 300, 300, 350, 350, 1000,     # ngày 22-28
	500, 2000,                              # ngày 29-30
]

# ---- Danh sách nhân vật: bậc + thông tin hiển thị ----
# Phân bậc dưới đây là GỢI Ý tạm, bạn đổi tùy ý.
const CHARACTERS := {
	"kaido":   {"name": "Kaido",   "tier": "UR",  "role": "Đỡ đòn / Chống chịu tăng dần", "cp_role": "Tank"},
	"shanks":  {"name": "Shanks",  "tier": "UR",  "role": "Sát thủ / Haki Bá Vương", "cp_role": "DPS"},
	"zoro":    {"name": "Zoro",    "tier": "SP",  "role": "Sát thủ / Kết liễu", "cp_role": "DPS"},
	"ace":     {"name": "Ace",     "tier": "SP",  "role": "Pháp sư / Thiêu đốt", "cp_role": "DPS"},
	"sabo":    {"name": "Sabo",    "tier": "SP",  "role": "Pháp sư / Phá giáp", "cp_role": "DPS"},
	"chopper": {"name": "Chopper · Monster Point", "tier": "SP", "role": "Hồi máu / Lá chắn", "cp_role": "Healer"},
	"jinbei":  {"name": "Jinbei",  "tier": "SSR", "role": "Đỡ đòn / Chia sẻ sát thương", "cp_role": "Tank"},
	"reiju":   {"name": "Reiju",   "tier": "SSR", "role": "Hỗ trợ / Kháng độc", "cp_role": "Healer"},
	"marco": {"name": "Marco", "tier": "UR", "tier_variant": "Tier 2", "role": "Hồi máu / Hộ vệ / Hồi sinh", "cp_role": "Healer"},
	"aokiji": {"name": "Aokiji", "tier": "SP", "role": "Pháp sư / Đóng băng", "cp_role": "DPS"},
	"enel": {"name": "Enel", "tier": "SP", "role": "Pháp sư / Điện giật / Choáng", "cp_role": "DPS"},
	"akainu": {"name": "Akainu", "tier": "UR", "role": "Pháp sư / Thiêu đốt / Kết liễu", "cp_role": "DPS"},
	"doflamingo": {"name": "Doflamingo", "tier": "SSR", "role": "Pháp sư / Chảy máu / Khống chế", "cp_role": "DPS"},
	"garp": {"name": "Garp", "tier": "UR", "role": "Đấu sĩ / Choáng / Phá giáp", "cp_role": "DPS"},
	"jozu": {"name": "Jozu", "tier": "SSR", "role": "Đỡ đòn / Phản sát thương", "cp_role": "Tank"},
	"rayleigh": {"name": "Rayleigh", "tier": "UR", "role": "Đấu sĩ / Phản đòn / Khống chế", "cp_role": "DPS"},
	"kizaru": {"name": "Kizaru", "tier": "SP", "role": "Sát thủ / Đánh hàng sau", "cp_role": "DPS"},
	"law": {"name": "Law", "tier": "SP", "role": "Hỗ trợ / Giải khống chế / Tạo khiên", "cp_role": "Healer"},
	"sengoku": {"name": "Sengoku", "tier": "UR", "role": "Đỡ đòn / Tăng phòng thủ đội", "cp_role": "Tank"},
	"whitebeard": {"name": "Whitebeard", "tier": "UR", "role": "Đấu sĩ / Chấn động", "cp_role": "DPS"},
	"shirahoshi": {"name": "Shirahoshi", "tier": "UR", "tier_variant": "Tier 1", "role": "Hồi máu / Thanh tẩy khống chế", "cp_role": "Healer"},
	"magellan": {"name": "Magellan", "tier": "SP", "role": "Pháp sư / Độc / Chống hồi phục", "cp_role": "DPS"},
	"kuma": {"name": "Kuma", "tier": "SSR", "role": "Đỡ đòn / Hấp thụ sát thương", "cp_role": "Tank"},
	"teach": {"name": "Blackbeard", "tier": "SP", "role": "Pháp sư / Phá khiên", "cp_role": "DPS"},
	"mansherry": {"name": "Mansherry", "tier": "UR", "tier_variant": "Tier 2", "role": "Hồi máu / Giải khống chế / Hồi phục theo thời gian", "cp_role": "Healer"},
	"mihawk": {"name": "Mihawk", "tier": "UR", "tier_variant": "Tier 2", "role": "Đấu sĩ / Xuyên giáp / Phá khiên", "cp_role": "DPS"},
	"oden": {"name": "Oden", "tier": "UR", "tier_variant": "Tier 2", "role": "Đấu sĩ / Mạnh lên khi mất máu", "cp_role": "DPS"},
	"dragon": {"name": "Dragon", "tier": "UR", "tier_variant": "Tier 2", "role": "Hỗ trợ / Nạp nộ và tăng tốc", "cp_role": "Healer"},
	"big_mom": {"name": "Big Mom", "tier": "UR", "tier_variant": "Tier 2", "role": "Đỡ đòn / Hút sinh lực", "cp_role": "Tank"},
	"buggy": {"name": "Buggy", "tier": "UR", "tier_variant": "Tier 2", "role": "Đấu sĩ / Né tránh / Phản kích", "cp_role": "DPS"},
	"boa_hancock": {"name": "Boa Hancock", "tier": "SP", "role": "Pháp sư / Hóa đá", "cp_role": "DPS"},
	"ivankov": {"name": "Ivankov", "tier": "SP", "role": "Hồi máu / Giải khống chế / Tăng sức mạnh", "cp_role": "Healer"},
	"vivi": {"name": "Vivi", "tier": "SP", "role": "Hồi máu / Nạp nộ / Tăng tốc", "cp_role": "Healer"},
}

const SKILL_NAMES := {
	"zoro": ["Oni Giri", "Tatsu Maki", "Shishi Sonson", "Three Thousand Worlds"],
	"chopper": ["Hoof Roseo", "Injection Shot", "Guard Point", "Monster Point"],
	"reiju": ["Pink Hornet", "Antidote Mist", "Poison Mirror", "Vinsmoke Antidote Storm"],
	"shanks": ["Gryphon Slash", "Conqueror's Pressure", "Haki Flash", "Divine Departure"],
	"sabo": ["Dragon Claw Fist", "Hiken", "Dragon's Breath", "Flaming Dragon King"],
	"jinbei": ["Five Thousand Tile True Punch", "Vagabond Drill", "Shark Brick Fist", "Ocean Current Shoulder Throw"],
	"ace": ["Higan", "Hotarubi: Hidaruma", "Cross Fire", "Great Flame Commandment: Flame Emperor"],
	"kaido": ["Kanabo Smash", "Bolo Breath", "Dragon Scales", "Flame Dragon Torch"],
	"marco": ["Phoenix Brand", "Blue Bird", "Blue Flame Regeneration", "Phoenix Rebirth"],
	"aokiji": ["Ice Saber", "Ice Block: Partisan", "Ice Ball", "Ice Age"],
	"enel": ["30 Million Volt: Hino", "El Thor", "60 Million Volt: Jamboule", "200 Million Volt: Amaru"],
	"akainu": ["Magma Fist", "Inugami Guren", "Meigo", "Ryusei Kazan"],
	"doflamingo": ["Five Color Strings", "Parasite", "Overheat", "Divine String Execution"],
	"garp": ["Iron Fist Smash", "Meteor Fist Shower", "Blue Hole", "Galaxy Impact"],
	"jozu": ["Diamond Punch", "Brilliant Punk", "Diamond Bastion", "Glacier Toss"],
	"rayleigh": ["Sword of the Dark King", "Advanced Armament Haki", "Conqueror's Haki", "Dark King: Haki Severance"],
	"kizaru": ["Laser Beam", "Yata no Kagami", "Ama no Murakumo", "Yasakani no Magatama"],
	"law": ["Scalpel", "Shambles", "Injection Shot", "Gamma Knife & Curtain"],
	"sengoku": ["Palm Thrust", "Golden Guard", "Buddha's Judgment", "Infinite Shockwave"],
	"whitebeard": ["Murakumogiri Slash", "Gekishin", "Kabutowari", "Seaquake"],
	"shirahoshi": ["Tidal Blessing", "Ocean's Embrace", "Sea King's Roar", "Awakening of Poseidon"],
	"magellan": ["Hydra", "Venom Road", "Chloro Ball", "Venom Demon: Hydra's Wrath"],
	"kuma": ["Pad Cannon", "Tsuppari Pad Cannon", "Pain Extraction", "Ursus Shock"],
	"teach": ["Black Vortex", "Kurouzu", "Black Hole", "Gura Gura no Mi: Shima Yurashi"],
	"mansherry": ["Watering Can", "Dandelion Seeds", "Tears of Healing", "Garden of Hope"],
	"mihawk": ["Kokuto Yoru", "Yoru Slash", "Duelist's Focus", "Hawk Eye's Judgement"],
	"oden": ["Ame no Habakiri", "Enma Slash", "Nitoryu: Heaven and Hell", "Togen Totsuka"],
	"dragon": ["Wind Blade", "Gale Command", "Storm Wall", "Storm of the Revolution"],
	"big_mom": ["Napoleon Slash", "Soul Pocus", "Zeus: Thunder Bolt", "Prometheus: Heavenly Fire"],
	"buggy": ["Bara Bara Hands", "Bara Bara Festival", "Bara Bara Cannon", "Muggy Ball: Great Chaos"],
	"boa_hancock": ["Mero Mero Mellow", "Slave Arrow", "Perfume Femur", "Empress' Gaze"],
	"ivankov": ["Hell Wink", "Tension Hormone", "Emporio Recovery", "Tension Hormone Max"],
	"vivi": ["Peacock Slashers", "Carue Dash", "Rain Prayer", "Alabasta Peace Song"],
}

const SECONDARY_STATS := {
	"zoro": {"spd":110,"crit":0.17,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.06,"effect_res":0.10}, "marco":{"spd":106,"crit":0.05,"crit_dmg":1.30,"accuracy":0.10,"evasion":0.05,"effect_res":0.18}, "chopper":{"spd":104,"crit":0.05,"crit_dmg":1.30,"accuracy":0.08,"evasion":0.06,"effect_res":0.12}, "reiju":{"spd":100,"crit":0.12,"crit_dmg":1.40,"accuracy":0.12,"evasion":0.05,"effect_res":0.10},
	"shanks":{"spd":110,"crit":0.16,"crit_dmg":1.50,"accuracy":0.12,"evasion":0.06,"effect_res":0.14}, "sabo":{"spd":102,"crit":0.15,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.05,"effect_res":0.10}, "jinbei":{"spd":90,"crit":0.05,"crit_dmg":1.30,"accuracy":0.08,"evasion":0.02,"effect_res":0.15}, "ace":{"spd":106,"crit":0.16,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.06,"effect_res":0.10},
	"kaido":{"spd":96,"crit":0.10,"crit_dmg":1.40,"accuracy":0.08,"evasion":0.02,"effect_res":0.18}, "aokiji":{"spd":100,"crit":0.10,"crit_dmg":1.40,"accuracy":0.14,"evasion":0.05,"effect_res":0.14}, "enel":{"spd":113,"crit":0.14,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.08,"effect_res":0.10}, "akainu":{"spd":100,"crit":0.15,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.04,"effect_res":0.10},
	"doflamingo":{"spd":104,"crit":0.14,"crit_dmg":1.45,"accuracy":0.12,"evasion":0.06,"effect_res":0.10}, "garp":{"spd":98,"crit":0.12,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.03,"effect_res":0.14}, "jozu":{"spd":86,"crit":0.05,"crit_dmg":1.30,"accuracy":0.08,"evasion":0.01,"effect_res":0.14}, "rayleigh":{"spd":108,"crit":0.17,"crit_dmg":1.50,"accuracy":0.12,"evasion":0.05,"effect_res":0.12},
	"kizaru":{"spd":120,"crit":0.16,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.08,"effect_res":0.10}, "law":{"spd":108,"crit":0.08,"crit_dmg":1.30,"accuracy":0.10,"evasion":0.06,"effect_res":0.16}, "sengoku":{"spd":94,"crit":0.08,"crit_dmg":1.30,"accuracy":0.08,"evasion":0.02,"effect_res":0.16}, "whitebeard":{"spd":92,"crit":0.10,"crit_dmg":1.40,"accuracy":0.08,"evasion":0.02,"effect_res":0.15},
	"shirahoshi":{"spd":96,"crit":0.05,"crit_dmg":1.30,"accuracy":0.08,"evasion":0.04,"effect_res":0.16}, "magellan":{"spd":94,"crit":0.10,"crit_dmg":1.40,"accuracy":0.12,"evasion":0.03,"effect_res":0.18}, "kuma":{"spd":92,"crit":0.05,"crit_dmg":1.30,"accuracy":0.08,"evasion":0.03,"effect_res":0.16}, "teach":{"spd":97,"crit":0.14,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.04,"effect_res":0.12},
	"mansherry":{"spd":101,"crit":0.05,"crit_dmg":1.30,"accuracy":0.08,"evasion":0.06,"effect_res":0.20},
	"mihawk":{"spd":104,"crit":0.20,"crit_dmg":1.60,"accuracy":0.14,"evasion":0.05,"effect_res":0.12},
	"oden":{"spd":100,"crit":0.13,"crit_dmg":1.50,"accuracy":0.10,"evasion":0.04,"effect_res":0.12},
	"dragon":{"spd":110,"crit":0.05,"crit_dmg":1.30,"accuracy":0.12,"evasion":0.05,"effect_res":0.18},
	"big_mom":{"spd":88,"crit":0.08,"crit_dmg":1.40,"accuracy":0.10,"evasion":0.01,"effect_res":0.18},
	"buggy":{"spd":112,"crit":0.17,"crit_dmg":1.50,"accuracy":0.11,"evasion":0.12,"effect_res":0.08},
	"boa_hancock":{"spd":108,"crit":0.12,"crit_dmg":1.45,"accuracy":0.13,"evasion":0.06,"effect_res":0.10},
	"ivankov":{"spd":105,"crit":0.05,"crit_dmg":1.30,"accuracy":0.10,"evasion":0.05,"effect_res":0.14},
	"vivi":{"spd":108,"crit":0.07,"crit_dmg":1.35,"accuracy":0.10,"evasion":0.08,"effect_res":0.12},
}


func char_name(id: String) -> String:
	return String(CHARACTERS[id]["name"])


func char_tier(id: String) -> String:
	return String(CHARACTERS[id]["tier"])


func character_display_height(id: String) -> float:
	return CHARACTER_ART_REFERENCE_HEIGHT * float(CHARACTER_ART_SCALE.get(id, 1.0))


func star_bonus(stars: int) -> Dictionary:
	var steps: int = clampi(stars, 1, MAX_STARS) - 1
	var bonus: Dictionary = {}
	for stat in STAR_STAT_PER_STEP:
		bonus[stat] = int(STAR_STAT_PER_STEP[stat]) * steps
	return bonus


func equipment_ids_for_slot(slot: String) -> Array:
	var ids: Array = []
	for id in EQUIPMENT:
		if String(EQUIPMENT[id]["slot"]) == slot:
			ids.append(id)
	return ids


func equipment_set_name(item: Dictionary) -> String:
	var set_id := String(item.get("set_id", ""))
	return String(EQUIPMENT_SETS.get(set_id, {}).get("name", ""))


func ids_by_tier(tier: String) -> Array:
	var out: Array = []
	for id in CHARACTERS:
		if CHARACTERS[id]["tier"] == tier:
			out.append(id)
	return out


## Danh sách id sắp xếp: bậc cao trước, cùng bậc thì theo tên.
func sorted_ids() -> Array:
	var ids: Array = CHARACTERS.keys()
	ids.sort_custom(func(a, b):
		var ra: int = TIER_RANK[CHARACTERS[a]["tier"]]
		var rb: int = TIER_RANK[CHARACTERS[b]["tier"]]
		if ra != rb:
			return ra > rb
		return String(CHARACTERS[a]["name"]) < String(CHARACTERS[b]["name"]))
	return ids


func login_reward_for_day(day: int) -> int:
	return int(LOGIN_REWARDS[(day - 1) % LOGIN_CYCLE])
