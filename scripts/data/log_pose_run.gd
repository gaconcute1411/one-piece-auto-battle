class_name LogPoseRun
extends RefCounted
## Luật của một chuyến Log Pose. Mọi hàm chỉ đọc và sửa dictionary `run`, không đụng GameState:
## GameState lưu `run` vào save, tests và tools chạy cả chuyến bằng chính các hàm này.
##
## run = {
##   tier, seed, paid,          cấp, hạt giống bản đồ, chuyến có tính thưởng
##   step, option,              chặng hiện tại (0..13) và ô đã chọn (-1 = chưa chọn)
##   path,                      ô đã đi ở các chặng trước
##   status,                    "map" | "lost" | "won"
##   coins, relics, wins,
##   hp {id: 0..1}, team [6],   tỉ lệ HP của cả đoàn (0 = đã gục), đội ra trận theo ô
##   offer [id],                cổ vật đang chờ chọn; phải giải quyết trước khi đi tiếp
##   fight {},                  trận đang dở {seed, slots, option}: vào lại là đúng trận đó
##   fights, retry, checkpoint {}
## }


static func create(tier: int, ids: Array, seed: int, paid: bool) -> Dictionary:
	var hp := {}
	for id in ids.slice(0, LogPoseData.ROSTER_MAX):
		hp[String(id)] = 1.0
	var run := {
		"tier": tier, "seed": seed, "paid": paid, "step": 0, "option": -1, "path": [], "status": "map",
		"coins": 0, "relics": [], "wins": 0, "hp": hp, "team": ["", "", "", "", "", ""],
		"offer": [], "bought": [], "fight": {}, "fights": 0, "retry": 1, "checkpoint": {},
	}
	set_team(run, formation(hp.keys().slice(0, GameData.TEAM_SIZE_MAX)))
	return run


## Xếp các id vào đúng hàng theo vai trò. Trả về 6 ô.
static func formation(ids: Array) -> Array:
	var result := ["", "", "", "", "", ""]
	var slots: Array = GameData.auto_formation(ids)
	for i in range(ids.size()):
		result[int(slots[i])] = String(ids[i])
	return result


## Sửa dữ liệu đọc từ save: JSON đổi mọi số thành số thực và nhân vật có thể đã bị gỡ khỏi game.
static func restore(saved: Dictionary) -> Dictionary:
	if saved.is_empty() or not saved.has("seed") or not saved.get("hp") is Dictionary:
		return {}
	var run := saved.duplicate(true)
	# Mục sai kiểu (save bị hỏng hoặc sửa tay) thì bỏ, để phần dưới dùng giá trị mặc định.
	for key in ["tier", "seed", "step", "option", "coins", "wins", "fights", "retry"]:
		if run.has(key) and not (run[key] is int or run[key] is float):
			run.erase(key)
	for key in ["path", "relics", "offer", "team"]:
		if run.has(key) and not run[key] is Array:
			run.erase(key)
	for key in ["tier", "seed", "step", "option", "coins", "wins", "fights", "retry"]:
		run[key] = int(run.get(key, 0))
	run["path"] = run.get("path", []).map(func(x): return int(x) if x is int or x is float else 0)
	run["step"] = clampi(run["step"], 0, LogPoseData.STEPS.size() - 1)
	run["option"] = mini(run["option"], LogPoseData.STEPS[run["step"]]["options"].size() - 1)
	for id in run["hp"].keys():
		if not GameData.CHARACTERS.has(id) or not (run["hp"][id] is int or run["hp"][id] is float):
			run["hp"].erase(id)
	run["relics"] = run.get("relics", []).filter(func(id): return LogPoseData.RELICS.has(id))
	run["offer"] = run.get("offer", []).filter(func(id): return LogPoseData.RELICS.has(id))
	for key in ["fight", "checkpoint"]:
		if not run.get(key) is Dictionary:
			run[key] = {}
	for key in ["seed", "option"]:
		if not (run["fight"].get(key) is int or run["fight"].get(key) is float):
			run["fight"] = {}
	if not run["fight"].is_empty():
		run["fight"]["seed"] = int(run["fight"]["seed"])
		run["fight"]["option"] = int(run["fight"]["option"])
	set_team(run, run.get("team", []).map(func(id): return id if id is String else ""))
	return run


