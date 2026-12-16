extends Control
## Bãi huấn luyện: chọn 1–6 nhân vật (không trùng, không cần sở hữu) và xếp xem trước 6 ô hàng sau / hàng trước.

var _selected: Array[String] = []
var _filter_tier: String = "ALL"
var _filter_buttons: Dictionary = {}
var _cards: Dictionary = {}
var _slot_buttons: Array[Button] = []
var _slot_holders: Array[Control] = []
var _slot_labels: Array[Label] = []
var _count_label: Label
var _start_button: Button
var _clear_button: Button


func _ready() -> void:
	var content := HakiUI.titled_screen(
		self,
		"HUẤN LUYỆN",
		[HakiUI.coin_counter(), HakiUI.beri_counter()],
		func(): SceneManager.change_scene(GameData.SCENE_LOBBY)
	)

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_constant_override("separation", 12)
	content.add_child(body)

	# Cột trái (~60%): bộ lọc bậc + lưới nhân vật dựng 1 lần duy nhất
	var left_panel := HakiUI.panel("wood_panel")
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.48
	body.add_child(left_panel)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_col)
	left_col.add_child(_build_filter_bar())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 6)
	scroll.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	margin.add_child(grid)

	for id_var in GameData.sorted_ids():
		var id := String(id_var)
		grid.add_child(_create_character_card(id))

	# Cột phải (~40%): 6 ô đội hình (hàng sau 0-2, hàng trước 3-5) + nút hành động
	var right_panel := HakiUI.panel("wood_panel")
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	body.add_child(right_panel)
	right_panel.add_child(_build_formation_yard())

	_sync_ui()


func _build_filter_bar() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var present_tiers: Array[String] = ["ALL"]
	for t in GameData.TIER_ORDER:
		if not GameData.ids_by_tier(String(t)).is_empty():
			present_tiers.append(String(t))

	_filter_buttons.clear()
	for t in present_tiers:
		var text := "TẤT CẢ" if t == "ALL" else t
		var btn := HakiUI.button(text, "orange" if t == _filter_tier else "blue", Vector2(0, 44), 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_set_filter.bind(t))
		_filter_buttons[t] = btn
		row.add_child(btn)
	return row


