extends Control
## Sảnh chờ kiểu game mobile:
##   thẻ người chơi (trên trái) | tiền tệ + menu (trên phải) | cột chức năng (trái)
##   đội hình đứng giữa-phải    | hàng điều hướng (đáy)     | nút RA KHƠI (dưới phải)
## Thêm/bớt nút: sửa các mảng trong _build_top_right / _build_side_column / _build_bottom_nav.
## scene = "" nghĩa là tính năng chưa làm (bấm hiện "Sắp ra mắt").
## Muốn icon thật: thả PNG vào res://assets/icons/<key>.png, nút sẽ tự dùng thay cho chữ cái.

const GUIDE_UI := preload("res://scripts/ui/guide_ui.gd")
const JOURNEY_DATA := preload("res://scripts/data/journey_data.gd")
const BUTTON_DIR := "res://assets/ui_buttons/"
const ICON_DIR := "res://assets/icons/"
const ACTIVITY_BUTTON_SHEET := BUTTON_DIR + "activies_events_battle_button.png"
const LOBBY_BACKGROUND := "res://assets/backgrounds/lobby_sunny_sea.png"
const AL_BEGIN := Control.SIZE_SHRINK_BEGIN
const AL_CENTER := Control.SIZE_SHRINK_CENTER
const AL_END := Control.SIZE_SHRINK_END
var _team_power_label: Label
var _chat_panel: PanelContainer


func _ready() -> void:
	GameState.pending_battle = {}      # rời trận -> xóa cấu hình trận cũ
	_add_lobby_background()

	# Thứ tự thêm = thứ tự chồng lớp: đội hình nằm dưới cùng, nút bấm nằm trên.
	_place(_build_stage(), AL_CENTER, AL_END, 330, 0, 60, 174)
	_place(_build_player_card(), AL_BEGIN, AL_BEGIN, 16, 12, 0, 0)
	_place(_build_top_right(), AL_END, AL_BEGIN, 0, 12, 16, 0)
	_place(_build_chat_button(), AL_BEGIN, AL_BEGIN, 18, 184, 0, 0)
	_place(_build_progression_widgets(), AL_BEGIN, AL_BEGIN, 18, 252, 0, 0)
	# Chia thanh đáy thành menu chính và tiện ích, chừa một ô riêng cho Ra Khơi.
	_place(_build_bottom_nav(), Control.SIZE_EXPAND_FILL, AL_END, 16, 0, 232, 12)
	_place(_build_sail_button(), AL_END, AL_END, 0, 0, 12, 10)

	# Lần đầu vào sảnh trong phiên mà còn quà chưa nhận -> mở màn điểm danh
	if GameState.is_feature_unlocked("login") and GameState.can_claim_login() and not GameState.login_popup_shown:
		GameState.login_popup_shown = true
		GameState.pending_activity_tab = "login"
		await get_tree().create_timer(0.6).timeout
		if is_inside_tree():
			SceneManager.change_scene(GameData.SCENE_ACTIVITIES)
	else:
		GUIDE_UI.show_lobby_tutorial(self)


## Đặt `child` vào một lớp phủ kín màn hình, canh theo h/v (AL_BEGIN/AL_CENTER/AL_END) với lề cho trước.
## Lớp phủ để mouse_filter = IGNORE nên không chặn click vào các lớp bên dưới.
func _place(child: Control, h: int, v: int, ml: int, mt: int, mr: int, mb: int) -> void:
	var layer := MarginContainer.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_theme_constant_override("margin_left", ml)
	layer.add_theme_constant_override("margin_top", mt)
	layer.add_theme_constant_override("margin_right", mr)
	layer.add_theme_constant_override("margin_bottom", mb)
	child.size_flags_horizontal = h
	child.size_flags_vertical = v
	layer.add_child(child)
	add_child(layer)


func _add_lobby_background() -> void:
	var texture := TextureRect.new()
	texture.texture = load(LOBBY_BACKGROUND)
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(texture)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.09, 0.08)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


