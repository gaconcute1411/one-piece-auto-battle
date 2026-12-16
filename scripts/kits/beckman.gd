extends CharacterKit
## Ben Beckman — Hỗ trợ / Hút & chuyển nộ (SP, ATK).
## Đánh thường: 67.5% ATK lên 1 địch hợp lệ.
## Nội tại Tactical Supremacy: sau toàn bộ hành động mà Beckman thực sự làm giảm nộ địch -> truyền lượng nộ tương ứng
## (tối đa 20) cho 1 đồng đội khác có Công chính cao nhất nhưng chưa đầy nộ (1 lần/hiệp, không truyền cho bản thân, không lưu dư).
## S1: Xuyên hàng, 90% ATK lên địch có nộ cao nhất (phá hòa: Công chính -> HP% thấp -> ô nhỏ),
## 85% giảm 10 nộ sau khi xử lý nộ mục tiêu nhận từ đòn đánh (tính trên mục tiêu thực tế kể cả khi bị Khiêu khích / Chặn đòn).
## S2: Xuyên hàng, 127.5% ATK lên địch có nộ cao nhất (cùng quy tắc), 85% giảm 15% Công chính (2 lượt).
## Tuyệt kỹ: bỏ qua che chắn, không sát thương; chọn tối đa 2 địch nộ cao nhất, kiểm tra riêng 85% giảm 35 nộ và 85% giảm 8% SPD (2 lượt).
## Nếu mọi địch hết nộ và đã mang debuff giảm SPD >= 8% hoặc miễn nhiễm giảm SPD -> AI bỏ qua.

const PASSIVE_TRANSFER_CAP := 20
const S1_CHANCE := 0.85
const S1_DRAIN := 10
const S2_CHANCE := 0.85
const S2_DOWN_PCT := -0.15
const ULT_CHANCE := 0.85
const ULT_DRAIN := 35
const ULT_SPD_DOWN := -0.08


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["beckman_transfer_round"] = -1
	u["beckman_s1_actual_uid"] = -1
	u["beckman_s1_action_id"] = -1


func _rank_enemies_by_energy(b: Node, enemies: Array) -> Array:
	var out: Array = enemies.duplicate()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var ex: int = int(x["energy"])
		var ey: int = int(y["energy"])
		if ex != ey:
			return ex > ey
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
	return out


func _enemy_has_spd_down_or_immune(b: Node, e: Dictionary) -> bool:
	if b.legacy(e, "dragon") or b.kit(e).is_immune_to(b, e, "spd_down"):
		return true
	for f in e["fx"]:
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == "spd" and float(f.get("pct", 0.0)) <= ULT_SPD_DOWN + 1e-6:
			return true
	return false


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key != "ult":
		return true
	for e in b.alive_units(1 - int(u["team"])):
		if int(e["energy"]) > 0 or not _enemy_has_spd_down_or_immune(b, e):
			return true
	return false


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	if key != "s1" and key != "s2":
		return []
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	return [_rank_enemies_by_energy(b, enemies)[0]]


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "s1":
		a["beckman_s1_actual_uid"] = int(t["uid"])
		a["beckman_s1_action_id"] = int(b.action_id)
	elif key == "s2":
		if b.status_chance_succeeds(a, t, S2_CHANCE):
			var main_stat: String = String(t["main"])
			b.add_fx(t, {"t": "mod", "stat": main_stat, "pct": S2_DOWN_PCT, "turns": 2, "label": "Giảm Công-15%"})


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	if key == "s1":
		# Xử lý giảm nộ SAU KHI mục tiêu thực tế đã nhận nộ từ đòn đánh trong deal_damage.
		if int(u.get("beckman_s1_action_id", -1)) == int(b.action_id):
			var actual: Dictionary = b.find_unit(int(u.get("beckman_s1_actual_uid", -1)))
			if not actual.is_empty() and actual["alive"] and b.status_chance_succeeds(u, actual, S1_CHANCE):
				b.drain_energy(u, actual, S1_DRAIN)
	elif key == "ult":
		var enemies: Array = _rank_enemies_by_energy(b, b.alive_units(1 - int(u["team"])))
		for i in range(mini(2, enemies.size())):
			var e: Dictionary = enemies[i]
			if not e["alive"]:
				continue
			if b.status_chance_succeeds(u, e, ULT_CHANCE):
				b.drain_energy(u, e, ULT_DRAIN)
			if b.status_chance_succeeds(u, e, ULT_CHANCE):
				b.apply_status(u, e, {"t": "mod", "stat": "spd", "pct": ULT_SPD_DOWN, "turns": 2, "guaranteed": true, "label": "SPD-8%"})


func on_action_resolved(b: Node, u: Dictionary, actor: Dictionary, summary: Dictionary) -> void:
	if not u["alive"] or int(actor["uid"]) != int(u["uid"]):
		return
	if int(u.get("beckman_transfer_round", -1)) == int(b.current_round):
		return
	var drained: int = int(summary.get("energy_drained_total", 0))
	if drained <= 0:
		return
	var candidates: Array = []
	for ally in b.alive_units(int(u["team"])):
		if int(ally["uid"]) != int(u["uid"]) and int(ally["energy"]) < 100:
			candidates.append(ally)
	if candidates.is_empty():
		return
	candidates.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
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
	u["beckman_transfer_round"] = int(b.current_round)
	b.grant_external_energy(u, candidates[0], mini(PASSIVE_TRANSFER_CAP, drained))
