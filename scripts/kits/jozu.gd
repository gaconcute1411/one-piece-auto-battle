extends CharacterKit
## Jozu – Kim Cương Jozu. Tiên phong (SSR), bức tường chống sát thương vật lý và chặn đòn cho đồng đội.
##
## Nội tại Brilliant Punk Wall: +18% DEF. Mỗi hành động tấn công trực tiếp của địch (bất kể số hit, vật lý hay phép)
## cho 1 tầng Giáp Kim Cương sau khi kết thúc (tối đa 4, đến hết trận, không bị xóa). Mỗi tầng: +4% DEF,
## giảm 3% sát thương vật lý nhận vào và phản 6% sát thương vật lý nhận vào (kể cả phần Lá Chắn hấp thụ).
## Phản sát thương mỗi hành động tối đa 80% DEF hiện tại; dùng số tầng có trước hành động đó.
## S2 Diamond Bastion: Lá Chắn có thời hạn cho bản thân và đồng đội thấp máu nhất; Chặn đòn lấy từ khối "block".

const BASE_DEF := 0.18
const FACET_MAX := 4
const FACET_DEF := 0.04
const FACET_REDUCE := 0.03
const FACET_REFLECT := 0.06
const REFLECT_CAP_DEF := 0.8
const BASTION_SHIELD := 0.12     # % HP tối đa của Jozu cho mỗi người
const BASTION_TURNS := 2


## Số tầng có hiệu lực: trong hành động đang nhận thì vẫn là số tầng trước hành động đó.
func facets(b: Node, u: Dictionary) -> int:
	if int(u.get("jozu_action", -1)) == int(b.action_id):
		return int(u.get("jozu_facets_before", 0))
	return int(u.get("jozu_facets", 0))


func stat_bonus(b: Node, u: Dictionary, stat: String) -> float:
	return BASE_DEF + FACET_DEF * facets(b, u) if stat == "def" else 0.0


func _counts(opts: Dictionary) -> bool:
	return not bool(opts.get("extra", false))


func _physical(opts: Dictionary) -> bool:
	return String(opts.get("stat", "atk")) == "atk"


func modify_incoming(b: Node, _a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if not _counts(opts):
		return dmg
	if int(t.get("jozu_action", -1)) != int(b.action_id):
		# Hit đầu tiên của một hành động mới: ghi lại số tầng trước hành động, tầng mới chỉ có hiệu lực sau đó.
		t["jozu_facets_before"] = int(t.get("jozu_facets", 0))
		t["jozu_action"] = int(b.action_id)
		t["jozu_reflected"] = 0
		t["jozu_facets"] = mini(FACET_MAX, int(t.get("jozu_facets", 0)) + 1)
		t["stacks"]["diamond_facet"] = int(t["jozu_facets"])
	if not _physical(opts):
		return dmg
	return int(round(float(dmg) * (1.0 - FACET_REDUCE * facets(b, t))))


func after_hit_taken(b: Node, a: Dictionary, t: Dictionary, dmg: int, _old_shield: int, opts: Dictionary) -> void:
	if not _counts(opts) or not _physical(opts) or not t["alive"] or not a["alive"] or dmg <= 0:
		return
	var cap: int = int(round(float(b.get_stat(t, "def")) * REFLECT_CAP_DEF))
	var left: int = cap - int(t.get("jozu_reflected", 0))
	var reflected: int = mini(left, int(round(float(dmg) * FACET_REFLECT * facets(b, t))))
	if reflected <= 0:
		return
	t["jozu_reflected"] = int(t.get("jozu_reflected", 0)) + reflected
	# Phản sát thương: không chí mạng, Lá Chắn của kẻ tấn công vẫn hấp thụ, không gây phản công dây chuyền.
	b.apply_damage(a, reflected, false, int(t["uid"]))
	b.float_text(b.popup_pos(a), str(reflected), Color(0.75, 0.9, 1.0), 18)
	b.refresh_unit(a)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "s2":
		return
	var amount: int = int(round(float(u["max_hp"]) * BASTION_SHIELD))
	var lowest: Dictionary = {}
	for ally in b.units:
		if ally["alive"] and int(ally["team"]) == int(u["team"]) and int(ally["uid"]) != int(u["uid"]):
			if lowest.is_empty() or b.hp_frac(ally) < b.hp_frac(lowest):
				lowest = ally
	for target in [u, lowest]:
		if not target.is_empty():
			b.add_shield_layer(target, "diamond_bastion", amount, BASTION_TURNS)
			b.spawn_skill_vfx(b.unit_center(target), "shield", Color(0.7, 0.9, 1.0, 0.8), 82.0, 0.48)
