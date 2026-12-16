extends CharacterKit
## Magellan (bản nháp) — Pháp sư / Độc & Chống hồi phục (SP).
## Miễn nhiễm Poison. Khi Poison do Magellan tạo ra gây tick sát thương -> +1 Venom Core (1/hiệp, tối đa 3 vĩnh viễn; +5% ST Poison mỗi tầng).
## S1: hàng địch đông nhất. S2: hàng có tổng số tầng Poison cao nhất.
## Tuyệt kỹ: không gây sát thương trực tiếp; 85% áp 2 tầng Poison 2 lượt (1 lần kiểm tra Kháng/địch),
## sau đó 85% giảm 40% hồi phục nhận vào 2 lượt trên từng địch đang chịu Poison.

const MAX_CORE := 3
const CORE_PCT := 0.05


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["venom_core"] = 0
	u["magellan_core_round"] = -1


func is_immune_to(_b: Node, _u: Dictionary, kind: String) -> bool:
	return kind == "poison"


func _poison_stacks(u: Dictionary) -> int:
	for f in u["fx"]:
		if String(f.get("t", "")) == "poison":
			return int(f.get("stacks", 1))
	return 0


func _pick_crowded_row(b: Node, enemies: Array) -> Array:
	var front: Array = enemies.filter(func(e: Dictionary) -> bool: return b.is_front_slot(int(e.get("slot", 0))))
	var back: Array = enemies.filter(func(e: Dictionary) -> bool: return not b.is_front_slot(int(e.get("slot", 0))))
	if front.is_empty():
		return back
	if back.is_empty():
		return front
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


func _pick_most_poison_row(b: Node, enemies: Array) -> Array:
	var front: Array = enemies.filter(func(e: Dictionary) -> bool: return b.is_front_slot(int(e.get("slot", 0))))
	var back: Array = enemies.filter(func(e: Dictionary) -> bool: return not b.is_front_slot(int(e.get("slot", 0))))
	if front.is_empty():
		return back
	if back.is_empty():
		return front
	var pf := 0
	for e in front:
		pf += _poison_stacks(e)
	var pb := 0
	for e in back:
		pb += _poison_stacks(e)
	if pf != pb:
		return front if pf > pb else back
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


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		return _pick_crowded_row(b, enemies)
	if key == "s2":
		return _pick_most_poison_row(b, enemies)
	return []


func modify_dot_damage(_b: Node, source: Dictionary, _victim: Dictionary, kind: String, dmg: int) -> int:
	if kind != "poison":
		return dmg
	var stacks: int = int(source["stacks"].get("venom_core", 0))
	if stacks <= 0:
		return dmg
	return int(round(float(dmg) * (1.0 + CORE_PCT * float(stacks))))


func on_dot_tick(b: Node, source: Dictionary, _victim: Dictionary, kind: String, _dmg: int) -> void:
	if kind != "poison" or not source["alive"]:
		return
	if int(source.get("magellan_core_round", -1)) == int(b.current_round):
		return
	source["magellan_core_round"] = int(b.current_round)
	var cur: int = int(source["stacks"].get("venom_core", 0))
	if cur < MAX_CORE:
		source["stacks"]["venom_core"] = cur + 1
		b.float_text(b.popup_pos(source), "Venom Core x%d" % (cur + 1), Color(0.8, 0.4, 1.0), 18)


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "ult":
		for e in b.alive_units(1 - int(u["team"])):
			if not b.legacy_in(e, ["reiju", "magellan"]) and not b.has_fx(e, "poison_immune") and not b.kit(e).is_immune_to(b, e, "poison"):
				return true
		return false
	return true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "ult" or not u["alive"]:
		return
	for e in b.alive_units(1 - int(u["team"])):
		b.apply_status(u, e, {"t": "poison", "stacks": 2, "turns": 2, "chance": 0.85, "cap_pct": 0.6})
		if e["alive"] and b.has_fx(e, "poison"):
			b.apply_status(u, e, {"t": "mod", "stat": "heal_in", "pct": -0.40, "turns": 2, "chance": 0.85, "label": "Hồi phục-40%"})
