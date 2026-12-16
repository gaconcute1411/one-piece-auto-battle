extends CharacterKit
## Kozuki Oden — Boiled Resolve / Berserker swordsman.

const MAX_RESOLVE := 5


func setup_unit(b: Node, u: Dictionary) -> void:
	u["stacks"]["boiled_resolve"] = 0
	u["oden_resolve_action_id"] = -1
	u["oden_action_hp_loss"] = 0
	u["oden_action_atk"] = lerpf(float(u["atk"]), float(u["mag"]), b.attack_off_share)
	u["oden_action_crit"] = float(u["crit"])
	u["oden_action_crit_dmg"] = float(u["crit_dmg"])


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	var stacks := mini(MAX_RESOLVE, int(u["stacks"].get("boiled_resolve", 0)))
	if stat == "atk":
		return 0.10 + 0.04 * float(stacks)
	if stat == "crit_dmg":
		return 0.02 * float(stacks)
	return 0.0


func after_direct_hp_loss(_b: Node, a: Dictionary, t: Dictionary, hp_lost: int, opts: Dictionary) -> void:
	if hp_lost <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return
	if t["id"] == "oden" and int(a["team"]) != int(t["team"]):
		t["oden_resolve_action_id"] = int(_b.get("action_id"))
	if a["id"] == "oden":
		a["oden_action_hp_loss"] = int(a.get("oden_action_hp_loss", 0)) + hp_lost


func on_action_end(b: Node, u: Dictionary, completed_action_id: int) -> void:
	if u["id"] != "oden" or not u["alive"]:
		return
	if int(u.get("oden_resolve_action_id", -1)) != completed_action_id:
		return
	var stacks := int(u["stacks"].get("boiled_resolve", 0))
	if stacks < MAX_RESOLVE:
		u["stacks"]["boiled_resolve"] = stacks + 1
		b.float_text(b.popup_pos(u), "Ý Chí Sôi Sục x%d" % (stacks + 1), Color(1.0, 0.62, 0.3), 18)
		b.refresh_unit(u)
	u["oden_resolve_action_id"] = -1


func apply_scar(b: Node, source: Dictionary, target: Dictionary) -> void:
	if not target["alive"] or not b.status_chance_succeeds(source, target, 1.0):
		return
	b.add_fx(target, {"t": "oden_scar", "turns": 3, "source_uid": int(source["uid"]), "label": "Oden's Scar · DEF-20% · Hồi phục-25%"})
	b.float_text(b.popup_pos(target), "Oden's Scar", Color(1.0, 0.35, 0.28), 18)

