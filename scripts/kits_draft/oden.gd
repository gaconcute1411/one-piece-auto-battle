extends CharacterKit
## Kozuki Oden (bản nháp) — Đấu sĩ / Kiếm sĩ cuồng chiến (UR).
## Khung cơ chế: +8% ATK đầu trận. Kiên Cường tối đa 5 tầng (1/hành động: sống sót sau mất HP trực tiếp từ địch hoặc trả HP cho Enma):
## mỗi tầng +3% ATK, +2 điểm % ST chí mạng (LỆCH).
## Đánh thường: hút máu 20% HP thực tế bào mòn (tối đa 3% HP tối đa).
## S1: trả 4% HP tối đa (giữ >= 1 HP), 2 hit x 90%, hit 2 60% Bleed 2 lượt (30% ATK/lượt).
## S2: mục tiêu chính hàng trước 150% ATK, lan ô sau cùng cột 80% ATK; Bleed +20% ST; giảm 8% DEF 2 lượt.
## Ult: mục tiêu chính 255% ATK (Bleed bỏ qua 25% DEF + Vết Sẹo 3 lượt -20% DEF, -30% hồi phục), mục tiêu phụ 110% ATK;
## hút máu 15% tổng HP thực tế bào mòn (tối đa 12% HP tối đa).

const MAX_RESOLVE := 5
const BASE_ATK := 0.08
const STACK_ATK := 0.03
const STACK_CDMG := 0.02


func setup_unit(b: Node, u: Dictionary) -> void:
	u["stacks"]["boiled_resolve"] = 0
	u["oden_resolve_action_id"] = -1
	u["oden_action_hp_loss"] = 0
	u["oden_action_atk"] = lerpf(float(u["atk"]), float(u["mag"]), b.attack_off_share)
	u["oden_action_crit"] = float(u["crit"])
	u["oden_action_crit_dmg"] = float(u["crit_dmg"])
	u["oden_primary_uid"] = -1


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	var stacks := mini(MAX_RESOLVE, int(u["stacks"].get("boiled_resolve", 0)))
	if stat == "atk":
		return BASE_ATK + STACK_ATK * float(stacks)
	if stat == "crit_dmg":
		return STACK_CDMG * float(stacks)
	return 0.0


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	u["oden_action_atk"] = b.attack_power(u, "atk")
	u["oden_action_crit"] = b.get_stat(u, "crit")
	u["oden_action_crit_dmg"] = b.get_stat(u, "crit_dmg")
	u["oden_action_hp_loss"] = 0
	u["oden_primary_uid"] = -1
	if key == "s1":
		var requested_cost: int = int(round(float(u["max_hp"]) * 0.04))
		var paid_cost: int = mini(requested_cost, maxi(0, int(u["hp"]) - 1))
		if paid_cost > 0:
			u["hp"] = int(u["hp"]) - paid_cost
			u["oden_resolve_action_id"] = int(b.action_id)
			b.refresh_unit(u)
			b.float_text(b.popup_pos(u), "Enma -%d HP" % paid_cost, Color(1.0, 0.35, 0.3), 18)
			b.add_log("Oden trả %d HP để giải phóng Enma." % paid_cost)
		return []
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var reachable: Array = b.frontline(enemies)
	if key == "s2":
		var main: Dictionary = b.pick_enemy(reachable, false)
		if main.is_empty():
			return []
		u["oden_primary_uid"] = int(main["uid"])
		var out: Array = [main]
		if b.is_front_slot(int(main.get("slot", 0))):
			var rear_slot: int = int(main.get("slot", 0)) - 3
			for e in enemies:
				if int(e.get("slot", -1)) == rear_slot:
					out.append(e)
					break
		return out
	if key == "ult":
		var main: Dictionary = b.lowest_ratio(reachable)
		if main.is_empty():
			return []
		u["oden_primary_uid"] = int(main["uid"])
		var out: Array = enemies.duplicate()
		out.erase(main)
		out.push_front(main)
		return out
	return []


