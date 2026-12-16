extends Control
## Nhân vật: kho tờ truy nã (bấm để mở hồ sơ) và mục đổi mảnh riêng.

const ARENA_DATA := preload("res://scripts/data/arena_data.gd")
var _tab := "owned"


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tabs := [
		{"text": "NHÂN VẬT", "active": _tab == "owned", "action": _set_roster_tab.bind("owned")},
		{"text": "ĐỔI MẢNH", "active": _tab == "shards", "action": _set_roster_tab.bind("shards")},
		{"text": "ĐỒ GIÁM", "active": _tab == "codex", "action": _set_roster_tab.bind("codex")},
	]
	var content := HakiUI.screen(self, tabs, [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	HakiUI.anchor(content, column, 0.15, 0.0, 0.985, 1.0)
	if _tab == "codex":
		_build_codex_body(column)
	else:
		var note := "Đủ mảnh thì đổi lấy nhân vật; đã có sẵn thì nhận bản sao để nâng sao." if _tab == "shards" else "Đang sở hữu %d / %d nhân vật" % [GameState.owned.size(), GameData.CHARACTERS.size()]
		column.add_child(HakiUI.text(note, 15, HakiUI.GOLD))
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(scroll)
		var grid := GridContainer.new()
		grid.columns = 3 if _tab == "shards" else 5
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		scroll.add_child(grid)
		for id in GameData.sorted_ids():
			if _tab == "shards":
				grid.add_child(_shard_card(String(id)))
			elif GameState.owned.has(id):
				grid.add_child(_owned_card(String(id)))
	HakiUI.anchor(content, _side_note(), 0.0, 0.0, 0.122, 1.0)


func _set_roster_tab(tab_id: String) -> void:
	_tab = tab_id
	_build()


func _side_note() -> Control:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	for entry in [["ĐỘI HÌNH", "green", GameData.SCENE_FORMATION], ["TÀU", "orange", GameData.SCENE_SHIP], ["PET", "blue", GameData.SCENE_PETS], ["CHIÊU MỘ", "red", GameData.SCENE_GACHA]]:
		var button := HakiUI.button(entry[0], entry[1], Vector2(0, 52), 14)
		if entry[2] == GameData.SCENE_PETS and not GameState.is_feature_unlocked("pets"):
			button.text = "PET · CẤP %d" % GameState.feature_unlock_level("pets")
			button.disabled = true
		button.pressed.connect(func(): SceneManager.change_scene(entry[2]))
		column.add_child(button)
	return column


func _owned_card(id: String) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(176, 256)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var glow := UIKit.style(Color(1, 0.85, 0.35, 0.4), 8, HakiUI.GOLD, 2, 0.0)
	card.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	card.add_theme_stylebox_override("hover", glow)
	card.add_theme_stylebox_override("pressed", glow)
	var holder := CenterContainer.new()
	card.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var poster := _wanted_poster(id, Vector2(172, 250))
	holder.add_child(poster)
	# Tên đã in sẵn trên tờ truy nã; cấp, sao và lực chiến nằm ngay bên dưới tên.
	var stars := HakiUI.star_summary(id, 18) as HBoxContainer
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	HakiUI.anchor(poster, stars, 0.1, 0.805, 0.9, 0.875)
	var power := HakiUI.power(GameState.calcCharacterCP(id), 17)
	power.alignment = BoxContainer.ALIGNMENT_CENTER
	HakiUI.anchor(poster, power, 0.1, 0.87, 0.9, 0.97)
	var level := HakiUI.text("Lv%d" % GameState.level_of(id), 14, HakiUI.CREAM)
	HakiUI.anchor(poster, level, 0.21, 0.235, 0.6, 0.31)
	UIKit.ignore_mouse(holder)
	card.pressed.connect(_open_character.bind(id))
	return card


func _shard_card(id: String) -> Control:
	var card := HakiUI.inset(8.0, Color("f3c987"))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	row.add_child(HakiUI.face(id, 76, false))
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var need := int(GameData.CHARACTER_SHARD_COST[GameData.char_tier(id)])
	var have := GameState.shards_of(id)
	# Tên dài tự xuống dòng; để một dòng thì nó đẩy cả lưới ra ngoài màn hình.
	info.add_child(HakiUI.wrapped(GameData.char_name(id), 15, HakiUI.INK))
	info.add_child(HakiUI.text("%d / %d mảnh" % [have, need], 14, Color("2f6d16") if have >= need else HakiUI.INK_SOFT))
	var exchange := HakiUI.button("ĐỔI", "green", Vector2(72, 44), 14)
	exchange.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	exchange.disabled = have < need
	exchange.pressed.connect(_exchange_shards.bind(id))
	row.add_child(exchange)
	return card


func _wanted_poster(id: String, size: Vector2) -> Control:
	var path := "res://assets/wanted_posters/%s.jpg" % id
	if ResourceLoader.exists(path):
		var poster := TextureRect.new()
		poster.custom_minimum_size = size
		poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		poster.texture = load(path) as Texture2D
		poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return poster
	# Dự phòng khi thiếu ảnh tờ truy nã: vẽ nền giấy cổ + WANTED + miniface + tên.
	var fallback := Control.new()
	fallback.custom_minimum_size = size
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := HakiUI.panel("parchment")
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fallback.add_child(paper)
	var heading := HakiUI.text("WANTED", 20, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	HakiUI.anchor(fallback, heading, 0.08, 0.05, 0.92, 0.21)
	var face := HakiUI.face(id, size.x * 0.64, false)
	var face_wrap := CenterContainer.new()
	face_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face_wrap.add_child(face)
	HakiUI.anchor(fallback, face_wrap, 0.12, 0.22, 0.88, 0.68)
	var name_lbl := HakiUI.text(GameData.char_name(id), 14, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HakiUI.anchor(fallback, name_lbl, 0.08, 0.69, 0.92, 0.80)
	return fallback


func _open_character(id: String) -> void:
	GameState.selected_character = id
	SceneManager.change_scene(GameData.SCENE_CHARACTER)


func _exchange_shards(id: String) -> void:
	if not GameState.exchange_character_shards(id):
		UIKit.toast(self, "Chưa đủ mảnh để đổi nhân vật.")
		return
	_build()
	HakiUI.congrats(self, [{"icon": HakiUI.face(id, 120, false), "name": GameData.char_name(id)}])


func _build_codex_body(column: VBoxContainer) -> void:
	var header_bar := HakiUI.inset(8.0)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	header_bar.add_child(hrow)
	var claimable := 0
	for id in GameState.owned:
		if GameState.can_claim_codex(String(id)):
			claimable += 1
	var summary := HakiUI.text("ĐỒ GIÁM: %d / %d nhân vật đã kích hoạt (Sở hữu %d)" % [GameState.codex_claimed_count(), GameData.CHARACTERS.size(), GameState.owned.size()], 15, HakiUI.GOLD)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(summary)
	var all_btn := HakiUI.button("NHẬN TẤT CẢ (%d)" % claimable if claimable > 0 else "ĐÃ NHẬN HẾT", "orange" if claimable > 0 else "grey", Vector2(168, 44), 13)
	all_btn.disabled = claimable <= 0
	all_btn.pressed.connect(_claim_all_codex)
	hrow.add_child(all_btn)
	column.add_child(header_bar)

	var milestone_bar := HakiUI.inset(8.0)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	milestone_bar.add_child(mrow)
	mrow.add_child(HakiUI.text("MỐC SƯU TẬP:", 13, HakiUI.CREAM))
	for m in ARENA_DATA.CODEX_MILESTONES:
		var cnt := int(m["count"])
		var claimed := bool(GameState.codex_milestones_claimed.get(str(cnt), false))
		var ready := GameState.can_claim_codex_milestone(cnt)
		var btn := HakiUI.button(("✓ " if claimed else "") + String(m["label"]), "green" if claimed else ("orange" if ready else "blue"), Vector2(0, 44), 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = claimed
		btn.pressed.connect(_claim_codex_milestone.bind(m))
		mrow.add_child(btn)
	column.add_child(milestone_bar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for id in GameData.sorted_ids():
		grid.add_child(_codex_card(String(id)))


func _codex_card(id: String) -> Control:
	var has_hero := GameState.owned.has(id)
	var can_claim := GameState.can_claim_codex(id)
	var claimed := bool(GameState.codex_claimed.get(id, false))
	var card := HakiUI.inset(8.0, Color("f3c987") if has_hero else Color(0.18, 0.11, 0.06, 0.78))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)

	var portrait := HakiUI.face(id, 66, false)
	if not has_hero:
		portrait.modulate = Color(0.5, 0.5, 0.5, 0.75)
	row.add_child(portrait)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 2)
	var tier := GameData.char_tier(id)
	var reward: Dictionary = ARENA_DATA.CODEX_REWARD_BY_TIER.get(tier, {"coins": 80, "beri": 1500})
	info.add_child(HakiUI.text("[%s] %s" % [tier, GameData.char_name(id)], 14, HakiUI.INK if has_hero else HakiUI.MUTED))
	if has_hero:
		info.add_child(HakiUI.text("%s · +%d Xu · +%s Beri" % [GameData.battle_role_name(id), int(reward["coins"]), HakiUI.number(int(reward["beri"]))], 12, Color("226b22") if claimed else HakiUI.INK_SOFT))
	else:
		info.add_child(HakiUI.text("%s · Chưa sở hữu" % GameData.battle_role_name(id), 12, HakiUI.MUTED))
	row.add_child(info)

	if can_claim:
		var btn := HakiUI.button("KÍCH HOẠT", "orange", Vector2(96, 44), 12)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(_claim_codex_single.bind(id))
		row.add_child(btn)
	elif claimed:
		var done_lbl := HakiUI.text("✓", 18, Color("226b22"), HORIZONTAL_ALIGNMENT_CENTER)
		done_lbl.custom_minimum_size.x = 32
		row.add_child(done_lbl)
	return card


func _claim_codex_single(id: String) -> void:
	var reward := GameState.claim_codex(id)
	if reward.is_empty():
		return
	HakiUI.congrats(self, [
		{"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 72, HakiUI.number(int(reward["coins"]))), "name": "%s Xu" % HakiUI.number(int(reward["coins"]))},
		{"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 72, HakiUI.number(int(reward["beri"]))), "name": "%s Beri" % HakiUI.number(int(reward["beri"]))},
	], _build, "KÍCH HOẠT ĐỒ GIÁM")


func _claim_all_codex() -> void:
	var bundle := GameState.claim_all_codex()
	if bundle.is_empty():
		return
	HakiUI.congrats(self, [
		{"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 72, HakiUI.number(int(bundle["coins"]))), "name": "%s Xu" % HakiUI.number(int(bundle["coins"]))},
		{"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 72, HakiUI.number(int(bundle["beri"]))), "name": "%s Beri" % HakiUI.number(int(bundle["beri"]))},
	], _build, "ĐỒ GIÁM (%d TƯỚNG)" % int(bundle["count"]))


func _claim_codex_milestone(m: Dictionary) -> void:
	var cnt := int(m["count"])
	if not GameState.can_claim_codex_milestone(cnt):
		UIKit.toast(self, "Cần kích hoạt %d tướng trong Đồ Giám để nhận mốc này." % cnt)
		return
	var reward := GameState.claim_codex_milestone(cnt)
	if reward.is_empty():
		return
	var entries: Array = []
	if int(reward.get("coins", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 72, HakiUI.number(int(reward["coins"]))), "name": "%s Xu" % HakiUI.number(int(reward["coins"]))})
	if int(reward.get("beri", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 72, HakiUI.number(int(reward["beri"]))), "name": "%s Beri" % HakiUI.number(int(reward["beri"]))})
	for item_id in reward.get("items", {}):
		var qty := int(reward["items"][item_id])
		var item_name := String(GameData.ITEMS.get(item_id, {}).get("name", item_id))
		entries.append({"icon": HakiUI.game_item(String(item_id), 72, "x%d" % qty), "name": "%s x%d" % [item_name, qty]})
	HakiUI.congrats(self, entries, _build, "MỐC ĐỒ GIÁM · %s" % String(m["label"]).to_upper())
