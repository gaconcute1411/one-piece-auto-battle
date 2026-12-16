extends CharacterKit
## Katakuri — Sát thủ / Haki Quan Sát (SP, ATK).
## Nội tại Future Sight:
## - Trước mỗi hành động tấn công, chọn địch chưa hành động trong hiệp có nộ cao nhất (nếu không còn thì địch có nộ cao nhất;
##   bằng nộ ưu tiên Công chính cao nhất -> HP% thấp nhất -> ô nhỏ nhất).
## - Sau Khiêu khích và Chặn đòn, chốt trạng thái của mục tiêu thực tế cho cả hành động:
##   + chưa hành động trong hiệp -> +12 điểm % Chí mạng;
##   + đã đầy nộ (>= 100) -> +20% sát thương trực tiếp (ngoài trần hệ số kỹ năng).
##   Hai điều kiện độc lập, giữ nguyên suốt hành động, không kích từ phản công.
## Đánh thường: Xuyên hàng, 90% ATK.
## S1: Xuyên hàng, 120% ATK, bỏ qua 15% DEF.
## S2: Xuyên hàng, 170% ATK chia 2 hit; nếu mục tiêu thực tế chưa hành động trong hiệp lúc chốt -> cả 2 hit không cấp nộ do bị đánh.
## Tuyệt kỹ: Xuyên hàng, 340% ATK, bỏ qua 25% DEF.

const UNACTED_CRIT := 0.12
const FULL_ENERGY_DEALT := 0.20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["kata_action_id"] = -1
	u["kata_unacted"] = false
	u["kata_full_energy"] = false


func _pick_predicted(b: Node, u: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var unacted: Array = []
	for e in enemies:
		if not b.has_acted_this_round(e):
			unacted.append(e)
	var pool: Array = unacted if not unacted.is_empty() else enemies.duplicate()
	pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var ex: int = int(x["energy"])
		var ey: int = int(y["energy"])
		if ex != ey:
			return ex > ey
		var px: float = b.get_stat(x, String(x["main"]))
		var py: float = b.get_stat(y, String(y["main"]))
		if not is_equal_approx(px, py):
			return px > py
		var rx: float = b.hp_frac(x)
		var ry: float = b.hp_frac(y)
		if not is_equal_approx(rx, ry):
			return rx < ry
		return int(x.get("slot", 0)) < int(y.get("slot", 0))
	)
	return [pool[0]]


func pick_targets(b: Node, u: Dictionary, _key: String, _sk: Dictionary) -> Array:
	return _pick_predicted(b, u)


func _resolve_actual_target(b: Node, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)) or bool(opts.get("area", false)) or bool(opts.get("redirected", false)):
		return t
	var info: Dictionary = b.find_block_interceptor(t, opts)
	if info.has("protector"):
		return info["protector"]
	return t


func modify_outgoing(b: Node, a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if int(a.get("kata_action_id", -1)) != int(b.action_id):
		var actual: Dictionary = _resolve_actual_target(b, t, opts)
		a["kata_action_id"] = int(b.action_id)
		a["kata_unacted"] = not b.has_acted_this_round(actual)
		a["kata_full_energy"] = int(actual["energy"]) >= 100
	var out: Dictionary = {}
	if bool(a.get("kata_unacted", false)):
		out["crit"] = UNACTED_CRIT
	if bool(a.get("kata_full_energy", false)):
		out["dealt"] = FULL_ENERGY_DEALT
	if String(opts.get("skill_key", "")) == "s2" and bool(a.get("kata_unacted", false)):
		out["no_hit_energy"] = true
	return out
