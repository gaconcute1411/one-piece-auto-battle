extends CharacterKit
## Doflamingo (bản nháp) — Khống chế / Chảy máu / Hỗn loạn (SSR, MAG).
## Nội tại String Puppeteer: bắt đầu với 1 Awakening Thread (tối đa 2). Khi địch chịu tick Bleed, Poison hoặc thực sự mất lượt
## vì khống chế cứng -> nhận +1 tầng (tối đa 1 tầng/hiệp).
## Đánh thường: 67.5% MAG, 30% Bleed 2 lượt (30% MAG/lượt).
## S1: Xuyên hàng, chọn địch Công chính cao nhất, 90% MAG, 40% Hỗn Loạn 1 lượt (tiêu hao 1 Awakening Thread nếu có để nâng lên 65%,
## vẫn tiêu hao nếu bị Kháng). Hỗn Loạn buộc địch đánh thường vào đồng đội.
## S2: 105% MAG lên hàng đông địch nhất, 85% Bleed 2 lượt.
## Tuyệt kỹ: bỏ qua che chắn, không sát thương; chọn tối đa 2 địch nộ cao nhất (bằng nộ: Công chính -> HP% thấp -> ô nhỏ),
## kiểm tra riêng 85% Câm lặng 1 lượt và 60% Bleed 2 lượt.

const THREAD_MAX := 2
const BASIC_BLEED_CHANCE := 0.30
const S1_CONFUSE_BASE := 0.40
const S1_CONFUSE_BOOST := 0.65
const S2_BLEED_CHANCE := 0.85
const ULT_SILENCE_CHANCE := 0.85
const ULT_BLEED_CHANCE := 0.60


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["stacks"]["awakening_thread"] = 1
	u["doffy_thread_round"] = -1


func _gain_thread(b: Node, u: Dictionary) -> void:
	if not u["alive"] or int(u.get("doffy_thread_round", -1)) == int(b.current_round):
		return
	u["doffy_thread_round"] = int(b.current_round)
	u["stacks"]["awakening_thread"] = mini(THREAD_MAX, int(u["stacks"].get("awakening_thread", 0)) + 1)


func on_unit_dot_tick(b: Node, u: Dictionary, victim: Dictionary, kind: String, dmg: int) -> void:
	if dmg <= 0 or int(victim["team"]) == int(u["team"]):
		return
	if kind in ["bleed", "poison"]:
		_gain_thread(b, u)


func on_hard_cc_turn_lost(b: Node, u: Dictionary, victim: Dictionary) -> void:
	if int(victim["team"]) != int(u["team"]):
		_gain_thread(b, u)


func _apply_bleed(b: Node, a: Dictionary, t: Dictionary, chance: float) -> void:
	if not t["alive"]:
		return
	b.apply_status(a, t, {"t": "bleed", "scale": "mag", "source_pct": 0.30, "turns": 2, "chance": chance})


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s1":
		var ranked := enemies.duplicate()
		ranked.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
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
		return [ranked[0]]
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
		var bhp := 0.0
		for e in front:
			fhp += b.hp_frac(e)
		for e in back:
			bhp += b.hp_frac(e)
		if not is_equal_approx(fhp, bhp):
			return front if fhp < bhp else back
		return front
	return []


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or not t["alive"]:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var key: String = String(opts.get("skill_key", ""))
	if key == "basic":
		_apply_bleed(b, a, t, BASIC_BLEED_CHANCE)
	elif key == "s1":
		var chance: float = S1_CONFUSE_BASE
		if int(a["stacks"].get("awakening_thread", 0)) > 0:
			a["stacks"]["awakening_thread"] = int(a["stacks"]["awakening_thread"]) - 1
			chance = S1_CONFUSE_BOOST
		if b.status_chance_succeeds(a, t, chance, false):
			b.add_fx(t, {"t": "confusion", "turns": 1, "basic_only": true, "label": "Hỗn Loạn"})
			b.float_text(b.popup_pos(t), "HỖN LOẠN!", Color(0.9, 0.55, 1.0), 22)
	elif key == "s2":
		_apply_bleed(b, a, t, S2_BLEED_CHANCE)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key != "ult" or not u["alive"]:
		return
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	enemies.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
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
	for i in range(mini(2, enemies.size())):
		var e: Dictionary = enemies[i]
		if not e["alive"]:
			continue
		b.apply_status(u, e, {"t": "silence", "turns": 1, "chance": ULT_SILENCE_CHANCE})
		_apply_bleed(b, u, e, ULT_BLEED_CHANCE)
