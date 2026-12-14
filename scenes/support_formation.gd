extends Control
## Cổ vũ: 6 ô 2 x 3, mỗi ô truyền một chỉ số của người đứng trong đó cho cả đội chính.

const GUIDE_UI := preload("res://scripts/ui/guide_ui.gd")
const STAT_NAMES := {"hp": "HP", "atk": "ATK", "mag": "MAG", "def": "DEF"}

var _selected_slot := 0
var _scroll := 0
var _rail: ScrollContainer


func _ready() -> void:
	_build()


func _build() -> void:
	if is_instance_valid(_rail):
		_scroll = _rail.scroll_vertical
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tabs := [
		{"text": "BỐ TRẬN", "active": false, "action": func(): SceneManager.change_scene(GameData.SCENE_FORMATION)},
		{"text": "CỔ VŨ", "active": true, "action": Callable()},
	]
	var content := HakiUI.screen(self, tabs, [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	var rate_pct := String.num(GameData.SUPPORT_STAT_RATE * 100.0, 1).trim_suffix(".0")
	GUIDE_UI.add_help_button(self, "LUẬT ĐỘI CỔ VŨ", [
		"Đội cổ vũ có %d ô. Mỗi ô truyền %s%% chỉ số tương ứng của nhân vật đứng trong ô cho toàn bộ đội chính." % [GameData.SUPPORT_SLOT_STATS.size(), rate_pct],
		"Nhân vật đang đứng trong đội hình chiến đấu chính không thể đồng thời đứng ở ô cổ vũ.",
		"Chỉ số cổ vũ được cộng thêm trực tiếp sau các hệ số phần trăm, tăng lực chiến cho cả đội.",
	], Vector2(348, 12))
	HakiUI.anchor(content, _roster(), 0.0, 0.0, 0.118, 1.0)
	HakiUI.anchor(content, _field(), 0.15, 0.0, 0.655, 1.0)
	HakiUI.anchor(content, _detail(), 0.67, 0.0, 1.0, 1.0)


func _at(slot: int) -> String:
	return String(GameState.support_team[slot]) if slot < GameState.support_team.size() else ""


func _stat(slot: int) -> String:
	return String(GameData.SUPPORT_SLOT_STATS[slot])


func _amount(id: String, stat: String) -> int:
	return roundi(GameState.character_primary_stat(id, stat) * GameData.SUPPORT_STAT_RATE)


func _roster() -> Control:
	var parts := HeroCard.rail()
	_rail = parts[0]
	# Xếp theo chỉ số mà ô đang chọn cần, để người hợp nhất nằm trên đầu.
	var stat := _stat(_selected_slot)
	var ids: Array = GameState.owned.keys().filter(func(id): return not GameState.team.has(id))
	ids.sort_custom(func(a, b): return _amount(String(a), stat) > _amount(String(b), stat))
	for id in ids:
		var card := HeroCard.portrait(String(id), 94, GameState.support_team.has(id))
		card.pressed.connect(_assign.bind(_selected_slot, String(id)))
		parts[1].add_child(card)
	if ids.is_empty():
		parts[1].add_child(HakiUI.wrapped("Mọi người đều đang ra trận", 13, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_rail.set_deferred("scroll_vertical", _scroll)
	return _rail


func _field() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for slot in range(GameData.SUPPORT_SLOT_STATS.size()):
		var id := _at(slot)
		var card := HeroCard.place(slot, id, slot == _selected_slot, _stat(slot), 118.0)
		card.pressed.connect(func():
			_selected_slot = slot
			_scroll = 0
			_rail = null
			_build()
		)
		card.dropped.connect(_assign)
		var gain := HakiUI.text("+%s" % HakiUI.number(_amount(id, _stat(slot))) if id != "" else STAT_NAMES[_stat(slot)], 14, HakiUI.GREEN if id != "" else HakiUI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		card.add_child(gain)
		gain.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		gain.offset_top = -38
		gain.offset_bottom = -12
		gain.offset_right = -46
		grid.add_child(card)
	var head := HBoxContainer.new()
	column.add_child(head)
	var count := HakiUI.text("Đang cổ vũ: %d / 6" % GameState.support_team.filter(func(id): return String(id) != "").size(), 16)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(count)
	var quick := HakiUI.button("XẾP NHANH", "green", Vector2(126, 40), 14)
	quick.pressed.connect(_quick_fill)
	head.add_child(quick)
	var totals := HBoxContainer.new()
	totals.add_theme_constant_override("separation", 22)
	column.add_child(totals)
	var bonus: Dictionary = GameState.support_team_bonus()
	for stat in ["hp", "atk", "mag", "def"]:
		totals.add_child(HakiUI.stat_value(stat, "+%s" % HakiUI.number(int(bonus[stat])), 16))
	return column


func _detail() -> Control:
	var panel := HakiUI.panel("wood_panel")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var id := _at(_selected_slot)
	var stat := _stat(_selected_slot)
	if id != "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		column.add_child(row)
		var stats := VBoxContainer.new()
		stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(stats)
		for key in ["hp", "atk", "mag", "def"]:
			stats.add_child(HakiUI.stat_value(key, HakiUI.number(roundi(GameState.character_primary_stat(id, key))), 14, HakiUI.GOLD if key == stat else HakiUI.CREAM))
		row.add_child(HakiUI.hero_paper(id))
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 8)
		column.add_child(buttons)
		var profile := HakiUI.button("HỒ SƠ", "green", Vector2(0, 42), 14)
		profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		profile.pressed.connect(func():
			GameState.selected_character = id
			SceneManager.change_scene(GameData.SCENE_CHARACTER)
		)
		buttons.add_child(profile)
		var leave := HakiUI.button("RỜI Ô", "red", Vector2(0, 42), 14)
		leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		leave.pressed.connect(func(): _assign(_selected_slot, ""))
		buttons.add_child(leave)
	else:
		var note := HakiUI.wrapped("Ô này truyền %s.\nBấm hoặc kéo một nhân vật từ cột bên trái vào đây." % STAT_NAMES[stat], 16, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		note.custom_minimum_size.y = 200
		column.add_child(note)
	column.add_child(HakiUI.text("CÁCH CỔ VŨ", 18, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(HakiUI.wrapped("Mỗi người truyền %d%% một chỉ số cho từng thành viên đội chính. Biểu tượng ở góc ô cho biết ô đó truyền chỉ số nào." % roundi(GameData.SUPPORT_STAT_RATE * 100.0), 14, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(HakiUI.wrapped("Người đang ra trận không cổ vũ được. Thuyền viên trên tàu vẫn cổ vũ được.", 14, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return panel


func _assign(slot: int, id: String) -> void:
	if not GameState.set_support_slot(slot, id):
		UIKit.toast(self, "Nhân vật này đang ra trận nên không cổ vũ được.")
		return
	_selected_slot = slot
	_build()


## Lần lượt mỗi ô nhận người còn rảnh có chỉ số của ô đó cao nhất.
func _quick_fill() -> void:
	var free: Array = GameState.owned.keys().filter(func(id): return not GameState.team.has(id))
	for slot in range(GameData.SUPPORT_SLOT_STATS.size()):
		if free.is_empty():
			break
		var stat := _stat(slot)
		var best := String(free[0])
		for id in free:
			if _amount(String(id), stat) > _amount(best, stat):
				best = String(id)
		free.erase(best)
		GameState.set_support_slot(slot, best)
	_build()
