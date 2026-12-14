extends Control
## Lộ Trình Thuyền Trưởng: 5 chặng dẫn dắt toàn bộ hệ thống thăng tiến, kèm nút ĐI TỚI và nhận thưởng.

const JOURNEY_DATA := preload("res://scripts/data/journey_data.gd")

var _act: int = -1


func _ready() -> void:
	_act = _default_act()
	_build()


func _default_act() -> int:
	for i in range(JOURNEY_DATA.ACTS.size()):
		for m in JOURNEY_DATA.milestones_in_act(i):
			if GameState.can_claim_journey(m):
				return i
	for i in range(JOURNEY_DATA.ACTS.size()):
		for m in JOURNEY_DATA.milestones_in_act(i):
			if not GameState.is_journey_claimed(String(m["id"])):
				return i
	return 0


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var content := HakiUI.titled_screen(self, "LỘ TRÌNH THUYỀN TRƯỞNG", [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_constant_override("separation", 14)
	content.add_child(body)

	# --- Cột trái: 5 chặng ---
	var left_panel := HakiUI.panel("wood_panel")
	left_panel.custom_minimum_size.x = 290
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left_panel)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_col)

	var total_claimed := 0
	for m in JOURNEY_DATA.MILESTONES:
		if GameState.is_journey_claimed(String(m["id"])):
			total_claimed += 1
	left_col.add_child(HakiUI.text("TIẾN ĐỘ: %d / %d MỐC" % [total_claimed, JOURNEY_DATA.MILESTONES.size()], 14, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	for i in range(JOURNEY_DATA.ACTS.size()):
		var act: Dictionary = JOURNEY_DATA.ACTS[i]
		var list := JOURNEY_DATA.milestones_in_act(i)
		var done := 0
		var claimable := false
		for m in list:
			if GameState.is_journey_claimed(String(m["id"])):
				done += 1
			elif GameState.can_claim_journey(m):
				claimable = true
		var active := i == _act
		var tone := "orange" if active else ("green" if claimable else "blue")
		var badge := " · CÓ QUÀ!" if claimable else " · %d/%d" % [done, list.size()]
		var short_name := String(act["name"]).replace("Chặng ", "C.")
		var btn := HakiUI.button("%s\n%s" % [short_name, "Hoàn thành" if done >= list.size() else badge.trim_prefix(" · ")], tone, Vector2(236, 74), 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if active:
			HakiUI.select_glow(btn)
		btn.pressed.connect(func():
			_act = i
			_build()
		)
		left_col.add_child(btn)

	# --- Cột phải: danh sách mốc trong chặng ---
	var right_panel := HakiUI.panel("wood_panel")
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right_panel)

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 10)
	right_panel.add_child(right_col)

	var cur_act: Dictionary = JOURNEY_DATA.ACTS[_act]
	right_col.add_child(HakiUI.text(String(cur_act["name"]).to_upper(), 20, HakiUI.GOLD))
	right_col.add_child(HakiUI.text(String(cur_act["subtitle"]), 14, HakiUI.MUTED))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_col.add_child(scroll)

	var list_col := VBoxContainer.new()
	list_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_col.add_theme_constant_override("separation", 10)
	scroll.add_child(list_col)

	for m in JOURNEY_DATA.milestones_in_act(_act):
		list_col.add_child(_milestone_card(m))


func _milestone_card(m: Dictionary) -> Control:
	var mid := String(m["id"])
	var target := int(m["target"])
	var current := mini(GameState.journey_metric(String(m["metric"])), target)
	var claimed := GameState.is_journey_claimed(mid)
	var ready := GameState.can_claim_journey(m)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UIKit.style(Color("f3c987"), 8, Color("ffe36e") if ready else Color("7a4a22"), 3 if ready else 2, 10.0, 2))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 4)
	info.add_child(HakiUI.wrapped(String(m["title"]), 16, HakiUI.INK))

	var prog_text := "Đã hoàn thành" if claimed else ("Đạt %s / %s" % [HakiUI.number(current), HakiUI.number(target)])
	var prog_color := Color("1f6b2e") if (claimed or ready) else HakiUI.INK_SOFT
	info.add_child(HakiUI.text(prog_text, 13, prog_color))
	row.add_child(info)

	var reward_row := HakiUI.reward_row(m["reward"], 54)
	reward_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(reward_row)

	var action_btn: Button
	if claimed:
		action_btn = HakiUI.button("ĐÃ NHẬN", "grey", Vector2(122, 44), 14)
		action_btn.disabled = true
	elif ready:
		action_btn = HakiUI.button("NHẬN", "orange", Vector2(122, 44), 15)
		action_btn.pressed.connect(_claim.bind(mid))
	else:
		action_btn = HakiUI.button("ĐI TỚI", "blue", Vector2(122, 44), 15)
		action_btn.pressed.connect(_go_to.bind(String(m["scene"])))
	action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(action_btn)

	return card


func _claim(mid: String) -> void:
	var reward := GameState.claim_journey(mid)
	if reward.is_empty():
		return
	_build()
	HakiUI.congrats(self, _congrats_entries(reward))


func _congrats_entries(reward: Dictionary) -> Array:
	var entries: Array = []
	if int(reward.get("coins", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/coin_vang.png", "orange", 84, HakiUI.number(int(reward["coins"]))), "name": "Xu"})
	if int(reward.get("beri", 0)) > 0:
		entries.append({"icon": HakiUI.item_icon("res://assets/currency/beri_bac.png", "blue", 84, HakiUI.number(int(reward["beri"]))), "name": "Beri"})
	for item_id in reward.get("items", {}):
		var id := String(item_id)
		entries.append({"icon": HakiUI.game_item(id, 84, "x%d" % int(reward["items"][item_id])), "name": String(GameData.ITEMS.get(id, {}).get("name", id))})
	return entries


func _go_to(target: String) -> void:
	match target:
		"activities:campaign":
			GameState.open_activities("campaign")
		"support_formation":
			SceneManager.change_scene(GameData.SCENE_SUPPORT_FORMATION)
		"ship":
			SceneManager.change_scene(GameData.SCENE_SHIP)
		"gacha":
			SceneManager.change_scene(GameData.SCENE_GACHA)
		"tower":
			if not GameState.is_impel_down_unlocked():
				UIKit.toast(self, "Impel Down mở sau khi hạ Boss chương 1 (ải 1-10).")
				return
			SceneManager.change_scene(GameData.SCENE_TOWER)
		"exam":
			if not GameState.is_impel_down_unlocked():
				UIKit.toast(self, "Kỳ thi Hải quân mở sau khi hạ Boss chương 1 (ải 1-10).")
				return
			SceneManager.change_scene(GameData.SCENE_EXAM)
		"bounty":
			SceneManager.change_scene(GameData.SCENE_BOUNTY)
		_:
			SceneManager.change_scene(GameData.SCENE_LOBBY)
