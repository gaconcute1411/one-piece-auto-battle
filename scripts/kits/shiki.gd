extends CharacterKit
## Shiki — Pháp sư / Đánh cột (UR Tier 2, MAG).
## Nội tại Fuwa Fuwa no Mi: đầu hành động tấn công trực tiếp, chốt các cột có đủ địch sống ở cả hàng trước và hàng sau.
## Tăng 20% sát thương trực tiếp (ngoài trần hệ số kỹ năng) lên mục tiêu thực tế thuộc những cột này trong suốt hành động.
## Đánh thường: 90% MAG lên 1 địch hợp lệ.
## S1: 110% MAG lên cột có nhiều địch sống nhất (bằng nhau -> tổng HP% thấp hơn -> chỉ số cột nhỏ hơn).
## S2: 105% MAG lên hàng đông địch nhất (tổng HP% thấp hơn -> hàng trước), 85% giảm 12 điểm % Chính xác (1 lượt).
## Tuyệt kỹ: 210% MAG toàn địch, hưởng Fuwa Fuwa no Mi đã chốt đầu hành động.

const PASSIVE_DEALT := 0.20
const S2_CHANCE := 0.85
const S2_ACC_DOWN := -0.12


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["shiki_action_id"] = -1
	u["shiki_full_cols"] = []


func on_action_start(b: Node, u: Dictionary, _key: String) -> void:
	u["shiki_action_id"] = int(b.action_id)
	var full_cols: Array = []
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	for col in range(3):
		var has_front := false
		var has_back := false
		for e in enemies:
			var s: int = int(e.get("slot", 0))
			if s % 3 == col:
				if b.is_front_slot(s):
					has_front = true
				else:
					has_back = true
		if has_front and has_back:
			full_cols.append(col)
	u["shiki_full_cols"] = full_cols


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		var best_col := -1
		var best_count := -1
		var best_hp_sum := INF
		for col in range(3):
			var col_u: Array = []
			var hp_sum := 0.0
			for e in enemies:
				if int(e.get("slot", 0)) % 3 == col:
					col_u.append(e)
					hp_sum += b.hp_frac(e)
			if col_u.is_empty():
				continue
			if col_u.size() > best_count or (col_u.size() == best_count and hp_sum < best_hp_sum - 1e-6):
				best_col = col
				best_count = col_u.size()
				best_hp_sum = hp_sum
		var out: Array = []
		for e in enemies:
			if int(e.get("slot", 0)) % 3 == best_col:
				out.append(e)
		return out
	if key == "s2":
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
		if front.size() != back.size():
			return front if front.size() > back.size() else back
		var fhp := 0.0
		for e in front:
			fhp += b.hp_frac(e)
		var bhp := 0.0
		for e in back:
			bhp += b.hp_frac(e)
		if not is_equal_approx(fhp, bhp):
			return front if fhp < bhp else back
		return front
	return []


func modify_outgoing(b: Node, a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if int(a.get("shiki_action_id", -1)) != int(b.action_id):
		on_action_start(b, a, String(opts.get("skill_key", "")))
	var actual: Dictionary = t
	if not bool(opts.get("redirected", false)):
		var blk: Dictionary = b.find_block_interceptor(t, opts)
		if blk.has("protector"):
			actual = blk["protector"]
	var col: int = int(actual.get("slot", 0)) % 3
	if Array(a.get("shiki_full_cols", [])).has(col):
		return {"dealt": PASSIVE_DEALT}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if String(opts.get("skill_key", "")) != "s2" or bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	if b.status_chance_succeeds(a, t, S2_CHANCE):
		b.add_fx(t, {"t": "mod", "stat": "accuracy", "pct": S2_ACC_DOWN, "turns": 1, "label": "Chính xác-12%"})
