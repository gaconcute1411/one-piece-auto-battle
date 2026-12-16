extends Control
## Điểm danh tích lũy: nhận quà mỗi ngày đăng nhập, không cần liên tục. 30 ngày / vòng (giao diện HakiUI).

const COLUMNS := 10
const MILESTONE_DAYS := [7, 14, 21, 28, 30]

var _selected_sp: String = ""


func _ready() -> void:
	if _selected_sp == "" and not GameData.SP_CHOICE_CHEST_IDS.is_empty():
		_selected_sp = String(GameData.SP_CHOICE_CHEST_IDS[0])
	_build()


func _build() -> void:
	if _selected_sp == "" and not GameData.SP_CHOICE_CHEST_IDS.is_empty():
		_selected_sp = String(GameData.SP_CHOICE_CHEST_IDS[0])
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var content := HakiUI.titled_screen(
		self,
		"ĐIỂM DANH",
		[HakiUI.coin_counter(), HakiUI.beri_counter()],
		func(): SceneManager.change_scene(GameData.SCENE_LOBBY)
	)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 8)
	content.add_child(col)

	var claimed: int = GameState.login_claimed_in_cycle()
	var can_claim: bool = GameState.can_claim_login()
	var next_day: int = GameState.login_next_day()

	# Thanh thông tin + rương tự chọn SP 3 ngày liên tiếp (chọn bằng hàng chân dung)
	var top_bar := HakiUI.inset(8.0)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_row)

	var sum_col := VBoxContainer.new()
	sum_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_col.alignment = BoxContainer.ALIGNMENT_CENTER
	sum_col.add_theme_constant_override("separation", 2)
	sum_col.add_child(HakiUI.text("Tổng đã điểm danh: %d ngày · Vòng hiện tại: %d / %d" % [GameState.login_total, claimed, GameData.LOGIN_CYCLE], 14, HakiUI.GOLD))
	sum_col.add_child(HakiUI.text("Chuỗi 3 ngày liên tiếp: %d / 3 · Tướng SP đang chọn: %s" % [mini(GameState.login_event_streak, 3), GameData.char_name(_selected_sp)], 12, HakiUI.MUTED))
	top_row.add_child(sum_col)

	var portraits := HBoxContainer.new()
	portraits.alignment = BoxContainer.ALIGNMENT_CENTER
	portraits.add_theme_constant_override("separation", 6)
	for raw_id in GameData.SP_CHOICE_CHEST_IDS:
		var sid := String(raw_id)
		var pick := Button.new()
		pick.custom_minimum_size = Vector2(50, 50)
		pick.focus_mode = Control.FOCUS_NONE
		pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pick.tooltip_text = GameData.char_name(sid)
		pick.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		pick.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		pick.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		var wrap := CenterContainer.new()
		wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(HakiUI.face(sid, 48, false))
		pick.add_child(wrap)
		if sid == _selected_sp:
			HakiUI.select_glow(pick)
		pick.pressed.connect(func():
			_selected_sp = sid
			_build()
		)
		portraits.add_child(pick)
	top_row.add_child(portraits)

	var sp_ready := (not GameState.sp_choice_claimed) and GameState.login_event_streak >= 3
	var sp_text := "ĐÃ NHẬN RƯƠNG" if GameState.sp_choice_claimed else ("NHẬN RƯƠNG SP" if sp_ready else "CÒN %d NGÀY" % (3 - GameState.login_event_streak))
	var sp_btn := HakiUI.button(sp_text, "purple" if sp_ready else "grey", Vector2(162, 46), 13)
	sp_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sp_btn.disabled = not sp_ready
	sp_btn.pressed.connect(_claim_sp_choice)
	top_row.add_child(sp_btn)
	col.add_child(top_bar)

	# Lưới 30 ngày trên tấm gỗ
	var board := HakiUI.panel("wood_panel")
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(board)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.add_child(center)

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	center.add_child(grid)

	for day in range(1, GameData.LOGIN_CYCLE + 1):
		var state := "future"
		if day <= claimed:
			state = "claimed"
		elif day == next_day and can_claim:
			state = "today"
		grid.add_child(_make_cell(day, state))

	# Nút nhận quà ngày
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(bottom)

	var reward_today := GameData.login_reward_for_day(next_day)
	var milestone_tag := " · MỐC ĐẶC BIỆT" if next_day in MILESTONE_DAYS else ""
	var claim_text := "NHẬN QUÀ NGÀY %d (+%s XU%s)" % [next_day, HakiUI.number(reward_today), milestone_tag] if can_claim else "HÔM NAY ĐÃ NHẬN — QUAY LẠI NGÀY MAI"
	var claim_btn := HakiUI.button(claim_text, "orange" if can_claim else "grey", Vector2(490, 50), 17)
	claim_btn.disabled = not can_claim
	claim_btn.pressed.connect(_on_claim)
	bottom.add_child(claim_btn)


