class_name ArenaData
extends RefCounted
## Dữ liệu Đấu Trường Hải Tặc (Coliseum / Arena) — leo hạng PvP giả lập 6v6.

const START_RANK := 500
const DAILY_ATTEMPTS := 5

## Các bậc hạng từ cao xuống thấp.
const TIERS := [
	{"id": "pirate_king", "name": "Vua Hải Tặc", "max_rank": 1, "daily_coins": 320, "daily_beri": 9000, "daily_badges": 18, "color": Color("ff5c72")},
	{"id": "yonko", "name": "Tứ Hoàng", "max_rank": 10, "daily_coins": 240, "daily_beri": 6500, "daily_badges": 14, "color": Color("ffe570")},
	{"id": "warlord", "name": "Thất Vũ Hải", "max_rank": 50, "daily_coins": 180, "daily_beri": 4800, "daily_badges": 10, "color": Color("c78bff")},
	{"id": "supernova", "name": "Siêu Tân Tinh", "max_rank": 200, "daily_coins": 130, "daily_beri": 3200, "daily_badges": 7, "color": Color("6fe4ff")},
	{"id": "rookie", "name": "Tân Binh Biển Đông", "max_rank": 500, "daily_coins": 90, "daily_beri": 2000, "daily_badges": 4, "color": Color("80ff72")},
]

## Mốc kỷ lục hạng cao nhất lần đầu đạt được.
const BEST_RANK_MILESTONES := [
	{"rank": 350, "label": "Top 350", "reward": {"coins": 180, "beri": 3500, "items": {"event_badge": 6}}},
	{"rank": 200, "label": "Siêu Tân Tinh (#200)", "reward": {"coins": 280, "beri": 5500, "items": {"event_badge": 10, "wood": 120}}},
	{"rank": 100, "label": "Top 100 Đại Hải Trình", "reward": {"coins": 420, "beri": 8000, "items": {"event_badge": 14, "jar_ticket": 3}}},
	{"rank": 50, "label": "Thất Vũ Hải (#50)", "reward": {"coins": 600, "beri": 12000, "items": {"event_badge": 18, "chest_ssr": 1}}},
	{"rank": 10, "label": "Tứ Hoàng (#10)", "reward": {"coins": 900, "beri": 18000, "items": {"event_badge": 24, "equipment_chest_orange": 1}}},
	{"rank": 1, "label": "Vua Hải Tặc (#1)", "reward": {"coins": 1500, "beri": 30000, "items": {"event_badge": 36, "chest_sp": 1}}},
]

const CAPTAIN_NAMES := [
	"Băng Mũ Rơm", "Băng Tóc Đỏ", "Băng Râu Trắng", "Băng Bách Thú",
	"Băng Big Mom", "Băng Trái Tim", "Băng Kid", "Băng Râu Đen",
	"Băng Donquixote", "Băng Mặt Trời", "Quân Cách Mạng", "Hải Quân Tổng Bộ",
	"Băng Kuja", "Băng Baroque", "Băng Cross Guild", "Băng Roger",
]

const TEAM_TEMPLATES := [
	["jinbei", "jozu", "kuma", "zoro", "ace", "reiju"],
	["kuma", "doflamingo", "jinbei", "enel", "sabo", "vivi"],
	["jozu", "jinbei", "aokiji", "kizaru", "boa_hancock", "law"],
	["sengoku", "kaido", "big_mom", "shanks", "marco", "mihawk"],
	["kaido", "sengoku", "jinbei", "whitebeard", "garp", "shirahoshi"],
	["big_mom", "kaido", "sengoku", "akainu", "oden", "mansherry"],
	["sengoku", "kaido", "rayleigh", "dragon", "mihawk", "marco"],
	["kaido", "big_mom", "garp", "shanks", "akainu", "shirahoshi"],
]

