extends Control
## Trang bị: bên trái là nhân vật trong đội chính (mạnh nhất trước) với 6 ô trang bị, ô trái ác quỷ và ô pet;
## bên phải là ba mục Trang bị / Pet / Trái ác quỷ. Ngọc khảm trên trang bị đang mặc.

const TABS := ["TRANG BỊ", "PET", "TRÁI ÁC QUỶ"]
const LEFT_SLOTS := ["Vũ khí", "Giáp", "Nhẫn"]
const RIGHT_SLOTS := ["Mũ", "Giày", "Dây chuyền"]
const SLOT_STATS := {"Vũ khí": "atk", "Mũ": "hp", "Giáp": "def", "Giày": "mag", "Nhẫn": "crit", "Dây chuyền": "crit_dmg"}
const STAT_LABELS := {"hp": "HP", "atk": "ATK", "mag": "MAG", "def": "DEF", "spd": "Tốc độ", "crit": "Bạo kích", "crit_dmg": "ST bạo kích", "accuracy": "Chính xác", "evasion": "Né", "effect_res": "Kháng hiệu ứng"}
const PERCENT_STATS := ["crit", "crit_dmg", "accuracy", "evasion", "effect_res"]
const GEM_RARITY := ["green", "blue", "purple", "orange", "red"]
const MAX_SOCKETS := 6

var _selected_id := ""
var _tab := 0
var _gear_id := ""            # món đang xem; rỗng = lưới túi trang bị
var _slot_filter := ""
var _entry_id := ""           # pet hoặc trái ác quỷ đang xem


