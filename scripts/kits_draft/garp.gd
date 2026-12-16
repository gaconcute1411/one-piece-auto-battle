extends CharacterKit
## Garp (bản nháp) — Đấu sĩ / Phá khiên (UR).
## Khung cơ chế: -10% ST trực tiếp nhận, bỏ qua 25% DEF, +35% ST lên Lá Chắn (trong .tres).
## Phá khiên hoặc hạ địch bằng đòn trực tiếp -> +1 Haki Anh Hùng (tối đa 3, 1/hành động): +12% Crit DMG, +15 nộ (LỆCH; đầy tầng không nhận nộ).
## Galaxy Impact: mục tiêu chính 255% ATK, bỏ qua 40% DEF, chắc chắn Crit; mục tiêu phụ 85% ATK, bỏ qua 25% DEF; đủ 3 Haki trước thi triển nhân 1.25 toàn bộ hệ số.

const MAX_HAKI := 3
const HAKI_CRIT_DAMAGE := 0.12
const HAKI_RAGE := 15
const PASSIVE_IGNORE_DEF := 0.25
const ULT_MAIN_IGNORE_DEF := 0.40


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["heroic_haki"] = 0
	u["garp_qualified_action_id"] = -1
	u["garp_haki_at_cast"] = 0
	u["garp_ult_main_uid"] = -1


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	if stat == "crit_dmg":
		return HAKI_CRIT_DAMAGE * int(u["stacks"].get("heroic_haki", 0))
	return 0.0


func taken_bonus(_b: Node, _a: Dictionary, _t: Dictionary, opts: Dictionary) -> float:
	if bool(opts.get("extra", false)) or bool(opts.get("redirected", false)) or bool(opts.get("guard_factor", false)):
		return 0.0
	return -0.10


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	u["garp_haki_at_cast"] = int(u["stacks"].get("heroic_haki", 0))
	u["garp_qualified_action_id"] = -1
	if key != "ult":
		return []
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var reachable: Array = b.frontline(enemies)
	var main: Dictionary = b.pick_garp_priority(reachable)
	if main.is_empty():
		return []
	u["garp_ult_main_uid"] = int(main["uid"])
	var out: Array = enemies.duplicate()
	out.erase(main)
	out.push_front(main)
	return out


func modify_outgoing(_b: Node, a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if String(opts.get("skill_key", "")) == "ult":
		var is_main: bool = int(t["uid"]) == int(a.get("garp_ult_main_uid", -1))
		var full_power: bool = int(a.get("garp_haki_at_cast", 0)) >= MAX_HAKI
		var mscale: float = (1.0 if is_main else (1.0 / 3.0)) * (1.25 if full_power else 1.0)
		var mod := {
			"ignore_def": ULT_MAIN_IGNORE_DEF if is_main else PASSIVE_IGNORE_DEF,
			"mult_scale": mscale,
		}
		if is_main:
			mod["force_crit"] = true
		return mod
	return {"ignore_def": PASSIVE_IGNORE_DEF}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)):
		return
	var old_sh: int = int(opts.get("target_old_shield", 0))
	if (old_sh > 0 and int(t["shield"]) <= 0) or not t["alive"]:
		a["garp_qualified_action_id"] = int(b.action_id)


func on_cast(b: Node, u: Dictionary, _key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"] or int(u.get("garp_qualified_action_id", -1)) != int(b.action_id):
		return
	var stacks: int = int(u["stacks"].get("heroic_haki", 0))
	if stacks >= MAX_HAKI:
		return
	stacks += 1
	u["stacks"]["heroic_haki"] = stacks
	u["energy"] = mini(100, int(u["energy"]) + HAKI_RAGE)
	b.refresh_unit(u)
	b.float_text(b.popup_pos(u), "Haki Anh Hùng x%d" % stacks, Color(1.0, 0.82, 0.3), 20)
	b.add_log("Garp tích lũy Haki Anh Hùng (%d/%d) và hồi %d nộ." % [stacks, MAX_HAKI, HAKI_RAGE])
