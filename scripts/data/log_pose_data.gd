class_name LogPoseData
extends RefCounted
## Log Pose: viễn chinh 14 chặng (10 trận + 4 chặng nghỉ), máu giữ nguyên giữa các trận.
## File này chỉ chứa số liệu và bản đồ. Luật của một chuyến đi nằm ở LogPoseRun.
##
## Bản đồ, đội địch và cổ vật đều sinh từ "seed" của chuyến: tải lại game không đổi được kết quả.

const ROSTER_MAX := 12
const PAID_RUNS_PER_WEEK := 2
const BATTLES := 10
const RELIC_MAX := 5
const RELIC_CHOICES := 3

## Hồi sau mỗi trận thắng (tỉ lệ HP tối đa, chỉ người còn sống).
const HEAL_FOUGHT := 0.05
const HEAL_BENCH := 0.10

const REST_HEAL := 0.30
const REST_REVIVE := 0.40
const SKIP_RELIC_COINS := 20
const SHOP := {
	"heal": {"cost": 40, "pct": 0.15, "text": "Hồi 15% HP cho mọi người còn sống"},
	"revive": {"cost": 80, "pct": 0.25, "text": "Hồi sinh 1 người với 25% HP"},
	"relic": {"cost": 100, "text": "Chọn 1 trong 3 cổ vật"},
}

## power: hệ số chỉ số địch chuẩn của cấp (nhân thêm STEPS.power). ur: số tướng UR tối đa trong trận thường.
const TIERS := [
	{"name": "Tân Binh", "power": 0.60, "ur": 0, "color": "8fd694"},
	{"name": "Hải Tặc", "power": 0.95, "ur": 1, "color": "7fc4ff"},
	{"name": "Siêu Tân Tinh", "power": 1.40, "ur": 2, "color": "c79bff"},
	{"name": "Thất Vũ Hải", "power": 2.00, "ur": 3, "color": "ffb45c"},
	{"name": "Tứ Hoàng", "power": 2.80, "ur": 4, "color": "ff7a6b"},
]

## Các chặng theo thứ tự. "options": loại ô được chọn một. "power": so với sức mạnh chuẩn của cấp.
const STEPS := [
	{"options": ["battle"], "power": 0.75},
	{"options": ["battle"], "power": 0.80},
	{"options": ["treasure", "rest"]},
	{"options": ["battle", "elite"], "power": 0.85},
	{"options": ["battle", "elite"], "power": 0.90},
	{"options": ["shop", "event"]},
	{"options": ["miniboss"], "power": 1.05},
	{"options": ["battle"], "power": 0.95},
	{"options": ["battle", "elite"], "power": 1.00},
	{"options": ["event", "treasure"]},
	{"options": ["battle", "elite"], "power": 1.05},
	{"options": ["battle"], "power": 1.10},
	{"options": ["rest", "shop"]},
	{"options": ["boss"], "power": 1.25},
]
const ELITE_POWER := 1.15

const NODES := {
	"battle": {"name": "Trận thường", "icon": "res://assets/ui/stats/atk.png", "coins": 30, "about": "Đội địch tiêu chuẩn."},
	"elite": {"name": "Tinh anh", "icon": "res://assets/ui/stats/power.png", "coins": 50, "relic": true, "about": "Địch mạnh hơn 15%. Thắng được chọn 1 cổ vật."},
	"miniboss": {"name": "Boss phụ", "icon": "res://assets/items/huy_chuong_hai_quan.png", "coins": 80, "relic": true, "about": "Có luật riêng. Thắng được chọn 1 cổ vật và lưu mốc quay lại."},
	"boss": {"name": "Boss cuối", "icon": "res://assets/items/cup_vang.png", "coins": 0, "about": "Trận cuối của chuyến viễn chinh."},
	"rest": {"name": "Trạm nghỉ", "icon": "res://assets/items/banh_mi.png", "about": "Hồi máu, hồi sinh hoặc tìm cổ vật. Chọn một."},
	"treasure": {"name": "Kho báu", "icon": "res://assets/items/hu_kho_bau.png", "about": "Chọn 1 trong 3 cổ vật, không phải đánh."},
	"shop": {"name": "Thương nhân", "icon": "res://assets/items/tui_beri.png", "about": "Đổi xu viễn chinh lấy hồi máu, hồi sinh, cổ vật."},
	"event": {"name": "Sự kiện", "icon": "res://assets/items/xuc_xac.png", "about": "Một ngã rẽ bất ngờ, lựa chọn nào cũng có giá."},
}

