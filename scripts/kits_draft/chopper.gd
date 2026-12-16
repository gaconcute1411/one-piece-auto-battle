extends CharacterKit
## Chopper (bản nháp) — Hồi phục / Lá Chắn (SP).
## Đánh thường: 67.5% MAG + hồi 50% MAG cho đồng đội yếu nhất.
## Nội tại Rumble Ball: khi đồng đội khác sống sót sau hành động trực tiếp của địch và lần đầu xuống dưới 40% HP ->
## tạo Lá Chắn 130% MAG trong 2 lượt cho người đó (ưu tiên yếu nhất nếu nhiều người; 1 lần/trận, không khôi phục khi hồi sinh).
## S1: hồi 110% MAG + xóa 1 debuff cho 2 đồng đội yếu nhất.
## S2: Lá Chắn 130% MAG trong 2 lượt cho 2 đồng đội yếu nhất.
## Tuyệt kỹ: hồi 80% MAG toàn đội + Lá Chắn 100% MAG (2 lượt) cho đồng đội yếu nhất SAU KHI hồi máu.

const BASIC_HEAL := 0.50
const PASSIVE_SHIELD := 1.30
const S1_HEAL := 1.10
const S2_SHIELD := 1.30
const ULT_HEAL := 0.80
const ULT_SHIELD := 1.00


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["chopper_guard_used"] = false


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


func on_action_resolved(b: Node, u: Dictionary, _actor: Dictionary, summary: Dictionary) -> void:
	if not u["alive"] or bool(u.get("chopper_guard_used", false)):
		return
	if int(summary.get("actor_team", -1)) == int(u["team"]):
		return
	var hp_lost: Dictionary = summary.get("hp_lost_by_uid", {}).duplicate()
	var redir_lost: Dictionary = summary.get("redirected_hp_lost_by_uid", {})
	for uid_key in redir_lost.keys():
		hp_lost[uid_key] = int(hp_lost.get(uid_key, 0)) + int(redir_lost[uid_key])
	var hp_before: Dictionary = summary.get("hp_before_by_uid", {})
	var best: Dictionary = {}
	for uid_key in hp_lost.keys():
		var uid: int = int(uid_key)
		if uid == int(u["uid"]) or int(hp_lost[uid_key]) <= 0:
			continue
		var ally: Dictionary = b.find_unit(uid)
		if ally.is_empty() or not ally["alive"] or int(ally["team"]) != int(u["team"]):
			continue
		var before_frac: float = float(hp_before.get(uid, int(ally["max_hp"]))) / maxf(1.0, float(ally["max_hp"]))
		if before_frac >= 0.40 and b.hp_frac(ally) < 0.40:
			if best.is_empty() or b.hp_frac(ally) < b.hp_frac(best) or (is_equal_approx(b.hp_frac(ally), b.hp_frac(best)) and int(ally.get("slot", 0)) < int(best.get("slot", 0))):
				best = ally
	if best.is_empty():
		return
	u["chopper_guard_used"] = true
	b.add_shield_layer(best, "chopper_guard_point", int(round(b.attack_power(u, "mag") * PASSIVE_SHIELD)), 2)
	b.float_text(b.popup_pos(best), "Guard Point!", Color(0.95, 0.7, 0.8), 20)


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "s1":
		var team: int = int(u["team"])
		return any_ally_injured(b, team) or any_ally_has_cleansable_debuff(b, team)
	return true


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
		var ranked := _sorted_weakest(b, allies)
		var amt: float = b.attack_power(u, "mag") * S1_HEAL
		for a in ranked.slice(0, mini(2, ranked.size())):
			b.heal_unit(u, a, amt)
			b.cleanse_ordered(a, 1)
	elif key == "s2":
		var ranked := _sorted_weakest(b, allies)
		var sh: int = int(round(b.attack_power(u, "mag") * S2_SHIELD))
		for a in ranked.slice(0, mini(2, ranked.size())):
			b.add_shield_layer(a, "chopper_s2_guard", sh, 2)
	elif key == "ult":
		var amt: float = b.attack_power(u, "mag") * ULT_HEAL
		for a in allies:
			b.heal_unit(u, a, amt)
		var weakest_after: Dictionary = _sorted_weakest(b, allies)[0]
		b.add_shield_layer(weakest_after, "chopper_ult_shield", int(round(b.attack_power(u, "mag") * ULT_SHIELD)), 2)
