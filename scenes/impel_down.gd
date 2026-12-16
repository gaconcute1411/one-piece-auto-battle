extends Control
## Tháp Impel Down: 100 tầng chia 5 khu. Chỉ đánh được tầng kế tiếp; tầng đã qua xem lại được. Số liệu: TowerData.

const GUIDE_UI := preload("res://scripts/ui/guide_ui.gd")
const ZONE_THEMES := [
	{"short": "Hồng Liên", "accent": Color("d94848"), "bg": Color("2b1010", 0.90), "tone": "red"},
	{"short": "Mãnh Thú", "accent": Color("5fa14d"), "bg": Color("132414", 0.90), "tone": "green"},
	{"short": "Đói Khát", "accent": Color("d9ae4e"), "bg": Color("261e0e", 0.90), "tone": "orange"},
	{"short": "Nhiệt Ngục", "accent": Color("f06d24"), "bg": Color("2e1408", 0.90), "tone": "orange"},
	{"short": "Băng Ngục", "accent": Color("5fc4f5"), "bg": Color("0e212e", 0.90), "tone": "blue"},
]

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
	HakiUI.anchor(content, _zones(), 0.0, 0.0, 0.145, 1.0)
	HakiUI.anchor(content, _floors(), 0.16, 0.0, 0.545, 1.0)
	HakiUI.anchor(content, _detail(), 0.56, 0.0, 1.0, 1.0)


func _zones() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var current := TowerData.zone_index(_floor)
	for i in range(TowerData.ZONES.size()):
		var first := i * TowerData.FLOORS_PER_ZONE + 1
		var last := first + TowerData.FLOORS_PER_ZONE - 1
		var open := GameState.next_tower_floor() >= first
		var theme: Dictionary = ZONE_THEMES[mini(i, ZONE_THEMES.size() - 1)]
		var active := i == current
		var tone := String(theme["tone"]) if active else ("grey" if not open else "purple")
		var button := HakiUI.button("%s\nTầng %d–%d" % [String(theme["short"]), first, last], tone, Vector2(0, 74), 13)
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.disabled = not open
		if active:
			HakiUI.select_glow(button)
		button.pressed.connect(func():
			_floor = clampi(GameState.next_tower_floor(), first, last)
			_build()
		)
		column.add_child(button)
	return column


func _floors() -> Control:
	var zone := TowerData.zone_index(_floor)
	var first := zone * TowerData.FLOORS_PER_ZONE + 1
	var theme: Dictionary = ZONE_THEMES[mini(zone, ZONE_THEMES.size() - 1)]
	var accent: Color = theme["accent"]

	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", UIKit.style(theme["bg"], 12, accent, 2, 10.0))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	wrap.add_child(column)

	var head := HBoxContainer.new()
	var zone_title := HakiUI.text(String(TowerData.ZONES[zone]["name"]).to_upper(), 16, accent.lightened(0.25))
	zone_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(zone_title)
	head.add_child(HakiUI.text("Vượt %d/%d" % [GameState.tower_floor, TowerData.FLOORS], 13, HakiUI.GOLD))
	column.add_child(head)

	# 5 hàng x 4 tầng, có mũi tên nối giữa các tầng và cầu thang ▼ đi xuống hầm ngục
	for row_idx in range(5):
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 4)
		column.add_child(row)
		for col_idx in range(4):
			var floor_number := first + row_idx * 4 + col_idx
			var info := TowerData.floor_info(floor_number)
			var cleared := floor_number <= GameState.tower_floor
			var next := floor_number == GameState.tower_floor + 1
			var is_boss := bool(info["boss"])
			var is_elite := bool(info["elite"])
			var locked := not cleared and not next

			var button := Button.new()
			button.focus_mode = Control.FOCUS_NONE
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.size_flags_vertical = Control.SIZE_EXPAND_FILL
			button.custom_minimum_size = Vector2(0, 62)
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

			var cell_bg := Color("1c3a2a", 0.92) if cleared else (accent.darkened(0.32) if next else (Color("42161a", 0.92) if is_boss else (Color("2d1a40", 0.92) if is_elite else Color(0.08, 0.06, 0.06, 0.72))))
			var cell_border := Color("5fe38e") if cleared else (Color("ffe566") if next else (Color("ff6a5c") if is_boss else (Color("cf8cff") if is_elite else Color(0.4, 0.38, 0.36, 0.55))))
			var bw := 3 if (next or is_boss) else 2
			button.add_theme_stylebox_override("normal", UIKit.style(cell_bg, 8, cell_border, bw, 3.0))
			button.add_theme_stylebox_override("hover", UIKit.style(cell_bg.lightened(0.14), 8, Color("fff3b0"), bw, 3.0))
			button.add_theme_stylebox_override("pressed", UIKit.style(cell_bg.darkened(0.12), 8, cell_border, bw, 3.0))
			button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

			var box := VBoxContainer.new()
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			box.alignment = BoxContainer.ALIGNMENT_CENTER
			box.add_theme_constant_override("separation", 0)
			button.add_child(box)

			if is_boss:
				var face_wrap := CenterContainer.new()
				face_wrap.add_child(HakiUI.face(String(info["enemies"][0]), 38, false))
				box.add_child(face_wrap)
				box.add_child(HakiUI.text("T%d · BOSS" % floor_number, 12, HakiUI.GOLD if next else (HakiUI.GREEN if cleared else Color("ff9e92")), HORIZONTAL_ALIGNMENT_CENTER))
				button.tooltip_text = "Boss: %s" % GameData.char_name(String(info["enemies"][0]))
			else:
				var num_txt := ("🔒 %d" % floor_number) if locked else str(floor_number)
				var num_col := HakiUI.GOLD if next else (HakiUI.GREEN if cleared else (Color("e3b8ff") if is_elite else HakiUI.MUTED))
				box.add_child(HakiUI.text(num_txt, 17 if not locked else 14, num_col, HORIZONTAL_ALIGNMENT_CENTER))
				var st_txt := "✓ Đã qua" if cleared else ("⚔ ĐÁNH" if next else ("★ Tinh anh" if is_elite else "Khóa"))
				var st_col := HakiUI.GREEN if cleared else (HakiUI.GOLD if next else (Color("dfa3ff") if is_elite else Color("9e9588")))
				box.add_child(HakiUI.text(st_txt, 12, st_col, HORIZONTAL_ALIGNMENT_CENTER))

			UIKit.ignore_mouse(box)
			if locked and not is_boss:
				button.modulate.a = 0.68
			if floor_number == _floor:
				HakiUI.select_glow(button)
			button.pressed.connect(func():
				_floor = floor_number
				_build()
			)
			row.add_child(button)
			if col_idx < 3:
				var arrow_lbl := HakiUI.text("→", 13, accent.lightened(0.3) if (cleared or next) else Color(0.65, 0.62, 0.58, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
				arrow_lbl.custom_minimum_size.x = 12
				row.add_child(arrow_lbl)
		if row_idx < 4:
			var stair := HakiUI.text("▼      ▼      ▼", 12, accent.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER)
			stair.modulate.a = 0.72
			column.add_child(stair)
	return wrap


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
	column.add_child(HakiUI.enemy_row(info["enemies"], 66))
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
