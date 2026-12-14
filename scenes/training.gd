extends Control
## Chọn nhân vật vào bãi huấn luyện (1–6 nhân vật, không trùng, không cần sở hữu).

var _selected: Array[String] = []
var _grid: GridContainer
var _selection_label: Label
var _start_button: Button


func _ready() -> void:
	var content := HakiUI.titled_screen(self, "HUẤN LUYỆN", [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	content.add_child(root)

	root.add_child(HakiUI.text("Chọn từ 1 đến 6 nhân vật để thử kỹ năng với 6 hình nộm. Nhân vật chưa sở hữu vẫn chọn được; không thể chọn trùng.", 14, HakiUI.CREAM))

	var board := HakiUI.panel("wood_panel")
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(board)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 8)
	scroll.add_child(margin)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	margin.add_child(_grid)

	root.add_child(_footer())
	_refresh()


func _footer() -> Control:
	var bar := HakiUI.inset(10.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)

	_selection_label = HakiUI.wrapped("", 14, HakiUI.GOLD)
	row.add_child(_selection_label)

	var clear_button := HakiUI.button("BỎ CHỌN HẾT", "grey", Vector2(150, 44), 14)
	clear_button.pressed.connect(_clear_selection)
	row.add_child(clear_button)

	_start_button = HakiUI.button("VÀO HUẤN LUYỆN", "orange", Vector2(220, 46), 16)
	_start_button.pressed.connect(_start_training)
	row.add_child(_start_button)
	return bar


func _refresh() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for id in GameData.sorted_ids():
		_grid.add_child(_make_character_card(String(id)))
	var names: Array[String] = []
	for id in _selected:
		names.append(GameData.char_name(id))
	_selection_label.text = "Đội thử nghiệm %d/6: %s" % [_selected.size(), " · ".join(names) if not names.is_empty() else "chưa chọn nhân vật"]
	_start_button.disabled = _selected.is_empty()
	_start_button.text = "VÀO HUẤN LUYỆN · %d/6" % _selected.size()


func _make_character_card(id: String) -> Button:
	var selected := _selected.has(id)
	var card := Button.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 154)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("normal", HakiUI.box("card"))
	card.add_theme_stylebox_override("hover", HakiUI.box("card", Color(1.15, 1.15, 1.15)))
	card.add_theme_stylebox_override("pressed", HakiUI.box("card", Color(0.88, 0.88, 0.88)))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 8
	content.offset_right = -8
	content.offset_top = 6
	content.offset_bottom = -8
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 2)
	card.add_child(content)

	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(UIKit.tier_badge(GameData.char_tier(id), 12))
	content.add_child(line)

	var view_holder := CenterContainer.new()
	view_holder.add_child(UIKit.character_view(id, 92.0, Vector2(126, 92)))
	content.add_child(view_holder)

	var name_lbl := HakiUI.wrapped(("✓ " if selected else "") + GameData.char_name(id), 13, HakiUI.GREEN if selected else HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(name_lbl)

	UIKit.ignore_mouse(content)
	if selected:
		HakiUI.select_glow(card)
	card.pressed.connect(_toggle_character.bind(id))
	return card


func _clear_selection() -> void:
	_selected.clear()
	_refresh()


func _toggle_character(id: String) -> void:
	if _selected.has(id):
		_selected.erase(id)
	elif _selected.size() < GameData.TEAM_SIZE_MAX:
		_selected.append(id)
	else:
		UIKit.toast(self, "Đội huấn luyện tối đa 6 nhân vật.")
	_refresh()


func _start_training() -> void:
	if not GameState.begin_training_battle(_selected):
		UIKit.toast(self, "Chọn ít nhất một nhân vật, tối đa 6 và không trùng nhau.")
