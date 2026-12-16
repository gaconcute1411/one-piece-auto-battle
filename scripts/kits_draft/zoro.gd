extends CharacterKit
## Zoro (bản nháp) — Đấu sĩ / Kết liễu (SP).
## Kiếm Ý: bắt đầu 1 tầng, tối đa 6. Mỗi hit gây sát thương của basic/s1/s2 cho 1 tầng (tối đa 3/hành động).
## Đòn chí tử đầu tiên mỗi trận: còn 1 HP, xóa mọi hiệu ứng bất lợi, hồi 30 nộ.
## S1: hit cuối 30% Bleed (30% ATK/lượt, 2 lượt).
## S2: +20 điểm % Tỉ lệ chí mạng và ST chí mạng cho đòn này.
## Tuyệt kỹ Ashura: địch HP hiện tại thấp nhất trong tầm (không xuyên hàng), tiêu toàn bộ Kiếm Ý (+5%/tầng),
## nếu hạ gục đánh tiếp 6 hit ở 30% lên một mục tiêu mới (1 lần duy nhất), hành động sát thương riêng.

const MAX_STACKS := 6
const MAX_GAIN_PER_ACTION := 3
const ULT_PCT_PER_STACK := 0.05
const FOLLOWUP_SCALE := 0.30
const DEATH_SAVE_ENERGY := 35


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["sword_intent"] = 1
	u["zoro_saved_once"] = false
	u["zoro_gain_action"] = -1
	u["zoro_gain_count"] = 0
	u["zoro_ult_consumed"] = 0
	u["zoro_ult_action"] = -1


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	if key != "ult":
		return []
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var consumed: int = int(u["stacks"].get("sword_intent", 0))
	u["zoro_ult_consumed"] = consumed
	u["zoro_ult_action"] = int(b.action_id)
	u["stacks"]["sword_intent"] = 0
	var reachable: Array = b.frontline(enemies)
	return [pick_lowest_hp(b, reachable)]


func modify_outgoing(b: Node, a: Dictionary, _t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	var key := String(opts.get("skill_key", ""))
	if key == "s2":
		return {"crit": 0.20, "crit_dmg": 0.30}
	if key == "ult" or bool(opts.get("zoro_followup", false)):
		var consumed: int = int(a.get("zoro_ult_consumed", 0))
		if consumed > 0:
			return {"dealt": ULT_PCT_PER_STACK * float(consumed)}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)):
		return
	var is_redirected: bool = bool(opts.get("redirected", false))
	var is_block: bool = bool(opts.get("action_block_intercept", false))
	if is_redirected and not is_block:
		return
	var key := String(opts.get("skill_key", ""))
	if key in ["basic", "s1", "s2"]:
		if int(a.get("zoro_gain_action", -1)) != int(b.action_id):
			a["zoro_gain_action"] = int(b.action_id)
			a["zoro_gain_count"] = 0
		if int(a.get("zoro_gain_count", 0)) < MAX_GAIN_PER_ACTION:
			a["zoro_gain_count"] = int(a["zoro_gain_count"]) + 1
			var cur: int = int(a["stacks"].get("sword_intent", 0))
			if cur < MAX_STACKS:
				a["stacks"]["sword_intent"] = cur + 1
				b.float_text(b.popup_pos(a), "Kiếm Ý x%d" % int(a["stacks"]["sword_intent"]), Color(0.5, 1.0, 0.6), 16)
	if key == "s1" and int(opts.get("hit_index", -1)) == 2 and t["alive"]:
		b.apply_status(a, t, {"t": "bleed", "turns": 2, "source_pct": 0.30, "scale": "atk", "chance": 0.30, "label": "Chảy máu"})


func on_cast(b: Node, u: Dictionary, key: String, sk: Dictionary, targets: Array) -> void:
	if key != "ult" or not u["alive"] or targets.is_empty():
		return
	var first_target: Dictionary = targets[0]
	if first_target["alive"]:
		return
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return
	var taunter: Dictionary = b.taunt_source(u)
	var next_target: Dictionary = taunter if not taunter.is_empty() else pick_lowest_hp(b, b.frontline(enemies))
	if next_target.is_empty() or not next_target["alive"]:
		return
	# Tính là hành động sát thương riêng để Haki Quan Sát / Tách Rời / Paw Pad tách biệt với chuỗi đầu.
	b.action_id += 1
	var hits: Array = sk.get("hits", [0.45, 0.45, 0.45, 0.45, 0.45, 0.85])
	for i in hits.size():
		if not u["alive"] or not next_target["alive"]:
			break
		var hit_mult: float = float(hits[i]) * FOLLOWUP_SCALE
		var fopts := {
			"is_ultimate": true,
			"skill_key": "ult",
			"hit_index": i,
			"hit_count": hits.size(),
			"area": false,
			"pierce": false,
			"single_target_action": true,
			"zoro_followup": true,
		}
		if i == hits.size() - 1:
			fopts["force_crit"] = true
			fopts["crit_dmg_bonus"] = float(sk.get("last_crit_dmg_bonus", 0.2))
		b.deal_damage(u, next_target, "atk", b.skill_mult(u, next_target, sk, hit_mult), 0.0, fopts)


func before_hp_loss(b: Node, t: Dictionary, amount: int, _source_uid: int) -> int:
	if amount < int(t["hp"]) or bool(t.get("zoro_saved_once", false)):
		return amount
	t["zoro_saved_once"] = true
	var saved: int = maxi(0, int(t["hp"]) - 1)
	b.cleanse(t, 99)
	t["energy"] = mini(100, int(t["energy"]) + DEATH_SAVE_ENERGY)
	b.refresh_unit(t)
	b.float_text(b.popup_pos(t), "KIẾM Ý BẤT DIỆT!", Color(0.5, 1.0, 0.6), 24)
	b.add_log("Zoro giữ lại 1 HP, xóa mọi hiệu ứng bất lợi và hồi %d nộ!" % DEATH_SAVE_ENERGY)
	return saved
