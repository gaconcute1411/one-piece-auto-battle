extends CharacterKit
## Jozu (bản nháp) — Tiên phong / Chặn đòn (SSR).
## Khung cơ chế: +20% DEF. Giáp Kim Cương tối đa 4 tầng (1/hành động trực tiếp):
## mỗi tầng +3% DEF, -3% ST vật lý, phản 5% ST vật lý (theo tầng trước hành động, không Crit, trần 80% DEF hiện tại/hành động).
## S2: Lá Chắn 12% HP tối đa cho bản thân và đồng đội yếu nhất (2 lượt) + Diamond Protection (block trong .tres).

const BASE_DEF := 0.20
const FACET_MAX := 4
const FACET_DEF := 0.03
const FACET_REDUCE := 0.03
const FACET_REFLECT := 0.05
const REFLECT_CAP_DEF := 0.8
const BASTION_SHIELD := 0.12
const BASTION_TURNS := 2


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
	b.apply_damage(a, reflected, false, int(t["uid"]))
	b.float_text(b.popup_pos(a), str(reflected), Color(0.75, 0.9, 1.0), 18)
	b.refresh_unit(a)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "s2":
		return
	var amount: int = int(round(float(u["max_hp"]) * BASTION_SHIELD))
	var others: Array = []
	for ally in b.alive_units(int(u["team"])):
		if int(ally["uid"]) != int(u["uid"]):
			others.append(ally)
	var lowest: Dictionary = pick_weakest_ally(b, others)
	for target in [u, lowest]:
		if not target.is_empty():
			b.add_shield_layer(target, "diamond_bastion", amount, BASTION_TURNS)
			b.spawn_skill_vfx(b.unit_center(target), "shield", Color(0.7, 0.9, 1.0, 0.8), 82.0, 0.48)
