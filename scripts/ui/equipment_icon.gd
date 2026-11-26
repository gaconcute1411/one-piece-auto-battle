extends Control
class_name EquipmentIcon

const FRAME_TEXTURE: Texture2D = preload("res://assets/equipment/equipment_frame.png")

var icon_path: String = ""


func _init(p_icon_path: String = "", icon_size: Vector2 = Vector2(64, 64)) -> void:
	icon_path = p_icon_path
	custom_minimum_size = icon_size
	size = icon_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	var art := TextureRect.new()
	art.name = "ItemArtwork"
	# Keep the entire square artwork within the frame opening, with a small inset
	# so long weapon tips and other sharp silhouettes never touch the border.
	art.anchor_left = 0.14
	art.anchor_right = 0.86
	art.anchor_top = 0.12
	art.anchor_bottom = 0.88
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if icon_path != "" and ResourceLoader.exists(icon_path):
		art.texture = load(icon_path) as Texture2D
	add_child(art)

	var frame := TextureRect.new()
	frame.name = "FrameOverlay"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.texture = FRAME_TEXTURE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
