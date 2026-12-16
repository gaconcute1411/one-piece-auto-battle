extends CharacterKit
## Kizaru (bản nháp) — Sát thủ / Săn hàng sau / Chênh lệch SPD (SP).
## +12% SPD. Mỗi 10 SPD cao hơn mục tiêu: +4 điểm % Crit, +8 điểm % Crit DMG (tối đa +20 / +40).
## Đầu mỗi hiệp chọn địch hàng sau HP hiện tại thấp nhất làm mục tiêu săn đuổi (hết hàng sau -> hàng trước).
## Con mồi chết thì chọn lại trước hành động kế tiếp. Tự tay hạ địch -> +15 nộ (1 lần/hiệp).
## S2 hit 2: +35 điểm % Tỉ lệ chí mạng nếu mục tiêu dưới 50% HP.

const SPD_BONUS := 0.15
const KILL_ENERGY := 20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["kizaru_prey_uid"] = -1
	u["kizaru_kill_energy_round"] = -1


func _select_prey(b: Node, u: Dictionary) -> Dictionary:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		u["kizaru_prey_uid"] = -1
		return {}
	var back: Array = enemies.filter(func(e: Dictionary) -> bool:
		return not b.is_front_slot(int(e.get("slot", 0)))
	)
	var pool: Array = back if not back.is_empty() else enemies
	var prey: Dictionary = pick_lowest_hp(b, pool)
	u["kizaru_prey_uid"] = int(prey["uid"])
	return prey


func stat_bonus(_b: Node, _u: Dictionary, stat: String) -> float:
	if stat == "spd":
		return SPD_BONUS
	return 0.0


func on_battle_start(b: Node, u: Dictionary) -> void:
	_select_prey(b, u)


func on_round_start(b: Node, u: Dictionary, _round_num: int) -> void:
	if not u["alive"]:
		return
	_select_prey(b, u)


func pick_targets(b: Node, u: Dictionary, _key: String, _sk: Dictionary) -> Array:
	var pid: int = int(u.get("kizaru_prey_uid", -1))
	var prey: Dictionary = b.find_unit(pid) if pid >= 0 else {}
	if prey.is_empty() or not prey["alive"]:
		prey = _select_prey(b, u)
	if prey.is_empty():
		return []
	return [prey]


func modify_outgoing(b: Node, a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	var diff: float = b.get_stat(a, "spd") - b.get_stat(t, "spd")
	var edges: int = clampi(floori(diff / 10.0), 0, 5)
	var crit_add: float = 0.04 * float(edges)
	var cdmg_add: float = 0.08 * float(edges)
	if String(opts.get("skill_key", "")) == "s2" and int(opts.get("hit_index", 0)) == 1 and b.hp_frac(t) < 0.50:
		crit_add += 0.35
	if crit_add > 0.0 or cdmg_add > 0.0:
		return {"crit": crit_add, "crit_dmg": cdmg_add}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return
	if not t["alive"] and int(a.get("kizaru_kill_energy_round", -1)) != int(b.current_round):
		a["kizaru_kill_energy_round"] = int(b.current_round)
		a["energy"] = mini(100, int(a["energy"]) + KILL_ENERGY)
		b.refresh_unit(a)
