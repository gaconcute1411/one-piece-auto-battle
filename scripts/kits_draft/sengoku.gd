extends CharacterKit
## Sengoku (bản nháp) — Tiên phong / Hộ vệ hàng sau (UR).
## Khung cơ chế: -15% ST nhận, Fleet Command +8% DEF / +12% Kháng toàn đội (mất khi gục).
## Hộ vệ nhận thay 30% sát thương trực tiếp đồng đội hàng sau (2 lần/hiệp, cả hành động, AoE chọn HP% thấp nhất, raw).
## <35% HP còn sống: Lá Chắn 25% HP tối đa (2 lượt) + xóa mọi debuff (1 lần/trận).
## S1: Lá Chắn 12% HP tối đa cho hàng trước đồng minh (2 lượt người nhận).

const BASE_TAKEN := -0.15
const FLEET_LABEL := "Fleet Command"
const FLEET_DEF := 0.08
const FLEET_RES := 0.12
const GUARD := {"pct": 0.30, "turns": 999, "per_round": 2, "pool": "fleet_guard", "once_per_action": true,
	"aoe_pick_lowest": true, "raw": true, "hidden": true, "undispellable": true}
const BUDDHA_BELOW := 0.35
const BUDDHA_SHIELD := 0.25
const BUDDHA_TURNS := 2
const GOLDEN_GUARD_SHIELD := 0.12
const GOLDEN_GUARD_TURNS := 2


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	if not u["alive"]:
		return 0.0
	if stat == "def":
		return FLEET_DEF
	if stat == "effect_res":
		return FLEET_RES
	return 0.0


func ally_stat_bonus(_b: Node, owner: Dictionary, _ally: Dictionary, stat: String) -> float:
	if not owner["alive"]:
		return 0.0
	if stat == "def":
		return FLEET_DEF
	if stat == "effect_res":
		return FLEET_RES
	return 0.0


func on_battle_start(b: Node, u: Dictionary) -> void:
	for ally in b.back_row_allies(int(u["team"])):
		if int(ally["uid"]) != int(u["uid"]):
			b.add_guard(u, ally, GUARD)


func after_hp_loss(b: Node, u: Dictionary, _hp_lost: int, _source_uid: int) -> void:
	if bool(u.get("sengoku_triggered", false)) or int(u["hp"]) <= 0 or b.hp_frac(u) >= BUDDHA_BELOW:
		return
	u["sengoku_triggered"] = true
	b.add_shield_layer(u, "buddha_form", int(round(float(u["max_hp"]) * BUDDHA_SHIELD)), BUDDHA_TURNS, true)
	b.cleanse_ordered(u, 99)
	b.float_text(b.popup_pos(u), "Đại Phật Kim Thân!", Color(1.0, 0.85, 0.35), 22)
	b.add_log("Sengoku hóa thân Đại Phật, nhận Lá Chắn và xóa mọi hiệu ứng bất lợi!")


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, targets: Array) -> void:
	if key != "s1":
		return
	var amount: int = int(round(float(u["max_hp"]) * GOLDEN_GUARD_SHIELD))
	for ally in targets:
		if ally["alive"]:
			b.add_shield_layer(ally, "golden_guard", amount, GOLDEN_GUARD_TURNS, false)
			b.spawn_skill_vfx(b.unit_center(ally), "shield", Color(1.0, 0.85, 0.4, 0.8), 82.0, 0.48)


func on_death(b: Node, u: Dictionary) -> void:
	for ally in b.units:
		if int(ally["team"]) != int(u["team"]):
			continue
		for effect in ally["fx"].duplicate():
			if String(effect.get("label", "")).begins_with(FLEET_LABEL) \
					or (effect["t"] == "guard" and int(effect.get("source_uid", -1)) == int(u["uid"])):
				ally["fx"].erase(effect)


func taken_bonus(_b: Node, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> float:
	return BASE_TAKEN
