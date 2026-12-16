extends CharacterKit
## Kuma (bản nháp) — Tiên phong / Paw Pad & Pain Bubble (SSR).
## Khung cơ chế: bắt đầu 1 Paw Pad, +1 sau mỗi 2 lượt bản thân (tối đa 3, mất khi chết).
## Mỗi lớp hóa giải 50% sát thương trực tiếp của 1 hành động (sau DEF/giảm ST, trước Lá Chắn), dồn vào Pain Bubble (tối đa 30% HP tối đa).
## S1: Lá Chắn 8% HP tối đa (1 lượt).
## S2: đồng đội khác yếu nhất (còn mình thì bản thân), xóa tối đa 2 debuff ưu tiên, hồi 10% HP tối đa Kuma,
## lưu 50% HP thực tế hồi + 2% HP tối đa/debuff xóa vào Pain Bubble.

const PAD_START := 1
const PAD_MAX := 3
const PAD_EVERY_TURNS := 2
const PAD_ABSORB := 0.50
const BUBBLE_CAP := 0.30
const S1_SHIELD := 0.08
const S1_TURNS := 1
const S2_CLEANSE := 2
const S2_HEAL := 0.10
const S2_FROM_HEAL := 0.50
const S2_PER_DEBUFF := 0.02


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["paw_pad"] = 0
	u["store_cap_pct"] = BUBBLE_CAP


func on_battle_start(_b: Node, u: Dictionary) -> void:
	u["paw_pad"] = PAD_START
	u["kuma_turns"] = 0


func on_turn_end(_b: Node, u: Dictionary) -> void:
	u["kuma_turns"] = int(u.get("kuma_turns", 0)) + 1
	if int(u["kuma_turns"]) % PAD_EVERY_TURNS == 0:
		u["paw_pad"] = mini(PAD_MAX, int(u.get("paw_pad", 0)) + 1)


func modify_incoming(b: Node, _a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if bool(opts.get("extra", false)) or dmg <= 0:
		return dmg
	if int(t.get("kuma_pad_action", -1)) != int(b.action_id):
		if int(t.get("paw_pad", 0)) <= 0:
			return dmg
		t["paw_pad"] = int(t["paw_pad"]) - 1
		t["kuma_pad_action"] = int(b.action_id)
	var absorbed: int = int(round(float(dmg) * PAD_ABSORB))
	b.add_store(t, absorbed)
	return dmg - absorbed


func _has_debuff(b: Node, unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if b.is_cleansable_debuff(f):
			return true
	return false


func _pick_s2_target(b: Node, u: Dictionary) -> Dictionary:
	var others_need: Array = []
	for ally in b.alive_units(int(u["team"])):
		if int(ally["uid"]) != int(u["uid"]) and (int(ally["hp"]) < int(ally["max_hp"]) or _has_debuff(b, ally)):
			others_need.append(ally)
	if not others_need.is_empty():
		return pick_weakest_ally(b, others_need)
	if int(u["hp"]) < int(u["max_hp"]) or _has_debuff(b, u):
		return u
	return {}


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "s2":
		return not _pick_s2_target(b, u).is_empty()
	return true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key == "s1":
		b.add_shield_layer(u, "pressure_shell", int(round(float(u["max_hp"]) * S1_SHIELD)), S1_TURNS)
	elif key == "s2":
		var target: Dictionary = _pick_s2_target(b, u)
		if target.is_empty():
			return
		var removed: int = b.cleanse_ordered(target, S2_CLEANSE)
		var healed: int = b.heal_unit(u, target, float(u["max_hp"]) * S2_HEAL)
		b.add_store(u, int(round(float(healed) * S2_FROM_HEAL + float(u["max_hp"]) * S2_PER_DEBUFF * removed)))
		b.spawn_skill_vfx(b.unit_center(target), "shield", Color(0.8, 0.55, 1.0, 0.75), 82.0, 0.48)


func on_death(_b: Node, u: Dictionary) -> void:
	u["paw_pad"] = 0
	u["store"] = 0
