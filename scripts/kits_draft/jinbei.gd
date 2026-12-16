extends CharacterKit
## Jinbei (bản nháp) — Tiên phong / Hóa giải sát thương (SSR).
## Khung cơ chế: -15% ST nhận. Hải Lưu Bảo Hộ: đồng đội khác dưới 40% HP trước hành động -> hóa giải 30% ST trực tiếp
## (trước Hộ vệ và trước Lá Chắn), Jinbei hồi 4% HP tối đa (1 lần/hiệp, ưu tiên HP% thấp nhất, hoạt động khi bị khống chế).
## Đánh thường: Lá Chắn 5% HP (1 lượt). S2: Lá Chắn 8% toàn đội, riêng đồng đội khác yếu nhất 12% thay thế + xóa 1 debuff bản thân.
## Tuyệt kỹ: Thủy Triều Hộ Thể -10% sát thương trực tiếp nhận vào (2 lượt, toàn đội).

const BASE_TAKEN := -0.15
const RESCUE_BELOW := 0.40
const RESCUE_NULLIFY := 0.30
const RESCUE_HEAL := 0.04
const WATER_SHIELD := 0.05
const WATER_TURNS := 1
const BRICK_SHIELD := 0.08
const BRICK_LOWEST := 0.12
const BRICK_TURNS := 2
const TIDAL_TAKEN := -0.10
const TIDAL_TURNS := 2


func on_round_start(_b: Node, u: Dictionary, _round_num: int) -> void:
	u["jinbei_rescue_used"] = false


func _rescue_pick(b: Node, owner: Dictionary, t: Dictionary) -> int:
	if int(owner.get("jinbei_pick_action", -1)) == int(b.action_id):
		return int(owner.get("jinbei_pick_uid", -1))
	owner["jinbei_pick_action"] = int(b.action_id)
	owner["jinbei_pick_uid"] = -1
	if bool(owner.get("jinbei_rescue_used", false)):
		return -1
	var candidates: Array = b.action_targets if b.action_targets.has(t) else [t]
	var eligible: Array = []
	for c in candidates:
		if not c["alive"] or int(c["team"]) != int(owner["team"]) or int(c["uid"]) == int(owner["uid"]):
			continue
		if b.hp_frac(c) < RESCUE_BELOW:
			eligible.append(c)
	var best: Dictionary = pick_weakest_ally(b, eligible)
	owner["jinbei_pick_uid"] = int(best["uid"]) if not best.is_empty() else -1
	return int(owner["jinbei_pick_uid"])


func modify_ally_incoming(b: Node, owner: Dictionary, a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if dmg <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)) or int(a["team"]) == int(owner["team"]):
		return dmg
	if _rescue_pick(b, owner, t) != int(t["uid"]):
		return dmg
	var nullified: int = int(round(float(dmg) * RESCUE_NULLIFY))
	if not bool(owner.get("jinbei_rescue_used", false)):
		owner["jinbei_rescue_used"] = true
		b.heal_unit(owner, owner, float(owner["max_hp"]) * RESCUE_HEAL)
		b.float_text(b.popup_pos(t), "Hải Lưu Bảo Hộ", Color(0.45, 0.8, 1.0), 18)
	return dmg - nullified


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	var allies: Array = b.units.filter(func(x: Dictionary): return x["alive"] and int(x["team"]) == int(u["team"]))
	if key == "basic":
		b.add_shield_layer(u, "jinbei_water", int(round(float(u["max_hp"]) * WATER_SHIELD)), WATER_TURNS)
	elif key == "s2":
		var others: Array = []
		for ally in allies:
			if int(ally["uid"]) != int(u["uid"]):
				others.append(ally)
		var lowest: Dictionary = pick_weakest_ally(b, others)
		for ally in allies:
			var pct: float = BRICK_LOWEST if (not lowest.is_empty() and int(ally["uid"]) == int(lowest["uid"])) else BRICK_SHIELD
			b.add_shield_layer(ally, "shark_brick", int(round(float(u["max_hp"]) * pct)), BRICK_TURNS)
			b.spawn_skill_vfx(b.unit_center(ally), "shield", Color(0.45, 0.8, 1.0, 0.75), 82.0, 0.48)
		b.cleanse(u, 1)
	elif key == "ult":
		for ally in allies:
			b.add_fx(ally, {"t": "mod", "stat": "taken_direct", "pct": TIDAL_TAKEN, "turns": TIDAL_TURNS, "label": "Thủy Triều Hộ Thể"})
		b.float_text(b.popup_pos(u), "Thủy Triều Hộ Thể", Color(0.45, 0.8, 1.0), 20)


func taken_bonus(_b: Node, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> float:
	return BASE_TAKEN
