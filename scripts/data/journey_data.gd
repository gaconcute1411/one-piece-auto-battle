class_name JourneyData
extends RefCounted
## Dữ liệu lộ trình thăng tiến: Rương Sao Chương (Hải đồ), Lộ Trình Thuyền Trưởng (5 chặng),
## và Tuần Tra Biển (tích lũy tài nguyên theo thời gian dựa trên tiến độ Hải Trình).

# ----------------------------------------------------------------------
#  1. RƯƠNG SAO CHƯƠNG (10 / 20 / 30 sao mỗi chương, 6 chương = 18 rương)
# ----------------------------------------------------------------------
const CHAPTER_STAR_THRESHOLDS := [10, 20, 30]


static func chapter_star_reward(chapter_index: int, threshold: int) -> Dictionary:
	var c := clampi(chapter_index, 0, VoyageData.CHAPTERS.size() - 1) + 1
	match threshold:
		10:
			return {"coins": 80 + c * 20, "beri": 2000 * c, "items": {"wood": 60 * c}}
		20:
			return {"coins": 160 + c * 30, "beri": 4000 * c, "items": {"wood": 120 * c, "jar_ticket": 1}}
		30:
			var chest := "chest_sp" if c >= 4 else ("equipment_chest_orange" if c >= 2 else "chest_ssr")
			return {"coins": 300 + c * 50, "beri": 6000 * c, "items": {"wood": 200 * c, chest: 1}}
	return {}


# ----------------------------------------------------------------------
#  2. TUẦN TRA BIỂN (Idle Patrol theo tiến độ ải Hải Trình)
# ----------------------------------------------------------------------
const PATROL_MIN_MINUTES := 5
const PATROL_MAX_HOURS := 12


## Sản lượng mỗi giờ (Beri, Gỗ, EXP Thuyền Trưởng) tăng theo số ải đã vượt.
static func patrol_hourly_rates(cleared_stages: int) -> Dictionary:
	var n := maxi(0, cleared_stages)
	return {
		"beri": 300 + n * 45,
		"wood": 18 + n * 3,
		"exp": 12 + n * 2,
	}


static func patrol_rewards_for_seconds(cleared_stages: int, elapsed_seconds: int) -> Dictionary:
	var clamped_sec := clampi(elapsed_seconds, 0, PATROL_MAX_HOURS * 3600)
	var minutes := floori(float(clamped_sec) / 60.0)
	if minutes < PATROL_MIN_MINUTES:
		return {}
	var hours := float(clamped_sec) / 3600.0
	var rates := patrol_hourly_rates(cleared_stages)
	return {
		"minutes": minutes,
		"beri": maxi(1, roundi(float(rates["beri"]) * hours)),
		"wood": maxi(1, roundi(float(rates["wood"]) * hours)),
		"exp": maxi(1, roundi(float(rates["exp"]) * hours)),
	}


# ----------------------------------------------------------------------
#  3. LỘ TRÌNH THUYỀN TRƯỞNG (5 chặng, dẫn dắt toàn bộ hệ thống)
# ----------------------------------------------------------------------
const ACTS := [
	{"id": "act_1", "name": "Chặng I · Khởi Hành Biển Đông", "subtitle": "Lập băng hải tặc và làm quen đại dương"},
	{"id": "act_2", "name": "Chặng II · Rèn Luyện Đội Hình", "subtitle": "Mở khóa trang bị, cổ vũ và đóng tàu"},
	{"id": "act_3", "name": "Chặng III · Chinh Phục Biển Cả", "subtitle": "Vượt Impel Down và Kỳ thi Hải quân"},
	{"id": "act_4", "name": "Chặng IV · Khắc Tên Đại Hải Trình", "subtitle": "Khẳng định uy danh và mức truy nã"},
	{"id": "act_5", "name": "Chặng V · Đế Vương Tân Thế Giới", "subtitle": "Chinh phục những thử thách đỉnh cao"},
]

