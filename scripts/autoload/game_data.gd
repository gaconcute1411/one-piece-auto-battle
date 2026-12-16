extends Node
## Dữ liệu tĩnh của game (autoload: GameData).
## Muốn cân bằng kinh tế / tỉ lệ gacha / phần thưởng thì chỉ cần sửa file này.
## Dữ liệu nhân vật (chỉ số, kỹ năng, mô tả) nằm trong `res://data/characters/<id>.tres`.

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
const SCENE_BOUNTY := "res://scenes/bounty.tscn"
const SCENE_TOWER := "res://scenes/impel_down.tscn"
const SCENE_EXAM := "res://scenes/marine_exam.tscn"
const SCENE_SHIP := "res://scenes/ship.tscn"
const SCENE_LOG_POSE := "res://scenes/log_pose.tscn"
const SCENE_JOURNEY := "res://scenes/journey.tscn"
const SCENE_ARENA := "res://scenes/arena.tscn"
const SCENE_BATTLE := "res://battle.tscn"

# ---- Bậc nhân vật: thứ tự từ cao xuống thấp ----
const TIER_ORDER := ["UR", "SP", "SSR"]
const TIER_RANK := {"UR": 3, "SP": 2, "SSR": 1}

# Chiều cao chuẩn của ảnh nhân vật (Zoro = 1.00, ~230 px). Tỉ lệ riêng của
# từng nhân vật là `art_scale` trong file .tres của nhân vật đó.
const CHARACTER_ART_REFERENCE_HEIGHT := 230.0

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
const LEVEL_RATE_PER_STEP := {"hp": 0.0185, "atk": 0.015, "mag": 0.015, "def": 0.025}

# Sức tấn công = 80% chỉ số chính + 20% chỉ số còn lại (ATK/MAG); dùng chung cho trận đấu và lực chiến.
const ATTACK_MAIN_SHARE := 1.0 - ATTACK_OFF_SHARE
const ATTACK_OFF_SHARE := 0.2

# Công thức chiến lực; tách riêng để tiện cân bằng mà không chạm chỉ số chiến đấu.
const CHARACTER_CP_CONFIG := {
	"defense_scale": 2000.0,
	"non_dps_role_multiplier": 0.9,
	"evasion_cap": 0.75,
	"crit_rate_cap": 1.0,
	"speed_scale": 200.0,
	"coefficient": 0.8835,
	"exponent": 1.0,
	# Cuối game DEF đáng giá nhất, rồi tới HP: phần vượt mốc được cộng thẳng vào lực chiến.
	"late_def_start": 2000.0,
	"late_def_value": 10.0,
	"late_hp_start": 35000.0,
	"late_hp_value": 0.35,
}
# Bản sao cần để lên bậc sao kế tiếp, khóa theo số sao đích.
const STAR_COPY_COST := {2: 1, 3: 1, 4: 2, 5: 2, 6: 3, 7: 3, 8: 4, 9: 4, 10: 5, 11: 5, 12: 6, 13: 6, 14: 7, 15: 8}
const STAR_RATE_PER_STEP := {"hp": 0.055, "atk": 0.052, "mag": 0.052, "def": 0.080}

