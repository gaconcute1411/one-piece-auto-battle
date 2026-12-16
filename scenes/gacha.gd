extends Control
## Màn hình triệu hồi nhân vật.

const RATE_INK_COLORS := {
	"UR": Color("b01c34"),
	"SP": Color("6a2ca8"),
	"SSR": Color("965508"),
}

var _pity_label: Label
var _coin_counter: Control
var _btn_1: Button
var _btn_10: Button
var _wish_buttons: Dictionary = {}
var _overlay: Control = null
var _busy: bool = false
var _skip: bool = false


func _ready() -> void:
	_coin_counter = HakiUI.coin_counter()
	var content := HakiUI.titled_screen(self, "CHIÊU MỘ", [_coin_counter, HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 10)
	content.add_child(col)

	# --- phần giữa: danh sách nhân vật trong pool + bảng tỉ lệ
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 14)
	col.add_child(mid)

	var pool_panel := HakiUI.panel("wood_panel")
	pool_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pool_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(pool_panel)
	pool_panel.add_child(_build_pool_view())

	var rate_panel := HakiUI.panel("parchment")
	rate_panel.custom_minimum_size = Vector2(316, 0)
	rate_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(rate_panel)
	rate_panel.add_child(_build_rate_view())

	# --- nút triệu hồi
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 28)
	col.add_child(bottom)

	_btn_1 = HakiUI.button("TRIỆU HỒI x1 · %s XU" % HakiUI.number(GachaSystem.cost_for(1)), "blue", Vector2(280, 56), 17)
	_btn_1.pressed.connect(_on_pull.bind(1))
	bottom.add_child(_btn_1)

	_btn_10 = HakiUI.button("TRIỆU HỒI x10 · %s XU" % HakiUI.number(GachaSystem.cost_for(10)), "orange", Vector2(290, 56), 17)
	_btn_10.pressed.connect(_on_pull.bind(10))
	bottom.add_child(_btn_10)

	_refresh_info()


