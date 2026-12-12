extends CharacterKit
## Jinbei – Hiệp Sĩ Biển Cả. Tiên phong / Bảo hộ (SSR), hóa giải sát thương và cứu nguy đồng đội thấp máu.
##
## Nội tại Helmsman's Resolve: giảm 15% sát thương nhận vào. Hải Lưu Bảo Hộ: khi một đồng đội khác dưới 40% HP
## (xét trước hành động) bị một hành động tấn công trực tiếp nhắm vào (đơn, nhiều hit, diện rộng, hàng, cột),
## hóa giải 30% sát thương trực tiếp người đó nhận trong cả hành động (trước Lá Chắn, không chuyển cho ai),
## rồi Jinbei hồi 4% HP tối đa. Một lần mỗi hiệp; nhiều người đủ điều kiện thì chọn người có tỷ lệ HP thấp nhất.
## Đánh thường: Lá Chắn 5% HP trong 1 lượt. S2: Lá Chắn có thời hạn cho cả đội. Tuyệt kỹ: Thủy Triều Hộ Thể.

const BASE_TAKEN := -0.15
const RESCUE_BELOW := 0.40
const RESCUE_NULLIFY := 0.30
const RESCUE_HEAL := 0.04
const WATER_SHIELD := 0.05     # đánh thường, % HP tối đa bản thân
const WATER_TURNS := 1
const BRICK_SHIELD := 0.07     # S2, % HP tối đa Jinbei cho mỗi người
const BRICK_BONUS := 0.05      # S2, thêm cho đồng đội khác thấp máu nhất
const BRICK_TURNS := 2
const TIDAL_TAKEN := -0.12     # tuyệt kỹ
const TIDAL_TURNS := 2


func on_round_start(_b: Node, u: Dictionary, _round_num: int) -> void:
	u["jinbei_rescue_used"] = false


## Người được bảo hộ trong hành động hiện tại (chọn một lần ở hit đầu tiên, theo HP trước hành động), hoặc -1.
func _rescue_pick(b: Node, owner: Dictionary, t: Dictionary) -> int:
	if int(owner.get("jinbei_pick_action", -1)) == int(b.action_id):
		return int(owner.get("jinbei_pick_uid", -1))
	owner["jinbei_pick_action"] = int(b.action_id)
	owner["jinbei_pick_uid"] = -1
	if bool(owner.get("jinbei_rescue_used", false)):
		return -1
	var candidates: Array = b.action_targets if b.action_targets.has(t) else [t]
	var best: Dictionary = {}
	for c in candidates:
		if not c["alive"] or int(c["team"]) != int(owner["team"]) or int(c["uid"]) == int(owner["uid"]):
			continue
		if b.hp_frac(c) < RESCUE_BELOW and (best.is_empty() or b.hp_frac(c) < b.hp_frac(best)):
			best = c
	owner["jinbei_pick_uid"] = int(best["uid"]) if not best.is_empty() else -1
	return int(owner["jinbei_pick_uid"])


func modify_ally_incoming(b: Node, owner: Dictionary, a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if dmg <= 0 or bool(opts.get("extra", false)) or int(a["team"]) == int(owner["team"]):
		return dmg
	if _rescue_pick(b, owner, t) != int(t["uid"]):
		return dmg
	var nullified: int = int(round(float(dmg) * RESCUE_NULLIFY))
	if not bool(owner.get("jinbei_rescue_used", false)):
		# Lần hóa giải đầu tiên của hành động: tiêu hao lượt của hiệp và hồi máu cho Jinbei.
		owner["jinbei_rescue_used"] = true
		b.heal_unit(owner, owner, float(owner["max_hp"]) * RESCUE_HEAL)
		b.float_text(b.popup_pos(t), "Hải Lưu Bảo Hộ", Color(0.45, 0.8, 1.0), 18)
	return dmg - nullified


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	var allies: Array = b.units.filter(func(x: Dictionary): return x["alive"] and int(x["team"]) == int(u["team"]))
	if key == "basic":
		b.add_shield_layer(u, "jinbei_water", int(round(float(u["max_hp"]) * WATER_SHIELD)), WATER_TURNS)
	elif key == "s2":
		var lowest: Dictionary = {}
		for ally in allies:
			if int(ally["uid"]) != int(u["uid"]) and (lowest.is_empty() or b.hp_frac(ally) < b.hp_frac(lowest)):
				lowest = ally
		for ally in allies:
			var pct: float = BRICK_SHIELD + (BRICK_BONUS if not lowest.is_empty() and int(ally["uid"]) == int(lowest["uid"]) else 0.0)
			b.add_shield_layer(ally, "shark_brick", int(round(float(u["max_hp"]) * pct)), BRICK_TURNS)
			b.spawn_skill_vfx(b.unit_center(ally), "shield", Color(0.45, 0.8, 1.0, 0.75), 82.0, 0.48)
		b.cleanse(u, 1)
	elif key == "ult":
		for ally in allies:
			b.add_fx(ally, {"t": "mod", "stat": "taken", "pct": TIDAL_TAKEN, "turns": TIDAL_TURNS, "label": "Thủy Triều Hộ Thể"})
		b.float_text(b.popup_pos(u), "Thủy Triều Hộ Thể", Color(0.45, 0.8, 1.0), 20)


## Nội tại cố định: cộng dồn với buff giảm sát thương khác (fx cùng chỉ số thì chỉ lấy mạnh nhất).
func taken_bonus(_b: Node, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> float:
	return BASE_TAKEN
