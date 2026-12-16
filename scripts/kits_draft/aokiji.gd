extends CharacterKit
## Aokiji (bản nháp) — Khống chế / Đóng băng (SP, MAG).
## Miễn nhiễm Đóng băng. Mỗi tầng Chill giảm 3% SPD (2 lượt, tối đa 3 tầng); đủ 3 tầng tiêu hao để Đóng băng 1 lượt
## không kiểm tra Kháng lần hai (giữ miễn nhiễm Chill tạm thời sau Đóng băng của engine).
## Đánh thường: 67.5% MAG, 85% áp 1 tầng Chill.
## S1: 82.5% MAG lên hàng tổng Chill cao nhất, 85% áp 1 tầng Chill (2 tầng nếu đã có Chill từ trước).
## S2: Xuyên hàng, chọn địch nhiều Chill nhất, 127.5% MAG, 85% áp 2 tầng Chill.
## Tuyệt kỹ: Không gây sát thương trực tiếp, kiểm tra từng địch (nhiều Chill nhất -> Công chính cao nhất) 85% áp 2 tầng Chill;
## tối đa 2 mục tiêu được Đóng băng/lần thi triển (còn lại tối đa 2 tầng Chill); không kéo dài Đóng băng đang có.

const CHILL_CHANCE := 0.85
const CHILL_SPD_PCT := -0.03
const CHILL_TURNS := 2


func is_immune_to(_b: Node, _u: Dictionary, kind: String) -> bool:
	return kind == "freeze"


func _is_frozen(t: Dictionary) -> bool:
	for f in t["fx"]:
		if String(f.get("t", "")) == "stun" and String(f.get("label", "")) == "Đóng Băng":
			return true
	return false


func _apply_chill_stacks(b: Node, a: Dictionary, t: Dictionary, add_stacks: int, allow_freeze: bool) -> bool:
	if not t["alive"] or int(t.get("chill_immune_turns", 0)) > 0 or _is_frozen(t):
		return false
	var cap: int = 3 if allow_freeze else 2
	var cur: int = int(t.get("chill_stacks", 0))
	var target_stacks: int = mini(cap, cur + add_stacks)
	var to_add: int = maxi(0, target_stacks - cur)
	if to_add <= 0 and cur < 3:
		# Làm mới thời hạn các tầng Chill hiện có nếu đang chạm trần 2 tầng (khi không được đóng băng).
		for f in t["fx"]:
			if f["t"] == "chill" or (f["t"] == "mod" and String(f.get("label", "")).begins_with("Nhiễm lạnh")):
				f["turns"] = maxi(int(f["turns"]), CHILL_TURNS)
		return false
	for _i in range(to_add):
		var chill_index: int = 1
		while t["fx"].any(func(f): return f["t"] == "chill" and String(f.get("label", "")) == "Nhiễm lạnh x%d" % chill_index):
			chill_index += 1
		b.add_fx(t, {"t": "chill", "turns": CHILL_TURNS, "label": "Nhiễm lạnh x%d" % chill_index})
		b.add_fx(t, {"t": "mod", "stat": "spd", "pct": CHILL_SPD_PCT, "turns": CHILL_TURNS, "label": "Nhiễm lạnh SPD x%d" % chill_index})
	t["chill_stacks"] = target_stacks
	if allow_freeze and target_stacks >= 3:
		t["chill_stacks"] = 0
		for effect in t["fx"].duplicate():
			if effect["t"] == "chill" or (effect["t"] == "mod" and String(effect.get("label", "")).begins_with("Nhiễm lạnh")):
				t["fx"].erase(effect)
		if b.apply_hard_cc(a, t, "Đóng Băng", 1, true):
			b.float_text(b.popup_pos(t), "ĐÓNG BĂNG!", Color(0.5, 0.9, 1.0), 24)
			return true
	return false


func _pick_best_row_by_chill(b: Node, enemies: Array) -> Array:
	var front: Array = []
	var back: Array = []
	for e in enemies:
		if b.is_front_slot(int(e.get("slot", 0))):
			front.append(e)
		else:
			back.append(e)
	if front.is_empty():
		return back
	if back.is_empty():
		return front
	var fc := 0
	var bc := 0
	var fhp := 0.0
	var bhp := 0.0
	for e in front:
		fc += int(e.get("chill_stacks", 0))
		fhp += b.hp_frac(e)
	for e in back:
		bc += int(e.get("chill_stacks", 0))
		bhp += b.hp_frac(e)
	if fc != bc:
		return front if fc > bc else back
	if front.size() != back.size():
		return front if front.size() > back.size() else back
	if not is_equal_approx(fhp, bhp):
		return front if fhp < bhp else back
	return front


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		var row := _pick_best_row_by_chill(b, enemies)
		var had_chill := {}
		for e in row:
			had_chill[int(e["uid"])] = int(e.get("chill_stacks", 0)) > 0
		u["aokiji_s1_had_chill"] = had_chill
		return row
	if key == "s2":
		var ranked := enemies.duplicate()
		ranked.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var cx: int = int(x.get("chill_stacks", 0))
			var cy: int = int(y.get("chill_stacks", 0))
			if cx != cy:
				return cx > cy
			var rx: float = b.hp_frac(x)
			var ry: float = b.hp_frac(y)
			if not is_equal_approx(rx, ry):
				return rx < ry
			return int(x.get("slot", 0)) < int(y.get("slot", 0))
		)
		return [ranked[0]]
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "basic":
		if b.status_chance_succeeds(a, t, CHILL_CHANCE):
			_apply_chill_stacks(b, a, t, 1, true)
	elif key == "s1":
		var had_map: Dictionary = a.get("aokiji_s1_had_chill", {})
		var add_n: int = 2 if bool(had_map.get(int(t["uid"]), int(t.get("chill_stacks", 0)) > 0)) else 1
		if b.status_chance_succeeds(a, t, CHILL_CHANCE):
			_apply_chill_stacks(b, a, t, add_n, true)
	elif key == "s2":
		if b.status_chance_succeeds(a, t, CHILL_CHANCE):
			_apply_chill_stacks(b, a, t, 2, true)


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "ult":
		for e in b.alive_units(1 - int(u["team"])):
			if not _is_frozen(e) and int(e.get("chill_immune_turns", 0)) <= 0:
				return true
		return false
	return true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "ult" or not u["alive"]:
		return
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	enemies.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var cx: int = int(x.get("chill_stacks", 0))
		var cy: int = int(y.get("chill_stacks", 0))
		if cx != cy:
			return cx > cy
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
	var frozen_count := 0
	for e in enemies:
		if not e["alive"] or _is_frozen(e) or int(e.get("chill_immune_turns", 0)) > 0:
			continue
		if b.status_chance_succeeds(u, e, CHILL_CHANCE):
			if _apply_chill_stacks(b, u, e, 2, frozen_count < 2):
				frozen_count += 1
