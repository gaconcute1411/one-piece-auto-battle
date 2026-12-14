class_name HeroCard
extends Button
## Thẻ nhân vật kéo thả được, dùng chung cho Bố trận, Cổ vũ và Kỳ thi.
## slot >= 0: ô nhận thả. hero: nhân vật đang nằm trong thẻ (rỗng = ô trống).

signal dropped(slot: int, id: String)

var hero := ""
var slot := -1
var drag_enabled := true


func _get_drag_data(_at: Vector2) -> Variant:
	if hero == "" or not drag_enabled:
		return null
	var holder := Control.new()
	var face := HakiUI.face(hero, 76, false)
	face.position = Vector2(-38, -38)
	holder.add_child(face)
	set_drag_preview(holder)
	return {"character_id": hero}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return slot >= 0 and data is Dictionary and data.has("character_id")


func _drop_data(_at: Vector2, data: Variant) -> void:
	dropped.emit(slot, String(data["character_id"]))


func _skin(normal: StyleBox, hover: StyleBox) -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", normal)
	add_theme_stylebox_override("disabled", normal)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## Ảnh mặt vuông ở cột danh sách. marked: phủ dấu "đã xếp".
static func portrait(id: String, size: float, marked: bool = false) -> HeroCard:
	var card := HeroCard.new()
	card.hero = id
	card.custom_minimum_size = Vector2(size, size)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.tooltip_text = "%s · %s" % [GameData.char_name(id), GameData.battle_role_name(id)]
	card._skin(StyleBoxEmpty.new(), UIKit.style(Color(1, 0.85, 0.35, 0.35), 12, HakiUI.GOLD, 2, 0.0))
	var face := HakiUI.face(id, size)
	face.modulate = Color(0.5, 0.5, 0.5) if marked else Color.WHITE
	card.add_child(face)
	if marked:
		var label := HakiUI.text("Đã xếp", 13, HakiUI.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
		card.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return card


## Ô đội hình. corner: tên icon chỉ số ở góc dưới phải (để trống nếu không cần).
static func place(slot_index: int, id: String, selected: bool, corner: String = "", body: float = 92.0) -> HeroCard:
	var card := HeroCard.new()
	card.slot = slot_index
	card.hero = id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var skin := "card" if id != "" else "card_empty"
	card._skin(HakiUI.box(skin), HakiUI.box(skin, Color(1.2, 1.2, 1.2)))
	var centre := CenterContainer.new()
	card.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if id != "":
		centre.add_child(UIKit.character_view(id, body, Vector2(body * 1.15, body * 1.25)))
		var level := HakiUI.text("Lv%d" % GameState.level_of(id), 14, HakiUI.CREAM)
		card.add_child(level)
		level.position = Vector2(12, 8)
	else:
		centre.add_child(HakiUI.text("+", 46, HakiUI.GOLD))
	if corner != "":
		var icon := HakiUI.stat_icon(corner, 32)
		card.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		icon.offset_left = -42
		icon.offset_top = -42
		icon.offset_right = -8
		icon.offset_bottom = -8
	UIKit.ignore_mouse(centre)
	if selected:
		HakiUI.select_glow(card)
	return card


## Cột danh sách cuộn dọc bên trái. Trả về [ScrollContainer, VBoxContainer].
static func rail() -> Array:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	return [scroll, column]
