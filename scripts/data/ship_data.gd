class_name ShipData
extends RefCounted
## Tàu của người chơi (docs/haki_ui_design.md): cấp tàu, 5 bậc sao, 15 chỗ thuyền viên.
## Chỉ số của tàu cộng cho cả đội chính, sau mọi phần trăm (giống đội cổ vũ).

## Mỗi bậc sao là một con tàu: mở thêm một chỉ số và nâng trần cấp.
const TIERS := [
	{"name": "Thuyền Đánh Cá", "max_level": 30, "stat": "atk", "icon": "res://assets/ships/ship_1.png"},
	{"name": "Cừu Vui Vẻ", "max_level": 60, "stat": "mag", "icon": "res://assets/ships/ship_2.png", "wood": 600, "coins": 1000},
	{"name": "Sư Tử Mặt Trời", "max_level": 90, "stat": "def", "icon": "res://assets/ships/ship_3.png", "wood": 2000, "coins": 2500},
	{"name": "Rạp Xiếc Khổng Lồ", "max_level": 120, "stat": "hp", "icon": "res://assets/ships/ship_4.png", "wood": 5000, "coins": 5000},
	{"name": "Chiến Hạm Mỏ Neo", "max_level": 510, "stat": "special", "icon": "res://assets/ships/ship_5.png", "wood": 12000, "coins": 10000},
]

const SLOTS := 15
const FREE_SLOTS := 3
## Ô thứ 4 cần cấp 11, ô thứ 5 cần cấp 21, ... ô thứ 15 cần cấp 121.
const SLOT_LEVEL_STEP := 10

const STAT_PER_LEVEL := {"atk": 2, "mag": 2, "def": 1, "hp": 14}
## Lên cấp 11, 21, 31... cộng gấp nhiều lần cấp thường.
const MILESTONE_MULT := 8

## Phần chỉ số mỗi thuyền viên góp: 1% ở cấp 1, thêm 0,02 điểm % mỗi cấp, tối đa 4%.
const CREW_RATE_BASE := 0.01
const CREW_RATE_PER_LEVEL := 0.0002
const CREW_RATE_MAX := 0.04

## Từ bậc 5 sao, cứ 10 cấp nhận một dòng. Lần đầu của mỗi loại được "first", các lần sau "next".
const SPECIALS := [
	{"key": "enemy_heal", "text": "Hồi máu của địch", "sign": -1, "first": 0.05, "next": 0.01},
	{"key": "evasion", "text": "Né tránh toàn đội", "sign": 1, "first": 0.05, "next": 0.01},
	{"key": "crit", "text": "Tỉ lệ bạo kích toàn đội", "sign": 1, "first": 0.05, "next": 0.01},
	{"key": "effect_res", "text": "Kháng hiệu ứng toàn đội", "sign": 1, "first": 0.05, "next": 0.01},
	{"key": "accuracy", "text": "Chính xác toàn đội", "sign": 1, "first": 0.05, "next": 0.01},
	{"key": "crit_dmg", "text": "Sát thương bạo kích toàn đội", "sign": 1, "first": 0.10, "next": 0.02},
]


static func tier(stars: int) -> Dictionary:
	return TIERS[clampi(stars, 1, TIERS.size()) - 1]


static func is_milestone(level: int) -> bool:
	return level > 1 and (level - 1) % 10 == 0


## Gỗ để lên từ cấp level sang level + 1.
static func level_cost(level: int) -> int:
	return (20 + 4 * level) * (4 if is_milestone(level + 1) else 1)


## Chỉ số cố định do cấp tàu, chỉ gồm các chỉ số bậc sao đã mở.
static func level_bonus(level: int, stars: int) -> Dictionary:
	var result := {"hp": 0, "atk": 0, "mag": 0, "def": 0}
	var gained_levels := maxi(0, level - 1)
	var milestones := floori(float(gained_levels) / 10.0)
	var steps := gained_levels - milestones + milestones * MILESTONE_MULT
	for stat in unlocked_stats(stars):
		result[stat] = steps * int(STAT_PER_LEVEL[stat])
	return result


static func unlocked_stats(stars: int) -> Array:
	var result: Array = []
	for i in range(clampi(stars, 1, TIERS.size())):
		if STAT_PER_LEVEL.has(TIERS[i]["stat"]):
			result.append(TIERS[i]["stat"])
	return result


static func crew_rate(level: int) -> float:
	return minf(CREW_RATE_MAX, CREW_RATE_BASE + CREW_RATE_PER_LEVEL * float(maxi(0, level - 1)))


## Cấp tàu cần có để mở ô thứ index (0..14).
static func slot_level(index: int) -> int:
	return 1 if index < FREE_SLOTS else (index - FREE_SLOTS + 1) * SLOT_LEVEL_STEP + 1


static func special_line_count(level: int, stars: int) -> int:
	if stars < TIERS.size():
		return 0
	return maxi(0, floori(float(level - int(TIERS[TIERS.size() - 2]["max_level"])) / 10.0))


## Tổng các dòng đặc biệt: {key: giá trị dương}.
static func special_totals(level: int, stars: int) -> Dictionary:
	var result := {}
	for i in range(special_line_count(level, stars)):
		var line: Dictionary = SPECIALS[i % SPECIALS.size()]
		var gain := float(line["first"]) if i < SPECIALS.size() else float(line["next"])
		result[line["key"]] = float(result.get(line["key"], 0.0)) + gain
	return result