static func options(run: Dictionary) -> Array:
	return LogPoseData.STEPS[int(run["step"])]["options"]


static func node(run: Dictionary, option: int, step: int = -1) -> Dictionary:
	return LogPoseData.node(int(run["seed"]), int(run["tier"]), int(run["step"]) if step < 0 else step, option)


static func alive_ids(run: Dictionary) -> Array:
	return run["hp"].keys().filter(func(id): return float(run["hp"][id]) > 0.0)


static func fallen_ids(run: Dictionary) -> Array:
	return run["hp"].keys().filter(func(id): return float(run["hp"][id]) <= 0.0)


## Đội ra trận: luôn 6 ô, bỏ người ngoài đoàn, người trùng và người đã gục.
static func set_team(run: Dictionary, slots: Array) -> void:
	var result := ["", "", "", "", "", ""]
	for i in range(mini(slots.size(), 6)):
		var id := String(slots[i])
		if float(run["hp"].get(id, 0.0)) > 0.0 and not result.has(id):
			result[i] = id
	run["team"] = result


static func _can_act(run: Dictionary) -> bool:
	return run.get("status", "") == "map" and run["offer"].is_empty() and run["fight"].is_empty()


# --- Trận đấu ---------------------------------------------------------------

## Bắt đầu trận ở ô `option`. Đang có trận dở thì trả lại đúng trận đó. Rỗng nếu không đánh được.
## Kết quả là các khóa battle_context mà battle.gd và BattleSimulator cùng hiểu.
static func start_fight(run: Dictionary, option: int) -> Dictionary:
	if run.get("status", "") != "map" or not run["offer"].is_empty():
		return {}
	if run["fight"].is_empty():
		if option < 0 or option >= options(run).size() or not LogPoseData.is_battle(String(options(run)[option])):
			return {}
		if run["team"].all(func(id): return id == ""):
			return {}
		run["fights"] = int(run["fights"]) + 1
		run["fight"] = {"seed": hash("%d|fight-%d" % [int(run["seed"]), int(run["fights"])]), "option": option, "slots": run["team"].duplicate()}
	var fight: Dictionary = run["fight"]
	var place := node(run, int(fight["option"]))
	var ids: Array = fight["slots"].filter(func(id): return id != "")
	var hp := {}
	for id in ids:
		hp[id] = float(run["hp"].get(id, 1.0))
	return {
		"team_a": ids, "team_a_positions": fight["slots"].duplicate(), "team_b": place["enemies"],
		"mode": "logpose", "stage": LogPoseData.battle_number(int(run["step"])), "seed": int(fight["seed"]),
		"enemy_scale": float(place["scale"]), "weather": place["weather"], "boss_rule": place["boss_rule"],
		"hero_hp": hp, "relics": run["relics"].duplicate(),
	}


## Kết thúc trận. result_hp: {id: tỉ lệ HP còn lại} của người ra trận.
## Trả về {coins, number, finished}; thua thì HP giữ như trước trận để có thể tái chiến.
static func finish_fight(run: Dictionary, won: bool, result_hp: Dictionary) -> Dictionary:
	if run["fight"].is_empty():
		return {}
	var option := int(run["fight"]["option"])
	var fighters: Array = run["fight"]["slots"].filter(func(id): return id != "")
	run["fight"] = {}
	if not won:
		run["status"] = "lost"
		return {}
	var kind := String(options(run)[option])
	var extra := LogPoseData.relic_sum(run["relics"], "after_win")
	for id in run["hp"]:
		var value := float(run["hp"][id])
		if fighters.has(id):
			value = clampf(float(result_hp.get(id, 0.0)), 0.0, 1.0)
		if value > 0.0:
			value = minf(1.0, value + (LogPoseData.HEAL_FOUGHT if fighters.has(id) else LogPoseData.HEAL_BENCH) + extra)
		run["hp"][id] = value
	run["wins"] = int(run["wins"]) + 1
	var gained := int(LogPoseData.NODES[kind]["coins"])
	run["coins"] = int(run["coins"]) + gained
	var result := {"coins": gained, "number": LogPoseData.battle_number(int(run["step"])), "finished": kind == "boss"}
	if bool(LogPoseData.NODES[kind].get("relic", false)):
		_offer(run, "win")
	run["option"] = option
	_advance(run)
	if kind == "miniboss":
		# Mốc quay lại: dùng được một lần, không kèm lượt tái chiến đã tiêu.
		var copy := run.duplicate(true)
		copy["checkpoint"] = {}
		run["checkpoint"] = copy
	return result


