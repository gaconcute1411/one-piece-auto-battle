extends Control
## Log Pose: chọn cấp và thủy thủ đoàn, rồi đi 14 chặng với máu giữ nguyên giữa các trận.
## Màn này chỉ vẽ và gọi luật: LogPoseRun (luật chuyến đi), LogPoseData (số liệu), GameState (lưu, thưởng, vào trận).

const GUIDE_UI := preload("res://scripts/ui/guide_ui.gd")
const COIN_ICON := "res://assets/items/tui_beri.png"

var _tier := 1
var _crew: Array = []
var _slot := 0
var _look := Vector2i(-1, -1)      # (chặng, ô) đang xem trên bản đồ
var _reviving := Callable()        # đang chờ chọn người để hồi sinh: gọi lại với id
var _replacing := ""               # cổ vật mới đang chờ chọn món bị thay
var _ending := false               # đang hỏi lại trước khi bỏ chuyến
var _scroll := 0
var _scroller: ScrollContainer


func _ready() -> void:
	for tier in range(1, LogPoseData.TIERS.size() + 1):
		if GameState.is_log_tier_unlocked(tier):
			_tier = tier
	_crew = _owned_by_power().slice(0, LogPoseData.ROSTER_MAX)
	_build()


func _build() -> void:
	if is_instance_valid(_scroller):
		_scroll = _scroller.scroll_vertical
	_scroller = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var run := GameState.log_run
	var corner: Array = [HakiUI.coin_counter(), HakiUI.beri_counter(), HakiUI.item_counter("wood", 116)]
	if not run.is_empty():
		corner = [HakiUI.counter(COIN_ICON, "%d xu" % int(run["coins"]), 124)]
	var title := "LOG POSE" if run.is_empty() else "LOG POSE · %s" % String(LogPoseData.tier(int(run["tier"]))["name"]).to_upper()
	var content := HakiUI.titled_screen(self, title, corner, func(): GameState.open_activities("activities"))
	GUIDE_UI.add_help_button(self, "LUẬT LOG POSE", _rules())
	if run.is_empty():
		HakiUI.anchor(content, _tiers(), 0.0, 0.0, 0.128, 1.0)
		HakiUI.anchor(content, _recruits(), 0.15, 0.0, 0.565, 1.0)
		HakiUI.anchor(content, _departure(), 0.58, 0.0, 1.0, 1.0)
	else:
		HakiUI.anchor(content, _map(), 0.0, 0.0, 1.0, 0.245)
		HakiUI.anchor(content, _crew_rail(), 0.0, 0.27, 0.118, 1.0)
		HakiUI.anchor(content, _field(), 0.15, 0.27, 0.53, 1.0)
		HakiUI.anchor(content, _detail(), 0.545, 0.27, 1.0, 1.0)


func _rules() -> Array[String]:
	return [
		"Mang tối đa %d người, mỗi trận ra sân 6. Chuyến đi có %d chặng, trong đó %d trận." % [LogPoseData.ROSTER_MAX, LogPoseData.STEPS.size(), LogPoseData.BATTLES],
		"Máu giữ nguyên giữa các trận, người gục không tự sống lại. Thắng trận: người ra sân hồi %d%%, người dự bị hồi %d%% HP." % [roundi(LogPoseData.HEAL_FOUGHT * 100), roundi(LogPoseData.HEAL_BENCH * 100)],
		"Giữ tối đa %d cổ vật, chỉ có tác dụng trong chuyến đi. Xu viễn chinh tiêu ở Thương nhân và Sự kiện." % LogPoseData.RELIC_MAX,
		"Thua thì có 1 lượt tái chiến, và 1 lần quay về mốc sau boss phụ nếu đã tới đó. Thoát giữa trận rồi vào lại vẫn là đúng trận ấy.",
		"Mỗi tuần %d chuyến đầu có thưởng mang về, các chuyến sau vẫn đi được để luyện. Không tốn năng lượng." % LogPoseData.PAID_RUNS_PER_WEEK,
	]


