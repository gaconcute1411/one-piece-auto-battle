extends CharacterKit
## Sabo (bản nháp) — Pháp sư / Phá giáp (SP).
## Miễn nhiễm Burn. Đánh trực tiếp địch đang chịu Burn hoặc Magma Scorch: bỏ qua 25% DEF (Tuyệt kỹ: 40% DEF, không cộng dồn).
## S1: hàng địch đông nhất, 85% Burn 2 lượt.
## S2: toàn địch; với mục tiêu đã chịu Burn/Magma Scorch trước hit -> 85% giảm 15% DEF 2 lượt (xét riêng từng người).

const PASSIVE_IGN := 0.25
const ULT_IGN := 0.40


func is_immune_to(_b: Node, _u: Dictionary, kind: String) -> bool:
	return kind == "burn"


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


func on_action_start(b: Node, u: Dictionary, _key: String) -> void:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	var pre_uids: Array = []
	for e in enemies:
		if b.has_fx(e, "burn"):
			pre_uids.append(int(e["uid"]))
	u["sabo_pre_burn_uids"] = pre_uids


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		return _pick_crowded_row(b, enemies)
	return []


func modify_outgoing(b: Node, _a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if not b.has_fx(t, "burn"):
		return {}
	if String(opts.get("skill_key", "")) == "ult":
		return {"ignore_def": ULT_IGN}
	return {"ignore_def": PASSIVE_IGN}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)):
		return
	var is_redirected: bool = bool(opts.get("redirected", false))
	var is_block: bool = bool(opts.get("action_block_intercept", false))
	if is_redirected and not is_block:
		return
	if String(opts.get("skill_key", "")) == "s2" and t["alive"]:
		if Array(a.get("sabo_pre_burn_uids", [])).has(int(t["uid"])):
			b.apply_status(a, t, {"t": "mod", "stat": "def", "pct": -0.15, "turns": 2, "chance": 0.85, "label": "DEF-15%"})
