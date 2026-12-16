extends CharacterKit
## Whitebeard (bản nháp) — Đấu sĩ / Chấn động (UR).
## Khung cơ chế: +8% HP tối đa (mức nhẹ), +15% DEF (mức vừa).
## Mốc 70% và 35% HP: +1 Ý Chí Bất Khuất (+10% ATK/tầng LỆCH, tối đa 2) + phản kích toàn địch 35% ATK (1 lần/hành động).
## Chống chí tử 1 lần/trận: còn 1 HP, Lá Chắn 15% HP tối đa (1 lượt), +20 nộ.
## Tuyệt kỹ Seaquake: cơ bản 157.5% ATK, cứ mỗi 3% HP tối đa đã mất +10% sát thương gây ra tuyến tính (ngoài trần),
## dưới 35% HP bỏ qua 25% DEF, chốt HP và ATK khi bắt đầu thi triển.

const HP_BONUS := 1.08
const DEF_BONUS := 0.15
const MAX_WILL := 2
const WILL_ATK := 0.10
const COUNTER_DAMAGE := 0.35
const LAST_STAND_SHIELD := 0.15
const LAST_STAND_ENERGY := 20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["max_hp"] = int(round(float(u["max_hp"]) * HP_BONUS))
	u["hp"] = u["max_hp"]
	u["whitebeard_saved"] = false
	u["whitebeard_thresholds"] = []


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	if stat == "def":
		return DEF_BONUS
	if stat == "atk":
		return WILL_ATK * mini(MAX_WILL, int(u["stacks"].get("quake_counter", 0)))
	return 0.0


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	if key == "ult":
		u["wb_ult_hp_pct"] = b.hp_frac(u)
		u["wb_ult_atk"] = b.attack_power(u, "atk")
	return []


func modify_outgoing(b: Node, a: Dictionary, _t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if String(opts.get("skill_key", "")) != "ult":
		return {}
	var hp_pct: float = float(a.get("wb_ult_hp_pct", b.hp_frac(a))) * 100.0
	var lost_steps: int = maxi(0, floori((100.0 - hp_pct) / 3.0 + 0.00001))
	var out := {
		"dealt": 0.10 * float(lost_steps),
		"power_snapshot": float(a.get("wb_ult_atk", b.attack_power(a, "atk"))),
	}
	if hp_pct < 35.0:
		out["ignore_def"] = 0.25
	return out


func on_passive_check(b: Node, u: Dictionary) -> void:
	if not u["alive"]:
		return
	var crossed: int = 0
	for threshold in [0.70, 0.35]:
		var threshold_key: String = str(threshold)
		if b.hp_frac(u) <= float(threshold) and not u["whitebeard_thresholds"].has(threshold_key):
			u["whitebeard_thresholds"].append(threshold_key)
			crossed += 1
	if crossed <= 0:
		return
	u["stacks"]["quake_counter"] = mini(MAX_WILL, int(u["stacks"].get("quake_counter", 0)) + crossed)
	var counter_atk: float = b.attack_power(u, "atk")
	for enemy in b.alive_units(1 - int(u["team"])):
		b.deal_damage(u, enemy, "atk", COUNTER_DAMAGE, 0.0, {"extra": true})
	b.float_text(b.popup_pos(u), "Ý Chí Bất Khuất x%d" % int(u["stacks"]["quake_counter"]), Color(1.0, 0.72, 0.28), 20)
	b.add_log("Whitebeard giải phóng Chấn Động Phản Kích (%d ATK)!" % int(round(counter_atk * COUNTER_DAMAGE)))


func before_hp_loss(b: Node, u: Dictionary, amount: int, _source_uid: int) -> int:
	if amount < int(u["hp"]) or bool(u.get("whitebeard_saved", false)):
		return amount
	u["whitebeard_saved"] = true
	var saved_damage: int = maxi(0, int(u["hp"]) - 1)
	b.add_shield_layer(u, "whitebeard_unyielding", int(round(float(u["max_hp"]) * LAST_STAND_SHIELD)), 1, false)
	u["energy"] = mini(100, int(u["energy"]) + LAST_STAND_ENERGY)
	b.refresh_unit(u)
	b.float_text(b.popup_pos(u), "BẤT KHUẤT!", Color(1.0, 0.78, 0.28), 24)
	b.add_log("Whitebeard kích hoạt Bất Khuất, giữ lại 1 HP!")
	return saved_damage
