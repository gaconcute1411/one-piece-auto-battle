extends CharacterKit
## Blackbeard / teach (bản nháp) — Pháp sư / Phá khiên & Xóa buff (SP, MAG).
## Đánh thường: 90% MAG lên địch hợp lệ, ưu tiên mục tiêu có Lá Chắn lớn nhất.
## Nội tại Yami Yami no Mi: bắt đầu với 1 Darkness Core (tối đa 2 tầng). Mỗi hành động (trừ Tuyệt kỹ)
## gây sát thương lên Lá Chắn hoặc thực sự xóa buff địch nhận +1 tầng (1 tầng/hành động).
## S1 (Kurouzu): 90% MAG lên địch hợp lệ có nhiều buff có thể xóa nhất, 85% xóa 1 buff (ưu tiên phòng thủ). Không Xuyên hàng.
## S2 (Black Hole): 97.5% MAG toàn địch, 85% giảm 25% hiệu quả Lá Chắn nhận vào trong 2 lượt.
## Tuyệt kỹ: 210% MAG toàn địch, tiêu hao toàn bộ Darkness Core để tăng sát thương riêng lên Lá Chắn
## (+35% với 1 tầng, +50% với 2 tầng; không tràn sang HP). Tuyệt kỹ không tự tái tạo Darkness Core.

const CORE_MAX := 2
const S1_DISPEL_CHANCE := 0.85
const S2_SHIELD_DOWN_CHANCE := 0.85
const S2_SHIELD_DOWN_PCT := -0.25
const ULT_SHIELD_MULT_1 := 1.35
const ULT_SHIELD_MULT_2 := 1.50


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["darkness_core"] = 1
	u["teach_ult_action_id"] = -1
	u["teach_ult_shield_mult"] = 1.0


func _dispellable_count(b: Node, unit: Dictionary) -> int:
	var c := 0
	for f in unit["fx"]:
		if b.is_dispellable_buff(f):
			c += 1
	return c


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var pool: Array = b.frontline(enemies)
	if key == "basic":
		pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var sx: int = int(x.get("shield", 0))
			var sy: int = int(y.get("shield", 0))
			if sx != sy:
				return sx > sy
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return [pool[0]]
	if key == "s1":
		pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var bx: int = _dispellable_count(b, x)
			var by: int = _dispellable_count(b, y)
			if bx != by:
				return bx > by
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return [pool[0]]
	return []


func on_action_start(b: Node, u: Dictionary, key: String) -> void:
	if key != "ult":
		return
	u["teach_ult_action_id"] = int(b.action_id)
	var cores: int = int(u["stacks"].get("darkness_core", 0))
	if cores >= 2:
		u["stacks"]["darkness_core"] = 0
		u["teach_ult_shield_mult"] = ULT_SHIELD_MULT_2
	elif cores == 1:
		u["stacks"]["darkness_core"] = 0
		u["teach_ult_shield_mult"] = ULT_SHIELD_MULT_1
	else:
		u["teach_ult_shield_mult"] = 1.0


func modify_outgoing(b: Node, a: Dictionary, _t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)) or String(opts.get("skill_key", "")) != "ult":
		return {}
	if int(a.get("teach_ult_action_id", -1)) != int(b.action_id):
		on_action_start(b, a, "ult")
	var mult: float = float(a.get("teach_ult_shield_mult", 1.0))
	if mult > 1.0:
		return {"shield_damage_mult": mult}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "s1":
		if b.status_chance_succeeds(a, t, S1_DISPEL_CHANCE):
			b.dispel_list(t, 1, true)
	elif key == "s2":
		if b.status_chance_succeeds(a, t, S2_SHIELD_DOWN_CHANCE):
			b.add_fx(t, {"t": "mod", "stat": "shield_value", "pct": S2_SHIELD_DOWN_PCT, "turns": 2, "label": "Giảm Lá Chắn 25%"})


func on_action_resolved(_b: Node, u: Dictionary, actor: Dictionary, summary: Dictionary) -> void:
	if not u["alive"] or int(actor["uid"]) != int(u["uid"]):
		return
	# Tuyệt kỹ không tự tái tạo Darkness Core từ những Lá Chắn chính nó vừa phá.
	if String(summary.get("skill_key", "")) == "ult":
		return
	if int(summary.get("shield_dmg_total", 0)) > 0 or int(summary.get("dispelled_count", 0)) > 0:
		u["stacks"]["darkness_core"] = mini(CORE_MAX, int(u["stacks"].get("darkness_core", 0)) + 1)
