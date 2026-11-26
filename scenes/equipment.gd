extends Control

var _character_grid: GridContainer
var _equipment_panel: VBoxContainer
var _selected_id: String = ""
var _hint: Label
var _equipment_tabs: HBoxContainer
var _gear_grid: GridContainer
var _slot_filter: OptionButton
var _rarity_filter: OptionButton
var _gear_detail: VBoxContainer
var _selected_gear_id: String = ""
var _selected_gear_slot: String = ""
var _active_tab: int = 0
const EQUIPMENT_TAB_NAMES := ["TRANG BỊ", "PET", "TRÁI ÁC QUỶ"]
const EQUIPMENT_ICON_SCRIPT := preload("res://scripts/ui/equipment_icon.gd")
const GEM_ICON_SCRIPT := preload("res://scripts/ui/gem_icon.gd")


func _ready() -> void:
	if not GameState.is_feature_unlocked("equipment"):
		UIKit.toast(self, "Trang bị mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("equipment"))
		SceneManager.change_scene(GameData.SCENE_LOBBY)
		return
	var combat_ids := _combat_ids_sorted()
	_selected_id = combat_ids[0] if not combat_ids.is_empty() else ""
	if combat_ids.has(GameState.selected_character):
		_selected_id = GameState.selected_character
	UIKit.add_background(self, 0.58)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 22
	root.offset_right = -22
	root.offset_top = 14
	root.offset_bottom = -14
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	root.add_child(_header())
	_hint = UIKit.label("Chọn nhân vật trong đội chính, chọn ô trang bị rồi chọn món trong túi đồ.", 13, UIKit.MUTED_COLOR)
	root.add_child(_hint)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)
	var roster_panel := UIKit.panel(Color(0.03, 0.07, 0.12, 0.94), 14, Color("537392"), 2)
	roster_panel.custom_minimum_size.x = 360
	body.add_child(roster_panel)
	var roster_col := VBoxContainer.new()
	roster_col.add_theme_constant_override("separation", 8)
	roster_panel.add_child(roster_col)
	roster_col.add_child(UIKit.label("NHÂN VẬT", 18, Color("b9d8ff"), HORIZONTAL_ALIGNMENT_CENTER))
	var roster_scroll := ScrollContainer.new()
	roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_col.add_child(roster_scroll)
	_character_grid = GridContainer.new()
	_character_grid.columns = 1
	_character_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_character_grid.add_theme_constant_override("h_separation", 6)
	_character_grid.add_theme_constant_override("v_separation", 6)
	roster_scroll.add_child(_character_grid)
	var right_panel := UIKit.panel(Color(0.03, 0.07, 0.12, 0.94), 14, Color("5c866e"), 2)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right_panel)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_col)
	_equipment_tabs = HBoxContainer.new()
	_equipment_tabs.add_theme_constant_override("separation", 4)
	for tab_index in range(EQUIPMENT_TAB_NAMES.size()):
		var tab := UIKit.button(EQUIPMENT_TAB_NAMES[tab_index], Color("31738c") if tab_index == _active_tab else Color("493522"), 11, Vector2(0, 38))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_select_tab.bind(tab_index))
		_equipment_tabs.add_child(tab)
	right_col.add_child(_equipment_tabs)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_col.add_child(detail_scroll)
	_equipment_panel = VBoxContainer.new()
	_equipment_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equipment_panel.add_theme_constant_override("separation", 10)
	detail_scroll.add_child(_equipment_panel)
	_refresh()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var back := UIKit.button("‹ SẢNH", Color("4a4f63"), 17, Vector2(120, 46))
	back.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	row.add_child(back)
	var title := UIKit.label("TRANG BỊ", 28, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var shop := UIKit.button("CỬA HÀNG", Color("397b52"), 15, Vector2(145, 46))
	shop.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_SHOP))
	row.add_child(shop)
	row.add_child(CoinBar.new())
	return row