const CHARACTER_SHARD_COST := {"SSR": 90, "SP": 120, "UR": 150}
## Rương SP tự chọn và Mảnh SP chỉ định: chỉ để nhân vật bậc SP.
const SP_CHOICE_CHEST_IDS := ["katakuri", "law", "magellan", "enel", "aokiji"]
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
	"mera_mera": {"name": "Mera Mera no Mi", "icon": "res://assets/fruits/mera.png", "description": "Lửa bùng mạnh, tăng ATK và MAG.", "stats": {"atk": 0.04, "mag": 0.04, "crit_dmg": 0.05}},
	"goro_goro": {"name": "Goro Goro no Mi", "icon": "res://assets/fruits/goro.png", "description": "Lôi điện tăng MAG, tốc độ và chính xác.", "stats": {"mag": 0.08, "spd": 5, "accuracy": 0.03}},
	"hie_hie": {"name": "Hie Hie no Mi", "icon": "res://assets/fruits/hie.png", "description": "Băng giá tăng HP, DEF và kháng hiệu ứng.", "stats": {"hp": 0.05, "def": 0.05, "effect_res": 0.04}},
	"suna_suna": {"name": "Suna Suna no Mi", "icon": "res://assets/fruits/suna.png", "description": "Cát chuyển động linh hoạt, tăng né tránh và DEF.", "stats": {"def": 0.04, "evasion": 0.04, "accuracy": 0.02}},
	"yami_yami": {"name": "Yami Yami no Mi", "icon": "res://assets/fruits/yami.png", "description": "Bóng tối khuếch đại MAG và sát thương chí mạng.", "stats": {"mag": 0.06, "crit": 0.025, "crit_dmg": 0.08}},
	"tori_tori_phoenix": {"name": "Tori Tori no Mi · Phượng hoàng", "icon": "res://assets/fruits/tori.png", "description": "Ngọn lửa hồi sinh tăng HP và hiệu quả hồi phục.", "stats": {"hp": 0.06, "mag": 0.04, "effect_res": 0.03}},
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
	"equipment_chest": {"name": "Rương trang bị", "description": "Mở ra một trang bị ngẫu nhiên, mọi phẩm bậc.", "kind": "equipment_chest", "icon": "res://assets/items/ruong_trang_bi.png"},
	"equipment_chest_orange": {"name": "Rương trang bị Cam", "description": "Rương trang bị phẩm Cam.", "kind": "equipment_chest_rarity", "rarity": "orange", "icon": "res://assets/items/trang_bi_cam.png"},
	"equipment_chest_red": {"name": "Rương trang bị Đỏ", "description": "Rương trang bị phẩm Đỏ.", "kind": "equipment_chest_rarity", "rarity": "red", "icon": "res://assets/items/trang_bi_do.png"},
	"equipment_chest_apex": {"name": "Rương trang bị Cực phẩm", "description": "Rương trang bị phẩm Cực phẩm.", "kind": "equipment_chest_rarity", "rarity": "apex", "icon": "res://assets/items/trang_bi_cuc_pham.png"},
	"chest_ssr": {"name": "Rương tướng SSR", "description": "Mở để nhận ngẫu nhiên một nhân vật bậc SSR.", "kind": "character_chest", "tier": "SSR", "icon": "res://assets/items/ruong_ssr.png"},
	"chest_sp": {"name": "Rương tướng SP", "description": "Mở để nhận ngẫu nhiên một nhân vật bậc SP.", "kind": "character_chest", "tier": "SP", "icon": "res://assets/items/ruong_sp.png"},
	"chest_ur": {"name": "Rương tướng UR", "description": "Mở để nhận ngẫu nhiên một nhân vật bậc UR.", "kind": "character_chest", "tier": "UR", "icon": "res://assets/items/ruong_ur.png"},
	"sp_choice_shards": {"name": "Mảnh SP chỉ định", "description": "Đổi thành 1 mảnh của nhân vật SP bạn chọn.", "icon": "res://assets/items/manh_sp.png", "kind": "choice_shards", "tier": "SP"},
	"devil_fruit_chest": {"name": "Rương trái ác quỷ", "description": "Mở ra một trái ác quỷ ngẫu nhiên.", "kind": "devil_fruit_chest", "icon": "res://assets/items/ruong_trai_ac_quy.png"},
	"weapon_awakening_stone": {"name": "Đá thức tỉnh vũ khí", "description": "Nâng thức tỉnh vũ khí trong hồ sơ nhân vật.", "icon": "res://assets/items/da_thuc_tinh.png"},
	"gem_pickaxe": {"name": "Cuốc khai ngọc", "description": "Dùng để mở thêm ô ngọc trên trang bị.", "icon": "res://assets/items/cuoc_ngoc.png"},
	"wood": {"name": "Gỗ", "description": "Dùng để nâng cấp và nâng bậc sao cho tàu.", "icon": "res://assets/items/go.png"},
	"ship_blueprint": {"name": "Bản vẽ tàu", "description": "Mở thêm một chỗ thuyền viên trên tàu.", "icon": "res://assets/items/ban_ve_tau.png"},
	"event_badge": {"name": "Huy hiệu sự kiện", "description": "Kiếm từ Săn Boss Truy Nã và Thử Thách Tuần. Dùng đổi quà hiếm ở Chợ Sự Kiện.", "icon": "res://assets/items/ve_su_kien.png"},
	"breakthrough_stone_green": {"name": "Đá đột phá Lục", "description": "Đột phá nhân vật trong hồ sơ nhân vật.", "icon": "res://assets/items/dot_pha_green.png", "kind": "breakthrough_stone", "tier": "green"},
	"breakthrough_stone_blue": {"name": "Đá đột phá Lam", "description": "Đột phá nhân vật trong hồ sơ nhân vật.", "icon": "res://assets/items/dot_pha_blue.png", "kind": "breakthrough_stone", "tier": "blue"},
	"breakthrough_stone_purple": {"name": "Đá đột phá Tím", "description": "Đột phá nhân vật trong hồ sơ nhân vật.", "icon": "res://assets/items/dot_pha_purple.png", "kind": "breakthrough_stone", "tier": "purple"},
	"breakthrough_stone_orange": {"name": "Đá đột phá Cam", "description": "Đột phá nhân vật trong hồ sơ nhân vật.", "icon": "res://assets/items/dot_pha_orange.png", "kind": "breakthrough_stone", "tier": "orange"},
	"breakthrough_stone_red": {"name": "Đá đột phá Đỏ", "description": "Đột phá nhân vật trong hồ sơ nhân vật.", "icon": "res://assets/items/dot_pha_red.png", "kind": "breakthrough_stone", "tier": "red"},
	"breakthrough_stone_apex": {"name": "Đá đột phá Cực phẩm", "description": "Đột phá nhân vật trong hồ sơ nhân vật.", "icon": "res://assets/items/dot_pha_apex.png", "kind": "breakthrough_stone", "tier": "apex"},
	"talent_stone_green": {"name": "Đá thiên phú thường · Lục", "description": "Nâng thiên phú thường trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_green.png"}, "talent_stone_blue": {"name": "Đá thiên phú thường · Lam", "description": "Nâng thiên phú thường trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_blue.png"},
	"talent_stone_purple": {"name": "Đá thiên phú thường · Tím", "description": "Nâng thiên phú thường trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_purple.png"}, "talent_stone_orange": {"name": "Đá thiên phú thường · Cam", "description": "Nâng thiên phú thường trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_orange.png"},
	"talent_stone_red": {"name": "Đá thiên phú thường · Đỏ", "description": "Nâng thiên phú thường trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_red.png"}, "talent_stone_apex": {"name": "Đá thiên phú thường · Cực phẩm", "description": "Nâng thiên phú thường trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_apex.png"},
	"talent_rare_stone_green": {"name": "Đá thiên phú hiếm · Lục", "description": "Nâng thiên phú hiếm trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_hiem_green.png"}, "talent_rare_stone_blue": {"name": "Đá thiên phú hiếm · Lam", "description": "Nâng thiên phú hiếm trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_hiem_blue.png"},
	"talent_rare_stone_purple": {"name": "Đá thiên phú hiếm · Tím", "description": "Nâng thiên phú hiếm trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_hiem_purple.png"}, "talent_rare_stone_orange": {"name": "Đá thiên phú hiếm · Cam", "description": "Nâng thiên phú hiếm trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_hiem_orange.png"},
	"talent_rare_stone_red": {"name": "Đá thiên phú hiếm · Đỏ", "description": "Nâng thiên phú hiếm trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_hiem_red.png"}, "talent_rare_stone_apex": {"name": "Đá thiên phú hiếm · Cực phẩm", "description": "Nâng thiên phú hiếm trong hồ sơ nhân vật.", "icon": "res://assets/items/thien_phu_hiem_apex.png"},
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
	"eternal_compass": {"name": "La bàn vĩnh cửu", "icon": "res://assets/treasures/eternal_compass.png", "stats": {"hp": 500, "atk": 0, "mag": 0, "def": 45}},
	"phoenix_feather": {"name": "Lông phượng hoàng", "icon": "res://assets/treasures/phoenix_feather.png", "stats": {"hp": 300, "atk": 0, "mag": 130, "def": 0}},
	"conqueror_medal": {"name": "Huy chương Bá Vương", "icon": "res://assets/treasures/conqueror_medal.png", "stats": {"hp": 0, "atk": 130, "mag": 0, "def": 20}},
	"sea_prism": {"name": "Thạch biển sâu", "icon": "res://assets/treasures/sea_prism.png", "stats": {"hp": 250, "atk": 0, "mag": 80, "def": 35}},
	"ancient_map": {"name": "Bản đồ cổ đại", "icon": "res://assets/treasures/ancient_map.png", "stats": {"hp": 0, "atk": 70, "mag": 70, "def": 0}},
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

