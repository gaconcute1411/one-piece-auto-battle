extends CharacterKit
## Shanks (bản nháp) — Sát thủ / Haki Bá Vương (UR).
## Đầu trận: 90% đặt Uy Áp (giảm 8% ATK & MAG, 2 lượt) lên mỗi địch. Gây thêm 10% ST lên kẻ chịu Uy Áp.
## Đánh thường: địch HP hiện tại thấp nhất trong tầm (không xuyên hàng).
## S1: địch Công cao nhất (xuyên hàng), 85% Uy Áp 2 lượt.
## S2: cột có nhiều kẻ chịu Uy Áp nhất (bằng nhau -> cột đông hơn -> cột chỉ số nhỏ hơn).
## Tuyệt kỹ: địch HP hiện tại thấp nhất (xuyên hàng); hạ gục -> sóng 100% ATK không xuyên hàng.

const UY_AP_LABEL := "Uy Áp"
const UY_AP_BONUS := 0.10


func _has_uy_ap(u: Dictionary) -> bool:
	for f in u["fx"]:
		if String(f.get("label", "")) == UY_AP_LABEL:
			return true
	return false


func _pick_highest_power(b: Node, candidates: Array) -> Dictionary:
	var best: Dictionary = candidates[0]
	for e in candidates:
		var p: float = b.get_stat(e, String(e["main"]))
		var bp: float = b.get_stat(best, String(best["main"]))
		if p > bp or (is_equal_approx(p, bp) and (b.hp_frac(e) < b.hp_frac(best) or (is_equal_approx(b.hp_frac(e), b.hp_frac(best)) and int(e.get("slot", 0)) < int(best.get("slot", 0))))):
			best = e
	return best


func on_battle_start(b: Node, u: Dictionary) -> void:
	for e in b.alive_units(1 - int(u["team"])):
		b.apply_status(u, e, {
			"t": "mod",
			"stat": "atk_mag",
			"pct": -0.08,
			"turns": 2,
			"chance": 0.85,
			"label": UY_AP_LABEL,
		})


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "basic":
		return [pick_lowest_hp(b, b.frontline(enemies))]
	if key == "s1":
		return [_pick_highest_power(b, enemies)]
	if key == "s2":
		var best_col := -1
		var best_pressure := -1
		var best_count := -1
		for col in range(3):
			var col_units: Array = []
			var pressure_count := 0
			for e in enemies:
				if int(e.get("slot", 0)) % 3 == col:
					col_units.append(e)
					if _has_uy_ap(e):
						pressure_count += 1
			if col_units.is_empty():
				continue
			if pressure_count > best_pressure or (pressure_count == best_pressure and col_units.size() > best_count):
				best_col = col
				best_pressure = pressure_count
				best_count = col_units.size()
		if best_col < 0:
			return []
		var out: Array = []
		for e in enemies:
			if int(e.get("slot", 0)) % 3 == best_col:
				out.append(e)
		return out
	if key == "ult":
		return [pick_lowest_hp(b, enemies)]
	return []


func modify_outgoing(_b: Node, _a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if _has_uy_ap(t):
		return {"dealt": UY_AP_BONUS}
	return {}
