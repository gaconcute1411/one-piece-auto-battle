class_name CharacterData
extends Resource
## Toàn bộ dữ liệu của MỘT nhân vật: thông tin hiển thị, chỉ số gốc,
## định nghĩa kỹ năng trong trận và phần mô tả kỹ năng.
## Mỗi nhân vật là một file `res://data/characters/<id>.tres`; mở bằng Inspector
## của Godot hoặc trình soạn thảo văn bản để sửa. Đây là nguồn dữ liệu duy nhất:
## GameData và battle.gd đều đọc từ đây.

## Tên hiển thị của các vai trò chiến đấu, theo thứ tự hiển thị.
const BATTLE_ROLES := {
	"vanguard": "Tiên phong", "warrior": "Đấu sĩ", "assassin": "Sát thủ", "mage": "Pháp sư",
	"controller": "Khống chế", "support": "Hỗ trợ", "healer": "Hồi phục",
}
## Vai trò đứng hàng trước khi xếp đội hình tự động.
const FRONT_ROLES := ["vanguard", "warrior"]

@export var id: String = ""

@export_group("Thông tin")
@export var display_name: String = ""
## UR / SP / SSR
@export var tier: String = ""
## Biến thể trong cùng bậc, ví dụ "Tier 2" (để trống nếu không có).
@export var tier_variant: String = ""
@export var role: String = ""
## Tank / DPS / Healer – chỉ dùng cho công thức lực chiến.
@export var cp_role: String = ""
## Vai trò chiến đấu: vanguard (Tiên phong), warrior (Đấu sĩ), assassin (Sát thủ), mage (Pháp sư),
## controller (Khống chế), support (Hỗ trợ), healer (Hồi phục). Tiên phong và Đấu sĩ đứng hàng
## trước khi đội hình được xếp tự động (đội địch, mô phỏng).
@export var battle_role: String = ""
## Bộ kỹ năng viết theo khung cơ chế mới (docs/khung_co_che_ky_nang.md): trận đấu áp dụng luật mới
## (trần hệ số, thứ tự giảm sát thương...) cho nhân vật này. Nhân vật cũ để false.
@export var new_rules: bool = false

@export_group("Chỉ số gốc")
# Mặc định cố ý để 0/rỗng: Godot không ghi giá trị trùng mặc định vào file .tres,
# nên mặc định "trống" đảm bảo mọi chỉ số thật đều được ghi rõ trong file.
@export var hp: int = 0
@export var atk: int = 0
@export var mag: int = 0
@export var def: int = 0
@export var spd: int = 0
@export var crit: float = 0.0
@export var crit_dmg: float = 0.0
@export var accuracy: float = 0.0
@export var evasion: float = 0.0
@export var effect_res: float = 0.0

@export_group("Trong trận")
@export var battle_color: Color = Color(0, 0, 0, 0)
@export var faces_right: bool = false
@export var pixel: bool = false
## Tỉ lệ kích thước hình so với chiều cao chuẩn (GameData.CHARACTER_ART_REFERENCE_HEIGHT).
## Ví dụ Chopper 0.6, người thường 1.0, người khổng lồ 1.25–1.4.
@export var art_scale: float = 0.0
## Định nghĩa 4 kỹ năng mà battle.gd dùng: "basic", "s1", "s2", "ult".
## Các khóa hay gặp: name, target, hits (hệ số theo từng đòn), cd (hồi chiêu),
## on_hit / self_fx / team_fx / pre_fx (hiệu ứng), heal, shield, color.
@export var skills: Dictionary = {}

@export_group("Mô tả")
## Mô tả hiển thị ở màn hình nhân vật: "passive", "basic", "s1", "s2", "ult",
## mỗi mục là {"title": ..., "description": ...}.
@export var profile: Dictionary = {}

const SKILL_KEYS := ["basic", "s1", "s2", "ult"]


## Chỉ số chính dùng để tính sát thương.
func main_stat() -> String:
	return "atk" if atk > mag else "mag"


func skill_names() -> Array:
	var names: Array = []
	for key in SKILL_KEYS:
		names.append(String(skills.get(key, {}).get("name", "")))
	return names


## Kiểm tra dữ liệu thiếu hoặc sai; trả về danh sách lỗi (rỗng nếu hợp lệ).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.is_empty():
		errors.append("thiếu id")
	if display_name.is_empty():
		errors.append("%s: thiếu tên" % id)
	if not tier in ["UR", "SP", "SSR"]:
		errors.append("%s: bậc không hợp lệ '%s'" % [id, tier])
	if not battle_role in BATTLE_ROLES:
		errors.append("%s: battle_role không hợp lệ '%s'" % [id, battle_role])
	if not cp_role in ["Tank", "DPS", "Healer"]:
		errors.append("%s: cp_role không hợp lệ '%s'" % [id, cp_role])
	if hp <= 0 or def < 0 or atk < 0 or mag < 0 or spd <= 0:
		errors.append("%s: chỉ số gốc không hợp lệ" % id)
	if art_scale <= 0.0:
		errors.append("%s: art_scale phải lớn hơn 0" % id)
	if crit_dmg < 1.0:
		errors.append("%s: crit_dmg phải từ 1.0 trở lên" % id)
	for key in SKILL_KEYS:
		var skill: Variant = skills.get(key)
		if not skill is Dictionary:
			errors.append("%s: thiếu kỹ năng %s" % [id, key])
			continue
		if String(skill.get("name", "")).is_empty():
			errors.append("%s: kỹ năng %s chưa có tên" % [id, key])
		if String(skill.get("target", "")).is_empty():
			errors.append("%s: kỹ năng %s chưa có mục tiêu" % [id, key])
		if key in ["s1", "s2"] and not skill.has("cd"):
			errors.append("%s: kỹ năng %s chưa có hồi chiêu" % [id, key])
	for key in ["passive"] + SKILL_KEYS:
		if not profile.get(key) is Dictionary:
			errors.append("%s: thiếu mô tả %s" % [id, key])
	return errors
