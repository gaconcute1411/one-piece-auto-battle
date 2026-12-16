extends CharacterKit
## Law (bản nháp) — Hỗ trợ / Thanh tẩy, chuyển debuff & Lá Chắn (SP, MAG).
## Đánh thường: 67.5% MAG + hồi 50% MAG cho đồng đội yếu nhất.
## Nội tại ROOM: Spatial Sovereignty: khi Law thực sự thanh tẩy debuff cho đồng đội -> tạo Lá Chắn 60% MAG (2 lượt)
## cho người đó (nhiều người chọn HP% thấp nhất; 1 lần/hiệp, không kích từ thanh tẩy của người khác).
## S1 (Shambles): xóa 1 debuff (ưu tiên khống chế cứng) trên tối đa 2 đồng đội; chuyển 1 debuff giảm chỉ số vừa xóa
## (ưu tiên của người HP% thấp nhất), bỏ qua che chắn, sang địch Công chính cao nhất với tỷ lệ 60% (giữ mức và thời hạn còn lại).
## Không có đồng đội mang debuff có thể thanh tẩy -> AI bỏ qua S1.
## S2: 127.5% MAG lên địch hợp lệ HP% thấp nhất, 85% giảm 30% hồi phục nhận vào (2 lượt).
## Tuyệt kỹ: Xuyên hàng, 255% MAG lên địch HP% thấp nhất + Lá Chắn 100% MAG (2 lượt) cho 2 đồng đội yếu nhất.

const BASIC_HEAL := 0.50
const ROOM_SHIELD := 0.60
const S1_TRANSFER_CHANCE := 0.60
const S2_HEAL_DOWN_CHANCE := 0.85
const S2_HEAL_DOWN_PCT := -0.30
const ULT_SHIELD := 1.00


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["law_room_round"] = -1


func _sorted_weakest(b: Node, list: Array) -> Array:
	var out: Array = list.duplicate()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: float = b.hp_frac(x)
		var ry: float = b.hp_frac(y)
		if not is_equal_approx(rx, ry):
			return rx < ry
		return int(x.get("slot", 0)) < int(y.get("slot", 0))
	)
	return out


func _has_cleansable_debuff(b: Node, unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if b.is_cleansable_debuff(f):
			return true
	return false


func _has_hard_cc(b: Node, unit: Dictionary) -> bool:
	for f in unit["fx"]:
		if b.is_hard_cc_effect(f):
			return true
	return false


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "s1":
		for ally in b.alive_units(int(u["team"])):
			if _has_cleansable_debuff(b, ally):
				return true
		return false
	return true


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s2":
		var pool: Array = b.frontline(enemies)
		return [_sorted_weakest(b, pool)[0]]
	if key == "ult":
		return [_sorted_weakest(b, enemies)[0]]
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if String(opts.get("skill_key", "")) != "s2" or bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	if b.status_chance_succeeds(a, t, S2_HEAL_DOWN_CHANCE):
		b.add_fx(t, {"t": "mod", "stat": "heal_in", "pct": S2_HEAL_DOWN_PCT, "turns": 2, "label": "Giảm hồi máu 30%"})


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"]:
		return
	var allies: Array = b.alive_units(int(u["team"]))
	if key == "basic":
		if not allies.is_empty():
			var weakest: Dictionary = _sorted_weakest(b, allies)[0]
			b.heal_unit(u, weakest, b.attack_power(u, "mag") * BASIC_HEAL)
	elif key == "s1":
		var candidates: Array = []
		for a in allies:
			if _has_cleansable_debuff(b, a):
				candidates.append(a)
		if candidates.is_empty():
			return
		candidates.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var hx: bool = _has_hard_cc(b, x)
			var hy: bool = _has_hard_cc(b, y)
			if hx != hy:
				return hx
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		var cleansed_allies: Array = []
		var stat_transfers: Array = [] # [{owner: Dictionary, fx: Dictionary}]
		for i in range(mini(2, candidates.size())):
			var ally: Dictionary = candidates[i]
			var removed: Array = b.cleanse_ordered_list(ally, 1)
			if not removed.is_empty():
				cleansed_allies.append(ally)
				for fx in removed:
					if b.is_stat_debuff_effect(fx):
						stat_transfers.append({"owner": ally, "fx": fx})
		# Nội tại ROOM: tạo Lá Chắn 60% MAG cho đồng đội được thanh tẩy (HP% thấp nhất, 1 lần/hiệp).
		if not cleansed_allies.is_empty() and int(u.get("law_room_round", -1)) != int(b.current_round):
			u["law_room_round"] = int(b.current_round)
			var shield_target: Dictionary = _sorted_weakest(b, cleansed_allies)[0]
			b.add_shield_layer(shield_target, "law_room_shield", int(round(b.attack_power(u, "mag") * ROOM_SHIELD)), 2)
		# Chuyển 1 debuff giảm chỉ số vừa xóa (lấy của người HP% thấp nhất) sang địch Công chính cao nhất (tỷ lệ 60%).
		if not stat_transfers.is_empty():
			stat_transfers.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				var rx: float = b.hp_frac(x["owner"])
				var ry: float = b.hp_frac(y["owner"])
				if not is_equal_approx(rx, ry):
					return rx < ry
				return int(x["owner"].get("slot", 0)) < int(y["owner"].get("slot", 0))
			)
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
				var dst: Dictionary = enemies[0]
				var fx_copy: Dictionary = stat_transfers[0]["fx"].duplicate()
				fx_copy["guaranteed"] = true
				# Không vượt qua miễn nhiễm của địch (apply_status kiểm tra miễn nhiễm sẵn).
				if b.status_chance_succeeds(u, dst, S1_TRANSFER_CHANCE):
					var st_name: String = String(fx_copy.get("stat", ""))
					if not (st_name == "spd" and float(fx_copy.get("pct", 0.0)) < 0.0 and b.kit(dst).is_immune_to(b, dst, "spd_down")):
						b.apply_status(u, dst, fx_copy)
	elif key == "ult":
		if not allies.is_empty():
			var ranked := _sorted_weakest(b, allies)
			var sh: int = int(round(b.attack_power(u, "mag") * ULT_SHIELD))
			for i in range(mini(2, ranked.size())):
				b.add_shield_layer(ranked[i], "law_curtain", sh, 2)
