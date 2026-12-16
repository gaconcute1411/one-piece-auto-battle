extends Control
## Màn Truy Nã: poster WANTED kiểu One Piece, tiến độ và 5 mốc thưởng truy nã (giao diện HakiUI).


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var content := HakiUI.titled_screen(
		self,
		"LỆNH TRUY NÃ",
		[HakiUI.coin_counter(), HakiUI.beri_counter()],
		func(): SceneManager.change_scene(GameData.SCENE_LOBBY)
	)

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_constant_override("separation", 14)
	content.add_child(body)

	var current_bounty := GameState.bounty()
	body.add_child(_build_poster(current_bounty))
	body.add_child(_build_right_column(current_bounty))


func _build_poster(current_bounty: int) -> Control:
	var paper := HakiUI.panel("parchment")
	paper.custom_minimum_size = Vector2(340, 0)
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 5)
	paper.add_child(col)

	col.add_child(HakiUI.text("WANTED", 36, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(HakiUI.text("DEAD OR ALIVE", 12, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(268, 196)
	portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait_frame.add_theme_stylebox_override("panel", UIKit.style(Color("1c2938"), 6, Color("593518"), 3, 4.0))
	col.add_child(portrait_frame)

	var leader := String(GameState.team[0]) if not GameState.team.is_empty() else ""
	var face_tex := _character_face_texture(leader)
	if face_tex != null:
		var face := TextureRect.new()
		face.texture = face_tex
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		face.size_flags_vertical = Control.SIZE_EXPAND_FILL
		portrait_frame.add_child(face)
	elif leader != "":
		var center := CenterContainer.new()
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		center.size_flags_vertical = Control.SIZE_EXPAND_FILL
		center.add_child(UIKit.character_view(leader, 160.0, Vector2(256, 184)))
		portrait_frame.add_child(center)
	else:
		portrait_frame.add_child(HakiUI.text("Chưa có đội hình", 14, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	var captain_name := GameState.player_name.strip_edges()
	if captain_name.is_empty():
		captain_name = "Thuyền trưởng"
	var name_lbl := HakiUI.text(captain_name.to_upper(), 22, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.custom_minimum_size.x = 270
	col.add_child(name_lbl)

	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var badge_style := UIKit.style(Color("7d261d"), 6, Color("d4a44c"), 2, 5.0)
	badge_style.content_margin_left = 14.0
	badge_style.content_margin_right = 14.0
	badge.add_theme_stylebox_override("panel", badge_style)
	badge.add_child(HakiUI.text(BountyData.title_for(current_bounty), 14, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(badge)

	col.add_child(_poster_divider())

	var amount_row := HBoxContainer.new()
	amount_row.alignment = BoxContainer.ALIGNMENT_CENTER
	amount_row.add_theme_constant_override("separation", 6)
	amount_row.add_child(HakiUI.text("฿", 24, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	amount_row.add_child(HakiUI.text(BountyData.format(current_bounty), 24, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(amount_row)
	col.add_child(HakiUI.text("BERI", 12, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	col.add_child(_poster_divider())
	col.add_child(HakiUI.text("HẢI QUÂN · CHÍNH PHỦ THẾ GIỚI", 12, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	return paper


func _build_right_column(current_bounty: int) -> Control:
	var board := HakiUI.panel("wood_panel")
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	board.add_child(col)

	col.add_child(_build_progress_panel(current_bounty))
	col.add_child(_build_milestones_section(current_bounty))
	col.add_child(_build_how_to_panel())
	return board


func _build_progress_panel(current_bounty: int) -> Control:
	var box := HakiUI.inset(10.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	box.add_child(col)

	var next_m := BountyData.next_milestone(current_bounty)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UIKit.style(Color("241208"), 7, Color("8a5d32"), 1, 0.0))
	bar.add_theme_stylebox_override("fill", UIKit.style(Color("f2b238"), 7, Color("fff0a8"), 1, 0.0))

	if next_m.is_empty():
		col.add_child(HakiUI.text("Đã đạt toàn bộ mốc truy nã hiện tại!", 15, HakiUI.GREEN))
		bar.max_value = 100.0
		bar.value = 100.0
		col.add_child(bar)
		col.add_child(HakiUI.text("Mức truy nã: %s Beri · Danh hiệu: %s" % [BountyData.format(current_bounty), BountyData.title_for(current_bounty)], 13, HakiUI.MUTED))
	else:
		var target := int(next_m["value"])
		var remaining := maxi(0, target - current_bounty)
		col.add_child(HakiUI.text("Mốc kế tiếp: %s · %s Beri" % [String(next_m["title"]), BountyData.format(target)], 15, HakiUI.GOLD))
		bar.max_value = maxf(1.0, float(target))
		bar.value = clampf(float(current_bounty), 0.0, float(target))
		col.add_child(bar)
		col.add_child(HakiUI.text("Hiện có: %s / %s Beri · Còn thiếu %s Beri" % [BountyData.format(current_bounty), BountyData.format(target), BountyData.format(remaining)], 12, HakiUI.MUTED))
	return box


func _build_milestones_section(current_bounty: int) -> Control:
	var wrap := VBoxContainer.new()
	wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrap.add_theme_constant_override("separation", 6)
	wrap.add_child(HakiUI.text("MỐC PHẦN THƯỞNG TRUY NÃ", 16, HakiUI.GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wrap.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for i in range(BountyData.MILESTONES.size()):
		var m: Dictionary = BountyData.MILESTONES[i]
		var value := int(m["value"])
		var title := String(m["title"])
		var reward: Dictionary = m["reward"]
		var claimed := GameState.is_bounty_milestone_claimed(i)
		var can_claim := GameState.can_claim_bounty_milestone(i)
		var reached := current_bounty >= value

		var card := HakiUI.inset(8.0, Color("f3c987") if can_claim else Color(0.11, 0.055, 0.025, 0.80))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		var title_col := HakiUI.INK if can_claim else (HakiUI.GREEN if claimed else (HakiUI.GOLD if reached else HakiUI.CREAM))
		var sub_col := HakiUI.INK_SOFT if can_claim else HakiUI.MUTED
		info.add_child(HakiUI.text("%s Beri · %s" % [BountyData.format(value), title], 15, title_col))
		info.add_child(HakiUI.text("Đã nhận thưởng" if claimed else ("Đủ điều kiện nhận!" if can_claim else "Chưa đạt mức truy nã"), 12, sub_col))
		row.add_child(info)

		row.add_child(HakiUI.reward_row(reward, 42.0))

		var btn_text := "ĐÃ NHẬN" if claimed else ("NHẬN" if can_claim else "CHƯA ĐẠT")
		var tone := "green" if claimed else ("orange" if can_claim else "grey")
		var claim_btn := HakiUI.button(btn_text, tone, Vector2(112, 44), 13)
		claim_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		claim_btn.disabled = not can_claim
		claim_btn.pressed.connect(_on_claim_milestone.bind(i))
		row.add_child(claim_btn)

		list.add_child(card)
	return wrap


func _build_how_to_panel() -> Control:
	var box := HakiUI.inset(8.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	box.add_child(col)
	col.add_child(HakiUI.text("CÁCH TĂNG TIỀN TRUY NÃ", 13, HakiUI.GOLD))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	col.add_child(grid)

	var tips := [
		"• Qua mỗi ải hải trình: +%s" % BountyData.format(BountyData.PER_STAGE),
		"• Mỗi sao đạt được: +%s" % BountyData.format(BountyData.PER_STAR),
		"• Hạ boss cuối chương: +%s" % BountyData.format(BountyData.PER_CHAPTER_BOSS),
		"• Đạt đủ 30 sao chương: +%s" % BountyData.format(BountyData.PER_PERFECT_CHAPTER),
		"• Sở hữu thêm đồng đội: +%s" % BountyData.format(BountyData.PER_CHARACTER),
		"• Vượt mỗi tầng Impel Down: +%s" % BountyData.format(BountyData.PER_TOWER_FLOOR),
		"• Mỗi huy chương Hải quân: +%s" % BountyData.format(BountyData.PER_MEDAL),
		"• Log Pose: +%s/trận, +%s hoàn thành" % [BountyData.format(BountyData.PER_LOG_BATTLE), BountyData.format(BountyData.PER_LOG_CLEAR)],
	]
	for tip in tips:
		var lbl := HakiUI.text(tip, 12, HakiUI.MUTED)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(lbl)
	return box


func _on_claim_milestone(index: int) -> void:
	var reward := GameState.claim_bounty_milestone(index)
	if reward.is_empty():
		UIKit.toast(self, "Chưa đủ điều kiện nhận mốc truy nã này.")
		return
	var title := String(BountyData.MILESTONES[index]["title"])
	HakiUI.congrats(self, _reward_entries(reward), _build, "THƯỞNG TRUY NÃ · %s" % title.to_upper())


func _reward_entries(reward: Dictionary) -> Array:
	var entries: Array = []
	if int(reward.get("coins", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 72, HakiUI.number(int(reward["coins"]))), "name": "%s Xu" % HakiUI.number(int(reward["coins"]))})
	if int(reward.get("beri", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 72, HakiUI.number(int(reward["beri"]))), "name": "%s Beri" % HakiUI.number(int(reward["beri"]))})
	for item_id in reward.get("items", {}):
		var qty := int(reward["items"][item_id])
		var item_name := String(GameData.ITEMS.get(item_id, {}).get("name", item_id))
		entries.append({"icon": HakiUI.game_item(String(item_id), 72, "x%d" % qty), "name": "%s x%d" % [item_name, qty]})
	return entries


func _poster_divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color("8c6236")
	line.custom_minimum_size = Vector2(260, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return line


func _character_face_texture(id: String) -> Texture2D:
	if id.is_empty():
		return null
	for ext in ["jpg", "png"]:
		var path := "res://assets/minifaces/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null
