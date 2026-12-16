extends Control
## Bố trận: 6 vị trí 2 x 3. Cột trái (ô 0–2) là hàng sau, cột phải (ô 3–5) là hàng trước.

const SECONDARY := [["spd", "Tốc độ"], ["crit", "Bạo kích"], ["crit_dmg", "ST bạo kích"], ["accuracy", "Chính xác"], ["evasion", "Né"], ["effect_res", "Kháng hiệu ứng"]]

var _selected_slot := 0
var _scroll := 0
var _rail: ScrollContainer


func _ready() -> void:
	GameState.pending_battle = {}
	_build()


func _build() -> void:
	if is_instance_valid(_rail):
		_scroll = _rail.scroll_vertical
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tabs := [
		{"text": "BỐ TRẬN", "active": true, "action": Callable()},
		{"text": "CỔ VŨ", "active": false, "action": func(): SceneManager.change_scene(GameData.SCENE_SUPPORT_FORMATION)},
	]
	var content := HakiUI.screen(self, tabs, [HakiUI.coin_counter(), HakiUI.beri_counter()], _leave)
	HakiUI.anchor(content, _roster(), 0.0, 0.0, 0.118, 1.0)
	HakiUI.anchor(content, _field(), 0.15, 0.0, 0.60, 1.0)
	HakiUI.anchor(content, _detail(), 0.615, 0.0, 1.0, 1.0)


func _leave() -> void:
	SceneManager.change_scene(GameData.SCENE_LOBBY)