## Khả năng mỗi trận có thời tiết đặc biệt (chia đều cho các loại trong BattleRules.WEATHERS).
const WEATHER_CHANCE := 0.30

const MINIBOSSES := [["buggy", "buggy_split"], ["doflamingo", "doflamingo_strings"], ["enel", "enel_thunder"], ["magellan", "magellan_venom"], ["sengoku", "sengoku_buddha"]]
const BOSSES := [["big_mom", "big_mom_soul"], ["akainu", "akainu_magma"], ["whitebeard", "whitebeard_quake"], ["kaido", "kaido_rage"], ["teach", "teach_darkness"]]

## Cổ vật chỉ có tác dụng trong chuyến đi. Khóa số được BattleRules đọc trực tiếp:
##   stats: nhân chỉ số gốc | add: cộng thẳng | energy: năng lượng đầu trận | heal, shield, basic_damage,
##   ult_damage: tăng theo tỉ lệ | taken: giảm sát thương | lifesteal: hút máu
##   after_win: hồi thêm sau trận thắng (LogPoseRun)
const RELICS := {
	"war_compass": {"name": "La Bàn Chiến Binh", "icon": "res://assets/treasures/eternal_compass.png", "text": "ATK +10%", "stats": {"atk": 0.10}},
	"ohara_book": {"name": "Hải Đồ Ohara", "icon": "res://assets/treasures/ancient_map.png", "text": "MAG +10%", "stats": {"mag": 0.10}},
	"seastone": {"name": "Hải Lâu Thạch", "icon": "res://assets/treasures/sea_prism.png", "text": "DEF +12%", "stats": {"def": 0.12}},
	"ocean_heart": {"name": "Trái Tim Đại Dương", "icon": "res://assets/items/da_hon.png", "text": "HP tối đa +15%", "stats": {"hp": 0.15}},
	"conqueror": {"name": "Huy Chương Chinh Phục", "icon": "res://assets/treasures/conqueror_medal.png", "text": "Tỉ lệ bạo kích +10%", "add": {"crit": 0.10}},
	"arena_cup": {"name": "Cúp Đấu Trường Corrida", "icon": "res://assets/items/cup_vang.png", "text": "Sát thương bạo kích +25%", "add": {"crit_dmg": 0.25}},
	"swift_sail": {"name": "Mô Hình Tàu Gió", "icon": "res://assets/ships/ship_2.png", "text": "Tốc độ +8%", "stats": {"spd": 0.08}},
	"bloodstone": {"name": "Huyết Thạch", "icon": "res://assets/items/dot_pha_red.png", "text": "Đòn kỹ năng hồi máu bằng 8% sát thương gây ra", "lifesteal": 0.08},
	"phoenix": {"name": "Lông Phượng Hoàng", "icon": "res://assets/treasures/phoenix_feather.png", "text": "Hồi máu trong trận +20%", "heal": 0.20},
	"guard_stone": {"name": "Vỏ Ốc Phòng Hộ", "icon": "res://assets/items/da_thuc_tinh.png", "text": "Lá Chắn nhận được +20%", "shield": 0.20},
	"will_flare": {"name": "Pháo Ý Chí", "icon": "res://assets/items/phao_hoa.png", "text": "Vào trận với +15 năng lượng", "energy": 15},
	"battle_plan": {"name": "Bản Đồ Chiến Thuật", "icon": "res://assets/items/ban_ve_tau.png", "text": "Đòn đánh thường +12% sát thương", "basic_damage": 0.12},
	"haoshoku": {"name": "Ngọc Bá Vương", "icon": "res://assets/items/thien_phu_hiem_purple.png", "text": "Tuyệt kỹ +15% sát thương", "ult_damage": 0.15},
	"captain_coat": {"name": "Huân Chương Hộ Vệ", "icon": "res://assets/items/huy_chuong_hai_quan.png", "text": "Sát thương đòn đánh nhận vào -10%", "taken": 0.10},
	"provisions": {"name": "Lương Thực Dự Trữ", "icon": "res://assets/items/tiec_hai_tac.png", "text": "Sau mỗi trận thắng hồi thêm 5% HP", "after_win": 0.05},
}

