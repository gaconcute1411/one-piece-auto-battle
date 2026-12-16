class_name HakiUI
extends RefCounted
## Bộ giao diện gỗ dùng cho các màn chính: khung, nút, tab, ô vật phẩm, bảng chúc mừng.
## Ảnh nằm ở res://assets/ui. Quy ước và danh sách asset: docs/haki_ui_design.md.

const DIR := "res://assets/ui/"
const FONT_BODY_PATH := "res://assets/fonts/BeVietnamPro-SemiBold.ttf"
const FONT_BOLD_PATH := "res://assets/fonts/BeVietnamPro-Bold.ttf"
const FONT_DISPLAY_PATH := "res://assets/fonts/BeVietnamPro-ExtraBold.ttf"
const GOLD := Color("ffe570")
const CREAM := Color("fff9eb")
const GREEN := Color("80ff72")
const INK := Color("2a1408")
const INK_SOFT := Color("522f14")
const MUTED := Color("f2e3c6")
const RED := Color("ff7466")

## Lề chín mảnh [trái, trên, phải, dưới] và lề nội dung [ngang, dọc].
const NINE := {
	"btn_green": [[18, 18, 18, 18], [14, 6]],
	"btn_orange": [[18, 18, 18, 18], [14, 6]],
	"btn_red": [[18, 18, 18, 18], [14, 6]],
	"btn_blue": [[18, 18, 18, 18], [14, 6]],
	"btn_purple": [[18, 18, 18, 18], [14, 6]],
	"btn_grey": [[18, 18, 18, 18], [14, 6]],
	"tab_active": [[40, 24, 40, 26], [10, 10]],
	"tab_idle": [[40, 24, 40, 26], [10, 10]],
	"counter": [[18, 12, 18, 12], [14, 4]],
	"banner": [[22, 14, 40, 14], [34, 8]],
	"parchment": [[34, 34, 34, 34], [24, 22]],
	"wood_panel": [[36, 36, 36, 36], [26, 28]],
	"card": [[28, 28, 28, 40], [8, 8]],
	"card_empty": [[26, 26, 26, 26], [8, 8]],
}
const RARITY_FRAMES := {"green": "frame_green", "blue": "frame_blue", "purple": "frame_purple", "orange": "frame_orange", "red": "frame_red", "apex": "frame_apex"}
const TIER_FRAMES := {"SSR": "frame_orange", "SP": "frame_purple", "UR": "frame_red"}

static var _bold: Font
static var _display: Font
static var _body: Font


static func texture(name: String) -> Texture2D:
	var path := DIR + name + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func box(name: String, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var result := StyleBoxTexture.new()
	result.texture = texture(name)
	result.modulate_color = tint
	var nine: Array = NINE[name]
	result.texture_margin_left = nine[0][0]
	result.texture_margin_top = nine[0][1]
	result.texture_margin_right = nine[0][2]
	result.texture_margin_bottom = nine[0][3]
	result.content_margin_left = nine[1][0]
	result.content_margin_right = nine[1][0]
	result.content_margin_top = nine[1][1]
	result.content_margin_bottom = nine[1][1]
	return result


static func _load_font(path: String) -> Font:
	if FileAccess.file_exists(path):
		var f := FontFile.new()
		if f.load_dynamic_font(path) == OK:
			return f
	if ResourceLoader.exists(path):
		var loaded := load(path) as Font
		if loaded != null:
			return loaded
	return null


static func body_font() -> Font:
	if _body == null:
		var loaded := _load_font(FONT_BODY_PATH)
		_body = loaded if loaded != null else ThemeDB.fallback_font
	return _body


static func bold_font() -> Font:
	if _bold == null:
		var loaded := _load_font(FONT_BOLD_PATH)
		if loaded != null:
			_bold = loaded
		else:
			var fallback := FontVariation.new()
			fallback.base_font = ThemeDB.fallback_font
			fallback.variation_embolden = 0.55
			_bold = fallback
	return _bold


static func display_font() -> Font:
	if _display == null:
		var loaded := _load_font(FONT_DISPLAY_PATH)
		_display = loaded if loaded != null else bold_font()
	return _display


## Chữ rõ nét có viền tối trên nền gỗ. Trên giấy da truyền màu INK / INK_SOFT (tự bỏ viền).
static func text(content: String, size: int = 15, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", display_font() if size >= 20 else bold_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if color.get_luminance() > 0.36:
		label.add_theme_color_override("font_outline_color", Color("1c0b04"))
		var outline := 3
		if size >= 22:
			outline = 5
		elif size >= 16:
			outline = 4
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.52))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 2 if size >= 16 else 1)
	return label


