extends CharacterKit
## Nami — Pháp sư / Dự báo thời tiết (SSR, MAG).
## Nội tại Weather Forecast: hiệu ứng sân gắn với 1 hàng địch trong 2 lượt tiếp theo của Nami (không kiểm tra Kháng, không thể thanh tẩy).
## S1 và Tuyệt kỹ tăng 20% sát thương trực tiếp (ngoài trần hệ số kỹ năng) lên mục tiêu thực tế thuộc hàng dự báo (chốt đầu hành động).
## S1 không tiêu hao dự báo; chỉ Tuyệt kỹ tiêu hao sau hành động nếu thực sự gây sát thương lên HP hoặc Lá Chắn của >= 1 địch thuộc hàng dự báo.
## Đánh thường: 90% MAG lên 1 địch hợp lệ.
## S1: 110% MAG lên hàng dự báo (không hợp lệ -> hàng đông nhất, tổng HP% thấp hơn, hàng trước).
## S2: 105% MAG lên hàng đông nhất rồi chắc chắn đặt Weather Forecast lên hàng đó (kể cả khi địch né sạch S2).
## Tuyệt kỹ: 240% MAG lên hàng dự báo (hoặc hàng đông nhất), bỏ qua 15% DEF, tiêu hao dự báo theo điều kiện nội tại.

const FORECAST_DEALT := 0.20


func setup_unit(_b: Node, u: Dictionary) -> void:
	u["nami_forecast_row"] = -1
	u["nami_s2_row"] = -1
	u["nami_ult_hit_forecast"] = false


func _field_key(u: Dictionary) -> String:
	return "nami_forecast_%d" % int(u["team"])


func _row_of(b: Node, unit: Dictionary) -> int:
	return 1 if b.is_front_slot(int(unit.get("slot", 0))) else 0


func _pick_crowded_row(b: Node, enemies: Array) -> Array:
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


func on_action_start(b: Node, u: Dictionary, _key: String) -> void:
	var fe: Dictionary = b.field_effects.get(_field_key(u), {})
	u["nami_forecast_row"] = int(fe.get("row", -1)) if not fe.is_empty() and int(fe.get("turns", 0)) > 0 else -1
	u["nami_ult_hit_forecast"] = false


func pick_targets(b: Node, u: Dictionary, key: String, _sk: Dictionary) -> Array:
	var enemies: Array = b.alive_units(1 - int(u["team"]))
	if enemies.is_empty():
		return []
	if key == "s2":
		var row_units := _pick_crowded_row(b, enemies)
		if not row_units.is_empty():
			u["nami_s2_row"] = _row_of(b, row_units[0])
		return row_units
	if key == "s1" or key == "ult":
		var frow: int = int(u.get("nami_forecast_row", -1))
		if frow >= 0:
			var forecast_units: Array = []
			for e in enemies:
				if _row_of(b, e) == frow:
					forecast_units.append(e)
			if not forecast_units.is_empty():
				return forecast_units
		return _pick_crowded_row(b, enemies)
	return []


func modify_outgoing(b: Node, a: Dictionary, t: Dictionary, opts: Dictionary) -> Dictionary:
	if bool(opts.get("extra", false)):
		return {}
	var key: String = String(opts.get("skill_key", ""))
	if key != "s1" and key != "ult":
		return {}
	var frow: int = int(a.get("nami_forecast_row", -1))
	if frow < 0:
		return {}
	var actual: Dictionary = t
	if not bool(opts.get("redirected", false)):
		var blk: Dictionary = b.find_block_interceptor(t, opts)
		if blk.has("protector"):
			actual = blk["protector"]
	if _row_of(b, actual) == frow:
		return {"dealt": FORECAST_DEALT}
	return {}


func on_hit_dealt(b: Node, a: Dictionary, t: Dictionary, dmg: int, opts: Dictionary) -> void:
	if String(opts.get("skill_key", "")) != "ult" or bool(opts.get("extra", false)) or dmg <= 0:
		return
	if bool(opts.get("redirected", false)) and not bool(opts.get("action_block_intercept", false)):
		return
	var frow: int = int(a.get("nami_forecast_row", -1))
	if frow >= 0 and _row_of(b, t) == frow:
		a["nami_ult_hit_forecast"] = true


func on_cast(b: Node, u: Dictionary, key: String, _sk: Dictionary, _targets: Array) -> void:
	if key == "s2" and u["alive"]:
		var row: int = int(u.get("nami_s2_row", -1))
		if row >= 0:
			var eff_turns: int = 2 + (1 if int(u["uid"]) == int(b.current_uid) else 0)
			b.field_effects[_field_key(u)] = {"row": row, "turns": eff_turns, "owner_uid": int(u["uid"])}


func on_action_resolved(b: Node, u: Dictionary, actor: Dictionary, summary: Dictionary) -> void:
	if int(actor["uid"]) != int(u["uid"]):
		return
	if String(summary.get("skill_key", "")) == "ult" and bool(u.get("nami_ult_hit_forecast", false)):
		b.field_effects.erase(_field_key(u))


func on_turn_end(b: Node, u: Dictionary) -> void:
	var fk := _field_key(u)
	if b.field_effects.has(fk):
		var fe: Dictionary = b.field_effects[fk]
		if int(fe.get("owner_uid", -1)) == int(u["uid"]):
			fe["turns"] = int(fe.get("turns", 1)) - 1
			if int(fe["turns"]) <= 0:
				b.field_effects.erase(fk)