## Lựa chọn của sự kiện: cost (xu phải trả), coins (xu nhận), heal / hurt (tỉ lệ HP của mọi người còn sống,
## hurt không gây gục), revive (hồi sinh 1 người), relic (chọn cổ vật), gamble (xu nhận nếu thắng, cơ hội 50%).
const EVENTS := {
	"reverse_mountain": {"name": "Núi Ngược Reverse Mountain", "text": "Dòng nước chảy ngược lên đỉnh núi. Lao thẳng thì nhanh, nhưng thân tàu sẽ rung chuyển.", "choices": [
		{"text": "Lao lên: cả đoàn mất 10% HP, chọn 1 cổ vật", "hurt": 0.10, "relic": true},
		{"text": "Đi đường vòng: nhặt được 25 xu", "coins": 25},
	]},
	"laboon": {"name": "Cá Voi Laboon", "text": "Laboon húc đầu vào vách đá, chờ những người bạn cũ. Cả đoàn có thể dừng lại hát cho nó nghe.", "choices": [
		{"text": "Hát cùng Laboon: cả đoàn hồi 12% HP", "heal": 0.12},
		{"text": "Mò đồ trong bụng cá voi: nhận 40 xu, mất 6% HP", "coins": 40, "hurt": 0.06},
	]},
	"casino": {"name": "Sòng Bạc Rain Dinners", "text": "Những con cá sấu chuối nhìn bạn từ dưới hồ. Bàn xúc xắc vẫn còn một chỗ trống.", "choices": [
		{"text": "Đặt 40 xu: 50% cơ hội nhận 100 xu", "cost": 40, "gamble": 100},
		{"text": "Ăn một bữa rồi đi: trả 20 xu, hồi 10% HP", "cost": 20, "heal": 0.10},
		{"text": "Rời đi", "coins": 0},
	]},
	"drum": {"name": "Bác Sĩ Đảo Drum", "text": "Kureha bước ra từ bão tuyết, tay cầm chai rượu. Bà chữa được mọi thứ, và lấy tiền cũng không nhẹ.", "choices": [
		{"text": "Trả 60 xu: hồi sinh 1 người với 35% HP", "cost": 60, "revive": 0.35},
		{"text": "Trả 30 xu: cả đoàn hồi 15% HP", "cost": 30, "heal": 0.15},
		{"text": "Phụ bà dọn kho: nhận 25 xu", "coins": 25},
	]},
	"buggy_deal": {"name": "Chợ Trời Của Buggy", "text": "Buggy thề rằng món đồ trong rương là hàng thật. Đám đàn em phía sau đang nhịn cười.", "choices": [
		{"text": "Trả 60 xu: chọn 1 cổ vật", "cost": 60, "relic": true},
		{"text": "Giật lấy rồi chạy: chọn 1 cổ vật, cả đoàn mất 15% HP", "hurt": 0.15, "relic": true},
		{"text": "Bỏ qua: nhận 15 xu tiền quảng cáo", "coins": 15},
	]},
}


static func tier(number: int) -> Dictionary:
	return TIERS[clampi(number, 1, TIERS.size()) - 1]


static func is_battle(kind: String) -> bool:
	return kind in ["battle", "elite", "miniboss", "boss"]


## Số thứ tự trận (1..10) của một chặng có trận.
static func battle_number(step: int) -> int:
	var count := 0
	for i in range(step + 1):
		if STEPS[i].has("power"):
			count += 1
	return count