func _refresh() -> void:
	for child in _character_grid.get_children():
		_character_grid.remove_child(child)
		child.queue_free()
	for id in _combat_ids_sorted():
		_character_grid.add_child(_character_card(id))
	for child in _equipment_panel.get_children():
		_equipment_panel.remove_child(child)
		child.queue_free()
	if _selected_id == "":
		_equipment_panel.add_child(UIKit.label("Chưa có nhân vật nào trong kho.", 18, UIKit.MUTED_COLOR))
		return
	var character_row := HBoxContainer.new()
	character_row.add_theme_constant_override("separation", 8)
	var ids := _combat_ids_sorted()
	if ids.is_empty():
		_equipment_panel.add_child(UIKit.label("Hãy xếp ít nhất một nhân vật vào đội chính trước.", 18, UIKit.MUTED_COLOR))
		return
	var current_index := ids.find(_selected_id)
	var prev := UIKit.button("‹", Color("4a4f63"), 20, Vector2(44, 44))
	prev.disabled = ids.size() <= 1
	prev.pressed.connect(_select_character.bind(ids[posmod(current_index - 1, ids.size())]))
	character_row.add_child(prev)
	character_row.add_child(UIKit.character_view(_selected_id, 100.0, Vector2(86, 92)))
	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.alignment = BoxContainer.ALIGNMENT_CENTER
	name_col.add_child(UIKit.label("%s · %s · ★%d" % [GameData.char_name(_selected_id), GameData.char_tier(_selected_id), GameState.stars_of(_selected_id)], 19, Color("d5f5dc")))
	name_col.add_child(UIKit.label("LỰC CHIẾN  %s" % _format_number(GameState.calcCharacterCP(_selected_id)), 14, Color("ffe08a")))
	character_row.add_child(name_col)
	var next := UIKit.button("›", Color("4a4f63"), 20, Vector2(44, 44))
	next.disabled = ids.size() <= 1
	next.pressed.connect(_select_character.bind(ids[posmod(current_index + 1, ids.size())]))
	character_row.add_child(next)
	_equipment_panel.add_child(character_row)
	_equipment_panel.add_child(_character_stats_summary())
	if _active_tab == 0:
		_build_equipment_page()
	elif _active_tab == 1:
		_build_pet_page()
	else:
		_build_fruit_page()


func _select_tab(index: int) -> void:
	_active_tab = index
	for tab_index in range(_equipment_tabs.get_child_count()):
		var tab := _equipment_tabs.get_child(tab_index) as Button
		var fill := Color("31738c") if tab_index == index else Color("493522")
		var rim := Color("83d9e9") if tab_index == index else Color("9d7546")
		tab.add_theme_stylebox_override("normal", UIKit.style(fill, 6, rim, 2, 3.0))
		tab.add_theme_stylebox_override("hover", UIKit.style(fill.lightened(0.12), 6, rim.lightened(0.1), 2, 3.0))
	_refresh()


func _character_stats_summary() -> Control:
	var panel := UIKit.panel(Color("101a2a"), 8, Color("607550"), 1)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	for stat in ["hp", "atk", "mag", "def", "spd", "crit"]:
		var value: float = GameState.character_primary_stat(_selected_id, stat) if stat in ["hp", "atk", "mag", "def"] else float(GameData.SECONDARY_STATS.get(_selected_id, {}).get(stat, 0)) + float(GameState.character_secondary_flat_bonus(_selected_id).get(stat, 0))
		if stat == "crit":
			var percent_bonus: Dictionary = GameState.character_percent_bonus(_selected_id)
			value *= 1.0 + float(percent_bonus.get("crit", 0.0))
		var display := "%.1f%%" % (value * 100.0) if stat == "crit" else _format_number(roundi(value))
		stats.add_child(UIKit.label("%s %s" % [stat.to_upper(), display], 12, Color("d4e9f0")))
	panel.add_child(stats)
	return panel


func _combat_ids_sorted() -> Array[String]:
	var ids: Array[String] = []
	for candidate in GameState.team:
		var id := String(candidate)
		if GameState.owned.has(id) and not ids.has(id):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return GameState.calcCharacterCP(a) > GameState.calcCharacterCP(b)
	)
	return ids


