extends Control
const GEM_ICON_SCRIPT := preload("res://scripts/ui/gem_icon.gd")
## Character profile demo: fixed star bonuses, team assignment, and four gear slots.

const GOLD := Color("ffd36a")
const PAGE_NAMES := ["THÔNG TIN", "KỸ NĂNG", "NÂNG SAO", "CƯỜNG HÓA", "ĐỘT PHÁ"]
var character_id: String
var cp_label: Label
var _active_page: int = 0
var _page_content: VBoxContainer
var _page_tabs: Array[Button] = []
var _header_row: HBoxContainer
var _level_label: Label


func _ready() -> void:
	character_id = GameState.selected_character
	if not GameState.owned.has(character_id):
		character_id = GameData.STARTER_TEAM[0]
		GameState.selected_character = character_id
	else:
		GameState.selected_character = character_id
	_ensure_power_change_popup()
	HakiUI.background(self, "menu_wood")
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 0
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
	row.custom_minimum_size.y = 72
	_header_row = row
	_page_tabs.clear()
	row.add_theme_constant_override("separation", 6)
	for index in range(PAGE_NAMES.size()):
		var tab := _tab_button(PAGE_NAMES[index], index == _active_page)
		tab.pressed.connect(_set_page.bind(index))
		_page_tabs.append(tab)
		row.add_child(tab)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(HakiUI.coin_counter())
	row.add_child(HakiUI.beri_counter())
	row.add_child(HakiUI.close_button(func(): SceneManager.change_scene(GameData.SCENE_ROSTER)))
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
	var old := _header_row
	var fresh := _header()
	old.add_sibling(fresh)
	old.get_parent().remove_child(old)
	old.queue_free()
	_refresh_page()


func _refresh_page() -> void:
	for child in _page_content.get_children():
		_page_content.remove_child(child)
		child.queue_free()
	match _active_page:
		0:
			_page_content.add_child(_stats_panel())
			_page_content.add_child(_loadout_panel())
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
	var desc := UIKit.label("Mỗi bậc tăng 3% HP, ATK, MAG và DEF. Đột phá mở bậc đá thiên phú cao hơn.", 13, UIKit.MUTED_COLOR)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc)
	if stage >= GameData.BREAKTHROUGH_STAGES.size() - 1:
		col.add_child(UIKit.label("Đã đạt bậc tối đa.", 16, Color("9de0b0")))
		return panel
	var next_label := String(GameData.BREAKTHROUGH_STAGES[stage + 1]["label"])
	var stone_id := GameState.breakthrough_stone_id_for_next(character_id)
	var stone_cost := GameState.breakthrough_stone_cost(character_id)
	var cost := GameState.breakthrough_cost(character_id)
	col.add_child(UIKit.label("Bậc kế tiếp: %s" % next_label, 16, Color("9de0b0")))
	var cost_lbl := UIKit.label("Cần %s ×%d (đang có %d) và %d Beri." % [String(GameData.ITEMS.get(stone_id, {}).get("name", stone_id)), stone_cost, int(GameState.items.get(stone_id, 0)), cost], 14, Color("e7cf9f"))
	cost_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(cost_lbl)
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
	var t_desc := UIKit.label("Đá thường cộng HP/ATK/MAG/DEF; đá hiếm cộng chỉ số chiến đấu đặc biệt.", 12, Color("755d42"))
	t_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t_desc)
	if not unlocked:
		var lock_lbl := UIKit.label("Mở ở cấp Thuyền trưởng %d hoặc đột phá Lục +2." % GameData.CHARACTER_TALENT_UNLOCK_LEVEL, 12, Color("a14f3c"))
		lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(lock_lbl)
	for kind in ["basic", "special"]:
		var stone_id := GameState.talent_stone_id(character_id, kind)
		var level := GameState.talent_level(character_id, kind)
		var cost := GameState.talent_upgrade_cost(character_id, kind)
		var stone_cost := level + 1
		var title := "Thiên phú đặc biệt" if kind == "special" else "Thiên phú cơ bản"
		var row_lbl := UIKit.label("%s · Cấp %d/%d · %s ×%d/%d · %d Beri" % [title, level, GameData.TALENT_MAX_LEVEL, String(GameData.ITEMS.get(stone_id, {}).get("name", stone_id)), int(GameState.items.get(stone_id, 0)), stone_cost, cost], 12, Color("5e4b35"))
		row_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(row_lbl)
		var button := _gold_button("NÂNG " + title.to_upper(), Vector2(240, 44))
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
	col.add_child(UIKit.label("Mỗi cấp tăng 4% chỉ số món vũ khí.", 12, Color("755d42")))
	var button := _gold_button("THỨC TỈNH", Vector2(190, 44))
	button.disabled = cost <= 0 or int(GameState.items.get("weapon_awakening_stone", 0)) <= 0 or GameState.beri < cost
	button.pressed.connect(func():
		if GameState.awaken_weapon(weapon_id):
			_refresh_page()
			_refresh_character_header()
	)
	col.add_child(button)
	return panel


