extends CharacterKit
## Yamato — Khống chế (UR, ATK). Kit dưới đây là kit Tiên phong cũ, chờ thiết kế lại.
## Nội tại Guardian Deity of Wano: khi Yamato còn sống ở hàng trước, mọi đòn trực tiếp nhắm vào đồng minh hàng trước
## (kể cả Yamato) bị giảm 12 điểm % Crit Rate (sàn 0%) và giảm 20 điểm % Crit Damage (sàn 100%).
## Không vô hiệu hóa đòn chắc chắn Crit; mất ngay khi gục hoặc rời hàng trước.
## Đánh thường: 67.5% ATK lên 1 địch hợp lệ.
## S1: Lá Chắn 12% HP tối đa Yamato + tăng 8% DEF bản thân (2 lượt).
## S2: 127.5% ATK lên địch hợp lệ có Crit Rate hiện tại cao nhất, 85% giảm 12 điểm % Crit Rate (2 lượt).
## Tuyệt kỹ: 180% ATK lên hàng trước địch (trống thì hàng sau) + Lá Chắn 12% HP tối đa Yamato cho đồng minh hàng trước (2 lượt).

const AURA_CRIT_DOWN := -0.12
const AURA_CDMG_DOWN := -0.20
const S1_SHIELD := 0.12
const S1_DEF := 0.08
const S2_CHANCE := 0.85
const S2_CRIT_DOWN := -0.12
const ULT_SHIELD := 0.12


func modify_ally_incoming_crit(b: Node, owner: Dictionary, _a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if not owner["alive"] or not b.is_front_slot(int(owner.get("slot", 0))):
		return {}
	if not b.is_front_slot(int(t.get("slot", 0))):
		return {}
	return {"crit": AURA_CRIT_DOWN, "crit_dmg": AURA_CDMG_DOWN}


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var pool: Array = b.frontline(enemies)
	if key == "s2":
		pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var cx: float = b.get_stat(x, "crit")
			var cy: float = b.get_stat(y, "crit")
			if not is_equal_approx(cx, cy):
				return cx > cy
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return [pool[0]]
	if key == "ult":
		return pool
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if String(opts.get("skill_key", "")) != "s2" or bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	if b.status_chance_succeeds(a, t, S2_CHANCE):
		b.add_fx(t, {"t": "mod", "stat": "crit", "pct": S2_CRIT_DOWN, "turns": 2, "label": "Chí mạng-12%"})


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	if key == "s1":
		b.add_shield_layer(u, "yamato_kagamiyama", int(round(float(u["max_hp"]) * S1_SHIELD)), 2)
		b.add_fx(u, {"t": "mod", "stat": "def", "pct": S1_DEF, "turns": 2, "label": "DEF+8%"})
	elif key == "ult":
		var sh: int = int(round(float(u["max_hp"]) * ULT_SHIELD))
		for ally in b.alive_units(int(u["team"])):
			if b.is_front_slot(int(ally.get("slot", 0))):
				b.add_shield_layer(ally, "yamato_glacier", sh, 2)