func _commit() -> void:
	_reviving = Callable()
	_replacing = ""
	_ending = false
	GameState.save_game()
	_build()


func _space() -> Control:
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return space


func _wide(content: String, tone: String, action: Callable, disabled: bool = false) -> Button:
	var button := HakiUI.button(content, tone, Vector2(0, 46), 15)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.pressed.connect(action)
	return button


# --- Trước khi khởi hành ----------------------------------------------------

func _owned_by_power() -> Array:
	var ids: Array = GameState.owned.keys().filter(func(id): return GameData.CHARACTERS.has(id))
	var power := {}
	for id in ids:
		power[id] = GameState.calcCharacterCP(String(id))
	ids.sort_custom(func(a, b): return power[a] > power[b])
	return ids


func _tiers() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	for tier in range(1, LogPoseData.TIERS.size() + 1):
		var note := "Đã hoàn thành" if GameState.is_log_tier_cleared(tier) else "Xa nhất %d/%d" % [GameState.log_best_wins(tier), LogPoseData.BATTLES]
		if not GameState.is_log_tier_unlocked(tier):
			note = "Khóa"
		var button := HakiUI.button("%s\n%s" % [LogPoseData.tier(tier)["name"], note], "orange" if tier == _tier else "red", Vector2(0, 92), 13)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.disabled = not GameState.is_log_tier_unlocked(tier)
		button.pressed.connect(func():
			_tier = tier
			_build()
		)
		column.add_child(button)
	return column


func _recruits() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := HakiUI.text("THỦY THỦ ĐOÀN  %d / %d" % [_crew.size(), LogPoseData.ROSTER_MAX], 18, HakiUI.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var quick := HakiUI.button("MẠNH NHẤT", "green", Vector2(124, 44), 13)
	quick.pressed.connect(func():
		_crew = _owned_by_power().slice(0, LogPoseData.ROSTER_MAX)
		_build()
	)
	head.add_child(quick)
	_scroller = ScrollContainer.new()
	_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroller)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 6)
	_scroller.add_child(grid)
	for id in _owned_by_power():
		var card := HeroCard.portrait(String(id), 82)
		card.drag_enabled = false
		card.modulate = Color.WHITE if _crew.has(id) else Color(0.5, 0.5, 0.5)
		if _crew.has(id):
			HakiUI.select_glow(card)
		card.pressed.connect(func():
			if _crew.has(id):
				_crew.erase(id)
			elif _crew.size() >= LogPoseData.ROSTER_MAX:
				UIKit.toast(self, "Thuyền chỉ chở được %d người." % LogPoseData.ROSTER_MAX)
				return
			else:
				_crew.append(id)
			_build()
		)
		grid.add_child(card)
	_scroller.set_deferred("scroll_vertical", _scroll)
	return column


