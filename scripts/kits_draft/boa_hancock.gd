extends CharacterKit
## Boa Hancock (bản nháp) — Khống chế / Hóa đá (SP, MAG).
## Nội tại Love-Love Fruit: tích 1 Petrification Mastery (tối đa 2) khi hành động có >= 1 phép kiểm tra Hóa đá hợp lệ
## nhưng tất cả đều thất bại (đòn né hoặc mục tiêu miễn nhiễm không được tính). Đủ 2 tầng -> tiêu hao ở hành động Hóa đá
## hợp lệ tiếp theo để tăng 20 điểm % Chính xác riêng cho phép kiểm tra Hóa đá (tuân theo trần 95% của engine).
## Đánh thường: 67.5% MAG, 20% Hóa đá 1 lượt.
## S1: 82.5% MAG lên hàng có nhiều địch chưa hành động nhất trong hiệp, 25% Hóa đá 1 lượt.
## S2: Xuyên hàng, ưu tiên địch chưa hành động Công chính cao nhất (else Công chính cao nhất), 127.5% MAG, 65% Hóa đá 1 lượt.
## Tuyệt kỹ: Không gây sát thương trực tiếp, kiểm tra Hóa đá toàn địch 1 lượt với tỷ lệ 35%.

const BASIC_CHANCE := 0.20
const S1_CHANCE := 0.25
const S2_CHANCE := 0.65
const ULT_CHANCE := 0.35
const MASTERY_MAX := 2
const MASTERY_ACC_BONUS := 0.20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["petrification_mastery"] = 0
	u["boa_action_id"] = -1
	u["boa_valid_checks"] = 0
	u["boa_succeeded"] = false
	u["boa_acc_bonus"] = 0.0


func _try_petrify(b: Node, a: Dictionary, t: Dictionary, base_chance: float) -> void:
	if not t["alive"]:
		return
	# Mục tiêu miễn nhiễm hoàn toàn không được tính là phép kiểm tra hợp lệ để tích tầng.
	if int(t.get("petrify_immune_turns", 0)) > 0 or int(t.get("cc_immunity_turns", 0)) > 0 or b.kit(t).is_immune_to(b, t, "petrify"):
		return
	if int(a.get("boa_action_id", -1)) != int(b.action_id):
		a["boa_action_id"] = int(b.action_id)
		a["boa_valid_checks"] = 0
		a["boa_succeeded"] = false
		if int(a["stacks"].get("petrification_mastery", 0)) >= MASTERY_MAX:
			a["stacks"]["petrification_mastery"] = 0
			a["boa_acc_bonus"] = MASTERY_ACC_BONUS
		else:
			a["boa_acc_bonus"] = 0.0
	a["boa_valid_checks"] = int(a.get("boa_valid_checks", 0)) + 1
	var bonus: float = float(a.get("boa_acc_bonus", 0.0))
	if b.status_chance_succeeds(a, t, base_chance, true, bonus):
		if b.apply_hard_cc(a, t, "Hóa đá", 1, false):
			a["boa_succeeded"] = true
			b.float_text(b.popup_pos(t), "HÓA ĐÁ!", Color(0.85, 0.7, 1.0), 22)


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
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
		var fu := 0
		var bu := 0
		var fhp := 0.0
		var bhp := 0.0
		for e in front:
			if not b.has_acted_this_round(e):
				fu += 1
			fhp += b.hp_frac(e)
		for e in back:
			if not b.has_acted_this_round(e):
				bu += 1
			bhp += b.hp_frac(e)
		if fu != bu:
			return front if fu > bu else back
		if front.size() != back.size():
			return front if front.size() > back.size() else back
		if not is_equal_approx(fhp, bhp):
			return front if fhp < bhp else back
		return front
	if key == "s2":
		var unacted: Array = []
		for e in enemies:
			if not b.has_acted_this_round(e):
				unacted.append(e)
		var pool: Array = unacted if not unacted.is_empty() else enemies.duplicate()
		pool.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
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
		return [pool[0]]
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "basic":
		_try_petrify(b, a, t, BASIC_CHANCE)
	elif key == "s1":
		_try_petrify(b, a, t, S1_CHANCE)
	elif key == "s2":
		_try_petrify(b, a, t, S2_CHANCE)


func can_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> bool:
	if key == "ult":
		for e in b.alive_units(1 - int(u["team"])):
			if int(e.get("petrify_immune_turns", 0)) <= 0 and int(e.get("cc_immunity_turns", 0)) <= 0 and not b.kit(e).is_immune_to(b, e, "petrify"):
				return true
		return false
	return true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "ult" or not u["alive"]:
		return
	for e in b.alive_units(1 - int(u["team"])):
		_try_petrify(b, u, e, ULT_CHANCE)


func on_action_end(_b: Node, u: Dictionary, finished_action_id: int) -> void:
	if int(u.get("boa_action_id", -1)) != finished_action_id:
		return
	if int(u.get("boa_valid_checks", 0)) > 0 and not bool(u.get("boa_succeeded", false)):
		u["stacks"]["petrification_mastery"] = mini(MASTERY_MAX, int(u["stacks"].get("petrification_mastery", 0)) + 1)
	u["boa_action_id"] = -1
	u["boa_valid_checks"] = 0
	u["boa_succeeded"] = false
	u["boa_acc_bonus"] = 0.0
