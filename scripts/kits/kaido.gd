extends CharacterKit
## Kaido – King of the Beasts. Tiên phong (UR), hàng trước, chống chịu tăng dần.
##
## Nội tại Long Lân Bất Hoại: giảm sát thương nhận, +Kháng hiệu ứng; tầng Túy Long (đến hết trận) tăng ATK/DEF
## và giảm thêm sát thương nhận; hồi sinh một lần dưới 30% HP.
## S2 Dragon Scales: Lá Chắn riêng (hấp thụ trước) + Khiêu khích toàn bộ địch, Khiêu khích tồn tại theo Lá Chắn;
## Lá Chắn bị đòn đánh phá vỡ thì hủy Khiêu khích và phản công kẻ phá bằng Kanabo Smash.
## Tuyệt kỹ: sau khi đánh tạo Lá Chắn thường có thời hạn (không Khiêu khích, không phản công).

const BASE_TAKEN := -0.12        # giảm sát thương nhận vào
const BASE_RES := 0.30           # +Kháng hiệu ứng
const STACK_MAX := 4             # tầng Túy Long tối đa
const STACK_ATK := 0.03          # mỗi tầng: +ATK
const STACK_DEF := 0.03          # mỗi tầng: +DEF
const STACK_TAKEN := 0.03        # mỗi tầng: giảm thêm sát thương nhận
const REBIRTH_BELOW := 0.30
const REBIRTH_HEAL := 0.22
const REBIRTH_ENERGY := 40
const SCALES_SHIELD := 0.15      # S2: Lá Chắn = % HP tối đa
const SCALES_TURNS := 2
const ULT_SHIELD := 0.15         # Tuyệt kỹ: Lá Chắn = % HP tối đa
const ULT_TURNS := 2

const SCALES := "dragon_scales"
const ULT_LAYER := "flame_dragon"


# --- Túy Long ---------------------------------------------------------------

func stat_bonus(b: Node, u: Dictionary, stat: String) -> float:
	if stat == "atk":
		return STACK_ATK * b.stack(u, "drunken_dragon")
	if stat == "def":
		return STACK_DEF * b.stack(u, "drunken_dragon")
	if stat == "effect_res":
		return BASE_RES   # nội tại cố định, cộng dồn với buff khác
	return 0.0


func taken_bonus(b: Node, _a: Dictionary, t: Dictionary, _opts: Dictionary) -> float:
	return BASE_TAKEN - STACK_TAKEN * b.stack(t, "drunken_dragon")


## Mỗi hành động tấn công trực tiếp của địch trúng Kaido (kể cả bị Lá Chắn đỡ) cho 1 tầng; đòn nhiều hit chỉ 1 tầng.
func on_hit_by(b: Node, a: Dictionary, t: Dictionary, _dmg: int) -> void:
	if int(a["team"]) == int(t["team"]) or int(t.get("kaido_stack_action", -1)) == int(b.action_id):
		return
	t["kaido_stack_action"] = int(b.action_id)
	var before: int = b.stack(t, "drunken_dragon")
	if before >= STACK_MAX:
		return
	t["stacks"]["drunken_dragon"] = before + 1
	b.spawn_kaido_vfx("kaido_scale_stack", b.unit_center(t) + Vector2(0.0, -8.0), 74.0, 0.28)


# --- Hồi sinh ---------------------------------------------------------------

func after_hp_loss(b: Node, t: Dictionary, _hp_lost: int, _source_uid: int) -> void:
	if b.hp_frac(t) >= REBIRTH_BELOW or bool(t.get("kaido_triggered", false)):
		return
	t["kaido_triggered"] = true
	t["hp"] = mini(int(t["max_hp"]), int(t["hp"]) + int(round(float(t["max_hp"]) * REBIRTH_HEAL)))
	t["energy"] = mini(100, int(t["energy"]) + REBIRTH_ENERGY)
	b.cleanse(t, 99)
	b.spawn_kaido_vfx("kaido_rebirth", b.unit_center(t), 145.0, 0.72)
	b.float_text(b.popup_pos(t), "Long Lân Bất Hoại · +22% HP · +40 Nộ", Color(0.55, 0.95, 1.0), 20)
	b.refresh_unit(t)
	b.add_log("Kaido kích hoạt Long Lân Bất Hoại, hồi 22% HP và 40 nộ!")


# --- S2 Dragon Scales và Tuyệt kỹ ----------------------------------------------

