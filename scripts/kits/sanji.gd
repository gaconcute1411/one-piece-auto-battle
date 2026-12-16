extends CharacterKit
## Sanji — Hồi phục / Hồi máu chủ động (UR Tier 1).
## Đánh thường: 67.5% MAG lên 1 địch hợp lệ.
## Nội tại Attack Cuisine: trạng thái kéo dài 2 lượt, tối đa 1/người, chốt 110% MAG tại thời điểm cấp.
## Khi đồng minh có Attack Cuisine kết thúc hành động trực tiếp có gây sát thương lên HP hoặc Lá Chắn địch,
## còn sống và thiếu HP -> tiêu hao Attack Cuisine để hồi lượng đã chốt (vẫn hoạt động nếu Sanji đã gục;
## đầy HP không tiêu hao; không kích từ DoT, phản công, truy kích hay đánh đồng đội khi Hỗn Loạn; combo nhiều hit chỉ kích 1 lần).
## S1: cấp Attack Cuisine (2 lượt) cho tối đa 2 đồng minh yếu nhất chưa có trạng thái và có ít nhất 1 kỹ năng gây sát thương trực tiếp;
## không còn người đủ điều kiện -> AI bỏ qua.
## S2: 127.5% MAG lên 1 địch hợp lệ + hồi 50% MAG cho đồng minh yếu nhất đang thiếu HP.
## Tuyệt kỹ: hồi 35% MAG toàn đội + cấp Attack Cuisine (2 lượt) cho tối đa 3 đồng minh yếu nhất có kỹ năng gây sát thương trực tiếp
## (ưu tiên người chưa có trạng thái); nếu toàn đội đầy HP và không còn người nhận hữu ích -> AI bỏ qua.

const CUISINE_HEAL := 1.10
const S2_HEAL := 0.50
const ULT_HEAL := 0.35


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


func _has_cuisine(unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if f["t"] == "attack_cuisine":
			return true
	return false


func _has_direct_damage_skill(unit: Dictionary) -> bool:
	for sk in unit.get("skills", {}).values():
		if not (sk is Dictionary):
			continue
		if sk.has("hits") and sk["hits"] is Array and not sk["hits"].is_empty():
			return true
		if float(sk.get("mult", 0.0)) > 0.0:
			return true
	return false


func _grant_cuisine(b: Node, src: Dictionary, target: Dictionary) -> void:
	for i in range(target["fx"].size() - 1, -1, -1):
		if target["fx"][i]["t"] == "attack_cuisine":
			target["fx"].remove_at(i)
	var amt: float = b.attack_power(src, "mag") * CUISINE_HEAL
	b.add_fx(target, {
		"t": "attack_cuisine",
		"turns": 2,
		"fixed_amount": amt,
		"source_uid": int(src["uid"]),
		"label": "Attack Cuisine",
	})


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "s1":
		for ally in allies:
			if _has_direct_damage_skill(ally) and not _has_cuisine(ally):
				return true
		return false
	if key == "ult":
		for ally in allies:
			if int(ally["hp"]) < int(ally["max_hp"]):
				return true
			if _has_direct_damage_skill(ally) and not _has_cuisine(ally):
				return true
		return false
	return true


func on_action_resolved(b: Node, u: Dictionary, actor: Dictionary, summary: Dictionary) -> void:
	# Vẫn kích ngay cả khi Sanji đã gục (lượng hồi đã chốt lúc cấp trạng thái).
	if int(actor["team"]) != int(u["team"]) or not actor["alive"]:
		return
	if not bool(summary.get("had_direct_hit", false)):
		return
	if int(actor["hp"]) >= int(actor["max_hp"]):
		return
	var fx_idx := -1
	var amt := 0.0
	for i in range(actor["fx"].size()):
		var f: Dictionary = actor["fx"][i]
		if f["t"] == "attack_cuisine" and int(f.get("source_uid", -1)) == int(u["uid"]):
			fx_idx = i
			amt = float(f.get("fixed_amount", 0.0))
			break
	if fx_idx < 0:
		return
	actor["fx"].remove_at(fx_idx)
	if amt > 0.0:
		b.heal_unit(u, actor, amt)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if allies.is_empty():
		return
	if key == "s1":
		var missing: Array = []
		for ally in allies:
			if _has_direct_damage_skill(ally) and not _has_cuisine(ally):
				missing.append(ally)
		var ranked := _sorted_weakest(b, missing)
		for i in range(mini(2, ranked.size())):
			_grant_cuisine(b, u, ranked[i])
	elif key == "s2":
		var injured: Array = []
		for ally in allies:
			if int(ally["hp"]) < int(ally["max_hp"]):
				injured.append(ally)
		if not injured.is_empty():
			var weakest: Dictionary = _sorted_weakest(b, injured)[0]
			b.heal_unit(u, weakest, b.attack_power(u, "mag") * S2_HEAL)
	elif key == "ult":
		var amt: float = b.attack_power(u, "mag") * ULT_HEAL
		for ally in allies:
			b.heal_unit(u, ally, amt)
		var eligible: Array = []
		for ally in allies:
			if _has_direct_damage_skill(ally):
				eligible.append(ally)
		eligible.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var hx: bool = _has_cuisine(x)
			var hy: bool = _has_cuisine(y)
			if hx != hy:
				return not hx # Ưu tiên người chưa có Attack Cuisine
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		for i in range(mini(3, eligible.size())):
			_grant_cuisine(b, u, eligible[i])
