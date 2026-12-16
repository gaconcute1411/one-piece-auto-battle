class_name CharacterKit
extends RefCounted
## Script kỹ năng riêng của một nhân vật.
##
## Kỹ năng gồm hai phần:
## - Số liệu và các khối dùng chung (sát thương, hiệu ứng, Lá Chắn, Khiêu khích, Hộ vệ, Chặn đòn,
##   Tích sát thương...) khai báo trong `data/characters/<id>.tres`, battle.gd tự xử lý.
## - Cơ chế độc nhất của nhân vật viết trong `scripts/kits/<id>.gd`, kế thừa lớp này và ghi đè
##   các móc bên dưới. Nhân vật không có file riêng dùng bản mặc định (không làm gì).
##
## Mọi móc nhận `b` là node trận đấu (battle.gd) để gọi các hàm chung như `b.add_fx`,
## `b.deal_damage`, `b.apply_damage`, `b.add_shield`, `b.float_text`, `b.add_log`.
## Trạng thái riêng lưu thẳng trên dictionary của nhân vật (`u`), không lưu trong kit:
## một kit dùng chung cho mọi bản sao của cùng nhân vật trong trận.

const KIT_DIR := "res://scripts/kits"
const DRAFT_KIT_DIR := "res://scripts/kits_draft"

static var _cache: Dictionary = {}
static var _draft_cache: Dictionary = {}
static var _default: CharacterKit = null


## Kit của nhân vật `id`: nạp `scripts/kits/<id>.gd` (hoặc `scripts/kits_draft/<id>.gd` khi `draft = true`) nếu có, không thì bản mặc định.
## Bộ nhớ đệm bản nháp tách biệt hoàn toàn với bản thật.
static func for_character(id: String, draft: bool = false) -> CharacterKit:
	var cache: Dictionary = _draft_cache if draft else _cache
	if cache.has(id):
		return cache[id]
	var dir := DRAFT_KIT_DIR if draft else KIT_DIR
	var path := "%s/%s.gd" % [dir, id]
	# Nhân vật đã vào game bằng luật mới chỉ có một kit, nằm ở KIT_DIR.
	if draft and not ResourceLoader.exists(path):
		path = "%s/%s.gd" % [KIT_DIR, id]
	var kit: CharacterKit = null
	if ResourceLoader.exists(path):
		var script: Script = load(path)
		if script != null:
			kit = script.new() as CharacterKit
		if kit == null:
			push_error("%s phải kế thừa CharacterKit" % path)
	if kit == null:
		if _default == null:
			_default = CharacterKit.new()
		kit = _default
	cache[id] = kit
	return kit


# --- Vòng đời ---------------------------------------------------------------

## Khi tạo nhân vật: khởi tạo trạng thái riêng trên `u`.
func setup_unit(_b: Node, _u: Dictionary) -> void:
	pass

## Đầu trận, sau khi cả hai đội đã vào sân: nội tại khởi đầu.
func on_battle_start(_b: Node, _u: Dictionary) -> void:
	pass

## Đầu mỗi hiệp (gọi cả khi nhân vật đã gục; tự kiểm tra `u["alive"]` nếu cần).
func on_round_start(_b: Node, _u: Dictionary, _round_num: int) -> void:
	pass

## Sau mỗi hành động: kiểm tra nội tại theo ngưỡng HP.
func on_passive_check(_b: Node, _u: Dictionary) -> void:
	pass

## Cuối mỗi lượt của nhân vật (sau khi Lá Chắn theo lớp đã trừ thời hạn, trước khi hiệu ứng trừ thời hạn).
func on_turn_end(_b: Node, _u: Dictionary) -> void:
	pass

## Một lớp Lá Chắn của nhân vật kết thúc (xem battle.gd add_shield_layer).
## reason: "broken" | "expired" | "removed" | "replaced"; source_uid là người phá (khi "broken").
func on_shield_layer_end(_b: Node, _u: Dictionary, _layer_id: String, _reason: String, _source_uid: int) -> void:
	pass

## Khi nhân vật gục.
func on_death(_b: Node, _u: Dictionary) -> void:
	pass


# --- Chỉ số -----------------------------------------------------------------

## Phần trăm cộng thêm vào chỉ số `stat` (ví dụ 0.12 = +12%).
func stat_bonus(_b: Node, _u: Dictionary, _stat: String) -> float:
	return 0.0

## Aura cộng thêm vào chỉ số `stat` của đồng đội khác `ally` khi `owner` còn sống.
func ally_stat_bonus(_b: Node, _owner: Dictionary, _ally: Dictionary, _stat: String) -> float:
	return 0.0

