extends CharacterKit
## Reiju (bản nháp) — Hỗ trợ / Hấp thụ DoT & Gương Độc (SSR).
## Miễn nhiễm Poison. Đầu mỗi hiệp (trước tick DoT): hấp thụ và xóa 1 DoT trên đồng đội khác
## (ưu tiên Poison rồi tỷ lệ HP thấp nhất) -> +1 Poison Absorption (1/hiệp, tối đa 2).
## S1: chọn tối đa 2 đồng đội (nhiều DoT nhất, rồi HP% thấp nhất), xóa 1 DoT và hồi 50% MAG; không ai có DoT hoặc thiếu HP -> AI bỏ qua.
## S2: Lá Chắn 100% MAG + Gương Độc 2 lượt cho đồng đội Công chính cao nhất và đồng đội yếu nhất (không trùng); 1 lần kích hoạt/hiệp cho toàn bộ Gương Độc của Reiju.
## Tuyệt kỹ: không gây sát thương trực tiếp; 85% áp 1 tầng Poison toàn địch; tiêu tối đa 2 Poison Absorption xóa 1 DoT trên từng đồng đội khác nhau.

const MAX_ABSORB := 2
const S1_HEAL_MAG := 0.50
const S2_SHIELD_MAG := 1.00
const DOT_TYPES := ["poison", "burn", "magma_scorch", "bleed", "shock"]


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["poison_absorption"] = 0
	u["reiju_absorb_round"] = -1
	u["mirror_trigger_round"] = -1


func is_immune_to(_b: Node, _u: Dictionary, kind: String) -> bool:
	return kind == "poison"


func _count_dots(u: Dictionary) -> int:
	var c := 0
	for f in u["fx"]:
		var t := String(f.get("t", ""))
		if t == "poison":
			c += int(f.get("stacks", 1))
		elif t in DOT_TYPES:
			c += 1
	return c


func _remove_one_dot(u: Dictionary) -> bool:
	for f in u["fx"]:
		if String(f.get("t", "")) == "poison":
			var st: int = int(f.get("stacks", 1))
			if st > 1:
				f["stacks"] = st - 1
				var srcs: Array = Array(f.get("sources", [])).duplicate()
				if not srcs.is_empty():
					srcs.pop_back()
					f["sources"] = srcs
					if not srcs.is_empty():
						f["source_uid"] = int(srcs[srcs.size() - 1])
			else:
				u["fx"].erase(f)
			return true
	for f in u["fx"]:
		if String(f.get("t", "")) in DOT_TYPES:
			u["fx"].erase(f)
			return true
	return false


func _pick_dot_ally(b: Node, candidates: Array) -> Dictionary:
	var with_dot: Array = candidates.filter(func(a: Dictionary) -> bool: return _count_dots(a) > 0)
	if with_dot.is_empty():
		return {}
	with_dot.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var px: bool = b.has_fx(x, "poison")
		var py: bool = b.has_fx(y, "poison")
		if px != py:
			return px
		var rx: float = b.hp_frac(x)
		var ry: float = b.hp_frac(y)
		if not is_equal_approx(rx, ry):
			return rx < ry
		return int(x.get("slot", 0)) < int(y.get("slot", 0))
	)
	return with_dot[0]


func on_round_start(b: Node, u: Dictionary, _round_num: int) -> void:
	if not u["alive"] or int(u.get("reiju_absorb_round", -1)) == int(b.current_round):
		return
	var others: Array = b.alive_units(int(u["team"])).filter(func(a: Dictionary) -> bool:
		return int(a["uid"]) != int(u["uid"])
	)
	var picked: Dictionary = _pick_dot_ally(b, others)
	if picked.is_empty():
		return
	if _remove_one_dot(picked):
		u["reiju_absorb_round"] = int(b.current_round)
		var cur: int = int(u["stacks"].get("poison_absorption", 0))
		if cur < MAX_ABSORB:
			u["stacks"]["poison_absorption"] = cur + 1
		b.float_text(b.popup_pos(u), "Hấp thụ độc x%d" % int(u["stacks"]["poison_absorption"]), Color(0.9, 0.45, 0.85), 18)


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key != "s1":
		return true
	for ally in b.alive_units(int(u["team"])):
		if _count_dots(ally) > 0 or int(ally["hp"]) < int(ally["max_hp"]):
			return true
	return false


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "s1":
		var ranked: Array = allies.duplicate()
		ranked.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var dx: int = _count_dots(x)
			var dy: int = _count_dots(y)
			if dx != dy:
				return dx > dy
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		var heal_amt: float = b.attack_power(u, "mag") * S1_HEAL_MAG
		for ally in ranked.slice(0, mini(2, ranked.size())):
			_remove_one_dot(ally)
			b.heal_unit(u, ally, heal_amt)
	elif key == "s2":
		if allies.is_empty():
			return
		# Đồng đội Công chính cao nhất (hòa -> HP% thấp hơn -> ô nhỏ hơn).
		var best_pow: Dictionary = allies[0]
		for a in allies:
			var p: float = b.get_stat(a, String(a["main"]))
			var bp: float = b.get_stat(best_pow, String(best_pow["main"]))
			if p > bp or (is_equal_approx(p, bp) and (b.hp_frac(a) < b.hp_frac(best_pow) or (is_equal_approx(b.hp_frac(a), b.hp_frac(best_pow)) and int(a.get("slot", 0)) < int(best_pow.get("slot", 0))))):
				best_pow = a
		var chosen: Array = [best_pow]
		# Đồng đội yếu nhất khác người đầu (tránh trùng tiêu chí).
		var rest: Array = allies.filter(func(a: Dictionary) -> bool: return int(a["uid"]) != int(best_pow["uid"]))
		if not rest.is_empty():
			var weakest: Dictionary = rest[0]
			for a in rest:
				var r: float = b.hp_frac(a)
				var wr: float = b.hp_frac(weakest)
				if r < wr or (is_equal_approx(r, wr) and int(a.get("slot", 0)) < int(weakest.get("slot", 0))):
					weakest = a
			chosen.append(weakest)
		var shield_amt: int = int(round(b.attack_power(u, "mag") * S2_SHIELD_MAG))
		for ally in chosen:
			b.add_shield_layer(ally, "reiju_toxic_sting", shield_amt, 2)
			b.add_fx(ally, {"t": "poison_mirror", "turns": 2, "source_uid": int(u["uid"]), "draft_mirror": true, "chance": 0.85, "label": "Gương Độc"})
	elif key == "ult":
		for e in b.alive_units(1 - int(u["team"])):
			b.apply_status(u, e, {"t": "poison", "stacks": 1, "turns": 2, "chance": 0.85, "cap_pct": 0.6})
		var avail: int = mini(2, int(u["stacks"].get("poison_absorption", 0)))
		var pool: Array = allies.duplicate()
		for _i in avail:
			var picked: Dictionary = _pick_dot_ally(b, pool)
			if picked.is_empty():
				break
			if _remove_one_dot(picked):
				u["stacks"]["poison_absorption"] = maxi(0, int(u["stacks"].get("poison_absorption", 0)) - 1)
				pool.erase(picked)
