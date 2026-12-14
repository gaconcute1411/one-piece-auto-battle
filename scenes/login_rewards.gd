extends Control
## Điểm danh tích lũy: nhận quà mỗi ngày đăng nhập, không cần liên tục. 30 ngày / vòng (giao diện HakiUI).

const COLUMNS := 10

var _sp_choice_select: OptionButton


func _ready() -> void:
	_build()


func _build() -> void:
	var prev_selected := _sp_choice_select.selected if is_instance_valid(_sp_choice_select) else 0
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

	# Thanh thông tin + rương tự chọn SP 3 ngày liên tiếp
	var top_bar := HakiUI.inset(8.0)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_row)

	var sum_col := VBoxContainer.new()
	sum_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_col.add_theme_constant_override("separation", 2)
	sum_col.add_child(HakiUI.text("Tổng đã điểm danh: %d ngày · Vòng hiện tại: %d / %d" % [GameState.login_total, claimed, GameData.LOGIN_CYCLE], 15, HakiUI.GOLD))
	sum_col.add_child(HakiUI.text("Chuỗi sự kiện 3 ngày liên tiếp: %d / 3 ngày (nhận Rương Tướng SP tự chọn)" % mini(GameState.login_event_streak, 3), 12, HakiUI.MUTED))
	top_row.add_child(sum_col)

	_sp_choice_select = OptionButton.new()
	_sp_choice_select.custom_minimum_size = Vector2(170, 38)
	for id in GameData.SP_CHOICE_CHEST_IDS:
		_sp_choice_select.add_item(GameData.char_name(id))
		_sp_choice_select.set_item_metadata(_sp_choice_select.item_count - 1, id)
	if prev_selected >= 0 and prev_selected < _sp_choice_select.item_count:
		_sp_choice_select.select(prev_selected)
	top_row.add_child(_sp_choice_select)

	var sp_ready := (not GameState.sp_choice_claimed) and GameState.login_event_streak >= 3
	var sp_text := "ĐÃ NHẬN RƯƠNG" if GameState.sp_choice_claimed else ("NHẬN RƯƠNG SP" if sp_ready else "CÒN %d NGÀY" % (3 - GameState.login_event_streak))
	var sp_btn := HakiUI.button(sp_text, "purple" if sp_ready else "grey", Vector2(168, 40), 13)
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
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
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

	var claim_text := "NHẬN QUÀ NGÀY %d (+%s XU)" % [next_day, HakiUI.number(GameData.login_reward_for_day(next_day))] if can_claim else "HÔM NAY ĐÃ NHẬN — QUAY LẠI NGÀY MAI"
	var claim_btn := HakiUI.button(claim_text, "orange" if can_claim else "grey", Vector2(460, 52), 18)
	claim_btn.disabled = not can_claim
	claim_btn.pressed.connect(_on_claim)
	bottom.add_child(claim_btn)


func _make_cell(day: int, state: String) -> Control:
	var amount: int = GameData.login_reward_for_day(day)
	var big: bool = amount >= 500
	var bg := Color("f3c987") if state == "today" else (Color(0.08, 0.16, 0.08, 0.78) if state == "claimed" else (Color(0.24, 0.14, 0.05, 0.88) if big else Color(0.11, 0.055, 0.025, 0.82)))
	var cell := HakiUI.inset(5.0, bg)
	cell.custom_minimum_size = Vector2(96, 104)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 3)
	cell.add_child(v)

	var day_color := HakiUI.INK if state == "today" else (HakiUI.GOLD if big else HakiUI.MUTED)
	v.add_child(HakiUI.text("Ngày %d" % day, 12, day_color, HORIZONTAL_ALIGNMENT_CENTER))

	var icon_wrap := CenterContainer.new()
	icon_wrap.add_child(HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange" if big else "blue", 48, HakiUI.number(amount)))
	v.add_child(icon_wrap)

	var status := "✓ Đã nhận" if state == "claimed" else ("Hôm nay" if state == "today" else "")
	var status_color := HakiUI.GREEN if state == "claimed" else (HakiUI.INK if state == "today" else HakiUI.MUTED)
	v.add_child(HakiUI.text(status, 11, status_color, HORIZONTAL_ALIGNMENT_CENTER))

	if state == "today":
		HakiUI.select_glow(cell)
	elif state == "claimed":
		cell.modulate = Color(0.82, 0.88, 0.82, 0.80)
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
	if not is_instance_valid(_sp_choice_select) or _sp_choice_select.item_count == 0:
		return
	var id: String = String(_sp_choice_select.get_item_metadata(_sp_choice_select.selected))
	if GameState.claim_sp_choice(id):
		HakiUI.congrats(
			self,
			[{"icon": HakiUI.face(id, 96, false), "name": GameData.char_name(id)}],
			_build,
			"RƯƠNG TƯỚNG SP"
		)
	else:
		UIKit.toast(self, "Cần đủ 3 ngày điểm danh liên tiếp.")
