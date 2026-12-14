extends Control
## Màn hình tiêu đề vào game: nền cảnh biển, khung gỗ HakiUI, nút gỗ lớn.

const SEA_BG := "res://assets/backgrounds/lobby_sunny_sea.png"

var _coins_value: Label
var _roster_value: Label
var _confirm: ConfirmationDialog


func _ready() -> void:
	var bg_path := SEA_BG if ResourceLoader.exists(SEA_BG) else "res://background.jpg"
	UIKit.add_background(self, 0.28, bg_path)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 24
	center.offset_right = -24
	center.offset_top = 16
	center.offset_bottom = -36
	add_child(center)

	var card := HakiUI.panel("wood_panel")
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	var tag_wrap := CenterContainer.new()
	var tag := HakiUI.inset(6.0, Color(0.14, 0.06, 0.02, 0.85))
	tag.add_child(HakiUI.text("ĐẠI CHIẾN HẢI TẶC · 6 VS 6", 13, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	tag_wrap.add_child(tag)
	box.add_child(tag_wrap)

	var title := HakiUI.wrapped(GameData.GAME_TITLE, 42, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_outline_color", Color("240b03"))
	title.add_theme_constant_override("outline_size", 7)
	box.add_child(title)

	var subtitle := HakiUI.wrapped("Chiêu mộ đồng đội · Xếp đội hình · Chinh phục Tân Thế Giới", 15, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(subtitle)

	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 14)
	box.add_child(stats_row)

	_coins_value = HakiUI.text("—", 20, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	stats_row.add_child(_build_stat_box("XU HIỆN CÓ", _coins_value))

	_roster_value = HakiUI.text("—", 20, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	stats_row.add_child(_build_stat_box("NHÂN VẬT SỞ HỮU", _roster_value))

	var play_wrap := CenterContainer.new()
	var play := HakiUI.button("VÀO GAME", "orange", Vector2(340, 66), 26)
	_enable_focus(play)
	play.pressed.connect(_on_play)
	play_wrap.add_child(play)
	box.add_child(play_wrap)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)

	var reset := HakiUI.button("XÓA DỮ LIỆU", "red", Vector2(164, 44), 14)
	_enable_focus(reset)
	reset.pressed.connect(func(): _confirm.popup_centered())
	row.add_child(reset)

	# Nút Thoát chỉ hiện trên PC
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		var quit := HakiUI.button("THOÁT", "grey", Vector2(164, 44), 14)
		_enable_focus(quit)
		quit.pressed.connect(func(): get_tree().quit())
		row.add_child(quit)

	_refresh_stats()

	var ver_layer := MarginContainer.new()
	ver_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ver_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ver_layer.add_theme_constant_override("margin_left", 16)
	ver_layer.add_theme_constant_override("margin_bottom", 12)
	var ver := HakiUI.inset(6.0, Color(0.08, 0.04, 0.02, 0.82))
	ver.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ver.size_flags_vertical = Control.SIZE_SHRINK_END
	ver.add_child(HakiUI.text("v%s" % GameData.GAME_VERSION, 13, HakiUI.MUTED))
	ver_layer.add_child(ver)
	add_child(ver_layer)

	_confirm = ConfirmationDialog.new()
	_confirm.title = "Xóa dữ liệu"
	_confirm.dialog_text = "Xóa toàn bộ tiến trình (coin, nhân vật, điểm danh) và chơi lại từ đầu?"
	_confirm.ok_button_text = "Xóa"
	_confirm.cancel_button_text = "Hủy"
	_confirm.confirmed.connect(func():
		GameState.new_game()
		_refresh_stats()
		UIKit.toast(self, "Đã tạo dữ liệu mới"))
	add_child(_confirm)

	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	play.grab_focus()


func _enable_focus(btn: Button) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.set_corner_radius_all(12)
	focus_style.set_border_width_all(3)
	focus_style.border_color = HakiUI.GOLD
	focus_style.set_content_margin_all(0.0)
	btn.add_theme_stylebox_override("focus", focus_style)


func _build_stat_box(caption: String, val: Label) -> PanelContainer:
	var box := HakiUI.inset(8.0)
	box.custom_minimum_size = Vector2(180, 62)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	box.add_child(col)
	col.add_child(HakiUI.text(caption, 11, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(val)
	return box


func _refresh_stats() -> void:
	_coins_value.text = HakiUI.number(GameState.coins)
	_roster_value.text = "%d / %d" % [GameState.owned.size(), GameData.CHARACTERS.size()]


func _on_play() -> void:
	SceneManager.change_scene(GameData.SCENE_LOBBY)
