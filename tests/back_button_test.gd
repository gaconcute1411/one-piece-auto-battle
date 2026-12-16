extends Control
## Test phím Esc / nút Back: đóng bảng phụ phải chạy đúng việc mà nút trên bảng đó làm.
##
## Chạy headless:
##   Godot --headless --path . res://tests/back_button_test.tscn

var _failures: Array[String] = []


func _ready() -> void:
	GameState.disk_save_enabled = false
	GameState.new_game()
	GameState.coins = 100000
	_check(not get_tree().quit_on_go_back, "nút Back của Android vẫn tự thoát game")

	# Dòng thông báo không phải bảng phụ.
	UIKit.toast(self, "Thử")
	_check(not SceneManager._close_top_modal(self), "Esc chỉ đóng dòng thông báo thay vì quay lại")

	# Hộp Chúc mừng: Esc phải gọi on_close đúng một lần như nút NHẬN.
	var calls := [0]
	HakiUI.congrats(self, [], func(): calls[0] += 1)
	_check(SceneManager._close_top_modal(self), "Esc không đóng hộp Chúc mừng")
	SceneManager._close_top_modal(self)
	_check(calls[0] == 1, "on_close của hộp Chúc mừng được gọi %d lần" % calls[0])

	# Hộp xác nhận: Esc là hủy.
	var confirmed := [false]
	HakiUI.confirm(self, "Thử", "Thử", func(): confirmed[0] = true)
	_check(SceneManager._close_top_modal(self) and not confirmed[0], "Esc phải hủy hộp xác nhận")

	# Kết quả chiêu mộ: nhấn Esc liên tục vẫn phải thoát ra và mở khóa nút chiêu mộ.
	var gacha: Control = load(GameData.SCENE_GACHA).instantiate()
	add_child(gacha)
	await get_tree().process_frame
	gacha._on_pull(10)
	for i in range(100):
		if not gacha._busy:
			break
		SceneManager._close_top_modal(gacha)
		await get_tree().create_timer(0.1).timeout
	_check(not gacha._busy and gacha._overlay == null, "Esc làm kẹt màn kết quả chiêu mộ")
	gacha.queue_free()

	print("BACK_BUTTON_TEST: failures=%d" % _failures.size())
	for line in _failures:
		print("  [FAIL] %s" % line)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