static func _advance(run: Dictionary) -> void:
	run["path"].append(int(run["option"]))
	run["option"] = -1
	run["bought"] = []
	set_team(run, run["team"])
	if int(run["step"]) + 1 >= LogPoseData.STEPS.size():
		run["status"] = "won"
	else:
		run["step"] = int(run["step"]) + 1


static func can_retry(run: Dictionary) -> bool:
	return run.get("status", "") == "lost" and int(run["retry"]) > 0


## Đánh lại trận vừa thua, được đổi đội hình.
static func use_retry(run: Dictionary) -> bool:
	if not can_retry(run):
		return false
	run["retry"] = int(run["retry"]) - 1
	run["status"] = "map"
	return true


static func can_return(run: Dictionary) -> bool:
	return run.get("status", "") == "lost" and not run["checkpoint"].is_empty()


## Về mốc sau boss phụ. Trả về run mới (rỗng nếu không dùng được).
static func use_checkpoint(run: Dictionary) -> Dictionary:
	if not can_return(run):
		return {}
	var result := restore(run["checkpoint"])
	# Giữ số trận đã đánh để trận mới không lặp lại hạt giống cũ.
	result["fights"] = int(run["fights"])
	result["retry"] = mini(int(run["retry"]), int(result["retry"]))
	result["checkpoint"] = {}
	return result


# --- Các ô không chiến đấu --------------------------------------------------

## Bước vào ô nghỉ / kho báu / thương nhân / sự kiện. Đã vào thì không đổi ô khác.
static func enter(run: Dictionary, option: int) -> bool:
	if not _can_act(run) or int(run["option"]) >= 0 or option < 0 or option >= options(run).size():
		return false
	var kind := String(options(run)[option])
	if LogPoseData.is_battle(kind):
		return false
	run["option"] = option
	if kind == "treasure":
		_offer(run, "treasure")
		_advance(run)
	return true


static func _inside(run: Dictionary, kind: String) -> bool:
	return _can_act(run) and int(run["option"]) >= 0 and String(options(run)[int(run["option"])]) == kind


static func heal_all(run: Dictionary, pct: float) -> void:
	for id in alive_ids(run):
		run["hp"][id] = clampf(float(run["hp"][id]) + pct, 0.01, 1.0)


static func _revive(run: Dictionary, id: String, pct: float) -> bool:
	if not fallen_ids(run).has(id):
		return false
	run["hp"][id] = pct
	return true


## Trạm nghỉ: "heal" | "revive" (cần id) | "relic".
static func rest(run: Dictionary, choice: String, id: String = "") -> bool:
	if not _inside(run, "rest"):
		return false
	match choice:
		"heal":
			heal_all(run, LogPoseData.REST_HEAL)
		"revive":
			if not _revive(run, id, LogPoseData.REST_REVIVE):
				return false
		"relic":
			_offer(run, "rest")
		_:
			return false
	_advance(run)
	return true


## Thương nhân: mỗi món mua một lần, mua xong vẫn ở lại.
static func buy(run: Dictionary, item: String, id: String = "") -> bool:
	if not _inside(run, "shop") or not LogPoseData.SHOP.has(item) or run["bought"].has(item):
		return false
	var data: Dictionary = LogPoseData.SHOP[item]
	if int(run["coins"]) < int(data["cost"]):
		return false
	if item == "revive" and not _revive(run, id, float(data["pct"])):
		return false
	run["coins"] = int(run["coins"]) - int(data["cost"])
	run["bought"].append(item)
	if item == "heal":
		heal_all(run, float(data["pct"]))
	elif item == "relic":
		_offer(run, "shop")
	return true