# ---------------------------------------------------------------- thẻ người chơi
func _build_player_card() -> Control:
	var panel := Control.new()
	panel.custom_minimum_size = Vector2(430, 160)
	var frame := TextureRect.new()
	frame.texture = load(BUTTON_DIR + "avatar_frame.png")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(frame)

	var leader: String = GameState.team[0] if GameState.team.size() > 0 else ""
	var avatar := TextureRect.new()
	avatar.position = Vector2(53, 28)
	avatar.size = Vector2(92, 82)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if leader != "":
		avatar.texture = _character_face_texture(leader)
	panel.add_child(avatar)

	var name_label := UIKit.label("THUYỀN TRƯỞNG", 21, Color("fff0be"), HORIZONTAL_ALIGNMENT_CENTER)
	name_label.position = Vector2(164, 17)
	name_label.size = Vector2(238, 40)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_outline_color", Color("4e210d"))
	name_label.add_theme_constant_override("outline_size", 5)
	panel.add_child(name_label)
	var exp_next := GameState.exp_to_next_player_level(GameState.player_level)
	var exp_bg := PanelContainer.new()
	exp_bg.position = Vector2(154, 57)
	exp_bg.size = Vector2(260, 44)
	exp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exp_bg.add_theme_stylebox_override("panel", UIKit.style(Color(0.06, 0.12, 0.19, 0.86), 8, Color(0.95, 0.82, 0.48, 0.55), 1, 4.0))
	var exp_col := VBoxContainer.new()
	exp_col.add_theme_constant_override("separation", 3)
	exp_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var captain_label := UIKit.label("CẤP %d · %d/%d XP" % [GameState.player_level, GameState.player_exp, exp_next], 13, Color("fff3c4"), HORIZONTAL_ALIGNMENT_CENTER)
	captain_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exp_col.add_child(captain_label)
	var exp_bar := ProgressBar.new()
	exp_bar.custom_minimum_size = Vector2(0, 10)
	exp_bar.min_value = 0
	exp_bar.max_value = maxf(1.0, float(exp_next))
	exp_bar.value = GameState.player_exp
	exp_bar.show_percentage = false
	exp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exp_bar.add_theme_stylebox_override("background", UIKit.style(Color(0.04, 0.07, 0.11, 0.92), 5, Color(1, 1, 1, 0.15), 1, 0.0))
	exp_bar.add_theme_stylebox_override("fill", UIKit.style(Color("f5b935"), 5, Color("fff0a8"), 1, 0.0))
	exp_col.add_child(exp_bar)
	exp_bg.add_child(exp_col)
	panel.add_child(exp_bg)
	var power_box := PanelContainer.new()
	power_box.position = Vector2(145, 105)
	power_box.size = Vector2(276, 40)
	var power_style := StyleBoxFlat.new()
	power_style.bg_color = Color("102b3d", 0.96)
	power_style.border_color = Color("45e4f3")
	power_style.set_border_width_all(2)
	power_style.set_corner_radius_all(10)
	power_style.set_content_margin_all(3)
	power_style.shadow_color = Color(0.0, 0.5, 0.8, 0.5)
	power_style.shadow_size = 5
	power_box.add_theme_stylebox_override("panel", power_style)
	_team_power_label = UIKit.label("⚔ LỰC CHIẾN ĐỘI  %s" % _format_number(GameState.calcTeamCP(GameState.team)), 17, Color("79f4ff"), HORIZONTAL_ALIGNMENT_CENTER)
	_team_power_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_team_power_label.add_theme_color_override("font_outline_color", Color("08212d"))
	_team_power_label.add_theme_constant_override("outline_size", 3)
	power_box.add_child(_team_power_label)
	panel.add_child(power_box)
	GameState.power_changed.connect(_refresh_team_power_label)
	GameState.team_changed.connect(_refresh_team_power_label)
	return panel


func _refresh_team_power_label(_character_id: String = "", _personal_before: int = 0, _personal_after: int = 0, _team_before: int = 0, _team_after: int = 0) -> void:
	if is_instance_valid(_team_power_label):
		_team_power_label.text = "⚔ LỰC CHIẾN ĐỘI  %s" % _format_number(GameState.calcTeamCP(GameState.team))


