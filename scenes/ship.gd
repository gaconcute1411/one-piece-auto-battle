extends Control
## Tàu: 15 chỗ thuyền viên, nâng cấp bằng gỗ, lên bậc sao bằng gỗ và coin. Số liệu: ShipData.

const GUIDE_UI := preload("res://scripts/ui/guide_ui.gd")
const STAT_NAMES := {"atk": "ATK", "mag": "MAG", "def": "DEF", "hp": "HP"}

var _selected := -1     # ô đang chọn để xếp người; -1 = ô trống đầu tiên


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var content := HakiUI.titled_screen(self, "TÀU", [HakiUI.coin_counter(), HakiUI.item_counter("ship_blueprint", 92), HakiUI.item_counter("wood", 122)], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	var base_pct := String.num(ShipData.CREW_RATE_BASE * 100.0, 1).trim_suffix(".0")
	var max_pct := String.num(ShipData.CREW_RATE_MAX * 100.0, 1).trim_suffix(".0")
	GUIDE_UI.add_help_button(self, "LUẬT HỆ THỐNG TÀU", [
		"Tàu có tối đa %d chỗ thuyền viên (mở sẵn %d chỗ). Mỗi chỗ mới mở theo mốc mỗi %d cấp tàu và cần 1 Bản vẽ tàu." % [ShipData.SLOTS, ShipData.FREE_SLOTS, ShipData.SLOT_LEVEL_STEP],
		"Mỗi thuyền viên góp từ %s%% đến %s%% chỉ số cho cả đội chính. Nhân vật trong đội chính không thể lên tàu." % [base_pct, max_pct],
		"Nâng cấp tàu tốn gỗ; cứ mỗi 10 cấp (cấp 11, 21, 31...) nhận thưởng chỉ số gấp %d lần cấp thường." % ShipData.MILESTONE_MULT,
		"Tàu có %d bậc sao: lên bậc mở khóa thêm chỉ số mới (ATK → MAG → DEF → HP → dòng đặc biệt ở bậc %d sao)." % [ShipData.TIERS.size(), ShipData.TIERS.size()],
	])
	HakiUI.anchor(content, _crew_list(), 0.0, 0.0, 0.118, 1.0)
	HakiUI.anchor(content, _slots(), 0.15, 0.0, 0.66, 0.655)
	HakiUI.anchor(content, _ship_panel(), 0.675, 0.0, 1.0, 0.655)
	HakiUI.anchor(content, _stats_panel(), 0.15, 0.675, 1.0, 1.0)


func _crew_list() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	var ids: Array = GameState.owned.keys().filter(func(id): return not GameState.team.has(id) and not GameState.ship_crew.has(id))
	ids.sort_custom(func(a, b): return GameState.calcCharacterCP(String(a)) > GameState.calcCharacterCP(String(b)))
	for id in ids:
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(92, 92)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.tooltip_text = GameData.char_name(String(id))
		button.add_child(HakiUI.face(String(id), 92))
		button.pressed.connect(_assign.bind(String(id)))
		column.add_child(button)
	if ids.is_empty():
		column.add_child(HakiUI.wrapped("Hết người rảnh", 13, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return scroll


func _slots() -> Control:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for slot in range(ShipData.SLOTS):
		var id := String(GameState.ship_crew[slot]) if slot < GameState.ship_crew.size() else ""
		var open := slot < GameState.ship_slots
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(100, 108)
		var skin := "card" if id != "" else "card_empty"
		button.add_theme_stylebox_override("normal", HakiUI.box(skin))
		button.add_theme_stylebox_override("hover", HakiUI.box(skin, Color(1.2, 1.2, 1.2)))
		button.add_theme_stylebox_override("pressed", HakiUI.box(skin))
		var centre := CenterContainer.new()
		centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.add_child(centre)
		if id != "":
			centre.add_child(UIKit.character_view(id, 74.0, Vector2(84, 92)))
			button.tooltip_text = "%s · bấm để rời tàu" % GameData.char_name(id)
			button.pressed.connect(func():
				GameState.set_ship_crew(slot, "")
				_selected = slot
				_build()
			)
		elif open:
			centre.add_child(HakiUI.text("+", 40, HakiUI.GOLD))
			button.tooltip_text = "Chọn ô này rồi bấm nhân vật bên trái"
			button.pressed.connect(func():
				_selected = slot
				_build()
			)
		else:
			var column := VBoxContainer.new()
			column.add_theme_constant_override("separation", 0)
			column.add_child(HakiUI.stat_icon("lock", 40))
			var ready := slot == GameState.ship_slots and GameState.ship_level >= ShipData.slot_level(slot)
			column.add_child(HakiUI.text("MỞ" if ready else "Lv %d" % ShipData.slot_level(slot), 14, HakiUI.GREEN if ready else HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			centre.add_child(column)
			button.pressed.connect(_unlock_slot.bind(slot))
		UIKit.ignore_mouse(centre)
		if slot == _selected:
			HakiUI.select_glow(button)
		grid.add_child(button)
	return grid


func _ship_panel() -> Control:
	var tier := ShipData.tier(GameState.ship_stars)
	var panel := HakiUI.panel("wood_panel")
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	var art := HakiUI.picture(String(tier["icon"]), Vector2(190, 178))
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(art)
	column.add_child(HakiUI.stars(GameState.ship_stars, 5, 28))
	var maxed := GameState.ship_level >= int(tier["max_level"])
	var cost_row := HBoxContainer.new()
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_row.add_theme_constant_override("separation", 6)
	column.add_child(cost_row)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	if not maxed:
		var cost := GameState.ship_level_cost()
		var enough := int(GameState.items.get("wood", 0)) >= cost
		cost_row.add_child(HakiUI.picture(String(GameData.ITEMS["wood"]["icon"]), Vector2(26, 26)))
		cost_row.add_child(HakiUI.text(HakiUI.number(cost), 16, HakiUI.GREEN if enough else HakiUI.RED))
		for times in [1, 10]:
			var up := HakiUI.button("NÂNG CẤP" if times == 1 else "NÂNG x10", "green", Vector2(132, 46))
			up.disabled = not enough
			up.pressed.connect(_upgrade.bind(times))
			buttons.add_child(up)
	elif GameState.ship_stars < ShipData.TIERS.size():
		cost_row.add_child(HakiUI.text("Đã đạt cấp tối đa của bậc này", 14, HakiUI.GOLD))
		var promote := HakiUI.button("ĐÓNG TÀU MỚI", "orange", Vector2(190, 48), 17)
		promote.pressed.connect(_open_promotion)
		buttons.add_child(promote)
	else:
		cost_row.add_child(HakiUI.text("Tàu đã đạt cấp cao nhất", 16, HakiUI.GOLD))
	return panel


func _stats_panel() -> Control:
	var panel := HakiUI.inset(12.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	var bonus := GameState.ship_team_bonus()
	var unlocked := ShipData.unlocked_stats(GameState.ship_stars)
	for i in range(4):
		var stat := String(ShipData.TIERS[i]["stat"])
		if unlocked.has(stat):
			left.add_child(HakiUI.stat_value(stat, "+%s %s cho đội chính" % [HakiUI.number(int(bonus[stat])), STAT_NAMES[stat]], 15))
		else:
			left.add_child(HakiUI.stat_value(stat, "Cần %s (%d sao)" % [ShipData.TIERS[i]["name"], i + 1], 15, HakiUI.RED))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.35
	right.add_theme_constant_override("separation", 1)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	right.add_child(HakiUI.text("%s  Lv%d / %d" % [ShipData.tier(GameState.ship_stars)["name"], GameState.ship_level, int(ShipData.tier(GameState.ship_stars)["max_level"])], 21, HakiUI.GOLD))
	right.add_child(HakiUI.text("Thuyền viên: %d / %d chỗ · góp %s%% chỉ số mỗi người" % [GameState.ship_crew.filter(func(id): return id != "").size(), GameState.ship_slots, String.num(ShipData.crew_rate(GameState.ship_level) * 100.0, 2).replace(".", ",")], 14))
	var to_next := 10 - (GameState.ship_level - 1) % 10
	right.add_child(HakiUI.text("Mốc chỉ số lớn kế tiếp: cấp %d" % (GameState.ship_level + to_next), 14))
	right.add_child(HakiUI.wrapped(_special_text(), 14, HakiUI.GREEN if GameState.ship_stars == 5 else HakiUI.MUTED))
	return panel


func _special_text() -> String:
	if GameState.ship_stars < ShipData.TIERS.size():
		return "Bậc 5 sao: cứ 10 cấp nhận một dòng chỉ số đặc biệt."
	var totals := ShipData.special_totals(GameState.ship_level, GameState.ship_stars)
	var parts: Array[String] = []
	for line in ShipData.SPECIALS:
		if totals.has(line["key"]):
			parts.append("%s %s%d%%" % [line["text"], "-" if int(line["sign"]) < 0 else "+", roundi(float(totals[line["key"]]) * 100.0)])
	return " · ".join(parts) if not parts.is_empty() else "Dòng đặc biệt đầu tiên mở ở cấp %d." % (int(ShipData.TIERS[3]["max_level"]) + 10)


func _assign(id: String) -> void:
	var slot := _selected
	if slot < 0 or slot >= GameState.ship_slots or String(GameState.ship_crew[slot]) != "":
		slot = GameState.ship_crew.slice(0, GameState.ship_slots).find("")
	if slot < 0:
		UIKit.toast(self, "Các chỗ đã mở đều có người. Bấm một người trên tàu để họ rời chỗ.")
		return
	if GameState.set_ship_crew(slot, id):
		_selected = -1
		_build()


func _unlock_slot(slot: int) -> void:
	if GameState.ship_level < ShipData.slot_level(slot):
		UIKit.toast(self, "Chỗ này mở khi tàu đạt cấp %d." % ShipData.slot_level(slot))
	elif slot != GameState.ship_slots:
		UIKit.toast(self, "Hãy mở các chỗ phía trước trước.")
	elif not GameState.unlock_ship_slot():
		UIKit.toast(self, "Cần 1 Bản vẽ tàu. Nhận ở boss cuối chương và mỗi 10 tầng Impel Down.")
	else:
		_build()
		UIKit.toast(self, "Đã mở thêm một chỗ thuyền viên.")


func _upgrade(times: int) -> void:
	var gained := GameState.upgrade_ship(times)
	_build()
	UIKit.toast(self, "Tàu lên %d cấp, hiện cấp %d." % [gained, GameState.ship_level])


func _open_promotion() -> void:
	var now := ShipData.tier(GameState.ship_stars)
	var next := ShipData.tier(GameState.ship_stars + 1)
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.66)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 40
	add_child(overlay)
	var panel := HakiUI.panel("wood_panel")
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -340
	panel.offset_right = 340
	panel.offset_top = -200
	panel.offset_bottom = 220
	overlay.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)
	var compare := HBoxContainer.new()
	compare.alignment = BoxContainer.ALIGNMENT_CENTER
	compare.add_theme_constant_override("separation", 24)
	column.add_child(compare)
	for i in range(2):
		var tier: Dictionary = now if i == 0 else next
		var side := HakiUI.inset(10.0)
		side.custom_minimum_size = Vector2(250, 0)
		var lines := VBoxContainer.new()
		lines.add_child(HakiUI.text(String(tier["name"]), 18, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		lines.add_child(HakiUI.picture(String(tier["icon"]), Vector2(130, 130)))
		lines.add_child(HakiUI.stars(GameState.ship_stars + i, 5, 22))
		lines.add_child(HakiUI.text("Cấp tối đa %d" % int(tier["max_level"]), 14, HakiUI.CREAM if i == 0 else HakiUI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
		var gain := "Dòng đặc biệt mỗi 10 cấp" if tier["stat"] == "special" else "Mở chỉ số %s" % STAT_NAMES[tier["stat"]]
		lines.add_child(HakiUI.text(gain, 14, HakiUI.CREAM if i == 0 else HakiUI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
		side.add_child(lines)
		compare.add_child(side)
		if i == 0:
			compare.add_child(HakiUI.picture("res://assets/ui/arrow.png", Vector2(34, 60)))
	var cost := HBoxContainer.new()
	cost.alignment = BoxContainer.ALIGNMENT_CENTER
	cost.add_theme_constant_override("separation", 8)
	column.add_child(cost)
	var wood := int(GameState.items.get("wood", 0))
	cost.add_child(HakiUI.picture(String(GameData.ITEMS["wood"]["icon"]), Vector2(30, 30)))
	cost.add_child(HakiUI.text("%s / %s" % [HakiUI.number(wood), HakiUI.number(int(next["wood"]))], 16, HakiUI.GREEN if wood >= int(next["wood"]) else HakiUI.RED))
	cost.add_child(HakiUI.picture("res://assets/currency/coin_vang.png", Vector2(30, 30)))
	cost.add_child(HakiUI.text("%s / %s" % [HakiUI.number(GameState.coins), HakiUI.number(int(next["coins"]))], 16, HakiUI.GREEN if GameState.coins >= int(next["coins"]) else HakiUI.RED))
	var go := HakiUI.button("ĐÓNG TÀU", "green", Vector2(180, 48), 17)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.disabled = not GameState.can_promote_ship()
	go.pressed.connect(func():
		if GameState.promote_ship():
			_build()
			HakiUI.congrats(self, [{"icon": HakiUI.picture(String(ShipData.tier(GameState.ship_stars)["icon"]), Vector2(170, 160)), "name": ShipData.tier(GameState.ship_stars)["name"]}], Callable(), "TÀU MỚI")
	)
	column.add_child(go)
	var close := HakiUI.close_button(overlay.queue_free)
	close.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	close.position = Vector2(310, -225)
	overlay.add_child(close)
	close.offset_left = 305
	close.offset_top = -225
	close.offset_right = 363
	close.offset_bottom = -167
