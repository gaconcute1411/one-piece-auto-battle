class_name TowerData
extends RefCounted
## Tháp Impel Down: 100 tầng, 5 khu × 20 tầng. Không tốn năng lượng, thử lại thoải mái,
## chỉ thưởng lần đầu vượt tầng.
##
## Đội địch được dựng từ mẫu chiến thuật + danh sách tướng của khu, cố định theo số tầng (không ngẫu nhiên).
## "rule" của khu là khóa trong BattleRules.ZONES. Tầng chia hết cho 10 là boss, boss đứng đầu "enemies".

const FLOORS := 100
const FLOORS_PER_ZONE := 20
const SCALE_FIRST := 0.65
const SCALE_LAST := 3.40

const ZONES := [
	{"name": "Hồng Liên Địa Ngục", "rule": "crimson", "color": "d9534f", "ur": 0,
		"intro": "Rừng kiếm và cỏ kim. Chỉ là lời chào của nhà ngục."},
	{"name": "Mãnh Thú Địa Ngục", "rule": "beast", "color": "c98a3a", "ur": 1,
		"intro": "Thú dữ lao thẳng vào kẻ đi đầu. Hàng trước phải thật vững."},
	{"name": "Đói Khát Địa Ngục", "rule": "starvation", "color": "b9a36a", "ur": 2,
		"intro": "Không thức ăn, không nước. Vết thương ở đây khó lành."},
	{"name": "Nhiệt Ngục", "rule": "burning", "color": "ff7a3c", "ur": 3,
		"intro": "Biển máu sôi. Mọi cú đấm đều nóng rực."},
	{"name": "Băng Ngục", "rule": "freezing", "color": "86c9f0", "ur": 4,
		"intro": "Lạnh đến mức ý chí cũng đông lại. Tuyệt kỹ đến rất chậm."},
]

## Boss theo tầng: [nhân vật, luật trong BattleRules.BOSS_RULES].
const BOSSES := {
	10: ["buggy", "buggy_split"], 20: ["doflamingo", "doflamingo_strings"],
	30: ["enel", "enel_thunder"], 40: ["big_mom", "big_mom_soul"],
	50: ["sengoku", "sengoku_buddha"], 60: ["akainu", "akainu_magma"],
	70: ["whitebeard", "whitebeard_quake"], 80: ["kaido", "kaido_rage"],
	90: ["magellan", "magellan_venom"], 100: ["teach", "teach_darkness"],
}

## Mẫu đội theo vai trò: F = hàng trước, D = sát thương, S = hỗ trợ/hồi phục, C = khống chế.
const PATTERNS := [
	{"name": "Phòng thủ", "slots": ["F", "F", "F", "S", "S", "D"]},
	{"name": "Tấn công", "slots": ["F", "F", "D", "D", "D", "S"]},
	{"name": "Hồi phục", "slots": ["F", "F", "S", "S", "S", "D"]},
	{"name": "Dồn sát thương", "slots": ["F", "D", "D", "D", "D", "S"]},
	{"name": "Khống chế", "slots": ["F", "F", "C", "C", "D", "S"]},
]
const SLOT_ROLES := {
	"F": ["vanguard", "warrior"], "D": ["assassin", "mage"], "S": ["healer", "support"], "C": ["controller"],
}


static func has_floor(floor_number: int) -> bool:
	return floor_number >= 1 and floor_number <= FLOORS


static func zone_index(floor_number: int) -> int:
	return clampi(floori(float(floor_number - 1) / FLOORS_PER_ZONE), 0, ZONES.size() - 1)


## Hệ số chỉ số địch: tăng đều theo tỉ lệ từ tầng 1 đến tầng 100; tinh anh +4%, boss +8%.
static func enemy_scale(floor_number: int) -> float:
	var t := float(clampi(floor_number, 1, FLOORS) - 1) / float(FLOORS - 1)
	var value := SCALE_FIRST * pow(SCALE_LAST / SCALE_FIRST, t)
	if floor_number % 10 == 0:
		return value * 1.08
	return value * 1.04 if floor_number % 5 == 0 else value


static func floor_info(floor_number: int) -> Dictionary:
	if not has_floor(floor_number):
		return {}
	var zone := zone_index(floor_number)
	var boss: Array = BOSSES.get(floor_number, [])
	var pattern: Dictionary = PATTERNS[(floor_number - 1 + floori(float(floor_number - 1) / 10.0)) % PATTERNS.size()]
	return {
		"floor": floor_number, "zone": zone, "rule": String(ZONES[zone]["rule"]),
		"boss": not boss.is_empty(), "elite": floor_number % 5 == 0 and boss.is_empty(),
		"boss_rule": String(boss[1]) if not boss.is_empty() else "",
		"pattern": String(pattern["name"]),
		"enemies": _enemies(floor_number, zone, pattern, String(boss[0]) if not boss.is_empty() else ""),
	}


static func reward(floor_number: int) -> Dictionary:
	var result := {"beri": 200 + floor_number * 30, "items": {"wood": 30 + floor_number * 3}}
	if floor_number % 10 == 0:
		result["coins"] = 200 + floor_number * 10
		result["items"]["jar_ticket"] = 1
		result["items"]["ship_blueprint"] = 1
	elif floor_number % 5 == 0:
		result["coins"] = 100 + floor_number * 5
	return result


## Tối đa "ur" tướng UR ngoài boss; tướng của từng vai trò được xoay vòng theo số tầng.
static func _enemies(floor_number: int, zone: int, pattern: Dictionary, boss: String) -> Array:
	var result: Array = []
	var slots: Array = pattern["slots"].duplicate()
	if boss != "":
		result.append(boss)
		# Boss thay một chỗ cùng loại để mẫu đội vẫn cân; không có chỗ cùng loại thì thay chỗ cuối.
		var at := slots.size() - 1
		for i in range(slots.size()):
			if GameData.character(boss).battle_role in SLOT_ROLES[slots[i]]:
				at = i
				break
		slots.remove_at(at)
	var ur_left := int(ZONES[zone]["ur"])
	for i in range(slots.size()):
		var pool := _pool(slots[i], ur_left > 0)
		var start := floor_number * 3 + i * 2
		var picked := ""
		for step in range(pool.size()):
			var candidate := String(pool[(start + step) % pool.size()])
			if not result.has(candidate) and not (boss == "" and _is_next_boss(candidate, floor_number)):
				picked = candidate
				break
		if picked == "":
			continue
		if GameData.char_tier(picked) == "UR":
			ur_left -= 1
		result.append(picked)
	return result


## Boss của chặng 10 tầng không xuất hiện trước trận boss của chặng đó.
static func _is_next_boss(id: String, floor_number: int) -> bool:
	var boss_floor := ceili(float(floor_number) / 10.0) * 10
	return id == String(BOSSES[boss_floor][0])


static func _pool(slot: String, allow_ur: bool) -> Array:
	return GameData.CHARACTER_IDS.filter(func(id):
		return GameData.character(String(id)).battle_role in SLOT_ROLES[slot] and (allow_ur or GameData.char_tier(String(id)) != "UR"))
