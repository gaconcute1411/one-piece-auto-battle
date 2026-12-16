extends Control
## Cửa hàng: mua trang bị dùng chung và ngọc cấp 1 bằng Beri.

const TABS := ["TRANG BỊ", "NGỌC"]
const CATEGORIES := ["equipment", "gems"]

var _category: String = "equipment"
var _slot_filter: String = ""
var _selected_id: String = ""
var _scroll_y: int = 0
var _scroll: ScrollContainer


func _ready() -> void:
	if not GameState.is_feature_unlocked("shop"):
		UIKit.toast(self, "Cửa hàng mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("shop"))
		SceneManager.change_scene(GameData.SCENE_LOBBY)
		return
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_scroll = null

	var tabs: Array = []
	for i in range(TABS.size()):
		tabs.append({"text": TABS[i], "active": CATEGORIES[i] == _category, "action": _set_category.bind(CATEGORIES[i])})
	var content := HakiUI.screen(self, tabs, [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var ids := _filtered_ids()
	if _selected_id == "" or _selected_id not in ids:
		_selected_id = ids[0] if not ids.is_empty() else ""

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

	if _category == "equipment":
		left_box.add_child(_slot_filter_bar())
	else:
		var gem_head := HakiUI.text("Ngọc cấp 1 · Chọn viên ngọc để xem chỉ số và mua bằng Beri.", 14, HakiUI.GOLD)
		gem_head.custom_minimum_size.y = 30
		left_box.add_child(gem_head)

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

	if ids.is_empty():
		var empty := HakiUI.text("Không có món nào trong mục lọc này.", 15, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		empty.custom_minimum_size.y = 120
		margin.add_child(empty)
	else:
		var grid := GridContainer.new()
		grid.columns = 4
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		margin.add_child(grid)
		for id in ids:
			grid.add_child(_item_tile(id))

	var right_panel := HakiUI.panel("parchment")
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.custom_minimum_size.x = 385
	split.add_child(right_panel)

	if _selected_id != "":
		right_panel.add_child(_detail_sheet(_selected_id))
	else:
		right_panel.add_child(HakiUI.text("Chọn một món để xem chi tiết.", 16, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

	_scroll.set_deferred("scroll_vertical", _scroll_y)


func _filtered_ids() -> Array[String]:
	var result: Array[String] = []
	if _category == "equipment":
		for item_id in GameData.EQUIPMENT:
			var item: Dictionary = GameData.EQUIPMENT[item_id]
			if item.get("legacy", false):
				continue
			if _slot_filter != "" and String(item.get("slot", "")) != _slot_filter:
				continue
			result.append(String(item_id))
	else:
		for gem_type in GameData.GEMS:
			result.append(String(gem_type))
	return result


func _available_slots() -> Array[String]:
	var present: Dictionary = {}
	for item_id in GameData.EQUIPMENT:
		var item: Dictionary = GameData.EQUIPMENT[item_id]
		if not item.get("legacy", false):
			present[String(item.get("slot", ""))] = true
	var ordered: Array[String] = []
	for slot in GameData.EQUIPMENT_SLOTS:
		if present.has(slot):
			ordered.append(slot)
	return ordered


func _slot_filter_bar() -> Control:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)

	var options: Array[Dictionary] = [{"label": "Tất cả", "slot": ""}]
	for slot in _available_slots():
		options.append({"label": slot, "slot": slot})

	for opt in options:
		var slot_key := String(opt["slot"])
		var active := _slot_filter == slot_key
		var btn := HakiUI.button(String(opt["label"]), "orange" if active else "grey", Vector2(0, 44), 12)
		btn.pressed.connect(_set_slot_filter.bind(slot_key))
		flow.add_child(btn)
	return flow


func _item_tile(id: String) -> Button:
	var selected := id == _selected_id
	var price := _item_price(id)
	var affordable := GameState.beri >= price
	var owned := GameState.equipment_count(id) if _category == "equipment" else GameState.gem_count(id, 1)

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
	box.add_theme_constant_override("separation", 3)
	tile.add_child(box)

	var icon_wrap := CenterContainer.new()
	var count_tag := "x%s" % HakiUI.number(owned) if owned > 0 else "x0"
	var icon := HakiUI.gear_item(id, 72, count_tag) if _category == "equipment" else HakiUI.gem_item(id, 1, 72, count_tag)
	icon_wrap.add_child(icon)
	box.add_child(icon_wrap)

	var title_str := String(GameData.EQUIPMENT[id]["name"]) if _category == "equipment" else String(GameData.GEMS[id]["name"])
	var name_lbl := HakiUI.text(title_str, 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(name_lbl)

	var price_row := HBoxContainer.new()
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 3)
	price_row.add_child(HakiUI.picture("res://assets/currency/beri_bac.png", Vector2(16, 16)))
	price_row.add_child(HakiUI.text(HakiUI.number(price), 12, HakiUI.GOLD if affordable else HakiUI.RED))
	box.add_child(price_row)

	UIKit.ignore_mouse(box)
	if selected:
		HakiUI.select_glow(tile)
	tile.pressed.connect(_select_item.bind(id))
	return tile


func _detail_sheet(id: String) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)

	var price := _item_price(id)
	var affordable := GameState.beri >= price

	var icon_holder := CenterContainer.new()
	var icon := HakiUI.gear_item(id, 96) if _category == "equipment" else HakiUI.gem_item(id, 1, 96)
	icon_holder.add_child(icon)
	col.add_child(icon_holder)

	if _category == "equipment":
		var item: Dictionary = GameData.EQUIPMENT[id]
		var rarity := String(item.get("rarity", "green"))
		var rarity_name := String(GameData.EQUIPMENT_RARITY_NAMES.get(rarity, rarity))
		var set_name := GameData.equipment_set_name(item)

		col.add_child(HakiUI.wrapped(String(item["name"]), 18, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		var meta := "%s · %s" % [rarity_name, String(item["slot"])]
		col.add_child(HakiUI.wrapped(meta, 13, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

		var info_box := PanelContainer.new()
		info_box.add_theme_stylebox_override("panel", UIKit.style(Color(0.84, 0.72, 0.52, 0.55), 8, Color("9e6b36"), 2, 10.0))
		col.add_child(info_box)

		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 6)
		info_box.add_child(info)

		info.add_child(HakiUI.wrapped("Chỉ số: %s" % _stats_text(GameState.equipment_effective_stats(id)), 14, HakiUI.INK))
		if set_name != "":
			info.add_child(HakiUI.wrapped("Bộ trang bị: %s" % set_name, 13, HakiUI.INK_SOFT))
		else:
			info.add_child(HakiUI.wrapped("Bộ trang bị: Trang bị lẻ", 13, HakiUI.INK_SOFT))
		info.add_child(HakiUI.wrapped("Cường hóa hiện tại: +%d" % GameState.equipment_enhancement_level(id), 13, HakiUI.INK_SOFT))
		info.add_child(HakiUI.wrapped("Trong túi: %d · Đang lắp: %d" % [GameState.equipment_count(id), GameState.equipment_item_use_count(id)], 14, HakiUI.INK))
	else:
		var gem: Dictionary = GameData.GEMS[id]
		var title := "%s %s" % [String(gem["shape"]), String(gem["name"])]
		col.add_child(HakiUI.wrapped(title, 18, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		col.add_child(HakiUI.wrapped("%s · Ngọc cấp 1" % String(gem["label"]), 13, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

		var info_box := PanelContainer.new()
		info_box.add_theme_stylebox_override("panel", UIKit.style(Color(0.84, 0.72, 0.52, 0.55), 8, Color("9e6b36"), 2, 10.0))
		col.add_child(info_box)

		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 6)
		info_box.add_child(info)

		info.add_child(HakiUI.wrapped("Hiệu ứng: %s" % _gem_value_text(gem), 14, HakiUI.INK))
		info.add_child(HakiUI.wrapped("Khảm lên trang bị tại màn Trang bị để tăng sức mạnh.", 13, HakiUI.INK_SOFT))
		info.add_child(HakiUI.wrapped("Cấp 1 trong túi: %d" % GameState.gem_count(id, 1), 14, HakiUI.INK))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var price_row := HBoxContainer.new()
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 6)
	price_row.add_child(HakiUI.picture("res://assets/currency/beri_bac.png", Vector2(26, 26)))
	price_row.add_child(HakiUI.text(HakiUI.number(price), 18, HakiUI.INK if affordable else Color("a81c1c")))
	col.add_child(price_row)

	if not affordable:
		col.add_child(HakiUI.text("Không đủ Beri", 12, Color("a81c1c"), HORIZONTAL_ALIGNMENT_CENTER))

	var btn_holder := CenterContainer.new()
	var buy := HakiUI.button("MUA", "green" if affordable else "grey", Vector2(200, 48), 16)
	buy.disabled = not affordable
	buy.pressed.connect(_buy_equipment.bind(id) if _category == "equipment" else _buy_gem.bind(id))
	btn_holder.add_child(buy)
	col.add_child(btn_holder)

	return col


func _item_price(id: String) -> int:
	if _category == "equipment":
		return int(GameData.SHOP_EQUIPMENT_PRICES.get(id, 0))
	var gem: Dictionary = GameData.GEMS[id]
	return GameData.SHOP_GEM_FLAT_PRICE if String(gem["mode"]) == "flat" else GameData.SHOP_GEM_PERCENT_PRICE


func _capture_scroll() -> void:
	if is_instance_valid(_scroll):
		_scroll_y = _scroll.scroll_vertical


func _set_category(category: String) -> void:
	_category = category
	_slot_filter = ""
	_selected_id = ""
	_scroll_y = 0
	_build()


func _set_slot_filter(slot: String) -> void:
	_slot_filter = slot
	_scroll_y = 0
	_build()


func _select_item(id: String) -> void:
	_capture_scroll()
	_selected_id = id
	_build()


func _buy_equipment(item_id: String) -> void:
	_capture_scroll()
	if not GameState.buy_equipment(item_id):
		UIKit.toast(self, "Không đủ Beri để mua trang bị này.")
		return
	var item_name := String(GameData.EQUIPMENT[item_id]["name"])
	_build()
	HakiUI.congrats(self, [{"icon": HakiUI.gear_item(item_id, 92, "x1"), "name": item_name}])


func _buy_gem(gem_type: String) -> void:
	_capture_scroll()
	if not GameState.buy_gem(gem_type):
		UIKit.toast(self, "Không đủ Beri để mua viên ngọc này.")
		return
	var gem_name := "%s cấp 1" % String(GameData.GEMS[gem_type]["name"])
	_build()
	HakiUI.congrats(self, [{"icon": HakiUI.gem_item(gem_type, 1, 92, "x1"), "name": gem_name}])


func _stats_text(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in ["hp", "atk", "mag", "def"]:
		if int(stats.get(stat, 0)) > 0:
			parts.append("%s +%d" % [String(stat).to_upper(), int(stats[stat])])
	return " · ".join(parts)


func _gem_value_text(gem: Dictionary) -> String:
	var stat: String = String(gem["stat"]).to_upper()
	if String(gem["stat"]) in ["crit", "crit_dmg"]:
		if String(gem["mode"]) == "flat":
			return "+%.1f điểm %% mỗi cấp" % (float(gem["per_level"]) * 100.0)
		return "+%.0f%% tương đối mỗi cấp" % (float(gem["per_level"]) * 100.0)
	if String(gem["mode"]) == "flat":
		return "+%d %s mỗi cấp" % [int(gem["per_level"]), stat]
	return "+%.1f%% %s mỗi cấp" % [float(gem["per_level"]) * 100.0, stat]
