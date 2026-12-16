extends CharacterKit
## Ace (bản nháp) — Pháp sư / Kích nổ Burn (SP).
## Miễn nhiễm Burn, bắt đầu với 1 Flame Ember (tối đa 2). Sau hành động đánh trúng địch đã chịu Burn từ trước -> +1 tầng (1/hành động).
## S1: ưu tiên địch hợp lệ đang chịu Burn (không Xuyên hàng); tiêu 1 Flame Ember kích nổ 1 lượt Burn còn lại (chỉ Burn, không Magma Scorch).
## S2: hàng địch có ít mục tiêu chịu Burn nhất.
## Tuyệt kỹ: toàn địch; sau khi đánh tiêu 1 Flame Ember/mục tiêu (tối đa 2, ưu tiên HP% thấp nhất) để kích nổ 1 lượt Burn.

const MAX_EMBER := 2


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["flame_ember"] = 1
	u["ace_pre_burn_uids"] = []
	u["ace_hit_pre_burn_action"] = -1


func is_immune_to(_b: Node, _u: Dictionary, kind: String) -> bool:
	return kind == "burn"


func _has_exact_burn(u: Dictionary) -> bool:
	for f in u["fx"]:
		if String(f.get("t", "")) == "burn":
			return true
	return false


func _pick_least_burn_row(b: Node, enemies: Array) -> Array:
	var front: Array = enemies.filter(func(e: Dictionary) -> bool: return b.is_front_slot(int(e.get("slot", 0))))
	var back: Array = enemies.filter(func(e: Dictionary) -> bool: return not b.is_front_slot(int(e.get("slot", 0))))
	if front.is_empty():
		return back
	if back.is_empty():
		return front
	var bf := 0
	for e in front:
		if _has_exact_burn(e):
			bf += 1
	var bb := 0
	for e in back:
		if _has_exact_burn(e):
			bb += 1
	if bf != bb:
		return front if bf < bb else back
	var sum_f: float = 0.0
	for e in front:
		sum_f += b.hp_frac(e)
	var sum_b: float = 0.0
	for e in back:
		sum_b += b.hp_frac(e)
	if not is_equal_approx(sum_f, sum_b):
		return front if sum_f < sum_b else back
	return front


func on_action_start(b: Node, u: Dictionary, _key: String) -> void:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	var pre_uids: Array = []
	for e in enemies:
		if _has_exact_burn(e):
			pre_uids.append(int(e["uid"]))
	u["ace_pre_burn_uids"] = pre_uids
	u["ace_hit_pre_burn_action"] = -1


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		var reachable: Array = b.frontline(enemies)
		var burning: Array = reachable.filter(func(e: Dictionary) -> bool: return _has_exact_burn(e))
		var pool: Array = burning if not burning.is_empty() else reachable
		var best: Dictionary = pool[0]
		for e in pool:
			var r: float = b.hp_frac(e)
			var br: float = b.hp_frac(best)
			if r < br or (is_equal_approx(r, br) and int(e.get("slot", 0)) < int(best.get("slot", 0))):
				best = e
		return [best]
	if key == "s2":
		return _pick_least_burn_row(b, enemies)
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)):
		return
	var is_redirected: bool = bool(opts.get("redirected", false))
	var is_block: bool = bool(opts.get("action_block_intercept", false))
	if is_redirected and not is_block:
		return
	if Array(a.get("ace_pre_burn_uids", [])).has(int(t["uid"])):
		a["ace_hit_pre_burn_action"] = int(b.action_id)
	if String(opts.get("skill_key", "")) == "s1" and t["alive"] and _has_exact_burn(t):
		var embers: int = int(a["stacks"].get("flame_ember", 0))
		if embers > 0:
			a["stacks"]["flame_ember"] = embers - 1
			b.detonate_dot(t, "burn", "Kích nổ Burn", Color(1.0, 0.55, 0.2))


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "ult" or not u["alive"]:
		return
	var embers: int = int(u["stacks"].get("flame_ember", 0))
	if embers <= 0:
		return
	var burning: Array = b.alive_units(1 - int(u["team"])).filter(func(e: Dictionary) -> bool:
		return _has_exact_burn(e)
	)
	if burning.is_empty():
		return
	burning.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: float = b.hp_frac(x)
		var ry: float = b.hp_frac(y)
		if not is_equal_approx(rx, ry):
			return rx < ry
		return int(x.get("slot", 0)) < int(y.get("slot", 0))
	)
	var limit: int = mini(2, embers)
	for i in mini(limit, burning.size()):
		var target: Dictionary = burning[i]
		if not target["alive"] or not _has_exact_burn(target):
			continue
		u["stacks"]["flame_ember"] = int(u["stacks"].get("flame_ember", 0)) - 1
		b.detonate_dot(target, "burn", "Kích nổ Burn", Color(1.0, 0.55, 0.2))


func on_action_end(_b: Node, u: Dictionary, finished_action_id: int) -> void:
	if not u["alive"]:
		return
	if int(u.get("ace_hit_pre_burn_action", -1)) == finished_action_id:
		u["stacks"]["flame_ember"] = mini(MAX_EMBER, int(u["stacks"].get("flame_ember", 0)) + 1)
		u["ace_hit_pre_burn_action"] = -1