func _format_number(value: int) -> String:
	var text := str(maxi(0, value))
	var result := ""
	while text.length() > 3:
		result = "." + text.substr(text.length() - 3) + result
		text = text.substr(0, text.length() - 3)
	return text + result


func _character_face_texture(id: String) -> Texture2D:
	for extension in ["jpg", "png"]:
		var path := "res://assets/minifaces/%s.%s" % [id, extension]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


# ---------------------------------------------------------------- trên phải
func _build_top_right() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)

	var coin := CoinBar.new()
	coin.size_flags_horizontal = AL_END
	col.add_child(coin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.size_flags_horizontal = AL_END
	col.add_child(row)

	var items := [
		{"key": "activities", "label": "Hoạt động", "color": Color("2f8fdd"), "scene": GameData.SCENE_ACTIVITIES, "sheet_region": 0, "button_size": Vector2(76, 76), "dot": GameState.can_claim_login() or GameState.can_claim_sp_choice()},
		{"key": "missions", "label": "Nhiệm vụ", "color": Color("bd872e"), "scene": GameData.SCENE_ACTIVITIES, "unlock_level": 3, "texture": "missions_button_clean.png", "button_size": Vector2(104, 60)},
		{"key": "events", "label": "Sự kiện", "color": Color("8a4fd8"), "scene": GameData.SCENE_EVENTS, "sheet_region": 724, "button_size": Vector2(76, 76), "dot": GameState.has_event_notification()},
		{"key": "battle", "label": "Chiến đấu", "color": Color("bd3d35"), "scene": GameData.SCENE_ACTIVITIES, "sheet_region": 1448, "button_size": Vector2(76, 76)},
	]
	for it in items:
		row.add_child(_icon_button(it))
	return col


# ---------------------------------------------------------------- cột trái
func _build_side_column() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var items := [
		{"key": "training", "label": "Huấn luyện", "color": Color("bd7b34"), "scene": GameData.SCENE_TRAINING},
		{"key": "inventory", "label": "Kho đồ", "color": Color("3d7895"), "scene": GameData.SCENE_INVENTORY},
		{"key": "exit", "label": "Thoát", "color": Color("4a4f63"), "scene": GameData.SCENE_TITLE},
	]
	for it in items:
		col.add_child(_icon_button(it))
	return col


# ---------------------------------------------------------------- thanh menu đáy
func _build_bottom_nav() -> Control:
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	var main_items := [
		{"key": "formation", "label": "Đội hình", "color": Color("3c8d5a"), "scene": GameData.SCENE_FORMATION, "texture": "formation_button.png", "button_size": Vector2(72, 72)},
		{"key": "heroes", "label": "Nhân vật", "color": Color("b85242"), "scene": GameData.SCENE_ROSTER, "texture": "heroes_button.png", "button_size": Vector2(72, 72), "dot": GameState.has_codex_notification()},
		{"key": "equipment", "label": "Trang bị", "color": Color("b07a2a"), "scene": GameData.SCENE_EQUIPMENT, "unlock_level": 8, "texture": "equipment_button.png", "button_size": Vector2(72, 72)},
		{"key": "inventory", "label": "Túi đồ", "color": Color("397995"), "scene": GameData.SCENE_INVENTORY, "texture": "inventory_bag_button.png", "button_size": Vector2(72, 72)},
		{"key": "summon", "label": "Chiêu mộ", "color": Color("8a4fd8"), "scene": GameData.SCENE_GACHA, "texture": "summon_button.png", "button_size": Vector2(72, 72)},
		{"key": "shop", "label": "Cửa hàng", "color": Color("3c8d5a"), "scene": GameData.SCENE_SHOP, "unlock_level": 10, "texture": "store_button_trimmed.png", "button_size": Vector2(104, 72)},
	]
	var utility_items := [
		{"key": "arena", "label": "Đấu trường", "color": Color("c43b3b"), "scene": GameData.SCENE_ARENA, "icon": "res://assets/ui/stats/atk.png", "dot": GameState.has_arena_notification()},
		{"key": "bounty", "label": "Truy nã", "color": Color("b86b27"), "scene": GameData.SCENE_BOUNTY, "icon": "res://assets/items/cup_vang.png", "dot": GameState.has_bounty_reward()},
		{"key": "voyage", "label": "Hải đồ", "color": Color("287c91"), "scene": GameData.SCENE_ACTIVITIES, "activity_tab": "campaign", "icon": "res://assets/items/la_ban_log_pose.png"},
		{"key": "ship", "label": "Tàu", "color": Color("2f6f9f"), "scene": GameData.SCENE_SHIP, "icon": String(ShipData.tier(GameState.ship_stars)["icon"])},
		{"key": "training", "label": "Huấn luyện", "color": Color("bd7b34"), "scene": GameData.SCENE_TRAINING, "texture": "training_button.png", "button_size": Vector2(72, 72)},
	]
	nav.add_child(_build_nav_group("THANH MENU CHÍNH", main_items, Color("c18b36")))
	nav.add_child(_build_nav_group("TIỆN ÍCH", utility_items, Color("3789b2")))
	return nav


func _build_nav_group(title: String, items: Array, accent: Color) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UIKit.style(Color(0.12, 0.075, 0.045, 0.93), 12, accent, 2, 7.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	panel.add_child(col)
	var heading := UIKit.label(title, 13, Color("fff0c0"), HORIZONTAL_ALIGNMENT_CENTER)
	heading.add_theme_constant_override("outline_size", 3)
	col.add_child(heading)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	col.add_child(row)
	for item in items:
		row.add_child(_icon_button(item))
	return panel


func _build_progression_widgets() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size.x = 258

	# 1. Thẻ Mục Tiêu Kế Tiếp (Lộ Trình Thuyền Trưởng)
	var next_m := GameState.next_journey_milestone()
	var has_j := GameState.has_journey_reward()
	var j_card := Button.new()
	j_card.custom_minimum_size = Vector2(258, 70)
	j_card.focus_mode = Control.FOCUS_NONE
	j_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	j_card.add_theme_stylebox_override("normal", UIKit.style(Color("2b180c", 0.92), 10, HakiUI.GOLD if has_j else Color("a97a4a"), 2, 8.0))
	j_card.add_theme_stylebox_override("hover", UIKit.style(Color("3d2312", 0.96), 10, HakiUI.GOLD, 2, 8.0))
	j_card.add_theme_stylebox_override("pressed", UIKit.style(Color("1f1108", 0.95), 10, HakiUI.GOLD, 2, 8.0))
	j_card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var j_col := VBoxContainer.new()
	j_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	j_col.offset_left = 10
	j_col.offset_right = -10
	j_col.offset_top = 6
	j_col.offset_bottom = -6
	j_col.alignment = BoxContainer.ALIGNMENT_CENTER
	j_col.add_theme_constant_override("separation", 2)
	j_card.add_child(j_col)
	var header_text := "LỘ TRÌNH · CÓ QUÀ!" if has_j else "LỘ TRÌNH KẾ TIẾP"
	j_col.add_child(HakiUI.text(header_text, 12, HakiUI.GREEN if has_j else HakiUI.GOLD))
	if next_m.is_empty():
		j_col.add_child(HakiUI.text("Đã hoàn thành toàn bộ Lộ trình!", 13, HakiUI.CREAM))
	else:
		var t_lbl := HakiUI.text(String(next_m["title"]), 13, HakiUI.CREAM)
		t_lbl.clip_text = true
		j_col.add_child(t_lbl)
		var cur := mini(GameState.journey_metric(String(next_m["metric"])), int(next_m["target"]))
		j_col.add_child(HakiUI.text("Tiến độ: %s / %s" % [HakiUI.number(cur), HakiUI.number(int(next_m["target"]))], 12, HakiUI.MUTED))
	UIKit.ignore_mouse(j_col)
	if has_j:
		_add_notification_dot(j_card)
	j_card.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_JOURNEY))
	col.add_child(j_card)

	# 2. Nút Tuần Tra Biển (thu hoạch tài nguyên treo máy theo tiến độ ải)
	var can_patrol := GameState.can_claim_patrol()
	var mins := floori(float(GameState.patrol_elapsed_seconds()) / 60.0)
	var patrol_btn := HakiUI.button("TUẦN TRA BIỂN · %dP" % mins if can_patrol else "TUẦN TRA BIỂN", "orange" if can_patrol else "blue", Vector2(258, 44), 14)
	if can_patrol:
		_add_notification_dot(patrol_btn)
	patrol_btn.pressed.connect(_open_patrol_popup)
	col.add_child(patrol_btn)
	return col


