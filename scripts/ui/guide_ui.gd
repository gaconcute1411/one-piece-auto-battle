class_name GuideUI
extends RefCounted
## Hướng dẫn người mới (5 bước có mũi tên chỉ nút ở sảnh) và nút "?" mở bảng luật ngắn.

const TUTORIAL_STEPS := [
	{
		"title": "1/5 · Xếp đội hình",
		"body": "Bấm Đội hình ở thanh dưới để chọn tối đa 6 nhân vật. Đặt Tiên phong và Đấu sĩ ở hàng trước để che chắn cho hàng sau.",
		"target": Vector2(72, 578),
		"arrow_deg": 90.0,
	},
	{
		"title": "2/5 · Đánh ải 1-1",
		"body": "Bấm nút RA KHƠI ở góc dưới phải để mở Đại Hải Trình và chinh phục ải 1-1 Biển Đông.",
		"target": Vector2(1035, 558),
		"arrow_deg": 90.0,
	},
	{
		"title": "3/5 · Nhận thưởng mỗi ngày",
		"body": "Góc trên phải có Hoạt động, Nhiệm vụ và Sự kiện. Nhớ nhận quà điểm danh và phần thưởng mốc truy nã.",
		"target": Vector2(920, 108),
		"arrow_deg": -90.0,
	},
	{
		"title": "4/5 · Mặc trang bị",
		"body": "Mở Trang bị để lắp vũ khí, giáp, ngọc, trái ác quỷ và pet cho từng nhân vật. Mỗi người mang được một pet và chỉ người đó nhận chỉ số.",
		"target": Vector2(226, 578),
		"arrow_deg": 90.0,
	},
	{
		"title": "5/5 · Chiêu mộ đồng đội",
		"body": "Dùng xu kiếm được vào mục Chiêu mộ để mở thêm nhân vật UR/SP/SSR mới và tích bản sao nâng sao.",
		"target": Vector2(382, 578),
		"arrow_deg": 90.0,
	},
]


## Hiện hướng dẫn người mới ở sảnh nếu chưa xem và chưa vượt ải 1-1.
static func show_lobby_tutorial(host: Control, force: bool = false) -> Control:
	var audio := host.get_node_or_null("/root/AudioManager")
	var done := bool(audio.get("tutorial_done")) if audio != null else false
	if not force and (done or GameState.is_stage_cleared(1)):
		return null
	var overlay := _TutorialOverlay.new()
	host.add_child(overlay)
	return overlay


## Thêm nút "?" ở góc trên màn hình, bấm vào mở bảng luật ngắn bằng giấy da.
static func add_help_button(host: Control, title: String, lines: Array[String], pos: Vector2 = Vector2(354, 14)) -> Button:
	var btn := HakiUI.button("?", "blue", Vector2(44, 44), 19)
	btn.position = pos
	btn.tooltip_text = "Xem luật chơi"
	btn.z_index = 25
	btn.pressed.connect(func(): show_rules_popup(host, title, lines))
	host.add_child(btn)
	return btn


static func show_rules_popup(host: Control, title: String, lines: Array[String]) -> Control:
	var prev := host.get_node_or_null("RulesPopup")
	if is_instance_valid(prev):
		prev.queue_free()

	var overlay := ColorRect.new()
	overlay.name = "RulesPopup"
	overlay.color = Color(0.03, 0.02, 0.01, 0.66)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 55
	host.add_child(overlay)

	var paper := HakiUI.panel("parchment")
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	paper.offset_left = -310
	paper.offset_right = 310
	paper.offset_top = -205
	paper.offset_bottom = 205
	overlay.add_child(paper)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	paper.add_child(col)

	col.add_child(HakiUI.text(title, 21, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var line_div := ColorRect.new()
	line_div.color = Color("9e7545")
	line_div.custom_minimum_size.y = 2
	col.add_child(line_div)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for item in lines:
		list.add_child(HakiUI.wrapped("• " + item, 14, HakiUI.INK_SOFT))

	var close := HakiUI.button("ĐÃ HIỂU", "orange", Vector2(160, 44), 16)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(overlay.queue_free)
	col.add_child(close)
	return overlay


class _TutorialOverlay extends ColorRect:
	var _step: int = 0
	var _arrow: TextureRect
	var _ring: Panel
	var _title_lbl: Label
	var _body_lbl: Label
	var _next_btn: Button

	func _ready() -> void:
		name = "NewPlayerTutorial"
		color = Color(0.02, 0.01, 0.01, 0.56)
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		z_index = 65
		set_meta("on_back", _finish)

		_ring = Panel.new()
		_ring.size = Vector2(96, 96)
		_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ring_style := UIKit.style(Color.TRANSPARENT, 16, HakiUI.GOLD, 4, 0.0)
		ring_style.draw_center = false
		_ring.add_theme_stylebox_override("panel", ring_style)
		add_child(_ring)

		_arrow = HakiUI.picture(HakiUI.DIR + "arrow.png", Vector2(46, 62))
		_arrow.size = Vector2(46, 62)
		_arrow.pivot_offset = Vector2(23, 31)
		add_child(_arrow)

		var paper := HakiUI.panel("parchment")
		paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		paper.offset_left = -280
		paper.offset_right = 280
		paper.offset_top = -126
		paper.offset_bottom = 114
		add_child(paper)

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 10)
		paper.add_child(col)

		_title_lbl = HakiUI.text("", 20, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		col.add_child(_title_lbl)

		_body_lbl = HakiUI.wrapped("", 15, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(_body_lbl)

		var buttons := HBoxContainer.new()
		buttons.alignment = BoxContainer.ALIGNMENT_CENTER
		buttons.add_theme_constant_override("separation", 16)
		col.add_child(buttons)

		var skip := HakiUI.button("BỎ QUA", "grey", Vector2(140, 44), 15)
		skip.pressed.connect(_finish)
		buttons.add_child(skip)

		_next_btn = HakiUI.button("TIẾP THEO", "orange", Vector2(160, 44), 15)
		_next_btn.pressed.connect(_advance)
		buttons.add_child(_next_btn)

		_apply_step()

	func _apply_step() -> void:
		var data: Dictionary = TUTORIAL_STEPS[_step]
		_title_lbl.text = String(data["title"])
		_body_lbl.text = String(data["body"])
		_next_btn.text = "BẮT ĐẦU!" if _step >= TUTORIAL_STEPS.size() - 1 else "TIẾP THEO"
		var target: Vector2 = data["target"]
		var deg: float = float(data["arrow_deg"])
		_ring.position = target - _ring.size * 0.5
		_arrow.rotation_degrees = deg
		var offset_dir := Vector2(0, -76) if deg > 0.0 else Vector2(0, 76)
		_arrow.position = target + offset_dir - _arrow.size * 0.5

	func _advance() -> void:
		if _step >= TUTORIAL_STEPS.size() - 1:
			_finish()
			return
		_step += 1
		_apply_step()

	func _finish() -> void:
		var audio := get_node_or_null("/root/AudioManager")
		if audio != null:
			audio.set("tutorial_done", true)
			audio.call("save_settings")
		queue_free()
