extends CharacterKit
## Shirahoshi (bản nháp) — Hồi phục / Thanh tẩy khống chế cứng (UR Tier 1, MAG).
## Đánh thường: không gây sát thương, hồi 50% MAG cho đồng đội yếu nhất.
## Nội tại Voice of Poseidon: bắt đầu với 1 Sea King's Oath (tối đa 3). Khi đồng đội khác thực sự chịu khống chế cứng ->
## +1 tầng (tối đa 1 tầng/hiệp). Đủ 3 tầng (hoặc khi Shirahoshi hết bị khống chế cứng) -> nếu Shirahoshi còn sống,
## không bị khống chế cứng, chưa thanh tẩy nội tại hiệp này (1 lần/hiệp) và có đồng đội đang bị khống chế cứng ->
## tiêu hao toàn bộ 3 tầng để xóa 1 khống chế cứng trên đồng đội Công chính cao nhất đang bị khống chế cứng.
## S1: hồi 35% MAG toàn đội (không HoT).
## S2: bỏ qua che chắn, không sát thương; chọn hàng địch tổng Công chính cao nhất, 85% giảm 15% Công chính (2 lượt).
## Tuyệt kỹ: nếu có đồng đội bị khống chế cứng -> xóa 1 khống chế cứng trên tối đa 2 đồng đội (Công chính cao nhất) rồi hồi 80% MAG toàn đội;
## ngược lại -> hồi 200% MAG toàn đội.

const BASIC_HEAL := 0.50
const S1_HEAL := 0.35
const S2_CHANCE := 0.85
const S2_DOWN_PCT := -0.15
const ULT_HEAL_CLEANSE := 0.80
const ULT_HEAL_FULL := 2.00
const OATH_MAX := 3


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["sea_king_oath"] = 1
	u["shira_oath_gain_round"] = -1
	u["shira_oath_cleanse_round"] = -1


func _has_hard_cc(b: Node, unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if b.is_hard_cc_effect(f):
			return true
	return false


func _cc_allies_by_power(b: Node, team: int) -> Array:
	var out: Array = []
	for ally in b.alive_units(team):
		if _has_hard_cc(b, ally):
			out.append(ally)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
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


func _try_trigger_oath(b: Node, u: Dictionary) -> void:
	if not u["alive"] or _has_hard_cc(b, u):
		return
	if int(u["stacks"].get("sea_king_oath", 0)) < OATH_MAX:
		return
	if int(u.get("shira_oath_cleanse_round", -1)) == int(b.current_round):
		return
	var afflicted := _cc_allies_by_power(b, int(u["team"]))
	if afflicted.is_empty():
		return
	u["stacks"]["sea_king_oath"] = 0
	u["shira_oath_cleanse_round"] = int(b.current_round)
	b.cleanse_hard_cc(afflicted[0], 1)
	b.float_text(b.popup_pos(afflicted[0]), "Tiếng Gọi Poseidon!", Color(0.55, 0.9, 1.0), 20)


func on_hard_cc_applied(b: Node, u: Dictionary, _source: Dictionary, victim: Dictionary, _label: String) -> void:
	if not u["alive"] or int(victim["team"]) != int(u["team"]) or int(victim["uid"]) == int(u["uid"]):
		return
	var cur: int = int(u["stacks"].get("sea_king_oath", 0))
	if cur < OATH_MAX and int(u.get("shira_oath_gain_round", -1)) != int(b.current_round):
		u["shira_oath_gain_round"] = int(b.current_round)
		u["stacks"]["sea_king_oath"] = cur + 1
	_try_trigger_oath(b, u)


func on_passive_check(b: Node, u: Dictionary) -> void:
	_try_trigger_oath(b, u)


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


func _pick_strongest_enemy_row(b: Node, enemies: Array) -> Array:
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
	var fp := 0.0
	var bp := 0.0
	var fhp := 0.0
	var bhp := 0.0
	for e in front:
		fp += b.get_stat(e, String(e["main"]))
		fhp += b.hp_frac(e)
	for e in back:
		bp += b.get_stat(e, String(e["main"]))
		bhp += b.hp_frac(e)
	if not is_equal_approx(fp, bp):
		return front if fp > bp else back
	if front.size() != back.size():
		return front if front.size() > back.size() else back
	if not is_equal_approx(fhp, bhp):
		return front if fhp < bhp else back
	return front


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	var team: int = int(u["team"])
	if key == "s1":
		return any_ally_injured(b, team)
	if key == "ult":
		return any_ally_has_hard_cc(b, team) or any_ally_injured(b, team)
	return true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "basic":
		var weakest := _pick_weakest(b, allies)
		if not weakest.is_empty():
			b.heal_unit(u, weakest, b.attack_power(u, "mag") * BASIC_HEAL)
	elif key == "s1":
		var amt: float = b.attack_power(u, "mag") * S1_HEAL
		for a in allies:
			b.heal_unit(u, a, amt)
	elif key == "s2":
		var enemies: Array = b.alive_units(1 - int(u["team"]))
		if enemies.is_empty():
			return
		var row := _pick_strongest_enemy_row(b, enemies)
		for e in row:
			if e["alive"] and b.status_chance_succeeds(u, e, S2_CHANCE):
				var main_stat: String = String(e["main"])
				b.add_fx(e, {"t": "mod", "stat": main_stat, "pct": S2_DOWN_PCT, "turns": 2, "label": "Giảm Công-15%"})
	elif key == "ult":
		var afflicted := _cc_allies_by_power(b, int(u["team"]))
		var heal_pct: float = ULT_HEAL_FULL
		if not afflicted.is_empty():
			heal_pct = ULT_HEAL_CLEANSE
			for i in range(mini(2, afflicted.size())):
				b.cleanse_hard_cc(afflicted[i], 1)
		var amt: float = b.attack_power(u, "mag") * heal_pct
		for a in allies:
			b.heal_unit(u, a, amt)