func _departure() -> Control:
	var panel := HakiUI.panel("wood_panel")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(HakiUI.text("CẤP %d · %s" % [_tier, String(LogPoseData.tier(_tier)["name"]).to_upper()], 21, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped("Kim la bàn chỉ về hòn đảo kế tiếp. Mười trận liền, máu không tự đầy lại: thắng trận này thôi chưa đủ, phải còn sức cho trận sau.", 14, HakiUI.CREAM))
	for line in ["Người dự bị hồi máu nhanh hơn người ra trận.", "Chặng nào cũng có ngã rẽ: an toàn hay mạo hiểm.", "Tinh anh và boss phụ cho chọn cổ vật."]:
		column.add_child(HakiUI.wrapped("• " + String(line), 14, HakiUI.CREAM))
	column.add_child(_space())
	var left := GameState.log_paid_left()
	column.add_child(HakiUI.text("Thưởng khi đi trọn chuyến", 15, HakiUI.GOLD))
	var reward := LogPoseData.full_reward(_tier)
	if left <= 0:
		reward = {}
	if not GameState.is_log_tier_cleared(_tier):
		reward["coins"] = int(reward.get("coins", 0)) + LogPoseData.first_clear_coins(_tier)
	if not reward.is_empty():
		column.add_child(HakiUI.reward_row(reward, 60))
	column.add_child(HakiUI.wrapped("Còn %d/%d chuyến có thưởng tuần này." % [left, LogPoseData.PAID_RUNS_PER_WEEK] if left > 0 else "Đã hết chuyến có thưởng tuần này, làm mới sau %d ngày. Vẫn đi được để luyện đội hình." % GameState.exam_days_left(), 14, HakiUI.GREEN if left > 0 else HakiUI.RED))
	var best := _crew.duplicate()
	best.sort_custom(func(a, b): return GameState.calcCharacterCP(String(a)) > GameState.calcCharacterCP(String(b)))
	var mine := GameState.calcTeamCP(best.slice(0, GameData.TEAM_SIZE_MAX))
	column.add_child(_compare(mine, GameState.recommended_log_cp(_tier), "Sáu người mạnh nhất", "Boss cuối khoảng"))
	column.add_child(_wide("KHỞI HÀNH", "orange", func():
		if GameState.begin_log_run(_tier, _crew):
			_look = Vector2i(-1, -1)
			_build()
		else:
			UIKit.toast(self, "Chưa khởi hành được.")
	, _crew.is_empty()))
	return panel


func _compare(mine: int, need: int, mine_title: String, need_title: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(HakiUI.stat_value("power", "%s %s" % [mine_title, HakiUI.number(mine)], 14, HakiUI.GREEN if mine >= need else HakiUI.RED))
	row.add_child(HakiUI.text("%s %s" % [need_title, HakiUI.number(need)], 14, HakiUI.CREAM))
	return row


# --- Bản đồ -----------------------------------------------------------------

func _map() -> Control:
	var run := GameState.log_run
	var frame := HakiUI.inset(4.0, Color(0.06, 0.12, 0.18, 0.82))
	var map := _Route.new()
	map.run = run
	frame.add_child(map)
	var step_now := int(run["step"])
	var done: bool = run["status"] == "won"
	if _look.x < step_now or _look.x > step_now + 1:
		_look = Vector2i(step_now, 0)
	# Đã bước vào một ô hoặc đang có trận dở: bản đồ luôn chỉ đúng ô đó.
	var fixed := int(run["fight"]["option"]) if not run["fight"].is_empty() else int(run["option"])
	if fixed >= 0:
		_look = Vector2i(step_now, fixed)
	for step in range(LogPoseData.STEPS.size()):
		var kinds: Array = LogPoseData.STEPS[step]["options"]
		for option in range(kinds.size()):
			var data: Dictionary = LogPoseData.NODES[kinds[option]]
			var passed := step < step_now or done
			var taken: bool = step < run["path"].size() and int(run["path"][step]) == option
			var locked_out: bool = step == step_now and int(run["option"]) >= 0 and int(run["option"]) != option
			var button := Button.new()
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var ring := Color("ffd45e") if step == step_now and not done else (Color("6fd08c") if taken else Color("8a6a3d"))
			var skin := UIKit.style(Color("4a2a14") if not taken else Color("25482f"), 26, ring, 3, 4.0)
			for state in ["normal", "hover", "pressed"]:
				button.add_theme_stylebox_override(state, skin)
			button.tooltip_text = String(data["name"])
			button.modulate = Color(0.45, 0.45, 0.45) if (passed and not taken) or locked_out else (Color.WHITE if step <= step_now + 1 or taken else Color(0.78, 0.78, 0.78))
			var icon := HakiUI.picture(String(data["icon"]), Vector2.ZERO)
			button.add_child(icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
			if _look == Vector2i(step, option) and not done:
				HakiUI.select_glow(button)
			button.pressed.connect(_look_at.bind(step, option))
			map.add_child(button)
			var at := _Route.point(step, option)
			button.anchor_left = at.x
			button.anchor_right = at.x
			button.anchor_top = at.y
			button.anchor_bottom = at.y
			button.offset_left = -25
			button.offset_right = 25
			button.offset_top = -25
			button.offset_bottom = 25
	return frame


func _look_at(step: int, option: int) -> void:
	var run := GameState.log_run
	if run["status"] != "map" or not run["offer"].is_empty() or not run["fight"].is_empty() or int(run["option"]) >= 0:
		return
	if step < int(run["step"]):
		return
	if step > int(run["step"]) + 1:
		UIKit.toast(self, "%s. Tới gần hơn mới thấy rõ đội hình địch." % LogPoseData.NODES[LogPoseData.STEPS[step]["options"][option]]["name"])
		return
	_look = Vector2i(step, option)
	_build()


## Đường nối các chặng; đoạn đã đi tô vàng.
class _Route extends Control:
	var run: Dictionary = {}

	## Vị trí của một ô theo tỉ lệ khung.
	static func point(step: int, option: int) -> Vector2:
		var count: int = LogPoseData.STEPS[step]["options"].size()
		return Vector2((float(step) + 0.5) / LogPoseData.STEPS.size(), 0.5 if count == 1 else (0.25 if option == 0 else 0.75))

	func _draw() -> void:
		var path: Array = run.get("path", [])
		for step in range(LogPoseData.STEPS.size() - 1):
			for from in range(LogPoseData.STEPS[step]["options"].size()):
				for to in range(LogPoseData.STEPS[step + 1]["options"].size()):
					var walked: bool = step + 1 < path.size() and int(path[step]) == from and int(path[step + 1]) == to
					draw_line(point(step, from) * size, point(step + 1, to) * size, Color("ffd45e") if walked else Color(1, 1, 1, 0.22), 4.0 if walked else 2.0, true)


# --- Thủy thủ đoàn và đội ra trận ------------------------------------------

func _add_hp(card: Control, id: String) -> void:
	var hp := float(GameState.log_run["hp"].get(id, 0.0))
	var back := ColorRect.new()
	back.color = Color(0.1, 0.05, 0.03, 0.95)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	back.offset_left = 12
	back.offset_right = -12
	back.offset_top = -14
	back.offset_bottom = -5
	var fill := ColorRect.new()
	fill.color = Color("63d96b") if hp > 0.5 else (Color("ffc33d") if hp > 0.25 else Color("f0533f"))
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.anchor_right = hp
	card.tooltip_text = "%s · %s · HP %d%%" % [GameData.char_name(id), GameData.battle_role_name(id), ceili(hp * 100.0)]


func _crew_rail() -> Control:
	var run := GameState.log_run
	var parts := HeroCard.rail()
	_scroller = parts[0]
	var ids: Array = run["hp"].keys()
	ids.sort_custom(func(a, b): return (float(run["hp"][a]) > 0.0) and not (float(run["hp"][b]) > 0.0))
	for id in ids:
		var alive := float(run["hp"][id]) > 0.0
		var card := HeroCard.portrait(String(id), 92, alive and run["team"].has(id))
		card.drag_enabled = alive
		_add_hp(card, String(id))
		if not alive:
			card.modulate = Color(0.55, 0.45, 0.45)
			var label := HakiUI.text("GỤC", 18, HakiUI.RED, HORIZONTAL_ALIGNMENT_CENTER)
			card.add_child(label)
			label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			card.pressed.connect(_assign.bind(_slot, String(id)))
		parts[1].add_child(card)
	_scroller.set_deferred("scroll_vertical", _scroll)
	return _scroller


func _field() -> Control:
	var run := GameState.log_run
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var heads := HBoxContainer.new()
	column.add_child(heads)
	for title in ["HÀNG SAU", "HÀNG TRƯỚC"]:
		var label := HakiUI.text(title, 15, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heads.add_child(label)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	for row in range(3):
		for slot in [row, row + 3]:
			var id := String(run["team"][slot])
			var card := HeroCard.place(slot, id, slot == _slot, "", 62.0)
			if id != "":
				_add_hp(card, id)
			card.pressed.connect(func():
				_slot = slot
				_build()
			)
			card.dropped.connect(_assign)
			grid.add_child(card)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 5)
	column.add_child(foot)
	for i in range(LogPoseData.RELIC_MAX):
		var held: Array = run["relics"]
		if i < held.size():
			var relic: Dictionary = LogPoseData.RELICS[held[i]]
			var icon := HakiUI.item_icon(String(relic["icon"]), "orange", 44)
			icon.mouse_filter = Control.MOUSE_FILTER_PASS
			icon.tooltip_text = "%s\n%s" % [relic["name"], relic["text"]]
			foot.add_child(icon)
		else:
			var empty := HakiUI.panel("card_empty")
			empty.custom_minimum_size = Vector2(44, 44)
			empty.tooltip_text = "Ô cổ vật trống"
			foot.add_child(empty)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	var busy: bool = run["status"] != "map" or not run["fight"].is_empty()
	var remove := HakiUI.button("BỎ Ô", "red", Vector2(72, 44), 13)
	remove.disabled = busy or String(run["team"][_slot]) == ""
	remove.pressed.connect(_assign.bind(_slot, ""))
	foot.add_child(remove)
	var quick := HakiUI.button("XẾP NHANH", "green", Vector2(106, 44), 13)
	quick.disabled = busy
	quick.tooltip_text = "Chọn sáu người mạnh và còn nhiều máu nhất"
	quick.pressed.connect(func():
		var ids := LogPoseRun.alive_ids(run)
		var worth := {}
		for id in ids:
			worth[id] = GameState.calcCharacterCP(String(id)) * (0.35 + float(run["hp"][id]))
		ids.sort_custom(func(a, b): return worth[a] > worth[b])
		LogPoseRun.set_team(run, LogPoseRun.formation(ids.slice(0, GameData.TEAM_SIZE_MAX)))
		GameState.save_game()
		_build()
	)
	foot.add_child(quick)
	return column


func _assign(slot: int, id: String) -> void:
	var run := GameState.log_run
	if run.is_empty() or not run["fight"].is_empty() or run["status"] == "won":
		return
	var slots: Array = run["team"].duplicate()
	var previous := slots.find(id) if id != "" else -1
	if previous >= 0:
		slots[previous] = slots[slot]
	slots[slot] = id
	LogPoseRun.set_team(run, slots)
	var next: int = run["team"].find("")
	_slot = next if id != "" and previous < 0 and next >= 0 else slot
	GameState.save_game()
	_build()


# --- Bảng bên phải ----------------------------------------------------------

func _detail() -> Control:
	var run := GameState.log_run
	var panel := HakiUI.panel("wood_panel")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	if _ending:
		_show_end(column)
	elif run["status"] == "won":
		_show_won(column, run)
	elif run["status"] == "lost":
		_show_lost(column, run)
	elif not run["offer"].is_empty():
		_show_offer(column, run)
	elif _reviving.is_valid():
		_show_revive(column, run)
	elif not run["fight"].is_empty():
		_show_node(column, run, int(run["step"]), int(run["fight"]["option"]), true)
	elif int(run["option"]) >= 0:
		match String(LogPoseRun.options(run)[int(run["option"])]):
			"rest": _show_rest(column, run)
			"shop": _show_shop(column, run)
			"event": _show_event(column, run)
	else:
		_show_node(column, run, _look.x, _look.y, false)
	return panel


func _show_node(column: VBoxContainer, run: Dictionary, step: int, option: int, resume: bool) -> void:
	var node := LogPoseRun.node(run, option, step)
	var kind := String(node["kind"])
	var data: Dictionary = LogPoseData.NODES[kind]
	var here := step == int(run["step"])
	var title := String(data["name"])
	if LogPoseData.is_battle(kind):
		title = "TRẬN %d · %s" % [LogPoseData.battle_number(step), title]
	column.add_child(HakiUI.text(title, 20, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped("Trận đang dở. Vào lại là đúng trận này, với đội hình đã chọn." if resume else String(data["about"]), 14, HakiUI.CREAM))
	if LogPoseData.is_battle(kind):
		column.add_child(HakiUI.enemy_row(node["enemies"], 66))
		if String(node["weather"]) != "":
			var weather: Dictionary = BattleRules.WEATHERS[String(node["weather"])]
			column.add_child(HakiUI.wrapped("%s: %s" % [weather["name"], weather["description"]], 13, HakiUI.CREAM))
		if String(node["boss_rule"]) != "":
			var rule: Dictionary = BattleRules.BOSS_RULES[String(node["boss_rule"])]
			column.add_child(HakiUI.wrapped("%s: %s" % [rule["name"], rule["description"]], 13, HakiUI.RED))
		column.add_child(_space())
		var need := GameState._enemy_team_cp(node["enemies"], float(node["scale"]))
		column.add_child(_compare(GameState.calcTeamCP(run["team"]), need, "Đội bạn", "Địch"))
		if int(data["coins"]) > 0:
			column.add_child(HakiUI.text("Thắng nhận %d xu viễn chinh%s" % [int(data["coins"]), " và 1 cổ vật" if bool(data.get("relic", false)) else ""], 14, HakiUI.GREEN))
	else:
		column.add_child(_space())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	if not resume:
		buttons.add_child(_wide("BỎ CHUYẾN", "red", func():
			_ending = true
			_build()
		))
	if not here:
		buttons.add_child(_wide("CHƯA TỚI", "orange", func(): pass, true))
	elif LogPoseData.is_battle(kind):
		var empty: bool = run["team"].all(func(id): return String(id) == "") and not resume
		buttons.add_child(_wide("VÀO LẠI TRẬN" if resume else "CHIẾN ĐẤU", "orange", func(): GameState.begin_log_battle(option), empty))
	else:
		buttons.add_child(_wide("ĐI LỐI NÀY", "orange", func():
			LogPoseRun.enter(run, option)
			_commit()
		))


func _show_rest(column: VBoxContainer, run: Dictionary) -> void:
	column.add_child(HakiUI.text("TRẠM NGHỈ", 20, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped("Lửa trại đã nhóm. Chỉ đủ thời gian cho một việc.", 14, HakiUI.CREAM))
	column.add_child(_space())
	column.add_child(_wide("Nghỉ ngơi: cả đoàn hồi %d%% HP" % roundi(LogPoseData.REST_HEAL * 100), "green", func():
		LogPoseRun.rest(run, "heal")
		_commit()
	))
	var fallen := LogPoseRun.fallen_ids(run)
	column.add_child(_wide("Cấp cứu: hồi sinh 1 người với %d%% HP" % roundi(LogPoseData.REST_REVIVE * 100) if not fallen.is_empty() else "Cấp cứu: chưa ai gục", "blue", _ask_revive.bind(func(id): LogPoseRun.rest(run, "revive", id)), fallen.is_empty()))
	column.add_child(_wide("Lục tìm quanh đảo: chọn 1 cổ vật", "purple", func():
		LogPoseRun.rest(run, "relic")
		_commit()
	))


func _show_shop(column: VBoxContainer, run: Dictionary) -> void:
	column.add_child(HakiUI.text("THƯƠNG NHÂN", 20, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped("Mỗi món chỉ bán một lần. Bạn có %d xu viễn chinh." % int(run["coins"]), 14, HakiUI.CREAM))
	column.add_child(_space())
	var fallen := LogPoseRun.fallen_ids(run)
	for item in LogPoseData.SHOP:
		var data: Dictionary = LogPoseData.SHOP[item]
		var sold: bool = run["bought"].has(item)
		var action := func():
			LogPoseRun.buy(run, item)
			_commit()
		if item == "revive":
			action = _ask_revive.bind(func(id): LogPoseRun.buy(run, "revive", id))
		column.add_child(_wide("%s · %s" % [data["text"], "đã mua" if sold else "%d xu" % int(data["cost"])], "green", action, sold or int(run["coins"]) < int(data["cost"]) or (item == "revive" and fallen.is_empty())))
	column.add_child(_wide("LÊN ĐƯỜNG", "orange", func():
		LogPoseRun.leave_shop(run)
		_commit()
	))


func _show_event(column: VBoxContainer, run: Dictionary) -> void:
	var event := LogPoseRun.event(run)
	column.add_child(HakiUI.text(String(event["name"]), 20, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped(String(event["text"]), 15, HakiUI.CREAM))
	column.add_child(_space())
	for index in range(event["choices"].size()):
		var choice: Dictionary = event["choices"][index]
		var problem := LogPoseRun.event_problem(run, choice)
		var action := _choose.bind(index, "")
		if choice.has("revive"):
			action = _ask_revive.bind(func(id): _choose(index, id))
		var button := _wide(String(choice["text"]) + (" (%s)" % problem.to_lower() if problem != "" else ""), "green" if index == 0 else "blue", action, problem != "")
		button.add_theme_font_size_override("font_size", 14)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 52
		column.add_child(button)


func _choose(index: int, id: String) -> void:
	var message := LogPoseRun.choose_event(GameState.log_run, index, id)
	_commit()
	if message != "":
		UIKit.toast(self, message)


func _ask_revive(action: Callable) -> void:
	_reviving = action
	_build()


func _show_revive(column: VBoxContainer, run: Dictionary) -> void:
	column.add_child(HakiUI.text("HỒI SINH AI?", 20, HakiUI.GOLD))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	column.add_child(flow)
	for id in LogPoseRun.fallen_ids(run):
		var card := HeroCard.portrait(String(id), 84)
		card.drag_enabled = false
		card.pressed.connect(func():
			_reviving.call(String(id))
			_commit()
		)
		flow.add_child(card)
	column.add_child(_space())
	column.add_child(_wide("QUAY LẠI", "red", func():
		_reviving = Callable()
		_build()
	))


func _relic_button(id: String, tone: Color, action: Callable) -> Button:
	var relic: Dictionary = LogPoseData.RELICS[id]
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0, 62)
	button.add_theme_stylebox_override("normal", UIKit.style(tone, 8, Color("7a4a22"), 2, 6.0, 3))
	for state in ["hover", "pressed"]:
		button.add_theme_stylebox_override(state, UIKit.style(Color("ffe9b8"), 8, HakiUI.GOLD, 3, 6.0, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	row.add_child(HakiUI.item_icon(String(relic["icon"]), "orange", 52))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(HakiUI.text(String(relic["name"]), 16, HakiUI.INK))
	words.add_child(HakiUI.wrapped(String(relic["text"]), 13, HakiUI.INK_SOFT))
	UIKit.ignore_mouse(row)
	button.pressed.connect(action)
	return button


func _show_offer(column: VBoxContainer, run: Dictionary) -> void:
	var full: bool = run["relics"].size() >= LogPoseData.RELIC_MAX
	if _replacing != "":
		column.add_child(HakiUI.text("ĐỔI LẤY MÓN NÀO?", 19, HakiUI.GOLD))
		var list := ScrollContainer.new()
		list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(list)
		var items := VBoxContainer.new()
		items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(items)
		for id in run["relics"]:
			items.add_child(_relic_button(String(id), Color("d9a566"), func():
				LogPoseRun.take_relic(run, _replacing, String(id))
				_commit()
			))
		column.add_child(_wide("QUAY LẠI", "red", func():
			_replacing = ""
			_build()
		))
		return
	column.add_child(HakiUI.text("CHỌN 1 CỔ VẬT", 20, HakiUI.GOLD))
	if full:
		column.add_child(HakiUI.wrapped("Túi đã đủ %d món, nhận món mới thì phải bỏ một món cũ." % LogPoseData.RELIC_MAX, 13, HakiUI.CREAM))
	for id in run["offer"]:
		column.add_child(_relic_button(String(id), Color("f0c98a"), func():
			if full:
				_replacing = String(id)
				_build()
			else:
				LogPoseRun.take_relic(run, String(id))
				_commit()
		))
	column.add_child(_space())
	column.add_child(_wide("BỎ QUA, NHẬN %d XU" % LogPoseData.SKIP_RELIC_COINS, "blue", func():
		LogPoseRun.skip_relic(run)
		_commit()
	))


func _show_lost(column: VBoxContainer, run: Dictionary) -> void:
	column.add_child(HakiUI.text("ĐOÀN THUYỀN TAN TÁC", 20, HakiUI.RED))
	column.add_child(HakiUI.wrapped("Thua ở trận %d. Phần thưởng của %d trận đã thắng vẫn là của bạn." % [LogPoseData.battle_number(int(run["step"])), int(run["wins"])], 14, HakiUI.CREAM))
	column.add_child(_space())
	column.add_child(_wide("TÁI CHIẾN TRẬN NÀY (còn %d)" % int(run["retry"]), "green", func():
		LogPoseRun.use_retry(run)
		_commit()
	, not LogPoseRun.can_retry(run)))
	column.add_child(HakiUI.wrapped("Máu trở về như trước trận thua, được đổi đội hình.", 13, HakiUI.MUTED))
	column.add_child(_wide("QUAY VỀ MỐC SAU BOSS PHỤ" if LogPoseRun.can_return(run) else "CHƯA CÓ MỐC QUAY LẠI", "blue", func():
		GameState.return_log_checkpoint()
		_commit()
	, not LogPoseRun.can_return(run)))
	column.add_child(HakiUI.wrapped("Dùng được một lần. Trận đã nhận thưởng không trả thưởng lần nữa.", 13, HakiUI.MUTED))
	column.add_child(_wide("KẾT THÚC CHUYẾN", "red", _finish))


func _show_won(column: VBoxContainer, run: Dictionary) -> void:
	column.add_child(HakiUI.text("CẬP BẾN!", 24, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped("Cả đoàn đã vượt %d trận của cấp %s. Kim Log Pose lại bắt đầu quay về một hòn đảo mới." % [LogPoseData.BATTLES, LogPoseData.tier(int(run["tier"]))["name"]], 15, HakiUI.CREAM))
	var alive := LogPoseRun.alive_ids(run)
	column.add_child(HakiUI.text("Người trở về: %d / %d" % [alive.size(), run["hp"].size()], 16, HakiUI.GREEN))
	var flow := HFlowContainer.new()
	column.add_child(flow)
	for id in alive:
		flow.add_child(HakiUI.face(String(id), 60, false))
	column.add_child(_space())
	column.add_child(_wide("VỀ CẢNG", "orange", _finish))


func _show_end(column: VBoxContainer) -> void:
	column.add_child(HakiUI.text("BỎ CHUYẾN NÀY?", 20, HakiUI.RED))
	column.add_child(HakiUI.wrapped("Cổ vật và xu viễn chinh sẽ mất. Phần thưởng các trận đã thắng vẫn giữ. Lượt có thưởng của tuần không được hoàn lại.", 15, HakiUI.CREAM))
	column.add_child(_space())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	buttons.add_child(_wide("ĐI TIẾP", "green", func():
		_ending = false
		_build()
	))
	buttons.add_child(_wide("BỎ CHUYẾN", "red", _finish))


func _finish() -> void:
	GameState.end_log_run()
	_ending = false
	_scroll = 0
	_ready()
