extends Control
## Đấu Trường Hải Tặc (Coliseum / Arena): leo hạng 6v6, thưởng ngày theo bậc và mốc kỷ lục.

const ARENA_DATA := preload("res://scripts/data/arena_data.gd")


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var resources := [
		HakiUI.item_counter("event_badge", 104.0),
		HakiUI.coin_counter(),
		HakiUI.beri_counter(),
	]
	var content := HakiUI.titled_screen(self, "ĐẤU TRƯỜNG", resources, func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	content.add_child(root)

	root.add_child(_build_status_header())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	var left_panel := HakiUI.panel("wood_panel")
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.55
	body.add_child(left_panel)
	left_panel.add_child(_build_opponents_column())

	var right_panel := HakiUI.panel("wood_panel")
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.95
	body.add_child(right_panel)
	right_panel.add_child(_build_milestones_column())


func _build_status_header() -> Control:
	var bar := HakiUI.inset(10.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	bar.add_child(row)

	var tier: Dictionary = ARENA_DATA.tier_for_rank(GameState.arena_rank)
	var rank_col := VBoxContainer.new()
	rank_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_col.add_theme_constant_override("separation", 2)
	rank_col.add_child(HakiUI.text("HẠNG HIỆN TẠI: #%d · %s" % [GameState.arena_rank, String(tier["name"]).to_upper()], 19, tier["color"]))
	rank_col.add_child(HakiUI.text("Kỷ lục cao nhất: #%d · Lực chiến đội: %s · Lượt hôm nay: %d/%d (thua không mất lượt)" % [
		GameState.arena_best_rank,
		HakiUI.number(GameState.calcTeamCP(GameState.team)),
		GameState.arena_attempts_left(),
		ARENA_DATA.DAILY_ATTEMPTS,
	], 13, HakiUI.MUTED))
	row.add_child(rank_col)

	var can_daily := GameState.can_claim_arena_daily()
	var daily_btn := HakiUI.button("QUÀ NGÀY" if can_daily else "ĐÃ NHẬN NGÀY", "orange" if can_daily else "grey", Vector2(168, 44), 14)
	daily_btn.disabled = not can_daily
	daily_btn.pressed.connect(_on_claim_daily)
	row.add_child(daily_btn)

	var refresh_btn := HakiUI.button("ĐỔI ĐỐI THỦ", "blue", Vector2(150, 44), 14)
	refresh_btn.pressed.connect(func():
		GameState.refresh_arena_opponents()
		_build()
	)
	row.add_child(refresh_btn)
	return bar


func _build_opponents_column() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.add_child(HakiUI.text("ĐỐI THỦ KHIÊU CHIẾN (THẮNG ĐỂ CHIẾM HẠNG)", 17, HakiUI.GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	var my_cp := GameState.calcTeamCP(GameState.team)
	for opp in GameState.arena_opponents():
		var opp_cp := GameState.arena_opponent_cp(opp)
		var card := HakiUI.panel("parchment")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		var opp_tier: Dictionary = opp["tier"]
		info.add_child(HakiUI.text("%s · %s" % [String(opp["name"]), String(opp_tier["name"])], 16, HakiUI.INK))
		var cp_note := "Lực chiến: %s" % HakiUI.number(opp_cp)
		if opp_cp > int(my_cp * 1.15):
			cp_note += " (Mạnh hơn)"
		elif opp_cp < int(my_cp * 0.90):
			cp_note += " (Dễ thắng)"
		info.add_child(HakiUI.text(cp_note, 13, HakiUI.INK_SOFT))
		info.add_child(HakiUI.enemy_row(opp["enemies"], 48.0))
		row.add_child(info)

		var right := VBoxContainer.new()
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		right.add_theme_constant_override("separation", 6)
		right.add_child(HakiUI.reward_row(opp["reward"], 42.0))
		var fight_btn := HakiUI.button("KHIÊU CHIẾN", "red" if GameState.arena_attempts_left() > 0 else "grey", Vector2(148, 42), 14)
		fight_btn.disabled = GameState.arena_attempts_left() <= 0
		fight_btn.pressed.connect(_on_challenge.bind(opp))
		right.add_child(fight_btn)
		row.add_child(right)

		list.add_child(card)
	return col


func _build_milestones_column() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.add_child(HakiUI.text("MỐC KỶ LỤC HẠNG CAO NHẤT", 17, HakiUI.GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for m in ARENA_DATA.BEST_RANK_MILESTONES:
		var target_rank := int(m["rank"])
		var claimed := bool(GameState.arena_milestones_claimed.get(str(target_rank), false))
		var ready := GameState.can_claim_arena_milestone(target_rank)
		var card := HakiUI.inset(8.0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		info.add_child(HakiUI.text(String(m["label"]), 14, HakiUI.GREEN if claimed else HakiUI.CREAM))
		info.add_child(HakiUI.reward_row(m["reward"], 38.0))
		row.add_child(info)

		var btn := HakiUI.button("ĐÃ NHẬN" if claimed else ("NHẬN" if ready else "#%d" % target_rank), "orange" if ready else "grey", Vector2(92, 40), 13)
		btn.disabled = not ready
		btn.pressed.connect(_on_claim_milestone.bind(target_rank))
		row.add_child(btn)
		list.add_child(card)
	return col


func _on_challenge(opp: Dictionary) -> void:
	if not GameState.begin_arena_battle(opp):
		UIKit.toast(self, "Đã hết lượt khiêu chiến Đấu Trường hôm nay!")
		return
	SceneManager.change_scene(GameData.SCENE_BATTLE)


func _on_claim_daily() -> void:
	var reward := GameState.claim_arena_daily()
	if reward.is_empty():
		return
	HakiUI.congrats(self, _reward_entries(reward), _build, "QUÀ HẠNG ĐẤU TRƯỜNG")


func _on_claim_milestone(rank: int) -> void:
	var reward := GameState.claim_arena_milestone(rank)
	if reward.is_empty():
		return
	HakiUI.congrats(self, _reward_entries(reward), _build, "KỶ LỤC ĐẤU TRƯỜNG")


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
