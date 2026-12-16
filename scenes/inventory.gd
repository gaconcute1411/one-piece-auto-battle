extends Control
## Túi đồ: ba ngăn Túi đồ / Đá / Ngọc dạng lưới cuộn và tờ chi tiết bên phải.
## Trang bị không nằm ở đây (xem scenes/equipment.gd).

const TABS := ["TÚI ĐỒ", "ĐÁ", "NGỌC"]
const OPEN_MANY := 10

var _tab := 0
var _selected_key := ""
var _choice_character := ""
var _scroll_y := 0
var _scroll: ScrollContainer


func _ready() -> void:
	_choice_character = String(GameData.SP_CHOICE_CHEST_IDS[0])
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_scroll = null

	var tabs: Array = []
	for i in range(TABS.size()):
		tabs.append({"text": TABS[i], "active": i == _tab, "action": _select_tab.bind(i)})
	GameState.refresh_energy()
	var energy := HakiUI.counter("res://assets/ui/stats/rage.png", "%d/%d" % [GameState.energy, GameState.energy_cap()], 122)
	var content := HakiUI.screen(self, tabs, [energy, HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var entries := _entries()
	if entries.is_empty():
		var empty_panel := HakiUI.panel("wood_panel")
		empty_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.add_child(empty_panel)
		var empty := HakiUI.wrapped("Ngăn này đang trống.\nĐánh ải, leo tháp và làm nhiệm vụ để nhận thêm.", 18, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		empty_panel.add_child(empty)
		return

	var selected_entry := _resolve_selected(entries)

	var split := HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 14)
	content.add_child(split)

	var left_panel := HakiUI.panel("wood_panel")
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.48
	split.add_child(left_panel)

	var left_box := VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_box)

	var header := HakiUI.text("%s · %d loại vật phẩm" % [TABS[_tab], entries.size()], 14, HakiUI.GOLD)
	header.custom_minimum_size.y = 26
	left_box.add_child(header)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_box.add_child(_scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 4)
	_scroll.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	margin.add_child(grid)

	for entry in entries:
		grid.add_child(_item_tile(entry))

	var right_panel := HakiUI.panel("parchment")
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.custom_minimum_size.x = 385
	split.add_child(right_panel)

	right_panel.add_child(_detail_sheet(selected_entry))
	_scroll.set_deferred("scroll_vertical", _scroll_y)


func _entry_key(entry: Dictionary) -> String:
	if entry.has("gem"):
		return "gem:%s:%d" % [String(entry["gem"]), int(entry["level"])]
	return "item:%s" % String(entry["id"])


func _resolve_selected(entries: Array) -> Dictionary:
	for entry in entries:
		if _entry_key(entry) == _selected_key:
			return entry
	var first: Dictionary = entries[0]
	_selected_key = _entry_key(first)
	return first


func _capture_scroll() -> void:
	if is_instance_valid(_scroll):
		_scroll_y = _scroll.scroll_vertical


func _select_tab(index: int) -> void:
	_tab = index
	_selected_key = ""
	_scroll_y = 0
	_build()


func _select_entry(key: String) -> void:
	_capture_scroll()
	_selected_key = key
	_build()


func _is_stone(item_id: String) -> bool:
	return item_id.begins_with("breakthrough_stone") or item_id.begins_with("talent_") or item_id == "weapon_awakening_stone"


## [{"id", "name", "description", "count", ...}]
func _entries() -> Array:
	var result: Array = []
	if _tab == 2:
		for type in GameData.GEMS:
			for level in range(GameData.GEM_LEVELS, 0, -1):
				var count := GameState.gem_count(String(type), level)
				if count > 0:
					var gem: Dictionary = GameData.GEMS[type]
					result.append({"id": "", "name": "%s cấp %d" % [gem["name"], level], "description": "%s. Khảm lên trang bị ở màn Trang bị." % _gem_value(gem, level), "count": count, "gem": type, "level": level})
		return result
	for item_id in GameData.ITEMS:
		var count := int(GameState.items.get(item_id, 0))
		if count > 0 and _is_stone(String(item_id)) == (_tab == 1):
			var data: Dictionary = GameData.ITEMS[item_id]
			result.append({"id": String(item_id), "name": String(data["name"]), "description": String(data.get("description", "")), "count": count})
	return result


func _gem_value(gem: Dictionary, level: int) -> String:
	var value := float(gem["per_level"]) * level
	var stat := String(gem["stat"]).to_upper().replace("_", " ")
	if String(gem["mode"]) == "percent" or String(gem["stat"]).begins_with("crit"):
		return "%s +%s%%" % [stat, String.num(value * 100.0, 1).trim_suffix(".0")]
	return "%s +%d" % [stat, roundi(value)]


func _entry_icon(entry: Dictionary, size: float, caption: String = "") -> Control:
	if entry.has("gem"):
		return HakiUI.gem_item(String(entry["gem"]), int(entry["level"]), size, caption)
	return HakiUI.game_item(String(entry["id"]), size, caption)


func _item_tile(entry: Dictionary) -> Button:
	var key := _entry_key(entry)
	var selected := key == _selected_key

	var tile := Button.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.custom_minimum_size = Vector2(124, 134)
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := Color(0.20, 0.11, 0.05, 0.94) if selected else Color(0.12, 0.06, 0.03, 0.86)
	var border := Color("f0c46c") if selected else Color("8a5e33")
	tile.add_theme_stylebox_override("normal", UIKit.style(bg, 10, border, 2, 6.0))
	tile.add_theme_stylebox_override("hover", UIKit.style(Color(0.24, 0.13, 0.06, 0.95), 10, Color("ffe36e"), 2, 6.0))
	tile.add_theme_stylebox_override("pressed", UIKit.style(Color(0.16, 0.08, 0.04, 0.95), 10, Color("ffe36e"), 2, 6.0))

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 4
	box.offset_right = -4
	box.offset_top = 6
	box.offset_bottom = -6
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	tile.add_child(box)

	var icon_wrap := CenterContainer.new()
	icon_wrap.add_child(_entry_icon(entry, 76, "x%s" % HakiUI.number(int(entry["count"]))))
	box.add_child(icon_wrap)

	var name_lbl := HakiUI.wrapped(String(entry["name"]), 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.custom_minimum_size.y = 32
	name_lbl.max_lines_visible = 2
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_lbl)

	UIKit.ignore_mouse(box)
	if selected:
		HakiUI.select_glow(tile)
	tile.pressed.connect(_select_entry.bind(key))
	return tile


func _detail_sheet(entry: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)

	var holder := CenterContainer.new()
	holder.add_child(_entry_icon(entry, 96, "x%s" % HakiUI.number(int(entry["count"]))))
	col.add_child(holder)

	col.add_child(HakiUI.wrapped(String(entry["name"]), 18, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(HakiUI.text("Đang có: %s" % HakiUI.number(int(entry["count"])), 13, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

	var info_box := PanelContainer.new()
	info_box.add_theme_stylebox_override("panel", UIKit.style(Color(0.84, 0.72, 0.52, 0.55), 8, Color("9e6b36"), 2, 10.0))
	col.add_child(info_box)
	info_box.add_child(HakiUI.wrapped(String(entry["description"]), 14, HakiUI.INK, HORIZONTAL_ALIGNMENT_LEFT))

	var item_id := String(entry["id"])
	var data: Dictionary = GameData.ITEMS.get(item_id, {})
	var kind := String(data.get("kind", ""))

	if kind == "choice_shards":
		col.add_child(HakiUI.text("Chọn tướng SP: %s" % GameData.char_name(_choice_character), 13, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		col.add_child(HakiUI.sp_picker(_choice_character, func(sid: String):
			_capture_scroll()
			_choice_character = sid
			_build()
		, 50.0))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 10)
	col.add_child(buttons)

	if item_id == "jar_ticket":
		var go := HakiUI.button("ĐI LẮC HŨ", "orange", Vector2(180, 46), 15)
		go.pressed.connect(func():
			GameState.pending_event_tab = "jar"
			SceneManager.change_scene(GameData.SCENE_EVENTS)
		)
		buttons.add_child(go)
	elif item_id in ["wood", "ship_blueprint"]:
		var ship := HakiUI.button("ĐẾN TÀU", "green", Vector2(180, 46), 15)
		ship.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_SHIP))
		buttons.add_child(ship)
	elif data.has("energy") or kind in ["choice_shards", "equipment_chest", "equipment_chest_rarity", "character_chest", "devil_fruit_chest"]:
		var verb := "DÙNG" if data.has("energy") else ("ĐỔI" if kind == "choice_shards" else "MỞ")
		var one := HakiUI.button(verb, "green", Vector2(138, 46), 15)
		one.pressed.connect(_use.bind(item_id, 1))
		buttons.add_child(one)
		var many := mini(OPEN_MANY, int(entry["count"]))
		if many > 1:
			var more := HakiUI.button("%s x%d" % [verb, many], "orange", Vector2(146, 46), 15)
			more.pressed.connect(_use.bind(item_id, many))
			buttons.add_child(more)
	elif entry.has("gem") or item_id == "gem_pickaxe":
		var gear := HakiUI.button("ĐẾN TRANG BỊ", "green", Vector2(180, 46), 15)
		gear.disabled = not GameState.is_feature_unlocked("equipment")
		gear.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_EQUIPMENT))
		buttons.add_child(gear)
	elif _is_stone(item_id):
		var heroes := HakiUI.button("ĐẾN NHÂN VẬT", "green", Vector2(180, 46), 15)
		heroes.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_ROSTER))
		buttons.add_child(heroes)

	return col