func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key == "s2":
		b.add_shield_layer(u, SCALES, int(round(float(u["max_hp"]) * SCALES_SHIELD)), SCALES_TURNS, true)
		b.spawn_kaido_vfx("kaido_guard_flash", b.unit_center(u), 94.0, 0.36)
		b.attach_kaido_aura(u, "kaido_guard", 7)
		u["kaido_counter_ready"] = true
		for enemy in b.alive_units(1 - int(u["team"])):
			_taunt(b, u, enemy)
	elif key == "ult":
		b.add_shield_layer(u, ULT_LAYER, int(round(float(u["max_hp"]) * ULT_SHIELD)), ULT_TURNS, false)
		b.attach_kaido_aura(u, "kaido_guard", 7)


## Khiêu khích tồn tại theo Lá Chắn: thời hạn rất dài, được gỡ khi Lá Chắn kết thúc. Tỷ lệ cơ bản 100%,
## chịu Kháng hiệu ứng như mọi hiệu ứng có tỷ lệ.
func _taunt(b: Node, u: Dictionary, enemy: Dictionary) -> void:
	var chance: float = clampf(1.0 + b.get_stat(u, "accuracy") - b.get_stat(enemy, "effect_res"), 0.05, 0.95)
	if b.rng.randf() > chance:
		return
	_clear_taunt_on(u, enemy)
	b.add_fx(enemy, {"t": "taunt", "turns": 99, "source_uid": int(u["uid"]), "kaido_scales": true, "label": "Khiêu khích · Kaido"})
	b.float_text(b.popup_pos(enemy), "Khiêu khích!", Color(1.0, 0.65, 0.35), 20)


func _clear_taunt_on(u: Dictionary, enemy: Dictionary) -> void:
	for f in enemy["fx"].duplicate():
		if f["t"] == "taunt" and bool(f.get("kaido_scales", false)) and int(f.get("source_uid", -1)) == int(u["uid"]):
			enemy["fx"].erase(f)


func _cancel_taunts(b: Node, u: Dictionary) -> void:
	for enemy in b.units:
		if int(enemy["team"]) != int(u["team"]):
			_clear_taunt_on(u, enemy)
			b.refresh_unit(enemy)


func on_shield_layer_end(b: Node, u: Dictionary, layer_id: String, reason: String, source_uid: int) -> void:
	if layer_id != SCALES:
		if b.shield_layer_amount(u, SCALES) <= 0 and u.get("kaido_guard_fx") is Node2D and is_instance_valid(u["kaido_guard_fx"]):
			u["kaido_guard_fx"].queue_free()
			u["kaido_guard_fx"] = null
		return
	_cancel_taunts(b, u)
	if u.get("kaido_guard_fx") is Node2D and is_instance_valid(u["kaido_guard_fx"]):
		u["kaido_guard_fx"].queue_free()
	u["kaido_guard_fx"] = null
	if reason == "broken" and bool(u.get("kaido_counter_ready", false)):
		u["kaido_counter_target"] = source_uid   # phản công sau khi đòn phá vỡ kết thúc (after_hit_taken)
	else:
		u["kaido_counter_ready"] = false
	if reason == "expired" or reason == "broken":
		b.spawn_kaido_vfx("kaido_shatter", b.unit_center(u), 74.0, 0.36)


## Lá Chắn Dragon Scales vừa bị đòn của a phá vỡ: phản công bằng Kanabo Smash (1 lần mỗi lần dùng S2).
func after_hit_taken(b: Node, a: Dictionary, t: Dictionary, _dmg: int, _old_shield: int, _opts: Dictionary) -> void:
	if int(t.get("kaido_counter_target", -1)) != int(a["uid"]):
		return
	t["kaido_counter_target"] = -1
	t["kaido_counter_ready"] = false
	if not t["alive"] or not a["alive"]:
		return
	b.spawn_kaido_vfx("kaido_counter", b.unit_center(a), 66.0, 0.30)
	b.float_text(b.popup_pos(t), "Phản công!", Color(1.0, 0.75, 0.35), 20)
	var counter_sk: Dictionary = t["skills"]["basic"]
	var counter_mult: float = b.skill_mult(t, a, counter_sk, float(counter_sk["hits"][0]))
	var counter_dmg: int = b.deal_damage(t, a, "atk", counter_mult, 0.0, {"extra": true})
	if counter_dmg > 0 and a["alive"]:
		for counter_fx in counter_sk.get("on_hit", []):
			b.apply_status(t, a, counter_fx)


## Lá Chắn vỡ vì nguồn không phải đòn đánh (độc, phản sát thương...): không phản công.
func on_turn_end(_b: Node, u: Dictionary) -> void:
	if int(u.get("kaido_counter_target", -1)) >= 0:
		u["kaido_counter_target"] = -1
		u["kaido_counter_ready"] = false


func on_death(b: Node, u: Dictionary) -> void:
	_cancel_taunts(b, u)
	u["kaido_counter_target"] = -1
	u["kaido_counter_ready"] = false