## Phần thưởng kích hoạt Đồ Giám theo bậc tướng.
const CODEX_REWARD_BY_TIER := {
	"SSR": {"coins": 80, "beri": 1500},
	"SP": {"coins": 120, "beri": 2500},
	"UR": {"coins": 200, "beri": 4000},
}

## Mốc tổng số nhân vật đã kích hoạt Đồ Giám.
const CODEX_MILESTONES := [
	{"count": 6, "label": "6 tướng", "reward": {"coins": 200, "beri": 4000, "items": {"wood": 120}}},
	{"count": 12, "label": "12 tướng", "reward": {"coins": 350, "beri": 7000, "items": {"jar_ticket": 3, "event_badge": 10}}},
	{"count": 18, "label": "18 tướng", "reward": {"coins": 550, "beri": 12000, "items": {"equipment_chest_orange": 1, "event_badge": 15}}},
	{"count": 24, "label": "24 tướng", "reward": {"coins": 800, "beri": 18000, "items": {"chest_sp": 1, "event_badge": 20}}},
	{"count": 30, "label": "30 tướng", "reward": {"coins": 1200, "beri": 28000, "items": {"chest_ur": 1, "event_badge": 30}}},
]


static func tier_for_rank(rank: int) -> Dictionary:
	for t in TIERS:
		if rank <= int(t["max_rank"]):
			return t
	return TIERS[TIERS.size() - 1]


static func scale_for_rank(rank: int) -> float:
	# Hạng 500 -> ~0.72, hạng 200 -> ~0.95, hạng 50 -> ~1.28, hạng 10 -> ~1.58, hạng 1 -> ~1.82
	var progress := clampf(1.0 - float(clampi(rank, 1, START_RANK) - 1) / float(START_RANK - 1), 0.0, 1.0)
	return snappedf(0.72 + pow(progress, 1.45) * 1.10, 0.01)


static func opponent_for_rank(rank: int, salt: int = 0) -> Dictionary:
	var r := clampi(rank, 1, START_RANK)
	var idx := absi(r * 7 + salt * 13)
	var name := String(CAPTAIN_NAMES[idx % CAPTAIN_NAMES.size()])
	var tpl_band := 0
	if r <= 10:
		tpl_band = 5 + (idx % 3)
	elif r <= 50:
		tpl_band = 3 + (idx % 3)
	elif r <= 200:
		tpl_band = 1 + (idx % 3)
	else:
		tpl_band = idx % 3
	var enemies: Array = TEAM_TEMPLATES[clampi(tpl_band, 0, TEAM_TEMPLATES.size() - 1)].duplicate()
	var scale := scale_for_rank(r)
	return {
		"rank": r,
		"name": "%s #%d" % [name, r],
		"enemies": enemies,
		"scale": scale,
		"tier": tier_for_rank(r),
		"reward": {
			"coins": 40 + int(round((1.0 - float(r) / float(START_RANK)) * 60.0)),
			"beri": 1400 + int(round((1.0 - float(r) / float(START_RANK)) * 2200.0)),
			"items": {"event_badge": 4 if r > 50 else 7},
		},
	}


static func generate_opponents(current_rank: int, salt: int = 0) -> Array:
	var r := clampi(current_rank, 1, START_RANK)
	var targets: Array[int] = []
	if r <= 1:
		targets = [2, 3, 5]
	elif r <= 4:
		targets = [1, maxi(1, r - 1), mini(START_RANK, r + 2)]
	else:
		var step := maxi(2, int(round(float(r) * 0.14)))
		targets = [
			maxi(1, r - step * 2),
			maxi(1, r - step),
			maxi(1, r - maxi(1, int(round(float(step) * 0.45)))),
		]
	var seen: Dictionary = {}
	var out: Array = []
	for t in targets:
		var cand: int = t
		while seen.has(cand) and cand < START_RANK:
			cand += 1
		seen[cand] = true
		out.append(opponent_for_rank(cand, salt))
	return out
