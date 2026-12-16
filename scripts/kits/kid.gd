extends CharacterKit
## Eustass Kid — Khống chế / Hoán đổi vị trí (SP, ATK).
## Nội tại Jiki Jiki no Mi: khi Magnetic Assign hoán đổi thành công (tối đa 1 lần/trận, không khôi phục khi hồi sinh),
## địch bị kéo từ hàng sau lên hàng trước lập tức chịu -15% DEF trong 2 lượt không kiểm tra Kháng lần hai.
## Đánh thường: 67.5% ATK lên 1 địch hợp lệ.
## S1: 82.5% ATK lên cột đông nhất (tổng HP% thấp hơn -> chỉ số cột nhỏ hơn), 85% giảm 8% SPD (2 lượt).
## S2 (Magnetic Assign):
## - Chưa hoán đổi: bỏ qua che chắn, chọn cột có đủ 2 địch và hàng sau Công chính > hàng trước (ưu tiên hàng sau Công chính cao nhất -> chỉ số cột nhỏ hơn),
##   85% tỷ lệ hoán đổi ngay 2 vị trí (thất bại giữ quyền nhưng vào hồi chiêu; không có cột hợp lệ -> AI bỏ qua).
## - Đã hoán đổi: gây 112.5% ATK lên cột tổng Công chính cao nhất (tổng HP% thấp hơn -> chỉ số cột nhỏ hơn), 85% giảm 8% DEF (2 lượt).
## Tuyệt kỹ: 187.5% ATK lên cột tổng Công chính cao nhất, 85% Câm lặng (1 lượt).

const PASSIVE_DEF_DOWN := -0.15
const S1_CHANCE := 0.85
const S1_SPD_DOWN := -0.08
const S2_SWAP_CHANCE := 0.85
const S2_ALT_MULT := 1.125
const S2_ALT_CHANCE := 0.85
const S2_ALT_DEF_DOWN := -0.08
const ULT_SILENCE_CHANCE := 0.85


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["kid_swap_used"] = false


func _find_swap_column(b: Node, u: Dictionary) -> Dictionary:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	var best: Dictionary = {}
	var best_back_power := -1.0
	for col in range(3):
		var front_u: Dictionary = {}
		var back_u: Dictionary = {}
		for e in enemies:
			var s: int = int(e.get("slot", 0))
			if s % 3 == col:
				if b.is_front_slot(s):
					front_u = e
				else:
					back_u = e
		if front_u.is_empty() or back_u.is_empty():
			continue
		var bp: float = b.get_stat(back_u, String(back_u["main"]))
		var fp: float = b.get_stat(front_u, String(front_u["main"]))
		if bp > fp + 1e-6 and bp > best_back_power + 1e-6:
			best_back_power = bp
			best = {"front": front_u, "back": back_u, "col": col}
	return best


func _pick_col_crowded(b: Node, enemies: Array) -> Array:
	var best_col := -1
	var best_count := -1
	var best_hp_sum := INF
	for col in range(3):
		var col_u: Array = []
		var hp_sum := 0.0
		for e in enemies:
			if int(e.get("slot", 0)) % 3 == col:
				col_u.append(e)
				hp_sum += b.hp_frac(e)
		if col_u.is_empty():
			continue
		if col_u.size() > best_count or (col_u.size() == best_count and hp_sum < best_hp_sum - 1e-6):
			best_col = col
			best_count = col_u.size()
			best_hp_sum = hp_sum
	var out: Array = []
	for e in enemies:
		if int(e.get("slot", 0)) % 3 == best_col:
			out.append(e)
	return out


func _pick_col_by_power(b: Node, enemies: Array) -> Array:
	var best_col := -1
	var best_power := -1.0
	var best_hp_sum := INF
	for col in range(3):
		var col_u: Array = []
		var p_sum := 0.0
		var hp_sum := 0.0
		for e in enemies:
			if int(e.get("slot", 0)) % 3 == col:
				col_u.append(e)
				p_sum += b.get_stat(e, String(e["main"]))
				hp_sum += b.hp_frac(e)
		if col_u.is_empty():
			continue
		if p_sum > best_power + 1e-6 or (is_equal_approx(p_sum, best_power) and hp_sum < best_hp_sum - 1e-6):
			best_col = col
			best_power = p_sum
			best_hp_sum = hp_sum
	var out: Array = []
	for e in enemies:
		if int(e.get("slot", 0)) % 3 == best_col:
			out.append(e)
	return out


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "s2":
		if not bool(u.get("kid_swap_used", false)):
			return not _find_swap_column(b, u).is_empty()
		return not b.alive_units(1 - int(u["team"])).is_empty()
	return true


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		return _pick_col_crowded(b, enemies)
	if key == "ult":
		return _pick_col_by_power(b, enemies)
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "s1":
		if b.status_chance_succeeds(a, t, S1_CHANCE):
			b.apply_status(a, t, {"t": "mod", "stat": "spd", "pct": S1_SPD_DOWN, "turns": 2, "guaranteed": true, "label": "SPD-8%"})
	elif key == "ult":
		b.apply_status(a, t, {"t": "silence", "turns": 1, "chance": ULT_SILENCE_CHANCE})


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "s2" or not u["alive"]:
		return
	if not bool(u.get("kid_swap_used", false)):
		var pair := _find_swap_column(b, u)
		if pair.is_empty():
			return
		var front_u: Dictionary = pair["front"]
		var back_u: Dictionary = pair["back"]
		if b.status_chance_succeeds(u, back_u, S2_SWAP_CHANCE):
			u["kid_swap_used"] = true
			b.swap_unit_slots(front_u, back_u)
			b.add_fx(back_u, {"t": "mod", "stat": "def", "pct": PASSIVE_DEF_DOWN, "turns": 2, "label": "Magnetic Assign · DEF-15%"})
			b.float_text(b.popup_pos(back_u), "Hoán đổi!", Color(0.95, 0.35, 0.35), 22)
	else:
		var enemies: Array = b.alive_units(1 - int(u["team"]))
		if enemies.is_empty():
			return
		var col_targets := _pick_col_by_power(b, enemies)
		var alt_sk := {"_key": "s2", "target": "enemy_column"}
		for e in col_targets:
			if not e["alive"]:
				continue
			var dmg: int = b.deal_damage(u, e, "atk", b.skill_mult(u, e, alt_sk, S2_ALT_MULT), 0.0, {"skill_key": "s2", "is_multi_target_skill": true, "area": true})
			if dmg > 0 and e["alive"] and b.status_chance_succeeds(u, e, S2_ALT_CHANCE):
				b.add_fx(e, {"t": "mod", "stat": "def", "pct": S2_ALT_DEF_DOWN, "turns": 2, "label": "DEF-8%"})
