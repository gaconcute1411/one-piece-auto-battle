extends CharacterKit
## Garp — Hero of the Marines. Fighter who grows stronger when his direct attacks break shields or defeat enemies.

const MAX_HAKI := 3
const HAKI_CRIT_DAMAGE := 0.12
const HAKI_RAGE := 15


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["heroic_haki"] = 0
	u["garp_qualified_action_id"] = -1
	u["garp_haki_at_cast_start"] = 0


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	if stat == "crit_dmg":
		return HAKI_CRIT_DAMAGE * int(u["stacks"].get("heroic_haki", 0))
	return 0.0


func taken_bonus(_b: Node, _a: Dictionary, _t: Dictionary, opts: Dictionary) -> float:
	if bool(opts.get("extra", false)) or bool(opts.get("redirected", false)) or bool(opts.get("guard_factor", false)):
		return 0.0
	return -0.10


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
	b.add_log("Garp tích lũy Haki Anh Hùng (%d/%d) và hồi 15 nộ." % [stacks, MAX_HAKI])
