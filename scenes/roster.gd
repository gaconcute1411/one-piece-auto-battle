extends Control
## Temporary hero collection page; portrait card selection opens the character profile.

const GOLD := Color("f4cf82")

var _owned_grid: GridContainer
var _shard_row: HBoxContainer
var _collection_tab: Button
var _shards_tab: Button
var _collection_panel_node: Control
var _shards_panel_node: Control


func _ready() -> void:
	UIKit.add_background(self, 0.38)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	margin.add_child(root)
	root.add_child(_header())
	root.add_child(_tabs())
	_collection_panel_node = _collection_panel()
	_shards_panel_node = _shards_panel()
	root.add_child(_collection_panel_node)
	root.add_child(_shards_panel_node)
	_refresh()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var back := _gold_button("‹ SẢNH", Vector2(116, 42))
	back.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	row.add_child(back)
	var title := UIKit.label("NHÂN VẬT", 27, Color("ffebc4"), HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(CoinBar.new())
	var close := _close_button()
	close.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	row.add_child(close)
	return row


func _tabs() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	_collection_tab = _tab_button("NHÂN VẬT SỞ HỮU", true)
	_collection_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_collection_tab.pressed.connect(_set_roster_tab.bind(false))
	bar.add_child(_collection_tab)
	_shards_tab = _tab_button("ĐỔI MẢNH", false)
	_shards_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shards_tab.pressed.connect(_set_roster_tab.bind(true))
	bar.add_child(_shards_tab)
	return bar


func _collection_panel() -> Control:
	var panel := _wood_panel(Color("382316"), Color("c6964e"))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var heading := HBoxContainer.new()
	var label := UIKit.label("NHÂN VẬT ĐANG SỞ HỮU", 15, GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(label)
	heading.add_child(UIKit.label("%d / %d" % [GameState.owned.size(), GameData.CHARACTERS.size()], 13, UIKit.MUTED_COLOR))
	col.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_owned_grid = GridContainer.new()
	_owned_grid.columns = 4
	_owned_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_owned_grid.add_theme_constant_override("h_separation", 9)
	_owned_grid.add_theme_constant_override("v_separation", 9)
	scroll.add_child(_owned_grid)
	return panel


func _shards_panel() -> Control:
	var panel := _wood_panel(Color("342113"), Color("a77c40"))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var heading := HBoxContainer.new()
	var label := UIKit.label("ĐỔI MẢNH NHÂN VẬT", 14, GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(label)
	heading.add_child(UIKit.label("Đủ mảnh mới đổi được", 12, UIKit.MUTED_COLOR))
	col.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_shard_row = HBoxContainer.new()
	_shard_row.add_theme_constant_override("separation", 7)
	scroll.add_child(_shard_row)
	return panel


func _set_roster_tab(show_shards: bool) -> void:
	_collection_panel_node.visible = not show_shards
	_shards_panel_node.visible = show_shards
	_collection_tab.button_pressed = not show_shards
	_shards_tab.button_pressed = show_shards
	_collection_tab.add_theme_stylebox_override("normal", _tab_style(not show_shards))
	_shards_tab.add_theme_stylebox_override("normal", _tab_style(show_shards))


func _refresh() -> void:
	if _collection_panel_node != null:
		_set_roster_tab(_shards_tab.button_pressed)
	for child in _owned_grid.get_children():
		_owned_grid.remove_child(child)
		child.queue_free()
	for id in GameData.sorted_ids():
		if GameState.owned.has(id):
			_owned_grid.add_child(_owned_card(String(id)))
	for child in _shard_row.get_children():
		_shard_row.remove_child(child)
		child.queue_free()
	for id in GameData.sorted_ids():
		_shard_row.add_child(_shard_card(String(id)))


func _owned_card(id: String) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(216, 342)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.focus_mode = Control.FOCUS_NONE
	var border := UIKit.tier_color(GameData.char_tier(id))
	card.add_theme_stylebox_override("normal", UIKit.style(Color("352216"), 9, border, 2, 4.0))
	card.add_theme_stylebox_override("hover", UIKit.style(Color("51321e"), 9, Color("ffe5ac"), 2, 4.0))
	card.add_theme_stylebox_override("pressed", UIKit.style(Color("28180f"), 9, border, 2, 4.0))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 3
	col.offset_top = 3
	col.offset_right = -3
	col.offset_bottom = -3
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	card.add_child(col)
	col.add_child(_wanted_poster(id, Vector2(204, 296)))
	col.add_child(UIKit.label("%s · ★%d" % [GameData.char_tier(id), GameState.stars_of(id)], 11, Color("d7bd91"), HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label("⚔ %s" % _number(GameState.calcCharacterCP(id)), 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	UIKit.ignore_mouse(col)
	card.pressed.connect(_open_character.bind(id))
	return card


func _shard_card(id: String) -> Control:
	var card := _wood_panel(Color("21160f"), UIKit.tier_color(GameData.char_tier(id)).darkened(0.2))
	card.custom_minimum_size = Vector2(216, 70)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	row.add_child(_portrait(id, Vector2(46, 52)))
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UIKit.label(GameData.char_name(id), 10, Color("fff0d6")))
	var tier: String = GameData.char_tier(id)
	var need: int = int(GameData.CHARACTER_SHARD_COST[tier])
	var have: int = GameState.shards_of(id)
	info.add_child(UIKit.label("%d / %d mảnh" % [have, need], 10, Color("d7bd91")))
	row.add_child(info)
	var exchange := _gold_button("ĐỔI", Vector2(48, 28))
	exchange.add_theme_font_size_override("font_size", 10)
	exchange.disabled = have < need
	exchange.pressed.connect(_exchange_shards.bind(id))
	row.add_child(exchange)
	return card


func _portrait(id: String, size: Vector2) -> TextureRect:
	var face := TextureRect.new()
	face.custom_minimum_size = size
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var path := "res://assets/minifaces/%s.jpg" % id
	if ResourceLoader.exists(path):
		face.texture = load(path)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face


func _wanted_poster(id: String, size: Vector2) -> TextureRect:
	var poster := TextureRect.new()
	poster.custom_minimum_size = size
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var path := "res://assets/wanted_posters/%s.jpg" % id
	if ResourceLoader.exists(path):
		poster.texture = load(path) as Texture2D
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return poster


func _open_character(id: String) -> void:
	GameState.selected_character = id
	SceneManager.change_scene(GameData.SCENE_CHARACTER)


func _exchange_shards(id: String) -> void:
	if not GameState.exchange_character_shards(id):
		UIKit.toast(self, "Chưa đủ mảnh để đổi nhân vật.")
		return
	_refresh()
	UIKit.toast(self, "Đã đổi mảnh lấy %s." % GameData.char_name(id))
	_set_roster_tab(true)


func _wood_panel(bg: Color, border: Color) -> PanelContainer:
	var panel := UIKit.panel(bg, 10, border, 2)
	panel.add_theme_stylebox_override("panel", UIKit.style(bg, 10, border, 2, 8.0))
	return panel


func _gold_button(text: String, size: Vector2) -> Button:
	var button := UIKit.button(text, Color("875a25"), 14, size)
	button.add_theme_stylebox_override("normal", UIKit.style(Color("a67835"), 8, Color("f1cb78"), 2, 5.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("bf914a"), 8, Color("fff0c3"), 2, 5.0))
	button.add_theme_stylebox_override("pressed", UIKit.style(Color("75491f"), 8, Color("e1b85f"), 2, 5.0))
	button.add_theme_color_override("font_color", Color("fff2cf"))
	return button


func _tab_button(text: String, active: bool) -> Button:
	var button := UIKit.button(text, Color("55311d"), 14, Vector2(0, 39))
	button.toggle_mode = true
	button.button_pressed = active
	button.add_theme_stylebox_override("normal", _tab_style(active))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("176eae").lightened(0.12) if active else Color("68452c"), 8, Color("78d6ff") if active else Color("d4a75e"), 2, 5.0))
	return button


func _tab_style(active: bool) -> StyleBoxFlat:
	return UIKit.style(Color("176eae") if active else Color("55311d"), 8, Color("78d6ff") if active else Color("bd8a49"), 2, 5.0)


func _close_button() -> Button:
	var button := UIKit.button("×", Color("a82028"), 26, Vector2(44, 42))
	button.add_theme_stylebox_override("normal", UIKit.style(Color("bd2631"), 22, Color("ffd4a3"), 3, 0.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("e54a44"), 22, Color.WHITE, 3, 0.0))
	return button


func _number(value: int) -> String:
	var raw := str(value)
	var output := ""
	for index in range(raw.length()):
		if index > 0 and (raw.length() - index) % 3 == 0:
			output += ","
		output += raw[index]
	return output
