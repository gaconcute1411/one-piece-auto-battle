extends RefCounted
## Chỉ số quy chuẩn theo bậc và vai trò, CHỈ dùng để thử cơ chế kỹ năng (tools/balance_report.gd
## với --standard-stats). Game không đọc file này; chỉ số thật vẫn ở data/characters/<id>.tres.
##
## Chỉ số = khuôn vai trò (mốc SP) × hệ số bậc. Suy từ trung bình 33 nhân vật hiện có,
## xem docs/khung_co_che_ky_nang.md.

const TIER_SCALE := {
	"SSR": {"hp": 0.86, "main": 0.86, "def": 0.88},
	"SP": {"hp": 1.0, "main": 1.0, "def": 1.0},
	"UR": {"hp": 1.18, "main": 1.15, "def": 1.2},
}

const ROLE_BASE := {
	"vanguard": {"hp": 13800, "main": 1120, "def": 700, "spd": 92, "crit": 0.07, "crit_dmg": 1.3, "accuracy": 0.08, "evasion": 0.02, "effect_res": 0.16},
	"warrior": {"hp": 11200, "main": 1380, "def": 560, "spd": 100, "crit": 0.13, "crit_dmg": 1.5, "accuracy": 0.10, "evasion": 0.04, "effect_res": 0.13},
	"assassin": {"hp": 10000, "main": 1490, "def": 460, "spd": 110, "crit": 0.17, "crit_dmg": 1.5, "accuracy": 0.12, "evasion": 0.06, "effect_res": 0.11},
	"mage": {"hp": 10200, "main": 1520, "def": 470, "spd": 102, "crit": 0.14, "crit_dmg": 1.5, "accuracy": 0.10, "evasion": 0.05, "effect_res": 0.12},
	"controller": {"hp": 10200, "main": 1460, "def": 470, "spd": 104, "crit": 0.12, "crit_dmg": 1.45, "accuracy": 0.13, "evasion": 0.06, "effect_res": 0.11},
	"support": {"hp": 11000, "main": 1400, "def": 500, "spd": 106, "crit": 0.06, "crit_dmg": 1.3, "accuracy": 0.10, "evasion": 0.06, "effect_res": 0.14},
	"healer": {"hp": 11000, "main": 1360, "def": 470, "spd": 102, "crit": 0.05, "crit_dmg": 1.3, "accuracy": 0.08, "evasion": 0.05, "effect_res": 0.17},
}

## Chỉ số phụ còn lại (ATK của người dùng MAG và ngược lại): nhỏ, giống nhau cho mọi người.
const OFF_STAT := 260


## {hp, atk, mag, def, spd, crit, crit_dmg, accuracy, evasion, effect_res} của một ô bậc/vai trò.
static func for_role(tier: String, role: String, uses_mag: bool) -> Dictionary:
	var base: Dictionary = ROLE_BASE[role]
	var scale: Dictionary = TIER_SCALE[tier]
	var main: int = int(round(float(base["main"]) * float(scale["main"]) / 10.0)) * 10
	var stats := {
		"hp": int(round(float(base["hp"]) * float(scale["hp"]) / 100.0)) * 100,
		"atk": OFF_STAT if uses_mag else main,
		"mag": main if uses_mag else OFF_STAT,
		"def": int(round(float(base["def"]) * float(scale["def"]) / 10.0)) * 10,
	}
	for key in ["spd", "crit", "crit_dmg", "accuracy", "evasion", "effect_res"]:
		stats[key] = base[key]
	return stats
