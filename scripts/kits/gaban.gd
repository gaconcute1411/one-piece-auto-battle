extends CharacterKit
## Scopper Gaban — Hỗ trợ / Chính xác / Phá né (UR Tier 2, ATK).
## Đánh thường: 67.5% ATK lên 1 địch hợp lệ.
## Nội tại Veteran's Guidance:
## - Khi đồng đội khác bị né ít nhất 1 hit trong hành động trực tiếp -> sau hành động tăng 20 điểm % Chính xác
##   cho người đó trong 2 lượt (1 lần/hiệp cho toàn đội, không kích từ đòn phụ/phản công/truy kích).
## - Đồng đội khác đang có buff Chính xác từ Gaban được tăng sát thương trực tiếp gây ra mức nhẹ (+10%)
##   đối với các hit đánh trúng, tính ngoài trần hệ số kỹ năng (không cộng dồn, mất khi buff bị xóa hoặc hết hạn;
##   áp dụng cho buff từ nội tại, S1, Tuyệt kỹ; đúng cả khi người nhận có buff Chính xác mạnh hơn từ nguồn khác; không áp cho chính Gaban).
## S1: tăng 12 điểm % Chính xác cho tối đa 2 đồng đội khác có Công chính cao nhất (2 lượt); nếu không còn ai nhận được buff hữu ích -> AI bỏ qua.
## S2: 127.5% ATK lên địch hợp lệ có Né tránh cao nhất, 85% tỷ lệ xóa 1 buff (ưu tiên buff Né tránh).
## Tuyệt kỹ: tăng 20 điểm % Chính xác và 8 điểm % Tỉ lệ chí mạng cho toàn đội (2 lượt);
## nếu mọi người đã có cả hai buff tương đương hoặc mạnh hơn với thời hạn không ngắn hơn -> AI bỏ qua.

const PASSIVE_ACC := 0.20
const PASSIVE_DEALT := 0.10
const S1_ACC := 0.12
const S2_DISPEL_CHANCE := 0.85
const ULT_ACC := 0.20
const ULT_CRIT := 0.08
const GABAN_ACC_LABEL := "Gaban · Chính xác"


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["gaban_guidance_round"] = -1


func _has_gaban_acc_buff(target: Dictionary, gaban_uid: int, min_pct: float = 0.0, min_turns: int = 1) -> bool:
	for f in target["fx"]:
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == "accuracy" and int(f.get("source_uid", -1)) == gaban_uid:
			if float(f.get("pct", 0.0)) + 1e-6 >= min_pct and int(f.get("turns", 0)) >= min_turns:
				return true
	return false


func _has_any_mod_buff(target: Dictionary, stat: String, min_pct: float, min_turns: int) -> bool:
	for f in target["fx"]:
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == stat:
			if float(f.get("pct", 0.0)) + 1e-6 >= min_pct and int(f.get("turns", 0)) >= min_turns:
				return true
	return false


func _apply_gaban_acc(b: Node, src: Dictionary, target: Dictionary, pct: float, turns: int) -> void:
	var eff_turns: int = turns + (1 if int(target["uid"]) == int(b.current_uid) else 0)
	for f in target["fx"]:
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == "accuracy" and int(f.get("source_uid", -1)) == int(src["uid"]):
			f["pct"] = maxf(float(f.get("pct", 0.0)), pct)
			f["turns"] = maxi(int(f.get("turns", 0)), eff_turns)
			f["label"] = GABAN_ACC_LABEL
			return
	b.add_fx(target, {
		"t": "mod",
		"stat": "accuracy",
		"pct": pct,
		"turns": turns,
		"source_uid": int(src["uid"]),
		"label": GABAN_ACC_LABEL,
	})


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "s1":
		for ally in allies:
			if int(ally["uid"]) != int(u["uid"]) and not _has_gaban_acc_buff(ally, int(u["uid"]), S1_ACC, 2):
				return true
		return false
	if key == "ult":
		for ally in allies:
			var is_self: bool = int(ally["uid"]) == int(u["uid"])
			var req_turns: int = 3 if is_self else 2
			var has_acc: bool = _has_any_mod_buff(ally, "accuracy", ULT_ACC, req_turns) if is_self else _has_gaban_acc_buff(ally, int(u["uid"]), ULT_ACC, req_turns)
			var has_crit: bool = _has_any_mod_buff(ally, "crit", ULT_CRIT, req_turns)
			if not has_acc or not has_crit:
				return true
		return false
	return true


func modify_ally_outgoing(_b: Node, u: Dictionary, a: Dictionary, _t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if int(a["team"]) != int(u["team"]) or int(a["uid"]) == int(u["uid"]):
		return {}
	if _has_gaban_acc_buff(a, int(u["uid"]), 0.0001, 1):
		return {"dealt": PASSIVE_DEALT}
	return {}


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	if key != "s2":
		return []
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var pool: Array = b.frontline(enemies)
	pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var ex: float = b.get_stat(x, "evasion")
		var ey: float = b.get_stat(y, "evasion")
		if not is_equal_approx(ex, ey):
			return ex > ey
		var rx: float = b.hp_frac(x)
		var ry: float = b.hp_frac(y)
		if not is_equal_approx(rx, ry):
			return rx < ry
		return int(x.get("slot", 0)) < int(y.get("slot", 0))
	)
	return [pool[0]]


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if String(opts.get("skill_key", "")) != "s2" or bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	if not b.status_chance_succeeds(a, t, S2_DISPEL_CHANCE):
		return
	# Ưu tiên xóa buff Né tránh trước, nếu không có thì xóa 1 buff dương bất kỳ.
	for i in range(t["fx"].size()):
		var f: Dictionary = t["fx"][i]
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == "evasion" and float(f.get("pct", 0.0)) > 0.0 and not bool(f.get("undispellable", false)):
			t["fx"].remove_at(i)
			return
	b.dispel(t, 1)


func on_action_resolved(b: Node, u: Dictionary, actor: Dictionary, summary: Dictionary) -> void:
	if not u["alive"] or int(u.get("gaban_guidance_round", -1)) == int(b.current_round):
		return
	if int(actor["team"]) != int(u["team"]) or int(actor["uid"]) == int(u["uid"]) or not actor["alive"]:
		return
	if not bool(summary.get("dodged_actor", false)):
		return
	u["gaban_guidance_round"] = int(b.current_round)
	_apply_gaban_acc(b, u, actor, PASSIVE_ACC, 2)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if allies.is_empty():
		return
	if key == "s1":
		var eligible: Array = []
		for ally in allies:
			if int(ally["uid"]) != int(u["uid"]) and not _has_gaban_acc_buff(ally, int(u["uid"]), S1_ACC, 2):
				eligible.append(ally)
		eligible.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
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
		for i in range(mini(2, eligible.size())):
			_apply_gaban_acc(b, u, eligible[i], S1_ACC, 2)
	elif key == "ult":
		for ally in allies:
			_apply_gaban_acc(b, u, ally, ULT_ACC, 2)
			b.add_fx(ally, {"t": "mod", "stat": "crit", "pct": ULT_CRIT, "turns": 2, "label": "Chí mạng+8%"})
