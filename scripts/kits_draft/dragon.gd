extends CharacterKit
## Dragon (bản nháp) — Hỗ trợ / Tốc độ & Nộ (UR Tier 2, MAG).
## Nội tại Revolutionary Army:
## - Khi Dragon còn sống, đồng đội khác nhận aura +8% SPD (mất khi Dragon gục, cộng với buff SPD tạm thời).
## - Đầu mỗi hiệp, kể cả khi bị khống chế cứng, truyền 20 nộ cho 1 đồng đội khác có Công chính cao nhất nhưng chưa đầy nộ (1 lần/hiệp).
## Đánh thường: 67.5% MAG + truyền 10 nộ cho đồng đội khác có Công chính cao nhất.
## S1: +20% SPD toàn đội (2 lượt), không truyền nộ.
## S2: 105% MAG lên hàng địch có SPD trung bình cao nhất, 85% giảm 15% SPD (2 lượt).
## Tuyệt kỹ: +15% Công chính toàn đội (2 lượt) + truyền 20 nộ cho tối đa 2 đồng đội khác có Công chính cao nhất nhưng chưa đầy nộ.

const AURA_SPD := 0.08
const BASIC_ENERGY := 10
const PASSIVE_ENERGY := 20
const S1_SPD := 0.20
const S2_CHANCE := 0.85
const S2_SPD_DOWN := -0.15
const ULT_POWER := 0.15
const ULT_ENERGY := 20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["dragon_round_energy"] = -1


func ally_stat_bonus(_b: Node, owner: Dictionary, _ally: Dictionary, stat: String) -> float:
	if owner["alive"] and stat == "spd":
		return AURA_SPD
	return 0.0


func _rank_other_allies_by_power(b: Node, u: Dictionary, require_not_full_energy: bool) -> Array:
	var out: Array = []
	for ally in b.alive_units(int(u["team"])):
		if int(ally["uid"]) == int(u["uid"]):
			continue
		if require_not_full_energy and int(ally["energy"]) >= 100:
			continue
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


func on_round_start(b: Node, u: Dictionary, round_num: int) -> void:
	if not u["alive"] or int(u.get("dragon_round_energy", -1)) == round_num:
		return
	var ranked := _rank_other_allies_by_power(b, u, true)
	if ranked.is_empty():
		return
	u["dragon_round_energy"] = round_num
	b.grant_external_energy(u, ranked[0], PASSIVE_ENERGY)


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	if key != "s2":
		return []
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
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
	var fspd := 0.0
	var bspd := 0.0
	var fhp := 0.0
	var bhp := 0.0
	for e in front:
		fspd += b.get_stat(e, "spd")
		fhp += b.hp_frac(e)
	for e in back:
		bspd += b.get_stat(e, "spd")
		bhp += b.hp_frac(e)
	fspd /= float(front.size())
	bspd /= float(back.size())
	if not is_equal_approx(fspd, bspd):
		return front if fspd > bspd else back
	if front.size() != back.size():
		return front if front.size() > back.size() else back
	if not is_equal_approx(fhp, bhp):
		return front if fhp < bhp else back
	return front


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if String(opts.get("skill_key", "")) != "s2" or bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	if b.status_chance_succeeds(a, t, S2_CHANCE):
		b.apply_status(a, t, {"t": "mod", "stat": "spd", "pct": S2_SPD_DOWN, "turns": 2, "guaranteed": true, "label": "SPD-15%"})


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "basic":
		var ranked := _rank_other_allies_by_power(b, u, false)
		if not ranked.is_empty():
			b.grant_external_energy(u, ranked[0], BASIC_ENERGY)
	elif key == "s1":
		for a in allies:
			b.add_fx(a, {"t": "mod", "stat": "spd", "pct": S1_SPD, "turns": 2, "label": "SPD+20%"})
	elif key == "ult":
		for a in allies:
			var main_stat: String = String(a["main"])
			b.add_fx(a, {"t": "mod", "stat": main_stat, "pct": ULT_POWER, "turns": 2, "label": "Công chính+15%"})
		var ranked := _rank_other_allies_by_power(b, u, true)
		for i in range(mini(2, ranked.size())):
			b.grant_external_energy(u, ranked[i], ULT_ENERGY)
