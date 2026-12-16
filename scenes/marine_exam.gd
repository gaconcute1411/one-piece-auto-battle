extends Control
## Kỳ thi Hải quân: chọn đề, xếp đội đúng luật (mượn tối đa 2 người), chọn cấp rồi thi.
## Mọi nhân vật dùng chỉ số gốc. Số liệu: ExamData.

const GUIDE_UI := preload("res://scripts/ui/guide_ui.gd")

var _exam_id := ""
var _slot := 0
var _editing := false
var _scroll := 0
var _rail: ScrollContainer


func _ready() -> void:
	_exam_id = String(GameState.pending_battle.get("exam_id", ""))
	if ExamData.exam(_exam_id).is_empty():
		_exam_id = String(GameState.weekly_exam_ids()[0])
	_build()


func _build() -> void:
	if is_instance_valid(_rail):
		_scroll = _rail.scroll_vertical
	_rail = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var medals := HakiUI.counter("res://assets/items/huy_chuong_hai_quan.png", "%d/%d" % [GameState.total_exam_medals(), ExamData.EXAMS.size() * ExamData.MAX_TIER], 110)
	var content := HakiUI.titled_screen(self, "KỲ THI HẢI QUÂN", [medals, HakiUI.coin_counter(), HakiUI.beri_counter()], func(): GameState.open_activities("activities"))
	GUIDE_UI.add_help_button(self, "LUẬT KỲ THI HẢI QUÂN", [
		"Gồm %d đề thi, mỗi đề có %d cấp độ (%s / %s / %s)." % [ExamData.EXAMS.size(), ExamData.MAX_TIER, ExamData.TIERS[0]["name"], ExamData.TIERS[1]["name"], ExamData.TIERS[2]["name"]],
		"Mọi nhân vật đều dùng chỉ số gốc (không tính cấp, sao, trang bị) nên thắng thua phụ thuộc vào cách xếp đội đúng luật đề.",
		"Được mượn tối đa %d nhân vật chưa sở hữu để hoàn thiện đội hình theo yêu cầu đề." % ExamData.MAX_LOANS,
		"Mỗi tuần có %d đề tuần thưởng thêm xu và Beri khi vượt từng cấp." % ExamData.WEEKLY_EXAMS,
	])
	if _editing:
		HakiUI.anchor(content, _roster(), 0.0, 0.0, 0.118, 1.0)
		HakiUI.anchor(content, _field(), 0.15, 0.0, 0.56, 1.0)
	else:
		HakiUI.anchor(content, _exam_list(), 0.15, 0.0, 0.56, 1.0)
		HakiUI.anchor(content, _week_note(), 0.0, 0.0, 0.122, 1.0)
	HakiUI.anchor(content, _detail(), 0.575, 0.0, 1.0, 1.0)