func _build_equipment_page() -> void:
	var equipped: Dictionary = GameState.equipment.get(_selected_id, {})
	var slot_row := HFlowContainer.new()
	slot_row.add_theme_constant_override("h_separation", 6)
	slot_row.add_theme_constant_override("v_separation", 6)
	for slot in GameData.EQUIPMENT_SLOTS:
		slot_row.add_child(_equipment_slot_card(String(slot), String(equipped.get(slot, ""))))
	_equipment_panel.add_child(slot_row)
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	_slot_filter = OptionButton.new()
	_slot_filter.add_item("Tất cả vị trí")
	_slot_filter.set_item_metadata(0, "")
	for slot in GameData.EQUIPMENT_SLOTS:
		_slot_filter.add_item(String(slot))
		_slot_filter.set_item_metadata(_slot_filter.item_count - 1, String(slot))
	_slot_filter.item_selected.connect(func(_index: int): _refresh_gear_grid())
	filter_row.add_child(_slot_filter)
	_rarity_filter = OptionButton.new()
	_rarity_filter.add_item("Mọi phẩm bậc")
	_rarity_filter.set_item_metadata(0, "")
	for rarity in GameData.EQUIPMENT_RARITY_ORDER:
		_rarity_filter.add_item(String(GameData.EQUIPMENT_RARITY_NAMES.get(rarity, rarity)))
		_rarity_filter.set_item_metadata(_rarity_filter.item_count - 1, String(rarity))
	_rarity_filter.item_selected.connect(func(_index: int): _refresh_gear_grid())
	filter_row.add_child(_rarity_filter)
	var inventory_label := UIKit.label("TÚI TRANG BỊ · %d món" % _owned_equipment_count(), 14, Color("a8d7ff"))
	inventory_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_row.add_child(inventory_label)
	var quick_row := HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 6)
	var quick_equip := UIKit.button("MẶC NHANH", Color("337a55"), 11, Vector2(108, 32))
	quick_equip.pressed.connect(_quick_equip)
	quick_row.add_child(quick_equip)
	var quick_remove := UIKit.button("THÁO NHANH", Color("754046"), 11, Vector2(108, 32))
	quick_remove.pressed.connect(_quick_remove)
	quick_row.add_child(quick_remove)
	filter_row.add_child(quick_row)
	_equipment_panel.add_child(filter_row)
	var grid_scroll := ScrollContainer.new()
	grid_scroll.custom_minimum_size.y = 280
	grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_equipment_panel.add_child(grid_scroll)
	_gear_grid = GridContainer.new()
	_gear_grid.columns = 5
	_gear_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_grid.add_theme_constant_override("h_separation", 5)
	_gear_grid.add_theme_constant_override("v_separation", 5)
	grid_scroll.add_child(_gear_grid)
	_refresh_gear_grid()
	_gear_detail = VBoxContainer.new()
	_gear_detail.add_theme_constant_override("separation", 4)
	_equipment_panel.add_child(_gear_detail)
	_refresh_gear_detail()
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 8)
	var shop := UIKit.button("CỬA HÀNG TRANG BỊ", Color("397b52"), 12, Vector2(200, 38))
	shop.disabled = not GameState.is_feature_unlocked("shop")
	shop.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_SHOP))
	bottom_row.add_child(shop)
	var gem_note := UIKit.label("Cuốc khai ngọc: %d · mở ô theo giá 1 / 2 / 4 / 8 / 16." % int(GameState.items.get("gem_pickaxe", 0)), 11, Color("a8b9c8"))
	gem_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(gem_note)
	_equipment_panel.add_child(bottom_row)
	var set_counts: Dictionary = GameState.character_equipment_set_counts(_selected_id)
	var has_set := false
	for set_id in set_counts:
		var set_data: Dictionary = GameData.EQUIPMENT_SETS.get(set_id, {})
		var count := int(set_counts[set_id])
		var rarity := String(set_data.get("rarity", ""))
		var slot_total := 6 if rarity in ["orange", "red", "apex"] else 4
		_equipment_panel.add_child(UIKit.label("Bộ %s · %d/%d món%s" % [String(set_data.get("name", set_id)), count, slot_total, _set_bonus_status(set_data, count)], 13, Color("d9c4ff")))
		has_set = true
	if not has_set:
		_equipment_panel.add_child(UIKit.label("Chưa có món nào thuộc cùng một bộ.", 12, Color("a8b9c8")))


func _equipment_slot_card(slot: String, item_id: String) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(92, 106)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var item: Dictionary = GameData.EQUIPMENT.get(item_id, {})
	var rarity := String(item.get("rarity", "legacy"))
	var rim := Color(String(GameData.EQUIPMENT_RARITY_COLORS.get(rarity, "aab2c5"))) if item_id != "" else Color("897452")
	button.add_theme_stylebox_override("normal", UIKit.style(Color("1b2430"), 8, rim, 2, 3.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("293747"), 8, rim.lightened(0.16), 2, 3.0))
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 1)
	button.add_child(content)
	content.add_child(UIKit.label(slot, 10, Color("d6bd93"), HORIZONTAL_ALIGNMENT_CENTER))
	if item_id != "":
		var icon_path := String(item.get("icon", ""))
		content.add_child(EQUIPMENT_ICON_SCRIPT.new(icon_path, Vector2(52, 52)))
		content.add_child(UIKit.label("%s +%d" % [String(item.get("name", item_id)), GameState.equipment_enhancement_level(item_id)], 9, Color("fff0d6"), HORIZONTAL_ALIGNMENT_CENTER))
	else:
		content.add_child(UIKit.label("＋", 26, Color("b99b6a"), HORIZONTAL_ALIGNMENT_CENTER))
		content.add_child(UIKit.label("Trống", 10, UIKit.MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER))
	UIKit.ignore_mouse(content)
	button.pressed.connect(func():
		_selected_gear_slot = slot
		_selected_gear_id = item_id
		if item_id == "":
			_hint.text = "Đã chọn ô %s. Chọn món trong túi để xem và lắp." % slot
		_refresh()
	)
	return button