static func leave_shop(run: Dictionary) -> bool:
	if not _inside(run, "shop"):
		return false
	_advance(run)
	return true


static func event(run: Dictionary) -> Dictionary:
	return LogPoseData.EVENTS[String(node(run, int(run["option"]))["event"])]


## Lý do chưa chọn được một nhánh của sự kiện; rỗng nếu chọn được.
static func event_problem(run: Dictionary, choice: Dictionary) -> String:
	if int(run["coins"]) < int(choice.get("cost", 0)):
		return "Không đủ xu"
	if choice.has("revive") and fallen_ids(run).is_empty():
		return "Chưa ai gục"
	return ""


## Trả về câu kết quả để hiện cho người chơi; rỗng nếu không chọn được.
static func choose_event(run: Dictionary, index: int, id: String = "") -> String:
	if not _inside(run, "event"):
		return ""
	var choices: Array = event(run)["choices"]
	if index < 0 or index >= choices.size() or event_problem(run, choices[index]) != "":
		return ""
	var choice: Dictionary = choices[index]
	if choice.has("revive") and not _revive(run, id, float(choice["revive"])):
		return ""
	run["coins"] = int(run["coins"]) - int(choice.get("cost", 0)) + int(choice.get("coins", 0))
	var message := "Cả đoàn tiếp tục lên đường."
	if choice.has("heal"):
		heal_all(run, float(choice["heal"]))
		message = "Cả đoàn hồi %d%% HP." % int(round(float(choice["heal"]) * 100.0))
	if choice.has("hurt"):
		heal_all(run, -float(choice["hurt"]))
		message = "Cả đoàn mất %d%% HP." % int(round(float(choice["hurt"]) * 100.0))
	if choice.has("gamble"):
		var won := LogPoseData.gamble_won(int(run["seed"]), int(run["step"]))
		if won:
			run["coins"] = int(run["coins"]) + int(choice["gamble"])
		message = "Thắng cược! Nhận %d xu." % int(choice["gamble"]) if won else "Thua cược. Nhà cái vẫn là nhà cái."
	if choice.has("revive"):
		message = "%s đã tỉnh lại." % GameData.char_name(id)
	if bool(choice.get("relic", false)):
		_offer(run, "event")
	_advance(run)
	return message


# --- Cổ vật -----------------------------------------------------------------

static func _offer(run: Dictionary, salt: String) -> void:
	run["offer"] = LogPoseData.relic_choices(int(run["seed"]), "%s-%d" % [salt, int(run["step"])], run["relics"])


## Nhận một cổ vật đang được mời. Túi đã đủ 5 thì phải chỉ ra cổ vật bị thay.
static func take_relic(run: Dictionary, id: String, replaced: String = "") -> bool:
	if not run["offer"].has(id):
		return false
	if run["relics"].size() >= LogPoseData.RELIC_MAX:
		if not run["relics"].has(replaced):
			return false
		run["relics"].erase(replaced)
	run["relics"].append(id)
	run["offer"] = []
	_sync_checkpoint(run)
	return true


static func skip_relic(run: Dictionary) -> bool:
	if run["offer"].is_empty():
		return false
	run["offer"] = []
	run["coins"] = int(run["coins"]) + LogPoseData.SKIP_RELIC_COINS
	_sync_checkpoint(run)
	return true


## Cổ vật của boss phụ được chọn SAU khi lưu mốc: mốc phải nhớ lựa chọn đó.
static func _sync_checkpoint(run: Dictionary) -> void:
	var saved: Dictionary = run["checkpoint"]
	if saved.is_empty() or int(saved["step"]) != int(run["step"]) or saved["offer"].is_empty():
		return
	for key in ["relics", "coins"]:
		saved[key] = run[key].duplicate() if run[key] is Array else run[key]
	saved["offer"] = []