static func wrapped(content: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := text(content, size, color, align)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


static func _skin(button: Button, normal: StyleBox, hover: StyleBox, pressed: StyleBox, disabled: StyleBox) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_font_override("font", display_font())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("fffdf6"))
	button.add_theme_color_override("font_disabled_color", Color("d8d1c5"))
	button.add_theme_color_override("font_outline_color", Color("1f0d05"))
	button.add_theme_constant_override("outline_size", 4)
	button.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.52))
	button.add_theme_constant_override("shadow_offset_x", 0)
	button.add_theme_constant_override("shadow_offset_y", 2)


## tone: "green" | "orange" | "red" | "blue" | "purple" | "grey"
static func button(content: String, tone: String = "green", size: Vector2 = Vector2(130, 44), font_size: int = 15) -> Button:
	var result := Button.new()
	result.text = content
	result.custom_minimum_size = size
	var skin := "btn_" + tone
	_skin(result, box(skin), box(skin, Color(1.12, 1.12, 1.12)), box(skin, Color(0.8, 0.8, 0.8)), box("btn_grey", Color(0.75, 0.75, 0.75)))
	result.add_theme_font_size_override("font_size", font_size)
	return result


static func tab(content: String, active: bool, width: float = 150.0) -> Button:
	var result := Button.new()
	result.text = content
	result.custom_minimum_size = Vector2(width, 62 if active else 54)
	result.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var skin := "tab_active" if active else "tab_idle"
	_skin(result, box(skin), box(skin, Color(1.15, 1.15, 1.15)), box(skin), box(skin))
	result.add_theme_font_size_override("font_size", 16)
	return result


static func close_button(on_press: Callable) -> TextureButton:
	var result := TextureButton.new()
	result.texture_normal = texture("close")
	result.ignore_texture_size = true
	result.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = Vector2(58, 58)
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.mouse_entered.connect(func(): result.modulate = Color(1.15, 1.15, 1.15))
	result.mouse_exited.connect(func(): result.modulate = Color.WHITE)
	result.pressed.connect(on_press)
	return result


## Mũi tên vàng lật trang; left = true thì quay sang trái.
static func arrow(left: bool, on_press: Callable, size: Vector2 = Vector2(38, 66)) -> TextureButton:
	var result := TextureButton.new()
	result.texture_normal = texture("arrow")
	result.ignore_texture_size = true
	result.flip_h = left
	result.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = size
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.pressed.connect(on_press)
	return result


## kind: "wood_panel" | "parchment" | "card" | "card_empty" | "counter" | "banner"
static func panel(kind: String = "wood_panel") -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", box(kind))
	return result


## Khung tối viền mảnh nằm trong tấm gỗ.
static func inset(margin: float = 10.0, color: Color = Color(0.10, 0.045, 0.02, 0.78)) -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", UIKit.style(color, 10, Color("b98852"), 2, margin))
	return result


static func picture(path: String, size: Vector2) -> TextureRect:
	var result := TextureRect.new()
	result.custom_minimum_size = size
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if path != "" and ResourceLoader.exists(path):
		result.texture = load(path) as Texture2D
	return result


## Viền sáng xanh cho ô đang chọn, phủ lên trên node cha.
static func select_glow(parent: Control) -> void:
	var glow := Panel.new()
	var ring := UIKit.style(Color.TRANSPARENT, 12, Color("5fe0ff"), 4, 0.0)
	ring.draw_center = false
	glow.add_theme_stylebox_override("panel", ring)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Chữ trên giấy da: bỏ viền và bóng, màu sáng đổi thành màu mực.
