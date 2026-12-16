extends CharacterKit
## Perona — Khống chế / Giảm sát thương trực tiếp (SSR, MAG).
## Nội tại Hollow Hollow Fruit:
## - Negative giảm sát thương trực tiếp gây ra: nhẹ -10%, vừa -15%, mạnh -20% (2 lượt, không ảnh hưởng DoT).
## - Nếu lúc áp dụng mục tiêu đang có >= 1 buff tạm thời có thể xóa (is_dispellable_buff) hoặc Lá Chắn còn hiệu lực ->
##   nâng Negative thêm 1 mức (nhẹ -> vừa, vừa -> mạnh). Giữ nguyên mức kể cả khi buff/khiên mất sau đó;
##   tái áp dụng làm mới thời hạn và giữ mức mạnh hơn, không tự cộng dồn.
## Đánh thường: 67.5% MAG, không Xuyên hàng.
## S1: Xuyên hàng, 90% MAG lên địch Công chính cao nhất (ưu tiên có buff tạm thời có thể xóa hoặc Lá Chắn), 85% Negative mức vừa (2 lượt).
## S2: 105% MAG lên hàng có nhiều địch có buff tạm thời có thể xóa hoặc Lá Chắn nhất, 60% Negative mức nhẹ (2 lượt).
## Tuyệt kỹ: bỏ qua che chắn, không sát thương; chọn tối đa 2 địch Công chính cao nhất (ưu tiên có buff/khiên),
## kiểm tra riêng 85% Negative mức vừa (2 lượt) và 60% giảm 12 điểm % Chính xác (1 lượt).

const NEG_PCT := {1: -0.10, 2: -0.15, 3: -0.20}
const S1_CHANCE := 0.85
const S2_CHANCE := 0.60
const ULT_NEG_CHANCE := 0.85
const ULT_ACC_CHANCE := 0.60
const ULT_ACC_DOWN := -0.12
const NEG_LABEL := "Negative"


func _has_buff_or_shield(b: Node, target: Dictionary) -> bool:
	if int(target.get("shield", 0)) > 0:
		return true
	for f in target["fx"]:
		if b.is_dispellable_buff(f):
			return true
	return false


func _apply_negative(b: Node, a: Dictionary, t: Dictionary, base_tier: int, chance: float) -> void:
	if not t["alive"]:
		return
	if not b.status_chance_succeeds(a, t, chance):
		return
	var tier: int = mini(3, base_tier + (1 if _has_buff_or_shield(b, t) else 0))
	var pct: float = float(NEG_PCT[tier])
	var eff_turns: int = 2 + (1 if int(t["uid"]) == int(b.current_uid) else 0)
	for f in t["fx"]:
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == "dealt_direct" and String(f.get("label", "")) == NEG_LABEL:
			f["pct"] = minf(float(f.get("pct", 0.0)), pct) # Giữ mức giảm mạnh hơn (âm hơn)
			f["turns"] = maxi(int(f.get("turns", 0)), eff_turns)
			return
	b.add_fx(t, {"t": "mod", "stat": "dealt_direct", "pct": pct, "turns": 2, "label": NEG_LABEL})
	b.float_text(b.popup_pos(t), "Negative %d%%!" % int(round(pct * 100.0)), Color(0.95, 0.55, 0.85), 20)


func _rank_by_buff_then_power(b: Node, enemies: Array) -> Array:
	var out: Array = enemies.duplicate()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var bx: bool = _has_buff_or_shield(b, x)
		var by: bool = _has_buff_or_shield(b, y)
		if bx != by:
			return bx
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
	return out


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		return [_rank_by_buff_then_power(b, enemies)[0]]
	if key == "s2":
		var front: Array = []
		var back: Array = []
		for e in enemies:
			if b.is_front_slot(int(e.get("slot", 0))):
				front.append(e)
			else:
				back.append(e)
		if front.is_empty():
			return back
		if back.is_empty():
			return front
		var fb := 0
		var bb := 0
		var fhp := 0.0
		var bhp := 0.0
		for e in front:
			if _has_buff_or_shield(b, e):
				fb += 1
			fhp += b.hp_frac(e)
		for e in back:
			if _has_buff_or_shield(b, e):
				bb += 1
			bhp += b.hp_frac(e)
		if fb != bb:
			return front if fb > bb else back
		if front.size() != back.size():
			return front if front.size() > back.size() else back
		if not is_equal_approx(fhp, bhp):
			return front if fhp < bhp else back
		return front
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "s1":
		_apply_negative(b, a, t, 2, S1_CHANCE)
	elif key == "s2":
		_apply_negative(b, a, t, 1, S2_CHANCE)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "ult" or not u["alive"]:
		return
	var ranked := _rank_by_buff_then_power(b, b.alive_units(1 - int(u["team"])))
	for i in range(mini(2, ranked.size())):
		var e: Dictionary = ranked[i]
		if not e["alive"]:
			continue
		_apply_negative(b, u, e, 2, ULT_NEG_CHANCE)
		if b.status_chance_succeeds(u, e, ULT_ACC_CHANCE):
			b.add_fx(e, {"t": "mod", "stat": "accuracy", "pct": ULT_ACC_DOWN, "turns": 1, "label": "Chính xác-12%"})
