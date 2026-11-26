extends Control
const GEM_ICON_SCRIPT := preload("res://scripts/ui/gem_icon.gd")
## Character profile demo: fixed star bonuses, team assignment, and four gear slots.

const GOLD := Color("ffd36a")
const PAGE_NAMES := ["INFO", "KỸ NĂNG", "NÂNG SAO", "CƯỜNG HÓA", "ĐỘT PHÁ"]
var character_id: String
var cp_label: Label
var skill_profiles: Dictionary = {}
var _active_page: int = 0
var _page_content: VBoxContainer
var _page_tabs: Array[Button] = []
var _level_label: Label


func _ready() -> void:
	character_id = GameState.selected_character
	var parsed_profiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_skills_v2.json"))
	if parsed_profiles is Dictionary:
		skill_profiles = parsed_profiles
	if not GameState.owned.has(character_id):
		character_id = GameData.STARTER_TEAM[0]
		GameState.selected_character = character_id
	else:
		GameState.selected_character = character_id
	_ensure_power_change_popup()
	UIKit.add_background(self, 0.42)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 16
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	root.add_child(_header())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)
	body.add_child(_portrait_panel())
	body.add_child(_page_panel())
	_refresh_page()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for index in range(PAGE_NAMES.size()):
		var tab := _tab_button(PAGE_NAMES[index], index == _active_page)
		tab.pressed.connect(_set_page.bind(index))
		_page_tabs.append(tab)
		row.add_child(tab)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(CoinBar.new())
	var close := _close_button()
	close.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_ROSTER))
	row.add_child(close)
	return row


func _page_panel() -> Control:
	var panel := _wood_panel(Color("3a2719"), Color("c3944d"))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_page_content = VBoxContainer.new()
	_page_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_page_content)
	return panel


func _set_page(index: int) -> void:
	_active_page = index
	for tab_index in range(_page_tabs.size()):
		_page_tabs[tab_index].add_theme_stylebox_override("normal", _tab_style(tab_index == _active_page))
	_refresh_page()


func _refresh_page() -> void:
	for child in _page_content.get_children():
		_page_content.remove_child(child)
		child.queue_free()
	match _active_page:
		0:
			_page_content.add_child(_stats_panel())
		1:
			_page_content.add_child(_skill_panel())
		2:
			_page_content.add_child(_star_panel())
		3:
			_page_content.add_child(_level_panel())
			_page_content.add_child(_equipment_panel())
			_page_content.add_child(_treasure_panel())
			_page_content.add_child(_gem_panel())
			_page_content.add_child(_awakening_panel())
		4:
			_page_content.add_child(_breakthrough_panel())
			_page_content.add_child(_talent_panel())
		_:
			_page_content.add_child(_stats_panel())


