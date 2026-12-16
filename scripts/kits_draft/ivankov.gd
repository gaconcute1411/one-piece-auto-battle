extends CharacterKit
## Ivankov (bản nháp) — Hỗ trợ / Hormone & Thanh tẩy (SP, MAG).
## Nội tại Hormone Master: mỗi tầng Hormone (tối đa 2 tầng/người, 2 lượt, tái cấp làm mới thời hạn)
## tăng 5% Công chính của người nhận dưới dạng buff tạm thời (không cộng chồng với buff Công khác, bị dispel mất toàn bộ tầng).
## Đánh thường: 67.5% MAG + cấp 1 Hormone cho đồng đội khác Công chính cao nhất.
## S1: cấp 1 Hormone + tăng 12 điểm % Chí mạng (2 lượt) cho tối đa 2 đồng đội khác Công chính cao nhất.
## S2: ưu tiên đồng đội chịu khống chế cứng Công chính cao nhất (else yếu nhất đang mang debuff hoặc thiếu HP):
## thanh tẩy 1 debuff (ưu tiên khống chế cứng) rồi hồi 110% MAG; không ai đủ điều kiện -> AI bỏ qua.
## Tuyệt kỹ: +20% Công chính và +20 điểm % Sát thương chí mạng toàn đội (2 lượt).

const HORMONE_MAX := 2
const HORMONE_PER_STACK := 0.05
const HORMONE_LABEL := "Hormone"
const S1_CRIT := 0.12
const S2_HEAL := 1.10
const ULT_POWER := 0.20
const ULT_CDMG := 0.20


func _grant_hormone(b: Node, target: Dictionary) -> void:
	if not target["alive"]:
		return
	var main_stat: String = String(target["main"])
	var eff_turns: int = 2 + (1 if int(target["uid"]) == int(b.current_uid) else 0)
	for f in target["fx"]:
		if f.get("t", "") == "mod" and String(f.get("label", "")) == HORMONE_LABEL:
			var next_stacks: int = mini(HORMONE_MAX, int(f.get("hormone_stacks", 1)) + 1)
			f["hormone_stacks"] = next_stacks
			f["stat"] = main_stat
			f["pct"] = HORMONE_PER_STACK * float(next_stacks)
			f["turns"] = maxi(int(f.get("turns", 0)), eff_turns)
			return
	b.add_fx(target, {
		"t": "mod",
		"stat": main_stat,
		"pct": HORMONE_PER_STACK,
		"turns": 2,
		"hormone_stacks": 1,
		"label": HORMONE_LABEL,
	})


func _rank_other_allies_by_power(b: Node, u: Dictionary) -> Array:
	var out: Array = []
	for ally in b.alive_units(int(u["team"])):
		if int(ally["uid"]) != int(u["uid"]):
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


func _has_hard_cc(b: Node, unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if b.is_hard_cc_effect(f):
			return true
	return false


func _has_cleansable_debuff(b: Node, unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if b.is_cleansable_debuff(f):
			return true
	return false


func _pick_s2_target(b: Node, u: Dictionary) -> Dictionary:
	var allies: Array = b.alive_units(int(u["team"]))
	var hard_cc_list: Array = []
	var other_need: Array = []
	for a in allies:
		if _has_hard_cc(b, a):
			hard_cc_list.append(a)
		elif _has_cleansable_debuff(b, a) or int(a["hp"]) < int(a["max_hp"]):
			other_need.append(a)
	if not hard_cc_list.is_empty():
		hard_cc_list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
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
		return hard_cc_list[0]
	if not other_need.is_empty():
		other_need.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return other_need[0]
	return {}


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "s1":
		return b.alive_units(int(u["team"])).size() > 1
	if key == "s2":
		return not _pick_s2_target(b, u).is_empty()
	return true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	if key == "basic":
		var ranked := _rank_other_allies_by_power(b, u)
		if not ranked.is_empty():
			_grant_hormone(b, ranked[0])
	elif key == "s1":
		var ranked := _rank_other_allies_by_power(b, u)
		for i in range(mini(2, ranked.size())):
			_grant_hormone(b, ranked[i])
			b.add_fx(ranked[i], {"t": "mod", "stat": "crit", "pct": S1_CRIT, "turns": 2, "label": "Chí mạng+12%"})
	elif key == "s2":
		var target := _pick_s2_target(b, u)
		if not target.is_empty():
			b.cleanse_ordered_list(target, 1)
			b.heal_unit(u, target, b.attack_power(u, "mag") * S2_HEAL)
	elif key == "ult":
		for ally in b.alive_units(int(u["team"])):
			var main_stat: String = String(ally["main"])
			b.add_fx(ally, {"t": "mod", "stat": main_stat, "pct": ULT_POWER, "turns": 2, "label": "Tension Max · Công+20%"})
			b.add_fx(ally, {"t": "mod", "stat": "crit_dmg", "pct": ULT_CDMG, "turns": 2, "label": "ST Chí mạng+20%"})
