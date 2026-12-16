extends CharacterKit
## Douglas Bullet — Tiên phong / Kháng diện rộng (UR Tier 1, ATK).
## Nội tại Fortress Formation: khi Bullet còn sống ở hàng trước, đồng minh hàng trước (kể cả Bullet)
## nhận giảm 15% sát thương trực tiếp từ hành động phân loại nhiều mục tiêu (hàng, cột, toàn địch, đòn lan).
## Không áp cho đòn đơn nhiều hit, DoT, phản đòn, phần nhận thay; xét trước từng hit (sau Hộ vệ).
## Đánh thường: 90% ATK lên 1 địch hợp lệ.
## S1: 82.5% ATK lên hàng trước địch (trống thì hàng sau) + Lá Chắn 8% HP tối đa bản thân (2 lượt).
## S2: Lá Chắn 15% HP tối đa bản thân (2 lượt) + bỏ qua che chắn, 85% Khiêu khích địch Công chính cao nhất (1 lượt, độc lập Lá Chắn).
## Tuyệt kỹ: 157.5% ATK toàn địch + tăng 15% DEF cho đồng minh hàng trước (2 lượt).

const AURA_REDUCE := 0.15
const S1_SHIELD := 0.08
const S2_SHIELD := 0.15
const S2_TAUNT_CHANCE := 0.85
const ULT_DEF := 0.15


func modify_ally_post_redirect(b: Node, owner: Dictionary, _a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> int:
	if dmg <= 0 or bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return dmg
	if not bool(opts.get("is_multi_target_skill", false)):
		return dmg
	if not owner["alive"] or not b.is_front_slot(int(owner.get("slot", 0))):
		return dmg
	if not b.is_front_slot(int(t.get("slot", 0))):
		return dmg
	return maxi(1, int(round(float(dmg) * (1.0 - AURA_REDUCE))))


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	if key == "s1":
		var enemies: Array = b.alive_units(1 - int(u["team"]))
		return b.frontline(enemies)
	return []


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	if key == "s1":
		b.add_shield_layer(u, "bullet_catapult", int(round(float(u["max_hp"]) * S1_SHIELD)), 2)
	elif key == "s2":
		b.add_shield_layer(u, "bullet_medium", int(round(float(u["max_hp"]) * S2_SHIELD)), 2)
		var enemies: Array = b.alive_units(1 - int(u["team"]))
		if not enemies.is_empty():
			enemies.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				var px: float = b.get_stat(x, String(x["main"]))
				var py: float = b.get_stat(y, String(y["main"]))
				if not is_equal_approx(px, py):
					return px > py
				var rx: float = b.hp_frac(x)
				var ry: float = b.hp_frac(y)
				if not is_equal_approx(rx, ry):
					return rx < ry
				return int(x.get("slot", 0)) < int(y.get("slot", 0))
			)
			if b.status_chance_succeeds(u, enemies[0], S2_TAUNT_CHANCE):
				b.add_fx(enemies[0], {"t": "taunt", "turns": 1, "source_uid": int(u["uid"]), "label": "Khiêu khích"})
	elif key == "ult":
		for ally in b.alive_units(int(u["team"])):
			if b.is_front_slot(int(ally.get("slot", 0))):
				b.add_fx(ally, {"t": "mod", "stat": "def", "pct": ULT_DEF, "turns": 2, "label": "DEF+15%"})
