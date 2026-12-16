extends CharacterKit
## Big Mom (bản nháp) — Pháp sư / Hút sinh lực (UR).
## Soul Queen: lần đầu HP xuống dưới 40% và còn sống -> Soul Rage đến hết trận (+15% MAG, Soul Pocus hồi 200% MAG thay vì 110% MAG).
## S1 Soul Pocus: địch tỷ lệ HP thấp nhất trong tầm (không Xuyên hàng), chỉ hồi máu nếu thực sự gây sát thương lên HP.
## S2 Zeus: hàng địch đông nhất (hòa -> tổng HP% thấp hơn -> hàng trước).

const RAGE_BELOW := 0.40
const RAGE_MAG := 0.15
const S1_HEAL_BASE := 1.10
const S1_HEAL_RAGE := 2.00


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["bm_soul_rage"] = false
	u["bm_s1_hp_loss"] = 0


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	if stat == "mag" and bool(u.get("bm_soul_rage", false)):
		return RAGE_MAG
	return 0.0


func after_hp_loss(b: Node, t: Dictionary, _hp_lost: int, _source_uid: int) -> void:
	if int(t["hp"]) <= 0 or bool(t.get("bm_soul_rage", false)) or b.hp_frac(t) >= RAGE_BELOW:
		return
	t["bm_soul_rage"] = true
	b.float_text(b.popup_pos(t), "Soul Rage!", Color(1.0, 0.35, 0.6), 22)
	b.add_log("Big Mom kích hoạt Soul Rage (+15% MAG, cường hóa Soul Pocus)!")


func _pick_crowded_row(b: Node, enemies: Array) -> Array:
	var front: Array = enemies.filter(func(e: Dictionary) -> bool: return b.is_front_slot(int(e.get("slot", 0))))
	var back: Array = enemies.filter(func(e: Dictionary) -> bool: return not b.is_front_slot(int(e.get("slot", 0))))
	if front.is_empty():
		return back
	if back.is_empty():
		return front
	if front.size() != back.size():
		return front if front.size() > back.size() else back
	var sum_f: float = 0.0
	for e in front:
		sum_f += b.hp_frac(e)
	var sum_b: float = 0.0
	for e in back:
		sum_b += b.hp_frac(e)
	if not is_equal_approx(sum_f, sum_b):
		return front if sum_f < sum_b else back
	return front


func on_action_start(_b: Node, u: Dictionary, key: String) -> void:
	if key == "s1":
		u["bm_s1_hp_loss"] = 0


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		var reachable: Array = b.frontline(enemies)
		var best: Dictionary = reachable[0]
		for e in reachable:
			var r: float = b.hp_frac(e)
			var br: float = b.hp_frac(best)
			if r < br or (is_equal_approx(r, br) and int(e.get("slot", 0)) < int(best.get("slot", 0))):
				best = e
		return [best]
	if key == "s2":
		return _pick_crowded_row(b, enemies)
	return []


func after_direct_hp_loss(b: Node, a: Dictionary, _t: Dictionary, hp_lost: int, opts: Dictionary) -> void:
	if hp_lost <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return
	if a["id"] == "big_mom" and b.is_draft(a) and String(opts.get("skill_key", "")) == "s1":
		a["bm_s1_hp_loss"] = int(a.get("bm_s1_hp_loss", 0)) + hp_lost


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "s1" or not u["alive"]:
		return
	if int(u.get("bm_s1_hp_loss", 0)) <= 0:
		return
	var pct: float = S1_HEAL_RAGE if bool(u.get("bm_soul_rage", false)) else S1_HEAL_BASE
	b.heal_unit(u, u, b.attack_power(u, "mag") * pct)
