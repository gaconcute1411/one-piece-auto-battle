extends Control
## Trung tâm Sự kiện: Săn Boss Truy Nã, Thử Thách Tuần, Chợ Sự Kiện, Điểm Danh 3 Ngày, Tích Tiêu Xu, Lắc Hũ.

const EVENT_DATA := preload("res://scripts/data/event_data.gd")
const EVENT_ITEMS := [
	{"key": "boss_hunt", "title": "SĂN BOSS TRUY NÃ"},
	{"key": "weekly", "title": "THỬ THÁCH TUẦN"},
	{"key": "exchange", "title": "CHỢ SỰ KIỆN"},
	{"key": "login", "title": "ĐIỂM DANH 3 NGÀY"},
	{"key": "spend", "title": "TÍCH TIÊU XU"},
	{"key": "jar", "title": "LẮC HŨ KHO BÁU"},
]

var _selected_event: String = "boss_hunt"
var _sp_choice_select: OptionButton
var _jar_result_text: String = "Lắc hũ để nhận thưởng ngẫu nhiên."


func _ready() -> void:
	var valid := ["boss_hunt", "weekly", "exchange", "login", "spend", "jar"]
	_selected_event = GameState.pending_event_tab if valid.has(GameState.pending_event_tab) else "boss_hunt"
	GameState.pending_event_tab = ""
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var badge_counter := HakiUI.item_counter("event_badge", 106)
	var content := HakiUI.titled_screen(self, "SỰ KIỆN", [badge_counter, HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_constant_override("separation", 14)
	content.add_child(body)

	# Cột trái: 6 mục sự kiện bằng nút gỗ
	var nav_panel := HakiUI.panel("wood_panel")
	nav_panel.custom_minimum_size.x = 256
	nav_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(nav_panel)

	var nav_col := VBoxContainer.new()
	nav_col.add_theme_constant_override("separation", 8)
	nav_panel.add_child(nav_col)

	for item in EVENT_ITEMS:
		var key := String(item["key"])
		var active := key == _selected_event
		var btn := HakiUI.button(String(item["title"]), "orange" if active else "blue", Vector2(204, 54), 14)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if active:
			HakiUI.select_glow(btn)
		btn.pressed.connect(_select_event.bind(key))
		nav_col.add_child(btn)

	# Cột phải: nội dung trong wood_panel
	var detail_panel := HakiUI.panel("wood_panel")
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(detail_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_panel.add_child(scroll)

	var detail_margin := MarginContainer.new()
	detail_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_margin.add_theme_constant_override("margin_right", 8)
	scroll.add_child(detail_margin)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 10)
	detail_margin.add_child(details)

	match _selected_event:
		"boss_hunt": _build_boss_hunt_detail(details)
		"weekly": _build_weekly_detail(details)
		"exchange": _build_exchange_detail(details)
		"login": _build_login_detail(details)
		"spend": _build_spend_detail(details)
		"jar": _build_jar_detail(details)


func _select_event(key: String) -> void:
	_selected_event = key
	_build()


# ---------------------------------------------------------------- 1. Săn Boss Truy Nã
func _build_boss_hunt_detail(content: VBoxContainer) -> void:
	var left := GameState.event_boss_attempts_left()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var title := HakiUI.text("SĂN BOSS TRUY NÃ", 22, HakiUI.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(HakiUI.text("Lượt hôm nay: %d/%d (thua không mất lượt)  ·  Đã hạ: %d" % [left, EVENT_DATA.BOSS_DAILY_LIMIT, GameState.event_boss_wins_today], 14, HakiUI.GREEN if left > 0 else HakiUI.RED))
	content.add_child(head)

	content.add_child(HakiUI.wrapped("Chọn một Thủ Lĩnh Truy Nã để khiêu chiến. Hạ Boss nhận Gỗ, Beri và Huy hiệu sự kiện đổi quà hiếm.", 13, HakiUI.CREAM))

	# Thanh mốc chiến tích Boss trong ngày (1 / 2 / 3 trận)
	var bar := HakiUI.inset(8.0)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 8)
	bar.add_child(bar_row)
	bar_row.add_child(HakiUI.text("MỐC SĂN BOSS NGÀY:", 13, HakiUI.GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(sp)
	for m in EVENT_DATA.BOSS_DAILY_MILESTONES:
		var cnt := int(m["count"])
		var claimed := bool(GameState.event_boss_milestones_claimed.get(str(cnt), false))
		var ready := GameState.can_claim_event_boss_milestone(cnt)
		var label := "%d trận · Đã nhận" % cnt if claimed else ("%d trận · NHẬN!" % cnt if ready else "%d trận" % cnt)
		var btn := HakiUI.button(label, "grey" if claimed else ("orange" if ready else "blue"), Vector2(138, 36), 13)
		btn.disabled = claimed
		if ready:
			HakiUI.select_glow(btn)
		btn.pressed.connect(_claim_boss_milestone.bind(cnt))
		bar_row.add_child(btn)
	content.add_child(bar)

	# 4 thẻ Boss Truy Nã
	for b in EVENT_DATA.EVENT_BOSSES:
		content.add_child(_boss_hunt_card(b, left))


func _boss_hunt_card(b: Dictionary, attempts_left: int) -> Control:
	var boss_id := String(b["id"])
	var leader_id := String(b["enemies"][0])
	var unlock_lv := int(b["unlock_level"])
	var unlocked := GameState.player_level >= unlock_lv
	var rec_cp := GameState.event_boss_recommended_cp(boss_id)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UIKit.style(Color("f3c987"), 8, Color("8a341c") if unlocked else Color("7a4a22"), 2, 10.0, 2))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var face_holder := CenterContainer.new()
	face_holder.add_child(HakiUI.face(leader_id, 84, false))
	row.add_child(face_holder)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	info.add_child(HakiUI.text("%s  (%s)" % [String(b["name"]), String(b["difficulty"])], 16, HakiUI.INK))

	var rule_info: Dictionary = BattleRules.BOSS_RULES.get(String(b["boss_rule"]), {})
	var weather_info: Dictionary = BattleRules.WEATHERS.get(String(b["weather"]), {})
	var desc_parts: Array[String] = []
	if not rule_info.is_empty():
		desc_parts.append("Luật: %s" % String(rule_info["name"]))
	if not weather_info.is_empty():
		desc_parts.append("Thời tiết: %s" % String(weather_info["name"]))
	desc_parts.append("Đề xuất %s lực chiến" % HakiUI.number(rec_cp))
	info.add_child(HakiUI.wrapped(" · ".join(desc_parts), 13, HakiUI.INK_SOFT))

	var reward_row := HakiUI.reward_row(b["reward"], 48)
	info.add_child(reward_row)
	row.add_child(info)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 136
	var btn_text := "KHIÊU CHIẾN" if unlocked else "Mở cấp %d" % unlock_lv
	var can_fight := unlocked and attempts_left > 0 and GameState.has_valid_team()
	var fight := HakiUI.button(btn_text, "red" if can_fight else "grey", Vector2(132, 46), 14)
	fight.disabled = not can_fight
	fight.pressed.connect(_fight_event_boss.bind(boss_id))
	right.add_child(fight)
	row.add_child(right)
	return card


func _fight_event_boss(boss_id: String) -> void:
	if not GameState.begin_event_boss(boss_id):
		UIKit.toast(self, "Không thể khiêu chiến: kiểm tra cấp mở khóa, đội hình và lượt Săn Boss hôm nay.")


func _claim_boss_milestone(count: int) -> void:
	if not GameState.can_claim_event_boss_milestone(count):
		UIKit.toast(self, "Cần hạ %d Thủ Lĩnh Truy Nã trong hôm nay để nhận mốc này." % count)
		return
	var reward := GameState.claim_event_boss_milestone(count)
	if reward.is_empty():
		return
	_build()
	HakiUI.congrats(self, _congrats_entries(reward), Callable(), "MỐC SĂN BOSS")


# ---------------------------------------------------------------- 2. Thử Thách Tuần
func _build_weekly_detail(content: VBoxContainer) -> void:
	GameState.refresh_weekly_cycle()
	var head := HBoxContainer.new()
	var title := HakiUI.text("THỬ THÁCH TUẦN", 22, HakiUI.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(HakiUI.text("Điểm tuần: %d / 120 · Còn %d ngày" % [GameState.weekly_points, GameState.spend_event_days_left()], 14, HakiUI.GOLD))
	content.add_child(head)

	var bar := HakiUI.inset(8.0)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 8)
	bar.add_child(bar_row)
	bar_row.add_child(HakiUI.text("RƯƠNG ĐIỂM TUẦN:", 13, HakiUI.GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(sp)
	for pm in EVENT_DATA.WEEKLY_POINT_MILESTONES:
		var pts := int(pm["points"])
		var claimed := bool(GameState.weekly_point_claimed.get(str(pts), false))
		var ready := not claimed and GameState.weekly_points >= pts
		var label := "%dđ · Đã nhận" % pts if claimed else ("%dđ · NHẬN!" % pts if ready else "%d điểm" % pts)
		var btn := HakiUI.button(label, "grey" if claimed else ("orange" if ready else "blue"), Vector2(132, 36), 13)
		btn.disabled = claimed
		if ready:
			HakiUI.select_glow(btn)
		btn.pressed.connect(_claim_weekly_point.bind(pts))
		bar_row.add_child(btn)
	content.add_child(bar)

	for wq in EVENT_DATA.WEEKLY_QUESTS:
		var qid := String(wq["id"])
		var target := int(wq["target"])
		var prog := mini(int(GameState.weekly_progress.get(qid, 0)), target)
		var claimed := bool(GameState.weekly_claimed.get(qid, false))
		var ready := not claimed and prog >= target

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UIKit.style(Color("f3c987"), 8, Color("ffe36e") if ready else Color("7a4a22"), 3 if ready else 2, 8.0, 2))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		info.add_child(HakiUI.wrapped(String(wq["title"]), 15, HakiUI.INK))
		info.add_child(HakiUI.text("Tiến độ: %d / %d · +%d điểm tuần" % [prog, target, int(wq["points"])], 13, Color("1f6b2e") if (claimed or ready) else HakiUI.INK_SOFT))
		row.add_child(info)

		row.add_child(HakiUI.reward_row(wq["reward"], 50))

		var btn := HakiUI.button("ĐÃ NHẬN" if claimed else ("NHẬN" if ready else "ĐANG LÀM"), "orange" if ready else "grey", Vector2(114, 42), 14)
		btn.disabled = not ready
		btn.pressed.connect(_claim_weekly_quest.bind(qid))
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(btn)
		content.add_child(card)


func _claim_weekly_quest(quest_id: String) -> void:
	var reward := GameState.claim_weekly_quest(quest_id)
	if reward.is_empty():
		return
	_build()
	HakiUI.congrats(self, _congrats_entries(reward), Callable(), "THỬ THÁCH TUẦN")


func _claim_weekly_point(pts: int) -> void:
	var reward := GameState.claim_weekly_point_milestone(pts)
	if reward.is_empty():
		UIKit.toast(self, "Cần đạt %d điểm thử thách tuần để mở rương này." % pts)
		return
	_build()
	HakiUI.congrats(self, _congrats_entries(reward), Callable(), "RƯƠNG %d ĐIỂM TUẦN" % pts)


# ---------------------------------------------------------------- 3. Chợ Đổi Quà Sự Kiện
func _build_exchange_detail(content: VBoxContainer) -> void:
	GameState.refresh_weekly_cycle()
	var badges := int(GameState.items.get("event_badge", 0))
	var head := HBoxContainer.new()
	var title := HakiUI.text("CHỢ ĐỔI QUÀ SỰ KIỆN", 22, HakiUI.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(HakiUI.text("Huy hiệu hiện có: %s · Đổi mới sau %d ngày" % [HakiUI.number(badges), GameState.spend_event_days_left()], 14, HakiUI.GOLD))
	content.add_child(head)

	content.add_child(HakiUI.wrapped("Dùng Huy hiệu sự kiện kiếm từ Săn Boss Truy Nã và Thử Thách Tuần để đổi quà hiếm.", 13, HakiUI.CREAM))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)

	for offer in EVENT_DATA.EXCHANGE_OFFERS:
		var oid := String(offer["id"])
		var cost := int(offer["cost"])
		var limit := int(offer["limit"])
		var bought := GameState.exchange_bought_count(oid)
		var can_buy := bought < limit and badges >= cost

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UIKit.style(Color("f3c987"), 8, Color("7a4a22"), 2, 10.0, 2))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var preview_bundle: Dictionary = offer["reward"]
		var icon_row := HakiUI.reward_row(preview_bundle, 60)
		if int(preview_bundle.get("choice_shards", 0)) > 0:
			icon_row.add_child(HakiUI.game_item("sp_choice_shards", 60, "x%d" % int(preview_bundle["choice_shards"])))
		row.add_child(icon_row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		info.add_child(HakiUI.wrapped(String(offer["name"]), 15, HakiUI.INK))
		info.add_child(HakiUI.text("Đã đổi: %d / %d tuần này" % [bought, limit], 12, HakiUI.INK_SOFT))
		var price_row := HBoxContainer.new()
		price_row.add_theme_constant_override("separation", 4)
		price_row.add_child(HakiUI.picture("res://assets/items/ve_su_kien.png", Vector2(22, 22)))
		price_row.add_child(HakiUI.text("%d huy hiệu" % cost, 13, HakiUI.INK if badges >= cost else Color("a81c1c")))
		info.add_child(price_row)
		row.add_child(info)

		var btn := HakiUI.button("HẾT LƯỢT" if bought >= limit else "ĐỔI", "green" if can_buy else "grey", Vector2(96, 42), 14)
		btn.disabled = not can_buy
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(_buy_exchange.bind(oid))
		row.add_child(btn)
		grid.add_child(card)


func _buy_exchange(offer_id: String) -> void:
	var reward := GameState.buy_exchange_offer(offer_id)
	if reward.is_empty():
		UIKit.toast(self, "Chưa đủ Huy hiệu sự kiện hoặc đã hết lượt đổi tuần này.")
		return
	_build()
	HakiUI.congrats(self, _congrats_entries(reward), Callable(), "ĐỔI QUÀ THÀNH CÔNG")


# ---------------------------------------------------------------- 4. Điểm danh 3 ngày
func _build_login_detail(content: VBoxContainer) -> void:
	content.add_child(HakiUI.text("ĐIỂM DANH 3 NGÀY LIÊN TIẾP", 22, HakiUI.GOLD))
	if not GameState.is_feature_unlocked("login"):
		content.add_child(HakiUI.wrapped("Điểm danh mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("login"), 16, HakiUI.RED))
		return

	var status_box := HakiUI.inset(12.0)
	var status_col := VBoxContainer.new()
	status_col.add_theme_constant_override("separation", 6)
	status_box.add_child(status_col)
	status_col.add_child(HakiUI.wrapped("Điểm danh mỗi ngày trong 3 ngày liên tiếp để nhận rương SP tự chọn.", 15, HakiUI.CREAM))
	status_col.add_child(HakiUI.text("Tiến độ: %d/3 ngày liên tiếp" % mini(GameState.login_event_streak, 3), 18, HakiUI.GOLD))
	status_col.add_child(HakiUI.wrapped("Mốc tích lũy thêm: ngày 7, 21 và 30 trong chu kỳ 30 ngày.", 13, HakiUI.MUTED))
	content.add_child(status_box)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	var can_claim := GameState.can_claim_login()
	var claim_login := HakiUI.button("NHẬN ĐIỂM DANH HÔM NAY" if can_claim else "ĐÃ ĐIỂM DANH HÔM NAY", "green" if can_claim else "grey", Vector2(280, 48), 15)
	claim_login.disabled = not can_claim
	claim_login.pressed.connect(_claim_daily_login)
	action_row.add_child(claim_login)

	if GameState.can_makeup_login_day():
		var makeup := HakiUI.button("BÙ NGÀY · 50 XU", "orange", Vector2(200, 48), 14)
		makeup.pressed.connect(_makeup_login_day)
		action_row.add_child(makeup)
	content.add_child(action_row)

	var paper := HakiUI.panel("parchment")
	var paper_col := VBoxContainer.new()
	paper_col.add_theme_constant_override("separation", 10)
	paper.add_child(paper_col)
	paper_col.add_child(HakiUI.text("RƯƠNG SP TỰ CHỌN", 18, HakiUI.INK))
	paper_col.add_child(HakiUI.wrapped("Nhân vật có thể chọn: Teach · Shirahoshi · Magellan · Enel · Aokiji", 14, HakiUI.INK_SOFT))

	var choice_row := HBoxContainer.new()
	choice_row.add_theme_constant_override("separation", 12)
	_sp_choice_select = OptionButton.new()
	_sp_choice_select.custom_minimum_size = Vector2(260, 44)
	for id in GameData.SP_CHOICE_CHEST_IDS:
		_sp_choice_select.add_item(GameData.char_name(id))
		_sp_choice_select.set_item_metadata(_sp_choice_select.item_count - 1, id)
	choice_row.add_child(_sp_choice_select)

	var can_chest := GameState.can_claim_sp_choice()
	var chest_label := "ĐÃ NHẬN RƯƠNG" if GameState.sp_choice_claimed else "NHẬN RƯƠNG SP"
	var claim_chest := HakiUI.button(chest_label, "purple" if can_chest else "grey", Vector2(210, 46), 15)
	claim_chest.disabled = not can_chest
	claim_chest.pressed.connect(_claim_sp_choice)
	choice_row.add_child(claim_chest)
	paper_col.add_child(choice_row)
	content.add_child(paper)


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
	_build()


func _makeup_login_day() -> void:
	if not GameState.makeup_login_day():
		UIKit.toast(self, "Không thể bù ngày hoặc không đủ 50 xu.")
		return
	UIKit.toast(self, "Đã dùng lượt bù ngày tuần này. Nhận điểm danh hôm nay để nối chuỗi.")
	_build()


func _claim_sp_choice() -> void:
	if _sp_choice_select == null or _sp_choice_select.item_count == 0:
		return
	var id := String(_sp_choice_select.get_item_metadata(_sp_choice_select.selected))
	if GameState.claim_sp_choice(id):
		UIKit.toast(self, "Đã nhận rương: %s." % GameData.char_name(id))
	else:
		UIKit.toast(self, "Cần điểm danh đủ 3 ngày liên tiếp.")
	_build()


# ---------------------------------------------------------------- 5. Tích tiêu xu
func _build_spend_detail(content: VBoxContainer) -> void:
	GameState.refresh_spend_event_cycle()
	content.add_child(HakiUI.text("TÍCH TIÊU XU", 22, HakiUI.GOLD))

	var info_box := HakiUI.inset(10.0)
	var info_col := VBoxContainer.new()
	info_col.add_theme_constant_override("separation", 6)
	info_box.add_child(info_col)
	info_col.add_child(HakiUI.text("Đã tiêu %s xu · Chu kỳ còn %d ngày" % [HakiUI.number(GameState.spend_event_total), GameState.spend_event_days_left()], 15, HakiUI.CREAM))

	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = float(GameData.SPEND_EVENT_MILESTONES.back()["threshold"])
	progress.value = mini(GameState.spend_event_total, int(progress.max_value))
	progress.show_percentage = false
	progress.custom_minimum_size.y = 16
	progress.add_theme_stylebox_override("background", UIKit.style(Color("26150a"), 8, Color("8a5d32"), 1, 0.0))
	progress.add_theme_stylebox_override("fill", UIKit.style(Color("e69d2c"), 8, Color("ffe36e"), 1, 0.0))
	info_col.add_child(progress)
	info_col.add_child(HakiUI.text("Chạm vào vật phẩm để xem thông tin chi tiết.", 13, HakiUI.MUTED))
	content.add_child(info_box)

	for milestone in GameData.SPEND_EVENT_MILESTONES:
		_add_spend_milestone(content, milestone)


func _add_spend_milestone(parent: VBoxContainer, milestone: Dictionary) -> void:
	var threshold := int(milestone["threshold"])
	var claimed := bool(GameState.spend_event_claimed.get(str(threshold), false))
	var ready := not claimed and GameState.spend_event_total >= threshold

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIKit.style(Color("f3c987"), 8, Color("7a4a22"), 2, 8.0, 2))
	var card_content := VBoxContainer.new()
	card_content.add_theme_constant_override("separation", 4)
	card.add_child(card_content)

	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 66
	row.add_theme_constant_override("separation", 10)

	var status := "ĐÃ NHẬN" if claimed else ("ĐỦ ĐIỀU KIỆN" if ready else "CÒN %s" % HakiUI.number(threshold - GameState.spend_event_total))
	var status_color := Color("1f6b2e") if (claimed or ready) else HakiUI.INK_SOFT
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size.x = 122
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 2)
	left_col.add_child(HakiUI.text("%s xu" % HakiUI.number(threshold), 15, HakiUI.INK))
	left_col.add_child(HakiUI.text(status, 12, status_color))
	row.add_child(left_col)

	var detail := HakiUI.wrapped("", 13, HakiUI.INK_SOFT)
	var rewards := _spend_reward_icons(milestone.get("bundle", {}), detail)
	rewards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rewards)

	var button := HakiUI.button("ĐÃ NHẬN" if claimed else "NHẬN", "orange" if ready else "grey", Vector2(114, 42), 14)
	button.disabled = claimed or GameState.spend_event_total < threshold
	button.pressed.connect(_claim_spend_milestone.bind(threshold))
	row.add_child(button)

	card_content.add_child(row)
	detail.visible = false
	card_content.add_child(detail)
	parent.add_child(card)


func _spend_reward_icons(bundle: Dictionary, detail: Label) -> Control:
	var items_row := HFlowContainer.new()
	items_row.add_theme_constant_override("h_separation", 6)
	items_row.add_theme_constant_override("v_separation", 4)

	for item_id in bundle.get("items", {}):
		var id := String(item_id)
		var item_data: Dictionary = GameData.ITEMS.get(id, {})
		var qty := int(bundle["items"][item_id])
		var icon := HakiUI.game_item(id, 54, "x%d" % qty)
		items_row.add_child(_clickable_reward(icon, String(item_data.get("name", id)), String(item_data.get("description", "Vật phẩm sự kiện.")), detail))

	var beri_amount := int(bundle.get("beri", 0))
	if beri_amount > 0:
		var icon := HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 54, HakiUI.number(beri_amount))
		items_row.add_child(_clickable_reward(icon, "Beri", "Tiền nâng cấp nhân vật, trang bị và các hệ thống phát triển.", detail))

	var coin_amount := int(bundle.get("coins", 0))
	if coin_amount > 0:
		var icon := HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 54, HakiUI.number(coin_amount))
		items_row.add_child(_clickable_reward(icon, "Xu", "Tiền dùng cho triệu hồi và một số hoạt động.", detail))

	for tier in bundle.get("random_shards", {}):
		var t := String(tier)
		var qty := int(bundle["random_shards"][tier])
		items_row.add_child(_spend_resource_badge(t, qty, "Mảnh %s ngẫu nhiên" % t, "Nhận mảnh của một nhân vật ngẫu nhiên bậc %s." % t, detail))

	var choice_shards := int(bundle.get("choice_shards", 0))
	if choice_shards > 0:
		var icon := HakiUI.game_item("sp_choice_shards", 54, "x%d" % choice_shards)
		items_row.add_child(_clickable_reward(icon, "Mảnh SP chỉ định", "Dùng để đổi mảnh cho nhân vật SP được chọn.", detail))

	return items_row


func _clickable_reward(icon: Control, item_name: String, description: String, detail: Label) -> Button:
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(56, 56)
	btn.tooltip_text = item_name
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.add_child(icon)
	UIKit.ignore_mouse(centre)
	btn.add_child(centre)
	btn.pressed.connect(_show_spend_item_info.bind(detail, item_name, description))
	return btn


func _spend_resource_badge(short_name: String, quantity: int, item_name: String, description: String, detail: Label) -> Control:
	var badge := HakiUI.button("%s\nx%d" % [short_name, quantity], "purple" if short_name == "SP" else "red", Vector2(56, 56), 12)
	badge.tooltip_text = item_name
	badge.pressed.connect(_show_spend_item_info.bind(detail, item_name, description))
	return badge


func _show_spend_item_info(detail: Label, item_name: String, description: String) -> void:
	detail.text = "%s: %s" % [item_name, description]
	detail.visible = true


func _claim_spend_milestone(threshold: int) -> void:
	var bundle := GameState.claim_spend_event_milestone(threshold)
	if bundle.is_empty():
		UIKit.toast(self, "Chưa đạt mốc chi xu này.")
		return
	UIKit.toast(self, "Đã nhận phần thưởng mốc %s xu." % HakiUI.number(threshold))
	_build()


# ---------------------------------------------------------------- 6. Lắc hũ kho báu
func _build_jar_detail(content: VBoxContainer) -> void:
	content.add_child(HakiUI.text("LẮC HŨ KHO BÁU", 22, HakiUI.GOLD))
	content.add_child(HakiUI.wrapped("Một lượt miễn phí mỗi ngày. Vé kiếm được trong game; lượt mua thêm giá %d xu, tối đa %d/ngày." % [GameData.JAR_PAID_SHAKE_COST, GameData.JAR_DAILY_PAID_LIMIT], 14, HakiUI.CREAM))
	content.add_child(HakiUI.text("Bảo hiểm rương: %d lượt liên tiếp chưa nhận rương tướng." % GameState.jar_pity_chest, 15, HakiUI.GOLD))

	if not GameState.is_feature_unlocked("jar"):
		content.add_child(HakiUI.wrapped("Mở khóa ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("jar"), 16, HakiUI.RED))
		return

	var jar_box := HakiUI.inset(14.0)
	var jar_col := VBoxContainer.new()
	jar_col.alignment = BoxContainer.ALIGNMENT_CENTER
	jar_col.add_theme_constant_override("separation", 8)
	jar_box.add_child(jar_col)

	var jar_head := HBoxContainer.new()
	jar_head.alignment = BoxContainer.ALIGNMENT_CENTER
	jar_head.add_theme_constant_override("separation", 12)
	jar_head.add_child(HakiUI.game_item("jar_ticket", 56))
	jar_head.add_child(HakiUI.text("HŨ KHO BÁU HẢI TẶC", 22, HakiUI.GOLD))
	jar_col.add_child(jar_head)

	jar_col.add_child(HakiUI.wrapped(_jar_result_text, 15, HakiUI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(jar_box)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)

	var free_left := GameState.jar_free_shakes_today < GameData.JAR_DAILY_FREE_SHAKES
	var tickets := int(GameState.items.get("jar_ticket", 0))
	var can_shake := free_left or tickets > 0
	var shake_label := "LẮC MIỄN PHÍ" if free_left else "DÙNG VÉ · %d" % tickets
	var shake := HakiUI.button(shake_label, "orange" if can_shake else "grey", Vector2(230, 50), 16)
	shake.disabled = not can_shake
	shake.pressed.connect(_shake_jar)
	buttons.add_child(shake)

	var can_buy := GameState.jar_paid_shakes_today < GameData.JAR_DAILY_PAID_LIMIT and GameState.coins >= GameData.JAR_PAID_SHAKE_COST
	var buy := HakiUI.button("MUA VÉ · %d/%d" % [GameState.jar_paid_shakes_today, GameData.JAR_DAILY_PAID_LIMIT], "green" if can_buy else "grey", Vector2(220, 50), 15)
	buy.disabled = not can_buy
	buy.pressed.connect(_buy_jar_ticket)
	buttons.add_child(buy)
	content.add_child(buttons)

	var odds_paper := HakiUI.panel("parchment")
	var odds_col := VBoxContainer.new()
	odds_col.add_theme_constant_override("separation", 6)
	odds_paper.add_child(odds_col)
	odds_col.add_child(HakiUI.text("TỈ LỆ THƯỞNG", 16, HakiUI.INK))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	odds_col.add_child(grid)
	for prize in GameData.JAR_PRIZES:
		var odds := float(prize["weight"]) / 100.0
		var lbl := HakiUI.wrapped("%.1f%% · %s" % [odds, _bundle_summary(prize["bundle"])], 13, HakiUI.INK_SOFT)
		grid.add_child(lbl)
	content.add_child(odds_paper)


func _shake_jar() -> void:
	var prize := GameState.shake_jar()
	if prize.is_empty():
		UIKit.toast(self, "Bạn đã dùng lượt miễn phí và hết vé lắc hũ.")
		return
	var is_pity := int(prize.get("weight", -1)) == 0
	_jar_result_text = ("BẢO HIỂM · " if is_pity else "NHẬN ĐƯỢC · ") + _bundle_summary(prize.get("bundle", {}))
	_build()


func _buy_jar_ticket() -> void:
	if not GameState.buy_jar_ticket():
		UIKit.toast(self, "Không mua được vé: cần xu và còn lượt mua trong ngày.")
		return
	_build()


func _congrats_entries(reward: Dictionary) -> Array:
	var entries: Array = []
	if int(reward.get("coins", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 84, HakiUI.number(int(reward["coins"]))), "name": "Xu"})
	if int(reward.get("beri", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 84, HakiUI.number(int(reward["beri"]))), "name": "Beri"})
	for item_id in reward.get("items", {}):
		var id := String(item_id)
		entries.append({"icon": HakiUI.game_item(id, 84, "x%d" % int(reward["items"][item_id])), "name": String(GameData.ITEMS.get(id, {}).get("name", id))})
	if int(reward.get("choice_shards", 0)) > 0:
		entries.append({"icon": HakiUI.game_item("sp_choice_shards", 84, "x%d" % int(reward["choice_shards"])), "name": "Mảnh SP chỉ định"})
	return entries


func _bundle_summary(bundle: Dictionary) -> String:
	var parts: Array[String] = []
	if int(bundle.get("coins", 0)) > 0:
		parts.append("%d xu" % int(bundle["coins"]))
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