func _roster() -> Control:
	var parts := HeroCard.rail()
	_rail = parts[0]
	var ids: Array = GameState.owned.keys()
	ids.sort_custom(func(a, b): return GameState.calcCharacterCP(String(a)) > GameState.calcCharacterCP(String(b)))
	for id in ids:
		var card := HeroCard.portrait(String(id), 94, GameState.team.has(id))
		card.pressed.connect(_assign.bind(_selected_slot, String(id)))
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
	for row in range(3):
		for slot in [row, row + 3]:
			var id := _at(slot)
			var card := HeroCard.place(slot, id, slot == _selected_slot, "", 96.0)
			card.pressed.connect(func():
				_selected_slot = slot
				_build()
			)
			card.dropped.connect(_assign)
			if id != "":
				var pet_id := GameState.pet_of(id)
				if pet_id != "" and GameData.PETS.has(pet_id):
					var pet_badge := PanelContainer.new()
					pet_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
					pet_badge.add_theme_stylebox_override("panel", UIKit.style(Color(0.12, 0.06, 0.02, 0.88), 8, HakiUI.GOLD, 2, 2.0))
					pet_badge.add_child(HakiUI.picture("res://assets/pets/%s.png" % pet_id, Vector2(32, 32)))
					card.add_child(pet_badge)
					pet_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
					pet_badge.offset_left = -44
					pet_badge.offset_right = -8
					pet_badge.offset_top = 8
					pet_badge.offset_bottom = 44
				var role := HakiUI.text(GameData.battle_role_name(id), 12, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
				card.add_child(role)
				role.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
				role.offset_top = -28
				role.offset_bottom = -8
				role.offset_right = -14
			grid.add_child(card)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	column.add_child(foot)
	var power := HakiUI.power(GameState.calcTeamCP(GameState.team), 20)
	power.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(power)
	foot.add_child(HakiUI.text("Ra trận: %d / %d" % [GameState.team.size(), GameData.TEAM_SIZE_MAX], 14, HakiUI.CREAM))
	var auto_btn := HakiUI.button("TỰ XẾP ĐỘI", "orange", Vector2(142, 44), 13)
	auto_btn.pressed.connect(func():
		GameState.auto_assign_best_team()
		_build()
		UIKit.toast(self, "Đã tự xếp đội mạnh nhất (Tank hàng trước, DPS/Hỗ trợ hàng sau)!")
	)
	foot.add_child(auto_btn)
	return column


func _detail() -> Control:
	var panel := HakiUI.panel("wood_panel")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var id := _at(_selected_slot)
	if id != "":
		column.add_child(_hero_info(id))
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 6)
		column.add_child(buttons)
		for entry in [["HỒ SƠ", "green", _open_profile.bind(id)], ["TRANG BỊ", "orange", _open_equipment], ["RỜI ĐỘI", "red", _remove]]:
			var button := HakiUI.button(entry[0], entry[1], Vector2(0, 44), 14)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(entry[2])
			buttons.add_child(button)
	else:
		var note := HakiUI.wrapped("Ô này đang trống.\nBấm hoặc kéo một nhân vật từ cột bên trái vào đây.", 17, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		note.custom_minimum_size.y = 200
		column.add_child(note)
	column.add_child(HakiUI.text("CỘNG HƯỞNG", 18, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	var summaries: Array = GameState.resonance_summary(GameState.team)
	summaries.sort_custom(func(a, b): return int(a["tier"]) > int(b["tier"]))
	for entry in summaries:
		var active := int(entry["tier"]) > 0
		list.add_child(HakiUI.text("%s · %d người" % [entry["name"], int(entry["count"])], 15, HakiUI.CREAM if active else HakiUI.MUTED))
		list.add_child(HakiUI.wrapped(_bonus_text(entry.get("bonus", {})) if active else "Cần %d người để kích hoạt" % int(entry["next_tier"]), 13, HakiUI.GREEN if active else HakiUI.MUTED))
	if summaries.is_empty():
		list.add_child(HakiUI.wrapped("Đội chưa có nhóm cộng hưởng nào.", 14, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return panel


func _hero_info(id: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 0)
	row.add_child(stats)
	var final: Dictionary = GameState.final_stats(id)
	for stat in ["hp", "atk", "mag", "def"]:
		stats.add_child(_line(stat.to_upper(), HakiUI.number(roundi(float(final.get(stat, 0.0))))))
	for entry in SECONDARY:
		var stat := String(entry[0])
		var value := float(final.get(stat, 0.0))
		stats.add_child(_line(entry[1], str(roundi(value)) if stat == "spd" else ("%.1f%%" % (value * 100.0)).replace(".", ",")))
	row.add_child(HakiUI.hero_paper(id))
	return row


func _line(title: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(HakiUI.text(title + ":", 14, HakiUI.CREAM))
	row.add_child(HakiUI.text(value, 14, HakiUI.GOLD))
	return row


func _bonus_text(bonus: Dictionary) -> String:
	var names := {"hp": "HP", "atk": "ATK", "mag": "MAG", "def": "DEF"}
	for entry in SECONDARY:
		names[entry[0]] = entry[1]
	var parts: Array[String] = []
	for stat in bonus:
		parts.append("%s +%s%%" % [names.get(stat, String(stat).to_upper()), String.num(float(bonus[stat]) * 100.0, 1).trim_suffix(".0").replace(".", ",")])
	return " · ".join(parts)


func _at(slot: int) -> String:
	return String(GameState.team_positions[slot]) if slot < GameState.team_positions.size() else ""


func _assign(slot: int, id: String) -> void:
	if not GameState.assign_team_slot(slot, id):
		UIKit.toast(self, "Không đặt được nhân vật này vào đội.")
		return
	_selected_slot = slot
	_build()


func _remove() -> void:
	if not GameState.toggle_team_member(_at(_selected_slot)):
		UIKit.toast(self, "Đội cần ít nhất một người.")
		return
	_build()


func _open_profile(id: String) -> void:
	GameState.selected_character = id
	SceneManager.change_scene(GameData.SCENE_CHARACTER)


func _open_equipment() -> void:
	if not GameState.is_feature_unlocked("equipment"):
		UIKit.toast(self, "Trang bị mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("equipment"))
		return
	SceneManager.change_scene(GameData.SCENE_EQUIPMENT)
