class_name BattleRules
extends RefCounted
## Luật riêng của một trận: thời tiết và cơ chế boss. Dùng chung cho mọi chế độ chơi.
##
## Bật bằng battle_context (GameState.pending_battle hoặc options của BattleSimulator):
##   "weather":   khóa trong WEATHERS hoặc ZONES – tác động lên CẢ HAI đội, cố định suốt trận
##   "boss_rule": khóa trong BOSS_RULES     – áp lên nhân vật đầu tiên của team_b
##   "relics":    cổ vật Log Pose (LogPoseData.RELICS) – chỉ cho đội người chơi
##   "hero_hp":   {id: tỉ lệ HP khi vào trận} – chỉ cho đội người chơi
## Không có các khóa này thì trận diễn ra y như trước.
##
## Đổi số ở đây thì sửa luôn "description" (người chơi đọc mô tả này).

const WEATHERS := {
	"heat": {
		"name": "Nắng Thiêu Đốt", "icon": "☀", "color": "ffb04a",
		"description": "Hồi máu nhận được -30%. Đòn đánh thường +15% sát thương.",
		"heal_in": 0.70, "basic_damage": 1.15,
	},
	"storm": {
		"name": "Bão Sấm", "icon": "⚡", "color": "8fb8ff",
		"description": "Mỗi lượt hồi thêm 10 năng lượng. Lá Chắn nhận được -20%.",
		"turn_energy": 10, "shield_in": 0.80,
	},
	"fog": {
		"name": "Sương Mù", "icon": "≋", "color": "b9c9d6",
		"description": "Đòn đơn mục tiêu +15% sát thương. Đòn diện rộng -20% sát thương.",
		"single_damage": 1.15, "area_damage": 0.80,
	},
}

## Luật khu của Tháp Impel Down (TowerData). Cùng các khóa số với WEATHERS, bật qua "weather".
const ZONES := {
	"crimson": {"name": "Hồng Liên Địa Ngục", "icon": "†", "color": "ff8a80", "description": "Không có luật đặc biệt."},
	"beast": {
		"name": "Mãnh Thú Địa Ngục", "icon": "▲", "color": "e0a860",
		"description": "Mọi đòn trúng nhân vật hàng trước +12% sát thương.", "front_damage": 1.12,
	},
	"starvation": {
		"name": "Đói Khát Địa Ngục", "icon": "◌", "color": "d8c58a",
		"description": "Hồi máu nhận được -20%.", "heal_in": 0.80,
	},
	"burning": {
		"name": "Nhiệt Ngục", "icon": "♨", "color": "ff9a5c",
		"description": "Đòn đánh thường +15% sát thương.", "basic_damage": 1.15,
	},
	"freezing": {
		"name": "Băng Ngục", "icon": "❄", "color": "a8dcff",
		"description": "Mỗi lượt hồi ít hơn 5 năng lượng.", "turn_energy": -5,
	},
}

