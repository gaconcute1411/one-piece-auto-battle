extends Control
## Túi đồ: ba ngăn Túi đồ / Đá / Ngọc, lật trang, dùng vật phẩm và bảng chúc mừng.
## Trang bị không nằm ở đây (xem scenes/equipment.gd).

const TABS := ["TÚI ĐỒ", "ĐÁ", "NGỌC"]
const PER_PAGE := 8
const OPEN_MANY := 10

var _tab := 0
var _page := 0
var _choice_character := ""


func _ready() -> void:
	_choice_character = String(GameData.SP_CHOICE_CHEST_IDS[0])
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tabs: Array = []
	for i in range(TABS.size()):
		tabs.append({"text": TABS[i], "active": i == _tab, "action": _select_tab.bind(i)})
	GameState.refresh_energy()
	var energy := HakiUI.counter("res://assets/ui/stats/rage.png", "%d/%d" % [GameState.energy, GameState.energy_cap()], 122)
	var content := HakiUI.screen(self, tabs, [energy, HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	var entries := _entries()
	var pages := maxi(1, ceili(float(entries.size()) / PER_PAGE))
	_page = clampi(_page, 0, pages - 1)
	if entries.is_empty():
		var empty := HakiUI.text("Ngăn này đang trống.\nĐánh ải, leo tháp và làm nhiệm vụ để nhận thêm.", 19, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		empty.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.add_child(empty)
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.anchor_left = 0.15
	grid.anchor_right = 0.94
	grid.offset_bottom = -34
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)
	for entry in entries.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE):
		grid.add_child(_card(entry))
	if pages > 1:
		if _page > 0:
			_place_arrow(content, true)
		if _page < pages - 1:
			_place_arrow(content, false)
		var label := HakiUI.text("%d / %d" % [_page + 1, pages], 15, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -26
		content.add_child(label)


func _place_arrow(content: Control, left: bool) -> void:
	var item := HakiUI.arrow(left, func():
		_page += -1 if left else 1
		_build()
	)
	var at := 0.06 if left else 0.972
	item.anchor_left = at
	item.anchor_right = at
	item.anchor_top = 0.5
	item.anchor_bottom = 0.5
	item.offset_left = -19
	item.offset_right = 19
	item.offset_top = -50
	item.offset_bottom = 16
	content.add_child(item)


func _select_tab(index: int) -> void:
	_tab = index
	_page = 0
	_build()


func _is_stone(item_id: String) -> bool:
	return item_id.begins_with("breakthrough_stone") or item_id.begins_with("talent_") or item_id == "weapon_awakening_stone"


## [{"id", "name", "description", "count", "icon": Control}]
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


func _card(entry: Dictionary) -> Button:
	var card := Button.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 108
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := UIKit.style(Color("f3c987"), 8, Color("7a4a22"), 2, 6.0, 3)
	var hover := UIKit.style(Color("ffdca2"), 8, Color("ffe36e"), 2, 6.0, 3)
	card.add_theme_stylebox_override("normal", normal)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", hover)
	var head := ColorRect.new()
	head.color = Color("dea05a")
	head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	head.offset_left = 4
	head.offset_right = -4
	head.offset_top = 4
	head.offset_bottom = 50
	card.add_child(head)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 4
	row.offset_right = -10
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(_entry_icon(entry, 104, "x%s" % HakiUI.number(int(entry["count"]))))
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	var title := HakiUI.text(String(entry["name"]), 17, HakiUI.CREAM)
	title.custom_minimum_size.y = 50
	title.clip_text = true
	column.add_child(title)
	var about := HakiUI.wrapped(String(entry["description"]), 13, HakiUI.INK)
	about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	about.max_lines_visible = 2
	column.add_child(about)
	UIKit.ignore_mouse(row)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.pressed.connect(_open_detail.bind(entry))
	return card


func _open_detail(entry: Dictionary) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 40
	add_child(overlay)
	overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			overlay.queue_free()
	)
	var paper := HakiUI.panel("parchment")
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	paper.offset_left = -230
	paper.offset_right = 230
	paper.offset_top = -150
	paper.offset_bottom = 150
	overlay.add_child(paper)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	paper.add_child(column)
	var holder := CenterContainer.new()
	holder.add_child(_entry_icon(entry, 92, "x%s" % HakiUI.number(int(entry["count"]))))
	column.add_child(holder)
	column.add_child(HakiUI.text(String(entry["name"]), 20, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(HakiUI.wrapped(String(entry["description"]), 14, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var item_id := String(entry["id"])
	var data: Dictionary = GameData.ITEMS.get(item_id, {})
	var kind := String(data.get("kind", ""))
	if kind == "choice_shards":
		var choices := OptionButton.new()
		for id in GameData.SP_CHOICE_CHEST_IDS:
			choices.add_item(GameData.char_name(id))
			choices.set_item_metadata(choices.item_count - 1, id)
			if id == _choice_character:
				choices.select(choices.item_count - 1)
		choices.item_selected.connect(func(index: int): _choice_character = String(choices.get_item_metadata(index)))
		column.add_child(choices)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	if item_id == "jar_ticket":
		var go := HakiUI.button("ĐI LẮC HŨ", "orange", Vector2(150, 46))
		go.pressed.connect(func():
			GameState.pending_event_tab = "jar"
			SceneManager.change_scene(GameData.SCENE_EVENTS)
		)
		buttons.add_child(go)
	elif item_id in ["wood", "ship_blueprint"]:
		var ship := HakiUI.button("ĐẾN TÀU", "green", Vector2(150, 46))
		ship.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_SHIP))
		buttons.add_child(ship)
	elif data.has("energy") or kind in ["choice_shards", "equipment_chest", "equipment_chest_rarity", "character_chest", "devil_fruit_chest"]:
		var verb := "DÙNG" if data.has("energy") else ("ĐỔI" if kind == "choice_shards" else "MỞ")
		var one := HakiUI.button(verb, "green", Vector2(120, 46))
		one.pressed.connect(func():
			overlay.queue_free()
			_use(item_id, 1)
		)
		buttons.add_child(one)
		var many := mini(OPEN_MANY, int(entry["count"]))
		if many > 1:
			var more := HakiUI.button("%s x%d" % [verb, many], "orange", Vector2(120, 46))
			more.pressed.connect(func():
				overlay.queue_free()
				_use(item_id, many)
			)
			buttons.add_child(more)
	elif entry.has("gem") or item_id == "gem_pickaxe":
		var gear := HakiUI.button("ĐẾN TRANG BỊ", "green", Vector2(160, 46))
		gear.disabled = not GameState.is_feature_unlocked("equipment")
		gear.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_EQUIPMENT))
		buttons.add_child(gear)
	elif _is_stone(item_id):
		var heroes := HakiUI.button("ĐẾN NHÂN VẬT", "green", Vector2(160, 46))
		heroes.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_ROSTER))
		buttons.add_child(heroes)


func _use(item_id: String, times: int) -> void:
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
