extends CharacterKit
## Gol D. Roger — Đấu sĩ / Phủ đầu Haki (UR Tier 1, ATK).
## Nội tại King of the Pirates: +30% sát thương trực tiếp (ngoài trần hệ số kỹ năng) khi mục tiêu thực tế
## (sau Chặn đòn; với Hộ vệ xét trên mục tiêu chính) còn >= 70% HP ngay trước hit.
## Đánh thường: 90% ATK lên địch hợp lệ có tỷ lệ HP cao nhất (không Xuyên hàng).
## S1: 120% ATK lên địch hợp lệ có tỷ lệ HP cao nhất, bỏ qua 15% DEF (không Xuyên hàng).
## S2: 140% ATK lên hàng địch có tỷ lệ HP trung bình cao nhất (bằng nhau ưu tiên hàng trước),
## sau hành động tăng 12 điểm % Chí mạng bản thân trong 2 lượt.
## Tuyệt kỹ: 340% ATK lên địch hợp lệ có tỷ lệ HP cao nhất, bỏ qua 40% DEF (không Xuyên hàng, không sóng lan/truy kích).

const HP_THRESHOLD := 0.70
const PASSIVE_DEALT := 0.30
const S2_CRIT := 0.12


func _pick_highest_ratio(b: Node, pool: Array) -> Dictionary:
	var out: Array = pool.duplicate()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: float = b.hp_frac(x)
		var ry: float = b.hp_frac(y)
		if not is_equal_approx(rx, ry):
			return rx > ry
		return int(x.get("slot", 0)) < int(y.get("slot", 0))
	)
	return out[0]


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key in ["basic", "s1", "ult"]:
		return [_pick_highest_ratio(b, b.frontline(enemies))]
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
		var favg := 0.0
		for e in front:
			favg += b.hp_frac(e)
		favg /= float(front.size())
		var bavg := 0.0
		for e in back:
			bavg += b.hp_frac(e)
		bavg /= float(back.size())
		if not is_equal_approx(favg, bavg):
			return front if favg > bavg else back
		return front
	return []


func modify_outgoing(b: Node, _a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	# Xét trên người thực tế nhận đòn sau Chặn đòn (với Hộ vệ vẫn xét trên mục tiêu chính t).
	var actual: Dictionary = t
	if not bool(opts.get("redirected", false)):
		var blk: Dictionary = b.find_block_interceptor(t, opts)
		if blk.has("protector"):
			actual = blk["protector"]
	if b.hp_frac(actual) + 1e-6 >= HP_THRESHOLD:
		return {"dealt": PASSIVE_DEALT}
	return {}


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key == "s2" and u["alive"]:
		b.add_fx(u, {"t": "mod", "stat": "crit", "pct": S2_CRIT, "turns": 2, "label": "Chí mạng+12%"})
