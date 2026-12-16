extends CanvasLayer
## Chuyển scene có hiệu ứng mờ dần (autoload: SceneManager) và xử lý phím Esc / nút Back.

var _fade: ColorRect
var _busy: bool = false


func _ready() -> void:
	# Nút Back trên Android do handle_back() xử lý, không để hệ thống tự thoát game.
	get_tree().quit_on_go_back = false
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root_theme := Theme.new()
	root_theme.default_font = HakiUI.body_font()
	get_tree().root.theme = root_theme
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.03, 0.06, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	_ensure_audio.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if handle_back():
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


## Xử lý Esc (PC) hoặc Back (Android). Trả về true nếu đã xử lý.
func handle_back() -> bool:
	if _busy:
		return true
	var current := get_tree().current_scene
	if current == null or not is_instance_valid(current):
		return false

	var path := String(current.scene_file_path)
	if _is_battle_scene(current, path):
		return false

	# 1. Đóng hộp thoại / bảng phụ trên cùng nếu đang mở.
	if _close_top_modal(current):
		return true

	# 2. Cho màn hiện tại tự đóng bảng phụ nội bộ nếu có.
	if current.has_method("handle_back") and bool(current.call("handle_back")):
		return true

	# 3. Ở Sảnh hoặc Màn tiêu đề: hỏi trước khi thoát game.
	if path.ends_with("/lobby.tscn") or path.ends_with("/title_screen.tscn"):
		HakiUI.confirm(
			current,
			"THOÁT GAME",
			"Bạn có chắc muốn thoát khỏi trò chơi?",
			func(): get_tree().quit(),
			"THOÁT",
			"Ở LẠI",
			true
		)
		return true

	# 4. Về đúng nơi nút X của màn đó dẫn tới.
	if path.ends_with("/character_detail.tscn") or path.ends_with("/pets.tscn"):
		change_scene(GameData.SCENE_ROSTER)
		return true
	if path.ends_with("/impel_down.tscn") or path.ends_with("/log_pose.tscn") or path.ends_with("/marine_exam.tscn"):
		GameState.open_activities("activities")
		return true
	if path.begins_with("res://scenes/"):
		change_scene(GameData.SCENE_LOBBY)
		return true
	return false


func _is_battle_scene(current: Node, path: String) -> bool:
	if path.ends_with("/battle.tscn") or path == "res://battle.tscn":
		return true
	var scr: Script = current.get_script() as Script
	return scr != null and String(scr.resource_path).ends_with("/battle.gd")


func _close_top_modal(current: Node) -> bool:
	var modals := get_tree().get_nodes_in_group("haki_modal")
	for i in range(modals.size() - 1, -1, -1):
		var node: Node = modals[i]
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			if not (node is CanvasItem) or (node as CanvasItem).visible:
				node.queue_free()
				return true

	var best_overlay: Control = null
	var best_z := -1
	for child in current.get_children():
		# Dòng thông báo tự biến mất, không tính là bảng đang mở.
		if child is Control and child.name != &"UIKitToast" and not child.is_queued_for_deletion() and child.visible and child.z_index >= 30:
			if child.z_index >= best_z:
				best_z = child.z_index
				best_overlay = child
	if best_overlay != null:
		# Bảng có việc phải làm khi đóng (làm mới màn, chạy tiếp hoạt cảnh) tự khai báo "on_back".
		if best_overlay.has_meta("on_back"):
			(best_overlay.get_meta("on_back") as Callable).call()
		else:
			best_overlay.queue_free()
		return true
	return false


## Godot editor đang mở từng ghi đè project.godot và làm mất autoload AudioManager:
## thiếu thì tự thêm, để âm thanh và màn Cài đặt không phụ thuộc vào file đó.
func _ensure_audio() -> void:
	if get_node_or_null("/root/AudioManager") != null:
		return
	var audio: Node = load("res://scripts/autoload/audio_manager.gd").new()
	audio.name = "AudioManager"
	get_tree().root.add_child(audio)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		audio.call("_on_node_added", button)


func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP     # chặn click khi đang chuyển
	var t_out := create_tween()
	t_out.tween_property(_fade, "modulate:a", 1.0, 0.18)
	await t_out.finished
	Engine.time_scale = 1.0     # battle có nút tăng tốc, trả về bình thường khi rời trận
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Không mở được scene: %s" % path)
	await get_tree().process_frame
	await get_tree().process_frame
	var t_in := create_tween()
	t_in.tween_property(_fade, "modulate:a", 0.0, 0.22)
	await t_in.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
