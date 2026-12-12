extends CharacterKit
## Sengoku – Đại Phật. Tiên phong / Hỗ trợ (UR), hàng trước, bảo vệ đội hình.
##
## Nội tại Golden Buddha Form: giảm sát thương nhận; hào quang Fleet Command (+DEF, +Kháng cho cả đội khi còn sống);
## Hộ vệ đồng đội hàng sau (nhận thay một phần sát thương trực tiếp, giới hạn mỗi hiệp);
## Đại Phật khẩn cấp lần đầu dưới ngưỡng HP: Lá Chắn có thời hạn + xóa mọi hiệu ứng bất lợi.
## S1 Golden Guard: Lá Chắn có thời hạn cho đồng đội hàng trước (kể cả bản thân), theo % HP tối đa của Sengoku.

const BASE_TAKEN := -0.15
const FLEET_LABEL := "Fleet Command"
const FLEET_DEF := 0.10
const FLEET_RES := 0.15
const GUARD := {"pct": 0.25, "turns": 999, "per_round": 2, "pool": "fleet_guard", "once_per_action": true,
	"aoe_pick_lowest": true, "raw": true, "hidden": true, "undispellable": true}
const BUDDHA_BELOW := 0.35
const BUDDHA_SHIELD := 0.25      # % HP tối đa của Sengoku
const BUDDHA_TURNS := 2
const GOLDEN_GUARD_SHIELD := 0.10  # S1: % HP tối đa của Sengoku cho mỗi người
const GOLDEN_GUARD_TURNS := 2


func on_battle_start(b: Node, u: Dictionary) -> void:
	for ally in b.units:
		if ally["team"] != u["team"]:
			continue
		b.add_fx(ally, {"t": "mod", "stat": "def", "pct": FLEET_DEF, "turns": 999, "hidden": true, "label": FLEET_LABEL + " · DEF+10%"})
		b.add_fx(ally, {"t": "mod", "stat": "effect_res", "pct": FLEET_RES, "turns": 999, "hidden": true, "label": FLEET_LABEL + " · Kháng+15%"})
	# Hộ vệ đồng đội hàng sau (đội không chia hàng thì là mọi đồng đội khác).
	for ally in b.back_row_allies(int(u["team"])):
		if int(ally["uid"]) != int(u["uid"]):
			b.add_guard(u, ally, GUARD)


## Đại Phật khẩn cấp: lập tức khi HP lần đầu xuống dưới ngưỡng mà vẫn còn sống.
func after_hp_loss(b: Node, u: Dictionary, _hp_lost: int, _source_uid: int) -> void:
	if bool(u.get("sengoku_triggered", false)) or int(u["hp"]) <= 0 or b.hp_frac(u) >= BUDDHA_BELOW:
		return
	u["sengoku_triggered"] = true
	b.add_shield_layer(u, "buddha_form", int(round(float(u["max_hp"]) * BUDDHA_SHIELD)), BUDDHA_TURNS, true)
	b.cleanse_ordered(u, 99)   # xóa toàn bộ, kể cả khống chế cứng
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


## Nội tại cố định: cộng dồn với buff giảm sát thương khác (fx cùng chỉ số thì chỉ lấy mạnh nhất).
func taken_bonus(_b: Node, _a: Dictionary, _t: Dictionary, _opts: Dictionary) -> float:
	return BASE_TAKEN