## Mỗi nhiệm vụ có: id, act (0..4), title, metric, target, scene (nút ĐI TỚI), reward (bundle cho grant_bundle).
const MILESTONES := [
	# Chặng I
	{"id": "j_stage_1", "act": 0, "title": "Vượt ải 1-1 Biển Đông", "metric": "stages_cleared", "target": 1, "scene": "activities:campaign", "reward": {"coins": 160, "beri": 2500}},
	{"id": "j_stage_5", "act": 0, "title": "Vượt ải Tinh anh 1-5", "metric": "stages_cleared", "target": 5, "scene": "activities:campaign", "reward": {"coins": 200, "beri": 4000, "items": {"bread": 3}}},
	{"id": "j_stars_15", "act": 0, "title": "Đạt tổng cộng 15 sao Hải Trình", "metric": "total_stars", "target": 15, "scene": "activities:campaign", "reward": {"coins": 240, "items": {"wood": 120}}},
	{"id": "j_boss_1", "act": 0, "title": "Hạ Boss Buggy (ải 1-10)", "metric": "stages_cleared", "target": 10, "scene": "activities:campaign", "reward": {"coins": 320, "beri": 6000, "items": {"chest_ssr": 1}}},

	# Chặng II
	{"id": "j_support_3", "act": 1, "title": "Xếp ít nhất 3 nhân vật vào Đội Cổ Vũ", "metric": "support_filled", "target": 3, "scene": "support_formation", "reward": {"coins": 200, "beri": 5000}},
	{"id": "j_ship_lv10", "act": 1, "title": "Nâng Tàu lên cấp 10", "metric": "ship_level", "target": 10, "scene": "ship", "reward": {"coins": 240, "items": {"wood": 250}}},
	{"id": "j_owned_10", "act": 1, "title": "Sở hữu 10 nhân vật trong kho", "metric": "owned_count", "target": 10, "scene": "gacha", "reward": {"coins": 320, "items": {"jar_ticket": 2}}},
	{"id": "j_boss_2", "act": 1, "title": "Hạ Boss Doflamingo (ải 2-10)", "metric": "stages_cleared", "target": 20, "scene": "activities:campaign", "reward": {"coins": 400, "beri": 10000, "items": {"equipment_chest_orange": 1}}},

	# Chặng III
	{"id": "j_tower_10", "act": 2, "title": "Vượt tầng 10 Tháp Impel Down", "metric": "tower_floor", "target": 10, "scene": "tower", "reward": {"coins": 300, "items": {"wood": 300}}},
	{"id": "j_exam_3", "act": 2, "title": "Đạt 3 huy chương Kỳ Thi Hải Quân", "metric": "exam_medals", "target": 3, "scene": "exam", "reward": {"coins": 320, "beri": 12000}},
	{"id": "j_ship_star2", "act": 2, "title": "Đóng Tàu bậc 2 sao (Cừu Vui Vẻ)", "metric": "ship_stars", "target": 2, "scene": "ship", "reward": {"coins": 400, "items": {"wood": 400}}},
	{"id": "j_boss_3", "act": 2, "title": "Hạ Boss Enel (ải 3-10)", "metric": "stages_cleared", "target": 30, "scene": "activities:campaign", "reward": {"coins": 500, "beri": 15000, "items": {"chest_sp": 1}}},

	# Chặng IV
	{"id": "j_bounty_150", "act": 3, "title": "Đạt mức Truy Nã 150.000.000 Beri", "metric": "bounty", "target": 150_000_000, "scene": "bounty", "reward": {"coins": 500, "beri": 20000}},
	{"id": "j_tower_30", "act": 3, "title": "Vượt tầng 30 Tháp Impel Down", "metric": "tower_floor", "target": 30, "scene": "tower", "reward": {"coins": 450, "items": {"wood": 500, "equipment_chest_red": 1}}},
	{"id": "j_stars_100", "act": 3, "title": "Đạt tổng cộng 100 sao Hải Trình", "metric": "total_stars", "target": 100, "scene": "activities:campaign", "reward": {"coins": 600, "items": {"jar_ticket": 3}}},
	{"id": "j_boss_4", "act": 3, "title": "Hạ Boss Magellan (ải 4-10)", "metric": "stages_cleared", "target": 40, "scene": "activities:campaign", "reward": {"coins": 640, "beri": 25000, "items": {"chest_sp": 1}}},

	# Chặng V
	{"id": "j_tower_60", "act": 4, "title": "Vượt tầng 60 Tháp Impel Down", "metric": "tower_floor", "target": 60, "scene": "tower", "reward": {"coins": 800, "items": {"wood": 800}}},
	{"id": "j_exam_12", "act": 4, "title": "Đạt 12 huy chương Kỳ Thi Hải Quân", "metric": "exam_medals", "target": 12, "scene": "exam", "reward": {"coins": 800, "beri": 30000}},
	{"id": "j_bounty_300", "act": 4, "title": "Đạt mức Truy Nã 300.000.000 Beri", "metric": "bounty", "target": 300_000_000, "scene": "bounty", "reward": {"coins": 1000, "items": {"chest_ur": 1}}},
	{"id": "j_boss_6", "act": 4, "title": "Hạ Boss Kaido (ải 6-10) — Chinh phục Đại Hải Trình", "metric": "stages_cleared", "target": 60, "scene": "activities:campaign", "reward": {"coins": 1500, "beri": 50000, "items": {"chest_ur": 1, "equipment_chest_apex": 1}}},
]


static func milestones_in_act(act_index: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in MILESTONES:
		if int(m["act"]) == act_index:
			out.append(m)
	return out
