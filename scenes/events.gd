extends Control
## Event hub with horizontal fixed-size tabs and one detail view at a time.

const GOLD := Color("ffd36a")

var _selected_event: String = ""
var _tabs: Dictionary = {}
var _details: VBoxContainer
var _sp_choice_select: OptionButton
var _jar_result_label: Label
var _jar_result_text: String = "Lắc hũ để nhận thưởng ngẫu nhiên."


func _ready() -> void:
	_selected_event = GameState.pending_event_tab if ["login", "spend", "jar"].has(GameState.pending_event_tab) else "login"
	GameState.pending_event_tab = ""
	UIKit.add_background(self, 0.56)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 18
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 14)
	add_child(root)
	root.add_child(_header())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)
	var banner_list := VBoxContainer.new()
	banner_list.custom_minimum_size.x = 260
	banner_list.add_theme_constant_override("separation", 9)
	banner_list.add_child(_make_tab("login", "ĐIỂM DANH 3 NGÀY"))
	banner_list.add_child(_make_tab("spend", "TÍCH TIÊU XU"))
	banner_list.add_child(_make_tab("jar", "LẮC HŨ KHO BÁU"))
	body.add_child(banner_list)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(detail_scroll)
	_details = VBoxContainer.new()
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.add_theme_constant_override("separation", 10)
	detail_scroll.add_child(_details)
	_refresh_detail()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var back := UIKit.button("‹ Sảnh", Color("3c465c"), 18, Vector2(120, 46))
	back.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	row.add_child(back)
	var title := UIKit.label("SỰ KIỆN", 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(CoinBar.new())
	return row


func _make_tab(key: String, title: String) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(248, 112)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	var banner_paths := {
		"login": "res://assets/event_banners/daily_login.png",
		"spend": "res://assets/event_banners/cumulative_spend.png",
		"jar": "res://assets/event_banners/treasure_jar.png",
	}
	var accent := Color("35768c") if key == "login" else (Color("a64235") if key == "spend" else Color("4b7d37"))
	button.add_theme_stylebox_override("normal", UIKit.style(Color("201a18"), 8, accent, 2, 3.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("342720"), 8, accent.lightened(0.2), 3, 3.0))
	button.add_theme_stylebox_override("pressed", UIKit.style(Color("171311"), 8, accent, 2, 3.0))
	var banner_path := String(banner_paths.get(key, ""))
	if not banner_path.is_empty() and ResourceLoader.exists(banner_path):
		var art := TextureRect.new()
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		art.texture = load(banner_path)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(art)
	else:
		var background := ColorRect.new()
		background.color = accent.darkened(0.68)
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(background)
	var title_label := UIKit.label(title, 17, Color("fff0cf"), HORIZONTAL_ALIGNMENT_LEFT)
	title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label.offset_left = 14
	title_label.offset_right = -10
	title_label.offset_top = 8
	title_label.offset_bottom = -8
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_outline_color", Color("2a160d"))
	title_label.add_theme_constant_override("outline_size", 4)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title_label)
	button.pressed.connect(_select_event.bind(key))
	_tabs[key] = button
	return button


func _select_event(key: String) -> void:
	_selected_event = key
	_refresh_detail()


func _refresh_detail() -> void:
	for child in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	for key in _tabs:
		var tab: Button = _tabs[key]
		var color := Color("9a6ae0") if key == _selected_event else Color("493b70")
		tab.add_theme_stylebox_override("normal", UIKit.style(color, 10, Color("d8c6ff") if key == _selected_event else Color(1, 1, 1, 0.15), 2))
		tab.add_theme_stylebox_override("hover", UIKit.style(color.lightened(0.12), 10, Color("d8c6ff"), 2))
		tab.add_theme_stylebox_override("pressed", UIKit.style(color.darkened(0.12), 10, Color("d8c6ff"), 2))
	if _selected_event == "login":
		_build_login_detail()
	elif _selected_event == "spend":
		_build_spend_detail()
	elif _selected_event == "jar":
		_build_jar_detail()



func _detail_card() -> VBoxContainer:
	var panel := UIKit.panel(Color(0.05, 0.08, 0.14, 0.94), 18, Color("8163cf"), 2)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	return content