const BOSS_RULES := {
	"whitebeard_quake": {
		"name": "Chấn Động Thế Giới", "description": "Đầu lượt 3, 6, 9...: cả đội bạn mất 6% HP tối đa (không gây gục).",
		"every": 3, "pct": 0.06,
	},
	"big_mom_soul": {
		"name": "Đoạt Hồn", "description": "Đầu lượt 3, 6, 9...: Big Mom hồi 8% HP tối đa. Giảm hồi máu có tác dụng.",
		"every": 3, "pct": 0.08,
	},
	"akainu_magma": {
		"name": "Dung Nham Phủ Đất", "description": "Đầu lượt 3, 6, 9...: cả đội bạn -40% hồi máu nhận được trong 2 lượt.",
		"every": 3, "pct": -0.40, "turns": 2,
	},
	"teach_darkness": {
		"name": "Hắc Động", "description": "Đầu lượt 3, 6, 9...: mỗi nhân vật của bạn mất 1 hiệu ứng có lợi.",
		"every": 3,
	},
	"buggy_split": {
		"name": "Phân Thân Hề", "description": "Lần đầu còn dưới 30% HP: nhận Lá Chắn bằng 20% HP tối đa.",
		"below": 0.30, "shield": 0.20,
	},
	"doflamingo_strings": {
		"name": "Tơ Giật Dây", "description": "Đầu lượt 3 và 6: hàng sau của bạn -20% ATK và MAG trong 1 lượt.",
		"rounds": [3, 6], "pct": -0.20, "turns": 1,
	},
	"enel_thunder": {
		"name": "Phán Quyết Của Thần", "description": "Đầu lượt 3, 6 và 9: Enel nhận 20 năng lượng.",
		"rounds": [3, 6, 9], "energy": 20,
	},
	"magellan_venom": {
		"name": "Địa Ngục Độc", "description": "Đầu mỗi lượt từ lượt 2: hàng trước của bạn mất 3% HP tối đa (không gây gục).",
		"from_round": 2, "pct": 0.03,
	},
	"sengoku_buddha": {
		"name": "Phật Quang", "description": "Lần đầu còn dưới 50% HP: mọi đồng minh của Sengoku nhận Lá Chắn bằng 15% HP tối đa.",
		"below": 0.50, "shield": 0.15,
	},
	"kaido_rage": {
		"name": "Cuồng Nộ Hoàng Đế", "description": "Lần đầu còn dưới 40% HP: +20% ATK và MAG, giảm 10% sát thương nhận vào đến hết trận.",
		"below": 0.40, "pct": 0.20, "taken": -0.10,
	},
}


# --- Thời tiết --------------------------------------------------------------

static func weather(b: Node) -> Dictionary:
	var id := String(b.battle_context.get("weather", ""))
	return WEATHERS.get(id, ZONES.get(id, {}))


static func turn_energy(b: Node) -> int:
	return int(weather(b).get("turn_energy", 0))


## enemy_heal_cut: dòng đặc biệt của tàu người chơi, chỉ giảm hồi máu của đội địch.
static func heal_factor(b: Node, team: int = 0) -> float:
	var factor := float(weather(b).get("heal_in", 1.0))
	if team == 1:
		factor *= 1.0 - float(b.battle_context.get("enemy_heal_cut", 0.0))
	else:
		factor *= 1.0 + relic(b, "heal")
	return factor


static func shield_factor(b: Node, team: int = 1) -> float:
	return float(weather(b).get("shield_in", 1.0)) * (1.0 + (relic(b, "shield") if team == 0 else 0.0))


## Hệ số sát thương của một hit. Chỉ áp cho hit trực tiếp của kỹ năng (opts có "skill_key"):
## phản đòn, đòn phụ và sát thương theo thời gian không đổi. `target`: nhân vật bị đánh.
static func damage_factor(b: Node, opts: Dictionary, target: Dictionary = {}, attacker: Dictionary = {}) -> float:
	if not opts.has("skill_key") or bool(opts.get("extra", false)):
		return 1.0
	var factor := _relic_damage(b, opts, target, attacker)
	var data := weather(b)
	if data.is_empty():
		return factor
	if String(opts["skill_key"]) == "basic":
		factor *= float(data.get("basic_damage", 1.0))
	if data.has("front_damage") and b.is_front_slot(int(target.get("slot", 0))):
		factor *= float(data["front_damage"])
	factor *= float(data.get("area_damage" if bool(opts.get("area", false)) else "single_damage", 1.0))
	return factor


# --- Cổ vật Log Pose và HP mang theo ------------------------------------------

static func relic(b: Node, key: String) -> float:
	return LogPoseData.relic_sum(b.battle_context.get("relics", []), key)


static func _relic_damage(b: Node, opts: Dictionary, target: Dictionary, attacker: Dictionary) -> float:
	if not b.battle_context.has("relics"):
		return 1.0
	var factor := 1.0
	if int(attacker.get("team", -1)) == 0:
		if String(opts["skill_key"]) == "basic":
			factor *= 1.0 + relic(b, "basic_damage")
		elif String(opts["skill_key"]) == "ult":
			factor *= 1.0 + relic(b, "ult_damage")
	if int(target.get("team", -1)) == 0:
		factor *= 1.0 - relic(b, "taken")
	return factor


