extends Control
## Hub for campaign stages, repeatable activities, and claimable daily missions.

const GOLD := Color("ffd36a")
const JOURNEY_DATA := preload("res://scripts/data/journey_data.gd")

var _selected_tab := "campaign"
var _tabs: Dictionary = {}
var _page: VBoxContainer
var _login_subtab := "day"
var _login_subtabs: Dictionary = {}
var _login_content: VBoxContainer
var _sp_choice_id: String = ""
var _selected_chapter: int = -1
var _selected_campaign_stage: int = -1
var _stage_detail_box: PanelContainer
var _stage_buttons: Dictionary = {}

func _ready() -> void:
	HakiUI.background(self, "menu_wood")
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 4
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	root.add_child(_header())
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
	row.add_theme_constant_override("separation", 10)
	for entry in [["campaign", "HẢI TRÌNH"], ["activities", "HOẠT ĐỘNG"], ["quests", "NHIỆM VỤ"], ["login", "ĐIỂM DANH"]]:
		row.add_child(_make_tab(entry[0], entry[1]))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(space)
	row.add_child(CoinBar.new())
	row.add_child(HakiUI.close_button(func(): SceneManager.change_scene(GameData.SCENE_LOBBY)))
	return row


func _make_tab(key: String, title: String) -> Button:
	var button := HakiUI.tab(title, false, 142.0)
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
		var skin := HakiUI.box("tab_active" if String(tab_key) == key else "tab_idle")
		for state in ["normal", "hover", "pressed"]:
			tab.add_theme_stylebox_override(state, skin)
		tab.custom_minimum_size.y = 62 if String(tab_key) == key else 54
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
	var button := UIKit.button(title, Color("493b70"), 14, Vector2(188, 44))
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
		var makeup := UIKit.button("BÙ NGÀY · 50 COIN · 1 LẦN/TUẦN", Color("a77932"), 14, Vector2(320, 44))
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
	col.add_child(UIKit.label("ĐÃ NHẬN" if claimed else ("HÔM NAY" if today else ""), 12, Color("76e39e") if claimed else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	return cell


func _build_login_event_detail() -> void:
	if _sp_choice_id == "" and not GameData.SP_CHOICE_CHEST_IDS.is_empty():
		_sp_choice_id = String(GameData.SP_CHOICE_CHEST_IDS[0])
	_login_content.add_child(UIKit.label("Điểm danh liên tiếp 3 ngày để nhận rương SP tự chọn.", 16, UIKit.MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER))
	_login_content.add_child(UIKit.label("Tiến độ: %d/3 ngày liên tiếp" % mini(GameState.login_event_streak, 3), 22, Color("e8d39c"), HORIZONTAL_ALIGNMENT_CENTER))
	_login_content.add_child(UIKit.label("Đang chọn: %s" % GameData.char_name(_sp_choice_id), 16, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(HakiUI.sp_picker(_sp_choice_id, func(sid: String):
		_sp_choice_id = sid
		_refresh_login_detail()
	, 52.0))
	var claim_chest := UIKit.button("NHẬN RƯƠNG SP", Color("8a4fd8"), 16, Vector2(220, 46))
	claim_chest.disabled = not GameState.can_claim_sp_choice()
	if GameState.sp_choice_claimed:
		claim_chest.text = "ĐÃ NHẬN RƯƠNG"
		claim_chest.disabled = true
	claim_chest.pressed.connect(_claim_sp_choice)
	row.add_child(claim_chest)
	_login_content.add_child(row)


func _campaign_panel() -> Control:
	var panel := HakiUI.panel("wood_panel")
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)

	GameState.refresh_energy()
	var total_stages := VoyageData.stage_count()
	var all_cleared := GameState.campaign_stage > total_stages
	var next_stage := mini(GameState.campaign_stage, total_stages)

	if _selected_chapter < 0 or _selected_chapter >= VoyageData.CHAPTERS.size() or not GameState.is_chapter_unlocked(_selected_chapter):
		_selected_chapter = VoyageData.chapter_index(next_stage)

	var chapter_first := VoyageData.first_stage(_selected_chapter)
	var chapter_last := chapter_first + VoyageData.STAGES_PER_CHAPTER - 1
	if _selected_campaign_stage < chapter_first or _selected_campaign_stage > chapter_last or _selected_campaign_stage > GameState.campaign_stage:
		_selected_campaign_stage = _default_stage_for_chapter(_selected_chapter)

	# 1. Hàng 6 tab chương dùng HakiUI
	var chapter_row := HBoxContainer.new()
	chapter_row.add_theme_constant_override("separation", 5)
	col.add_child(chapter_row)
	for i in range(VoyageData.CHAPTERS.size()):
		var ch: Dictionary = VoyageData.CHAPTERS[i]
		var unlocked := GameState.is_chapter_unlocked(i)
		var active := i == _selected_chapter
		var stars := GameState.chapter_stars(i)
		var label_text := "%s (%d★)" % [String(ch["name"]), stars] if unlocked else "%s (Khóa)" % String(ch["name"])
		var tone := "orange" if active else ("blue" if unlocked else "grey")
		var btn := HakiUI.button(label_text, tone, Vector2(0, 44), 12)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = not unlocked
		if active:
			HakiUI.select_glow(btn)
		btn.pressed.connect(_select_campaign_chapter.bind(i))
		chapter_row.add_child(btn)

	# 2. Tiêu đề chương + trạng thái / năng lượng
	var current_ch: Dictionary = VoyageData.CHAPTERS[_selected_chapter]
	var accent := Color(String(current_ch["color"]))
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	col.add_child(header_row)

	var title_lbl := HakiUI.text("CHƯƠNG %d · %s — %s" % [_selected_chapter + 1, String(current_ch["name"]).to_upper(), String(current_ch["subtitle"])], 15, HakiUI.GOLD)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header_row.add_child(title_lbl)

	var status_text := ""
	var status_color := HakiUI.GOLD
	if all_cleared:
		status_text = "Đã hoàn thành %d/%d ải · NL %d/%d" % [total_stages, total_stages, GameState.energy, GameState.energy_cap()]
		status_color = HakiUI.GREEN
	else:
		var next_info := VoyageData.stage(next_stage)
		status_text = "Kế tiếp: %s · Năng lượng %d/%d" % [String(next_info["label"]), GameState.energy, GameState.energy_cap()]
	header_row.add_child(HakiUI.text(status_text, 13, status_color, HORIZONTAL_ALIGNMENT_RIGHT))

	# 3. Thân chính 2 cột: Bản đồ hải đồ + Rương sao (trái) | Chi tiết ải (phải)
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	col.add_child(body)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.65
	left_col.add_theme_constant_override("separation", 6)
	body.add_child(left_col)

	left_col.add_child(_build_voyage_map(_selected_chapter, accent))
	left_col.add_child(_build_chapter_star_chests(_selected_chapter))

	_stage_detail_box = HakiUI.panel("wood_panel")
	_stage_detail_box.custom_minimum_size = Vector2(392, 0)
	_stage_detail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_stage_detail_box)

	_show_campaign_stage_actions(_selected_campaign_stage)
	return panel


func _default_stage_for_chapter(chapter_idx: int) -> int:
	var first := VoyageData.first_stage(chapter_idx)
	var last := first + VoyageData.STAGES_PER_CHAPTER - 1
	if GameState.campaign_stage >= first and GameState.campaign_stage <= last:
		return GameState.campaign_stage
	for stage in range(first, last + 1):
		if stage <= GameState.campaign_stage and GameState.campaign_star_rating(stage) < 3:
			return stage
	return mini(last, GameState.campaign_stage)


func _select_campaign_chapter(chapter_idx: int) -> void:
	if not GameState.is_chapter_unlocked(chapter_idx):
		return
	_selected_chapter = chapter_idx
	_selected_campaign_stage = _default_stage_for_chapter(chapter_idx)
	_select_tab("campaign")


func _build_chapter_star_chests(chapter_idx: int) -> Control:
	var bar := HakiUI.inset(6.0, Color(0.11, 0.055, 0.025, 0.84))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)

	var stars := GameState.chapter_stars(chapter_idx)
	var lbl := HakiUI.text("RƯƠNG SAO (%d/30 ★)" % stars, 12, HakiUI.GOLD)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)

	for t in JOURNEY_DATA.CHAPTER_STAR_THRESHOLDS:
		var threshold := int(t)
		var claimed := GameState.is_chapter_star_chest_claimed(chapter_idx, threshold)
		var can_claim := GameState.can_claim_chapter_star_chest(chapter_idx, threshold)
		var label := "%d★ ĐÃ NHẬN" % threshold if claimed else ("%d★ NHẬN!" % threshold if can_claim else "%d★ Rương" % threshold)
		var tone := "grey" if claimed else ("orange" if can_claim else "blue")
		var btn := HakiUI.button(label, tone, Vector2(126, 44), 13)
		btn.disabled = claimed
		if can_claim:
			HakiUI.select_glow(btn)
		btn.pressed.connect(_on_chapter_chest_pressed.bind(chapter_idx, threshold))
		row.add_child(btn)
	return bar