func _use(item_id: String, times: int) -> void:
	_capture_scroll()
	var gained: Array = []      # [{"key", "name", "icon": Callable, "count"}]
	var used := 0
	for _i in range(times):
		var result := GameState.open_item(item_id, _choice_character)
		if result.is_empty() or (result.has("used") and not bool(result["used"])):
			break
		used += 1
		var entry := _reward_entry(result)
		if entry.is_empty():
			continue
		var found := false
		for other in gained:
			if other["key"] == entry["key"]:
				other["count"] += int(entry["count"])
				found = true
		if not found:
			gained.append(entry)
	_build()
	if used == 0:
		UIKit.toast(self, "Năng lượng đã ở giới hạn chứa." if GameData.ITEMS[item_id].has("energy") else "Không thể dùng vật phẩm lúc này.")
		return
	if gained.is_empty():
		UIKit.toast(self, "Đã dùng %d %s · năng lượng %d." % [used, GameData.ITEMS[item_id]["name"], GameState.energy])
		return
	var entries: Array = []
	for entry in gained:
		entries.append({"icon": entry["icon"].call("x%d" % int(entry["count"])), "name": entry["name"]})
	HakiUI.congrats(self, entries)


func _reward_entry(result: Dictionary) -> Dictionary:
	if result.has("equipment_id"):
		var id := String(result["equipment_id"])
		var data: Dictionary = GameData.EQUIPMENT[id]
		return {"key": id, "name": data["name"], "count": 1, "icon": func(caption: String): return HakiUI.gear_item(id, 92, caption)}
	if result.has("fruit_id"):
		var id := String(result["fruit_id"])
		return {"key": id, "name": GameData.DEVIL_FRUITS[id]["name"], "count": 1, "icon": func(caption: String): return HakiUI.item_icon(String(GameData.DEVIL_FRUITS[id]["icon"]), "purple", 92, caption)}
	if result.has("character_id"):
		var id := String(result["character_id"])
		var shards := int(result.get("shards", 0))
		return {"key": id + ("_shard" if shards > 0 else ""), "name": ("Mảnh " if shards > 0 else "") + GameData.char_name(id), "count": maxi(1, shards), "icon": func(caption: String):
			var icon := HakiUI.face(id, 92, false)
			var label := HakiUI.text(caption, 17, HakiUI.GREEN, HORIZONTAL_ALIGNMENT_RIGHT)
			label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			label.offset_top = -30
			icon.add_child(label)
			return icon}
	return {}
