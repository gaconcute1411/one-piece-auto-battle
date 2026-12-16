class_name UIKit
extends RefCounted
## Hàm dựng giao diện dùng chung. Toàn bộ UI của các màn mới được dựng bằng code
## nên không cần chỉnh tay trong editor; muốn đổi giao diện thì sửa ở đây.

const CHARACTER_ANIMATIONS = preload("res://scripts/character_animations.gd")
const BACKGROUND_PATH := "res://assets/backgrounds/cabin.png"
const TEXT_COLOR := Color("fff9ec")
const MUTED_COLOR := Color("e6d8be")
const PANEL_COLOR := Color(0.06, 0.09, 0.16, 0.90)
const GOLD_COLOR := Color("ffe175")
const GOLD_BRIGHT := Color("fff3c4")
const BORDER_SUBTLE := Color(0.95, 0.82, 0.52, 0.24)
const BORDER_GOLD := Color("e6b85c")
const ACCENT_PRIMARY := Color("d94e2a")
const ACCENT_SECONDARY := Color("2b5a9e")
const ACCENT_NEUTRAL := Color("3b4459")
const DANGER_COLOR := Color("c9383e")
const SUCCESS_COLOR := Color("4cd98b")

static var _gradient_cache: Dictionary = {}


static func tier_color(tier: String) -> Color:
	match tier:
		"UR":
			return Color("ff4d6d")
		"SP":
			return Color("b678ff")
		_:
			return Color("ffc83d")


static func style(
	bg: Color,
	radius: int = 12,
	border: Color = Color(0, 0, 0, 0),
	border_w: int = 0,
	margin: float = 10.0,
	shadow_size: int = 0,
	shadow_offset: Vector2 = Vector2(0, 3)
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border_w)
	s.border_color = border
	s.set_content_margin_all(margin)
	s.anti_aliasing = true
	s.anti_aliasing_size = 1.0
	if shadow_size > 0:
		s.shadow_color = Color(0, 0, 0, 0.38)
		s.shadow_size = shadow_size
		s.shadow_offset = shadow_offset
	return s


static func _button_style(
	bg: Color,
	border: Color,
	bottom_bevel: int,
	shadow_size: int,
	shadow_offset_y: float
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(12)
	s.border_width_left = 1
	s.border_width_top = 2
	s.border_width_right = 1
	s.border_width_bottom = bottom_bevel
	s.border_color = border
	var press_shift := float(3 - bottom_bevel)
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 10.0 + press_shift
	s.content_margin_bottom = 10.0 - press_shift
	s.anti_aliasing = true
	s.anti_aliasing_size = 1.0
	if shadow_size > 0:
		s.shadow_color = Color(0, 0, 0, 0.36)
		s.shadow_size = shadow_size
		s.shadow_offset = Vector2(0, shadow_offset_y)
	return s


static func label(text: String, size: int = 20, color: Color = TEXT_COLOR, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", HakiUI.display_font() if size >= 22 else HakiUI.bold_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if color.get_luminance() > 0.36:
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.01, 0.92))
		var outline := 2
		if size >= 36:
			outline = 5
		elif size >= 24:
			outline = 4
		elif size >= 16:
			outline = 3
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.52))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 1 if size < 18 else 2)
	return l


static func _button_tone(color: Color) -> String:
	if color.s < 0.36:
		return "grey"
	if color.h < 0.045 or color.h > 0.93:
		return "red"
	if color.h < 0.18:
		return "orange"
	if color.h < 0.47:
		return "green"
	return "blue" if color.h < 0.69 else "purple"