func _open_patrol_popup() -> void:
	var prev := get_node_or_null("PatrolPopup")
	if is_instance_valid(prev):
		prev.queue_free()

	var overlay := ColorRect.new()
	overlay.name = "PatrolPopup"
	overlay.color = Color(0.03, 0.02, 0.01, 0.68)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 55
	add_child(overlay)

	var frame := HakiUI.panel("wood_panel")
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -300
	frame.offset_right = 300
	frame.offset_top = -195
	frame.offset_bottom = 195
	overlay.add_child(frame)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	col.add_child(HakiUI.text("TUẦN TRA BIỂN", 22, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var cleared := GameState.cleared_campaign_stages()
	var rates := JOURNEY_DATA.patrol_hourly_rates(cleared)
	col.add_child(HakiUI.wrapped("Vượt càng nhiều ải Hải Trình (hiện %d ải), tốc độ thu hoạch mỗi giờ càng cao. Tích tối đa %d giờ." % [cleared, JOURNEY_DATA.PATROL_MAX_HOURS], 13, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))

	var rate_box := HakiUI.inset(10.0)
	var rate_col := VBoxContainer.new()
	rate_col.add_theme_constant_override("separation", 4)
	rate_box.add_child(rate_col)
	rate_col.add_child(HakiUI.text("Sản lượng mỗi giờ: +%s Beri · +%d Gỗ · +%d EXP" % [HakiUI.number(int(rates["beri"])), int(rates["wood"]), int(rates["exp"])], 14, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var elapsed_min := floori(float(GameState.patrol_elapsed_seconds()) / 60.0)
	rate_col.add_child(HakiUI.text("Đã tuần tra: %d giờ %d phút / %d giờ" % [elapsed_min / 60, elapsed_min % 60, JOURNEY_DATA.PATROL_MAX_HOURS], 13, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(rate_box)

	var pending := GameState.patrol_pending_rewards()
	if pending.is_empty():
		col.add_child(HakiUI.text("Cần tuần tra ít nhất %d phút để thu hoạch." % JOURNEY_DATA.PATROL_MIN_MINUTES, 14, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var preview := HakiUI.reward_row({"beri": int(pending["beri"]), "items": {"wood": int(pending["wood"])}}, 64) as HBoxContainer
		preview.alignment = BoxContainer.ALIGNMENT_CENTER
		var center := CenterContainer.new()
		center.add_child(preview)
		col.add_child(center)
		col.add_child(HakiUI.text("+%s EXP Thuyền Trưởng" % HakiUI.number(int(pending["exp"])), 14, HakiUI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	var close_btn := HakiUI.button("ĐÓNG", "grey", Vector2(130, 44), 15)
	close_btn.pressed.connect(overlay.queue_free)
	btn_row.add_child(close_btn)

	var claim_btn := HakiUI.button("THU HOẠCH", "orange" if not pending.is_empty() else "grey", Vector2(170, 44), 16)
	claim_btn.disabled = pending.is_empty()
	claim_btn.pressed.connect(func():
		var gained := GameState.claim_patrol()
		overlay.queue_free()
		if gained.is_empty():
			return
		HakiUI.congrats(self, [
			{"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 84, HakiUI.number(int(gained["beri"]))), "name": "Beri"},
			{"icon": HakiUI.game_item("wood", 84, "x%d" % int(gained["wood"])), "name": "Gỗ đóng tàu"},
		], func(): SceneManager.change_scene(GameData.SCENE_LOBBY), "THU HOẠCH TUẦN TRA")
	)
	btn_row.add_child(claim_btn)
	col.add_child(btn_row)


func _build_chat_button() -> Control:
	var button := Button.new()
	button.custom_minimum_size = Vector2(58, 58)
	button.tooltip_text = "Cài đặt"
	button.focus_mode = Control.FOCUS_NONE
	button.text = "•••"
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color("fff5d8"))
	button.add_theme_stylebox_override("normal", UIKit.style(Color("102d43", 0.94), 28, Color("e3b14f"), 3, 4.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("1b4e70"), 28, Color("ffe18a"), 3, 5.0))
	button.add_theme_stylebox_override("pressed", UIKit.style(Color("0a2234"), 28, Color("e3b14f"), 3, 2.0))
	button.pressed.connect(func(): SceneManager.change_scene("res://scenes/settings.tscn"))
	return button


func _toggle_chat_panel() -> void:
	if is_instance_valid(_chat_panel):
		_chat_panel.queue_free()
		_chat_panel = null
		return
	_chat_panel = PanelContainer.new()
	_chat_panel.position = Vector2(88, 188)
	_chat_panel.custom_minimum_size = Vector2(320, 250)
	_chat_panel.z_index = 50
	_chat_panel.add_theme_stylebox_override("panel", UIKit.style(Color("132d40", 0.97), 14, Color("e2b24e"), 2, 8.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_chat_panel.add_child(col)
	var header := HBoxContainer.new()
	var title := UIKit.label("KHUNG CHAT", 18, Color("ffe08a"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := UIKit.button("×", Color("a73632"), 18, Vector2(34, 32))
	close.pressed.connect(_close_chat_panel)
	header.add_child(close)
	col.add_child(header)
	var message := UIKit.label("Kênh Thế giới\n\nChức năng chat sẽ khả dụng khi game có máy chủ và hệ thống bạn bè.", 14, Color("e4edf2"))
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(message)
	add_child(_chat_panel)


func _close_chat_panel() -> void:
	if is_instance_valid(_chat_panel):
		_chat_panel.queue_free()
	_chat_panel = null


# ---------------------------------------------------------------- RA KHƠI
func _build_sail_button() -> Control:
	var btn := TextureButton.new()
	btn.texture_normal = load(BUTTON_DIR + "ra_khoi.png")
	btn.texture_hover = btn.texture_normal
	btn.texture_pressed = btn.texture_normal
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(210, 160)
	btn.modulate = Color.WHITE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(func(): btn.modulate = Color(1.08, 1.08, 1.08, 1.0))
	btn.mouse_exited.connect(func(): btn.modulate = Color.WHITE)
	btn.button_down.connect(func(): btn.modulate = Color(0.86, 0.92, 1.0, 1.0))
	btn.button_up.connect(func(): btn.modulate = Color.WHITE)
	btn.pressed.connect(_on_sail_pressed)
	return btn


func _on_sail_pressed() -> void:
	if not GameState.has_valid_team():
		UIKit.toast(self, "Hãy chọn ít nhất một nhân vật trong mục Đội hình trước khi ra khơi.")
		return
	GameState.open_activities()


# ---------------------------------------------------------------- đội hình đứng trên bến
func _build_stage() -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", -8)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var i := 0
	for id in GameState.team.slice(0, 6):
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var character := UIKit.character_view(id, 125.0, Vector2(125, 135))
		# Ảnh nhân vật mặc định quay sang phải; lật riêng ở sảnh để quay vào màn hình.
		if character.get_child_count() > 0 and character.get_child(0) is Node2D:
			(character.get_child(0) as Node2D).scale.x = -1.0
		col.add_child(character)

		# Nhân vật xen kẽ cao/thấp một chút
		var lift := Control.new()
		lift.custom_minimum_size = Vector2(0, 0 if i % 2 == 0 else 8)
		lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(lift)

		grid.add_child(col)
		i += 1
	return grid


# ---------------------------------------------------------------- nút hình ảnh và nút phụ
## Nút tranh dùng chữ đã vẽ sẵn; các chức năng chưa có artwork tiếp tục dùng nút chữ tròn.
func _icon_button(it: Dictionary) -> Control:
	var scene: String = it["scene"]
	var unlock_level := int(it.get("unlock_level", 1))
	var locked: bool = GameState.player_level < unlock_level
	var base: Color = it["color"]
	if locked:
		base = base.darkened(0.45)

	var texture: Texture2D = _button_texture(it)
	if texture != null:
		var art_button := TextureButton.new()
		art_button.custom_minimum_size = it.get("button_size", Vector2(92, 92))
		art_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art_button.ignore_texture_size = true
		art_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		art_button.texture_normal = texture
		art_button.texture_hover = texture
		art_button.texture_pressed = texture
		art_button.modulate = Color(0.58, 0.58, 0.58, 1.0) if locked else Color.WHITE
		art_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not locked else Control.CURSOR_ARROW
		art_button.button_down.connect(func(): art_button.modulate = Color(0.82, 0.9, 1.0, 1.0) if not locked else Color(0.48, 0.48, 0.48, 1.0))
		art_button.button_up.connect(func(): art_button.modulate = Color(0.58, 0.58, 0.58, 1.0) if locked else Color.WHITE)
		art_button.pressed.connect(_on_item_pressed.bind(scene, unlock_level, String(it.get("activity_tab", ""))))
		if it.get("dot", false):
			_add_notification_dot(art_button)
		return art_button

	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(72, 72)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(52, 52)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	var rim := Color("fff2c2") if not locked else Color(1, 1, 1, 0.35)
	btn.add_theme_stylebox_override("normal", UIKit.style(base, 26, rim, 3, 0.0))
	btn.add_theme_stylebox_override("hover", UIKit.style(base.lightened(0.15), 26, rim, 3, 0.0))
	btn.add_theme_stylebox_override("pressed", UIKit.style(base.darkened(0.2), 26, rim, 3, 0.0))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var icon_path: String = String(it.get("icon", ICON_DIR + String(it["key"]) + ".png"))
	if ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		btn.text = String(it["label"]).substr(0, 1).to_upper()
		btn.add_theme_font_size_override("font_size", 22)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.pressed.connect(_on_item_pressed.bind(scene, unlock_level, String(it.get("activity_tab", ""))))
	col.add_child(btn)

	if it.get("dot", false):
		_add_notification_dot(btn)

	var name_label := UIKit.label(String(it["label"]), 13, UIKit.TEXT_COLOR if not locked else UIKit.MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(name_label)
	return col


func _button_texture(it: Dictionary) -> Texture2D:
	if it.has("texture"):
		var path := BUTTON_DIR + String(it["texture"])
		return load(path) as Texture2D if ResourceLoader.exists(path) else null
	if it.has("sheet_region") and ResourceLoader.exists(ACTIVITY_BUTTON_SHEET):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(ACTIVITY_BUTTON_SHEET)
		atlas.region = Rect2(float(it["sheet_region"]), 0.0, 724.0, 724.0)
		return atlas
	return null


func _add_notification_dot(button: Control) -> void:
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", UIKit.style(Color("ff3b30"), 9, Color.WHITE, 2, 0.0))
	dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -22
	dot.offset_right = -4
	dot.offset_top = 4
	dot.offset_bottom = 22
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(dot)


func _on_item_pressed(scene: String, unlock_level: int = 1, activity_tab: String = "") -> void:
	if GameState.player_level < unlock_level:
		UIKit.toast(self, "Mở khóa ở Cấp Thuyền Trưởng %d." % unlock_level)
		return
	if scene == "":
		UIKit.toast(self, "Tính năng này sắp ra mắt")
		return
	if activity_tab != "":
		GameState.pending_activity_tab = activity_tab
	SceneManager.change_scene(scene)