func _ready() -> void:
	if not GameState.is_feature_unlocked("equipment"):
		UIKit.toast(self, "Trang bị mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("equipment"))
		SceneManager.change_scene(GameData.SCENE_LOBBY)
		return
	# Luôn mở bằng nhân vật có lực chiến cao nhất đội.
	var ids := _team_by_power()
	_selected_id = ids[0] if not ids.is_empty() else ""
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	HakiUI.background(self, "cabin")
	if _selected_id == "":
		var empty := HakiUI.text("Hãy xếp ít nhất một nhân vật vào đội chính trước.", 20, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		empty.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(empty)
	else:
		_put(_hero_side(), 0.0, 0.0, 0.425, 1.0)
		_put(_right_side(), 0.43, 0.0, 1.0, 1.0)
	var close := HakiUI.close_button(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	add_child(close)
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left = -66
	close.offset_right = -8
	close.offset_top = 4
	close.offset_bottom = 62


func _put(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	add_child(node)
	_anchor(node, left, top, right, bottom)


func _anchor(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom


func _team_by_power() -> Array[String]:
	var ids: Array[String] = []
	for candidate in GameState.team:
		var id := String(candidate)
		if GameState.owned.has(id) and not ids.has(id):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return GameState.calcCharacterCP(a) > GameState.calcCharacterCP(b))
	return ids


func _worn() -> Dictionary:
	return GameState.equipment.get(_selected_id, {})


# ----------------------------------------------------------------------
#  Nửa trái: nhân vật
# ----------------------------------------------------------------------
func _hero_side() -> Control:
	var side := Control.new()
	var body := UIKit.character_view(_selected_id, 215.0, Vector2(230, 260))
	side.add_child(body)
	_anchor(body, 0.5, 0.0, 0.5, 0.0)
	body.offset_left = -115
	body.offset_right = 115
	body.offset_top = 170
	body.offset_bottom = 430
	var plate := HakiUI.picture("res://assets/ui/nameplate.png", Vector2(270, 122))
	side.add_child(plate)
	_anchor(plate, 0.5, 0.0, 0.5, 0.0)
	plate.offset_left = -140
	plate.offset_right = 140
	plate.offset_top = 4
	plate.offset_bottom = 130
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", -2)
	plate.add_child(names)
	_anchor(names, 0.12, 0.3, 0.88, 0.92)
	names.add_child(HakiUI.text(GameData.char_name(_selected_id), 17, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	names.add_child(HakiUI.text("Cấp %d" % GameState.level_of(_selected_id), 14, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	names.add_child(HakiUI.star_summary(_selected_id, 18))
	for i in range(3):
		_place_slot(side, _gear_slot(LEFT_SLOTS[i]), 0.175, 130 + i * 102)
		_place_slot(side, _gear_slot(RIGHT_SLOTS[i]), 0.825, 130 + i * 102)
	var fruit := String(GameState.devil_fruits_equipped.get(_selected_id, ""))
	var fruit_art: Control = HakiUI.item_icon(String(GameData.DEVIL_FRUITS[fruit]["icon"]), "purple", 92) if GameData.DEVIL_FRUITS.has(fruit) else null
	_place_slot(side, _slot_button(fruit_art, "Trái\nác quỷ", Color("d27bff"), func(): _open_tab(2, fruit)), 0.175, 440)
	var pet := GameState.pet_of(_selected_id)
	var pet_art: Control = HakiUI.item_icon("res://assets/pets/%s.png" % pet, "", 92, "Lv%d" % int(GameState.pet_levels.get(pet, 1)), false) if GameData.PETS.has(pet) else null
	_place_slot(side, _slot_button(pet_art, "Pet", HakiUI.GOLD, func(): _open_tab(1, pet)), 0.825, 440)
	if _team_by_power().size() > 1:
		for left in [true, false]:
			var arrow := HakiUI.arrow(left, _step_hero.bind(-1 if left else 1), Vector2(36, 70))
			side.add_child(arrow)
			var at := 0.045 if left else 0.955
			_anchor(arrow, at, 0.0, at, 0.0)
			arrow.offset_left = -18
			arrow.offset_right = 18
			arrow.offset_top = 245
			arrow.offset_bottom = 315
	var power := CenterContainer.new()
	power.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power.add_child(HakiUI.power(GameState.calcCharacterCP(_selected_id), 21))
	side.add_child(power)
	_anchor(power, 0.28, 0.0, 0.72, 0.0)
	power.offset_top = 470
	power.offset_bottom = 504
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	side.add_child(foot)
	_anchor(foot, 0.02, 1.0, 0.98, 1.0)
	foot.offset_top = -100
	foot.offset_bottom = -12
	var wear := HakiUI.button("Mặc\nnhanh", "orange", Vector2(78, 62), 14)
	wear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wear.pressed.connect(_quick_equip)
	foot.add_child(wear)
	foot.add_child(_stat_box())
	var strip := HakiUI.button("Tháo\nnhanh", "red", Vector2(78, 62), 14)
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	strip.pressed.connect(_quick_remove)
	foot.add_child(strip)
	return side


func _stat_box() -> Control:
	var box := HakiUI.inset(8.0, Color(0.05, 0.03, 0.02, 0.78))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	var final: Dictionary = GameState.final_stats(_selected_id)
	for stat in ["hp", "mag", "spd", "atk", "def", "crit"]:
		var total := float(final.get(stat, 0.0))
		var value := "%.1f%%" % (total * 100.0) if stat == "crit" else HakiUI.number(roundi(total))
		var cell := HakiUI.stat_value(stat, value, 13)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
	return box


func _place_slot(side: Control, node: Control, at: float, top: float) -> void:
	side.add_child(node)
	_anchor(node, at, 0.0, at, 0.0)
	node.offset_left = -46
	node.offset_right = 46
	node.offset_top = top
	node.offset_bottom = top + 92


func _slot_button(art: Control, empty_text: String, color: Color, action: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var skin: StyleBox = HakiUI.box("card_empty")
	if art != null:
		skin = StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, skin)
	var inner: Control = art if art != null else HakiUI.text(empty_text, 14, color, HORIZONTAL_ALIGNMENT_CENTER)
	button.add_child(inner)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(action)
	return button


func _gear_slot(slot: String) -> Button:
	var item_id := String(_worn().get(slot, ""))
	var art: Control = null
	if GameData.EQUIPMENT.has(item_id):
		art = _gear_icon(item_id, 92)
	return _slot_button(art, slot, HakiUI.MUTED, func():
		_tab = 0
		_gear_id = item_id
		_slot_filter = slot
		_build()
	)


## Icon trang bị kèm cấp cường hóa và biểu tượng chỉ số chính.
func _gear_icon(item_id: String, size: float, caption: String = "") -> Control:
	var item: Dictionary = GameData.EQUIPMENT[item_id]
	var icon := HakiUI.gear_item(item_id, size, caption)
	var level := HakiUI.text("+%d" % GameState.equipment_enhancement_level(item_id), maxi(11, int(size * 0.17)), HakiUI.CREAM)
	icon.add_child(level)
	level.position = Vector2(size * 0.14, size * 0.08)
	var stat := HakiUI.stat_icon(String(SLOT_STATS.get(String(item.get("slot", "")), "atk")), size * 0.27)
	icon.add_child(stat)
	stat.position = Vector2(size * 0.71, size * 0.02)
	stat.size = Vector2.ONE * size * 0.27
	return icon


func _step_hero(step: int) -> void:
	var ids := _team_by_power()
	_selected_id = ids[posmod(ids.find(_selected_id) + step, ids.size())]
	GameState.selected_character = _selected_id
	# Đang xem một món thì chuyển sang món cùng ô của người mới.
	if _gear_id != "":
		_gear_id = String(_worn().get(String(GameData.EQUIPMENT[_gear_id].get("slot", "")), ""))
	else:
		_entry_id = ""
	_build()


func _open_tab(index: int, entry: String = "") -> void:
	_tab = index
	_gear_id = ""
	_slot_filter = ""
	_entry_id = entry
	_build()


# ----------------------------------------------------------------------
#  Nửa phải
# ----------------------------------------------------------------------
func _right_side() -> Control:
	var side := Control.new()
	var paper := HakiUI.panel("parchment")
	side.add_child(paper)
	_anchor(paper, 0.0, 0.0, 1.0, 1.0)
	paper.offset_top = 52
	paper.offset_right = -10
	paper.offset_bottom = -8
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(14, 0)
	tabs.add_theme_constant_override("separation", 6)
	side.add_child(tabs)
	for i in range(TABS.size()):
		var tab := HakiUI.tab(TABS[i], i == _tab, 164)
		if i != _tab or _gear_id != "":
			tab.pressed.connect(_open_tab.bind(i))
		tabs.add_child(tab)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	paper.add_child(column)
	if _tab == 1:
		_pet_page(column)
	elif _tab == 2:
		_fruit_page(column)
	elif _gear_id != "":
		_gear_detail(column)
	else:
		_gear_bag(column)
	return side


func _ink(content: String, size: int = 14, color: Color = HakiUI.INK) -> Label:
	return HakiUI.text(content, size, color)


func _scroll_grid(column: VBoxContainer, columns: int) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	return grid


func _icon_button(art: Control, size: float, action: Callable, selected: bool = false) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(size, size)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var glow := UIKit.style(Color(1, 0.85, 0.35, 0.55), 12, HakiUI.GOLD, 3, 0.0)
	var normal: StyleBox = glow
	if not selected:
		normal = StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", glow)
	button.add_theme_stylebox_override("pressed", glow)
	button.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIKit.ignore_mouse(art)
	button.pressed.connect(action)
	return button


func _gear_bag(column: VBoxContainer) -> void:
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	column.add_child(filters)
	for slot in [""] + Array(GameData.EQUIPMENT_SLOTS):
		var button := HakiUI.button("Tất cả" if slot == "" else String(slot), "orange" if String(slot) == _slot_filter else "red", Vector2(0, 44), 12)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func():
			_slot_filter = String(slot)
			_build()
		)
		filters.add_child(button)
	var ids: Array = GameData.EQUIPMENT.keys().filter(func(id): return GameState.equipment_count(String(id)) > 0 and (_slot_filter == "" or String(GameData.EQUIPMENT[id]["slot"]) == _slot_filter))
	ids.sort_custom(func(a, b) -> bool:
		var first := GameData.EQUIPMENT_RARITY_ORDER.find(String(GameData.EQUIPMENT[a]["rarity"]))
		var second := GameData.EQUIPMENT_RARITY_ORDER.find(String(GameData.EQUIPMENT[b]["rarity"]))
		return first > second if first != second else String(a) < String(b)
	)
	if ids.is_empty():
		var note := _ink("Chưa có trang bị cho ô này.\nMở rương trang bị trong Túi đồ hoặc mua ở Cửa hàng.", 16, HakiUI.INK_SOFT)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(note)
	else:
		var grid := _scroll_grid(column, 5)
		for id in ids:
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", 0)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_child(_icon_button(_gear_icon(String(id), 92, "x%d" % GameState.equipment_count(String(id))), 92, func():
				_gear_id = String(id)
				_build()
			))
			var used := GameState.equipment_item_use_count(String(id))
			var state := _ink("Đang mặc %d" % used if used > 0 else "Rảnh", 12, HakiUI.INK_SOFT if used > 0 else Color("3d7a1e"))
			state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(state)
			grid.add_child(cell)
	_footer(column)


func _footer(column: VBoxContainer) -> void:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	foot.add_child(HakiUI.beri_counter())
	foot.add_child(HakiUI.item_counter("gem_pickaxe", 84))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(space)
	var shop := HakiUI.button("CỬA HÀNG", "green", Vector2(130, 44), 14)
	shop.disabled = not GameState.is_feature_unlocked("shop")
	shop.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_SHOP))
	foot.add_child(shop)
	column.add_child(foot)


func _gear_detail(column: VBoxContainer) -> void:
	var item: Dictionary = GameData.EQUIPMENT[_gear_id]
	var slot := String(item["slot"])
	var worn := String(_worn().get(slot, "")) == _gear_id
	var data: Dictionary = GameState.equipment_socket_data(_selected_id, slot) if worn else {}
	var gems: Array = data.get("gems", [])
	var unlocked := int(data.get("unlocked", 1)) if worn else 0
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	column.add_child(head)
	head.add_child(_gear_icon(_gear_id, 112))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	head.add_child(info)
	info.add_child(_ink(String(item["name"]), 19))
	info.add_child(_ink("%s · %s" % [String(GameData.EQUIPMENT_RARITY_NAMES.get(String(item["rarity"]), "Cũ")), slot], 13, HakiUI.INK_SOFT))
	info.add_child(HakiUI.wrapped(_stat_text(GameState.equipment_effective_stats(_gear_id)), 15, Color("2f6d16")))
	if worn:
		var boosted := _with_percent(GameState.equipment_effective_stats(_gear_id))
		if not boosted.is_empty():
			info.add_child(HakiUI.wrapped("Tính cả %% của nhân vật: %s" % _stat_text(boosted), 13, HakiUI.INK_SOFT))
	var owners := _owners(_gear_id)
	info.add_child(HakiUI.wrapped("Đang mặc: " + owners if owners != "" else "Chưa ai mặc", 12, HakiUI.INK_SOFT))
	var sockets := GridContainer.new()
	sockets.columns = 3
	sockets.add_theme_constant_override("h_separation", 6)
	sockets.add_theme_constant_override("v_separation", 4)
	head.add_child(sockets)
	var first_empty := -1
	var has_gem := false
	for i in range(MAX_SOCKETS):
		var gem: Dictionary = gems[i] if i < gems.size() and gems[i] is Dictionary else {}
		if String(gem.get("type", "")) != "":
			has_gem = true
		elif i < unlocked and first_empty < 0:
			first_empty = i
		sockets.add_child(_socket(slot, i, gem, i < unlocked))
	var buttons := GridContainer.new()
	buttons.columns = 3
	buttons.add_theme_constant_override("h_separation", 8)
	buttons.add_theme_constant_override("v_separation", 6)
	column.add_child(buttons)
	if worn:
		_add_action(buttons, "THÁO", "red", true, func():
			GameState.equip_item(_selected_id, slot, "")
			_build()
		)
	else:
		_add_action(buttons, "TRANG BỊ", "green", true, _equip_current)
	var cost := GameState.equipment_upgrade_cost(_gear_id)
	var can_upgrade := cost > 0 and GameState.beri >= cost
	_add_action(buttons, "NÂNG 1 · %s" % HakiUI.number(cost) if cost > 0 else "ĐÃ TỐI ĐA", "green", can_upgrade, _upgrade.bind(1))
	_add_action(buttons, "NÂNG x10", "orange", can_upgrade, _upgrade.bind(10))
	_add_action(buttons, "KHẢM NGỌC", "green", worn and first_empty >= 0, func(): _open_gem_picker(slot, first_empty))
	var pick_cost := GameState.equipment_socket_unlock_cost(_selected_id, slot) if worn else 0
	_add_action(buttons, "MỞ Ô · %d CUỐC" % pick_cost if pick_cost > 0 else "MỞ Ô NGỌC", "orange", pick_cost > 0 and int(GameState.items.get("gem_pickaxe", 0)) >= pick_cost, func():
		GameState.unlock_equipment_gem_socket(_selected_id, slot)
		_build()
	)
	_add_action(buttons, "THÁO HẾT NGỌC", "red", has_gem, func():
		for i in range(unlocked):
			GameState.set_equipment_socket_gem(_selected_id, slot, i, "", 0)
		_build()
	)
	var box := HakiUI.inset(10.0, Color(0.36, 0.22, 0.11, 0.72))
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 3)
	scroll.add_child(lines)
	if not worn:
		lines.add_child(HakiUI.wrapped(_comparison(_gear_id, slot), 14, HakiUI.CREAM))
	_set_info(lines, item)
	_footer(column)


func _add_action(parent: Control, content: String, tone: String, enabled: bool, action: Callable) -> void:
	var button := HakiUI.button(content, tone, Vector2(0, 44), 14)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = not enabled
	button.pressed.connect(action)
	parent.add_child(button)


func _socket(slot: String, index: int, gem: Dictionary, open: bool) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(56, 56)
	var ring := UIKit.style(Color("3a2414") if open else Color("1d130c"), 28, Color("c79544") if open else Color("6d5335"), 3, 0.0)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, ring)
	if not open:
		button.disabled = true
		var lock := HakiUI.stat_icon("lock", 24)
		button.add_child(lock)
		_anchor(lock, 0.25, 0.25, 0.75, 0.75)
		return button
	var type := String(gem.get("type", ""))
	if type != "":
		var level := int(gem.get("level", 1))
		var art := GemIcon.make(type, level, Vector2(50, 50))
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var label := HakiUI.text("Lv%d" % level, 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		button.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -16
	else:
		var plus := HakiUI.text("+", 26, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		button.add_child(plus)
		plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(_open_gem_picker.bind(slot, index))
	return button


func _set_info(lines: VBoxContainer, item: Dictionary) -> void:
	var set_id := String(item.get("set_id", ""))
	var set_data: Dictionary = GameData.EQUIPMENT_SETS.get(set_id, {})
	if set_data.is_empty():
		lines.add_child(HakiUI.text("Món này không thuộc bộ nào.", 14, HakiUI.CREAM))
		return
	var count := int(GameState.character_equipment_set_counts(_selected_id).get(set_id, 0))
	lines.add_child(HakiUI.text("Bộ %s · đang mặc %d món" % [String(set_data.get("name", set_id)), count], 15, HakiUI.GOLD))
	var bonuses: Dictionary = set_data.get("bonuses", {})
	for threshold in bonuses:
		lines.add_child(HakiUI.wrapped("%d món: %s" % [int(threshold), _stat_text(bonuses[threshold])], 14, HakiUI.GREEN if count >= int(threshold) else Color("d9c4a2")))
	if bonuses.is_empty():
		lines.add_child(HakiUI.text("Bộ này chưa có chỉ số phụ.", 13, Color("d9c4a2")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	lines.add_child(row)
	for id in GameData.EQUIPMENT:
		if String(GameData.EQUIPMENT[id].get("set_id", "")) == set_id:
			var icon := HakiUI.gear_item(String(id), 60)
			icon.modulate = Color.WHITE if _worn().values().has(id) else Color(0.5, 0.46, 0.46)
			row.add_child(icon)


func _open_gem_picker(slot: String, index: int) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.z_index = 40
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := HakiUI.panel("wood_panel")
	overlay.add_child(panel)
	_anchor(panel, 0.5, 0.5, 0.5, 0.5)
	panel.offset_left = -290
	panel.offset_right = 290
	panel.offset_top = -200
	panel.offset_bottom = 200
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(HakiUI.text("KHẢM NGỌC · Ô %d" % (index + 1), 20, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := _scroll_grid(column, 5)
	var found := false
	for type in GameData.GEMS:
		if not GameState.equipment_gem_compatible(_selected_id, slot, String(type)):
			continue
		for level in range(GameData.GEM_LEVELS, 0, -1):
			var count := GameState.gem_count(String(type), level)
			if count <= 0:
				continue
			found = true
			var button := _icon_button(HakiUI.gem_item(String(type), level, 88, "Lv%d x%d" % [level, count]), 88, _set_gem.bind(slot, index, String(type), level))
			button.tooltip_text = String(GameData.GEMS[type]["name"])
			grid.add_child(button)
	if not found:
		column.add_child(HakiUI.wrapped("Không có ngọc hợp với món này. Ngọc phải cùng chỉ số với trang bị; ngọc bạo kích chỉ khảm được lên Nhẫn và Dây chuyền từ phẩm Cam trở lên.", 14, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	var gems: Array = GameState.equipment_socket_data(_selected_id, slot).get("gems", [])
	if index < gems.size() and gems[index] is Dictionary and String(gems[index].get("type", "")) != "":
		var remove := HakiUI.button("THÁO NGỌC", "red")
		remove.pressed.connect(_set_gem.bind(slot, index, "", 0))
		buttons.add_child(remove)
	var close := HakiUI.button("ĐÓNG", "orange")
	close.pressed.connect(overlay.queue_free)
	buttons.add_child(close)


func _set_gem(slot: String, index: int, type: String, level: int) -> void:
	var ok := GameState.set_equipment_socket_gem(_selected_id, slot, index, type, level)
	_build()
	if not ok:
		UIKit.toast(self, "Ngọc không hợp hoặc không còn trong túi.")


func _pet_page(column: VBoxContainer) -> void:
	if not GameState.is_feature_unlocked("pets"):
		column.add_child(_ink("Pet mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("pets"), 16))
		return
	if not GameData.PETS.has(_entry_id):
		_entry_id = GameState.pet_of(_selected_id)
		if _entry_id == "":
			_entry_id = String(GameData.PETS.keys()[0])
	var grid := _scroll_grid(column, 5)
	for id in GameData.PETS:
		var pet_level := int(GameState.pet_levels.get(id, 1))
		var pick := func():
			_entry_id = String(id)
			_build()
		var art := HakiUI.item_icon("res://assets/pets/%s.png" % id, "", 92, "Lv%d" % pet_level, false)
		var wearer := GameState.pet_owner(String(id))
		if wearer != "":
			# Chân dung nhỏ ở góc: ai đang mang pet này.
			var face := HakiUI.face(wearer, 34, false)
			art.add_child(face)
			face.position = Vector2(0, 0)
		grid.add_child(_icon_button(art, 92, pick, String(id) == _entry_id))
	var pet: Dictionary = GameData.PETS[_entry_id]
	var level := int(GameState.pet_levels.get(_entry_id, 1))
	var bonus := {}
	for stat in pet.get("per_level", {}):
		bonus[stat] = float(pet["per_level"][stat]) * level
	var holder := GameState.pet_owner(_entry_id)
	var active := holder == _selected_id
	var cost := int(GameData.PET_UPGRADE_COST.get(level, 0))
	var maxed := level >= GameData.PET_MAX_LEVEL
	var choose := func():
		GameState.equip_pet(_selected_id, "" if active else _entry_id)
		_build()
	var raise := func():
		GameState.upgrade_pet(_entry_id)
		_build()
	_entry_box(column, "%s · bậc %s · cấp %d" % [pet["name"], pet["tier"], level], "%s. %s" % [pet["role"], pet["description"]], "%s · %s" % ["Đang rảnh" if holder == "" else "%s đang mang" % GameData.char_name(holder), _stat_text(bonus)], [
		["GỠ RA" if active else ("MANG THEO" if holder == "" else "CHUYỂN SANG"), "red" if active else "green", true, choose],
		["ĐÃ TỐI ĐA" if maxed else "NÂNG · %s BERI" % HakiUI.number(cost), "orange", not maxed and GameState.beri >= cost, raise],
	])
	_footer(column)


func _fruit_page(column: VBoxContainer) -> void:
	var eaten_id := String(GameState.devil_fruits_equipped.get(_selected_id, ""))
	if not GameData.DEVIL_FRUITS.has(_entry_id):
		_entry_id = eaten_id if GameData.DEVIL_FRUITS.has(eaten_id) else String(GameData.DEVIL_FRUITS.keys()[0])
	var grid := _scroll_grid(column, 5)
	for id in GameData.DEVIL_FRUITS:
		var count := int(GameState.devil_fruit_inventory.get(id, 0))
		var art := HakiUI.item_icon(String(GameData.DEVIL_FRUITS[id]["icon"]), "purple", 92, "x%d" % count)
		if count <= 0 and eaten_id != String(id):
			art.modulate = Color(0.5, 0.5, 0.5)
		var pick := func():
			_entry_id = String(id)
			_build()
		grid.add_child(_icon_button(art, 92, pick, String(id) == _entry_id))
	var fruit: Dictionary = GameData.DEVIL_FRUITS[_entry_id]
	var eaten := eaten_id == _entry_id
	var chests := int(GameState.items.get("devil_fruit_chest", 0))
	var toggle := func():
		GameState.equip_devil_fruit(_selected_id, "" if eaten else _entry_id)
		_build()
	_entry_box(column, String(fruit["name"]), String(fruit["description"]), _stat_text(fruit["stats"]), [
		["GỠ RA" if eaten else "TRANG BỊ", "red" if eaten else "green", eaten or int(GameState.devil_fruit_inventory.get(_entry_id, 0)) > 0, toggle],
		["MỞ RƯƠNG · CÒN %d" % chests, "orange", chests > 0, _open_fruit_chest],
	])
	_footer(column)


func _open_fruit_chest() -> void:
	var result := GameState.open_item("devil_fruit_chest")
	if not result.has("fruit_id"):
		return
	_entry_id = String(result["fruit_id"])
	_build()
	var fruit: Dictionary = GameData.DEVIL_FRUITS[_entry_id]
	HakiUI.congrats(self, [{"icon": HakiUI.item_icon(String(fruit["icon"]), "purple", 110), "name": String(fruit["name"])}])


func _entry_box(column: VBoxContainer, title: String, about: String, stats: String, actions: Array) -> void:
	var box := HakiUI.inset(10.0, Color(0.36, 0.22, 0.11, 0.85))
	column.add_child(box)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 4)
	box.add_child(lines)
	lines.add_child(HakiUI.text(title, 18, HakiUI.GOLD))
	lines.add_child(HakiUI.wrapped(about, 13, HakiUI.CREAM))
	lines.add_child(HakiUI.wrapped(stats, 15, HakiUI.GREEN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	lines.add_child(row)
	for action in actions:
		_add_action(row, action[0], action[1], action[2], action[3])


# ----------------------------------------------------------------------
#  Thao tác và chữ
# ----------------------------------------------------------------------
func _equip_current() -> void:
	var item_id := _gear_id
	var slot := String(GameData.EQUIPMENT[item_id]["slot"])
	if GameState.equipment_item_use_count(item_id) < GameState.equipment_count(item_id):
		GameState.equip_item(_selected_id, slot, item_id)
		_build()
		return
	var source := ""
	for character_id in GameState.equipment:
		if String(GameState.equipment[character_id].get(slot, "")) == item_id:
			source = String(character_id)
			break
	if source == "":
		UIKit.toast(self, "Món này đã được dùng hết số bản sở hữu.")
		return
	HakiUI.confirm(
		self,
		"CHUYỂN TRANG BỊ",
		"Chuyển %s từ %s sang %s?" % [GameData.EQUIPMENT[item_id]["name"], GameData.char_name(source), GameData.char_name(_selected_id)],
		func():
			GameState.equip_item(source, slot, "")
			GameState.equip_item(_selected_id, slot, item_id)
			_build(),
		"CHUYỂN",
		"KHÔNG",
		false
	)


func _upgrade(times: int) -> void:
	var gained := 0
	for _i in range(times):
		if not GameState.upgrade_equipment(_gear_id):
			break
		gained += 1
	_build()
	UIKit.toast(self, "%s lên %d cấp, hiện +%d." % [GameData.EQUIPMENT[_gear_id]["name"], gained, GameState.equipment_enhancement_level(_gear_id)])


func _quick_equip() -> void:
	for slot in GameData.EQUIPMENT_SLOTS:
		var current := String(_worn().get(slot, ""))
		var best := current
		for item_id in GameData.equipment_ids_for_slot(String(slot)):
			var id := String(item_id)
			if GameState.equipment_count(id) > GameState.equipment_item_use_count(id) and _gear_score(id) > _gear_score(best):
				best = id
		if best != current:
			GameState.equip_item(_selected_id, String(slot), best)
	_build()
	UIKit.toast(self, "Đã mặc các món tốt nhất đang rảnh.")


func _gear_score(item_id: String) -> int:
	var score := 0
	for value in GameState.equipment_effective_stats(item_id).values():
		score += int(value)
	return score


func _quick_remove() -> void:
	for slot in GameData.EQUIPMENT_SLOTS:
		GameState.equip_item(_selected_id, String(slot), "")
	_gear_id = ""
	_build()


func _owners(item_id: String) -> String:
	var names: Array[String] = []
	for character_id in GameState.equipment:
		if GameState.equipment[character_id].values().has(item_id):
			names.append(GameData.char_name(String(character_id)))
	return ", ".join(names)


func _comparison(item_id: String, slot: String) -> String:
	var current := String(_worn().get(slot, ""))
	if current == "":
		return "Ô %s đang trống." % slot
	var candidate: Dictionary = GameState.equipment_effective_stats(item_id)
	var worn: Dictionary = GameState.equipment_effective_stats(current)
	var parts: Array[String] = []
	for stat in STAT_LABELS:
		var delta := float(candidate.get(stat, 0)) - float(worn.get(stat, 0))
		if not is_zero_approx(delta):
			parts.append("%s %s%d" % [STAT_LABELS[stat], "+" if delta > 0 else "", roundi(delta)])
	return "So với %s: %s" % [GameData.EQUIPMENT[current]["name"], " · ".join(parts) if not parts.is_empty() else "bằng nhau"]


## HP/ATK/MAG/DEF của món đồ sau khi nhân % của nhân vật (ngọc %, đột phá, thiên phú...); rỗng nếu không có % nào.
func _with_percent(stats: Dictionary) -> Dictionary:
	var percent: Dictionary = GameState.character_percent_bonus(_selected_id)
	var result := {}
	var changed := false
	for stat in ["hp", "atk", "mag", "def"]:
		var value := float(stats.get(stat, 0.0))
		if value < 1.0:
			continue
		result[stat] = value * (1.0 + float(percent.get(stat, 0.0)))
		changed = changed or float(percent.get(stat, 0.0)) > 0.0
	return result if changed else {}


func _stat_text(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in STAT_LABELS:
		var value := float(stats.get(stat, 0.0))
		if is_zero_approx(value):
			continue
		# HP/ATK/MAG/DEF dưới 1 là hệ số phần trăm (trái ác quỷ, thưởng bộ).
		if stat in PERCENT_STATS or absf(value) < 1.0:
			parts.append("%s +%s%%" % [STAT_LABELS[stat], String.num(value * 100.0, 1).trim_suffix(".0").replace(".", ",")])
		else:
			parts.append("%s +%d" % [STAT_LABELS[stat], roundi(value)])
	return " · ".join(parts)