static func button(text: String, color: Color = ACCENT_SECONDARY, font_size: int = 22, min_size: Vector2 = Vector2(160, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", HakiUI.display_font())
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color("fffdf7"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color("f2ead8"))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.52))
	b.add_theme_color_override("font_outline_color", Color("1f0d05"))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.50))
	b.add_theme_constant_override("shadow_offset_x", 0)
	b.add_theme_constant_override("shadow_offset_y", 2)
	# Nút đủ cao dùng ảnh nút bóng của HakiUI, chọn màu theo sắc của `color`; nút nhỏ giữ kiểu phẳng.
	if min_size.y >= 34.0:
		var skin := "btn_" + _button_tone(color)
		b.add_theme_stylebox_override("normal", HakiUI.box(skin))
		b.add_theme_stylebox_override("hover", HakiUI.box(skin, Color(1.12, 1.12, 1.12)))
		b.add_theme_stylebox_override("pressed", HakiUI.box(skin, Color(0.8, 0.8, 0.8)))
		b.add_theme_stylebox_override("disabled", HakiUI.box("btn_grey", Color(0.75, 0.75, 0.75)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		return b
	var normal_rim := color.lightened(0.28)
	normal_rim.a = 0.85
	var hover_rim := GOLD_BRIGHT.lerp(color.lightened(0.45), 0.45)
	var pressed_rim := color.darkened(0.32)
	var disabled_bg := color.darkened(0.55)
	disabled_bg.s *= 0.45
	b.add_theme_stylebox_override("normal", _button_style(color, normal_rim, 3, 3, 2.0))
	b.add_theme_stylebox_override("hover", _button_style(color.lightened(0.14), hover_rim, 3, 4, 2.0))
	b.add_theme_stylebox_override("pressed", _button_style(color.darkened(0.16), pressed_rim, 1, 1, 1.0))
	b.add_theme_stylebox_override("disabled", _button_style(disabled_bg, Color(1, 1, 1, 0.14), 1, 0, 0.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


static func panel(color: Color = PANEL_COLOR, radius: int = 14, border: Color = BORDER_SUBTLE, border_w: int = 2) -> PanelContainer:
	var p := PanelContainer.new()
	# Khung xanh đen đời cũ đổi sang nâu gỗ cho hợp bộ giao diện HakiUI.
	if color.get_luminance() < 0.16 and color.b > color.r:
		color = Color(0.16, 0.085, 0.045, color.a)
	p.add_theme_stylebox_override("panel", style(color, radius, border, border_w, 14.0, 4, Vector2(0, 2)))
	return p


static func divider(color: Color = BORDER_SUBTLE, height: int = 2) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, height)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func pill(
	text: String,
	bg: Color = Color(0.08, 0.13, 0.22, 0.9),
	border: Color = BORDER_SUBTLE,
	font_size: int = 14,
	text_color: Color = TEXT_COLOR
) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := style(bg, 999, border, 1, 6.0)
	s.content_margin_left = 12.0
	s.content_margin_right = 12.0
	s.content_margin_top = 4.0
	s.content_margin_bottom = 4.0
	box.add_theme_stylebox_override("panel", s)
	var lbl := label(text, font_size, text_color, HORIZONTAL_ALIGNMENT_CENTER)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	return box


static func _get_background_gradient(dim: float) -> GradientTexture2D:
	var key := clampi(roundi(dim * 100.0), 0, 100)
	if _gradient_cache.has(key):
		return _gradient_cache[key] as GradientTexture2D
	var d := float(key) / 100.0
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.02, 0.05, 0.11, clampf(d + 0.14, 0.0, 0.92)),
		Color(0.03, 0.06, 0.12, clampf(d - 0.06, 0.0, 0.90)),
		Color(0.02, 0.04, 0.09, clampf(d + 0.20, 0.0, 0.95)),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.5, 0.0)
	grad_tex.fill_to = Vector2(0.5, 1.0)
	grad_tex.width = 16
	grad_tex.height = 128
	_gradient_cache[key] = grad_tex
	return grad_tex


## Ảnh nền + lớp phủ tối có độ chuyển sắc nhẹ để UI nổi bật hơn. Thêm vào đầu tiên để nằm dưới cùng.
static func add_background(parent: Control, dim: float = 0.5, path: String = BACKGROUND_PATH) -> void:
	var tex := TextureRect.new()
	if ResourceLoader.exists(path):
		tex.texture = load(path)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tex)

	var shade := TextureRect.new()
	shade.texture = _get_background_gradient(dim)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shade)