# ---- Nhân vật ----
# Mỗi nhân vật là một file `res://data/characters/<id>.tres` (CharacterData).
# Danh sách dưới đây quyết định nhân vật nào có trong game và thứ tự hiển thị.
# Thêm nhân vật mới: tạo file .tres (nhân bản từ một nhân vật có sẵn) rồi thêm id vào đây.
const CHARACTER_IDS := [
	"kaido", "shanks", "zoro", "ace", "sabo", "chopper", "jinbei", "reiju",
	"marco", "aokiji", "enel", "akainu", "doflamingo", "garp", "jozu", "rayleigh",
	"kizaru", "law", "sengoku", "whitebeard", "shirahoshi", "magellan", "kuma", "teach",
	"mansherry", "mihawk", "oden", "dragon", "big_mom", "buggy", "boa_hancock", "ivankov", "vivi",
	"luffy_gear5", "roger", "xebec", "bullet", "shiki", "gaban", "sanji", "uta",
	"katakuri", "yamato", "kid", "beckman", "nami", "robin", "perona",
]
const CHARACTER_DATA_DIR := "res://data/characters"

## id -> CharacterData
var character_data: Dictionary = {}

# Các bảng dưới đây được dựng lại từ file .tres khi game khởi động, giữ nguyên
# tên và cấu trúc cũ để các màn hình khác không phải thay đổi. Chỉ đọc, đừng sửa
# trực tiếp: muốn đổi chỉ số hãy sửa file .tres của nhân vật.
## id -> {name, tier, role, cp_role, battle_role} (+ tier_variant nếu có)
var CHARACTERS: Dictionary = {}
## id -> {hp, atk, mag, def}
var BASE_STATS: Dictionary = {}
## id -> {spd, crit, crit_dmg, accuracy, evasion, effect_res}
var SECONDARY_STATS: Dictionary = {}
## id -> [tên đánh thường, tên S1, tên S2, tên Ultimate]
var SKILL_NAMES: Dictionary = {}