func _refresh_gear_grid() -> void:
	if _gear_grid == null:
		return
	for child in _gear_grid.get_children():
		_gear_grid.remove_child(child)
		child.queue_free()
	var slot_filter := String(_slot_filter.get_item_metadata(_slot_filter.selected)) if _slot_filter != null else ""
	var rarity_filter := String(_rarity_filter.get_item_metadata(_rarity_filter.selected)) if _rarity_filter != null else ""
	var ids: Array[String] = []
	for item_id in GameData.EQUIPMENT:
		var id := String(item_id)
		if GameState.equipment_count(id) <= 0:
			continue
		var item: Dictionary = GameData.EQUIPMENT[id]
		if slot_filter != "" and String(item.get("slot", "")) != slot_filter:
			continue
		if rarity_filter != "" and String(item.get("rarity", "legacy")) != rarity_filter:
			continue
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var a_item: Dictionary = GameData.EQUIPMENT[a]
		var b_item: Dictionary = GameData.EQUIPMENT[b]
		var a_rarity := GameData.EQUIPMENT_RARITY_ORDER.find(String(a_item.get("rarity", "legacy")))
		var b_rarity := GameData.EQUIPMENT_RARITY_ORDER.find(String(b_item.get("rarity", "legacy")))
		if a_rarity != b_rarity: return a_rarity > b_rarity
		return String(a_item.get("name", a)) < String(b_item.get("name", b))
	)
	for id in ids:
		_gear_grid.add_child(_gear_inventory_card(id))
	if ids.is_empty():
		_gear_grid.add_child(UIKit.label("Không có món phù hợp với bộ lọc.", 13, UIKit.MUTED_COLOR))