func modify_outgoing(b: Node, a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	var key := String(opts.get("skill_key", ""))
	var mod := {
		"power_snapshot": float(a.get("oden_action_atk", b.attack_power(a, "atk"))),
		"crit_snapshot": float(a.get("oden_action_crit", b.get_stat(a, "crit"))),
		"crit_dmg_snapshot": float(a.get("oden_action_crit_dmg", b.get_stat(a, "crit_dmg"))),
	}
	var is_primary: bool = int(t["uid"]) == int(a.get("oden_primary_uid", -1))
	if key == "s2":
		mod["mult_scale"] = 1.0 if is_primary else (0.80 / 1.50)
		if b.has_fx(t, "bleed"):
			mod["dealt"] = 0.20
	elif key == "ult":
		mod["mult_scale"] = 1.0 if is_primary else (1.10 / 2.55)
		if is_primary and b.has_fx(t, "bleed"):
			mod["ignore_def"] = 0.25
	return mod


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)):
		return
	var is_redirected: bool = bool(opts.get("redirected", false))
	var is_block: bool = bool(opts.get("action_block_intercept", false))
	# Chặn đòn (Jozu) nhận cả debuff thay mục tiêu; Hộ vệ (Sengoku) không nhận debuff.
	if is_redirected and not is_block:
		return
	var key := String(opts.get("skill_key", ""))
	if key == "s1" and int(opts.get("hit_index", -1)) == 1 and t["alive"]:
		b.apply_status(a, t, {
			"t": "bleed", "turns": 2, "source_pct": 0.30,
			"source_atk_snapshot": float(a.get("oden_action_atk", b.attack_power(a, "atk"))),
			"scale": "atk", "chance": 0.60, "label": "Chảy máu · Enma",
		})
	elif key == "ult" and (int(t["uid"]) == int(a.get("oden_primary_uid", -1)) or is_block) and t["alive"]:
		b.add_fx(t, {"t": "oden_scar_draft", "turns": 3, "source_uid": int(a["uid"]), "label": "Vết Sẹo · DEF-20% · Hồi phục-30%"})
		b.float_text(b.popup_pos(t), "Vết Sẹo", Color(1.0, 0.35, 0.28), 18)


func after_direct_hp_loss(b: Node, a: Dictionary, t: Dictionary, hp_lost: int, opts: Dictionary) -> void:
	if hp_lost <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return
	if t["id"] == "oden" and b.is_draft(t) and int(a["team"]) != int(t["team"]):
		t["oden_resolve_action_id"] = int(b.action_id)
	if a["id"] == "oden" and b.is_draft(a):
		a["oden_action_hp_loss"] = int(a.get("oden_action_hp_loss", 0)) + hp_lost


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var total_hp_loss: int = int(u.get("oden_action_hp_loss", 0)) + int(b.action_summary.get("guard_redirect_hp_lost", 0))
	if key == "basic":
		var basic_heal: float = minf(float(total_hp_loss) * 0.20, float(u["max_hp"]) * 0.03)
		if basic_heal > 0.0:
			b.heal_unit(u, u, basic_heal)
	elif key == "ult":
		var ult_heal: float = minf(float(total_hp_loss) * 0.15, float(u["max_hp"]) * 0.12)
		if ult_heal > 0.0:
			b.heal_unit(u, u, ult_heal)


func on_action_end(b: Node, u: Dictionary, completed_action_id: int) -> void:
	if u["id"] != "oden" or not b.is_draft(u) or not u["alive"]:
		return
	if int(u.get("oden_resolve_action_id", -1)) != completed_action_id:
		return
	var stacks := int(u["stacks"].get("boiled_resolve", 0))
	if stacks < MAX_RESOLVE:
		u["stacks"]["boiled_resolve"] = stacks + 1
		b.float_text(b.popup_pos(u), "Kiên Cường x%d" % (stacks + 1), Color(1.0, 0.62, 0.3), 18)
		b.refresh_unit(u)
	u["oden_resolve_action_id"] = -1