## Một dòng thông báo nhỏ ở giữa phía trên, tự biến mất.
static func toast(host: Control, text: String) -> void:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	var previous := host.get_node_or_null("UIKitToast")
	if is_instance_valid(previous):
		host.remove_child(previous)
		previous.queue_free()

	var toast_box := CenterContainer.new()
	toast_box.name = "UIKitToast"
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_box.offset_left = 20.0
	toast_box.offset_right = -20.0
	toast_box.offset_top = 82.0
	toast_box.offset_bottom = 82.0
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.z_index = 50
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := style(Color(0.05, 0.08, 0.15, 0.94), 12, BORDER_GOLD, 2, 12.0, 8, Vector2(0, 4))
	s.content_margin_left = 20.0
	s.content_margin_right = 20.0
	p.add_theme_stylebox_override("panel", s)
	var lbl := label(text, 20, GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(lbl)
	toast_box.add_child(p)
	host.add_child(toast_box)

	var max_w := clampf(host.size.x - 96.0, 180.0, 560.0)
	var font := lbl.get_theme_font("font")
	if font != null and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20).x > max_w:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size.x = max_w

	toast_box.modulate.a = 0.0
	var tw := toast_box.create_tween()
	tw.tween_property(toast_box, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toast_box, "offset_top", 96.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toast_box, "offset_bottom", 96.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.55)
	tw.tween_property(toast_box, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(toast_box.queue_free)


## Hàng ô biểu diễn số sao (không dùng ký tự ★ để khỏi phụ thuộc font).
static func star_row(stars: int, max_stars: int = 5) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(max_stars):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(13, 13)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var filled := i < stars
		dot.add_theme_stylebox_override("panel", style(
			Color("ffc83d") if filled else Color(0.12, 0.16, 0.24, 0.65),
			4,
			Color("fff1b0") if filled else Color(1, 1, 1, 0.16),
			1,
			0.0))
		row.add_child(dot)
	return row


static func _contrast_text(bg: Color) -> Color:
	return Color("1a1206") if bg.srgb_to_linear().get_luminance() > 0.179 else Color.WHITE


## Pill nhỏ hiển thị bậc nhân vật (UR / SP / SSR).
static func tier_badge(tier: String, font_size: int = 16) -> Label:
	var base := tier_color(tier)
	var badge_bg := base.darkened(0.14)
	var fg := _contrast_text(badge_bg)
	var l := label(tier, font_size, fg, HORIZONTAL_ALIGNMENT_CENTER)
	if fg != Color.WHITE:
		l.add_theme_constant_override("outline_size", 0)
		l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	var s := style(badge_bg, 7, base.lightened(0.45), 1, 4.0)
	s.content_margin_left = 8.0
	s.content_margin_right = 8.0
	s.content_margin_top = 3.0
	s.content_margin_bottom = 3.0
	l.add_theme_stylebox_override("normal", s)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Khung chứa animation đứng của nhân vật; dùng idle_loop nếu chưa có battle_loop.
## silhouette = true -> bóng đen (nhân vật chưa sở hữu).
static func character_view(id: String, body_height: float, view_size: Vector2, silhouette: bool = false) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = view_size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The refreshed idle auras extend beyond their body-sized preview box.
	# Let those sprites render outside the box so Godot does not cut them into rectangles.
	var has_wide_idle_aura: bool = id in [
		"marco", "kaido", "aokiji", "ace", "akainu", "chopper", "enel", "doflamingo", "garp", "jinbei", "jozu",
		"sengoku", "whitebeard", "teach", "shirahoshi", "magellan", "law", "shanks", "sabo", "kizaru", "kuma",
		"rayleigh", "reiju", "zoro", "mansherry", "mihawk", "oden", "dragon", "big_mom", "buggy", "boa_hancock",
		"ivankov", "vivi",
		"luffy_gear5", "roger", "xebec", "bullet", "shiki", "gaban", "sanji", "uta", "katakuri", "yamato",
		"kid", "beckman", "nami", "robin", "perona",
	]
	holder.clip_contents = not has_wide_idle_aura
	var anchor := Node2D.new()
	anchor.position = Vector2(view_size.x * 0.5, view_size.y - 4.0)
	holder.add_child(anchor)
	var art_scale: float = GameData.character_art_scale(id)
	var max_height: float = maxf(8.0, view_size.y - 8.0)
	var display_height: float = minf(body_height * art_scale, max_height)
	var sf_path: String = CHARACTER_ANIMATIONS.spriteframes_path(id)
	var is_headless: bool = DisplayServer.get_name() == "headless"
	var sprite: CanvasItem = null
	if sf_path != "":
		if is_headless or ResourceLoader.has_cached(sf_path):
			sprite = CHARACTER_ANIMATIONS.create_sprite(id, display_height, 0)
		else:
			var preview: Sprite2D = CHARACTER_ANIMATIONS.create_static_preview(id, display_height, 0)
			if preview != null:
				if silhouette:
					preview.modulate = Color(0.02, 0.02, 0.05, 0.9)
				anchor.add_child(preview)
				_attach_async_animation(anchor, preview, id, sf_path, display_height, silhouette)
				return holder
			sprite = CHARACTER_ANIMATIONS.create_sprite(id, display_height, 0)
	if sprite != null:
		if silhouette:
			sprite.modulate = Color(0.02, 0.02, 0.05, 0.9)
		anchor.add_child(sprite)
	else:
		var path: String = "res://assets/characters_static/%s.png" % id
		if ResourceLoader.exists(path):
			var texture := load(path) as Texture2D
			if texture != null:
				var still := Sprite2D.new()
				still.name = "StaticCharacterArt_" + id
				still.texture = texture
				still.centered = false
				still.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				var max_width: float = maxf(8.0, view_size.x - 8.0)
				var image_scale: float = minf(display_height / texture.get_height(), max_width / texture.get_width())
				still.scale = Vector2.ONE * image_scale
				still.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
				if silhouette:
					still.modulate = Color(0.02, 0.02, 0.05, 0.9)
				anchor.add_child(still)
	return holder


static var _async_active_path: String = ""


static func _attach_async_animation(anchor: Node2D, preview: Sprite2D, id: String, sf_path: String, display_height: float, silhouette: bool) -> void:
	var loader := _AsyncCharacterLoader.new()
	loader.setup(anchor, preview, id, sf_path, display_height, silhouette)
	anchor.add_child(loader)


class _AsyncCharacterLoader extends Node:
	var _anchor: Node2D
	var _preview: Sprite2D
	var _id: String
	var _path: String
	var _height: float
	var _silhouette: bool
	var _requested: bool = false
	var _warmup_frames: int = 2

	func setup(anchor: Node2D, preview: Sprite2D, id: String, sf_path: String, display_height: float, silhouette: bool) -> void:
		_anchor = anchor
		_preview = preview
		_id = id
		_path = sf_path
		_height = display_height
		_silhouette = silhouette

	func _exit_tree() -> void:
		if _requested and UIKit._async_active_path == _path:
			UIKit._async_active_path = ""

	func _process(_delta: float) -> void:
		if not is_instance_valid(_anchor):
			queue_free()
			return
		if _warmup_frames > 0:
			_warmup_frames -= 1
			return
		if not _requested:
			if ResourceLoader.has_cached(_path):
				_apply_frames(load(_path) as SpriteFrames)
				queue_free()
				return
			if UIKit._async_active_path != "" and UIKit._async_active_path != _path:
				return
			UIKit._async_active_path = _path
			ResourceLoader.load_threaded_request(_path, "SpriteFrames")
			_requested = true
			return
		var status := ResourceLoader.load_threaded_get_status(_path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if UIKit._async_active_path == _path:
			UIKit._async_active_path = ""
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_apply_frames(ResourceLoader.load_threaded_get(_path) as SpriteFrames)
		queue_free()

	func _apply_frames(frames: SpriteFrames) -> void:
		if frames == null or not is_instance_valid(_anchor):
			return
		var anim := CHARACTER_ANIMATIONS.create_sprite_from_frames(_id, _height, 0, frames)
		if anim == null:
			return
		if _silhouette:
			anim.modulate = Color(0.02, 0.02, 0.05, 0.9)
		_anchor.add_child(anim)
		if is_instance_valid(_preview):
			_preview.queue_free()


## Đặt mouse_filter = IGNORE cho cả cây con (để click xuyên xuống Button cha).
static func ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		ignore_mouse(c)
