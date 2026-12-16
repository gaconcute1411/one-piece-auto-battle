extends CharacterKit
## Uta — Hồi phục / Hồi máu phản ứng (UR Tier 1).
## Đánh thường: không gây sát thương, hồi 50% MAG cho đồng minh yếu nhất.
## Nội tại Voice of Hope (Encore): trạng thái kéo dài 2 lượt, tối đa 1/người, chốt 110% MAG lúc cấp.
## Khi đồng minh có Encore thực sự mất HP từ hành động trực tiếp của địch và vẫn còn sống ->
## tiêu hao Encore để hồi lượng đã chốt (1 người/hành động địch, ưu tiên HP% thấp nhất; tối đa 2 lần/hiệp cho toàn đội;
## vẫn hoạt động khi Uta đã gục; không kích từ DoT hoặc sát thương bị Lá Chắn chặn hoàn toàn).
## S1: hồi 50% MAG cho tối đa 2 đồng minh yếu nhất đang thiếu HP; tất cả đầy HP -> AI bỏ qua.
## S2: cấp Encore (2 lượt) cho tối đa 2 đồng minh yếu nhất chưa có trạng thái; tất cả đã có -> AI bỏ qua.
## Tuyệt kỹ: hồi 80% MAG cho toàn đội + cấp Encore (2 lượt) cho tối đa 2 đồng minh yếu nhất;
## nếu tất cả đầy HP và đã có Encore -> AI bỏ qua.

const BASIC_HEAL := 0.50
const ENCORE_HEAL := 1.10
const S1_HEAL := 0.50
const ULT_HEAL := 0.80


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["uta_encore_round"] = -1
	u["uta_encore_count"] = 0


func _sorted_weakest(b: Node, allies: Array) -> Array:
	var out: Array = allies.duplicate()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: float = b.hp_frac(x)
		var ry: float = b.hp_frac(y)
		if not is_equal_approx(rx, ry):
			return rx < ry
		return int(x.get("slot", 0)) < int(y.get("slot", 0))
	)
	return out


func _has_encore(unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if f["t"] == "encore":
			return true
	return false


func _grant_encore(b: Node, src: Dictionary, target: Dictionary) -> void:
	for i in range(target["fx"].size() - 1, -1, -1):
		if target["fx"][i]["t"] == "encore":
			target["fx"].remove_at(i)
	var amt: float = b.attack_power(src, "mag") * ENCORE_HEAL
	b.add_fx(target, {
		"t": "encore",
		"turns": 2,
		"fixed_amount": amt,
		"source_uid": int(src["uid"]),
		"label": "Encore",
	})


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "s1":
		for ally in allies:
			if int(ally["hp"]) < int(ally["max_hp"]):
				return true
		return false
	if key == "s2":
		for ally in allies:
			if not _has_encore(ally):
				return true
		return false
	if key == "ult":
		for ally in allies:
			if int(ally["hp"]) < int(ally["max_hp"]) or not _has_encore(ally):
				return true
		return false
	return true


func on_action_resolved(b: Node, u: Dictionary, _actor: Dictionary, summary: Dictionary) -> void:
	# Vẫn kích ngay cả khi Uta đã gục (lượng hồi đã chốt lúc cấp trạng thái).
	if int(summary.get("actor_team", -1)) == int(u["team"]):
		return
	if int(u.get("uta_encore_round", -1)) != int(b.current_round):
		u["uta_encore_round"] = int(b.current_round)
		u["uta_encore_count"] = 0
	if int(u.get("uta_encore_count", 0)) >= 2:
		return
	var hp_lost: Dictionary = summary.get("hp_lost_by_uid", {})
	var best: Dictionary = {}
	var best_fx_idx := -1
	var best_amt := 0.0
	for uid_key in hp_lost.keys():
		if int(hp_lost[uid_key]) <= 0:
			continue
		var ally: Dictionary = b.find_unit(int(uid_key))
		if ally.is_empty() or not ally["alive"] or int(ally["team"]) != int(u["team"]):
			continue
		var found_idx := -1
		var found_amt := 0.0
		for i in range(ally["fx"].size()):
			var f: Dictionary = ally["fx"][i]
			if f["t"] == "encore" and int(f.get("source_uid", -1)) == int(u["uid"]):
				found_idx = i
				found_amt = float(f.get("fixed_amount", 0.0))
				break
		if found_idx < 0:
			continue
		if best.is_empty() or b.hp_frac(ally) < b.hp_frac(best) or (is_equal_approx(b.hp_frac(ally), b.hp_frac(best)) and int(ally.get("slot", 0)) < int(best.get("slot", 0))):
			best = ally
			best_fx_idx = found_idx
			best_amt = found_amt
	if best.is_empty() or best_fx_idx < 0:
		return
	u["uta_encore_count"] = int(u.get("uta_encore_count", 0)) + 1
	best["fx"].remove_at(best_fx_idx)
	if best_amt > 0.0:
		b.heal_unit(u, best, best_amt)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if allies.is_empty():
		return
	if key == "basic":
		var weakest: Dictionary = _sorted_weakest(b, allies)[0]
		b.heal_unit(u, weakest, b.attack_power(u, "mag") * BASIC_HEAL)
	elif key == "s1":
		var injured: Array = []
		for ally in allies:
			if int(ally["hp"]) < int(ally["max_hp"]):
				injured.append(ally)
		var ranked := _sorted_weakest(b, injured)
		var amt: float = b.attack_power(u, "mag") * S1_HEAL
		for i in range(mini(2, ranked.size())):
			b.heal_unit(u, ranked[i], amt)
	elif key == "s2":
		var missing: Array = []
		for ally in allies:
			if not _has_encore(ally):
				missing.append(ally)
		var ranked := _sorted_weakest(b, missing)
		for i in range(mini(2, ranked.size())):
			_grant_encore(b, u, ranked[i])
	elif key == "ult":
		var amt: float = b.attack_power(u, "mag") * ULT_HEAL
		for ally in allies:
			b.heal_unit(u, ally, amt)
		var ranked: Array = allies.duplicate()
		ranked.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var hx: bool = _has_encore(x)
			var hy: bool = _has_encore(y)
			if hx != hy:
				return not hx # Ưu tiên người chưa mang Encore
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		for i in range(mini(2, ranked.size())):
			_grant_encore(b, u, ranked[i])
