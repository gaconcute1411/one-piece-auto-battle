class_name EventData
extends RefCounted
## Dữ liệu sự kiện mở rộng: Săn Boss Truy Nã (4 thủ lĩnh), Thử Thách Tuần (6 nhiệm vụ + 3 mốc điểm)
## và Chợ Đổi Quà Sự Kiện (dùng Huy hiệu sự kiện kiếm được từ Boss & Thử Thách Tuần).

const BOSS_DAILY_LIMIT := 3

## 4 Thủ Lĩnh Truy Nã với đội hình, thời tiết, luật boss và mức thưởng tăng dần.
const EVENT_BOSSES := [
	{
		"id": "boss_buggy",
		"name": "Hề Buggy · Vua Giao Dịch",
		"difficulty": "Dễ",
		"unlock_level": 1,
		"scale": 0.65,
		"weather": "",
		"boss_rule": "buggy_split",
		"enemies": ["buggy", "jinbei", "zoro", "vivi", "chopper", "reiju"],
		"reward": {"beri": 2500, "items": {"wood": 60, "event_badge": 10}},
	},
	{
		"id": "boss_enel",
		"name": "Thần Sấm Enel · Đảo Trên Trời",
		"difficulty": "Trung bình",
		"unlock_level": 5,
		"scale": 0.95,
		"weather": "storm",
		"boss_rule": "enel_thunder",
		"enemies": ["enel", "jozu", "kuma", "kizaru", "sabo", "marco"],
		"reward": {"beri": 4500, "items": {"wood": 110, "event_badge": 16}},
	},
	{
		"id": "boss_magellan",
		"name": "Độc Vương Magellan · Impel Down",
		"difficulty": "Khó",
		"unlock_level": 10,
		"scale": 1.25,
		"weather": "heat",
		"boss_rule": "magellan_venom",
		"enemies": ["magellan", "kuma", "jinbei", "doflamingo", "reiju", "ivankov"],
		"reward": {"coins": 60, "beri": 7000, "items": {"wood": 170, "event_badge": 24}},
	},
	{
		"id": "boss_kaido",
		"name": "Tứ Hoàng Kaido · Bách Thú",
		"difficulty": "Cực khó",
		"unlock_level": 15,
		"scale": 1.55,
		"weather": "storm",
		"boss_rule": "kaido_rage",
		"enemies": ["kaido", "oden", "whitebeard", "big_mom", "teach", "shanks"],
		"reward": {"coins": 120, "beri": 10000, "items": {"wood": 250, "event_badge": 36}},
	},
]

## Mốc chiến tích Săn Boss trong ngày (1 / 2 / 3 trận thắng).
const BOSS_DAILY_MILESTONES := [
	{"count": 1, "reward": {"beri": 2000, "items": {"event_badge": 10}}},
	{"count": 2, "reward": {"coins": 80, "items": {"wood": 100, "event_badge": 15}}},
	{"count": 3, "reward": {"coins": 150, "items": {"jar_ticket": 1, "event_badge": 25}}},
]

## Thử Thách Tuần (reset mỗi chu kỳ 7 ngày).
const WEEKLY_QUESTS := [
	{"id": "wk_win_10", "title": "Thắng 10 trận bất kỳ", "event": "win", "target": 10, "points": 20, "reward": {"coins": 120, "beri": 4000, "items": {"event_badge": 15}}},
	{"id": "wk_campaign_12", "title": "Vượt hoặc quét 12 lần Hải Trình", "event": "campaign_any", "target": 12, "points": 20, "reward": {"coins": 120, "items": {"wood": 150, "event_badge": 15}}},
	{"id": "wk_boss_3", "title": "Hạ 3 Thủ Lĩnh Truy Nã", "event": "event_boss_win", "target": 3, "points": 25, "reward": {"coins": 180, "beri": 6000, "items": {"event_badge": 25}}},
	{"id": "wk_pull_10", "title": "Triệu hồi 10 lần", "event": "pull", "target": 10, "points": 20, "reward": {"coins": 160, "items": {"jar_ticket": 1, "event_badge": 20}}},
	{"id": "wk_level_5", "title": "Nâng cấp nhân vật 5 lần", "event": "level_up", "target": 5, "points": 15, "reward": {"beri": 5000, "items": {"wood": 120, "event_badge": 15}}},
	{"id": "wk_jar_5", "title": "Lắc hũ kho báu 5 lần", "event": "jar_shake", "target": 5, "points": 20, "reward": {"coins": 140, "items": {"event_badge": 20}}},
]

const WEEKLY_POINT_MILESTONES := [
	{"points": 40, "reward": {"coins": 160, "beri": 5000, "items": {"wood": 150}}},
	{"points": 80, "reward": {"coins": 260, "items": {"equipment_chest_orange": 1, "event_badge": 30}}},
	{"points": 120, "reward": {"coins": 400, "items": {"chest_sp": 1, "event_badge": 50}}},
]

## Chợ Đổi Quà Sự Kiện (dùng event_badge, giới hạn theo tuần).
const EXCHANGE_OFFERS := [
	{"id": "ex_wood", "name": "Gỗ Đóng Tàu ×300", "cost": 25, "limit": 3, "reward": {"items": {"wood": 300}}},
	{"id": "ex_jar", "name": "Vé Lắc Hũ ×3", "cost": 30, "limit": 3, "reward": {"items": {"jar_ticket": 3}}},
	{"id": "ex_feast", "name": "Bữa Tiệc Hải Tặc ×2", "cost": 25, "limit": 2, "reward": {"items": {"feast": 2}}},
	{"id": "ex_sp_shards", "name": "Mảnh SP Chỉ Định ×10", "cost": 45, "limit": 2, "reward": {"choice_shards": 10}},
	{"id": "ex_eq_orange", "name": "Rương Trang Bị Cam ×1", "cost": 60, "limit": 2, "reward": {"items": {"equipment_chest_orange": 1}}},
	{"id": "ex_chest_ssr", "name": "Rương Tướng SSR ×1", "cost": 80, "limit": 1, "reward": {"items": {"chest_ssr": 1}}},
]


static func boss_by_id(boss_id: String) -> Dictionary:
	for b in EVENT_BOSSES:
		if String(b["id"]) == boss_id:
			return b
	return {}
