extends CharacterKit
## Rayleigh (bản nháp) — Sát thủ / Haki Quan Sát (UR).
## Mọi đòn bỏ qua 15% DEF (Tuyệt kỹ bỏ qua tổng cộng 30% DEF).
## Bắt đầu với 1 tầng Haki Quan Sát (tối đa 2). Khi bị hành động đơn mục tiêu nhắm vào (không mất lượt),
## tiêu 1 tầng giảm 50% sát thương cả hành động đó (Phương án A), rồi phản công 65% ATK xuyên hàng sau khi hành động kết thúc (1 lần/hiệp).
## S1 trúng: nhận 1 tầng Haki Quan Sát.

const MAX_OBS := 2
const OBS_REDUCE := 0.50
const COUNTER_MULT := 0.675


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["obs_haki"] = 1
	u["rayleigh_obs_action"] = -1
	u["rayleigh_obs_round"] = -1
	u["rayleigh_counter_uid"] = -1
	u["rayleigh_s1_action"] = -1


func _pick_highest_power(b: Node, candidates: Array) -> Dictionary:
	var best: Dictionary = candidates[0]
	for e in candidates:
		var p: float = b.get_stat(e, String(e["main"]))
		var bp: float = b.get_stat(best, String(best["main"]))
		if p > bp or (is_equal_approx(p, bp) and (b.hp_frac(e) < b.hp_frac(best) or (is_equal_approx(b.hp_frac(e), b.hp_frac(best)) and int(e.get("slot", 0)) < int(best.get("slot", 0))))):
			best = e
	return best


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "basic":
		return [pick_lowest_hp(b, b.frontline(enemies))]
	if key == "s1" or key == "s2":
		return [_pick_highest_power(b, enemies)]
	if key == "ult":
		return [pick_lowest_hp(b, enemies)]
	return []


func modify_outgoing(_b: Node, _a: Dictionary, _t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	# Tuyệt kỹ đã khai báo ignore_def = 0.30 trong .tres (tổng cộng 30% DEF).
	if String(opts.get("skill_key", "")) == "ult":
		return {}
	return {"ignore_def": 0.15}


func on_hit_dealt(b: Node, a: Dictionary, _t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return
	if String(opts.get("skill_key", "")) == "s1" and int(a.get("rayleigh_s1_action", -1)) != int(b.action_id):
		a["rayleigh_s1_action"] = int(b.action_id)
		a["stacks"]["obs_haki"] = mini(MAX_OBS, int(a["stacks"].get("obs_haki", 0)) + 1)


func modify_incoming(b: Node, a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if dmg <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return dmg
	if not bool(opts.get("single_target_action", false)):
		return dmg
	if bool(opts.get("area", false)) and not bool(opts.get("splash_if_kill", false)):
		return dmg
	if b.has_fx(t, "stun"):
		return dmg
	if int(t.get("rayleigh_obs_action", -1)) != int(b.action_id):
		if int(t.get("rayleigh_obs_round", -1)) == int(b.current_round):
			return dmg
		if int(t["stacks"].get("obs_haki", 0)) <= 0:
			return dmg
		t["stacks"]["obs_haki"] = int(t["stacks"]["obs_haki"]) - 1
		t["rayleigh_obs_action"] = int(b.action_id)
		t["rayleigh_obs_round"] = int(b.current_round)
		t["rayleigh_counter_uid"] = int(a["uid"])
		b.float_text(b.popup_pos(t), "Haki Quan Sát!", Color(0.95, 0.82, 0.4), 20)
	return maxi(1, int(round(float(dmg) * (1.0 - OBS_REDUCE))))


func on_action_end(b: Node, u: Dictionary, finished_action_id: int) -> void:
	if int(u.get("rayleigh_obs_action", -1)) != finished_action_id:
		return
	u["rayleigh_obs_action"] = -1
	if not u["alive"]:
		return
	var attacker: Dictionary = b.find_unit(int(u.get("rayleigh_counter_uid", -1)))
	if attacker.is_empty() or not attacker["alive"]:
		return
	b.float_text(b.popup_pos(u), "Phản kích!", Color(0.95, 0.82, 0.4), 20)
	b.deal_damage(u, attacker, "atk", COUNTER_MULT, 0.15, {"extra": true, "pierce": true})