func _gear_inventory_card(item_id: String) -> Button:
	var item: Dictionary = GameData.EQUIPMENT[item_id]
	var rarity := String(item.get("rarity", "legacy"))
	var rim := Color(String(GameData.EQUIPMENT_RARITY_COLORS.get(rarity, "aab2c5")))
	var button := Button.new()
	button.custom_minimum_size = Vector2(104, 122)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_stylebox_override("normal", UIKit.style(Color("18212b"), 8, rim, 2, 2.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("283545"), 8, rim.lightened(0.16), 2, 2.0))
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	button.add_child(col)
	col.add_child(EQUIPMENT_ICON_SCRIPT.new(String(item.get("icon", "")), Vector2(68, 68)))
	var used := GameState.equipment_item_use_count(item_id)
	col.add_child(UIKit.label("%s ×%d" % [String(item.get("slot", "")), GameState.equipment_count(item_id)], 9, Color("e2d5bd"), HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label("+%d · lắp %d" % [GameState.equipment_enhancement_level(item_id), used], 9, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))
	UIKit.ignore_mouse(col)
	button.pressed.connect(func():
		_selected_gear_id = item_id
		_selected_gear_slot = String(item.get("slot", ""))
		_refresh_gear_detail()
	)
	return button


func _refresh_gear_detail() -> void:
	if _gear_detail == null:
		return
	for child in _gear_detail.get_children():
		_gear_detail.remove_child(child)
		child.queue_free()
	if _selected_gear_id == "" or not GameData.EQUIPMENT.has(_selected_gear_id):
		_gear_detail.add_child(UIKit.label("Chọn một vật phẩm để xem chỉ số và thao tác.", 12, UIKit.MUTED_COLOR))
		return
	var item: Dictionary = GameData.EQUIPMENT[_selected_gear_id]
	var stats: Dictionary = GameState.equipment_effective_stats(_selected_gear_id)
	var owner_text := _gear_owner_text(_selected_gear_id)
	_gear_detail.add_child(UIKit.label("%s · %s · %s +%d" % [String(item.get("name", _selected_gear_id)), String(GameData.EQUIPMENT_RARITY_NAMES.get(String(item.get("rarity", "legacy")), "")), String(item.get("slot", "")), GameState.equipment_enhancement_level(_selected_gear_id)], 15, Color("ffe08a")))
	_gear_detail.add_child(UIKit.label("%s · %s · %s" % [_gear_summary(stats), GameData.equipment_set_name(item), owner_text], 11, Color("d5e3ec")))
	var comparison := _gear_comparison(_selected_gear_id, String(item.get("slot", "")))
	if comparison != "":
		_gear_detail.add_child(UIKit.label("So với ô hiện tại: %s" % comparison, 11, Color("9de0b0")))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	var equip := UIKit.button("TRANG BỊ", Color("337a55"), 12, Vector2(108, 34))
	equip.disabled = _selected_gear_slot != String(item.get("slot", "")) or _selected_gear_id == ""
	equip.pressed.connect(_equip_selected_gear)
	actions.add_child(equip)
	var unequip := UIKit.button("THÁO Ô ĐANG CHỌN", Color("754046"), 11, Vector2(144, 34))
	var current: String = String(GameState.equipment.get(_selected_id, {}).get(String(item.get("slot", "")), ""))
	unequip.disabled = current == ""
	unequip.pressed.connect(func():
		GameState.equip_item(_selected_id, String(item.get("slot", "")), "")
		_hint.text = "Đã tháo %s." % String(item.get("slot", ""))
		_refresh()
	)
	actions.add_child(unequip)
	var level := GameState.equipment_enhancement_level(_selected_gear_id)
	var next_cost := GameState.equipment_upgrade_cost(_selected_gear_id)
	var upgrade := UIKit.button("NÂNG 1 / 10 · %d B" % next_cost, Color("a97928"), 11, Vector2(156, 34))
	upgrade.disabled = next_cost <= 0 or GameState.beri < next_cost or GameState.equipment_count(_selected_gear_id) <= 0
	upgrade.pressed.connect(func(): _upgrade_equipment_times(_selected_gear_id, 1))
	actions.add_child(upgrade)
	var upgrade10 := UIKit.button("NÂNG ×10", Color("986d27"), 11, Vector2(92, 34))
	upgrade10.disabled = level >= GameData.EQUIPMENT_MAX_ENHANCEMENT or GameState.beri < next_cost
	upgrade10.pressed.connect(func(): _upgrade_equipment_times(_selected_gear_id, 10))
	actions.add_child(upgrade10)
	_gear_detail.add_child(actions)
	_build_gear_sockets(String(item.get("slot", "")), _selected_gear_id)


func _build_gear_sockets(slot: String, item_id: String) -> void:
	_gear_detail.add_child(HSeparator.new())
	_gear_detail.add_child(UIKit.label("Ô NGỌC · 1 MỞ SẴN · TỐI ĐA 6", 13, Color("86dfc6")))
	if String(GameState.equipment.get(_selected_id, {}).get(slot, "")) != item_id:
		_gear_detail.add_child(UIKit.label("Hãy lắp món này cho nhân vật để quản lý ngọc và ô mở.", 10, Color("a8b9c8")))
		return
	var data := GameState.equipment_socket_data(_selected_id, slot)
	var gems: Array = data.get("gems", [])
	var unlocked := int(data.get("unlocked", 1))
	var socket_row := HFlowContainer.new()
	socket_row.add_theme_constant_override("h_separation", 4)
	socket_row.add_theme_constant_override("v_separation", 4)
	for socket_index in range(6):
		var socket_button := Button.new()
		socket_button.custom_minimum_size = Vector2(98, 58)
		if socket_index >= unlocked:
			socket_button.text = "🔒 Ô %d" % (socket_index + 1)
			socket_button.disabled = true
		else:
			var entry: Dictionary = gems[socket_index] if socket_index < gems.size() and gems[socket_index] is Dictionary else {}
			var gem_type := String(entry.get("type", ""))
			if gem_type != "":
				var gem_level := int(entry.get("level", 1))
				var gem_data: Dictionary = GameData.GEMS[gem_type]
				socket_button.text = "%s\nCấp %d" % [String(gem_data.get("shape", "◆")), gem_level]
				var gem_tint := Color(String(gem_data.get("color", "ffffff")))
				socket_button.add_theme_color_override("font_color", gem_tint.lightened(0.55) if gem_tint.get_luminance() < 0.35 else gem_tint)
				var gem_icon: Texture2D = GEM_ICON_SCRIPT.make(gem_type, gem_level, Vector2(28, 28)).texture
				if gem_icon != null: socket_button.icon = gem_icon
			socket_button.pressed.connect(_open_gear_gem_picker.bind(slot, item_id, socket_index))
		socket_row.add_child(socket_button)
	_gear_detail.add_child(socket_row)
	var cost := GameState.equipment_socket_unlock_cost(_selected_id, slot)
	var unlock_text := "MỞ Ô TIẾP · %d CUỐC · ĐANG CÓ %d" % [cost, int(GameState.items.get("gem_pickaxe", 0))] if cost > 0 else "ĐÃ MỞ ĐỦ 6 Ô"
	var unlock := UIKit.button(unlock_text, Color("426d65"), 11, Vector2(240, 32))
	unlock.disabled = cost <= 0 or int(GameState.items.get("gem_pickaxe", 0)) < cost
	unlock.pressed.connect(func():
		if GameState.unlock_equipment_gem_socket(_selected_id, slot):
			_hint.text = "Đã mở ô ngọc %d cho %s." % [unlocked + 1, String(GameData.EQUIPMENT[item_id].get("name", item_id))]
		else:
			_hint.text = "Chưa đủ cuốc khai ngọc."
		_refresh()
	)
	_gear_detail.add_child(unlock)


func _open_gear_gem_picker(slot: String, item_id: String, socket_index: int) -> void:
	var popup := PopupMenu.new()
	var data := GameState.equipment_socket_data(_selected_id, slot)
	var gem_slots: Array = data.get("gems", [])
	var current: Dictionary = gem_slots[socket_index] if socket_index < gem_slots.size() and gem_slots[socket_index] is Dictionary else {}
	if String(current.get("type", "")) != "":
		popup.add_item("Tháo ngọc · hoàn lại túi")
		popup.set_item_metadata(0, {"type": "", "level": 0})
		popup.add_separator()
	for gem_type in GameData.GEMS:
		var type := String(gem_type)
		if not GameState.equipment_gem_compatible(_selected_id, slot, type):
			continue
		for level in range(1, GameData.GEM_LEVELS + 1):
			var count := GameState.gem_count(type, level)
			if count <= 0:
				continue
			var gem: Dictionary = GameData.GEMS[type]
			var icon: Texture2D = GEM_ICON_SCRIPT.make(type, level, Vector2(32, 32)).texture
			var label := "%s · cấp %d · túi %d" % [String(gem.get("name", type)), level, count]
			if icon != null:
				popup.add_icon_item(icon, label)
			else:
				popup.add_item(label)
			popup.set_item_metadata(popup.item_count - 1, {"type": type, "level": level})
	if popup.item_count == 0:
		popup.add_item("Không có ngọc tương thích trong túi")
		popup.set_item_disabled(0, true)
	add_child(popup)
	popup.id_pressed.connect(func(index: int):
		var choice: Dictionary = popup.get_item_metadata(index)
		var target_type := String(choice.get("type", ""))
		var target_level := int(choice.get("level", 0))
		if GameState.set_equipment_socket_gem(_selected_id, slot, socket_index, target_type, target_level):
			_hint.text = "Đã thay ngọc trên %s." % String(GameData.EQUIPMENT[item_id].get("name", item_id))
		else:
			_hint.text = "Ngọc không tương thích hoặc không còn trong túi."
		_refresh()
	)
	popup.position = Vector2i(get_global_mouse_position())
	popup.popup()


func _gear_owner_text(item_id: String) -> String:
	var owners: Array[String] = []
	for character_id in GameState.equipment:
		for slot in GameState.equipment[character_id]:
			if String(GameState.equipment[character_id][slot]) == item_id:
				owners.append(GameData.char_name(String(character_id)))
	return "Đang dùng: " + ", ".join(owners) if not owners.is_empty() else "Chưa lắp"


func _gear_summary(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in ["hp", "atk", "mag", "def", "spd", "crit", "crit_dmg", "evasion", "accuracy", "effect_res"]:
		if not stats.has(stat):
			continue
		var value := float(stats[stat])
		if stat in ["crit", "crit_dmg", "evasion", "accuracy", "effect_res"]:
			parts.append("%s +%.1f%%" % [String(stat).to_upper(), value * 100.0])
		else:
			parts.append("%s +%d" % [String(stat).to_upper(), int(value)])
	return " · ".join(parts)


func _gear_comparison(item_id: String, slot: String) -> String:
	var current := String(GameState.equipment.get(_selected_id, {}).get(slot, ""))
	if current == "" or current == item_id:
		return ""
	var candidate: Dictionary = GameState.equipment_effective_stats(item_id)
	var equipped: Dictionary = GameState.equipment_effective_stats(current)
	var changes: Array[String] = []
	for stat in candidate:
		var delta := int(candidate[stat]) - int(equipped.get(stat, 0))
		if delta != 0:
			changes.append("%s %s%d" % [String(stat).to_upper(), "+" if delta > 0 else "", delta])
	return " · ".join(changes)


func _equip_selected_gear() -> void:
	var item_id := _selected_gear_id
	var item: Dictionary = GameData.EQUIPMENT.get(item_id, {})
	var slot := String(item.get("slot", ""))
	var used := GameState.equipment_item_use_count(item_id)
	var owned_count := GameState.equipment_count(item_id)
	if used >= owned_count:
		var source_character := ""
		for character_id in GameState.equipment:
			for equipped_slot in GameState.equipment[character_id]:
				if String(GameState.equipment[character_id][equipped_slot]) == item_id:
					source_character = String(character_id)
					break
			if source_character != "": break
		if source_character == "":
			_hint.text = "Món này đã được dùng hết số bản sở hữu."
			return
		var dialog := ConfirmationDialog.new()
		dialog.title = "Chuyển trang bị"
		dialog.dialog_text = "Chuyển %s từ %s sang %s?" % [String(item.get("name", item_id)), GameData.char_name(source_character), GameData.char_name(_selected_id)]
		dialog.confirmed.connect(func():
			for equipped_slot in GameState.equipment[source_character].keys():
				if String(GameState.equipment[source_character][equipped_slot]) == item_id:
					GameState.equip_item(source_character, String(equipped_slot), "")
					break
			GameState.equip_item(_selected_id, slot, item_id)
			_hint.text = "Đã chuyển trang bị sang %s." % GameData.char_name(_selected_id)
			_refresh()
		)
		add_child(dialog)
		dialog.popup_centered()
		return
	if not GameState.equip_item(_selected_id, slot, item_id):
		_hint.text = "Không thể lắp món này vào ô %s." % slot
		return
	_hint.text = "%s đã lắp %s." % [GameData.char_name(_selected_id), String(item.get("name", item_id))]
	_refresh()


func _quick_equip() -> void:
	var equipped: Dictionary = GameState.equipment.get(_selected_id, {}).duplicate(true)
	for slot in GameData.EQUIPMENT_SLOTS:
		var best := ""
		var best_score := -1
		for item_id in GameData.equipment_ids_for_slot(String(slot)):
			var id := String(item_id)
			if GameState.equipment_count(id) <= GameState.equipment_item_use_count(id):
				continue
			var score := 0
			for value in GameState.equipment_effective_stats(id).values(): score += int(value)
			if score > best_score:
				best = id
				best_score = score
		if best != "":
			GameState.equip_item(_selected_id, String(slot), best)
	_hint.text = "Đã mặc nhanh các món tốt nhất đang rảnh trong túi."
	_refresh()


func _quick_remove() -> void:
	for slot in GameData.EQUIPMENT_SLOTS:
		GameState.equip_item(_selected_id, String(slot), "")
	_hint.text = "Đã tháo toàn bộ trang bị của %s." % GameData.char_name(_selected_id)
	_refresh()


func _upgrade_equipment_times(item_id: String, times: int) -> void:
	var upgraded := 0
	for _index in range(times):
		if not GameState.upgrade_equipment(item_id): break
		upgraded += 1
	_hint.text = "%s được nâng %d cấp, hiện +%d." % [String(GameData.EQUIPMENT.get(item_id, {}).get("name", item_id)), upgraded, GameState.equipment_enhancement_level(item_id)]
	_refresh()


func _build_fruit_page() -> void:
	_equipment_panel.add_child(UIKit.label("TRÁI ÁC QUỶ · tối đa một trái cho mỗi nhân vật", 18, Color("ffe08a")))
	var current := String(GameState.devil_fruits_equipped.get(_selected_id, ""))
	_equipment_panel.add_child(UIKit.label("Đang trang bị: %s" % (String(GameData.DEVIL_FRUITS.get(current, {}).get("name", "Chưa có"))), 15, Color("d5f5dc")))
	var unequip := UIKit.button("GỠ TRÁI ÁC QUỶ", Color("68434a"), 13, Vector2(210, 40))
	unequip.disabled = current == ""
	unequip.pressed.connect(func(): GameState.equip_devil_fruit(_selected_id, ""); _refresh())
	_equipment_panel.add_child(unequip)
	for fruit_id in GameData.DEVIL_FRUITS:
		var count := int(GameState.devil_fruit_inventory.get(fruit_id, 0))
		var fruit: Dictionary = GameData.DEVIL_FRUITS[fruit_id]
		var button := UIKit.button("%s ×%d\n%s" % [String(fruit["name"]), count, String(fruit["description"])], Color("24666e"), 13, Vector2(0, 64))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = count <= 0
		button.pressed.connect(func(): GameState.equip_devil_fruit(_selected_id, String(fruit_id)); _refresh())
		_equipment_panel.add_child(button)
	var chest := UIKit.button("MỞ RƯƠNG TRÁI ÁC QUỶ · %d" % int(GameState.items.get("devil_fruit_chest", 0)), Color("397b52"), 13, Vector2(250, 42))
	chest.disabled = int(GameState.items.get("devil_fruit_chest", 0)) <= 0
	chest.pressed.connect(func():
		var result := GameState.open_item("devil_fruit_chest")
		if result.has("fruit_id"):
			_hint.text = "Nhận %s." % String(GameData.DEVIL_FRUITS[result["fruit_id"]]["name"])
		_refresh()
	)
	_equipment_panel.add_child(chest)


func _build_pet_page() -> void:
	_equipment_panel.add_child(UIKit.label("PET ĐỒNG HÀNH", 18, Color("ffe08a")))
	for pet_id in GameData.PETS:
		var pet: Dictionary = GameData.PETS[pet_id]
		var button := UIKit.button("%s · %s · Cấp %d%s" % [String(pet.get("name", pet_id)), String(pet.get("tier", "C")), int(GameState.pet_levels.get(pet_id, 1)), " · ĐANG DÙNG" if GameState.active_pet == pet_id else ""], Color("24666e"), 14, Vector2(0, 48))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func(): GameState.equip_pet(String(pet_id)); _refresh())
		_equipment_panel.add_child(button)


func _format_number(value: int) -> String:
	var text := str(maxi(0, value))
	var result := ""
	while text.length() > 3:
		result = "." + text.substr(text.length() - 3) + result
		text = text.substr(0, text.length() - 3)
	return text + result


func _character_card(id: String) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(320, 70)
	var selected := id == _selected_id
	button.add_theme_stylebox_override("normal", UIKit.style(Color("183c32") if selected else Color("101a2a"), 8, Color("ffe08a") if selected else UIKit.tier_color(GameData.char_tier(id)), 2, 4.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("203d35"), 8, Color("ffe08a"), 2, 4.0))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 4)
	button.add_child(row)
	row.add_child(UIKit.character_view(id, 60.0, Vector2(56, 72)))
	var labels := VBoxContainer.new()
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_child(UIKit.label(GameData.char_name(id), 13, UIKit.TEXT_COLOR))
	labels.add_child(UIKit.label("Cấp %d · ★%d" % [GameState.level_of(id), GameState.stars_of(id)], 11, UIKit.MUTED_COLOR))
	labels.add_child(UIKit.label("⚔ %s" % _format_number(GameState.calcCharacterCP(id)), 11, Color("ffe08a")))
	row.add_child(labels)
	UIKit.ignore_mouse(row)
	button.pressed.connect(_select_character.bind(id))
	return button


