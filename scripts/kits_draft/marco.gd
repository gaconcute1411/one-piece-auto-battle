extends CharacterKit
## Marco (bản nháp) — Hồi phục / Hồi sinh (UR).
## Miễn nhiễm Burn. Bắt đầu với 1 Phoenix Flame (tối đa 1), tiêu hao để giảm 30% sát thương của 1 hành động trực tiếp nhận vào (1 lần/hiệp).
## Đánh thường: 67.5% MAG + hồi 50% MAG cho đồng đội yếu nhất.
## S1: hồi 80% MAG toàn đội. S2: hồi 200% MAG đồng đội yếu nhất + khôi phục 1 Phoenix Flame.
## Tuyệt kỹ: nếu còn quyền hồi sinh (1 lần/trận) và có đồng đội đã gục -> hồi sinh người Công chính cao nhất với 200% MAG;
## ngược lại -> hồi 200% MAG toàn đội (hai nhánh loại trừ nhau).

const FLAME_MAX := 1
const FLAME_REDUCE := 0.30
const BASIC_HEAL := 0.50
const S1_HEAL := 0.80
const S2_HEAL := 2.00
const ULT_HEAL := 2.00


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["phoenix_flames"] = 1
	u["marco_flame_action"] = -1
	u["marco_flame_round"] = -1


func is_immune_to(_b: Node, _u: Dictionary, kind: String) -> bool:
	return kind == "burn"


func modify_incoming(b: Node, _a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if dmg <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return dmg
	if int(t.get("marco_flame_action", -1)) != int(b.action_id):
		if int(t.get("marco_flame_round", -1)) == int(b.current_round):
			return dmg
		if int(t.get("phoenix_flames", 0)) <= 0:
			return dmg
		t["phoenix_flames"] = int(t["phoenix_flames"]) - 1
		t["marco_flame_action"] = int(b.action_id)
		t["marco_flame_round"] = int(b.current_round)
		b.float_text(b.popup_pos(t), "Phoenix Flame!", Color(0.4, 0.9, 1.0), 18)
	return maxi(1, int(round(float(dmg) * (1.0 - FLAME_REDUCE))))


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


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	var team: int = int(u["team"])
	if key == "s1":
		return any_ally_injured(b, team)
	if key == "s2":
		return any_ally_injured(b, team) or int(u.get("phoenix_flames", 0)) < FLAME_MAX
	if key == "ult":
		var has_fallen: bool = b.units.any(func(x: Dictionary) -> bool:
			return int(x["team"]) == team and not bool(x["alive"])
		)
		if not bool(u.get("revive_used", false)) and has_fallen:
			return true
		return any_ally_injured(b, team)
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
		var weakest := _pick_weakest(b, allies)
		if not weakest.is_empty():
			b.heal_unit(u, weakest, b.attack_power(u, "mag") * S2_HEAL)
		u["phoenix_flames"] = mini(FLAME_MAX, int(u.get("phoenix_flames", 0)) + 1)
	elif key == "ult":
		var fallen: Array = b.units.filter(func(x: Dictionary) -> bool:
			return int(x["team"]) == int(u["team"]) and not bool(x["alive"])
		)
		if not bool(u.get("revive_used", false)) and not fallen.is_empty():
			var best_fallen: Dictionary = fallen[0]
			for f in fallen:
				var p: float = b.get_stat(f, String(f["main"]))
				var bp: float = b.get_stat(best_fallen, String(best_fallen["main"]))
				if p > bp or (is_equal_approx(p, bp) and int(f.get("slot", 0)) < int(best_fallen.get("slot", 0))):
					best_fallen = f
			b.revive_specific_ally(u, best_fallen, b.attack_power(u, "mag") * ULT_HEAL, true)
		else:
			var amt: float = b.attack_power(u, "mag") * ULT_HEAL
			for a in allies:
				b.heal_unit(u, a, amt)
