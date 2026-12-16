extends CharacterKit
## Luffy Gear 5 — Đấu sĩ / Tự giải debuff (UR Tier 1, ATK).
## Nội tại Warrior of Liberation:
## - Đầu hành động tấn công trực tiếp, nếu mang >= 1 debuff có thể thanh tẩy (trừ khống chế cứng) ->
##   tăng 20% sát thương trực tiếp cho toàn bộ hành động (ngoài trần hệ số kỹ năng, không cộng theo số debuff,
##   không kích từ phản công/đòn phụ, chốt đầu hành động).
## - Sau hành động nếu còn sống -> xóa 1 debuff thuộc nhóm này (1 lần/hiệp; ưu tiên:
##   1 Câm lặng -> 2 Khiêu khích -> 3 giảm ST gây ra -> 4 giảm Công chính -> 5 DoT -> 6 giảm hồi phục -> 7 phần còn lại).
## Đánh thường: 90% ATK, không Xuyên hàng.
## S1: 120% ATK lên địch hợp lệ có DEF thấp nhất, bỏ qua 15% DEF, không Xuyên hàng.
## S2: 140% ATK lên hàng trước địch (trống thì hàng sau), sau hành động tăng 12 điểm % Né tránh bản thân (2 lượt).
## Tuyệt kỹ: 210% ATK toàn địch, hưởng Warrior of Liberation đã chốt đầu hành động.

const LIB_DEALT := 0.20
const S2_EVASION := 0.12


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["luffy_lib_action_id"] = -1
	u["luffy_lib_active"] = false
	u["luffy_cleanse_round"] = -1


func _eligible_debuffs(b: Node, u: Dictionary) -> Array:
	var out: Array = []
	for f in u["fx"]:
		if b.is_cleansable_debuff(f) and not b.is_hard_cc_effect(f):
			out.append(f)
	return out


func _debuff_priority(b: Node, f: Dictionary) -> int:
	var k: String = String(f.get("t", ""))
	if k == "silence":
		return 1
	if k == "taunt":
		return 2
	if k == "mod":
		var st: String = String(f.get("stat", ""))
		if st in ["dealt", "dealt_direct"] and float(f.get("pct", 0.0)) < 0.0:
			return 3
		if st in ["atk", "atk_mag"] and float(f.get("pct", 0.0)) < 0.0:
			return 4
		if st == "heal_in" and float(f.get("pct", 0.0)) < 0.0:
			return 6
	if b.is_dot_effect(f):
		return 5
	return 7


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		var pool: Array = b.frontline(enemies)
		pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var dx: float = b.get_stat(x, "def")
			var dy: float = b.get_stat(y, "def")
			if not is_equal_approx(dx, dy):
				return dx < dy
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return [pool[0]]
	if key == "s2":
		return b.frontline(enemies)
	return []


func on_action_start(b: Node, u: Dictionary, _key: String) -> void:
	u["luffy_lib_action_id"] = int(b.action_id)
	u["luffy_lib_active"] = not _eligible_debuffs(b, u).is_empty()


func modify_outgoing(b: Node, a: Dictionary, _t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if int(a.get("luffy_lib_action_id", -1)) != int(b.action_id):
		a["luffy_lib_action_id"] = int(b.action_id)
		a["luffy_lib_active"] = not _eligible_debuffs(b, a).is_empty()
	if bool(a.get("luffy_lib_active", false)):
		return {"dealt": LIB_DEALT}
	return {}


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key == "s2" and u["alive"]:
		b.add_fx(u, {"t": "mod", "stat": "evasion", "pct": S2_EVASION, "turns": 2, "label": "Né+12%"})


func on_action_resolved(b: Node, u: Dictionary, actor: Dictionary, summary: Dictionary) -> void:
	if not u["alive"] or int(actor["uid"]) != int(u["uid"]):
		return
	if int(u.get("luffy_lib_action_id", -1)) != int(summary.get("action_id", -2)):
		return
	if int(u.get("luffy_cleanse_round", -1)) == int(b.current_round):
		return
	var debuffs := _eligible_debuffs(b, u)
	if debuffs.is_empty():
		return
	debuffs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return _debuff_priority(b, x) < _debuff_priority(b, y)
	)
	u["luffy_cleanse_round"] = int(b.current_round)
	u["fx"].erase(debuffs[0])
	b.float_text(b.popup_pos(u), "Giải phóng!", Color(1.0, 0.95, 0.75), 18)
	b.refresh_unit(u)