func _select_character(id: String) -> void:
	_selected_id = id
	GameState.selected_character = id
	_refresh()


func _owned_equipment_count() -> int:
	var count := 0
	for item_id in GameData.EQUIPMENT:
		count += GameState.equipment_count(String(item_id))
	return count


func _set_bonus_status(set_data: Dictionary, count: int) -> String:
	var bonuses: Dictionary = set_data.get("bonuses", {})
	if bonuses.is_empty():
		return " · set này chưa khai báo chỉ số phụ"
	var active: Array[String] = []
	for threshold in bonuses:
		if count >= int(threshold):
			active.append("%d món: %s" % [int(threshold), _set_bonus_text(bonuses[threshold])])
	if active.is_empty():
		return " · chưa đạt mốc chỉ số phụ"
	return " · " + "; ".join(active)


func _set_bonus_text(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in ["hp", "atk", "mag", "def", "spd", "crit", "crit_dmg", "evasion", "accuracy", "effect_res"]:
		if not stats.has(stat):
			continue
		var value := float(stats[stat])
		var label := String(stat).to_upper()
		if stat in ["crit", "crit_dmg", "evasion", "accuracy", "effect_res"]:
			parts.append("%s +%.1f%%" % [label, value * 100.0])
		else:
			parts.append("%s +%d" % [label, int(value)])
	return " · ".join(parts)
