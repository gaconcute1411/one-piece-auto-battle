extends CharacterKit
## Enel (bản nháp) — Pháp sư / Điện giật & Nộ (SP).
## +12 điểm % Né tránh thường trực. Đánh trực tiếp trúng ít nhất 1 địch đã chịu Shock -> +20 nộ (1 lần/hiệp, không kích từ tick Shock).
## S1 El Thor: cột đông địch nhất (hòa -> tổng HP% thấp hơn -> cột nhỏ hơn).
## S2 Jamboule: hàng nhiều địch chịu Shock nhất, +20% sát thương gây ra lên mục tiêu đang chịu Shock.

const EVASION_BONUS := 0.12
const SHOCK_ENERGY := 20
const S2_SHOCK_BONUS := 0.20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["enel_pre_shock_uids"] = []
	u["enel_energy_round"] = -1


func stat_bonus(_b: Node, _u: Dictionary, stat: String) -> float:
	if stat == "evasion":
		return EVASION_BONUS
	return 0.0


func _pick_crowded_column(b: Node, enemies: Array) -> Array:
	var best_col := -1
	var best_count := -1
	var best_hp_sum := INF
	for col in range(3):
		var col_units: Array = []
		var hp_sum := 0.0
		for e in enemies:
			if int(e.get("slot", 0)) % 3 == col:
				col_units.append(e)
				hp_sum += b.hp_frac(e)
		if col_units.is_empty():
			continue
		if col_units.size() > best_count or (col_units.size() == best_count and hp_sum < best_hp_sum - 0.00001):
			best_col = col
			best_count = col_units.size()
			best_hp_sum = hp_sum
	if best_col < 0:
		return []
	var out: Array = []
	for e in enemies:
		if int(e.get("slot", 0)) % 3 == best_col:
			out.append(e)
	return out


func _pick_most_shock_row(b: Node, enemies: Array) -> Array:
	var front: Array = enemies.filter(func(e: Dictionary) -> bool: return b.is_front_slot(int(e.get("slot", 0))))
	var back: Array = enemies.filter(func(e: Dictionary) -> bool: return not b.is_front_slot(int(e.get("slot", 0))))
	if front.is_empty():
		return back
	if back.is_empty():
		return front
	var sf := 0
	for e in front:
		if b.has_fx(e, "shock"):
			sf += 1
	var sb := 0
	for e in back:
		if b.has_fx(e, "shock"):
			sb += 1
	if sf != sb:
		return front if sf > sb else back
	if front.size() != back.size():
		return front if front.size() > back.size() else back
	var sum_f := 0.0
	for e in front:
		sum_f += b.hp_frac(e)
	var sum_b := 0.0
	for e in back:
		sum_b += b.hp_frac(e)
	if not is_equal_approx(sum_f, sum_b):
		return front if sum_f < sum_b else back
	return front


func on_action_start(b: Node, u: Dictionary, _key: String) -> void:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	var pre_uids: Array = []
	for e in enemies:
		if b.has_fx(e, "shock"):
			pre_uids.append(int(e["uid"]))
	u["enel_pre_shock_uids"] = pre_uids


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		return _pick_crowded_column(b, enemies)
	if key == "s2":
		return _pick_most_shock_row(b, enemies)
	return []


func modify_outgoing(b: Node, _a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if String(opts.get("skill_key", "")) == "s2" and b.has_fx(t, "shock"):
		return {"dealt": S2_SHOCK_BONUS}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)):
		return
	var is_redirected: bool = bool(opts.get("redirected", false))
	var is_block: bool = bool(opts.get("action_block_intercept", false))
	if is_redirected and not is_block:
		return
	if not Array(a.get("enel_pre_shock_uids", [])).has(int(t["uid"])):
		return
	if int(a.get("enel_energy_round", -1)) == int(b.current_round):
		return
	a["enel_energy_round"] = int(b.current_round)
	a["energy"] = mini(100, int(a["energy"]) + SHOCK_ENERGY)
	b.refresh_unit(a)