static func _rng(seed: int, salt: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%s" % [seed, salt])
	return rng


## Một ô trên bản đồ: {kind, power, enemies, scale, weather, boss_rule} hoặc {kind, event}.
static func node(seed: int, tier_number: int, step: int, option: int) -> Dictionary:
	var kind := String(STEPS[step]["options"][option])
	var rng := _rng(seed, "node-%d-%d" % [step, option])
	var result := {"kind": kind}
	if kind == "event":
		# Hai chặng sự kiện của một chuyến không trùng nhau.
		var ids := EVENTS.keys()
		var first := _rng(seed, "events").randi_range(0, ids.size() - 1)
		result["event"] = ids[(first + (2 if step > 6 else 0)) % ids.size()]
	if not is_battle(kind):
		return result
	var data := tier(tier_number)
	var boss: Array = []
	if kind == "miniboss":
		boss = MINIBOSSES[rng.randi_range(0, MINIBOSSES.size() - 1)]
	elif kind == "boss":
		boss = BOSSES[rng.randi_range(0, BOSSES.size() - 1)]
	result["boss_rule"] = String(boss[1]) if not boss.is_empty() else ""
	result["weather"] = ""
	if rng.randf() < WEATHER_CHANCE:
		var weathers := BattleRules.WEATHERS.keys()
		result["weather"] = String(weathers[rng.randi_range(0, weathers.size() - 1)])
	result["scale"] = float(data["power"]) * float(STEPS[step]["power"]) * (ELITE_POWER if kind == "elite" else 1.0)
	result["enemies"] = _enemies(rng, int(data["ur"]), String(boss[0]) if not boss.is_empty() else "")
	return result


static func _enemies(rng: RandomNumberGenerator, ur_max: int, boss: String) -> Array:
	var pattern: Dictionary = TowerData.PATTERNS[rng.randi_range(0, TowerData.PATTERNS.size() - 1)]
	var slots: Array = pattern["slots"].duplicate()
	var result: Array = []
	if boss != "":
		result.append(boss)
		var at := slots.size() - 1
		for i in range(slots.size()):
			if GameData.character(boss).battle_role in TowerData.SLOT_ROLES[slots[i]]:
				at = i
				break
		slots.remove_at(at)
	var ur_left := ur_max
	for slot in slots:
		var pool: Array = GameData.CHARACTER_IDS.filter(func(id):
			return not result.has(String(id)) and GameData.character(String(id)).battle_role in TowerData.SLOT_ROLES[slot] and (ur_left > 0 or GameData.char_tier(String(id)) != "UR"))
		if pool.is_empty():
			pool = GameData.CHARACTER_IDS.filter(func(id): return not result.has(String(id)) and GameData.char_tier(String(id)) != "UR")
		var picked := String(pool[rng.randi_range(0, pool.size() - 1)])
		if GameData.char_tier(picked) == "UR":
			ur_left -= 1
		result.append(picked)
	return result


## Ba cổ vật để chọn, không trùng cổ vật đang giữ.
static func relic_choices(seed: int, salt: String, held: Array) -> Array:
	var pool: Array = RELICS.keys().filter(func(id): return not held.has(id))
	var rng := _rng(seed, "relic-" + salt)
	var result: Array = []
	while result.size() < RELIC_CHOICES and not pool.is_empty():
		result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return result


static func gamble_won(seed: int, step: int) -> bool:
	return _rng(seed, "gamble-%d" % step).randf() < 0.5


## Tổng giá trị một khóa số của các cổ vật đang giữ ("heal", "taken"...).
static func relic_sum(relics: Array, key: String) -> float:
	var total := 0.0
	for id in relics:
		total += float(RELICS.get(String(id), {}).get(key, 0.0))
	return total


# --- Phần thưởng mang về ----------------------------------------------------

## Thưởng của một trận thắng trong chuyến có tính thưởng (GameState.grant_bundle).
static func battle_reward(tier_number: int, step: int) -> Dictionary:
	var number := battle_number(step)
	var weight := 2 if number >= 7 else 1
	var result := {"beri": (200 + 150 * tier_number) * weight, "items": {"wood": (20 + 10 * tier_number) * weight}}
	if number == 5:
		result["coins"] = 40 + 20 * tier_number
	elif number == BATTLES:
		result["coins"] = 100 + 50 * tier_number
		result["items"]["jar_ticket"] = 1
		result["items"]["equipment_chest"] = 1
	return result


## Thưởng một lần khi lần đầu hoàn thành cấp.
static func first_clear_coins(tier_number: int) -> int:
	return 200 * tier_number


## Cả chuyến cộng lại, để hiện trước khi khởi hành.
static func full_reward(tier_number: int) -> Dictionary:
	var total := {"coins": 0, "beri": 0, "items": {}}
	for step in range(STEPS.size()):
		if STEPS[step].has("power"):
			var part := battle_reward(tier_number, step)
			total["coins"] += int(part.get("coins", 0))
			total["beri"] += int(part["beri"])
			for id in part["items"]:
				total["items"][id] = int(total["items"].get(id, 0)) + int(part["items"][id])
	return total
