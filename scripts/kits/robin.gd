extends CharacterKit
## Robin — Khống chế / Khóa Xuyên hàng (SSR, MAG).
## Nội tại Hana Hana no Mi:
## - Restraint loại bỏ tạm thời thuộc tính Xuyên hàng của kỹ năng [Đơn] + [Xuyên hàng], đồng thời giảm 8% SPD
##   (thanh tẩy Restraint sẽ xóa luôn phần giảm SPD; tái áp dụng làm mới thời hạn, không cộng dồn).
## - Đầu trận (1 lần/trận), bỏ qua che chắn, 85% áp dụng Restraint 1 lượt lên địch Công chính cao nhất có đòn đơn Xuyên hàng.
## Đánh thường: 67.5% MAG, không Xuyên hàng.
## S1: Xuyên hàng, 90% MAG lên địch Công chính cao nhất có đòn đơn Xuyên hàng (không có thì Công chính cao nhất), 85% Restraint 2 lượt.
## S2: 105% MAG lên hàng đông địch nhất, 60% Câm lặng 1 lượt.
## Tuyệt kỹ: bỏ qua che chắn, không sát thương; chọn tối đa 2 địch (ưu tiên có đòn đơn Xuyên hàng Công chính cao nhất, bổ sung Công chính cao nhất),
## kiểm tra riêng 85% Restraint 2 lượt và 60% giảm 8% DEF 2 lượt.

const RESTRAINT_CHANCE := 0.85
const RESTRAINT_SPD := -0.08
const S2_SILENCE_CHANCE := 0.60
const ULT_DEF_CHANCE := 0.60
const ULT_DEF_DOWN := -0.08


func _has_single_pierce_skill(b: Node, unit: Dictionary) -> bool:
	for sk in unit.get("skills", {}).values():
		if not (sk is Dictionary):
			continue
		if bool(sk.get("pierce", false)) and String(sk.get("target", "")) in b.SINGLE_ENEMY_TARGETS:
			return true
	return false


func _apply_restraint(b: Node, a: Dictionary, t: Dictionary, turns: int) -> void:
	if not t["alive"]:
		return
	if not b.status_chance_succeeds(a, t, RESTRAINT_CHANCE):
		return
	var eff_turns: int = turns + (1 if int(t["uid"]) == int(b.current_uid) else 0)
	for f in t["fx"]:
		if f["t"] == "restraint":
			f["turns"] = maxi(int(f["turns"]), eff_turns)
			f["spd_pct"] = RESTRAINT_SPD
			return
	b.add_fx(t, {"t": "restraint", "turns": turns, "spd_pct": RESTRAINT_SPD, "label": "Restraint"})
	b.float_text(b.popup_pos(t), "Restraint!", Color(0.85, 0.55, 0.95), 20)


func _rank_by_pierce_then_power(b: Node, enemies: Array) -> Array:
	var out: Array = enemies.duplicate()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var hx: bool = _has_single_pierce_skill(b, x)
		var hy: bool = _has_single_pierce_skill(b, y)
		if hx != hy:
			return hx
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


func on_battle_start(b: Node, u: Dictionary) -> void:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	var piercers: Array = []
	for e in enemies:
		if _has_single_pierce_skill(b, e):
			piercers.append(e)
	if piercers.is_empty():
		return
	var ranked := _rank_by_pierce_then_power(b, piercers)
	_apply_restraint(b, u, ranked[0], 1)


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		return [_rank_by_pierce_then_power(b, enemies)[0]]
	if key == "s2":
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
		if front.size() != back.size():
			return front if front.size() > back.size() else back
		var fhp := 0.0
		var bhp := 0.0
		for e in front:
			fhp += b.hp_frac(e)
		for e in back:
			bhp += b.hp_frac(e)
		if not is_equal_approx(fhp, bhp):
			return front if fhp < bhp else back
		return front
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "s1":
		_apply_restraint(b, a, t, 2)
	elif key == "s2":
		b.apply_status(a, t, {"t": "silence", "turns": 1, "chance": S2_SILENCE_CHANCE})


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "ult" or not u["alive"]:
		return
	var ranked := _rank_by_pierce_then_power(b, b.alive_units(1 - int(u["team"])))
	for i in range(mini(2, ranked.size())):
		var e: Dictionary = ranked[i]
		if not e["alive"]:
			continue
		_apply_restraint(b, u, e, 2)
		if b.status_chance_succeeds(u, e, ULT_DEF_CHANCE):
			b.add_fx(e, {"t": "mod", "stat": "def", "pct": ULT_DEF_DOWN, "turns": 2, "label": "DEF-8%"})