func _week_note() -> Control:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.add_child(HakiUI.picture("res://assets/items/huy_chuong_hai_quan.png", Vector2(96, 96)))
	column.add_child(HakiUI.wrapped("Đề của tuần trả thưởng thêm mỗi tuần", 14, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(HakiUI.wrapped("Đổi đề sau %d ngày" % GameState.exam_days_left(), 15, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	return column


func _exam_list() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var weekly := GameState.weekly_exam_ids()
	for entry in ExamData.EXAMS:
		var id := String(entry["id"])
		var is_sel := id == _exam_id
		var is_week := weekly.has(id)
		var medal := GameState.exam_medal(id)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var tint := Color(1.06, 1.04, 0.96) if is_sel else (Color(1.0, 0.97, 0.90) if is_week else Color(0.88, 0.84, 0.78))
		button.add_theme_stylebox_override("normal", HakiUI.box("parchment", tint))
		button.add_theme_stylebox_override("hover", HakiUI.box("parchment", Color(1.08, 1.06, 1.0)))
		button.add_theme_stylebox_override("pressed", HakiUI.box("parchment", Color(0.92, 0.90, 0.85)))
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

		# Dấu mộc Hải Quân mờ ở góc phải dưới tờ đề thi
		var seal := HakiUI.picture("res://assets/items/huy_chuong_hai_quan.png", Vector2(54, 54))
		seal.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		seal.offset_left = -62
		seal.offset_top = -60
		seal.offset_right = -8
		seal.offset_bottom = -6
		seal.modulate = Color(1.0, 0.92, 0.72, 0.34 if is_week else 0.20)
		button.add_child(seal)

		var column := VBoxContainer.new()
		button.add_child(column)
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		column.offset_left = 14
		column.offset_right = -14
		column.offset_top = 10
		column.offset_bottom = -10
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 4)

		# Nhãn phân biệt Đề tuần (đỏ nổi bật) và Đề luyện tập (nâu nhẹ)
		var paid := GameState.exam_week_tier(id)
		var tag_wrap := CenterContainer.new()
		var tag_bg := Color("8c2218") if is_week else Color(0.32, 0.22, 0.14, 0.75)
		var tag_border := Color("ffd466") if is_week else Color("8a6844")
		var tag_pill := PanelContainer.new()
		var ps := UIKit.style(tag_bg, 6, tag_border, 1, 3.0)
		ps.content_margin_left = 8.0
		ps.content_margin_right = 8.0
		tag_pill.add_theme_stylebox_override("panel", ps)
		tag_pill.add_child(HakiUI.text("★ ĐỀ TUẦN · %d/3" % paid if is_week else "LUYỆN TẬP", 12, HakiUI.GOLD if is_week else HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
		tag_wrap.add_child(tag_pill)
		column.add_child(tag_wrap)

		column.add_child(HakiUI.wrapped(String(entry["name"]), 15, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))

		# Hàng sao: sao đạt sáng hẳn, sao chưa đạt tối mờ
		var star_row := HBoxContainer.new()
		star_row.alignment = BoxContainer.ALIGNMENT_CENTER
		star_row.add_theme_constant_override("separation", 4)
		for s in range(ExamData.MAX_TIER):
			var earned := s < medal
			var st := HakiUI.stat_icon("star" if earned else "star_empty", 26.0)
			st.modulate = Color(1.22, 1.15, 0.85, 1.0) if earned else Color(0.42, 0.36, 0.30, 0.55)
			star_row.add_child(st)
		column.add_child(star_row)

		UIKit.ignore_mouse(column)
		if is_sel:
			HakiUI.select_glow(button)
		button.pressed.connect(func():
			_exam_id = id
			_build()
		)
		grid.add_child(button)
	return grid


func _roster() -> Control:
	var parts := HeroCard.rail()
	_rail = parts[0]
	var slots := GameState.exam_team_slots(_exam_id)
	var ids: Array = GameData.sorted_ids()
	var owned: Array = ids.filter(func(id): return GameState.owned.has(String(id)))
	var loans: Array = ids.filter(func(id): return not GameState.owned.has(String(id)))
	for id in owned + loans:
		var card := HeroCard.portrait(String(id), 94, slots.has(String(id)))
		if not GameState.owned.has(String(id)):
			var tag := HakiUI.text("Mượn", 13, Color("8fe3ff"), HORIZONTAL_ALIGNMENT_RIGHT)
			card.add_child(tag)
			tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
			tag.offset_top = 8
			tag.offset_right = -12
		card.pressed.connect(_assign.bind(_slot, String(id)))
		parts[1].add_child(card)
	_rail.set_deferred("scroll_vertical", _scroll)
	return _rail


func _field() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var heads := HBoxContainer.new()
	column.add_child(heads)
	for title in ["HÀNG SAU", "HÀNG TRƯỚC"]:
		var label := HakiUI.text(title, 17, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heads.add_child(label)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	var slots := GameState.exam_team_slots(_exam_id)
	for row in range(3):
		for slot in [row, row + 3]:
			var card := HeroCard.place(slot, String(slots[slot]), slot == _slot, "", 92.0)
			card.pressed.connect(func():
				_slot = slot
				_build()
			)
			card.dropped.connect(_assign)
			grid.add_child(card)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	column.add_child(foot)
	var loans := GameState.exam_loan_count(slots)
	var note := HakiUI.text("Mượn %d / %d người" % [loans, ExamData.MAX_LOANS], 15, HakiUI.CREAM if loans <= ExamData.MAX_LOANS else HakiUI.RED)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(note)
	var remove := HakiUI.button("BỎ Ô NÀY", "red", Vector2(116, 44), 13)
	remove.disabled = String(slots[_slot]) == ""
	remove.pressed.connect(_assign.bind(_slot, ""))
	foot.add_child(remove)
	var done := HakiUI.button("XONG", "green", Vector2(104, 44), 14)
	done.pressed.connect(func():
		_editing = false
		_build()
	)
	foot.add_child(done)
	return column


func _assign(slot: int, id: String) -> void:
	var slots := GameState.exam_team_slots(_exam_id)
	var previous := slots.find(id) if id != "" else -1
	if previous >= 0:
		slots[previous] = slots[slot]
	slots[slot] = id
	if GameState.exam_loan_count(slots) > ExamData.MAX_LOANS:
		UIKit.toast(self, "Chỉ được mượn tối đa %d nhân vật." % ExamData.MAX_LOANS)
		return
	GameState.set_exam_team_slots(_exam_id, slots)
	var next := slots.find("")
	_slot = next if id != "" and previous < 0 and next >= 0 else slot
	_build()


func _detail() -> Control:
	var data := ExamData.exam(_exam_id)
	var panel := HakiUI.panel("wood_panel")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	column.add_child(HakiUI.text(String(data["name"]), 21, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped(String(data["brief"]), 13, HakiUI.CREAM))
	column.add_child(HakiUI.enemy_row(data["enemies"], 64))
	var slots := GameState.exam_team_slots(_exam_id)
	var ids := slots.filter(func(id): return id != "")
	for rule in data["rules"]:
		var ok: bool = not ids.is_empty() and ExamData.rule_met(rule, ids)
		column.add_child(HakiUI.wrapped("Yêu cầu: %s" % ExamData.rule_text(rule), 14, HakiUI.GREEN if ok else HakiUI.RED))
	if String(data["weather"]) != "":
		var weather: Dictionary = BattleRules.WEATHERS[String(data["weather"])]
		column.add_child(HakiUI.wrapped("%s: %s" % [weather["name"], weather["description"]], 13, HakiUI.CREAM))
	column.add_child(HakiUI.wrapped("Hai đội dùng chỉ số gốc, không tính cấp, sao hay trang bị.", 13, HakiUI.MUTED))
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	if not _editing:
		var team := HBoxContainer.new()
		team.add_theme_constant_override("separation", 3)
		column.add_child(team)
		for id in ids:
			team.add_child(HakiUI.face(String(id), 52, false))
		var arrange := HakiUI.button("XẾP ĐỘI", "green", Vector2(104, 44), 14)
		arrange.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		arrange.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arrange.pressed.connect(func():
			_editing = true
			_slot = maxi(0, slots.find(""))
			_build()
		)
		team.add_child(arrange)
	var problem := GameState.exam_team_problem(_exam_id)
	if problem != "":
		column.add_child(HakiUI.wrapped(problem, 14, HakiUI.RED))
	var weekly := GameState.weekly_exam_ids().has(_exam_id)
	for i in range(ExamData.TIERS.size()):
		column.add_child(_tier_row(i + 1, problem == "", weekly))
	return panel


## Một cấp thi: tên, phần thưởng còn nhận được, nút thi.
func _tier_row(tier: int, team_ready: bool, weekly: bool) -> Control:
	var data: Dictionary = ExamData.TIERS[tier - 1]
	var open := GameState.is_exam_tier_unlocked(_exam_id, tier)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var earned := GameState.exam_medal(_exam_id) >= tier
	var star_ic := HakiUI.stat_icon("star" if earned else "star_empty", 24)
	star_ic.modulate = Color(1.22, 1.15, 0.85, 1.0) if earned else Color(0.45, 0.42, 0.38, 0.55)
	row.add_child(star_ic)
	var title := HakiUI.text(String(data["name"]), 15, HakiUI.CREAM)
	title.custom_minimum_size.x = 62
	row.add_child(title)
	var coins := 0
	var beri := 0
	if GameState.exam_medal(_exam_id) < tier:
		coins += int(data["first"]["coins"])
		beri += int(data["first"]["beri"])
	if weekly and GameState.exam_week_tier(_exam_id) < tier:
		coins += int(data["weekly"]["coins"])
		beri += int(data["weekly"]["beri"])
	var reward := HBoxContainer.new()
	reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward.add_theme_constant_override("separation", 4)
	row.add_child(reward)
	if coins > 0:
		reward.add_child(HakiUI.picture("res://assets/currency/coin_vang.png", Vector2(22, 22)))
		reward.add_child(HakiUI.text(HakiUI.number(coins), 13, HakiUI.GOLD))
		reward.add_child(HakiUI.picture("res://assets/currency/beri_bac.png", Vector2(22, 22)))
		reward.add_child(HakiUI.text(HakiUI.number(beri), 13, HakiUI.GOLD))
	else:
		reward.add_child(HakiUI.text("Đã nhận hết", 13, HakiUI.MUTED))
	var go := HakiUI.button("THI" if open else "KHÓA", "orange" if open else "grey", Vector2(90, 44), 14)
	go.disabled = not open or not team_ready
	go.pressed.connect(func(): GameState.begin_exam(_exam_id, tier))
	row.add_child(go)
	return row
