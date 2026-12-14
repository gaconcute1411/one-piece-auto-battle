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

static var _cache: Dictionary = {}
static var _default: CharacterKit = null


## Kit của nhân vật `id`: nạp `scripts/kits/<id>.gd` nếu có, không thì bản mặc định.
static func for_character(id: String) -> CharacterKit:
	if _cache.has(id):
		return _cache[id]
	var path := "%s/%s.gd" % [KIT_DIR, id]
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
	_cache[id] = kit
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


# --- Ra đòn -----------------------------------------------------------------

## Cuối mỗi kỹ năng của `u`, sau khi phần số liệu đã xử lý xong.
func on_cast(_b: Node, _u: Dictionary, _key: String, _sk: Dictionary, _targets: Array) -> void:
	pass

## Called for every unit after an action's cast resolves, including units that reacted during it.
func on_action_end(_b: Node, _u: Dictionary, _action_id: int) -> void:
	pass
