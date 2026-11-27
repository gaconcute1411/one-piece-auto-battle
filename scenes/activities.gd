extends Control
## Hub for campaign stages, repeatable activities, and claimable daily missions.

const GOLD := Color("ffd36a")

var _selected_tab := "campaign"
var _tabs: Dictionary = {}
var _page: VBoxContainer
var _login_subtab := "day"
var _login_subtabs: Dictionary = {}
var _login_content: VBoxContainer
var _sp_choice_select: OptionButton

func _ready() -> void:
	UIKit.add_background(self, 0.58)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 18
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	root.add_child(_header())
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	tabs.add_child(_make_tab("campaign", "HẢI TRÌNH"))
	tabs.add_child(_make_tab("activities", "HOẠT ĐỘNG"))
	tabs.add_child(_make_tab("quests", "NHIỆM VỤ"))
	tabs.add_child(_make_tab("login", "ĐIỂM DANH"))
	root.add_child(tabs)
	var page_scroll := ScrollContainer.new()
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(page_scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.add_child(_page)
	var pending_tab := GameState.pending_activity_tab
	GameState.pending_activity_tab = ""
	_select_tab(pending_tab if ["campaign", "activities", "quests", "login"].has(pending_tab) else "campaign")


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var back := UIKit.button("‹ Sảnh", Color("3c465c"), 18, Vector2(120, 46))
	back.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	row.add_child(back)
	var title := UIKit.label("HẢI TRÌNH & HOẠT ĐỘNG", 30, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(CoinBar.new())
	return row


func _make_tab(key: String, title: String) -> Button:
	var button := UIKit.button(title, Color("493b70"), 15, Vector2(156, 46))
	button.pressed.connect(_select_tab.bind(key))
	_tabs[key] = button
	return button


func _select_tab(key: String) -> void:
	if key == "quests" and not GameState.is_feature_unlocked("quests"):
		UIKit.toast(self, "Nhiệm vụ mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("quests"))
		return
	if key == "login" and not GameState.is_feature_unlocked("login"):
		UIKit.toast(self, "Điểm danh mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("login"))
		return
	_selected_tab = key
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	for tab_key in _tabs:
		var tab: Button = _tabs[tab_key]
		var active := String(tab_key) == key
		var color := Color("9a6ae0") if active else Color("493b70")
		tab.add_theme_stylebox_override("normal", UIKit.style(color, 9, Color("d8c6ff") if active else Color(1, 1, 1, 0.14), 2))
		tab.add_theme_stylebox_override("hover", UIKit.style(color.lightened(0.12), 9, Color("d8c6ff"), 2))
		tab.add_theme_stylebox_override("pressed", UIKit.style(color.darkened(0.12), 9, Color("d8c6ff"), 2))
	var page: Control
	match key:
		"activities": page = _activities_panel()
		"quests": page = _quests_panel()
		"login": page = _login_panel()
		_: page = _campaign_panel()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(page)


func _login_panel() -> Control:
	var panel := UIKit.panel(Color(0.05, 0.08, 0.14, 0.94), 16, Color("d1a552"), 2)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	tabs.add_child(_make_login_subtab("day", "ĐIỂM DANH NGÀY"))
	tabs.add_child(_make_login_subtab("event", "SỰ KIỆN 3 NGÀY"))
	col.add_child(tabs)
	_login_content = VBoxContainer.new()
	_login_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_login_content.add_theme_constant_override("separation", 8)
	col.add_child(_login_content)
	_refresh_login_detail()
	return panel


func _make_login_subtab(key: String, title: String) -> Button:
	var button := UIKit.button(title, Color("493b70"), 14, Vector2(188, 42))
	button.pressed.connect(_select_login_subtab.bind(key))
	_login_subtabs[key] = button
	return button


func _select_login_subtab(key: String) -> void:
	_login_subtab = key
	_refresh_login_detail()


func _refresh_login_detail() -> void:
	if not is_instance_valid(_login_content):
		return
	for child in _login_content.get_children():
		_login_content.remove_child(child)
		child.queue_free()
	for key in _login_subtabs:
		var tab: Button = _login_subtabs[key]
		var active := String(key) == _login_subtab
		var color := Color("9a6ae0") if active else Color("493b70")
		tab.add_theme_stylebox_override("normal", UIKit.style(color, 8, Color("d8c6ff") if active else Color(1, 1, 1, 0.14), 2))
	if _login_subtab == "event":
		_build_login_event_detail()
	else:
		_build_login_day_detail()


func _build_login_day_detail() -> void:
	var summary := UIKit.label("Đã điểm danh %d ngày · Vòng hiện tại %d/%d" % [GameState.login_total, GameState.login_claimed_in_cycle(), GameData.LOGIN_CYCLE], 17, Color("ead5b5"), HORIZONTAL_ALIGNMENT_CENTER)
	_login_content.add_child(summary)
	var milestone_text := "Mốc thưởng chu kỳ: ngày 7 · %s   |   ngày 21 · %s   |   ngày 30 · %s" % [
		_bundle_summary(GameData.LOGIN_MILESTONES[7]), _bundle_summary(GameData.LOGIN_MILESTONES[21]), _bundle_summary(GameData.LOGIN_MILESTONES[30])]
	_login_content.add_child(UIKit.label(milestone_text, 12, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))
	_login_content.add_child(UIKit.label("Chuỗi liên tiếp: %d ngày · thưởng thêm ở mỗi mốc 7 ngày." % GameState.login_event_streak, 13, UIKit.MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER))
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_login_content.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	center.add_child(grid)
	var claimed := GameState.login_claimed_in_cycle()
	var next_day := GameState.login_next_day()
	for day in range(1, GameData.LOGIN_CYCLE + 1):
		var state := "claimed" if day <= claimed else ("today" if day == next_day and GameState.can_claim_login() else "future")
		grid.add_child(_make_login_day_cell(day, state))
	var claim := UIKit.button("NHẬN QUÀ NGÀY %d  ·  +%d xu" % [next_day, GameData.login_reward_for_day(next_day)] if GameState.can_claim_login() else "ĐÃ ĐIỂM DANH HÔM NAY", Color("bd6b27"), 19, Vector2(420, 50))
	claim.disabled = not GameState.can_claim_login()
	claim.pressed.connect(_claim_daily_login)
	var claim_center := CenterContainer.new()
	claim_center.add_child(claim)
	_login_content.add_child(claim_center)
	if GameState.can_makeup_login_day():
		var makeup := UIKit.button("BÙ NGÀY · 50 COIN · 1 LẦN/TUẦN", Color("a77932"), 14, Vector2(320, 42))
		makeup.pressed.connect(_makeup_login_day)
		var makeup_center := CenterContainer.new()
		makeup_center.add_child(makeup)
		_login_content.add_child(makeup_center)


func _make_login_day_cell(day: int, state: String) -> Control:
	var amount := GameData.login_reward_for_day(day)
	var claimed := state == "claimed"
	var today := state == "today"
	var bg := Color("3a2b1c") if amount < 500 else Color("5a4017")
	var border := Color("6d5430")
	var width := 2
	if claimed:
		bg = Color("253c2d")
		border = Color("4b9864")
	elif today:
		border = Color("ffe08a")
		width = 3
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(94, 84)
	cell.add_theme_stylebox_override("panel", UIKit.style(bg, 8, border, width, 4.0))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	cell.add_child(col)
	col.add_child(UIKit.label("NGÀY %d" % day, 12, UIKit.MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label("%d xu" % amount, 15, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label("ĐÃ NHẬN" if claimed else ("HÔM NAY" if today else ""), 10, Color("76e39e") if claimed else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	return cell


func _build_login_event_detail() -> void:
	_login_content.add_child(UIKit.label("Điểm danh liên tiếp 3 ngày để nhận rương SP tự chọn.", 16, UIKit.MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER))
	_login_content.add_child(UIKit.label("Tiến độ: %d/3 ngày liên tiếp" % mini(GameState.login_event_streak, 3), 22, Color("e8d39c"), HORIZONTAL_ALIGNMENT_CENTER))
	_login_content.add_child(UIKit.label("Phần thưởng: Teach · Shirahoshi · Magellan · Enel · Aokiji", 16, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	_sp_choice_select = OptionButton.new()
	_sp_choice_select.custom_minimum_size.x = 250
	for id in GameData.SP_CHOICE_CHEST_IDS:
		_sp_choice_select.add_item(GameData.char_name(id))
		_sp_choice_select.set_item_metadata(_sp_choice_select.item_count - 1, id)
	row.add_child(_sp_choice_select)
	var claim_chest := UIKit.button("NHẬN RƯƠNG SP", Color("8a4fd8"), 16, Vector2(220, 46))
	claim_chest.disabled = not GameState.can_claim_sp_choice()
	if GameState.sp_choice_claimed:
		claim_chest.text = "ĐÃ NHẬN RƯƠNG"
		claim_chest.disabled = true
	claim_chest.pressed.connect(_claim_sp_choice)
	row.add_child(claim_chest)
	_login_content.add_child(row)


func _campaign_panel() -> Control:
	var panel := UIKit.panel(Color(0.05, 0.08, 0.14, 0.93), 16, Color("e8b95f"), 2)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	GameState.refresh_energy()
	col.add_child(UIKit.label("CHƯƠNG 1 · BIỂN ĐÔNG", 22, GOLD))
	col.add_child(UIKit.label("Năng lượng %d/%d · Mỗi lượt tốn %d năng lượng. Hồi 1 điểm mỗi 5 phút." % [GameState.energy, GameState.energy_cap(), GameData.ENERGY_CAMPAIGN_COST], 14, UIKit.MUTED_COLOR))
	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = 10
	progress.value = clampi(GameState.campaign_stage - 1, 0, 10)
	progress.show_percentage = false
	progress.custom_minimum_size.y = 12
	col.add_child(progress)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for stage in range(1, 11):
		var unlocked: bool = stage <= GameState.campaign_stage
		var stage_text := "ẢI %02d\n%s" % [stage, _campaign_star_text(GameState.campaign_star_rating(stage)) if unlocked else "KHÓA"]
		var button := UIKit.button(stage_text, Color("315f9d") if unlocked else Color("34394a"), 16, Vector2(128, 66))
		button.disabled = not unlocked
		button.pressed.connect(_show_campaign_stage_actions.bind(stage))
		grid.add_child(button)
	col.add_child(UIKit.label("Chọn ải để chiến đấu hoặc quét. Quét chỉ mở khi đạt 3 sao.", 13, Color("ffe08a")))
	var next_stage := GameState.campaign_stage
	var recommended := GameState.recommended_campaign_cp(next_stage, "campaign")
	var personal_power := GameState.calcTeamCP(GameState.team)
	var info := UIKit.label("Đội hình: %d/6   ·   Lực chiến đội: %s\nẢi kế tiếp %02d · Đề xuất %s lực chiến · Quái bắt đầu ở 32%% sức mạnh, tăng 3,5%% mỗi ải (tối đa 130%%)." % [GameState.team.size(), _format_number(personal_power), next_stage, _format_number(recommended)], 14, GameState.campaign_difficulty_color(next_stage, "campaign"))
	col.add_child(info)
	return panel


func _format_number(value: int) -> String:
	var text := str(value)
	var formatted := ""
	while text.length() > 3:
		formatted = "." + text.substr(text.length() - 3) + formatted
		text = text.substr(0, text.length() - 3)
	return text + formatted


func _campaign_star_text(stars: int) -> String:
	var text := ""
	for index in range(3):
		text += "★" if index < stars else "☆"
	return text


func _show_campaign_stage_actions(stage: int) -> void:
	GameState.refresh_energy()
	var stars := GameState.campaign_star_rating(stage)
	var dialog := ConfirmationDialog.new()
	dialog.title = "ẢI %02d" % stage
	dialog.ok_button_text = "CHIẾN ĐẤU"
	dialog.cancel_button_text = "ĐÓNG"
	var sweep_message := "Quét yêu cầu đã thắng ải với đủ 3 sao."
	if stars >= 3:
		sweep_message = "Mỗi lượt quét tốn %d năng lượng." % GameData.ENERGY_CAMPAIGN_COST
	dialog.dialog_text = "Đánh giá tốt nhất: %s\n%s" % [_campaign_star_text(stars), sweep_message]
	var sweep_once := dialog.add_button("QUÉT 1 LẦN · %d EN" % GameData.ENERGY_CAMPAIGN_COST, false, "sweep_1")
	var sweep_ten_cost := GameData.ENERGY_CAMPAIGN_COST * 10
	var sweep_ten := dialog.add_button("QUÉT 10 LẦN · %d EN" % sweep_ten_cost, false, "sweep_10")
	var can_sweep := stars >= 3 and stage < GameState.campaign_stage
	sweep_once.disabled = not can_sweep or GameState.energy < GameData.ENERGY_CAMPAIGN_COST
	sweep_ten.disabled = not can_sweep or GameState.energy < sweep_ten_cost
	dialog.get_ok_button().disabled = not _team_ready() or GameState.energy < GameData.ENERGY_CAMPAIGN_COST
	dialog.confirmed.connect(_launch.bind("campaign", stage))
	dialog.custom_action.connect(func(action: String):
		if action == "sweep_1":
			_sweep_campaign_stage(stage, 1)
		elif action == "sweep_10":
			_sweep_campaign_stage(stage, 10)
	)
	add_child(dialog)
	dialog.popup_centered()


func _sweep_campaign_stage(stage: int, sweep_count: int) -> void:
	var rewards := GameState.sweep_campaign_stage(stage, sweep_count)
	if rewards.is_empty():
		UIKit.toast(self, "Cần đạt 3 sao và đủ năng lượng để quét ải.")
		return
	var parts: Array[String] = []
	for item_id in rewards.get("items", {}):
		parts.append("%s ×%d" % [String(GameData.ITEMS.get(item_id, {}).get("name", item_id)), int(rewards["items"][item_id])])
	parts.push_front("+%d Beri" % int(rewards.get("beri", 0)))
	UIKit.toast(self, "Quét ải %02d · %d lần · tốn %d năng lượng: %s" % [stage, int(rewards["count"]), int(rewards["energy_cost"]), " · ".join(parts)])
	SceneManager.change_scene(GameData.SCENE_ACTIVITIES)


func _activities_panel() -> Control:
	var panel := UIKit.panel(Color(0.06, 0.08, 0.14, 0.93), 16, Color("8163cf"), 2)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	col.add_child(UIKit.label("HOẠT ĐỘNG", 22, Color("c7a6ff")))
	GameState.refresh_energy()
	col.add_child(UIKit.label("Năng lượng: %d/%d · Hải trình tốn %d, phó bản ngày thường tốn %d." % [GameState.energy, GameState.energy_cap(), GameData.ENERGY_CAMPAIGN_COST, GameData.ENERGY_DUNGEON_COST], 14, UIKit.MUTED_COLOR))
	var purchase_index := mini(GameState.energy_purchases_today, GameData.ENERGY_PURCHASE_PRICES.size() - 1)
	var energy_price := int(GameData.ENERGY_PURCHASE_PRICES[purchase_index])
	var buy_energy := UIKit.button("MUA +%d NĂNG LƯỢNG · %d BERI · %d/%d" % [GameData.ENERGY_PURCHASE_AMOUNT, energy_price, GameState.energy_purchases_today, GameData.ENERGY_PURCHASES_PER_DAY], Color("28738b"), 14, Vector2(360, 42))
	buy_energy.disabled = GameState.energy_purchases_today >= GameData.ENERGY_PURCHASES_PER_DAY or GameState.beri < energy_price or GameState.energy >= GameState.energy_cap() * GameData.ENERGY_HARD_CAP_MULT
	buy_energy.pressed.connect(_buy_energy)
	col.add_child(buy_energy)
	col.add_child(UIKit.label("Thử thách\nTối đa %d trận/ngày · Thưởng %d Beri mỗi trận thắng." % [GameData.ACTIVITY_DAILY_LIMITS["trial"], GameData.ACTIVITY_BERI_REWARDS["trial"]], 16))
	var trial := UIKit.button("VÀO THỬ THÁCH", Color("6849ac"), 18, Vector2(250, 54))
	trial.disabled = not _team_ready() or not GameState.is_feature_unlocked("trial") or GameState.attempts_left("trial") <= 0
	trial.pressed.connect(_launch.bind("trial", 1))
	col.add_child(trial)
	col.add_child(UIKit.label("Còn lượt hôm nay: %d/%d · Mở ở cấp 5." % [GameState.attempts_left("trial"), GameData.ACTIVITY_DAILY_LIMITS["trial"]], 13, UIKit.MUTED_COLOR))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	col.add_child(UIKit.label("Đại chiến thủ lĩnh\nKaido dẫn đầu · 1 lượt/ngày · Thưởng %d Beri." % GameData.ACTIVITY_BERI_REWARDS["boss"], 16, Color("f2d5a5")))
	var boss := UIKit.button("THÁCH ĐẤU KAIDO", Color("a83d39"), 18, Vector2(250, 54))
	boss.disabled = not _team_ready() or not GameState.is_feature_unlocked("boss") or GameState.campaign_stage < 3 or GameState.attempts_left("boss") <= 0
	boss.pressed.connect(_launch.bind("boss", GameState.campaign_stage))
	col.add_child(boss)
	col.add_child(UIKit.label("Còn lượt hôm nay: %d/1 · Mở ở cấp 20 và sau ải 1-2." % GameState.attempts_left("boss"), 13, UIKit.MUTED_COLOR))
	col.add_child(HSeparator.new())
	var weekday := int(Time.get_datetime_dict_from_system().get("weekday", 0))
	var is_weekday := weekday >= 1 and weekday <= 5
	var dungeon_open := GameState.is_feature_unlocked("weekday_dungeon")
	var dungeon_description := "Phó bản theo ngày\nĐá thiên phú thường rơi Thứ 2/4/6; đá hiếm rơi Thứ 3/5/7. Cuối tuần nhận cả hai loại. Mảnh nhân vật rơi ngày thường."
	if not is_weekday:
		dungeon_description = "Phó bản cuối tuần\nNhận cả đá thiên phú thường và hiếm, Beri ×2 (%d) và thêm rương trang bị." % (GameData.WEEKDAY_DUNGEON_BERI_REWARD * 2)
	col.add_child(UIKit.label(dungeon_description, 15, Color("99d8ff")))
	var dungeon := UIKit.button("VÀO PHÓ BẢN · 10 NĂNG LƯỢNG", Color("277a9e"), 16, Vector2(300, 48))
	dungeon.disabled = not _team_ready() or not dungeon_open or GameState.energy < GameData.ENERGY_DUNGEON_COST
	dungeon.pressed.connect(_launch.bind("weekday_dungeon", 1))
	col.add_child(dungeon)
	if not dungeon_open:
		col.add_child(UIKit.label("Mở phó bản ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("weekday_dungeon"), 13, UIKit.MUTED_COLOR))
	return panel


func _quests_panel() -> Control:
	var panel := UIKit.panel(Color(0.05, 0.08, 0.13, 0.93), 16, Color("55bca4"), 2)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	col.add_child(UIKit.label("NHIỆM VỤ", 22, Color("75e2c7")))
	if not GameState.is_feature_unlocked("quests"):
		col.add_child(UIKit.label("Mở khóa ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("quests"), 16, Color("ffb184")))
		return panel
	col.add_child(UIKit.label("Hoàn thành nhiệm vụ, nhận phần thưởng và tích điểm hoạt động.", 14, UIKit.MUTED_COLOR))
	col.add_child(UIKit.label("ĐIỂM HOẠT ĐỘNG HÔM NAY: %d" % GameState.activity_points, 19, Color("ffe08a")))
	for milestone in GameData.ACTIVITY_POINT_MILESTONES:
		_add_activity_milestone(col, milestone)
	col.add_child(HSeparator.new())
	for quest in GameData.DAILY_QUESTS:
		_add_configured_quest(col, quest)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	return panel


func _add_activity_milestone(parent: VBoxContainer, milestone: Dictionary) -> void:
	var threshold := int(milestone["points"])
	var claimed := bool(GameState.activity_point_claimed.get(str(threshold), false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := UIKit.label("Mốc %d điểm · %s" % [threshold, _bundle_summary(milestone["bundle"])], 13, Color("e9d9b8"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := UIKit.button("ĐÃ NHẬN" if claimed else "NHẬN", Color("388a76"), 13, Vector2(100, 36))
	button.disabled = claimed or GameState.activity_points < threshold
	button.pressed.connect(_claim_activity_milestone.bind(threshold))
	row.add_child(button)
	parent.add_child(row)


func _add_configured_quest(parent: VBoxContainer, quest: Dictionary) -> void:
	var quest_id := String(quest["id"])
	var target := int(quest["target"])
	var progress := int(GameState.daily_progress.get(quest_id, 0))
	var claimed := bool(GameState.quest_claimed.get(quest_id, false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(UIKit.label(_quest_title(quest_id), 15))
	detail.add_child(UIKit.label("%d/%d · +%d điểm · %s" % [mini(progress, target), target, int(quest["points"]), _bundle_summary(quest["bundle"])], 12, UIKit.MUTED_COLOR))
	row.add_child(detail)
	var button := UIKit.button("ĐÃ NHẬN" if claimed else ("NHẬN" if progress >= target else "ĐANG LÀM"), Color("2f8d75") if progress >= target and not claimed else Color("374252"), 13, Vector2(112, 40))
	button.disabled = claimed or progress < target
	button.pressed.connect(_claim_configured_quest.bind(quest_id))
	row.add_child(button)
	parent.add_child(row)


func _quest_title(quest_id: String) -> String:
	match quest_id:
		"daily_win_1": return "Thắng 1 trận"
		"daily_win_3": return "Thắng 3 trận"
		"daily_trial_1": return "Thắng 1 trận thử thách"
		"daily_pull_1": return "Triệu hồi 1 lần"
		"daily_level_1": return "Tăng cấp 1 nhân vật"
	return quest_id


func _bundle_summary(bundle: Dictionary) -> String:
	var parts: Array[String] = []
	if int(bundle.get("coins", 0)) > 0: parts.append("%d coin" % int(bundle["coins"]))
	if int(bundle.get("beri", 0)) > 0: parts.append("%d Beri" % int(bundle["beri"]))
	for item_id in bundle.get("items", {}):
		parts.append("%s ×%d" % [String(GameData.ITEMS.get(item_id, {}).get("name", item_id)), int(bundle["items"][item_id])])
	if int(bundle.get("choice_shards", 0)) > 0:
		parts.append("%d mảnh SP chỉ định" % int(bundle["choice_shards"]))
	return " · ".join(parts)


func _claim_configured_quest(quest_id: String) -> void:
	if GameState.claim_daily_quest(quest_id):
		UIKit.toast(self, "Đã nhận thưởng nhiệm vụ.")
		_select_tab("quests")


func _claim_activity_milestone(threshold: int) -> void:
	if GameState.claim_activity_point_milestone(threshold):
		UIKit.toast(self, "Đã nhận mốc %d điểm." % threshold)
		_select_tab("quests")


func _buy_energy() -> void:
	if not GameState.buy_energy():
		UIKit.toast(self, "Không mua được năng lượng: kiểm tra Beri, giới hạn ngày và mức chứa.")
		return
	UIKit.toast(self, "Đã mua %d năng lượng." % GameData.ENERGY_PURCHASE_AMOUNT)
	_select_tab("activities")


func _claim_daily_login() -> void:
	var result := GameState.claim_login()
	if result.is_empty():
		UIKit.toast(self, "Hôm nay bạn đã điểm danh rồi.")
		return
	var extras: Array[String] = []
	if not result.get("milestone", {}).is_empty(): extras.append(_bundle_summary(result["milestone"]))
	if not result.get("streak_bundle", {}).is_empty(): extras.append(_bundle_summary(result["streak_bundle"]))
	UIKit.toast(self, "Ngày %d · +%d coin%s" % [int(result["day"]), int(result["coins"]), (" · " + " · ".join(extras)) if not extras.is_empty() else ""])
	_refresh_login_detail()


func _makeup_login_day() -> void:
	if GameState.makeup_login_day():
		UIKit.toast(self, "Đã bù ngày. Nhận điểm danh hôm nay để nối chuỗi.")
	else:
		UIKit.toast(self, "Không thể bù ngày hoặc không đủ 50 coin.")
	_refresh_login_detail()


func _claim_sp_choice() -> void:
	if _sp_choice_select == null or _sp_choice_select.item_count == 0:
		return
	var id := String(_sp_choice_select.get_item_metadata(_sp_choice_select.selected))
	if GameState.claim_sp_choice(id):
		UIKit.toast(self, "Đã nhận rương SP: %s." % GameData.char_name(id))
	else:
		UIKit.toast(self, "Cần điểm danh đủ 3 ngày liên tiếp.")
	_refresh_login_detail()


func _launch(mode: String, stage: int) -> void:
	if not _team_ready():
		UIKit.toast(self, "Hãy chọn ít nhất một nhân vật trong mục Đội hình.")
		return
	if not GameState.begin_battle(mode, stage):
		UIKit.toast(self, "Không thể vào trận: kiểm tra năng lượng, cấp mở khóa hoặc lượt hoạt động còn lại.")


func _team_ready() -> bool:
	return GameState.has_valid_team()