func _init() -> void:
	_load_characters()


func _load_characters() -> void:
	for id in CHARACTER_IDS:
		var path := "%s/%s.tres" % [CHARACTER_DATA_DIR, id]
		var data := load(path) as CharacterData
		if data == null:
			push_error("Không đọc được dữ liệu nhân vật: %s" % path)
			continue
		if data.id != id:
			push_error("%s: id trong file là '%s', phải là '%s'" % [path, data.id, id])
		for problem in data.validate():
			push_error("Dữ liệu nhân vật lỗi: %s" % problem)
		character_data[id] = data
		CHARACTERS[id] = {"name": data.display_name, "tier": data.tier, "role": data.role, "cp_role": data.cp_role, "battle_role": data.battle_role}
		if not data.tier_variant.is_empty():
			CHARACTERS[id]["tier_variant"] = data.tier_variant
		BASE_STATS[id] = {"hp": data.hp, "atk": data.atk, "mag": data.mag, "def": data.def}
		SECONDARY_STATS[id] = {
			"spd": data.spd, "crit": data.crit, "crit_dmg": data.crit_dmg,
			"accuracy": data.accuracy, "evasion": data.evasion, "effect_res": data.effect_res,
		}
		SKILL_NAMES[id] = data.skill_names()


func character(id: String) -> CharacterData:
	return character_data.get(id) as CharacterData



