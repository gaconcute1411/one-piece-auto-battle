extends CharacterKit
## Kuma – Tiên phong (SSR). Paw Pad: bắt đầu trận 1 lớp, thêm 1 lớp sau mỗi 2 lượt của Kuma (tối đa 3).
## Mỗi lớp triệt tiêu 50% sát thương trực tiếp của cả một hành động tấn công nhắm vào Kuma (sau DEF và giảm sát thương,
## trước Lá Chắn); phần triệt tiêu dồn vào Pain Bubble (tối đa 30% HP tối đa, phần dư mất).
## S2 Pain Extraction: thanh tẩy + hồi máu đồng đội thấp máu nhất, tích Pain Bubble. Tuyệt kỹ xả Pain Bubble (store_bonus).

const PAD_START := 1
const PAD_MAX := 3
const PAD_EVERY_TURNS := 2
const PAD_ABSORB := 0.5
const BUBBLE_CAP := 0.30
const S1_SHIELD := 0.08        # % HP tối đa bản thân, 1 lượt
const S1_TURNS := 1
const S2_CLEANSE := 2
const S2_HEAL := 0.10          # % HP tối đa của Kuma
const S2_FROM_HEAL := 0.5      # % HP thực tế hồi được → Pain Bubble
const S2_PER_DEBUFF := 0.02    # % HP tối đa của Kuma mỗi hiệu ứng xóa được → Pain Bubble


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
	# Một lớp cho cả hành động: hit đầu tiêu hao lớp, các hit sau của cùng hành động tiếp tục được triệt tiêu.
	if int(t.get("kuma_pad_action", -1)) != int(b.action_id):
		if int(t.get("paw_pad", 0)) <= 0:
			return dmg
		t["paw_pad"] = int(t["paw_pad"]) - 1
		t["kuma_pad_action"] = int(b.action_id)
	var absorbed: int = int(round(float(dmg) * PAD_ABSORB))
	b.add_store(t, absorbed)
	return dmg - absorbed


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key == "s1":
		b.add_shield_layer(u, "pressure_shell", int(round(float(u["max_hp"]) * S1_SHIELD)), S1_TURNS)
	elif key == "s2":
		var target: Dictionary = {}
		for ally in b.units:
			if ally["alive"] and int(ally["team"]) == int(u["team"]) and int(ally["uid"]) != int(u["uid"]):
				if target.is_empty() or b.hp_frac(ally) < b.hp_frac(target):
					target = ally
		if target.is_empty():
			target = u
		# Thanh tẩy trước, hồi phục sau; chỉ tính hiệu ứng thực sự được xóa và HP thực tế hồi được.
		var removed: int = b.cleanse_ordered(target, S2_CLEANSE)
		var healed: int = b.heal_unit(u, target, float(u["max_hp"]) * S2_HEAL)
		b.add_store(u, int(round(float(healed) * S2_FROM_HEAL + float(u["max_hp"]) * S2_PER_DEBUFF * removed)))
		b.spawn_skill_vfx(b.unit_center(target), "shield", Color(0.8, 0.55, 1.0, 0.75), 82.0, 0.48)


func on_death(_b: Node, u: Dictionary) -> void:
	u["paw_pad"] = 0
	u["store"] = 0
