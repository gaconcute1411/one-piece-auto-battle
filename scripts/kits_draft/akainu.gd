extends CharacterKit
## Akainu (bản nháp) — Sát thủ / Magma Scorch / Hành Quyết (UR).
## Phương án A: Magma Scorch giữ -15% DEF, bỏ miễn nhiễm Burn.
## Đánh thường: địch tỉ lệ HP thấp nhất (xuyên hàng), 60% Magma Scorch 2 lượt.
## S1: hàng trước (không xuyên hàng), 80% Magma Scorch 2 lượt.
## S2: địch đang chịu Magma Scorch hoặc Burn có tỉ lệ HP thấp nhất (không có thì tỉ lệ HP thấp nhất),
## xuyên hàng, bỏ qua 25% DEF nếu mục tiêu chịu Magma Scorch hoặc Burn.
## Nội tại: sau đòn đơn mục tiêu (basic / s2), nếu mục tiêu chịu Magma Scorch và còn <= 10% HP -> Hành Quyết
## (1 lần/hành động; bỏ qua Lá Chắn nhưng vẫn qua chống chí tử; không chạy nếu đòn chính vừa kích chống chí tử).

const EXECUTE_THRESHOLD := 0.10
const S2_IGNORE_DEF := 0.25


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["akainu_hit_uid"] = -1
	u["akainu_hit_action"] = -1
	u["akainu_exec_action"] = -1


func _pick_lowest_ratio(b: Node, candidates: Array) -> Dictionary:
	var best: Dictionary = candidates[0]
	for e in candidates:
		var r: float = b.hp_frac(e)
		var br: float = b.hp_frac(best)
		if r < br or (is_equal_approx(r, br) and int(e.get("slot", 0)) < int(best.get("slot", 0))):
			best = e
	return best


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "basic":
		return [_pick_lowest_ratio(b, enemies)]
	if key == "s2":
		var burning: Array = enemies.filter(func(e: Dictionary) -> bool:
			return b.has_fx(e, "magma_scorch") or b.has_fx(e, "burn")
		)
		var pool: Array = burning if not burning.is_empty() else enemies
		return [_pick_lowest_ratio(b, pool)]
	return []


func modify_outgoing(b: Node, _a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if String(opts.get("skill_key", "")) == "s2":
		if b.has_fx(t, "magma_scorch") or b.has_fx(t, "burn"):
			return {"ignore_def": S2_IGNORE_DEF}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return
	var key := String(opts.get("skill_key", ""))
	if key in ["basic", "s2"] and bool(opts.get("single_target_action", false)):
		a["akainu_hit_uid"] = int(t["uid"])
		a["akainu_hit_action"] = int(b.action_id)


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if not u["alive"] or not (key in ["basic", "s2"]):
		return
	if int(u.get("akainu_hit_action", -1)) != int(b.action_id):
		return
	if int(u.get("akainu_exec_action", -1)) == int(b.action_id):
		return
	var t: Dictionary = b.find_unit(int(u.get("akainu_hit_uid", -1)))
	if t.is_empty() or not t["alive"]:
		return
	if not b.has_fx(t, "magma_scorch"):
		return
	if b.hp_frac(t) > EXECUTE_THRESHOLD + 0.000001:
		return
	if int(t.get("death_save_action_id", -1)) == int(b.action_id):
		return
	u["akainu_exec_action"] = int(b.action_id)
	b.float_text(b.popup_pos(t), "HÀNH QUYẾT!", Color(1.0, 0.2, 0.1), 24)
	b.apply_damage(t, int(t["hp"]), true, int(u["uid"]))
	b.refresh_unit(t)