## Nhân vật dùng luật kỹ năng mới trong trận (xem CharacterData.new_rules).
func uses_new_rules(id: String) -> bool:
	var data := character(id)
	return data != null and data.new_rules


## Tên hiển thị vai trò chiến đấu của nhân vật (Tiên phong, Đấu sĩ, ...).
func battle_role_name(id: String) -> String:
	return String(CharacterData.BATTLE_ROLES.get(String(CHARACTERS.get(id, {}).get("battle_role", "")), ""))


func prefers_front_row(id: String) -> bool:
	return String(CHARACTERS.get(id, {}).get("battle_role", "")) in CharacterData.FRONT_ROLES


## Xếp đội hình tự động cho đội từ 4 người trở lên (đội địch, mô phỏng): trả về ô đứng của từng người
## theo đúng thứ tự trong `ids` (cho phép trùng id). Ô 3–5 là hàng trước, 0–2 là hàng sau.
## Tiên phong và Đấu sĩ đứng trước, người trâu nhất trước; hàng sau dư người hoặc không ai đứng trước được
## thì người trâu nhất còn lại lên hàng trước. Đội 1–3 người giữ nguyên ô 0..n-1 (một hàng).
func auto_formation(ids: Array) -> Array:
	var slots: Array = []
	for i in ids.size():
		slots.append(i)
	if ids.size() <= 3:
		return slots
	var toughness := func(index: int) -> float:
		var base: Dictionary = BASE_STATS.get(String(ids[index]), {})
		return float(base.get("hp", 0)) * (1.0 + float(base.get("def", 0)) / 1000.0)
	var by_toughness := func(a: int, b: int) -> bool: return toughness.call(a) > toughness.call(b)
	var front: Array = []
	var back: Array = []
	for i in mini(ids.size(), 6):
		(front if prefers_front_row(String(ids[i])) else back).append(i)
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


## Mô tả nội tại và kỹ năng để hiển thị (bản sao, sửa thoải mái).
func character_profile(id: String) -> Dictionary:
	var data := character(id)
	return data.profile.duplicate(true) if data != null else {}


## Thông số trận đấu của một nhân vật, ở dạng Dictionary mà battle.gd dùng.
## Trả về bản sao sâu nên trận đấu có thể sửa tùy ý mà không ảnh hưởng dữ liệu gốc.
func battle_definition(id: String) -> Dictionary:
	var data := character(id)
	if data == null:
		return {}
	return {
		"name": data.display_name,
		"hp": data.hp, "atk": data.atk, "mag": data.mag, "def": data.def,
		"spd": data.spd, "crit": data.crit, "crit_dmg": data.crit_dmg,
		"accuracy": data.accuracy, "evasion": data.evasion, "effect_res": data.effect_res,
		"main": data.main_stat(),
		"h": character_display_height(id),
		"color": data.battle_color, "faces_right": data.faces_right, "pixel": data.pixel,
		"skills": data.skills.duplicate(true),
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





func char_name(id: String) -> String:
	return String(CHARACTERS[id]["name"])


func char_tier(id: String) -> String:
	return String(CHARACTERS[id]["tier"])


func character_art_scale(id: String) -> float:
	var data := character(id)
	return data.art_scale if data != null else 1.0

func character_display_height(id: String) -> float:
	return CHARACTER_ART_REFERENCE_HEIGHT * character_art_scale(id)


func star_bonus(stars: int, id: String = "") -> Dictionary:
	var steps: int = clampi(stars, 1, MAX_STARS) - 1
	var bonus: Dictionary = {}
	var base: Dictionary = BASE_STATS.get(id, {})
	for stat in STAR_RATE_PER_STEP:
		var rate: float = float(STAR_RATE_PER_STEP[stat]) * steps
		bonus[stat] = int(round(float(base[stat]) * rate)) if base.has(stat) else 0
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
