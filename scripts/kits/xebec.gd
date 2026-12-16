extends CharacterKit
## Rocks D. Xebec — Đấu sĩ / Áp chế quân số (UR Tier 1, ATK).
## Nội tại Ambition of the Conqueror: chốt quân số hai đội đầu hành động tấn công (tính cả bản thân):
## - bằng quân số -> +10% sát thương trực tiếp (ngoài trần hệ số kỹ năng);
## - thua quân số -> +30% sát thương trực tiếp;
## - hơn quân số -> +0% (không cộng theo độ chênh, không đổi giữa các hit).
## Đánh thường: 90% ATK lên địch hợp lệ có HP hiện tại cao nhất (không Xuyên hàng).
## S1: 110% ATK lên hàng trước địch (trống thì hàng sau).
## S2: 170% ATK lên địch hợp lệ có HP tối đa cao nhất (không Xuyên hàng), 85% giảm 30% hồi phục nhận vào (2 lượt).
## Tuyệt kỹ: 210% ATK toàn địch, bỏ qua 15% DEF, hưởng Ambition of the Conqueror đã chốt đầu hành động.

const EQUAL_BONUS := 0.10
const OUTNUMBERED_BONUS := 0.30
const S2_CHANCE := 0.85
const S2_HEAL_DOWN := -0.30


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["xebec_action_id"] = -1
	u["xebec_bonus"] = 0.0


func on_action_start(b: Node, u: Dictionary, _key: String) -> void:
	u["xebec_action_id"] = int(b.action_id)
	var allies_n: int = int(b.action_summary.get("ally_count_at_start", b.alive_units(int(u["team"])).size()))
	var enemies_n: int = int(b.action_summary.get("enemy_count_at_start", b.alive_units(1 - int(u["team"])).size()))
	if allies_n < enemies_n:
		u["xebec_bonus"] = OUTNUMBERED_BONUS
	elif allies_n == enemies_n:
		u["xebec_bonus"] = EQUAL_BONUS
	else:
		u["xebec_bonus"] = 0.0


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	var pool: Array = b.frontline(enemies)
	if key == "basic":
		pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			if int(x["hp"]) != int(y["hp"]):
				return int(x["hp"]) > int(y["hp"])
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return [pool[0]]
	if key == "s1":
		return pool
	if key == "s2":
		pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			if int(x["max_hp"]) != int(y["max_hp"]):
				return int(x["max_hp"]) > int(y["max_hp"])
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return [pool[0]]
	return []


func modify_outgoing(b: Node, a: Dictionary, _t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if int(a.get("xebec_action_id", -1)) != int(b.action_id):
		on_action_start(b, a, String(opts.get("skill_key", "")))
	var bonus: float = float(a.get("xebec_bonus", 0.0))
	if bonus > 0.0:
		return {"dealt": bonus}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if String(opts.get("skill_key", "")) != "s2" or bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	if b.status_chance_succeeds(a, t, S2_CHANCE):
		b.add_fx(t, {"t": "mod", "stat": "heal_in", "pct": S2_HEAL_DOWN, "turns": 2, "label": "Giảm hồi máu 30%"})
