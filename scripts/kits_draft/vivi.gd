extends CharacterKit
## Vivi (bản nháp) — Hỗ trợ / Lá Chắn / Nộ (SP).
## Đánh thường: 67.5% MAG + hồi 50% MAG cho đồng đội yếu nhất.
## Nội tại Princess of Alabasta: khi đồng đội khác sống sót sau hành động trực tiếp của địch và lần đầu vượt xuống dưới 40% HP trong hiệp ->
## tạo Lá Chắn 60% MAG trong 2 lượt cho người đó (ưu tiên yếu nhất nếu nhiều người; 1 lần/hiệp cho toàn đội).
## S1: Lá Chắn 100% MAG + tăng 8% SPD (2 lượt) cho 2 đồng đội yếu nhất.
## S2: truyền 20 nộ cho tối đa 2 đồng đội khác có nộ cao nhất nhưng chưa đầy (<100); tất cả đầy nộ -> AI bỏ qua.
## Tuyệt kỹ: Lá Chắn 100% MAG + tăng 20 điểm % Kháng hiệu ứng (2 lượt) cho toàn đội.

const BASIC_HEAL := 0.50
const PASSIVE_SHIELD := 0.60
const S1_SHIELD := 1.00
const S1_SPD := 0.08
const S2_ENERGY := 20
const ULT_SHIELD := 1.00
const ULT_RES := 0.20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["vivi_passive_round"] = -1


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


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key != "s2":
		return true
	for ally in b.alive_units(int(u["team"])):
		if int(ally["uid"]) != int(u["uid"]) and int(ally["energy"]) < 100:
			return true
	return false


func on_action_resolved(b: Node, u: Dictionary, _actor: Dictionary, summary: Dictionary) -> void:
	if not u["alive"] or int(u.get("vivi_passive_round", -1)) == int(b.current_round):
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
	u["vivi_passive_round"] = int(b.current_round)
	b.add_shield_layer(best, "vivi_alabasta", int(round(b.attack_power(u, "mag") * PASSIVE_SHIELD)), 2)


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
		var sh: int = int(round(b.attack_power(u, "mag") * S1_SHIELD))
		for a in ranked.slice(0, mini(2, ranked.size())):
			b.add_shield_layer(a, "vivi_carue", sh, 2)
			b.add_fx(a, {"t": "mod", "stat": "spd", "pct": S1_SPD, "turns": 2, "label": "SPD+8%"})
	elif key == "s2":
		var elig: Array = allies.filter(func(a: Dictionary) -> bool:
			return int(a["uid"]) != int(u["uid"]) and int(a["energy"]) < 100
		)
		elig.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			if int(x["energy"]) != int(y["energy"]):
				return int(x["energy"]) > int(y["energy"])
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		for a in elig.slice(0, mini(2, elig.size())):
			b.grant_external_energy(u, a, S2_ENERGY)
	elif key == "ult":
		var sh: int = int(round(b.attack_power(u, "mag") * ULT_SHIELD))
		for a in allies:
			b.add_shield_layer(a, "vivi_peace_song", sh, 2)
			b.add_fx(a, {"t": "mod", "stat": "effect_res", "pct": ULT_RES, "turns": 2, "label": "Kháng+20%"})