## Cổ vật đổi chỉ số gốc, giống nội tại cố định (không dùng fx nên không bị giải hay tranh chỗ buff).
static func _apply_relic_stats(b: Node) -> void:
	for id in b.battle_context.get("relics", []):
		var data: Dictionary = LogPoseData.RELICS.get(String(id), {})
		for u in b.units:
			if int(u["team"]) != 0:
				continue
			for stat in data.get("stats", {}):
				var value := float(u[stat]) * (1.0 + float(data["stats"][stat]))
				u[stat] = value if stat == "spd" else int(round(value))
			for stat in data.get("add", {}):
				u[stat] = float(u[stat]) + float(data["add"][stat])
			if data.get("stats", {}).has("hp"):
				u["max_hp"] = int(u["hp"])


## Sau nội tại khởi đầu (có nội tại đặt lại HP đầy): HP mang từ trận trước và năng lượng đầu trận.
static func after_passives(b: Node) -> void:
	var start_hp: Dictionary = b.battle_context.get("hero_hp", {})
	var energy := int(relic(b, "energy"))
	for u in b.units:
		if int(u["team"]) != 0:
			continue
		if start_hp.has(u["id"]):
			u["hp"] = clampi(int(round(float(u["max_hp"]) * float(start_hp[u["id"]]))), 1, int(u["max_hp"]))
		if energy > 0:
			u["energy"] = mini(100, int(u["energy"]) + energy)


## Hút máu của cổ vật: cộng thẳng HP, không tính là một lần hồi máu của bộ kỹ năng.
static func on_hit_landed(b: Node, attacker: Dictionary, hp_loss: int, opts: Dictionary) -> void:
	var rate := relic(b, "lifesteal")
	if rate <= 0.0 or hp_loss <= 0 or int(attacker["team"]) != 0 or not attacker["alive"] or not opts.has("skill_key") or bool(opts.get("extra", false)):
		return
	var amount := int(float(hp_loss) * rate * heal_factor(b, 0) * maxf(0.0, 1.0 + b.fx_sum(attacker, "heal_in")))
	var gained := mini(amount, int(attacker["max_hp"]) - int(attacker["hp"]))
	if gained <= 0:
		return
	attacker["hp"] = int(attacker["hp"]) + gained
	attacker["combat_stats"]["healing"] = int(attacker["combat_stats"].get("healing", 0)) + gained
	b.refresh_unit(attacker)


# --- Boss -------------------------------------------------------------------

static func boss_rule(b: Node) -> Dictionary:
	return BOSS_RULES.get(String(b.battle_context.get("boss_rule", "")), {})


static func boss_unit(b: Node) -> Dictionary:
	for u in b.units:
		if bool(u.get("is_boss", false)):
			return u
	return {}


## Sau khi tạo xong hai đội, trước nội tại khởi đầu. Không có luật boss thì không làm gì.
static func setup(b: Node) -> void:
	_apply_relic_stats(b)
	if boss_rule(b).is_empty() or b.team_b_ids.is_empty():
		return
	for u in b.units:
		if int(u["team"]) == 1 and String(u["id"]) == String(b.team_b_ids[0]):
			u["is_boss"] = true
			u["boss_triggered"] = false
			return