func _build_login_detail() -> void:
	var content := _detail_card()
	if not GameState.is_feature_unlocked("login"):
		content.add_child(UIKit.label("Điểm danh mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("login"), 18, Color("ffb184")))
		return
	content.add_child(UIKit.label("ĐIỂM DANH 3 NGÀY LIÊN TIẾP", 24, Color("c7a6ff")))
	content.add_child(UIKit.label("Điểm danh mỗi ngày trong 3 ngày liên tiếp để nhận rương SP tự chọn.", 16, UIKit.MUTED_COLOR))
	content.add_child(UIKit.label("Tiến độ: %d/3 ngày liên tiếp" % mini(GameState.login_event_streak, 3), 18, Color("e8d39c")))
	content.add_child(UIKit.label("Mốc tích lũy thêm: ngày 7, 21 và 30 trong chu kỳ 30 ngày.", 14, UIKit.MUTED_COLOR))
	var claim_login := UIKit.button("NHẬN ĐIỂM DANH HÔM NAY", Color("9a6ae0"), 16, Vector2(300, 48))
	claim_login.disabled = not GameState.can_claim_login()
	if not GameState.can_claim_login():
		claim_login.text = "ĐÃ ĐIỂM DANH HÔM NAY"
	claim_login.pressed.connect(_claim_daily_login)
	content.add_child(claim_login)
	if GameState.can_makeup_login_day():
		var makeup := UIKit.button("BÙ NGÀY · 50 COIN", Color("a77932"), 14, Vector2(220, 40))
		makeup.pressed.connect(_makeup_login_day)
		content.add_child(makeup)
	content.add_child(HSeparator.new())
	content.add_child(UIKit.label("Rương SP tự chọn · Teach · Shirahoshi · Magellan · Enel · Aokiji", 16, Color("ffe08a")))
	var choice_row := HBoxContainer.new()
	choice_row.add_theme_constant_override("separation", 10)
	_sp_choice_select = OptionButton.new()
	_sp_choice_select.custom_minimum_size.x = 280
	for id in GameData.SP_CHOICE_CHEST_IDS:
		_sp_choice_select.add_item(GameData.char_name(id))
		_sp_choice_select.set_item_metadata(_sp_choice_select.item_count - 1, id)
	choice_row.add_child(_sp_choice_select)
	var claim_chest := UIKit.button("NHẬN RƯƠNG SP", Color("8a4fd8"), 16, Vector2(220, 48))
	claim_chest.disabled = not GameState.can_claim_sp_choice()
	if GameState.sp_choice_claimed:
		claim_chest.text = "ĐÃ NHẬN RƯƠNG"
	claim_chest.pressed.connect(_claim_sp_choice)
	choice_row.add_child(claim_chest)
	content.add_child(choice_row)


func _claim_daily_login() -> void:
	var result: Dictionary = GameState.claim_login()
	if result.is_empty():
		UIKit.toast(self, "Hôm nay bạn đã điểm danh rồi.")
	else:
		var extra: Array[String] = []
		if not result.get("milestone", {}).is_empty():
			extra.append(_bundle_summary(result["milestone"]))
		if not result.get("streak_bundle", {}).is_empty():
			extra.append("mốc liên tiếp " + _bundle_summary(result["streak_bundle"]))
		UIKit.toast(self, "Đã điểm danh ngày %d · chuỗi %d ngày%s" % [int(result["day"]), GameState.login_event_streak, (" · " + "; ".join(extra)) if not extra.is_empty() else ""])
	_refresh_detail()


func _makeup_login_day() -> void:
	if not GameState.makeup_login_day():
		UIKit.toast(self, "Không thể bù ngày hoặc không đủ 50 coin.")
		return
	UIKit.toast(self, "Đã dùng lượt bù ngày tuần này. Nhận điểm danh hôm nay để nối chuỗi.")
	_refresh_detail()


func _claim_sp_choice() -> void:
	if _sp_choice_select == null or _sp_choice_select.item_count == 0:
		return
	var id := String(_sp_choice_select.get_item_metadata(_sp_choice_select.selected))
	if GameState.claim_sp_choice(id):
		UIKit.toast(self, "Đã nhận rương: %s." % GameData.char_name(id))
	else:
		UIKit.toast(self, "Cần điểm danh đủ 3 ngày liên tiếp.")
	_refresh_detail()


func _build_spend_detail() -> void:
	GameState.refresh_spend_event_cycle()
	var content := _detail_card()
	content.add_child(UIKit.label("TÍCH TIÊU XU", 24, Color("ffe08a")))
	content.add_child(UIKit.label("Đã tiêu %s coin · Chu kỳ còn %d ngày" % [_format_number(GameState.spend_event_total), GameState.spend_event_days_left()], 16, UIKit.MUTED_COLOR))
	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = float(GameData.SPEND_EVENT_MILESTONES.back()["threshold"])
	progress.value = mini(GameState.spend_event_total, int(progress.max_value))
	progress.show_percentage = false
	progress.custom_minimum_size.y = 14
	content.add_child(progress)
	content.add_child(UIKit.label("Chạm vào vật phẩm để xem thông tin.", 13, Color("d8c6ff")))
	content.add_child(HSeparator.new())
	for milestone in GameData.SPEND_EVENT_MILESTONES:
		_add_spend_milestone(content, milestone)


func _add_spend_milestone(parent: VBoxContainer, milestone: Dictionary) -> void:
	var threshold := int(milestone["threshold"])
	var card := UIKit.panel(Color("d8b984"), 8, Color("6c4928"), 2)
	card.add_theme_stylebox_override("panel", UIKit.style(Color("d8b984"), 8, Color("6c4928"), 2, 4.0))
	var card_content := VBoxContainer.new()
	card_content.add_theme_constant_override("separation", 4)
	card.add_child(card_content)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 64
	row.add_theme_constant_override("separation", 8)
	var claimed := bool(GameState.spend_event_claimed.get(str(threshold), false))
	var status := "ĐÃ NHẬN" if claimed else ("ĐỦ ĐIỀU KIỆN" if GameState.spend_event_total >= threshold else "CÒN %s" % _format_number(threshold - GameState.spend_event_total))
	var label := UIKit.label("%s coin\n%s" % [_format_number(threshold), status], 14, Color("392615"))
	label.custom_minimum_size.x = 105
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var detail := UIKit.label("", 12, Color("362516"))
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rewards := _spend_reward_icons(milestone.get("bundle", {}), detail)
	rewards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rewards)
	var button := UIKit.button("ĐÃ NHẬN" if claimed else "NHẬN", Color("8a4fd8"), 14, Vector2(110, 42))
	button.disabled = claimed or GameState.spend_event_total < threshold
	button.pressed.connect(_claim_spend_milestone.bind(threshold))
	row.add_child(button)
	card_content.add_child(row)
	detail.visible = false
	card_content.add_child(detail)
	parent.add_child(card)


func _spend_reward_icons(bundle: Dictionary, detail: Label) -> Control:
	var items_row := HBoxContainer.new()
	items_row.add_theme_constant_override("separation", 4)
	for item_id in bundle.get("items", {}):
		var item_data: Dictionary = GameData.ITEMS.get(String(item_id), {})
		var icon_path := String(item_data.get("icon", ""))
		var item_column := VBoxContainer.new()
		item_column.custom_minimum_size = Vector2(54, 58)
		item_column.add_theme_constant_override("separation", 0)
		var item_button := Button.new()
		item_button.custom_minimum_size = Vector2(48, 44)
		item_button.tooltip_text = String(item_data.get("name", item_id))
		item_button.add_theme_stylebox_override("normal", UIKit.style(Color("b38a54"), 5, Color("614421"), 1, 1.0))
		item_button.add_theme_stylebox_override("hover", UIKit.style(Color("d7b273"), 5, Color("fff0c5"), 2, 1.0))
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			var icon := TextureRect.new()
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon.offset_left = 3
			icon.offset_top = 3
			icon.offset_right = -3
			icon.offset_bottom = -3
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			icon.texture = load(icon_path)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item_button.add_child(icon)
		else:
			item_button.text = String(item_data.get("short_name", String(item_id).to_upper()))
		item_button.pressed.connect(_show_spend_item_info.bind(detail, String(item_data.get("name", item_id)), String(item_data.get("description", "Vật phẩm sự kiện."))))
		item_column.add_child(item_button)
		var count := UIKit.label("×%d" % int(bundle["items"][item_id]), 10, Color("362516"), HORIZONTAL_ALIGNMENT_CENTER)
		item_column.add_child(count)
		items_row.add_child(item_column)
	var beri_amount := int(bundle.get("beri", 0))
	if beri_amount > 0:
		items_row.add_child(_spend_resource_badge("B", beri_amount, "Beri", "Tiền nâng cấp nhân vật, trang bị và các hệ thống phát triển.", detail))
	var coin_amount := int(bundle.get("coins", 0))
	if coin_amount > 0:
		items_row.add_child(_spend_resource_badge("C", coin_amount, "Coin", "Tiền dùng cho triệu hồi và một số hoạt động.", detail))
	for tier in bundle.get("random_shards", {}):
		items_row.add_child(_spend_resource_badge(String(tier), int(bundle["random_shards"][tier]), "Mảnh %s ngẫu nhiên" % String(tier), "Nhận mảnh của một nhân vật ngẫu nhiên bậc %s." % String(tier), detail))
	var choice_shards := int(bundle.get("choice_shards", 0))
	if choice_shards > 0:
		items_row.add_child(_spend_resource_badge("SP", choice_shards, "Mảnh SP chỉ định", "Dùng để đổi mảnh cho nhân vật SP được chọn.", detail))
	return items_row


func _spend_resource_badge(short_name: String, quantity: int, item_name: String, description: String, detail: Label) -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(54, 58)
	column.add_theme_constant_override("separation", 0)
	var badge := Button.new()
	badge.custom_minimum_size = Vector2(48, 44)
	badge.text = short_name
	badge.add_theme_stylebox_override("normal", UIKit.style(Color("c08f3d"), 5, Color("704719"), 1, 1.0))
	badge.add_theme_stylebox_override("hover", UIKit.style(Color("e4b95d"), 5, Color("fff0c5"), 2, 1.0))
	badge.pressed.connect(_show_spend_item_info.bind(detail, item_name, description))
	column.add_child(badge)
	column.add_child(UIKit.label("×%d" % quantity, 10, Color("362516"), HORIZONTAL_ALIGNMENT_CENTER))
	return column


func _show_spend_item_info(detail: Label, item_name: String, description: String) -> void:
	detail.text = "%s: %s" % [item_name, description]
	detail.visible = true


func _format_number(value: int) -> String:
	var digits := str(maxi(0, value))
	var formatted := ""
	while digits.length() > 3:
		formatted = "," + digits.substr(digits.length() - 3) + formatted
		digits = digits.substr(0, digits.length() - 3)
	return digits + formatted


func _claim_spend_milestone(threshold: int) -> void:
	var bundle := GameState.claim_spend_event_milestone(threshold)
	if bundle.is_empty():
		UIKit.toast(self, "Chưa đạt mốc chi coin này.")
		return
	UIKit.toast(self, "Đã nhận phần thưởng mốc %s coin." % _format_number(threshold))
	_refresh_detail()


func _build_jar_detail() -> void:
	var content := _detail_card()
	content.add_child(UIKit.label("LẮC HŨ KHO BÁU", 24, Color("ffe08a")))
	content.add_child(UIKit.label("Một lượt miễn phí mỗi ngày. Vé kiếm được trong game; lượt mua thêm giá %d coin, tối đa %d/ngày." % [GameData.JAR_PAID_SHAKE_COST, GameData.JAR_DAILY_PAID_LIMIT], 15, UIKit.MUTED_COLOR))
	content.add_child(UIKit.label("Bảo hiểm rương: %d lượt liên tiếp chưa nhận rương tướng." % GameState.jar_pity_chest, 16, Color("e8d39c")))
	if not GameState.is_feature_unlocked("jar"):
		content.add_child(UIKit.label("Mở khóa ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("jar"), 18, Color("ffb184")))
		return
	var jar_display := PanelContainer.new()
	jar_display.custom_minimum_size.y = 120
	jar_display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jar_display.add_theme_stylebox_override("panel", UIKit.style(Color("3a2339"), 20, Color("d9a74f"), 3, 10.0))
	var jar_title := UIKit.label("⚓  HŨ KHO BÁU HẢI TẶC  ⚓", 24, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER)
	jar_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	jar_display.add_child(jar_title)
	content.add_child(jar_display)
	_jar_result_label = UIKit.label(_jar_result_text, 16, Color("d8c6ff"), HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(_jar_result_label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	var shake := UIKit.button("LẮC MIỄN PHÍ" if GameState.jar_free_shakes_today < GameData.JAR_DAILY_FREE_SHAKES else "DÙNG VÉ · %d" % GameState.items.get("jar_ticket", 0), Color("9a6ae0"), 18, Vector2(230, 52))
	shake.disabled = GameState.jar_free_shakes_today >= GameData.JAR_DAILY_FREE_SHAKES and int(GameState.items.get("jar_ticket", 0)) <= 0
	shake.pressed.connect(_shake_jar)
	buttons.add_child(shake)
	var buy := UIKit.button("MUA VÉ · %d/%d" % [GameState.jar_paid_shakes_today, GameData.JAR_DAILY_PAID_LIMIT], Color("a77932"), 15, Vector2(225, 52))
	buy.disabled = GameState.jar_paid_shakes_today >= GameData.JAR_DAILY_PAID_LIMIT or GameState.coins < GameData.JAR_PAID_SHAKE_COST
	buy.pressed.connect(_buy_jar_ticket)
	buttons.add_child(buy)
	content.add_child(buttons)
	content.add_child(HSeparator.new())
	content.add_child(UIKit.label("TỈ LỆ THƯỞNG", 18, Color("c7a6ff")))
	for prize in GameData.JAR_PRIZES:
		var odds := float(prize["weight"]) / 100.0
		content.add_child(UIKit.label("%.1f%% · %s" % [odds, _bundle_summary(prize["bundle"])], 13, UIKit.TEXT_COLOR))


func _shake_jar() -> void:
	var prize := GameState.shake_jar()
	if prize.is_empty():
		UIKit.toast(self, "Bạn đã dùng lượt miễn phí và hết vé lắc hũ.")
		return
	var is_pity := int(prize.get("weight", -1)) == 0
	_jar_result_text = ("BẢO HIỂM · " if is_pity else "NHẬN ĐƯỢC · ") + _bundle_summary(prize.get("bundle", {}))
	_refresh_detail()


func _buy_jar_ticket() -> void:
	if not GameState.buy_jar_ticket():
		UIKit.toast(self, "Không mua được vé: cần coin và còn lượt mua trong ngày.")
		return
	_refresh_detail()


func _bundle_summary(bundle: Dictionary) -> String:
	var parts: Array[String] = []
	if int(bundle.get("coins", 0)) > 0:
		parts.append("%d coin" % int(bundle["coins"]))
	if int(bundle.get("beri", 0)) > 0:
		parts.append("%d Beri" % int(bundle["beri"]))
	var bundled_items: Dictionary = bundle.get("items", {})
	for item_id in bundled_items:
		var item_name := String(GameData.ITEMS.get(item_id, {}).get("name", item_id))
		parts.append("%s ×%d" % [item_name, int(bundled_items[item_id])])
	var shard_counts: Dictionary = bundle.get("random_shards", {})
	for tier in shard_counts:
		parts.append("%d mảnh %s ngẫu nhiên" % [int(shard_counts[tier]), String(tier)])
	var selected_shards := int(bundle.get("choice_shards", 0))
	if selected_shards > 0:
		parts.append("%d mảnh SP chỉ định" % selected_shards)
	var specific_shards: Dictionary = bundle.get("shards", {})
	for character_id in specific_shards:
		parts.append("%s: %d mảnh" % [GameData.char_name(String(character_id)), int(specific_shards[character_id])])
	return " · ".join(parts) if not parts.is_empty() else "phần thưởng"