func _build_pool_view() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.add_child(HakiUI.text("Nhân vật có thể nhận · kéo ngang từng hàng để xem hết", 15, HakiUI.GOLD))

	for tier in GameData.TIER_ORDER:
		var band := HakiUI.inset(6.0)
		band.size_flags_vertical = Control.SIZE_EXPAND_FILL
		band.custom_minimum_size.y = 114
		col.add_child(band)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		band.add_child(row)

		var badge_box := VBoxContainer.new()
		badge_box.alignment = BoxContainer.ALIGNMENT_CENTER
		badge_box.custom_minimum_size.x = 64
		var badge := UIKit.tier_badge(tier, 18)
		badge.custom_minimum_size = Vector2(58, 32)
		badge_box.add_child(badge)
		row.add_child(badge_box)

		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		row.add_child(scroll)

		var strip := HBoxContainer.new()
		strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		strip.add_theme_constant_override("separation", 8)
		for id in GameData.ids_by_tier(tier):
			var cell := VBoxContainer.new()
			cell.custom_minimum_size.x = 124
			cell.alignment = BoxContainer.ALIGNMENT_END
			cell.add_theme_constant_override("separation", 1)
			var view_holder := CenterContainer.new()
			view_holder.add_child(UIKit.character_view(id, 68.0, Vector2(96, 70)))
			cell.add_child(view_holder)
			var name_lbl := HakiUI.wrapped(GameData.char_name(id), 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
			name_lbl.custom_minimum_size.x = 120
			cell.add_child(name_lbl)
			strip.add_child(cell)
		scroll.add_child(strip)
	return col


func _build_rate_view() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.add_child(HakiUI.text("TỈ LỆ CHIÊU MỘ", 19, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))

	var line_top := ColorRect.new()
	line_top.color = Color("9e7545")
	line_top.custom_minimum_size.y = 2
	col.add_child(line_top)

	for tier in GameData.TIER_ORDER:
		var row := HBoxContainer.new()
		row.add_child(UIKit.tier_badge(tier, 16))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		var pct_color: Color = RATE_INK_COLORS.get(tier, HakiUI.INK)
		row.add_child(HakiUI.text("%s%%" % _fmt_pct(float(GameData.TIER_RATES[tier]) * 100.0), 18, pct_color))
		col.add_child(row)

	var line_mid := ColorRect.new()
	line_mid.color = Color("9e7545")
	line_mid.custom_minimum_size.y = 2
	col.add_child(line_mid)

	_pity_label = HakiUI.wrapped("", 14, HakiUI.INK)
	col.add_child(_pity_label)

	var rules := HakiUI.wrapped("x10: đảm bảo ít nhất 1 nhân vật %s trở lên.\nTrùng nhân vật nhận 1 bản sao nâng sao (tối đa %d sao)." % [
		GameData.TEN_PULL_MIN_TIER, GameData.MAX_STARS], 12, HakiUI.INK_SOFT)
	col.add_child(rules)

	var line_wish := ColorRect.new()
	line_wish.color = Color("9e7545")
	line_wish.custom_minimum_size.y = 2
	col.add_child(line_wish)

	col.add_child(HakiUI.text("ƯỚC NGUYỆN (40% KHI RA BẬC)", 14, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_wish_buttons.clear()
	for wtier in ["UR", "SP"]:
		var btn := HakiUI.button("", "purple" if wtier == "SP" else "red", Vector2(0, 44), 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_open_wishlist_picker.bind(wtier))
		_wish_buttons[wtier] = btn
		col.add_child(btn)
	return col


static func _fmt_pct(v: float) -> String:
	return str(snappedf(v, 0.1))


func _refresh_info() -> void:
	_pity_label.text = "Bảo hiểm UR: còn %d lượt nữa chắc chắn ra UR.\nĐã triệu hồi: %d lượt." % [
		GachaSystem.pulls_until_pity(), GameState.total_pulls]
	if is_instance_valid(_coin_counter):
		var value_label := _coin_counter.find_child("Value", true, false) as Label
		if value_label != null:
			value_label.text = HakiUI.number(GameState.coins)
	for wtier in ["UR", "SP"]:
		var btn := _wish_buttons.get(wtier) as Button
		if is_instance_valid(btn):
			var wid := GameState.gacha_wishlist_id(wtier)
			btn.text = "%s: %s" % [wtier, GameData.char_name(wid) if wid != "" else "Chưa chọn (Bấm chọn)"]


func _open_wishlist_picker(tier: String) -> void:
	var prev := get_node_or_null("WishlistOverlay")
	if is_instance_valid(prev):
		prev.queue_free()
	var overlay := ColorRect.new()
	overlay.name = "WishlistOverlay"
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 60
	add_child(overlay)

	var frame := HakiUI.panel("wood_panel")
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -360
	frame.offset_right = 360
	frame.offset_top = -230
	frame.offset_bottom = 230
	overlay.add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)
	col.add_child(HakiUI.text("CHỌN ƯỚC NGUYỆN BẬC %s (40%% KHI RA %s)" % [tier, tier], 19, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	var current_wish := GameState.gacha_wishlist_id(tier)
	for id in GameData.ids_by_tier(tier):
		var cid := String(id)
		var is_cur := cid == current_wish
		var btn := HakiUI.button(("✓ " if is_cur else "") + GameData.char_name(cid), "orange" if is_cur else "blue", Vector2(0, 44), 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func():
			GameState.set_gacha_wishlist(tier, cid)
			overlay.queue_free()
			_refresh_info()
			UIKit.toast(self, "Đã đặt ước nguyện %s: %s!" % [tier, GameData.char_name(cid)])
		)
		grid.add_child(btn)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	var clear_btn := HakiUI.button("BỎ CHỌN", "grey", Vector2(140, 44), 14)
	clear_btn.pressed.connect(func():
		GameState.set_gacha_wishlist(tier, "")
		overlay.queue_free()
		_refresh_info()
	)
	foot.add_child(clear_btn)
	var close_btn := HakiUI.button("ĐÓNG", "red", Vector2(140, 44), 14)
	close_btn.pressed.connect(overlay.queue_free)
	foot.add_child(close_btn)
	col.add_child(foot)


# ---------------------------------------------------------------- triệu hồi
func _on_pull(count: int) -> void:
	if _busy:
		return
	var cost := GachaSystem.cost_for(count)
	if GameState.coins < cost:
		UIKit.toast(self, "Không đủ xu (cần %d). Chiến đấu hoặc điểm danh để kiếm thêm!" % cost)
		return
	_busy = true
	var results := GachaSystem.pull(count)
	_refresh_info()
	await _show_results(results)
	_busy = false


func _show_results(results: Array) -> void:
	if results.is_empty():
		return
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP     # chặn click phía sau
	_overlay.z_index = 40
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	_overlay.add_child(col)

	var per_row: int = 5 if results.size() > 1 else 1
	var grid := GridContainer.new()
	grid.columns = per_row
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var grid_center := CenterContainer.new()
	grid_center.add_child(grid)
	col.add_child(grid_center)

	var cards: Array = []
	for r in results:
		var card := _make_result_card(r, results.size() == 1)
		card.modulate.a = 0.0
		grid.add_child(card)
		cards.append(card)

	var ok := HakiUI.button("XÁC NHẬN", "orange", Vector2(220, 56), 19)
	ok.visible = false
	var ok_row := HBoxContainer.new()
	ok_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ok_row.add_child(ok)
	col.add_child(ok_row)

	_skip = false
	var skip_btn := HakiUI.button("BỎ QUA", "grey", Vector2(124, 44), 15)
	skip_btn.pressed.connect(func(): _skip = true)
	skip_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -144
	skip_btn.offset_top = -64
	skip_btn.offset_right = -20
	skip_btn.offset_bottom = -20
	_overlay.add_child(skip_btn)
	# Esc / Back: đang lật thẻ thì bỏ qua, lật xong thì xác nhận.
	_overlay.set_meta("on_back", func():
		if ok.visible:
			ok.pressed.emit()
		else:
			_skip = true
	)

	await get_tree().create_timer(0.25).timeout
	for i in range(cards.size()):
		var tier: String = results[i]["tier"]
		if not _skip and tier != "SSR":
			_flash(UIKit.tier_color(tier))
			await get_tree().create_timer(0.30).timeout
		cards[i].modulate.a = 1.0
		if not _skip:
			await get_tree().create_timer(0.22 if results.size() > 1 else 0.1).timeout

	skip_btn.queue_free()
	ok.visible = true
	await ok.pressed
	_overlay.queue_free()
	_overlay = null


func _flash(color: Color) -> void:
	var f := ColorRect.new()
	f.color = Color(color.r, color.g, color.b, 0.55)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, 0.35)
	tw.tween_callback(f.queue_free)


func _make_result_card(r: Dictionary, big: bool) -> Control:
	var tier: String = r["tier"]
	var id: String = r["id"]
	var tcolor := UIKit.tier_color(tier)
	var card_size := Vector2(300, 396) if big else Vector2(190, 248)
	var body_h: float = 240.0 if big else 136.0

	var card := PanelContainer.new()
	card.custom_minimum_size = card_size
	card.add_theme_stylebox_override("panel", UIKit.style(Color("2b190d"), 14, tcolor, 4, 8.0))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UIKit.tier_badge(tier, 20 if big else 15))
	col.add_child(head)

	col.add_child(UIKit.character_view(id, body_h, Vector2(card_size.x - 16, body_h + 10)))
	var name_lbl := HakiUI.text(GameData.char_name(id), 24 if big else 17, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(name_lbl)

	var note: String
	var note_color: Color = HakiUI.MUTED
	if r["is_new"]:
		note = "MỚI!"
		note_color = HakiUI.GREEN
	elif r.get("copy", false):
		note = "Bản sao +1 · tổng %d" % GameState.copies_of(id)
		note_color = HakiUI.GOLD
	else:
		note = "Nhận nhân vật"
	col.add_child(HakiUI.text(note, 18 if big else 13, note_color, HORIZONTAL_ALIGNMENT_CENTER))
	return card