## Cộng vào hệ số sát thương nhận vào của `t` khi bị `a` đánh (âm = giảm sát thương).
func taken_bonus(_b: Node, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> float:
	return 0.0


# --- Nhận đòn ---------------------------------------------------------------

## Sửa sát thương cuối cùng `t` sắp nhận từ một đòn của `a` (sau Hộ vệ/Chặn đòn, trước Lá Chắn).
func modify_incoming(_b: Node, _a: Dictionary, _t: Dictionary, dmg: int, _opts: Dictionary) -> int:
	return dmg

## `owner` (còn sống) sửa phần sát thương một đồng đội khác `t` sắp nhận từ đòn trực tiếp của `a`
## (sau Hộ vệ/Chặn đòn, trước kit của t và trước Lá Chắn). Không gọi cho DoT, phản đòn hay phần nhận thay.
func modify_ally_incoming(_b: Node, _owner: Dictionary, _a: Dictionary, _t: Dictionary, dmg: int, _opts: Dictionary) -> int:
	return dmg

## `owner` (còn sống, có thể là chính `t`) sửa sát thương trực tiếp lên `t` SAU bước Hộ vệ/Chặn đòn, trước Lá Chắn.
func modify_ally_post_redirect(_b: Node, _owner: Dictionary, _a: Dictionary, _t: Dictionary, dmg: int, _opts: Dictionary) -> int:
	return dmg

## `owner` (còn sống, có thể là chính `t`) sửa Crit Rate / Crit Damage của đòn trực tiếp nhắm vào `t` (trả về {crit, crit_dmg}).
func modify_ally_incoming_crit(_b: Node, _owner: Dictionary, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> Dictionary:
	return {}

## Sau khi đòn của `a` đã trừ vào `t` (`old_shield` là Lá Chắn trước đòn).
func after_hit_taken(_b: Node, _a: Dictionary, _t: Dictionary, _dmg: int, _old_shield: int, _opts: Dictionary) -> void:
	pass

## Khi `t` sắp mất `amount` sau Lá Chắn (mọi nguồn, kể cả sát thương theo thời gian).
## Trả về lượng thực sự trừ vào HP.
func before_hp_loss(_b: Node, _t: Dictionary, amount: int, _source_uid: int) -> int:
	return amount

## Sau khi HP của `t` đã giảm (mọi nguồn).
func after_hp_loss(_b: Node, _t: Dictionary, _hp_lost: int, _source_uid: int) -> void:
	pass

## A direct, non-extra hit has finished applying HP loss to its actual recipient.
func after_direct_hp_loss(_b: Node, _a: Dictionary, _t: Dictionary, _hp_lost: int, _opts: Dictionary) -> void:
	pass

## Phản ứng khi `t` bị `a` đánh trúng bằng một đòn thường hoặc kỹ năng (không tính đòn phụ).
func on_hit_by(_b: Node, _a: Dictionary, _t: Dictionary, _dmg: int) -> void:
	pass

## Gọi khi `t` né trọn một hit trực tiếp của `a`.
func on_dodge(_b: Node, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> void:
	pass


# --- Ra đòn -----------------------------------------------------------------

## Chọn mục tiêu riêng trước bước Khiêu khích. Trả về mảng rỗng để dùng cách chọn mặc định.
func pick_targets(_b: Node, _u: Dictionary, _key: String, _sk: Dictionary) -> Array:
	return []

## Sửa các kênh sát thương gây ra của `a` lên `t`, gọi một lần mỗi hit trước khi tính sát thương.
## Các khóa tùy chọn: dealt (cộng vào kênh sát thương gây ra, ngoài trần skill_mult), ignore_def, crit, crit_dmg, force_crit.
func modify_outgoing(_b: Node, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> Dictionary:
	return {}

## `owner` sửa kênh sát thương trực tiếp của đồng đội khác `a` lên `t` (tính ngoài trần hệ số kỹ năng).
func modify_ally_outgoing(_b: Node, _owner: Dictionary, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> Dictionary:
	return {}

## Cuối mỗi kỹ năng của `u`, sau khi phần số liệu đã xử lý xong.
func on_cast(_b: Node, _u: Dictionary, _key: String, _sk: Dictionary, _targets: Array) -> void:
	pass

## Kiểm tra AI có được phép dùng kỹ năng `key` ở thời điểm hiện tại không (trả về false để bỏ qua không vào hồi chiêu).
func can_cast(_b: Node, _u: Dictionary, _key: String, _sk: Dictionary) -> bool:
	return true

## Gọi đầu mỗi hành động trong perform() sau khi tạo action_summary, trước khi chọn mục tiêu (kể cả khi Hỗn Loạn / Khiêu khích).
func on_action_start(_b: Node, _u: Dictionary, _key: String) -> void:
	pass

## Called for every unit after an action's cast resolves, including units that reacted during it.
func on_action_end(_b: Node, _u: Dictionary, _action_id: int) -> void:
	pass

## Gọi cho mọi nhân vật sau khi một hành động hoàn tất trọn vẹn với bảng tóm tắt `summary`
## ({action_id, actor_uid, actor_team, skill_key, had_direct_hit, hp_lost_by_uid, hp_before_by_uid, dodged_actor}).
func on_action_resolved(_b: Node, _u: Dictionary, _actor: Dictionary, _summary: Dictionary) -> void:
	pass


# --- Trạng thái & DoT -------------------------------------------------------

## Miễn nhiễm loại trạng thái `kind` (ví dụ "burn", "poison").
func is_immune_to(_b: Node, _u: Dictionary, _kind: String) -> bool:
	return false

## Sửa sát thương tick DoT do `source` tạo ra lên `victim`.
func modify_dot_damage(_b: Node, _source: Dictionary, _victim: Dictionary, _kind: String, dmg: int) -> int:
	return dmg

## Gọi sau khi một tick DoT do `source` tạo ra gây sát thương lên `victim`.
func on_dot_tick(_b: Node, _source: Dictionary, _victim: Dictionary, _kind: String, _dmg: int) -> void:
	pass

## Gọi cho mọi nhân vật sau khi bất kỳ nhân vật `victim` nào chịu tick DoT (`kind`, `dmg`).
func on_unit_dot_tick(_b: Node, _owner: Dictionary, _victim: Dictionary, _kind: String, _dmg: int) -> void:
	pass

## Gọi cho mọi nhân vật khi `victim` thực sự chịu một khống chế cứng (`label`, gồm cả 3 Chill -> Đóng Băng).
func on_hard_cc_applied(_b: Node, _owner: Dictionary, _source: Dictionary, _victim: Dictionary, _label: String) -> void:
	pass

## Gọi cho mọi nhân vật khi `victim` thực sự mất lượt vì khống chế cứng.
func on_hard_cc_turn_lost(_b: Node, _owner: Dictionary, _victim: Dictionary) -> void:
	pass


# --- Tiện ích chọn mục tiêu & kiểm tra đội dùng chung cho các kit ----------

## Chọn nhân vật có HP hiện tại thấp nhất; bằng HP -> tỷ lệ HP thấp hơn -> ô nhỏ hơn.
func pick_lowest_hp(b: Node, list: Array) -> Dictionary:
	if list.is_empty():
		return {}
	var best: Dictionary = list[0]
	for u in list:
		var uhp: int = int(u["hp"])
		var bhp: int = int(best["hp"])
		if uhp != bhp:
			if uhp < bhp:
				best = u
			continue
		var ur: float = b.hp_frac(u)
		var br: float = b.hp_frac(best)
		if not is_equal_approx(ur, br):
			if ur < br:
				best = u
			continue
		if int(u.get("slot", 0)) < int(best.get("slot", 0)):
			best = u
	return best


## Chọn nhân vật có tỷ lệ HP thấp nhất; bằng nhau -> ô nhỏ hơn.
func pick_weakest_ally(b: Node, list: Array) -> Dictionary:
	if list.is_empty():
		return {}
	var best: Dictionary = list[0]
	for u in list:
		var ur: float = b.hp_frac(u)
		var br: float = b.hp_frac(best)
		if not is_equal_approx(ur, br):
			if ur < br:
				best = u
			continue
		if int(u.get("slot", 0)) < int(best.get("slot", 0)):
			best = u
	return best


func any_ally_injured(b: Node, team: int) -> bool:
	for a in b.alive_units(team):
		if int(a["hp"]) < int(a["max_hp"]):
			return true
	return false


func any_ally_has_cleansable_debuff(b: Node, team: int) -> bool:
	for a in b.alive_units(team):
		for f in a["fx"]:
			if b.is_cleansable_debuff(f):
				return true
	return false


func any_ally_has_hard_cc(b: Node, team: int) -> bool:
	for a in b.alive_units(team):
		for f in a["fx"]:
			if b.is_hard_cc_effect(f):
				return true
	return false
