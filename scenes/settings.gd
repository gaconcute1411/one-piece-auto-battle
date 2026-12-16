extends Control
## Màn Cài đặt: âm lượng nhạc, hiệu ứng, tốc độ trận mặc định, rung màn hình, toàn màn hình.
## Lưu riêng ở user://settings.cfg thông qua AudioManager (không ghi vào save.json).

const AUDIO := preload("res://scripts/autoload/audio_manager.gd")

@onready var _audio: AUDIO = get_node("/root/AudioManager")
var _music_value_label: Label
var _sfx_value_label: Label


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var content := HakiUI.titled_screen(self, "CÀI ĐẶT", [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_child(center)

	var panel := HakiUI.panel("wood_panel")
	panel.custom_minimum_size = Vector2(780, 490)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	# --- Khối 1: Âm thanh trên giấy da ---
	var audio_paper := HakiUI.panel("parchment")
	var audio_col := VBoxContainer.new()
	audio_col.add_theme_constant_override("separation", 10)
	audio_paper.add_child(audio_col)
	audio_col.add_child(HakiUI.text("ÂM THANH", 18, HakiUI.INK))

	var music_row := HBoxContainer.new()
	music_row.add_theme_constant_override("separation", 12)
	var music_lbl := HakiUI.text("Âm lượng nhạc nền", 15, HakiUI.INK)
	music_lbl.custom_minimum_size.x = 200
	music_row.add_child(music_lbl)
	var music_slider := HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 100.0
	music_slider.step = 1.0
	music_slider.value = roundf(_audio.music_volume * 100.0)
	music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	music_slider.value_changed.connect(_on_music_changed)
	music_row.add_child(music_slider)
	_music_value_label = HakiUI.text("%d%%" % roundi(_audio.music_volume * 100.0), 15, HakiUI.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	_music_value_label.custom_minimum_size.x = 56
	music_row.add_child(_music_value_label)
	audio_col.add_child(music_row)

	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 12)
	var sfx_lbl := HakiUI.text("Âm lượng hiệu ứng", 15, HakiUI.INK)
	sfx_lbl.custom_minimum_size.x = 200
	sfx_row.add_child(sfx_lbl)
	var sfx_slider := HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.step = 1.0
	sfx_slider.value = roundf(_audio.sfx_volume * 100.0)
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sfx_slider.value_changed.connect(_on_sfx_changed)
	sfx_row.add_child(sfx_slider)
	_sfx_value_label = HakiUI.text("%d%%" % roundi(_audio.sfx_volume * 100.0), 15, HakiUI.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	_sfx_value_label.custom_minimum_size.x = 56
	sfx_row.add_child(_sfx_value_label)
	var test_btn := HakiUI.button("THỬ", "blue", Vector2(78, 44), 13)
	test_btn.pressed.connect(func(): _audio.play_sfx("reward"))
	sfx_row.add_child(test_btn)
	audio_col.add_child(sfx_row)
	audio_col.add_child(HakiUI.text(AUDIO.MUSIC_CREDIT, 12, HakiUI.INK_SOFT))

	col.add_child(audio_paper)

	# --- Khối 2: Trận đấu & Hiển thị ---
	var play_box := HakiUI.inset(14.0)
	var play_col := VBoxContainer.new()
	play_col.add_theme_constant_override("separation", 12)
	play_box.add_child(play_col)
	play_col.add_child(HakiUI.text("TRẬN ĐẤU & HIỂN THỊ", 17, HakiUI.GOLD))

	# Tốc độ trận mặc định
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 10)
	var speed_lbl := HakiUI.text("Tốc độ trận mặc định", 15, HakiUI.CREAM)
	speed_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_row.add_child(speed_lbl)
	for spd in [1, 2, 3]:
		var speed_val: int = int(spd)
		var active: bool = _audio.default_battle_speed == speed_val
		var btn := HakiUI.button("x%d" % speed_val, "orange" if active else "blue", Vector2(76, 44), 15)
		if active:
			HakiUI.select_glow(btn)
		btn.pressed.connect(_set_battle_speed.bind(speed_val))
		speed_row.add_child(btn)
	play_col.add_child(speed_row)

	# Rung màn hình
	var shake_row := HBoxContainer.new()
	shake_row.add_theme_constant_override("separation", 10)
	var shake_lbl := HakiUI.text("Rung màn hình khi tung chiêu", 15, HakiUI.CREAM)
	shake_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_row.add_child(shake_lbl)
	var shake_on := _audio.screen_shake_enabled
	var shake_btn := HakiUI.button("ĐANG BẬT" if shake_on else "ĐÃ TẮT", "green" if shake_on else "grey", Vector2(144, 44), 14)
	shake_btn.pressed.connect(_toggle_shake)
	shake_row.add_child(shake_btn)
	play_col.add_child(shake_row)

	# Toàn màn hình
	var fs_row := HBoxContainer.new()
	fs_row.add_theme_constant_override("separation", 10)
	var fs_lbl := HakiUI.text("Chế độ toàn màn hình", 15, HakiUI.CREAM)
	fs_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs_row.add_child(fs_lbl)
	var fs_on := _audio.fullscreen_enabled
	var fs_btn := HakiUI.button("TOÀN MÀN HÌNH" if fs_on else "CỬA SỔ", "green" if fs_on else "blue", Vector2(174, 44), 14)
	fs_btn.pressed.connect(_toggle_fullscreen)
	fs_row.add_child(fs_btn)
	play_col.add_child(fs_row)

	col.add_child(play_box)

	# --- Chân trang ---
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	var reset_btn := HakiUI.button("MẶC ĐỊNH", "grey", Vector2(160, 44), 15)
	reset_btn.pressed.connect(_reset_defaults)
	foot.add_child(reset_btn)
	var done_btn := HakiUI.button("XONG", "orange", Vector2(160, 44), 16)
	done_btn.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	foot.add_child(done_btn)
	col.add_child(foot)


func _on_music_changed(val: float) -> void:
	_audio.music_volume = val / 100.0
	_audio.save_settings()
	if is_instance_valid(_music_value_label):
		_music_value_label.text = "%d%%" % roundi(val)


func _on_sfx_changed(val: float) -> void:
	_audio.sfx_volume = val / 100.0
	_audio.save_settings()
	if is_instance_valid(_sfx_value_label):
		_sfx_value_label.text = "%d%%" % roundi(val)


func _set_battle_speed(spd: int) -> void:
	_audio.default_battle_speed = spd
	_audio.save_settings()
	_build()


func _toggle_shake() -> void:
	_audio.screen_shake_enabled = not _audio.screen_shake_enabled
	_audio.save_settings()
	_build()


func _toggle_fullscreen() -> void:
	_audio.fullscreen_enabled = not _audio.fullscreen_enabled
	_audio.save_settings()
	_build()


func _reset_defaults() -> void:
	_audio.music_volume = 0.75
	_audio.sfx_volume = 0.85
	_audio.default_battle_speed = 1
	_audio.screen_shake_enabled = true
	_audio.fullscreen_enabled = false
	_audio.save_settings()
	UIKit.toast(self, "Đã khôi phục cài đặt mặc định.")
	_build()