static func inkify(node: Node) -> void:
	if node is BaseButton:
		return
	if node is Label:
		var label := node as Label
		label.add_theme_constant_override("outline_size", 0)
		label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		label.add_theme_font_override("font", bold_font())
		if label.get_theme_color("font_color").get_luminance() > 0.4:
			label.add_theme_color_override("font_color", INK_SOFT)
	for child in node.get_children():
		inkify(child)


static func stat_icon(stat: String, size: float = 22.0) -> TextureRect:
	return picture(DIR + "stats/%s.png" % stat, Vector2(size, size))


## Một dòng [icon] giá trị.
static func stat_value(stat: String, value: String, size: int = 14, color: Color = GREEN) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stat_icon(stat, size + 8.0))
	row.add_child(text(value, size, color))
	return row


static func power(value: int, size: int = 18) -> HBoxContainer:
	return stat_value("power", number(value), size, GOLD)


static func stars(count: int, total: int, size: float = 18.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(total):
		row.add_child(stat_icon("star" if i < count else "star_empty", size))
	return row


## Ô vuông có khung theo phẩm bậc. framed = false cho ảnh đã có sẵn khung.
static func item_icon(path: String, rarity: String = "orange", size: float = 72.0, caption: String = "", framed: bool = true) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(size, size)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if framed:
		var frame := picture(DIR + String(RARITY_FRAMES.get(rarity, "frame_orange")) + ".png", Vector2.ZERO)
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(frame)
	var art := picture(path, Vector2.ZERO)
	var pad := 0.15 if framed else 0.0
	art.anchor_left = pad
	art.anchor_top = pad
	art.anchor_right = 1.0 - pad
	art.anchor_bottom = 1.0 - pad
	root.add_child(art)
	if caption != "":
		var label := text(caption, maxi(11, int(size * 0.2)), Color("fff7d6"), HORIZONTAL_ALIGNMENT_RIGHT)
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -size * 0.34
		label.offset_right = -3
		root.add_child(label)
	return root


## Icon trong assets/items đời đầu đã vẽ sẵn khung vàng.
static func has_own_frame(path: String) -> bool:
	return path.get_file() in ["banh_mi.png", "thit.png", "tiec_hai_tac.png", "ve_hu.png", "trang_bi_cam.png", "trang_bi_do.png", "trang_bi_cuc_pham.png", "ruong_ssr.png", "ruong_sp.png", "ruong_ur.png"] or path.begins_with("res://assets/pets/")


static func item_rarity(item_id: String) -> String:
	for rarity in RARITY_FRAMES:
		if item_id.ends_with("_" + rarity):
			return rarity
	return {"wood": "green", "gem_pickaxe": "blue", "ship_blueprint": "purple", "weapon_awakening_stone": "blue", "devil_fruit_chest": "purple", "sp_choice_shards": "purple"}.get(item_id, "orange")


static func game_item(item_id: String, size: float = 72.0, caption: String = "") -> Control:
	var path := String(GameData.ITEMS.get(item_id, {}).get("icon", ""))
	return item_icon(path, item_rarity(item_id), size, caption, not has_own_frame(path))


## Trang bị: ảnh gốc là hình vuông đầy nền nên lấp kín lòng khung.
static func gear_item(item_id: String, size: float = 72.0, caption: String = "") -> Control:
	var item: Dictionary = GameData.EQUIPMENT.get(item_id, {})
	var path := String(item.get("icon", ""))
	if path == "":     # trang bị đời cũ không có ảnh riêng
		for other in GameData.EQUIPMENT.values():
			if String(other["slot"]) == String(item.get("slot", "")) and other.has("icon"):
				path = String(other["icon"])
				break
	if path == "":
		path = String(GameData.TREASURES.values()[0]["icon"])
	var icon := item_icon(path, String(item.get("rarity", "green")).replace("legacy", "green"), size, caption)
	var art := icon.get_child(1) as Control
	art.anchor_left = 0.125
	art.anchor_top = 0.125
	art.anchor_right = 0.875
	art.anchor_bottom = 0.875
	return icon


static func gem_item(type: String, level: int, size: float = 72.0, caption: String = "") -> Control:
	var gem_texture := GemIcon.make(type, level).texture
	var rarity: String = ["green", "blue", "purple", "orange", "red"][clampi(floori((level - 1) / 2.0), 0, 4)]
	return item_icon(gem_texture.resource_path if gem_texture != null else "", rarity, size, caption)


## Sao của nhân vật: tới 5 sao vẽ từng ngôi, trên 5 sao ghi "sao ×n".
static func star_summary(id: String, size: float = 18.0) -> Control:
	var count := GameState.stars_of(id)
	if count <= 5:
		return stars(count, count, size)
	var row := stars(1, 1, size)
	row.add_child(text("x%d" % count, int(size * 0.75), GOLD))
	return row


## Ảnh mặt nhân vật trong khung theo bậc. show_stars: kèm cấp và sao của người chơi.
static func face(id: String, size: float = 82.0, show_stars: bool = true) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(size, size)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := picture(DIR + String(TIER_FRAMES.get(GameData.char_tier(id), "frame_orange")) + ".png", Vector2.ZERO)
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(frame)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.anchor_left = 0.12
	clip.anchor_top = 0.12
	clip.anchor_right = 0.88
	clip.anchor_bottom = 0.88
	root.add_child(clip)
	var path := "res://assets/minifaces/%s.jpg" % id
	if ResourceLoader.exists(path):
		var art := picture(path, Vector2.ZERO)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		clip.add_child(art)
	else:
		var body := UIKit.character_view(id, size * 0.95, Vector2(size * 0.76, size * 0.95))
		clip.add_child(body)
	if show_stars:
		var level := text("Lv%d" % GameState.level_of(id), maxi(10, int(size * 0.16)), CREAM)
		level.position = Vector2(size * 0.13, size * 0.07)
		root.add_child(level)
		var row := star_summary(id, size * 0.17)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.offset_top = -size * 0.28
		row.offset_bottom = -size * 0.10
		root.add_child(row)
	return root


## Thanh tài nguyên: icon chồng lên đầu thanh nâu.
static func counter(icon_path: String, value: String, width: float = 120.0) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(width, 36)
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := panel("counter")
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.offset_left = 12
	bar.offset_top = 3
	bar.offset_bottom = -3
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	var label := text(value, 14, CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	label.name = "Value"
	bar.add_child(label)
	var icon := picture(icon_path, Vector2(36, 36))
	icon.position = Vector2(-4, 0)
	icon.size = Vector2(36, 36)
	root.add_child(icon)
	return root


static func number(value: int) -> String:
	var raw := str(absi(value))
	var output := ""
	for index in range(raw.length()):
		if index > 0 and (raw.length() - index) % 3 == 0:
			output += "."
		output += raw[index]
	return ("-" if value < 0 else "") + output


## Nền phủ kín. kind: "menu_wood" (gỗ có dầm trên và dây thừng trái) | "cabin" (khoang tàu).
static func background(parent: Control, kind: String = "menu_wood") -> void:
	var art := picture("res://assets/backgrounds/%s.png" % kind, Vector2.ZERO)
	art.stretch_mode = TextureRect.STRETCH_SCALE if kind == "menu_wood" else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(art)


## Dựng khung màn chuẩn: nền, hàng tab treo từ mép trên, tài nguyên, nút đóng. Trả về vùng nội dung.
## tabs: [{"text", "active", "action": Callable}]; resources: danh sách Control. margin_left: tỉ lệ bề ngang chừa bên trái.
static func screen(host: Control, tabs: Array, resources: Array, on_close: Callable) -> Control:
	background(host)
	var row := HBoxContainer.new()
	row.name = "Tabs"
	row.position = Vector2(24, 0)
	row.add_theme_constant_override("separation", 8)
	host.add_child(row)
	for entry in tabs:
		var item := tab(String(entry["text"]), bool(entry["active"]))
		if not bool(entry["active"]):
			item.pressed.connect(entry["action"])
		row.add_child(item)
	_add_corner(host, resources, on_close)
	return _content(host)


## Như screen() nhưng tiêu đề là bánh lái và băng vải xanh.
static func titled_screen(host: Control, title: String, resources: Array, on_close: Callable) -> Control:
	background(host)
	var ribbon := panel("banner")
	ribbon.position = Vector2(52, 10)
	ribbon.size = Vector2(290, 50)
	ribbon.add_child(text(title, 21, CREAM))
	host.add_child(ribbon)
	var wheel := picture(DIR + "wheel.png", Vector2(74, 74))
	wheel.position = Vector2(8, 0)
	host.add_child(wheel)
	_add_corner(host, resources, on_close)
	return _content(host)


static func _add_corner(host: Control, resources: Array, on_close: Callable) -> void:
	var corner := HBoxContainer.new()
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -10
	corner.offset_top = 4
	corner.add_theme_constant_override("separation", 14)
	for resource in resources:
		corner.add_child(resource)
	corner.add_child(close_button(on_close))
	host.add_child(corner)


static func _content(host: Control) -> Control:
	var content := Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 14
	content.offset_right = -14
	content.offset_top = 84
	content.offset_bottom = -12
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	host.add_child(content)
	return content


static func coin_counter() -> Control:
	return counter("res://assets/currency/coin_vang.png", number(GameState.coins), 128)


static func beri_counter() -> Control:
	return counter("res://assets/currency/beri_bac.png", number(GameState.beri), 128)


static func item_counter(item_id: String, width: float = 110.0) -> Control:
	return counter(String(GameData.ITEMS[item_id]["icon"]), number(int(GameState.items.get(item_id, 0))), width)


## Bảng chúc mừng. entries: [{"icon": Control, "name": String}]. Bấm NHẬN để đóng.
static func congrats(host: Control, entries: Array, on_close: Callable = Callable(), title: String = "CHÚC MỪNG") -> Control:
	var overlay := ColorRect.new()
	overlay.name = "Congrats"
	overlay.color = Color(0, 0, 0, 0.66)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 60
	host.add_child(overlay)
	var frame := panel("wood_panel")
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -320
	frame.offset_right = 320
	frame.offset_top = -180
	frame.offset_bottom = 200
	overlay.add_child(frame)
	var rays := _Rays.new()
	rays.clip_contents = true
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rays)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(column)
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for entry in entries:
		var cell := VBoxContainer.new()
		cell.custom_minimum_size.x = 130
		cell.add_theme_constant_override("separation", 4)
		var holder := CenterContainer.new()
		holder.add_child(entry["icon"])
		cell.add_child(holder)
		cell.add_child(wrapped(String(entry["name"]), 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER))
		grid.add_child(cell)
	var receive := button("NHẬN", "orange", Vector2(170, 50), 19)
	receive.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var close := func() -> void:
		if overlay.is_queued_for_deletion():
			return
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call()
	receive.pressed.connect(close)
	overlay.set_meta("on_back", close)
	column.add_child(receive)
	var ribbon := picture(DIR + "ribbon.png", Vector2(470, 110))
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ribbon.offset_left = -235
	ribbon.offset_right = 235
	ribbon.offset_top = -242
	ribbon.offset_bottom = -132
	overlay.add_child(ribbon)
	var heading := text(title, 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading.offset_bottom = -24
	ribbon.add_child(heading)
	overlay.modulate.a = 0.0
	frame.pivot_offset = Vector2(320, 190)
	frame.scale = Vector2(0.85, 0.85)
	var tween := overlay.create_tween().set_parallel()
	tween.tween_property(overlay, "modulate:a", 1.0, 0.15)
	tween.tween_property(frame, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return overlay


## Tia sáng xoay chậm sau phần thưởng.
class _Rays extends Control:
	var angle := 0.0

	func _process(delta: float) -> void:
		angle += delta * 0.25
		queue_redraw()

	func _draw() -> void:
		var centre := size / 2.0
		var reach := size.length()
		for i in range(14):
			var a := angle + TAU * float(i) / 14.0
			draw_colored_polygon(PackedVector2Array([centre, centre + Vector2.from_angle(a) * reach, centre + Vector2.from_angle(a + 0.2) * reach]), Color(1.0, 0.93, 0.5, 0.16))


## Thêm node vào parent và neo theo tỉ lệ khung.
static func anchor(parent: Control, node: Control, left: float, top: float, right: float, bottom: float) -> void:
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom


## Tờ giấy da nhỏ: tên, ảnh, lực chiến.
static func hero_paper(id: String) -> Control:
	var paper := panel("parchment")
	var skin := box("parchment")
	skin.content_margin_left = 14
	skin.content_margin_right = 14
	skin.content_margin_top = 12
	skin.content_margin_bottom = 12
	paper.add_theme_stylebox_override("panel", skin)
	paper.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	paper.add_child(column)
	column.add_child(text(GameData.char_name(id), 16, INK, HORIZONTAL_ALIGNMENT_CENTER))
	var holder := CenterContainer.new()
	holder.add_child(face(id, 124))
	column.add_child(holder)
	var strength := power(GameState.calcCharacterCP(id), 16)
	strength.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(strength)
	return paper


static func enemy_row(ids: Array, size: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for id in ids:
		var cell := face(String(id), size, false)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.tooltip_text = "%s · %s" % [GameData.char_name(String(id)), GameData.battle_role_name(String(id))]
		row.add_child(cell)
	return row


## Hàng icon phần thưởng từ {"coins", "beri", "items": {id: số}}.
static func reward_row(reward: Dictionary, size: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for currency in [["coins", "coin_vang", "orange"], ["beri", "beri_bac", "blue"]]:
		if int(reward.get(currency[0], 0)) > 0:
			row.add_child(item_icon("res://assets/currency/%s.png" % currency[1], currency[2], size, number(int(reward[currency[0]]))))
	for item_id in reward.get("items", {}):
		row.add_child(game_item(String(item_id), size, "x%d" % int(reward["items"][item_id])))
	return row


## Hàng chân dung chọn tướng SP dùng chung (Điểm danh, Túi đồ, Hoạt động, Sự kiện).
static func sp_picker(selected_id: String, on_select: Callable, size: float = 50.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var btn_size := maxf(size + 2.0, 44.0)
	for raw_id in GameData.SP_CHOICE_CHEST_IDS:
		var sid := String(raw_id)
		var pick := Button.new()
		pick.custom_minimum_size = Vector2(btn_size, btn_size)
		pick.focus_mode = Control.FOCUS_NONE
		pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pick.tooltip_text = GameData.char_name(sid)
		pick.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		pick.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		pick.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		var wrap := CenterContainer.new()
		wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(face(sid, size, false))
		pick.add_child(wrap)
		if sid == selected_id:
			select_glow(pick)
		pick.pressed.connect(func():
			if on_select.is_valid():
				on_select.call(sid)
		)
		row.add_child(pick)
	return row


## Lớp phủ hộp thoại tự đóng khi bấm nền tối hoặc nhấn Esc (ui_cancel).
class _ModalOverlay extends ColorRect:
	func _ready() -> void:
		add_to_group("haki_modal")

	func _input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			queue_free()


## Hộp xác nhận gỗ + giấy da dùng chung. Bấm ra ngoài hoặc Esc là hủy; destructive = true thì không chọn sẵn nút xóa.
static func confirm(parent: Node, title: String, message: String, on_confirm: Callable, ok_text: String = "XÁC NHẬN", cancel_text: String = "HỦY", destructive: bool = false) -> Control:
	var overlay := _ModalOverlay.new()
	overlay.color = Color(0, 0, 0, 0.68)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 90
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(overlay)
	overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			overlay.queue_free()
	)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var frame := panel("wood_panel")
	frame.custom_minimum_size = Vector2(460, 0)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	frame.add_child(col)

	col.add_child(text(title, 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var paper := panel("parchment")
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.add_child(wrapped(message, 15, INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(paper)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	col.add_child(buttons)

	var cancel_btn := button(cancel_text, "grey", Vector2(150, 46), 15)
	cancel_btn.pressed.connect(func(): overlay.queue_free())
	buttons.add_child(cancel_btn)

	var ok_btn := button(ok_text, "red" if destructive else "orange", Vector2(160, 46), 15)
	ok_btn.pressed.connect(func():
		overlay.queue_free()
		if on_confirm.is_valid():
			on_confirm.call()
	)
	buttons.add_child(ok_btn)

	if destructive:
		cancel_btn.focus_mode = Control.FOCUS_ALL
		ok_btn.focus_mode = Control.FOCUS_NONE
		cancel_btn.call_deferred("grab_focus")

	return overlay