func _portrait_panel() -> Control:
	var panel := HakiUI.panel("wood_panel")
	panel.custom_minimum_size = Vector2(300, 0)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var plate := HakiUI.picture("res://assets/ui/nameplate.png", Vector2(246, 112))
	col.add_child(plate)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", -2)
	HakiUI.anchor(plate, names, 0.1, 0.3, 0.9, 0.9)
	names.add_child(HakiUI.text(GameData.char_name(character_id), 16, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	names.add_child(HakiUI.text(GameData.char_tier(character_id), 15, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var body := UIKit.character_view(character_id, 250.0, Vector2(246, 280))
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	col.add_child(body)
	_level_label = HakiUI.text("", 16, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_level_label)
	col.add_child(HakiUI.text(String(GameData.CHARACTERS[character_id]["role"]), 14, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var power := HakiUI.power(0, 20)
	power.alignment = BoxContainer.ALIGNMENT_CENTER
	cp_label = power.get_child(1) as Label
	col.add_child(power)
	_refresh_character_header()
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
	col.add_child(HakiUI.text("THUỘC TÍNH", 18, HakiUI.INK))
	var base: Dictionary = GameData.BASE_STATS[character_id]
	var bonus: Dictionary = GameState.character_flat_bonus(character_id)
	var percent: Dictionary = GameState.character_percent_bonus(character_id)
	var support: Dictionary = GameState.team_stat_bonus() if GameState.team.has(character_id) else {}
	var final: Dictionary = GameState.final_stats(character_id)
	for stat in ["hp", "atk", "mag", "def"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		row.add_child(HakiUI.stat_icon(stat, 28))
		var title := HakiUI.text(_stat_name(stat), 16, HakiUI.INK)
		title.custom_minimum_size.x = 50
		row.add_child(title)
		var total := roundi(float(final.get(stat, 0.0)))
		var value := HakiUI.text(HakiUI.number(total), 19, Color("7a2f0c"))
		value.custom_minimum_size.x = 88
		row.add_child(value)
		var parts := ["gốc %s" % HakiUI.number(int(base[stat]))]
		if int(bonus[stat]) != 0:
			parts.append("rèn luyện +%s" % HakiUI.number(int(bonus[stat])))
		if float(percent[stat]) > 0.0:
			parts.append(("+%.1f%%" % (float(percent[stat]) * 100.0)).replace(".", ","))
		if int(support.get(stat, 0)) > 0:
			parts.append("cổ vũ và tàu +%s" % HakiUI.number(int(support[stat])))
		row.add_child(HakiUI.wrapped(" · ".join(parts), 13, HakiUI.INK_SOFT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	col.add_child(grid)
	for entry in [["spd", "Tốc độ"], ["crit", "Bạo kích"], ["crit_dmg", "ST bạo kích"], ["accuracy", "Chính xác"], ["evasion", "Né"], ["effect_res", "Kháng hiệu ứng"]]:
		var stat := String(entry[0])
		var amount := float(final.get(stat, 0.0))
		var shown := str(roundi(amount)) if stat == "spd" else ("%.1f%%" % (amount * 100.0)).replace(".", ",")
		var cell := HakiUI.stat_value(stat, "%s %s" % [entry[1], shown], 15, HakiUI.INK)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
	var skill_names: Array = GameData.SKILL_NAMES.get(character_id, [])
	if not skill_names.is_empty():
		col.add_child(HakiUI.wrapped("Chiêu thức: %s" % " · ".join(skill_names), 14, HakiUI.INK_SOFT))
	return panel


func _loadout_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("ae7d3d"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var title := HakiUI.text("TRANG BỊ · TRÁI ÁC QUỶ · PET ĐANG MANG", 15, HakiUI.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var go_btn := HakiUI.button("MỞ TRANG BỊ", "orange", Vector2(148, 44), 13)
	go_btn.pressed.connect(_open_equipment)
	head.add_child(go_btn)

	var equipped: Dictionary = GameState.equipment.get(character_id, {})
	var gear_count := 0
	var slots_row := HBoxContainer.new()
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", 6)
	col.add_child(slots_row)

	var short_slot := {"Vũ khí": "Vũ khí", "Mũ": "Mũ", "Giáp": "Giáp", "Giày": "Giày", "Nhẫn": "Nhẫn", "Dây chuyền": "D.chuyền"}
	for slot in GameData.EQUIPMENT_SLOTS:
		var item_id := String(equipped.get(slot, ""))
		var icon: Control = null
		var tip := "%s: Trống" % slot
		if item_id != "" and GameData.EQUIPMENT.has(item_id):
			gear_count += 1
			var enh := GameState.equipment_enhancement_level(item_id)
			icon = HakiUI.gear_item(item_id, 54, "+%d" % enh if enh > 0 else "")
			tip = "%s: %s" % [slot, String(GameData.EQUIPMENT[item_id]["name"])]
		slots_row.add_child(_loadout_slot_button(icon, String(short_slot.get(slot, slot)), tip))

	var fruit_id := String(GameState.devil_fruits_equipped.get(character_id, ""))
	var fruit_icon: Control = null
	var fruit_name := "Chưa gắn"
	if fruit_id != "" and GameData.DEVIL_FRUITS.has(fruit_id):
		fruit_name = String(GameData.DEVIL_FRUITS[fruit_id]["name"])
		fruit_icon = HakiUI.item_icon(String(GameData.DEVIL_FRUITS[fruit_id]["icon"]), "purple", 54)
	slots_row.add_child(_loadout_slot_button(fruit_icon, "Trái ÁQ", "Trái ác quỷ: %s" % fruit_name))

	var pet_id := GameState.pet_of(character_id)
	var pet_icon: Control = null
	var pet_name := "Chưa mang"
	if pet_id != "" and GameData.PETS.has(pet_id):
		var pet_lv := int(GameState.pet_levels.get(pet_id, 1))
		pet_name = "%s (Lv%d)" % [String(GameData.PETS[pet_id]["name"]), pet_lv]
		pet_icon = HakiUI.item_icon("res://assets/pets/%s.png" % pet_id, "", 54, "Lv%d" % pet_lv, false)
	slots_row.add_child(_loadout_slot_button(pet_icon, "Pet", "Pet đang mang: %s" % pet_name))

	col.add_child(HakiUI.wrapped("Đang mặc: %d/6 trang bị · Trái: %s · Pet: %s" % [gear_count, fruit_name, pet_name], 12, HakiUI.INK_SOFT))
	return panel


func _loadout_slot_button(icon: Control, caption: String, tip: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(74, 80)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.tooltip_text = tip
	btn.add_theme_stylebox_override("normal", UIKit.style(Color(0.84, 0.72, 0.52, 0.65), 8, Color("9e6b36"), 2, 4.0))
	btn.add_theme_stylebox_override("hover", UIKit.style(Color(0.92, 0.80, 0.58, 0.85), 8, Color("ffe36e"), 2, 4.0))
	btn.add_theme_stylebox_override("pressed", UIKit.style(Color(0.76, 0.64, 0.45, 0.85), 8, Color("ffe36e"), 2, 4.0))

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 2
	box.offset_right = -2
	box.offset_top = 3
	box.offset_bottom = -3
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	btn.add_child(box)

	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(54, 54)
	if icon != null:
		holder.add_child(icon)
	else:
		var empty_box := PanelContainer.new()
		empty_box.custom_minimum_size = Vector2(50, 50)
		empty_box.add_theme_stylebox_override("panel", UIKit.style(Color(0.24, 0.14, 0.06, 0.22), 8, Color("9e6b36"), 1, 0.0))
		empty_box.add_child(HakiUI.text("+", 20, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
		holder.add_child(empty_box)
	box.add_child(holder)

	var lbl := HakiUI.text(caption, 12, HakiUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(lbl)

	UIKit.ignore_mouse(box)
	btn.pressed.connect(_open_equipment)
	return btn


func _star_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("bd8d3b"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var current: int = GameState.stars_of(character_id)
	col.add_child(UIKit.label("THĂNG SAO · %d/%d" % [current, GameData.MAX_STARS], 20, Color("8a5a20")))
	var base: Dictionary = GameData.BASE_STATS[character_id]
	var per_step_parts: Array[String] = []
	for stat in ["hp", "atk", "mag", "def"]:
		var pct := float(GameData.STAR_RATE_PER_STEP[stat]) * 100.0
		var gain := roundi(float(base[stat]) * float(GameData.STAR_RATE_PER_STEP[stat]))
		per_step_parts.append("%s +%s%% (+%s)" % [stat.to_upper(), String.num(pct, 1).replace(".", ","), _fmt(gain)])
	col.add_child(UIKit.label("Mỗi sao cộng theo %% chỉ số gốc: %s" % " · ".join(per_step_parts), 12, Color("755d42")))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	for label_text in ["Sao", "HP", "ATK", "MAG", "DEF"]:
		grid.add_child(UIKit.label(label_text, 12, Color("63472b"), HORIZONTAL_ALIGNMENT_CENTER))
	for star in range(1, GameData.MAX_STARS + 1):
		var values: Dictionary = GameData.star_bonus(star, character_id)
		var steps := star - 1
		var tint: Color = Color("9a641d") if star == current else Color("755d42")
		grid.add_child(UIKit.label("%d★" % star, 13, tint, HORIZONTAL_ALIGNMENT_CENTER))
		for stat in ["hp", "atk", "mag", "def"]:
			var total_pct := float(GameData.STAR_RATE_PER_STEP[stat]) * 100.0 * steps
			var cell_text := "+%s%% (+%s)" % [String.num(total_pct, 1).trim_suffix(".0").replace(".", ","), _fmt(int(values[stat]))]
			grid.add_child(UIKit.label(cell_text, 12, tint, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(grid)
	var next_star: int = current + 1
	var next_cost: int = int(GameData.STAR_COPY_COST.get(next_star, 0))
	col.add_child(UIKit.label("Bản sao hiện có: %d" % GameState.copies_of(character_id), 14, Color("63472b")))
	var upgrade_text := "TỐI ĐA 15 SAO" if current >= GameData.MAX_STARS else "NÂNG LÊN %d SAO · %d bản sao" % [next_star, next_cost]
	var upgrade := _gold_button(upgrade_text, Vector2(300, 46))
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
	overlay.set_meta("on_back", func():
		if not continue_button.disabled:
			continue_button.pressed.emit()
	)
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
	col.add_child(HakiUI.text("CẤP NHÂN VẬT · %d / %d" % [level, GameData.MAX_CHARACTER_LEVEL], 18, HakiUI.INK))
	col.add_child(HakiUI.text("Mỗi cấp tăng chỉ số cơ bản và cập nhật chiến lực. Có thể Tẩy Cấp để hoàn 100% Beri.", 12, HakiUI.INK_SOFT))
	var cost: int = GameState.level_up_cost(character_id)
	var refund: int = GameState.character_level_refund_beri(character_id)
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	var button := _gold_button("NÂNG CẤP · %s Beri" % HakiUI.number(cost) if level < GameData.MAX_CHARACTER_LEVEL else "ĐÃ ĐẠT CẤP TỐI ĐA", Vector2(230, 44))
	button.disabled = level >= GameData.MAX_CHARACTER_LEVEL or GameState.beri < cost
	button.pressed.connect(_level_up)
	btn_row.add_child(button)
	var reset_btn := HakiUI.button("TẨY CẤP (+%s Beri)" % HakiUI.number(refund) if refund > 0 else "TẨY CẤP", "blue" if refund > 0 else "grey", Vector2(210, 44), 13)
	reset_btn.disabled = refund <= 0
	reset_btn.pressed.connect(_reset_level)
	btn_row.add_child(reset_btn)
	col.add_child(btn_row)
	return panel


func _reset_level() -> void:
	_ensure_power_change_popup()
	var refund := GameState.reset_character_level(character_id)
	if refund <= 0:
		UIKit.toast(self, "Nhân vật đang ở cấp 1, không thể tẩy cấp.")
		return
	_refresh_character_header()
	_refresh_page()
	UIKit.toast(self, "Đã tẩy cấp %s về Lv1 · Hoàn trả %s Beri!" % [GameData.char_name(character_id), HakiUI.number(refund)])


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
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(UIKit.label("TRANG BỊ", 18, Color("754414")))
	var equipped: Dictionary = GameState.equipment.get(character_id, {})
	for slot in GameData.EQUIPMENT_SLOTS:
		var slot_name := String(slot)
		var selected_id := String(equipped.get(slot_name, ""))
		var icon: Control = null
		var title := "Trống · bấm để chọn"
		var sub := ""
		if selected_id != "" and GameData.EQUIPMENT.has(selected_id):
			var item: Dictionary = GameData.EQUIPMENT[selected_id]
			var enh := GameState.equipment_enhancement_level(selected_id)
			icon = HakiUI.gear_item(selected_id, 44, "+%d" % enh if enh > 0 else "")
			title = "%s +%d" % [String(item["name"]), enh]
			sub = "%s · Túi: %d" % [_gear_summary(GameState.equipment_effective_stats(selected_id)), GameState.equipment_count(selected_id)]
		col.add_child(_picker_slot_row(slot_name, icon, title, sub, _open_equipment_picker.bind(slot_name, selected_id)))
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
		var slot_name := String(slot)
		var selected := String(equipped.get(slot_name, ""))
		var icon: Control = null
		var title := "Trống · bấm để chọn bảo vật"
		var sub := ""
		if selected != "" and GameData.TREASURES.has(selected):
			var treasure: Dictionary = GameData.TREASURES[selected]
			icon = HakiUI.item_icon(String(treasure.get("icon", "")), "orange", 44)
			title = String(treasure["name"])
			sub = _gear_summary(treasure["stats"])
		col.add_child(_picker_slot_row(slot_name, icon, title, sub, _open_treasure_picker.bind(slot_name, selected)))
	return panel


func _picker_slot_row(slot_name: String, icon: Control, title: String, sub: String, on_open: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var slot_label := UIKit.label(slot_name, 13, Color("755d42"))
	slot_label.custom_minimum_size.x = 88
	row.add_child(slot_label)

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 52)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", UIKit.style(Color(0.84, 0.72, 0.52, 0.65), 8, Color("9e6b36"), 2, 6.0))
	btn.add_theme_stylebox_override("hover", UIKit.style(Color(0.92, 0.80, 0.58, 0.85), 8, Color("ffe36e"), 2, 6.0))
	btn.add_theme_stylebox_override("pressed", UIKit.style(Color(0.76, 0.64, 0.45, 0.85), 8, Color("ffe36e"), 2, 6.0))

	var inner := HBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 8
	inner.offset_right = -10
	inner.offset_top = 4
	inner.offset_bottom = -4
	inner.add_theme_constant_override("separation", 10)
	btn.add_child(inner)

	if icon != null:
		var holder := CenterContainer.new()
		holder.add_child(icon)
		inner.add_child(holder)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 1)
	inner.add_child(text_col)
	var t_lbl := HakiUI.text(title, 13, HakiUI.INK)
	t_lbl.clip_text = true
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text_col.add_child(t_lbl)
	if sub != "":
		var s_lbl := HakiUI.text(sub, 12, HakiUI.INK_SOFT)
		s_lbl.clip_text = true
		s_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text_col.add_child(s_lbl)

	var cue := HakiUI.text("Đổi ▾", 12, Color("7a3c12"))
	inner.add_child(cue)
	UIKit.ignore_mouse(inner)
	btn.pressed.connect(on_open)
	row.add_child(btn)
	return row


func _open_equipment_picker(slot: String, selected_id: String) -> void:
	var entries: Array[Dictionary] = []
	for raw_id in GameData.equipment_ids_for_slot(slot):
		var item_id := String(raw_id)
		var owned := GameState.equipment_count(item_id)
		if owned <= 0:
			continue
		var item: Dictionary = GameData.EQUIPMENT[item_id]
		var enh := GameState.equipment_enhancement_level(item_id)
		var rarity := String(GameData.EQUIPMENT_RARITY_NAMES.get(String(item.get("rarity", "legacy")), ""))
		entries.append({
			"id": item_id,
			"name": "%s +%d" % [String(item["name"]), enh],
			"meta": "%s · Túi: %d · Đang lắp: %d" % [rarity, owned, GameState.equipment_item_use_count(item_id)],
			"stats": _gear_summary(GameState.equipment_effective_stats(item_id)),
			"icon": HakiUI.gear_item(item_id, 56, "+%d" % enh if enh > 0 else ""),
			"selected": item_id == selected_id,
		})
	_open_picker_modal("CHỌN TRANG BỊ · %s" % slot.to_upper(), entries, selected_id != "", func(chosen_id: String):
		if GameState.equip_item(character_id, slot, chosen_id):
			_refresh_character_header()
			_refresh_page()
		else:
			UIKit.toast(self, "Không thể lắp trang bị này (có thể đã dùng hết bản sao).")
	)


func _open_treasure_picker(slot: String, selected_id: String) -> void:
	var entries: Array[Dictionary] = []
	for raw_id in GameData.TREASURES:
		var tid := String(raw_id)
		var treasure: Dictionary = GameData.TREASURES[tid]
		entries.append({
			"id": tid,
			"name": String(treasure["name"]),
			"meta": "Bảo vật dùng chung",
			"stats": _gear_summary(treasure["stats"]),
			"icon": HakiUI.item_icon(String(treasure.get("icon", "")), "orange", 56),
			"selected": tid == selected_id,
		})
	_open_picker_modal("CHỌN %s" % slot.to_upper(), entries, selected_id != "", func(chosen_id: String):
		if GameState.equip_treasure(character_id, slot, chosen_id):
			_refresh_character_header()
			_refresh_page()
	)


func _open_picker_modal(title: String, entries: Array[Dictionary], has_equipped: bool, on_choose: Callable) -> void:
	var overlay := ColorRect.new()
	overlay.add_to_group("haki_modal")
	overlay.color = Color(0, 0, 0, 0.68)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 85
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			overlay.queue_free()
	)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var frame := HakiUI.panel("wood_panel")
	frame.custom_minimum_size = Vector2(760, 480)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	var heading := HakiUI.text(title, 18, HakiUI.GOLD)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	if has_equipped:
		var unequip := HakiUI.button("THÁO RA", "red", Vector2(126, 44), 14)
		unequip.pressed.connect(func():
			overlay.queue_free()
			on_choose.call("")
		)
		head.add_child(unequip)
	var close_btn := HakiUI.button("ĐÓNG", "grey", Vector2(110, 44), 14)
	close_btn.pressed.connect(func(): overlay.queue_free())
	head.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 6)
	scroll.add_child(margin)

	if entries.is_empty():
		var empty := HakiUI.wrapped("Chưa có món nào phù hợp trong túi.", 15, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		empty.custom_minimum_size.y = 120
		margin.add_child(empty)
		return

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	margin.add_child(grid)

	for entry in entries:
		var is_sel := bool(entry.get("selected", false))
		var tile := Button.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(0, 78)
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var bg := Color(0.24, 0.14, 0.06, 0.95) if is_sel else Color(0.12, 0.06, 0.03, 0.88)
		tile.add_theme_stylebox_override("normal", UIKit.style(bg, 10, Color("f0c46c") if is_sel else Color("8a5e33"), 2, 6.0))
		tile.add_theme_stylebox_override("hover", UIKit.style(Color(0.28, 0.16, 0.07, 0.95), 10, Color("ffe36e"), 2, 6.0))
		tile.add_theme_stylebox_override("pressed", UIKit.style(Color(0.18, 0.10, 0.04, 0.95), 10, Color("ffe36e"), 2, 6.0))

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -10
		row.offset_top = 6
		row.offset_bottom = -6
		row.add_theme_constant_override("separation", 10)
		tile.add_child(row)

		var icon_wrap := CenterContainer.new()
		icon_wrap.add_child(entry["icon"])
		row.add_child(icon_wrap)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		var n_lbl := HakiUI.text(String(entry["name"]), 13, HakiUI.GOLD if is_sel else HakiUI.CREAM)
		n_lbl.clip_text = true
		n_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(n_lbl)
		var st_lbl := HakiUI.text(String(entry["stats"]), 12, HakiUI.GREEN)
		st_lbl.clip_text = true
		st_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(st_lbl)
		var m_lbl := HakiUI.text(String(entry["meta"]), 12, HakiUI.MUTED)
		m_lbl.clip_text = true
		m_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(m_lbl)

		UIKit.ignore_mouse(row)
		if is_sel:
			HakiUI.select_glow(tile)
		var chosen_id := String(entry["id"])
		tile.pressed.connect(func():
			overlay.queue_free()
			on_choose.call(chosen_id)
		)
		grid.add_child(tile)


func _gem_panel() -> Control:
	var panel := _wood_panel(Color("f0dfbd"), Color("55bca4"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	panel.add_child(col)
	col.add_child(UIKit.label("TÚI NGỌC · 10 CẤP · 2 NHÓM CHỈ SỐ", 18, Color("3d806e")))
	var description := UIKit.label("Pha lê: cộng cố định. Lục giác: cộng theo phần trăm. Ghép 3 viên cùng loại/cấp thành 1 viên cấp kế tiếp. Ngọc được lắp trong ô của trang bị.", 12, Color("755d42"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(description)
	var go_equipment := _gold_button("ĐẾN TRANG BỊ ĐỂ GẮN NGỌC", Vector2(270, 44))
	go_equipment.disabled = not GameState.team.has(character_id)
	go_equipment.pressed.connect(func():
		GameState.selected_character = character_id
		SceneManager.change_scene(GameData.SCENE_EQUIPMENT)
	)
	col.add_child(go_equipment)
	if not GameState.team.has(character_id):
		col.add_child(UIKit.label("Chỉ nhân vật đang thuộc đội chính xuất hiện trong màn Trang bị.", 12, Color("a14f3c")))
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
			name_label.custom_minimum_size.x = 160
			name_label.clip_text = true
			name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(name_label)
			var strength := UIKit.label(_gem_strength_text(data), 12, Color("755d42"))
			strength.custom_minimum_size.x = 128
			row.add_child(strength)
			var inventory_texts: Array[String] = []
			for level in range(1, GameData.GEM_LEVELS + 1):
				var amount := GameState.gem_count(String(gem_type), level)
				if amount > 0: inventory_texts.append("%d×%d" % [level, amount])
			var inventory := UIKit.label("Túi: " + (" · ".join(inventory_texts) if not inventory_texts.is_empty() else "trống"), 12, Color("5f674e"))
			inventory.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			inventory.clip_text = true
			inventory.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(inventory)
			var low_level := 0
			for level in range(1, GameData.GEM_LEVELS):
				if GameState.gem_count(gem_type, level) >= 3:
					low_level = level
					break
			var combine_text := "Ghép ×3 → %d" % (low_level + 1) if low_level > 0 else "Thiếu ngọc"
			var combine := HakiUI.button(combine_text, "green" if low_level > 0 else "grey", Vector2(130, 44), 12)
			combine.disabled = low_level == 0
			combine.pressed.connect(_combine_gem.bind(gem_type, low_level))
			row.add_child(combine)
			col.add_child(row)
	return panel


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
	var power_note := UIKit.label("% ATK hoặc % MAG trong mô tả tính trên sức tấn công: 80% chỉ số đó + 20% chỉ số còn lại.", 12, Color("755d42"))
	power_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(power_note)
	var profile: Dictionary = GameData.character_profile(character_id)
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


func _refresh_character_header() -> void:
	if cp_label != null:
		cp_label.text = HakiUI.number(GameState.calcCharacterCP(character_id))
	if _level_label != null:
		_level_label.text = "CẤP %d   ·   ★ %d" % [GameState.level_of(character_id), GameState.stars_of(character_id)]


## Màu nền sáng = tờ giấy da (chữ đổi sang màu mực khi vào cây), màu tối = tấm gỗ viền dây vàng.
func _wood_panel(bg: Color, _border: Color) -> PanelContainer:
	var paper := bg.get_luminance() > 0.5
	var panel := HakiUI.panel("parchment" if paper else "wood_panel")
	if paper:
		panel.ready.connect(HakiUI.inkify.bind(panel))
	return panel


func _gold_button(text: String, size: Vector2) -> Button:
	var button := HakiUI.button(text, "orange", Vector2(size.x, maxf(size.y, 44.0)), 15)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return button


func _tab_button(text: String, active: bool) -> Button:
	return HakiUI.tab(text, active, 140.0)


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




