extends CharacterKit
## Mansherry (bản nháp) — Hồi phục theo thời gian (UR).
## Đánh thường: không gây sát thương, hồi 50% MAG cho đồng đội yếu nhất.
## Nội tại Healing Tears: khi hồi HP trực tiếp thành công (gained > 0), cấp Giọt Lệ Tiên (50% MAG chốt lúc cấp, 1 lượt)
## cho tối đa 1 người/hành động (ưu tiên HP% thấp nhất); không kích từ tick HoT hay khi đầy HP.
## S1: HoT toàn đội 20% MAG/lượt (2 lượt, chốt MAG).
## S2: hồi 200% MAG cho đồng đội yếu nhất + xóa 1 debuff (ưu tiên khống chế cứng rồi giảm hồi phục).
## Tuyệt kỹ: HoT toàn đội 35% MAG/lượt (2 lượt, thay thế Dandelion Seeds yếu hơn) + Kiệt sức 1 lượt cho Mansherry.

const BASIC_HEAL := 0.50
const TEAR_HEAL := 0.50
const S1_HOT := 0.20
const S2_HEAL := 2.00
const ULT_HOT := 0.35
const TEAM_HOT_LABEL := "Hồi phục · Mansherry"
const TEAR_LABEL := "Giọt Lệ Tiên"


func _pick_weakest(b: Node, allies: Array) -> Dictionary:
	if allies.is_empty():
		return {}
	var best: Dictionary = allies[0]
	for a in allies:
		var r: float = b.hp_frac(a)
		var br: float = b.hp_frac(best)
		if r < br or (is_equal_approx(r, br) and int(a.get("slot", 0)) < int(best.get("slot", 0))):
			best = a
	return best


func _grant_tear(b: Node, src: Dictionary, target: Dictionary) -> void:
	if target.is_empty() or not target["alive"]:
		return
	var fixed: float = b.attack_power(src, "mag") * TEAR_HEAL
	var eff_turns: int = 1 + (1 if int(target["uid"]) == int(b.current_uid) else 0)
	for f in target["fx"]:
		if String(f.get("t", "")) == "heal_over_time" and String(f.get("label", "")) == TEAR_LABEL:
			f["turns"] = maxi(int(f["turns"]), eff_turns)
			f["fixed_amount"] = maxf(float(f.get("fixed_amount", 0.0)), fixed)
			f["source_uid"] = int(src["uid"])
			return
	b.add_fx(target, {
		"t": "heal_over_time",
		"turns": 1,
		"fixed_amount": fixed,
		"source_uid": int(src["uid"]),
		"label": TEAR_LABEL,
	})


func _apply_team_hot(b: Node, src: Dictionary, pct: float, turns: int) -> void:
	var fixed: float = b.attack_power(src, "mag") * pct
	for ally in b.alive_units(int(src["team"])):
		var replaced := false
		for f in ally["fx"]:
			if String(f.get("t", "")) == "heal_over_time" and String(f.get("label", "")) == TEAM_HOT_LABEL:
				if fixed >= float(f.get("fixed_amount", 0.0)):
					f["fixed_amount"] = fixed
					f["turns"] = maxi(int(f["turns"]), turns + (1 if int(ally["uid"]) == int(b.current_uid) else 0))
					f["source_uid"] = int(src["uid"])
				replaced = true
				break
		if not replaced:
			b.add_fx(ally, {
				"t": "heal_over_time",
				"turns": turns,
				"fixed_amount": fixed,
				"source_uid": int(src["uid"]),
				"label": TEAM_HOT_LABEL,
			})


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "s2":
		var team: int = int(u["team"])
		return any_ally_injured(b, team) or any_ally_has_cleansable_debuff(b, team)
	return true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "basic":
		var weakest := _pick_weakest(b, allies)
		if not weakest.is_empty():
			var gained: int = b.heal_unit(u, weakest, b.attack_power(u, "mag") * BASIC_HEAL)
			if gained > 0:
				_grant_tear(b, u, weakest)
	elif key == "s1":
		_apply_team_hot(b, u, S1_HOT, 2)
	elif key == "s2":
		var weakest := _pick_weakest(b, allies)
		if not weakest.is_empty():
			b.cleanse_ordered(weakest, 1)
			var gained: int = b.heal_unit(u, weakest, b.attack_power(u, "mag") * S2_HEAL)
			if gained > 0:
				_grant_tear(b, u, weakest)
	elif key == "ult":
		_apply_team_hot(b, u, ULT_HOT, 2)
		b.apply_status(u, u, {"t": "exhaustion", "turns": 1})
