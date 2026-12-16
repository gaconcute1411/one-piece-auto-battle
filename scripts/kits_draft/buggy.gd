extends CharacterKit
## Buggy (bản nháp) — Sát thủ / Né tránh / Tách Rời (UR).
## Nội tại: +20 điểm % Né tránh. Tách Rời: giảm 20% sát thương hành động đơn mục tiêu dùng ATK đầu tiên trúng mỗi hiệp (1 lần/hiệp).
## Phản công (Phương án A): né được bất kỳ đòn trực tiếp nào -> phản công 80% ATK xuyên hàng (1 lần/hiệp).

const EVASION_BONUS := 0.20
const SPLIT_REDUCE := 0.20
const COUNTER_MULT := 0.80


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["buggy_split_action"] = -1
	u["buggy_split_round"] = -1
	u["buggy_counter_round"] = -1


func stat_bonus(_b: Node, _u: Dictionary, stat: String) -> float:
	if stat == "evasion":
		return EVASION_BONUS
	return 0.0


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "basic":
		return [pick_lowest_hp(b, enemies)]
	if key == "s1":
		var sorted: Array = enemies.duplicate()
		sorted.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
			if int(a["hp"]) != int(c["hp"]):
				return int(a["hp"]) < int(c["hp"])
			var ra: float = b.hp_frac(a)
			var rc: float = b.hp_frac(c)
			if not is_equal_approx(ra, rc):
				return ra < rc
			return int(a.get("slot", 0)) < int(c.get("slot", 0))
		)
		return sorted.slice(0, mini(2, sorted.size()))
	if key == "s2":
		return [pick_lowest_hp(b, b.frontline(enemies))]
	return []


func modify_incoming(b: Node, _a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if dmg <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return dmg
	if String(opts.get("stat", "")) != "atk":
		return dmg
	if not bool(opts.get("single_target_action", false)):
		return dmg
	if bool(opts.get("area", false)) and not bool(opts.get("splash_if_kill", false)):
		return dmg
	if int(t.get("buggy_split_action", -1)) != int(b.action_id):
		if int(t.get("buggy_split_round", -1)) == int(b.current_round):
			return dmg
		t["buggy_split_action"] = int(b.action_id)
		t["buggy_split_round"] = int(b.current_round)
		b.float_text(b.popup_pos(t), "Tách Rời!", Color(1.0, 0.55, 0.35), 18)
	return maxi(1, int(round(float(dmg) * (1.0 - SPLIT_REDUCE))))


func on_dodge(b: Node, a: Dictionary, t: Dictionary, _opts: Dictionary) -> void:
	if not t["alive"] or not a["alive"]:
		return
	if int(t.get("buggy_counter_round", -1)) == int(b.current_round):
		return
	t["buggy_counter_round"] = int(b.current_round)
	b.float_text(b.popup_pos(t), "Phản kích né tránh!", Color(1.0, 0.8, 0.3), 18)
	b.deal_damage(t, a, "atk", COUNTER_MULT, 0.0, {"extra": true, "pierce": true})
