extends Control
## Tháp Impel Down: 100 tầng chia 5 khu. Chỉ đánh được tầng kế tiếp; tầng đã qua xem lại được. Số liệu: TowerData.

const GUIDE_UI := preload("res://scripts/ui/guide_ui.gd")

var _floor := 1


func _ready() -> void:
	_floor = GameState.next_tower_floor()
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var content := HakiUI.titled_screen(self, "IMPEL DOWN", [HakiUI.coin_counter(), HakiUI.beri_counter(), HakiUI.item_counter("wood", 122)], func(): GameState.open_activities("activities"))
	GUIDE_UI.add_help_button(self, "LUẬT THÁP IMPEL DOWN", [
		"Tháp gồm %d tầng chia thành %d khu (%d tầng mỗi khu), mỗi khu có luật địa ngục riêng." % [TowerData.FLOORS, TowerData.ZONES.size(), TowerData.FLOORS_PER_ZONE],
		"Không tốn năng lượng và có thể thử lại thoải mái; chỉ đánh được tầng kế tiếp, tầng đã qua chỉ nhận thưởng lần đầu.",
		"Có %d tầng Boss ở mỗi mốc chia hết cho 10, thưởng gỗ và Bản vẽ tàu để mở thêm chỗ thuyền viên." % TowerData.BOSSES.size(),
	])
	HakiUI.anchor(content, _zones(), 0.0, 0.0, 0.128, 1.0)
	HakiUI.anchor(content, _floors(), 0.15, 0.0, 0.50, 1.0)
	HakiUI.anchor(content, _detail(), 0.515, 0.0, 1.0, 1.0)


func _zones() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	var current := TowerData.zone_index(_floor)
	for i in range(TowerData.ZONES.size()):
		var zone: Dictionary = TowerData.ZONES[i]
		var first := i * TowerData.FLOORS_PER_ZONE + 1
		var open := GameState.next_tower_floor() >= first
		var button := HakiUI.button("%s\n%d–%d" % [zone["name"], first, first + TowerData.FLOORS_PER_ZONE - 1], "orange" if i == current else "red", Vector2(0, 92), 13)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.disabled = not open
		button.pressed.connect(func():
			_floor = clampi(GameState.next_tower_floor(), first, first + TowerData.FLOORS_PER_ZONE - 1)
			_build()
		)
		column.add_child(button)
	return column


func _floors() -> Control:
	var zone := TowerData.zone_index(_floor)
	var first := zone * TowerData.FLOORS_PER_ZONE + 1
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.add_child(HakiUI.text("%s · đã vượt %d / %d tầng" % [TowerData.ZONES[zone]["name"], GameState.tower_floor, TowerData.FLOORS], 17, HakiUI.GOLD))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for floor_number in range(first, first + TowerData.FLOORS_PER_ZONE):
		var info := TowerData.floor_info(floor_number)
		var cleared := floor_number <= GameState.tower_floor
		var next := floor_number == GameState.tower_floor + 1
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var skin := "card" if cleared or next else "card_empty"
		var tint := Color(0.72, 0.72, 0.72) if cleared else Color.WHITE
		button.add_theme_stylebox_override("normal", HakiUI.box(skin, tint))
		button.add_theme_stylebox_override("hover", HakiUI.box(skin, Color(1.2, 1.2, 1.2)))
		button.add_theme_stylebox_override("pressed", HakiUI.box(skin, tint))
		var centre := CenterContainer.new()
		button.add_child(centre)
		centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -2)
		centre.add_child(box)
		if bool(info["boss"]):
			box.add_child(HakiUI.face(String(info["enemies"][0]), 54, false))
			button.tooltip_text = "Boss: %s" % GameData.char_name(String(info["enemies"][0]))
		else:
			box.add_child(HakiUI.text(str(floor_number), 24, HakiUI.GOLD if next else (HakiUI.CREAM if cleared else HakiUI.MUTED), HORIZONTAL_ALIGNMENT_CENTER))
		var state := "Đã qua" if cleared else ("Đánh" if next else ("Tinh anh" if bool(info["elite"]) else ""))
		if bool(info["boss"]):
			state = "%d · %s" % [floor_number, "Đã qua" if cleared else "Boss"]
		if state != "":
			box.add_child(HakiUI.text(state, 12, HakiUI.GREEN if cleared or next else HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		UIKit.ignore_mouse(centre)
		if floor_number == _floor:
			HakiUI.select_glow(button)
		button.pressed.connect(func():
			_floor = floor_number
			_build()
		)
		grid.add_child(button)
	return column


func _detail() -> Control:
	var info := TowerData.floor_info(_floor)
	var zone: Dictionary = TowerData.ZONES[int(info["zone"])]
	var panel := HakiUI.panel("wood_panel")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	var kind := "Boss %s" % GameData.char_name(String(info["enemies"][0])) if bool(info["boss"]) else ("Tinh anh" if bool(info["elite"]) else "Đội %s" % String(info["pattern"]).to_lower())
	column.add_child(HakiUI.text("TẦNG %d · %s" % [_floor, kind], 21, HakiUI.GOLD))
	column.add_child(HakiUI.wrapped(String(zone["intro"]), 14, HakiUI.CREAM))
	column.add_child(HakiUI.enemy_row(info["enemies"], 76))
	var law: Dictionary = BattleRules.ZONES[String(info["rule"])]
	column.add_child(HakiUI.wrapped("Luật khu: %s" % law["description"], 14, HakiUI.CREAM))
	if String(info["boss_rule"]) != "":
		var boss_law: Dictionary = BattleRules.BOSS_RULES[String(info["boss_rule"])]
		column.add_child(HakiUI.wrapped("%s: %s" % [boss_law["name"], boss_law["description"]], 14, HakiUI.RED))
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	column.add_child(HakiUI.text("Thưởng lần đầu vượt tầng", 15, HakiUI.GOLD))
	column.add_child(HakiUI.reward_row(TowerData.reward(_floor), 62))
	var mine := GameState.calcTeamCP(GameState.team)
	var need := GameState.recommended_tower_cp(_floor)
	var compare := HBoxContainer.new()
	compare.add_theme_constant_override("separation", 10)
	column.add_child(compare)
	compare.add_child(HakiUI.stat_value("power", "Đội bạn %s" % HakiUI.number(mine), 15, HakiUI.GREEN if mine >= need else HakiUI.RED))
	compare.add_child(HakiUI.text("Đội địch %s" % HakiUI.number(need), 15, HakiUI.CREAM))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var team := HakiUI.button("ĐỘI HÌNH", "green", Vector2(0, 48), 16)
	team.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	team.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_FORMATION))
	buttons.add_child(team)
	var playable := _floor == GameState.tower_floor + 1
	var fight := HakiUI.button("XUỐNG TẦNG %d" % _floor if playable else ("ĐÃ VƯỢT QUA" if _floor <= GameState.tower_floor else "CHƯA TỚI"), "orange", Vector2(0, 48), 16)
	fight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fight.disabled = not playable or not GameState.has_valid_team()
	fight.pressed.connect(func():
		if not GameState.begin_battle("tower", _floor):
			UIKit.toast(self, "Chưa vào được tầng này.")
	)
	buttons.add_child(fight)
	return panel