static func on_round_start(b: Node, round_num: int) -> void:
	var rule := boss_rule(b)
	var boss := boss_unit(b)
	if rule.is_empty() or boss.is_empty() or not boss["alive"]:
		return
	if rule.has("every") and round_num % int(rule["every"]) != 0:
		return
	match String(b.battle_context["boss_rule"]):
		"doflamingo_strings":
			if not round_num in rule["rounds"]:
				return
			_announce(b, boss, rule)
			for t in b.alive_units(0):
				if not b.is_front_slot(int(t["slot"])):
					b.add_fx(t, {"t": "mod", "stat": "atk", "pct": float(rule["pct"]), "turns": int(rule["turns"]), "label": "Tơ · ATK-20%"})
					b.add_fx(t, {"t": "mod", "stat": "mag", "pct": float(rule["pct"]), "turns": int(rule["turns"]), "label": "Tơ · MAG-20%"})
					b.refresh_unit(t)
		"enel_thunder":
			if not round_num in rule["rounds"]:
				return
			_announce(b, boss, rule)
			boss["energy"] = mini(100, int(boss["energy"]) + int(rule["energy"]))
			b.refresh_unit(boss)
		"big_mom_soul":
			_announce(b, boss, rule)
			b.heal_unit(boss, boss, float(boss["max_hp"]) * float(rule["pct"]))
		"akainu_magma":
			_announce(b, boss, rule)
			for t in b.alive_units(0):
				b.add_fx(t, {"t": "mod", "stat": "heal_in", "pct": float(rule["pct"]), "turns": int(rule["turns"]), "label": "Dung nham · Hồi phục-40%"})
				b.refresh_unit(t)
		"teach_darkness":
			_announce(b, boss, rule)
			for t in b.alive_units(0):
				b.dispel(t, 1)
				b.refresh_unit(t)
		"whitebeard_quake", "magellan_venom":
			if round_num < int(rule.get("from_round", 0)):
				return
			_announce(b, boss, rule)
			for t in b.alive_units(0):
				if rule.has("from_round") and not b.is_front_slot(int(t["slot"])):
					continue
				# Trừ thẳng HP, luôn chừa lại 1: không kích hoạt gục giữa hai lượt.
				var loss: int = mini(int(round(float(t["max_hp"]) * float(rule["pct"]))), int(t["hp"]) - 1)
				if loss <= 0:
					continue
				t["hp"] = int(t["hp"]) - loss
				boss["combat_stats"]["damage_dealt"] = int(boss["combat_stats"]["damage_dealt"]) + loss
				t["combat_stats"]["damage_taken"] = int(t["combat_stats"]["damage_taken"]) + loss
				b.float_text(b.popup_pos(t), "-%d" % loss, Color(0.75, 0.4, 1.0), 22)
				b.refresh_unit(t)


## Sau mỗi hành động: các luật theo ngưỡng HP, mỗi trận một lần.
static func on_passive_check(b: Node) -> void:
	var rule := boss_rule(b)
	if not rule.has("below"):
		return
	var boss := boss_unit(b)
	if boss.is_empty() or not boss["alive"] or bool(boss["boss_triggered"]) or b.hp_frac(boss) >= float(rule["below"]):
		return
	boss["boss_triggered"] = true
	_announce(b, boss, rule)
	match String(b.battle_context["boss_rule"]):
		"buggy_split":
			b.add_shield(boss, int(round(float(boss["max_hp"]) * float(rule["shield"]))))
		"sengoku_buddha":
			for ally in b.alive_units(int(boss["team"])):
				b.add_shield(ally, int(round(float(ally["max_hp"]) * float(rule["shield"]))))
		"kaido_rage":
			for stat in ["atk", "mag"]:
				b.add_fx(boss, {"t": "mod", "stat": stat, "pct": float(rule["pct"]), "turns": 999, "undispellable": true, "label": "Cuồng Nộ · %s+20%%" % stat.to_upper()})
			b.add_fx(boss, {"t": "mod", "stat": "taken", "pct": float(rule["taken"]), "turns": 999, "undispellable": true, "label": "Cuồng Nộ · Giảm ST 10%"})
			b.refresh_unit(boss)


static func _announce(b: Node, boss: Dictionary, rule: Dictionary) -> void:
	b.add_log("%s: %s!" % [boss["name"], rule["name"]])
	b.float_text(b.popup_pos(boss), String(rule["name"]), Color(1.0, 0.75, 0.3), 26)