func _on_chapter_chest_pressed(chapter_idx: int, threshold: int) -> void:
	if not GameState.can_claim_chapter_star_chest(chapter_idx, threshold):
		var preview := JOURNEY_DATA.chapter_star_reward(chapter_idx, threshold)
		UIKit.toast(self, "Cần đạt %d sao chương này để mở rương (%s)." % [threshold, _bundle_summary(preview)])
		return
	var reward := GameState.claim_chapter_star_chest(chapter_idx, threshold)
	if reward.is_empty():
		return
	_select_tab("campaign")
	var entries: Array = []
	if int(reward.get("coins", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 84, HakiUI.number(int(reward["coins"]))), "name": "Xu"})
	if int(reward.get("beri", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 84, HakiUI.number(int(reward["beri"]))), "name": "Beri"})
	for item_id in reward.get("items", {}):
		var id := String(item_id)
		entries.append({"icon": HakiUI.game_item(id, 84, "x%d" % int(reward["items"][item_id])), "name": String(GameData.ITEMS.get(id, {}).get("name", id))})
	HakiUI.congrats(self, entries, Callable(), "RƯƠNG %d SAO" % threshold)


func _build_voyage_map(chapter_idx: int, accent: Color) -> Control:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UIKit.style(Color("24140a"), 10, Color("c49245"), 3, 4.0))

	var map_area := Control.new()
	map_area.custom_minimum_size = Vector2(0, 310)
	map_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_area.clip_contents = true
	frame.add_child(map_area)

	var ch_id := String(VoyageData.CHAPTERS[chapter_idx].get("id", "east_blue"))
	var map_path := "res://assets/backgrounds/voyage/%s.jpg" % ch_id
	if ResourceLoader.exists(map_path):
		var map_bg := TextureRect.new()
		map_bg.texture = load(map_path) as Texture2D
		map_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		map_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_area.add_child(map_bg)

	# Lớp chứa nét đứt mờ cho đoạn đường chưa tới
	var line_base := Line2D.new()
	line_base.width = 0.0
	line_base.default_color = Color(1.0, 0.96, 0.85, 0.55)
	map_area.add_child(line_base)

	var line_progress := Line2D.new()
	line_progress.width = 5.0
	line_progress.default_color = Color("ffe066")
	line_progress.joint_mode = Line2D.LINE_JOINT_ROUND
	line_progress.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line_progress.end_cap_mode = Line2D.LINE_CAP_ROUND
	map_area.add_child(line_progress)

	_stage_buttons.clear()
	var first := VoyageData.first_stage(chapter_idx)
	var nodes: Array[Button] = []
	for offset in range(VoyageData.STAGES_PER_CHAPTER):
		var stage := first + offset
		var info := VoyageData.stage(stage)
		var btn := _make_stage_node_button(stage, info)
		map_area.add_child(btn)
		_stage_buttons[stage] = btn
		nodes.append(btn)

	# Dải lời dẫn chương nhỏ ở góc trên trái bản đồ
	var chapter_last := first + VoyageData.STAGES_PER_CHAPTER - 1
	var current_ch: Dictionary = VoyageData.CHAPTERS[chapter_idx]
	var story_text := String(current_ch["outro"]) if GameState.is_stage_cleared(chapter_last) else String(current_ch["intro"])
	var banner := HakiUI.inset(5.0, Color(0.11, 0.055, 0.02, 0.78))
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_left = 10
	banner.offset_right = -10
	banner.offset_top = 8
	banner.offset_bottom = 34
	var story_lbl := HakiUI.text(story_text, 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	story_lbl.clip_text = true
	story_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	banner.add_child(story_lbl)
	map_area.add_child(banner)

	var layout_fn := func() -> void:
		_layout_voyage_map(map_area, line_base, line_progress, nodes, first)
	map_area.resized.connect(layout_fn)
	layout_fn.call_deferred()
	return frame


func _make_stage_node_button(stage: int, info: Dictionary) -> Button:
	var unlocked := stage <= GameState.campaign_stage
	var is_next := stage == GameState.campaign_stage and stage <= VoyageData.stage_count()
	var is_elite := bool(info.get("elite", false))
	var is_boss := bool(info.get("boss", false))
	var stars := GameState.campaign_star_rating(stage)
	var enemies: Array = info.get("enemies", [])
	var leader_id := String(enemies[0]) if not enemies.is_empty() else ""

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = not unlocked
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	var btn_size := Vector2(74, 74) if is_boss else (Vector2(64, 64) if is_elite else Vector2(54, 54))
	btn.custom_minimum_size = btn_size
	btn.size = btn_size
	btn.pivot_offset = btn_size * 0.5

	if (is_boss or is_elite) and leader_id != "":
		var face_tex := _campaign_face_texture(leader_id)
		if face_tex != null:
			var face := TextureRect.new()
			face.texture = face_tex
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			face.offset_left = 5
			face.offset_right = -5
			face.offset_top = 5
			face.offset_bottom = -5
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not unlocked:
				face.modulate = Color(0.45, 0.45, 0.5, 0.85)
			btn.add_child(face)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(col)

	# Ải tinh anh và boss: mặt thủ lĩnh để trống, chữ dồn vào một dải tối dưới đáy cho dễ đọc.
	if is_boss or is_elite:
		col.alignment = BoxContainer.ALIGNMENT_END
		var strip := HakiUI.inset(0.0, Color(0.06, 0.03, 0.02, 0.88))
		strip.add_theme_stylebox_override("panel", UIKit.style(Color(0.06, 0.03, 0.02, 0.88), 8, Color.TRANSPARENT, 0, 1.0))
		col.add_child(strip)
		var caption := String(info["label"])
		if not unlocked:
			caption = "🔒 " + caption
		elif stars > 0:
			caption += " " + "★".repeat(stars)
		elif is_boss:
			caption += " BOSS"
		strip.add_child(HakiUI.text(caption, 12, HakiUI.GOLD if unlocked else Color("e6dccb"), HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var lbl_color := HakiUI.GOLD if is_next else (HakiUI.CREAM if unlocked else Color("cfc5b4"))
		col.add_child(HakiUI.text(String(info["label"]) if unlocked else "🔒", 13, lbl_color, HORIZONTAL_ALIGNMENT_CENTER))
		if unlocked and stars > 0:
			col.add_child(HakiUI.text(_campaign_star_text(stars), 12, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		elif is_next:
			col.add_child(HakiUI.text("KẾ TIẾP", 12, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		elif not unlocked:
			col.add_child(HakiUI.text(String(info["label"]), 12, Color("e6dccb"), HORIZONTAL_ALIGNMENT_CENTER))

	UIKit.ignore_mouse(col)
	_apply_stage_button_style(btn, stage, info)
	if not unlocked:
		btn.modulate.a = 0.72
	elif is_next:
		var tw := btn.create_tween().set_loops()
		tw.tween_property(btn, "scale", Vector2(1.07, 1.07), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	btn.pressed.connect(_show_campaign_stage_actions.bind(stage))
	return btn


func _apply_stage_button_style(btn: Button, stage: int, info: Dictionary) -> void:
	var unlocked := stage <= GameState.campaign_stage
	var is_next := stage == GameState.campaign_stage and stage <= VoyageData.stage_count()
	var is_selected := stage == _selected_campaign_stage
	var is_elite := bool(info.get("elite", false))
	var is_boss := bool(info.get("boss", false))
	var cleared := GameState.is_stage_cleared(stage)

	var bg := Color("1f4f6e", 0.94) if cleared else Color("2c1a0e", 0.94)
	var border := Color("80e8ff") if cleared else Color("d9a959")
	var bw := 3
	if not unlocked:
		bg = Color("1f1b18", 0.86)
		border = Color("6b5d4d")
		bw = 2
	elif is_boss:
		bg = Color("7a1b1b", 0.95)
		border = Color("ff6e57")
		bw = 4
	elif is_elite:
		bg = Color("4f2373", 0.95)
		border = Color("d994ff")
		bw = 3
	if is_next:
		bg = Color("8c4d11", 0.96)
		border = Color("ffe866")
		bw = 4
	if is_selected and unlocked:
		border = Color("5fe0ff")
		bw = 4

	var radius := 14 if (is_boss or is_elite) else 27
	btn.add_theme_stylebox_override("normal", UIKit.style(bg, radius, border, bw, 2.0, 5, Vector2(0, 3)))
	btn.add_theme_stylebox_override("hover", UIKit.style(bg.lightened(0.14), radius, Color("fff3b0"), bw, 2.0, 6, Vector2(0, 3)))
	btn.add_theme_stylebox_override("pressed", UIKit.style(bg.darkened(0.14), radius, border, bw, 2.0, 2, Vector2(0, 1)))
	btn.add_theme_stylebox_override("disabled", UIKit.style(Color("1c1815", 0.82), radius, Color("5c5042"), 2, 2.0))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _layout_voyage_map(map_area: Control, line_base: Line2D, line_progress: Line2D, nodes: Array[Button], first_stage: int) -> void:
	var w := map_area.size.x if map_area.size.x > 160.0 else 660.0
	var h := map_area.size.y if map_area.size.y > 160.0 else 330.0
	var chapter_idx := VoyageData.chapter_index(first_stage)
	var chapter_routes := {
		# Chương 1: Biển Đông — đảo tây bắc -> làng chài -> cối xay gió -> đảo đông bắc -> đảo đông nam
		0: [
			Vector2(0.18, 0.28), Vector2(0.32, 0.42), Vector2(0.46, 0.36), Vector2(0.65, 0.25), Vector2(0.76, 0.36),
			Vector2(0.86, 0.56), Vector2(0.77, 0.77), Vector2(0.57, 0.72), Vector2(0.43, 0.72), Vector2(0.28, 0.67),
		],
		# Chương 2: Alabasta — bờ tây -> ốc đảo tây bắc -> cồn cát -> sông xanh -> ốc đảo nam -> đồi đông -> thành Alubarna
		1: [
			Vector2(0.24, 0.44), Vector2(0.36, 0.28), Vector2(0.51, 0.24), Vector2(0.39, 0.52), Vector2(0.33, 0.75),
			Vector2(0.52, 0.75), Vector2(0.68, 0.68), Vector2(0.80, 0.54), Vector2(0.75, 0.31), Vector2(0.61, 0.44),
		],
		# Chương 3: Skypiea — đảo mây tây -> tàn tích tây bắc -> đền dây leo tây nam -> đảo giữa -> tàn tích đông nam -> đền vàng
		2: [
			Vector2(0.14, 0.46), Vector2(0.27, 0.33), Vector2(0.40, 0.25), Vector2(0.28, 0.68), Vector2(0.41, 0.78),
			Vector2(0.56, 0.66), Vector2(0.74, 0.76), Vector2(0.87, 0.65), Vector2(0.86, 0.36), Vector2(0.69, 0.32),
		],
		# Chương 4: Impel Down — tàu tù -> hải đăng tây -> xác tàu -> cầu đá -> cổng ngục -> sân tháp -> hải đăng đông bắc, đông, nam -> tầng ngầm
		3: [
			Vector2(0.14, 0.51), Vector2(0.18, 0.34), Vector2(0.30, 0.26), Vector2(0.36, 0.46), Vector2(0.46, 0.39),
			Vector2(0.60, 0.27), Vector2(0.81, 0.21), Vector2(0.83, 0.54), Vector2(0.73, 0.77), Vector2(0.57, 0.64),
		],
		# Chương 5: Marineford — tàu tây -> băng trôi -> hai chiến thuyền -> pháo đài tây nam -> tường nam -> phố cảng -> rừng đông -> quảng trường -> tổng bộ
		4: [
			Vector2(0.12, 0.29), Vector2(0.27, 0.34), Vector2(0.37, 0.39), Vector2(0.42, 0.56), Vector2(0.32, 0.74),
			Vector2(0.48, 0.77), Vector2(0.65, 0.74), Vector2(0.77, 0.56), Vector2(0.59, 0.54), Vector2(0.67, 0.29),
		],
		# Chương 6: Wano — vách đá tây -> rừng anh đào tây -> cảng làng -> thác nước nam -> rừng đông -> núi tuyết -> thành Wano
		5: [
			Vector2(0.24, 0.45), Vector2(0.34, 0.30), Vector2(0.36, 0.56), Vector2(0.48, 0.72), Vector2(0.65, 0.70),
			Vector2(0.79, 0.56), Vector2(0.75, 0.37), Vector2(0.60, 0.26), Vector2(0.48, 0.40), Vector2(0.62, 0.48),
		],
	}
	var rel_pts: Array = chapter_routes.get(chapter_idx, chapter_routes[3])
	var centers: Array[Vector2] = []
	for idx in range(mini(nodes.size(), rel_pts.size())):
		var p: Vector2 = rel_pts[idx]
		var center := Vector2(w * p.x, h * p.y)
		centers.append(center)
		var btn: Button = nodes[idx]
		btn.position = center - btn.size * 0.5

	# Xóa các đoạn nét đứt cũ trên line_base rồi vẽ lại cho đoạn chưa tới
	for ch in line_base.get_children():
		line_base.remove_child(ch)
		ch.queue_free()

	var max_unlocked_idx := clampi(GameState.campaign_stage - first_stage, -1, centers.size() - 1)
	var prog_pts := PackedVector2Array()
	if max_unlocked_idx >= 1:
		for i in range(max_unlocked_idx + 1):
			prog_pts.append(centers[i])
	line_progress.points = prog_pts

	var dash_start := maxi(0, max_unlocked_idx)
	for i in range(dash_start, centers.size() - 1):
		var a: Vector2 = centers[i]
		var b: Vector2 = centers[i + 1]
		var dist := a.distance_to(b)
		var dir := (b - a) / maxf(1.0, dist)
		var cursor := 10.0
		while cursor < dist - 10.0:
			var seg_end := minf(cursor + 11.0, dist - 8.0)
			var dash := Line2D.new()
			dash.width = 3.5
			dash.default_color = Color(1.0, 0.95, 0.82, 0.62)
			dash.begin_cap_mode = Line2D.LINE_CAP_ROUND
			dash.end_cap_mode = Line2D.LINE_CAP_ROUND
			dash.points = PackedVector2Array([a + dir * cursor, a + dir * seg_end])
			line_base.add_child(dash)
			cursor += 20.0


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
	if not VoyageData.has_stage(stage) or not is_instance_valid(_stage_detail_box):
		return
	GameState.refresh_energy()
	_selected_campaign_stage = stage
	for s in _stage_buttons:
		var btn: Button = _stage_buttons[s]
		if is_instance_valid(btn):
			_apply_stage_button_style(btn, int(s), VoyageData.stage(int(s)))

	for child in _stage_detail_box.get_children():
		_stage_detail_box.remove_child(child)
		child.queue_free()

	var info := VoyageData.stage(stage)
	var is_boss := bool(info.get("boss", false))
	var is_elite := bool(info.get("elite", false))
	var stars := GameState.campaign_star_rating(stage)
	var star_mask := GameState.campaign_star_mask(stage)
	var recommended := GameState.recommended_campaign_cp(stage, "campaign")
	var team_cp := GameState.calcTeamCP(GameState.team)

	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 4)
	_stage_detail_box.add_child(detail)

	var kind_label := " · BOSS" if is_boss else (" · TINH ANH" if is_elite else "")
	var title_color := HakiUI.RED if is_boss else (Color("dfa3ff") if is_elite else HakiUI.GOLD)
	var title_row := HBoxContainer.new()
	detail.add_child(title_row)
	var title := HakiUI.text("ẢI %s%s" % [String(info["label"]), kind_label], 17, title_color)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(HakiUI.text("%d năng lượng / lượt" % GameData.ENERGY_CAMPAIGN_COST, 12, HakiUI.MUTED))
	detail.add_child(HakiUI.text("Đề xuất %s · Đội bạn %s" % [_format_number(recommended), _format_number(team_cp)], 12, GameState.campaign_difficulty_color(stage, "campaign")))

	# Đội địch (6 chân dung nhỏ gọn)
	var enemy_box := HakiUI.inset(5.0)
	var enemy_row := HBoxContainer.new()
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_row.add_theme_constant_override("separation", 4)
	enemy_box.add_child(enemy_row)
	var enemies: Array = info.get("enemies", [])
	for idx in range(enemies.size()):
		enemy_row.add_child(_make_enemy_portrait_card(String(enemies[idx]), is_boss and idx == 0))
	detail.add_child(enemy_box)

	# Thời tiết & Luật Boss
	var weather_id := String(info.get("weather", ""))
	if weather_id != "" and BattleRules.WEATHERS.has(weather_id):
		var w: Dictionary = BattleRules.WEATHERS[weather_id]
		var w_color := Color(String(w["color"]))
		detail.add_child(HakiUI.wrapped("%s %s: %s" % [String(w["icon"]), String(w["name"]), String(w["description"])], 11, w_color))

	var boss_rule_id := String(info.get("boss_rule", ""))
	if boss_rule_id != "" and BattleRules.BOSS_RULES.has(boss_rule_id):
		var br: Dictionary = BattleRules.BOSS_RULES[boss_rule_id]
		detail.add_child(HakiUI.wrapped("Luật Boss · %s: %s" % [String(br["name"]), String(br["description"])], 11, Color("ff9e7d")))

	if weather_id == "" and boss_rule_id == "":
		detail.add_child(HakiUI.text("Thời tiết: Trời quang · Không có luật đặc biệt.", 12, HakiUI.MUTED))

	# 3 Mục tiêu sao
	var goal_box := HakiUI.inset(6.0)
	var goal_col := VBoxContainer.new()
	goal_col.add_theme_constant_override("separation", 3)
	goal_box.add_child(goal_col)
	var goal_head := HBoxContainer.new()
	goal_col.add_child(goal_head)
	var goal_title := HakiUI.text("MỤC TIÊU SAO (%d/3)" % stars, 13, HakiUI.GOLD)
	goal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_head.add_child(goal_title)
	var basic_goals := HBoxContainer.new()
	basic_goals.add_theme_constant_override("separation", 8)
	goal_col.add_child(basic_goals)
	var goal: Dictionary = info.get("goal", {})
	_add_star_goal_row(basic_goals, (star_mask & VoyageData.STAR_WIN) != 0, "Thắng trận")
	_add_star_goal_row(basic_goals, (star_mask & VoyageData.STAR_ALIVE) != 0, "Mất tối đa 1 nhân vật")
	_add_star_goal_row(goal_col, (star_mask & VoyageData.STAR_GOAL) != 0, VoyageData.goal_text(goal))
	if VoyageData.is_team_goal(goal):
		var met := VoyageData.team_goal_met(goal, GameState.team)
		goal_head.add_child(HakiUI.text("Đội bạn đã hợp" if met else "Đội bạn chưa hợp", 12, HakiUI.GREEN if met else Color("ff9b7d")))
	detail.add_child(goal_box)

	var can_sweep := stars >= 3 and stage < GameState.campaign_stage
	var sweep_ten_cost := GameData.ENERGY_CAMPAIGN_COST * 10

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(spacer)

	# 2 hàng nút HakiUI
	var row_sweep := HBoxContainer.new()
	row_sweep.add_theme_constant_override("separation", 8)
	var sweep_1 := HakiUI.button("QUÉT 1" if can_sweep else "QUÉT 1 · CẦN 3★", "green" if (can_sweep and GameState.energy >= GameData.ENERGY_CAMPAIGN_COST) else "grey", Vector2(0, 44), 13)
	sweep_1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sweep_1.disabled = not can_sweep or GameState.energy < GameData.ENERGY_CAMPAIGN_COST
	sweep_1.pressed.connect(_sweep_campaign_stage.bind(stage, 1))
	row_sweep.add_child(sweep_1)

	var sweep_10 := HakiUI.button("QUÉT 10" if can_sweep else "QUÉT 10 · CẦN 3★", "green" if (can_sweep and GameState.energy >= sweep_ten_cost) else "grey", Vector2(0, 44), 13)
	sweep_10.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sweep_10.disabled = not can_sweep or GameState.energy < sweep_ten_cost
	sweep_10.pressed.connect(_sweep_campaign_stage.bind(stage, 10))
	row_sweep.add_child(sweep_10)
	detail.add_child(row_sweep)

	var row_act := HBoxContainer.new()
	row_act.add_theme_constant_override("separation", 8)
	var formation_btn := HakiUI.button("ĐỔI ĐỘI HÌNH", "blue", Vector2(0, 44), 13)
	formation_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formation_btn.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_FORMATION))
	row_act.add_child(formation_btn)

	var can_fight := _team_ready() and GameState.energy >= GameData.ENERGY_CAMPAIGN_COST and stage <= GameState.campaign_stage
	var fight_btn := HakiUI.button("CHIẾN ĐẤU", "red" if can_fight else "grey", Vector2(0, 44), 14)
	fight_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fight_btn.disabled = not can_fight
	fight_btn.pressed.connect(_launch.bind("campaign", stage))
	row_act.add_child(fight_btn)
	detail.add_child(row_act)


func _add_star_goal_row(parent: BoxContainer, achieved: bool, text: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 5)
	row.add_child(HakiUI.text("★" if achieved else "☆", 13, HakiUI.GOLD if achieved else HakiUI.MUTED))
	var lbl := HakiUI.wrapped(text, 12, HakiUI.GREEN if achieved else HakiUI.CREAM)
	row.add_child(lbl)
	parent.add_child(row)


func _make_enemy_portrait_card(char_id: String, is_boss_unit: bool) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(52, 60)
	var border := Color("ff5c4d") if is_boss_unit else UIKit.tier_color(GameData.char_tier(char_id)).darkened(0.2)
	card.add_theme_stylebox_override("panel", UIKit.style(Color("1c120b"), 6, border, 2 if is_boss_unit else 1, 2.0))

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)

	var face_tex := _campaign_face_texture(char_id)
	if face_tex != null:
		var face := TextureRect.new()
		face.texture = face_tex
		face.custom_minimum_size = Vector2(46, 38)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(face)
	else:
		col.add_child(UIKit.character_view(char_id, 36.0, Vector2(46, 38)))

	var display_name := GameData.char_name(char_id).get_slice(" · ", 0)
	var name_lbl := HakiUI.text(display_name, 12, Color("ff9e92") if is_boss_unit else HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.custom_minimum_size.x = 46
	col.add_child(name_lbl)
	return card


func _campaign_face_texture(id: String) -> Texture2D:
	for ext in ["jpg", "png"]:
		var path := "res://assets/minifaces/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


func _sweep_campaign_stage(stage: int, sweep_count: int) -> void:
	var rewards := GameState.sweep_campaign_stage(stage, sweep_count)
	if rewards.is_empty():
		UIKit.toast(self, "Cần đạt 3 sao và đủ năng lượng để quét ải.")
		return
	var parts: Array[String] = []
	for item_id in rewards.get("items", {}):
		parts.append("%s ×%d" % [String(GameData.ITEMS.get(item_id, {}).get("name", item_id)), int(rewards["items"][item_id])])
	parts.push_front("+%d Beri" % int(rewards.get("beri", 0)))
	UIKit.toast(self, "Quét ải %s · %d lần · tốn %d năng lượng: %s" % [String(VoyageData.stage(stage)["label"]), int(rewards["count"]), int(rewards["energy_cost"]), " · ".join(parts)])
	_select_tab("campaign")


func _activities_panel() -> Control:
	var panel := UIKit.panel(Color(0.06, 0.08, 0.14, 0.93), 16, Color("a97a4a"), 2)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	col.add_child(UIKit.label("HOẠT ĐỘNG", 22, GOLD))
	var gates := HBoxContainer.new()
	gates.add_theme_constant_override("separation", 12)
	col.add_child(gates)
	gates.add_child(_gate_card("THÁP IMPEL DOWN", "Đã vượt %d/%d tầng · thưởng gỗ, coin, bản vẽ tàu" % [GameState.tower_floor, TowerData.FLOORS], "res://assets/items/chia_khoa.png", GameState.is_impel_down_unlocked(), GameData.SCENE_TOWER))
	gates.add_child(_gate_card("KỲ THI HẢI QUÂN", "%d/%d huy chương · đổi đề sau %d ngày" % [GameState.total_exam_medals(), ExamData.EXAMS.size() * ExamData.MAX_TIER, GameState.exam_days_left()], "res://assets/items/huy_chuong_hai_quan.png", GameState.is_exam_unlocked(), GameData.SCENE_EXAM))
	var log_about := "Viễn chinh 10 trận, máu giữ nguyên giữa các trận · còn %d chuyến có thưởng tuần này" % GameState.log_paid_left()
	if not GameState.log_run.is_empty():
		log_about = "Đang đi dở: cấp %s, đã thắng %d/%d trận" % [LogPoseData.tier(int(GameState.log_run["tier"]))["name"], int(GameState.log_run["wins"]), LogPoseData.BATTLES]
	col.add_child(_gate_card("LOG POSE", log_about, "res://assets/items/la_ban_log_pose.png", GameState.is_log_pose_unlocked(), GameData.SCENE_LOG_POSE))
	GameState.refresh_energy()
	col.add_child(UIKit.label("Năng lượng: %d/%d · Hải trình tốn %d, phó bản ngày thường tốn %d." % [GameState.energy, GameState.energy_cap(), GameData.ENERGY_CAMPAIGN_COST, GameData.ENERGY_DUNGEON_COST], 14, UIKit.MUTED_COLOR))
	var purchase_index := mini(GameState.energy_purchases_today, GameData.ENERGY_PURCHASE_PRICES.size() - 1)
	var energy_price := int(GameData.ENERGY_PURCHASE_PRICES[purchase_index])
	var buy_energy := UIKit.button("MUA +%d NĂNG LƯỢNG · %d BERI · %d/%d" % [GameData.ENERGY_PURCHASE_AMOUNT, energy_price, GameState.energy_purchases_today, GameData.ENERGY_PURCHASES_PER_DAY], Color("28738b"), 14, Vector2(360, 44))
	buy_energy.disabled = GameState.energy_purchases_today >= GameData.ENERGY_PURCHASES_PER_DAY or GameState.beri < energy_price or GameState.energy >= GameState.energy_cap() * GameData.ENERGY_HARD_CAP_MULT
	buy_energy.pressed.connect(_buy_energy)
	buy_energy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(buy_energy)
	col.add_child(UIKit.label("Thử thách\nTối đa %d trận/ngày · Thưởng %d Beri mỗi trận thắng." % [GameData.ACTIVITY_DAILY_LIMITS["trial"], GameData.ACTIVITY_BERI_REWARDS["trial"]], 16))
	var trial := UIKit.button("VÀO THỬ THÁCH", Color("6849ac"), 18, Vector2(250, 54))
	trial.disabled = not _team_ready() or not GameState.is_feature_unlocked("trial") or GameState.attempts_left("trial") <= 0
	trial.pressed.connect(_launch.bind("trial", 1))
	trial.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(trial)
	col.add_child(UIKit.label("Còn lượt hôm nay: %d/%d · Mở ở cấp 5." % [GameState.attempts_left("trial"), GameData.ACTIVITY_DAILY_LIMITS["trial"]], 13, UIKit.MUTED_COLOR))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	col.add_child(UIKit.label("Đại chiến thủ lĩnh\nKaido dẫn đầu · 1 lượt/ngày · Thưởng %d Beri." % GameData.ACTIVITY_BERI_REWARDS["boss"], 16, Color("f2d5a5")))
	var boss := UIKit.button("THÁCH ĐẤU KAIDO", Color("a83d39"), 18, Vector2(250, 54))
	boss.disabled = not _team_ready() or not GameState.is_feature_unlocked("boss") or GameState.campaign_stage < 3 or GameState.attempts_left("boss") <= 0
	boss.pressed.connect(_launch.bind("boss", GameState.campaign_stage))
	boss.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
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
	dungeon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(dungeon)
	if not dungeon_open:
		col.add_child(UIKit.label("Mở phó bản ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("weekday_dungeon"), 13, UIKit.MUTED_COLOR))
	return panel


## Thẻ vào một hoạt động có màn riêng.
func _gate_card(title: String, about: String, icon: String, open: bool, scene: String) -> Control:
	var card := HakiUI.panel("wood_panel")
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(HakiUI.item_icon(icon, "orange", 84))
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(HakiUI.text(title, 19, HakiUI.GOLD))
	info.add_child(HakiUI.wrapped(about if open else "Mở sau khi hạ boss chương 1 của hải trình.", 14, HakiUI.CREAM))
	var go := HakiUI.button("VÀO" if open else "KHÓA", "orange", Vector2(96, 48), 16)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.disabled = not open
	go.pressed.connect(func(): SceneManager.change_scene(scene))
	row.add_child(go)
	return card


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
	var button := UIKit.button("ĐÃ NHẬN" if claimed else "NHẬN", Color("388a76"), 13, Vector2(100, 44))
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
	var button := UIKit.button("ĐÃ NHẬN" if claimed else ("NHẬN" if progress >= target else "ĐANG LÀM"), Color("2f8d75") if progress >= target and not claimed else Color("374252"), 13, Vector2(112, 44))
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
	if _sp_choice_id == "":
		return
	if GameState.claim_sp_choice(_sp_choice_id):
		UIKit.toast(self, "Đã nhận rương SP: %s." % GameData.char_name(_sp_choice_id))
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
