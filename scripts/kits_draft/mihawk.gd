extends CharacterKit
## Mihawk (bản nháp) — Sát thủ / Quyết Đấu (UR).
## Đầu trận chọn địch Công cao nhất làm Đối Thủ (dữ liệu riêng, không thanh tẩy được).
## Mỗi hành động đánh trúng Đối Thủ nhận 1 tầng Quyết Đấu sau hành động (tối đa 3, +8% ST lên Đối Thủ mỗi tầng).
## Tự tay hạ Đối Thủ: giữ 1 tầng, nhận 25 nộ (1 lần/hiệp), chọn Đối Thủ mới.
## Đồng đội hạ Đối Thủ (Phương án A): chọn Đối Thủ mới, số tầng về 0.
## Bị Khiêu khích hoặc Chặn đòn: không tích tầng, không được +8%, giữ nguyên tầng đang có.

const MAX_DUEL := 3
const DUEL_BONUS := 0.08
const KILL_ENERGY := 20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["mihawk_rival_uid"] = -1
	u["stacks"]["duel"] = 0
	u["mihawk_hit_rival_action"] = -1
	u["mihawk_killed_rival_action"] = -1
	u["mihawk_energy_round"] = -1


func _pick_highest_power(b: Node, candidates: Array) -> Dictionary:
	var best: Dictionary = candidates[0]
	for e in candidates:
		var p: float = b.get_stat(e, String(e["main"]))
		var bp: float = b.get_stat(best, String(best["main"]))
		if p > bp or (is_equal_approx(p, bp) and (b.hp_frac(e) < b.hp_frac(best) or (is_equal_approx(b.hp_frac(e), b.hp_frac(best)) and int(e.get("slot", 0)) < int(best.get("slot", 0))))):
			best = e
	return best


func _select_new_rival(b: Node, u: Dictionary) -> Dictionary:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		u["mihawk_rival_uid"] = -1
		return {}
	var rival: Dictionary = _pick_highest_power(b, enemies)
	u["mihawk_rival_uid"] = int(rival["uid"])
	return rival


func _get_alive_rival(b: Node, u: Dictionary) -> Dictionary:
	var rid: int = int(u.get("mihawk_rival_uid", -1))
	if rid >= 0:
		var cur: Dictionary = b.find_unit(rid)
		if not cur.is_empty() and cur["alive"]:
			return cur
		# Đối Thủ cũ đã chết mà không phải do Mihawk vừa xử lý -> đồng đội hoặc DoT hạ -> về 0 tầng.
		if not cur.is_empty() and int(cur.get("killed_by_uid", -1)) != int(u["uid"]):
			u["stacks"]["duel"] = 0
	return _select_new_rival(b, u)


func _is_blocked_by_ally(b: Node, t: Dictionary, opts: Dictionary) -> bool:
	if bool(opts.get("extra", false)) or bool(opts.get("area", false)) or bool(opts.get("redirected", false)):
		return false
	return b.find_block_interceptor(t, opts).has("protector")


func on_battle_start(b: Node, u: Dictionary) -> void:
	u["stacks"]["duel"] = 0
	_select_new_rival(b, u)


func pick_targets(b: Node, u: Dictionary, _key: String, _sk: Dictionary) -> Array:
	var rival: Dictionary = _get_alive_rival(b, u)
	if rival.is_empty():
		return []
	return [rival]


func modify_outgoing(b: Node, a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	if int(t["uid"]) != int(a.get("mihawk_rival_uid", -1)):
		return {}
	if _is_blocked_by_ally(b, t, opts):
		return {}
	var stacks: int = int(a["stacks"].get("duel", 0))
	if stacks > 0:
		return {"dealt": DUEL_BONUS * float(stacks)}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, _dmg: int, opts: Dictionary) -> void:
	if bool(opts.get("extra", false)) or bool(opts.get("redirected", false)):
		return
	if int(t["uid"]) != int(a.get("mihawk_rival_uid", -1)):
		return
	a["mihawk_hit_rival_action"] = int(b.action_id)
	if not t["alive"]:
		a["mihawk_killed_rival_action"] = int(b.action_id)
		a["stacks"]["duel"] = 1
		if int(a.get("mihawk_energy_round", -1)) != int(b.current_round):
			a["mihawk_energy_round"] = int(b.current_round)
			a["energy"] = mini(100, int(a["energy"]) + KILL_ENERGY)
			b.refresh_unit(a)
		_select_new_rival(b, a)


func on_action_end(b: Node, u: Dictionary, finished_action_id: int) -> void:
	if not u["alive"]:
		return
	if int(u.get("mihawk_killed_rival_action", -1)) == finished_action_id:
		return
	if int(u.get("mihawk_hit_rival_action", -1)) == finished_action_id:
		u["stacks"]["duel"] = mini(MAX_DUEL, int(u["stacks"].get("duel", 0)) + 1)
	var rid: int = int(u.get("mihawk_rival_uid", -1))
	if rid >= 0:
		var cur: Dictionary = b.find_unit(rid)
		if cur.is_empty() or not cur["alive"]:
			u["stacks"]["duel"] = 0
			_select_new_rival(b, u)