func _make_cell(day: int, state: String) -> Control:
	var amount: int = GameData.login_reward_for_day(day)
	var milestone: bool = day in MILESTONE_DAYS
	var is_final: bool = day == 30
	var big: bool = amount >= 500 or milestone

	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(96, 102)

	var bg: Color
	var border_color: Color
	var border_width := 2
	if state == "today":
		bg = Color("f5cf86")
		border_color = Color("ffe678")
		border_width = 3
	elif state == "claimed":
		bg = Color(0.11, 0.08, 0.06, 0.86)
		border_color = Color("6b543c")
	elif is_final:
		bg = Color(0.42, 0.11, 0.08, 0.96)
		border_color = Color("ffe066")
		border_width = 3
	elif milestone:
		bg = Color(0.32, 0.14, 0.05, 0.94)
		border_color = Color("ffca4a")
		border_width = 3
	else:
		bg = Color(0.12, 0.06, 0.025, 0.84)
		border_color = Color("8c6236")

	var style := UIKit.style(bg, 10, border_color, border_width, 4.0)
	if milestone and state != "claimed":
		style.shadow_color = Color(1.0, 0.78, 0.22, 0.55) if not is_final else Color(1.0, 0.42, 0.18, 0.68)
		style.shadow_size = 6
	cell.add_theme_stylebox_override("panel", style)

	var layer := Control.new()
	layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(layer)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(v)

	var day_title := "★ Mốc %d" % day if milestone else "Ngày %d" % day
	var day_color := HakiUI.INK if state == "today" else (HakiUI.GOLD if milestone else HakiUI.MUTED)
	v.add_child(HakiUI.text(day_title, 12, day_color, HORIZONTAL_ALIGNMENT_CENTER))

	var rarity := "apex" if is_final else ("red" if milestone else ("orange" if big else "blue"))
	var icon_wrap := CenterContainer.new()
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_wrap.add_child(HakiUI.item_icon("res://assets/currency/coin_vang.png", rarity, 46, HakiUI.number(amount)))
	v.add_child(icon_wrap)

	var status := ""
	var status_color := HakiUI.MUTED
	if state == "today":
		status = "HÔM NAY"
		status_color = Color("8a2208")
	elif state == "future" and milestone:
		status = "QUÀ LỚN" if is_final else "MỐC QUÀ"
		status_color = HakiUI.GOLD
	elif state == "future":
		status = "+%s" % HakiUI.number(amount)
		status_color = HakiUI.MUTED
	v.add_child(HakiUI.text(status, 12, status_color, HORIZONTAL_ALIGNMENT_CENTER))

	if state == "claimed":
		v.modulate = Color(0.50, 0.48, 0.45, 0.85)
		var stamp := PanelContainer.new()
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp.add_theme_stylebox_override("panel", UIKit.style(Color(0.72, 0.10, 0.10, 0.94), 6, Color("ff9e8a"), 2, 2.0))
		stamp.add_child(HakiUI.text("ĐÃ NHẬN", 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
		layer.add_child(stamp)
		stamp.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		stamp.offset_left = -40
		stamp.offset_right = 40
		stamp.offset_top = -13
		stamp.offset_bottom = 13
	elif state == "today":
		HakiUI.select_glow(cell)
	elif milestone:
		var glow := Panel.new()
		var ring := UIKit.style(Color.TRANSPARENT, 10, Color("ffe270") if not is_final else Color("ff7b54"), 2, 0.0)
		ring.draw_center = false
		glow.add_theme_stylebox_override("panel", ring)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(glow)
		glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return cell


func _on_claim() -> void:
	var res: Dictionary = GameState.claim_login()
	if res.is_empty():
		UIKit.toast(self, "Hôm nay bạn đã nhận rồi")
		return
	var coins := int(res["coins"])
	HakiUI.congrats(
		self,
		[{"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 84, HakiUI.number(coins)), "name": "%s Xu" % HakiUI.number(coins)}],
		_build,
		"ĐIỂM DANH NGÀY %d" % int(res["day"])
	)


func _claim_sp_choice() -> void:
	if _selected_sp == "":
		return
	if GameState.claim_sp_choice(_selected_sp):
		HakiUI.congrats(
			self,
			[{"icon": HakiUI.face(_selected_sp, 96, false), "name": GameData.char_name(_selected_sp)}],
			_build,
			"RƯƠNG TƯỚNG SP"
		)
	else:
		UIKit.toast(self, "Cần đủ 3 ngày điểm danh liên tiếp.")