func _create_character_card(id: String) -> Button:
	var card := Button.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 126)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("normal", HakiUI.box("card"))
	card.add_theme_stylebox_override("hover", HakiUI.box("card", Color(1.14, 1.14, 1.14)))
	card.add_theme_stylebox_override("pressed", HakiUI.box("card", Color(0.88, 0.88, 0.88)))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 6
	content.offset_right = -6
	content.offset_top = 5
	content.offset_bottom = -6
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 2)
	card.add_child(content)

	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 4)
	top.add_child(UIKit.tier_badge(GameData.char_tier(id), 12))
	if not GameState.owned.has(id):
		top.add_child(HakiUI.text("Thử", 12, Color("8fe3ff")))
	content.add_child(top)

	var view_holder := CenterContainer.new()
	view_holder.add_child(UIKit.character_view(id, 68.0, Vector2(96, 68)))
	content.add_child(view_holder)

	var name_lbl := HakiUI.text(GameData.char_name(id), 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(name_lbl)

	UIKit.ignore_mouse(content)

	var glow := Panel.new()
	var ring := UIKit.style(Color.TRANSPARENT, 12, Color("5fe0ff"), 4, 0.0)
	ring.draw_center = false
	glow.add_theme_stylebox_override("panel", ring)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.visible = false
	card.add_child(glow)

	card.pressed.connect(_toggle_character.bind(id))
	_cards[id] = {
		"button": card,
		"name_lbl": name_lbl,
		"glow": glow,
		"tier": GameData.char_tier(id),
	}
	return card


func _build_formation_yard() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := HakiUI.text("BÃI TẬP ĐỘI HÌNH", 17, HakiUI.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count_label = HakiUI.text("0 / 6", 15, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	head.add_child(_count_label)
	col.add_child(head)

	col.add_child(HakiUI.text("Chọn 1–6 tướng (chưa sở hữu vẫn thử được). Bấm ô để bỏ chọn.", 12, HakiUI.MUTED))

	var col_heads := HBoxContainer.new()
	col_heads.add_theme_constant_override("separation", 8)
	for h_text in ["HÀNG SAU (Ô 1–3)", "HÀNG TRƯỚC (Ô 4–6)"]:
		var lbl := HakiUI.text(h_text, 13, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_heads.add_child(lbl)
	col.add_child(col_heads)

	var yard_box := HakiUI.inset(8.0, Color(0.11, 0.055, 0.025, 0.80))
	yard_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(yard_box)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	yard_box.add_child(grid)

	_slot_buttons.resize(6)
	_slot_holders.resize(6)
	_slot_labels.resize(6)
	# Khớp battle.gd: ô 0–2 là hàng sau (cột trái), ô 3–5 là hàng trước (cột phải)
	for r in range(3):
		for slot in [r, r + 3]:
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 88)
			btn.focus_mode = Control.FOCUS_NONE
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

			var box := VBoxContainer.new()
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			box.offset_left = 4
			box.offset_right = -4
			box.offset_top = 12
			box.offset_bottom = -12
			box.alignment = BoxContainer.ALIGNMENT_CENTER
			box.add_theme_constant_override("separation", 2)
			btn.add_child(box)

			var holder := CenterContainer.new()
			holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(holder)

			var lbl := HakiUI.text("", 12, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
			lbl.clip_text = true
			lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_child(lbl)

			UIKit.ignore_mouse(box)
			btn.pressed.connect(_on_slot_pressed.bind(slot))
			grid.add_child(btn)
			_slot_buttons[slot] = btn
			_slot_holders[slot] = holder
			_slot_labels[slot] = lbl

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	_clear_button = HakiUI.button("BỎ CHỌN HẾT", "grey", Vector2(0, 46), 13)
	_clear_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clear_button.pressed.connect(_clear_selection)
	actions.add_child(_clear_button)

	_start_button = HakiUI.button("VÀO HUẤN LUYỆN", "orange", Vector2(0, 46), 14)
	_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_button.size_flags_stretch_ratio = 1.35
	_start_button.pressed.connect(_start_training)
	actions.add_child(_start_button)
	col.add_child(actions)
	return col


func _set_filter(tier: String) -> void:
	_filter_tier = tier
	for t in _filter_buttons:
		var btn: Button = _filter_buttons[t]
		var tone := "orange" if String(t) == _filter_tier else "blue"
		btn.add_theme_stylebox_override("normal", HakiUI.box("btn_" + tone))
		btn.add_theme_stylebox_override("hover", HakiUI.box("btn_" + tone, Color(1.12, 1.12, 1.12)))
		btn.add_theme_stylebox_override("pressed", HakiUI.box("btn_" + tone, Color(0.8, 0.8, 0.8)))
	for id in _cards:
		var entry: Dictionary = _cards[id]
		var card: Button = entry["button"]
		card.visible = (_filter_tier == "ALL" or String(entry["tier"]) == _filter_tier)


func _sync_ui() -> void:
	# Chỉ cập nhật trạng thái chọn trên thẻ đã tạo, không dựng lại lưới
	for id in _cards:
		var entry: Dictionary = _cards[id]
		var idx := _selected.find(String(id))
		var is_sel := idx >= 0
		var name_lbl: Label = entry["name_lbl"]
		var glow: Panel = entry["glow"]
		glow.visible = is_sel
		name_lbl.text = ("#%d %s" % [idx + 1, GameData.char_name(String(id))]) if is_sel else GameData.char_name(String(id))
		name_lbl.add_theme_color_override("font_color", HakiUI.GREEN if is_sel else HakiUI.CREAM)

	# Cập nhật 6 ô đội hình bãi tập khớp đúng thứ tự _selected (0-2 hàng sau, 3-5 hàng trước)
	for slot in range(6):
		var btn: Button = _slot_buttons[slot]
		var holder: Control = _slot_holders[slot]
		var lbl: Label = _slot_labels[slot]
		for ch in holder.get_children():
			holder.remove_child(ch)
			ch.queue_free()
		var has_unit := slot < _selected.size()
		var skin := "card" if has_unit else "card_empty"
		btn.add_theme_stylebox_override("normal", HakiUI.box(skin))
		btn.add_theme_stylebox_override("hover", HakiUI.box(skin, Color(1.12, 1.12, 1.12)))
		btn.add_theme_stylebox_override("pressed", HakiUI.box(skin, Color(0.88, 0.88, 0.88)))
		if has_unit:
			var cid := _selected[slot]
			holder.add_child(HakiUI.face(cid, 50.0, false))
			lbl.text = "%d. %s" % [slot + 1, GameData.char_name(cid)]
			lbl.add_theme_color_override("font_color", HakiUI.GOLD)
		else:
			var row_tag := "Hàng sau" if slot < 3 else "Hàng trước"
			holder.add_child(HakiUI.text("Ô %d" % (slot + 1), 15, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			lbl.text = row_tag
			lbl.add_theme_color_override("font_color", HakiUI.MUTED)

	_count_label.text = "%d / 6 nhân vật" % _selected.size()
	_clear_button.disabled = _selected.is_empty()
	_start_button.disabled = _selected.is_empty()
	_start_button.text = "VÀO HUẤN LUYỆN · %d/6" % _selected.size()


func _on_slot_pressed(slot: int) -> void:
	if slot >= 0 and slot < _selected.size():
		_selected.remove_at(slot)
		_sync_ui()


func _clear_selection() -> void:
	_selected.clear()
	_sync_ui()


func _toggle_character(id: String) -> void:
	if _selected.has(id):
		_selected.erase(id)
	elif _selected.size() < GameData.TEAM_SIZE_MAX:
		_selected.append(id)
	else:
		UIKit.toast(self, "Đội huấn luyện tối đa 6 nhân vật.")
	_sync_ui()


func _start_training() -> void:
	if not GameState.begin_training_battle(_selected):
		UIKit.toast(self, "Chọn ít nhất một nhân vật, tối đa 6 và không trùng nhau.")