func _breakthrough_panel() -> Control:
	var panel := _wood_panel(Color("2c2118"), Color("d0a94f"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var stage := GameState.breakthrough_level(character_id)
	var stage_data: Dictionary = GameData.BREAKTHROUGH_STAGES[stage]
	col.add_child(UIKit.label("ĐỘT PHÁ NHÂN VẬT", 22, GOLD))
	col.add_child(UIKit.label("Bậc hiện tại: %s" % String(stage_data["label"]), 18, Color("fff0d6")))
	col.add_child(UIKit.label("Mỗi bậc tăng 3% HP, ATK, MAG và DEF. Đột phá mở bậc đá thiên phú cao hơn.", 13, UIKit.MUTED_COLOR))
	if stage >= GameData.BREAKTHROUGH_STAGES.size() - 1:
		col.add_child(UIKit.label("Đã đạt bậc tối đa.", 16, Color("9de0b0")))
		return panel
	var next_label := String(GameData.BREAKTHROUGH_STAGES[stage + 1]["label"])
	var stone_id := GameState.breakthrough_stone_id_for_next(character_id)
	var stone_cost := GameState.breakthrough_stone_cost(character_id)
	var cost := GameState.breakthrough_cost(character_id)
	col.add_child(UIKit.label("Bậc kế tiếp: %s" % next_label, 16, Color("9de0b0")))
	col.add_child(UIKit.label("Cần %s ×%d (đang có %d) và %d Beri." % [String(GameData.ITEMS.get(stone_id, {}).get("name", stone_id)), stone_cost, int(GameState.items.get(stone_id, 0)), cost], 14, Color("e7cf9f")))
	var button := _gold_button("ĐỘT PHÁ", Vector2(200, 44))
	button.disabled = int(GameState.items.get(stone_id, 0)) < stone_cost or GameState.beri < cost
	button.pressed.connect(func():
		if GameState.advance_breakthrough(character_id):
			_refresh_page()
			_refresh_character_header()
		else:
			UIKit.toast(self, "Thiếu đá đột phá hoặc Beri.")
	)
	col.add_child(button)
	return panel


func _talent_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("8f6cb8"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	panel.add_child(col)
	var stage := GameState.breakthrough_level(character_id)
	var unlocked := GameState.player_level >= GameData.CHARACTER_TALENT_UNLOCK_LEVEL or stage >= 2
	col.add_child(UIKit.label("THIÊN PHÚ", 18, Color("754414")))
	col.add_child(UIKit.label("Đá thường cộng HP/ATK/MAG/DEF; đá hiếm cộng chỉ số chiến đấu đặc biệt.", 12, Color("755d42")))
	if not unlocked:
		col.add_child(UIKit.label("Mở ở cấp Thuyền trưởng %d hoặc đột phá Lục +2." % GameData.CHARACTER_TALENT_UNLOCK_LEVEL, 12, Color("a14f3c")))
	for kind in ["basic", "special"]:
		var stone_id := GameState.talent_stone_id(character_id, kind)
		var level := GameState.talent_level(character_id, kind)
		var cost := GameState.talent_upgrade_cost(character_id, kind)
		var stone_cost := level + 1
		var title := "Thiên phú đặc biệt" if kind == "special" else "Thiên phú cơ bản"
		col.add_child(UIKit.label("%s · Cấp %d/%d · %s ×%d/%d · %d Beri" % [title, level, GameData.TALENT_MAX_LEVEL, String(GameData.ITEMS.get(stone_id, {}).get("name", stone_id)), int(GameState.items.get(stone_id, 0)), stone_cost, cost], 12, Color("5e4b35")))
		var button := _gold_button("NÂNG " + title.to_upper(), Vector2(205, 36))
		button.disabled = not unlocked or cost <= 0 or int(GameState.items.get(stone_id, 0)) < stone_cost or GameState.beri < cost
		button.pressed.connect(func():
			if GameState.upgrade_talent(character_id, kind):
				_refresh_page()
				_refresh_character_header()
		)
		col.add_child(button)
	return panel


func _awakening_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("c99c55"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(UIKit.label("THỨC TỈNH VŨ KHÍ", 18, Color("754414")))
	var equipped: Dictionary = GameState.equipment.get(character_id, {})
	var weapon_id := ""
	for slot in equipped:
		var candidate := String(equipped[slot])
		if GameData.EQUIPMENT.has(candidate) and String(GameData.EQUIPMENT[candidate].get("slot", "")) == "Vũ khí":
			weapon_id = candidate
			break
	if weapon_id == "":
		col.add_child(UIKit.label("Hãy lắp vũ khí cho nhân vật trước.", 13, Color("755d42")))
		return panel
	var level := GameState.weapon_awakening_level(weapon_id)
	var cost := 1000 * (level + 1) if level < GameData.WEAPON_AWAKENING_MAX_LEVEL else 0
	col.add_child(UIKit.label("%s · Thức tỉnh %d/%d · Đá: %d · %d Beri" % [String(GameData.EQUIPMENT[weapon_id].get("name", weapon_id)), level, GameData.WEAPON_AWAKENING_MAX_LEVEL, int(GameState.items.get("weapon_awakening_stone", 0)), cost], 13, Color("5e4b35")))
	col.add_child(UIKit.label("Mỗi cấp tăng 4% chỉ số món vũ khí.", 11, Color("755d42")))
	var button := _gold_button("THỨC TỈNH", Vector2(190, 38))
	button.disabled = cost <= 0 or int(GameState.items.get("weapon_awakening_stone", 0)) <= 0 or GameState.beri < cost
	button.pressed.connect(func():
		if GameState.awaken_weapon(weapon_id):
			_refresh_page()
			_refresh_character_header()
	)
	col.add_child(button)
	return panel


func _portrait_panel() -> Control:
	var panel := _wood_panel(Color("332114"), UIKit.tier_color(GameData.char_tier(character_id)))
	panel.custom_minimum_size = Vector2(300, 0)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	col.add_child(UIKit.tier_badge(GameData.char_tier(character_id), 18))
	col.add_child(UIKit.character_view(character_id, 286.0, Vector2(260, 326)))
	col.add_child(UIKit.label(GameData.char_name(character_id), 25, Color("fff0d6"), HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label(String(GameData.CHARACTERS[character_id]["role"]), 12, Color("d6bd93"), HORIZONTAL_ALIGNMENT_CENTER))
	_level_label = UIKit.label("CẤP %d   ·   ★ %d" % [GameState.level_of(character_id), GameState.stars_of(character_id)], 13, Color("e7cf9f"), HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_level_label)
	cp_label = UIKit.label("⚔ CHIẾN LỰC  %s" % _number(GameState.calcCharacterCP(character_id)), 18, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(cp_label)
	return panel


func _open_equipment() -> void:
	if not GameState.is_feature_unlocked("equipment"):
		UIKit.toast(self, "Trang bị mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("equipment"))
		return
	GameState.selected_character = character_id
	SceneManager.change_scene(GameData.SCENE_EQUIPMENT)


func _stats_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("ae7d3d"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)
	col.add_child(_info_label("THUỘC TÍNH", 20, Color("d28a22")))
	col.add_child(_info_label("⚔ CHIẾN LỰC  %s" % _number(GameState.calcCharacterCP(character_id)), 17, Color("d28a22")))
	var base: Dictionary = GameData.BASE_STATS[character_id]
	var bonus: Dictionary = GameState.character_flat_bonus(character_id)
	var stars := GameState.stars_of(character_id)
	var source_bonus: Dictionary = GameData.star_bonus(stars)
	var percent_bonus: Dictionary = GameState.character_percent_bonus(character_id)
	var support_bonus: Dictionary = GameState.support_team_bonus() if GameState.team.has(character_id) else {"hp": 0, "atk": 0, "mag": 0, "def": 0}
	var gear_pet_bonus: Dictionary = {}
	for stat in ["hp", "atk", "mag", "def"]:
		var level_bonus: int = int(GameData.CHARACTER_LEVEL_STAT_PER_STEP.get(stat, 0)) * maxi(0, GameState.level_of(character_id) - 1)
		gear_pet_bonus[stat] = int(bonus[stat]) - int(source_bonus[stat]) - level_bonus
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for stat in ["hp", "atk", "mag", "def"]:
		var col_stat := VBoxContainer.new()
		col_stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_stat.add_child(_info_label(_stat_name(stat), 13, Color("a4783d"), HORIZONTAL_ALIGNMENT_CENTER))
		var after_percent: int = int(round((float(base[stat]) + float(bonus[stat])) * (1.0 + float(percent_bonus[stat]))))
		var final_value: int = after_percent + int(support_bonus[stat])
		col_stat.add_child(_info_label(_fmt(final_value), 17, Color("35586b"), HORIZONTAL_ALIGNMENT_CENTER))
		col_stat.add_child(_info_label("+%d cố định · +%.1f%%" % [int(gear_pet_bonus[stat]), float(percent_bonus[stat]) * 100.0], 10, Color("32a45e"), HORIZONTAL_ALIGNMENT_CENTER))
		if int(support_bonus[stat]) > 0:
			col_stat.add_child(_info_label("+%d đội cổ vũ" % int(support_bonus[stat]), 10, Color("9a68cf"), HORIZONTAL_ALIGNMENT_CENTER))
		row.add_child(col_stat)
	col.add_child(row)
	var secondary: Dictionary = GameData.SECONDARY_STATS[character_id]
	var secondary_bonus: Dictionary = GameState.character_secondary_flat_bonus(character_id)
	var secondary_percent: Dictionary = GameState.character_percent_bonus(character_id)
	var total_crit: float = (float(secondary["crit"]) * (1.0 + float(secondary_percent["crit"]))) + float(secondary_bonus["crit"])
	var total_crit_dmg: float = (float(secondary["crit_dmg"]) * (1.0 + float(secondary_percent["crit_dmg"]))) + float(secondary_bonus["crit_dmg"])
	var total_spd: int = int(round(float(secondary["spd"]) + float(secondary_bonus["spd"])))
	var total_accuracy: float = float(secondary["accuracy"]) + float(secondary_bonus["accuracy"])
	var total_evasion: float = float(secondary["evasion"]) + float(secondary_bonus["evasion"])
	var total_effect_res: float = float(secondary["effect_res"]) + float(secondary_bonus["effect_res"])
	var secondary_label := _info_label("Tốc độ %d   ·   Crit %.1f%% / %.1f%%   ·   Chính xác %.0f%%   ·   Né %.0f%%   ·   Kháng hiệu ứng %.0f%%" % [total_spd, total_crit * 100.0, total_crit_dmg * 100.0, total_accuracy * 100.0, total_evasion * 100.0, total_effect_res * 100.0], 13, Color("80613c"), HORIZONTAL_ALIGNMENT_CENTER)
	secondary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(secondary_label)
	var skill_names: Array = GameData.SKILL_NAMES.get(character_id, [])
	if not skill_names.is_empty():
		var skill_label := _info_label("Chiêu thức: %s" % " · ".join(skill_names), 13, Color("80613c"))
		skill_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(skill_label)
	return panel


func _info_label(text: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := UIKit.label(text, size, color, align)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_outline_color", Color("49351f"))
	return label


func _star_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("bd8d3b"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var current: int = GameState.stars_of(character_id)
	col.add_child(UIKit.label("THĂNG SAO · %d/%d" % [current, GameData.MAX_STARS], 20, Color("8a5a20")))
	col.add_child(UIKit.label("Dùng bản sao của nhân vật để tăng cấp sao và chỉ số cố định.", 12, Color("755d42")))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	for label_text in ["Sao", "HP", "ATK", "MAG", "DEF"]:
		grid.add_child(UIKit.label(label_text, 12, Color("d3c7ae"), HORIZONTAL_ALIGNMENT_CENTER))
	for star in range(1, GameData.MAX_STARS + 1):
		var values: Dictionary = GameData.star_bonus(star)
		var tint: Color = Color("9a641d") if star == current else Color("755d42")
		grid.add_child(UIKit.label("%d★" % star, 13, tint, HORIZONTAL_ALIGNMENT_CENTER))
		for stat in ["hp", "atk", "mag", "def"]:
			grid.add_child(UIKit.label("+%s" % _fmt(int(values[stat])), 12, tint, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(grid)
	var next_star: int = current + 1
	var next_cost: int = int(GameData.STAR_COPY_COST.get(next_star, 0))
	col.add_child(UIKit.label("Bản sao hiện có: %d" % GameState.copies_of(character_id), 14, Color("63472b")))
	var upgrade_text := "TỐI ĐA 15 SAO" if current >= GameData.MAX_STARS else "NÂNG LÊN %d SAO · %d bản sao" % [next_star, next_cost]
	var upgrade := _gold_button(upgrade_text, Vector2(300, 42))
	upgrade.disabled = current >= GameData.MAX_STARS
	if current < GameData.MAX_STARS and GameState.copies_of(character_id) < next_cost:
		upgrade.disabled = true
	upgrade.pressed.connect(_upgrade_star)
	col.add_child(upgrade)
	return panel


func _upgrade_star() -> void:
	var old_stars: int = GameState.stars_of(character_id)
	if old_stars >= GameData.MAX_STARS:
		UIKit.toast(self, "Nhân vật đã đạt tối đa 15 sao.")
		return
	if not GameState.raise_character_star(character_id):
		var cost: int = int(GameData.STAR_COPY_COST.get(old_stars + 1, 0))
		UIKit.toast(self, "Chưa đủ bản sao của %s · cần %d." % [GameData.char_name(character_id), cost])
		return
	await _show_star_up_transition(old_stars, GameState.stars_of(character_id))
	_refresh_character_header()
	_refresh_page()


func _show_star_up_transition(old_stars: int, new_stars: int) -> void:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 100
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.08, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 18)
	center.add_child(stack)
	var title := UIKit.label("THỨC TỈNH SỨC MẠNH", 34, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	stack.add_child(title)
	var stars_label := UIKit.label("★ %d  →  ★ %d" % [old_stars, new_stars], 48, Color("fff1a8"), HORIZONTAL_ALIGNMENT_CENTER)
	stack.add_child(stars_label)
	var continue_button := UIKit.button("TIẾP TỤC", Color("9b7028"), 20, Vector2(260, 58))
	continue_button.disabled = true
	
	stack.add_child(continue_button)
	var tween := create_tween()
	tween.tween_property(dim, "color:a", 0.86, 0.25)
	stars_label.scale = Vector2(0.65, 0.65)
	tween.parallel().tween_property(stars_label, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.8).timeout
	continue_button.disabled = false
	await continue_button.pressed
	overlay.queue_free()


func _level_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("82a5bd"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var level: int = GameState.level_of(character_id)
	col.add_child(UIKit.label("CẤP NHÂN VẬT · %d / %d" % [level, GameData.MAX_CHARACTER_LEVEL], 18, Color("754414")))
	col.add_child(UIKit.label("Mỗi cấp tăng chỉ số cơ bản và cập nhật chiến lực.", 12, Color("755d42")))
	var cost: int = GameState.level_up_cost(character_id)
	var button := _gold_button("NÂNG CẤP · %d Beri" % cost if level < GameData.MAX_CHARACTER_LEVEL else "ĐÃ ĐẠT CẤP TỐI ĐA", Vector2(230, 40))
	button.disabled = level >= GameData.MAX_CHARACTER_LEVEL or GameState.beri < cost
	button.pressed.connect(_level_up)
	col.add_child(button)
	return panel


func _level_up() -> void:
	_ensure_power_change_popup()
	if not GameState.level_up_character(character_id):
		UIKit.toast(self, "Không đủ Beri hoặc nhân vật đã đạt cấp tối đa.")
		return
	_refresh_character_header()
	_refresh_page()
	UIKit.toast(self, "%s đã lên cấp %d." % [GameData.char_name(character_id), GameState.level_of(character_id)])


func _ensure_power_change_popup() -> void:
	if get_tree().root.get_node_or_null("PowerChangePopup") != null:
		return
	var popup_script := load("res://scripts/autoload/power_change_popup.gd") as Script
	if popup_script == null:
		push_error("Không tải được popup lực chiến.")
		return
	var popup := popup_script.new() as CanvasLayer
	if popup == null:
		push_error("Script popup lực chiến không tạo được CanvasLayer.")
		return
	popup.name = "PowerChangePopup"
	get_tree().root.add_child(popup)


func _equipment_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("ae7d3d"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	col.add_child(UIKit.label("TRANG BỊ", 18, Color("754414")))
	var equipped: Dictionary = GameState.equipment.get(character_id, {})
	for slot in GameData.EQUIPMENT_SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var slot_label := UIKit.label(slot, 13, Color("755d42"))
		slot_label.custom_minimum_size.x = 88
		row.add_child(slot_label)
		var options: Array = [""]
		var select := OptionButton.new()
		select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		select.add_item("Trống · chọn vật phẩm")
		select.set_item_metadata(0, "")
		select.select(0)
		for item_id in GameData.equipment_ids_for_slot(slot):
			if GameState.equipment_count(item_id) <= 0:
				continue
			options.append(item_id)
			var item: Dictionary = GameData.EQUIPMENT[item_id]
			var rarity := String(GameData.EQUIPMENT_RARITY_NAMES.get(String(item.get("rarity", "legacy")), ""))
			var set_name := GameData.equipment_set_name(item)
			var set_suffix := " · " + set_name if set_name != "" else ""
			select.add_item("%s +%d · %s%s · túi %d · %s" % [item["name"], GameState.equipment_enhancement_level(String(item_id)), rarity, set_suffix, GameState.equipment_count(item_id), _gear_summary(GameState.equipment_effective_stats(String(item_id)))])
			select.set_item_metadata(select.item_count - 1, item_id)
		var selected_id: String = String(equipped.get(slot, ""))
		for i in range(select.item_count):
			if String(select.get_item_metadata(i)) == selected_id:
				select.select(i)
				break
		select.item_selected.connect(_on_equipment_selected.bind(character_id, slot, options))
		row.add_child(select)
		col.add_child(row)
	var set_counts: Dictionary = GameState.character_equipment_set_counts(character_id)
	for set_id in set_counts:
		var set_data: Dictionary = GameData.EQUIPMENT_SETS.get(set_id, {})
		var set_count := int(set_counts[set_id])
		col.add_child(UIKit.label("Bộ %s · %d món" % [String(set_data.get("name", set_id)), set_count], 12, Color("755d42")))
	return panel


func _treasure_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("c99c55"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(UIKit.label("BẢO VẬT", 18, Color("754414")))
	var equipped: Dictionary = GameState.treasures.get(character_id, {})
	for slot in GameData.TREASURE_SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var slot_label := UIKit.label(slot, 13, Color("755d42"))
		slot_label.custom_minimum_size.x = 88
		row.add_child(slot_label)
		var select := OptionButton.new()
		select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		select.add_item("Trống · chọn bảo vật")
		select.set_item_metadata(0, "")
		for treasure_id in GameData.TREASURES:
			var treasure: Dictionary = GameData.TREASURES[treasure_id]
			select.add_item("%s · %s" % [treasure["name"], _gear_summary(treasure["stats"])])
			select.set_item_metadata(select.item_count - 1, treasure_id)
		var selected: String = String(equipped.get(slot, ""))
		for index in range(select.item_count):
			if String(select.get_item_metadata(index)) == selected:
				select.select(index)
				break
		select.item_selected.connect(_on_treasure_selected.bind(character_id, slot, select))
		row.add_child(select)
		col.add_child(row)
	return panel


func _gem_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("55bca4"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	panel.add_child(col)
	col.add_child(UIKit.label("TÚI NGỌC · 10 CẤP · 2 NHÓM CHỈ SỐ", 18, Color("3d806e")))
	var description := UIKit.label("Pha lê: cộng cố định. Lục giác: cộng theo phần trăm. Ghép 3 viên cùng loại/cấp thành 1 viên cấp kế tiếp. Ngọc được lắp trong ô của trang bị.", 11, Color("755d42"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(description)
	var go_equipment := _gold_button("ĐẾN TRANG BỊ ĐỂ GẮN NGỌC", Vector2(270, 38))
	go_equipment.disabled = not GameState.team.has(character_id)
	go_equipment.pressed.connect(func():
		GameState.selected_character = character_id
		SceneManager.change_scene(GameData.SCENE_EQUIPMENT)
	)
	col.add_child(go_equipment)
	if not GameState.team.has(character_id):
		col.add_child(UIKit.label("Chỉ nhân vật đang thuộc đội chính xuất hiện trong màn Trang bị.", 11, Color("a14f3c")))
	for group_mode in ["flat", "percent"]:
		var group_name := "NGỌC PHA LÊ · CHỈ SỐ CỐ ĐỊNH" if group_mode == "flat" else "NGỌC LỤC GIÁC · CHỈ SỐ THEO %"
		col.add_child(UIKit.label(group_name, 14, Color("ffe08a") if group_mode == "flat" else Color("a9d4ff")))
		for gem_type in GameData.GEMS:
			var data: Dictionary = GameData.GEMS[gem_type]
			if String(data["mode"]) != group_mode:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var tint := Color("#" + String(data["color"]))
			row.add_child(GEM_ICON_SCRIPT.make(String(gem_type), 1, Vector2(42, 42)))
			var name_label := UIKit.label("%s %s" % [String(data["shape"]), String(data["name"])], 12, tint.lightened(0.45) if tint.get_luminance() < 0.35 else tint)
			name_label.custom_minimum_size.x = 190
			row.add_child(name_label)
			var strength := UIKit.label(_gem_strength_text(data), 9, Color("755d42"))
			strength.custom_minimum_size.x = 116
			row.add_child(strength)
			var inventory_texts: Array[String] = []
			for level in range(1, GameData.GEM_LEVELS + 1):
				var amount := GameState.gem_count(String(gem_type), level)
				if amount > 0: inventory_texts.append("%d×%d" % [level, amount])
			var inventory := UIKit.label("Túi: " + (" · ".join(inventory_texts) if not inventory_texts.is_empty() else "trống"), 10, Color("5f674e"))
			inventory.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(inventory)
			var low_level := 0
			for level in range(1, GameData.GEM_LEVELS):
				if GameState.gem_count(gem_type, level) >= 3:
					low_level = level
					break
			var combine_text := "Ghép ×3 → %d" % (low_level + 1) if low_level > 0 else "Thiếu ngọc"
			var combine := UIKit.button(combine_text, Color("357f70"), 11, Vector2(116, 36))
			combine.disabled = low_level == 0
			combine.pressed.connect(_combine_gem.bind(gem_type, low_level))
			row.add_child(combine)
			col.add_child(row)
	return panel


func _on_treasure_selected(index: int, id: String, slot: String, select: OptionButton) -> void:
	var treasure_id: String = String(select.get_item_metadata(index))
	if GameState.equip_treasure(id, slot, treasure_id):
		_refresh_character_header()
		_refresh_page()


func _on_gem_selected(index: int, id: String, gem_type: String, select: OptionButton) -> void:
	var level: int = int(select.get_item_metadata(index))
	if GameState.equip_gem(id, gem_type, level):
		_refresh_character_header()
		_refresh_page()
	else:
		UIKit.toast(self, "Không có viên ngọc đó trong túi.")


func _combine_gem(gem_type: String, level: int) -> void:
	if GameState.combine_gems(gem_type, level):
		_refresh_page()
	else:
		UIKit.toast(self, "Cần 3 viên %s cấp %d." % [GameData.GEMS[gem_type]["name"], level])


func _skill_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("8a69a8"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	col.add_child(UIKit.label("KỸ NĂNG", 20, Color("754414")))
	var profile: Dictionary = skill_profiles.get(character_id, {})
	var labels := {"passive": "Nội tại", "basic": "Đánh thường", "s1": "Kỹ năng 1", "s2": "Kỹ năng 2", "ult": "Tuyệt kỹ"}
	for key in ["passive", "basic", "s1", "s2", "ult"]:
		var item: Dictionary = profile.get(key, {})
		if item.is_empty():
			continue
		col.add_child(UIKit.label("%s · %s" % [labels[key], String(item.get("title", ""))], 15, Color("8a5a20")))
		var body_text := UIKit.label(String(item.get("description", "")), 13, Color("332316"))
		body_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(body_text)
	return panel


func _on_equipment_selected(index: int, id: String, slot: String, options: Array) -> void:
	if index < 0 or index >= options.size():
		return
	var item_id: String = String(options[index])
	if GameState.equip_item(id, slot, item_id):
		_refresh_character_header()
		_refresh_page()


func _refresh_character_header() -> void:
	if cp_label != null:
		cp_label.text = "⚔ CHIẾN LỰC  %s" % _number(GameState.calcCharacterCP(character_id))
	if _level_label != null:
		_level_label.text = "CẤP %d   ·   ★ %d" % [GameState.level_of(character_id), GameState.stars_of(character_id)]


func _wood_panel(bg: Color, border: Color) -> PanelContainer:
	var panel := UIKit.panel(bg, 10, border, 2)
	panel.add_theme_stylebox_override("panel", UIKit.style(bg, 10, border, 2, 8.0))
	return panel


func _gold_button(text: String, size: Vector2) -> Button:
	var button := UIKit.button(text, Color("916127"), 13, size)
	button.add_theme_stylebox_override("normal", UIKit.style(Color("a87935"), 7, Color("e7c172"), 2, 4.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("be914b"), 7, Color("ffebac"), 2, 4.0))
	button.add_theme_color_override("font_color", Color("fff2d2"))
	return button


func _tab_button(text: String, active: bool) -> Button:
	var button := UIKit.button(text, Color("57341f"), 12, Vector2(118, 42))
	button.add_theme_stylebox_override("normal", _tab_style(active))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("176caa").lightened(0.12) if active else Color("68452c"), 7, Color("80d8ff") if active else Color("d4a75e"), 2, 4.0))
	return button


func _tab_style(active: bool) -> StyleBoxFlat:
	var fill := Color("176caa") if active else Color("57341f")
	var rim := Color("80d8ff") if active else Color("b5844a")
	return UIKit.style(fill, 7, rim, 2, 4.0)


func _close_button() -> Button:
	var button := UIKit.button("×", Color("ad202b"), 25, Vector2(42, 40))
	button.add_theme_stylebox_override("normal", UIKit.style(Color("b6202a"), 20, Color("ffd4a3"), 3, 0.0))
	button.add_theme_stylebox_override("hover", UIKit.style(Color("e54942"), 20, Color.WHITE, 3, 0.0))
	return button


func _number(value: int) -> String:
	var raw := str(value)
	var output := ""
	for index in range(raw.length()):
		if index > 0 and (raw.length() - index) % 3 == 0:
			output += ","
		output += raw[index]
	return output


func _stat_name(stat: String) -> String:
	return {"hp": "HP", "atk": "ATK", "mag": "MAG", "def": "DEF"}.get(stat, stat.to_upper())


func _fmt(value: int) -> String:
	return str(value)


func _gear_summary(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in ["hp", "atk", "mag", "def"]:
		if int(stats.get(stat, 0)) > 0:
			parts.append("%s +%s" % [_stat_name(stat), _fmt(int(stats[stat]))])
	return " / ".join(parts)


func _gem_strength_text(gem: Dictionary) -> String:
	var stat: String = String(gem["stat"]).to_upper()
	if stat in ["CRIT", "CRIT_DMG"]:
		if String(gem["mode"]) == "flat":
			return "+%.1f điểm %%/cấp" % (float(gem["per_level"]) * 100.0)
		return "+%.0f%% tương đối/cấp" % (float(gem["per_level"]) * 100.0)
	if String(gem["mode"]) == "flat":
		return "+%d %s/cấp" % [int(gem["per_level"]), stat]
	return "+%.1f%% %s/cấp" % [float(gem["per_level"]) * 100.0, stat]




