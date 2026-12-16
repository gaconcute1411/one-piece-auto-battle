extends Control
## Pet đồng hành: bên trái lưới ô pet, bên phải chi tiết pet đang xem và sáu người trong đội để giao pet.
## Mỗi nhân vật mang một pet, mỗi pet theo một người; chỉ người mang nhận chỉ số.

const TIER_RARITY := {"SS": "red", "S": "purple", "A": "blue", "B": "green", "C": "green"}
const TIER_INK := {"SS": Color("a61c1c"), "S": Color("6a2ca8"), "A": Color("1f569c"), "B": Color("226b22"), "C": Color("522f14")}

var _viewed_pet: String = ""
var _scroll: ScrollContainer
var _scroll_at := 0


func _ready() -> void:
	if not GameState.is_feature_unlocked("pets"):
		UIKit.toast(self, "Pet mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("pets"))
		SceneManager.change_scene(GameData.SCENE_LOBBY)
		return
	_viewed_pet = String(GameData.PETS.keys()[0])
	for id in GameState.team:
		if GameState.pet_of(String(id)) != "":
			_viewed_pet = GameState.pet_of(String(id))
			break
	_build()


func _build() -> void:
	# Dựng lại màn thì giữ nguyên chỗ đang cuộn.
	if is_instance_valid(_scroll):
		_scroll_at = _scroll.scroll_vertical
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var content := HakiUI.titled_screen(
		self,
		"ĐỒNG HÀNH PET",
		[HakiUI.coin_counter(), HakiUI.beri_counter()],
		func(): SceneManager.change_scene(GameData.SCENE_ROSTER)
	)

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_constant_override("separation", 14)
	content.add_child(body)

	# Trái: lưới ô pet nhỏ trên tấm gỗ
	var left_panel := HakiUI.panel("wood_panel")
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.25
	body.add_child(left_panel)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_col)
	left_col.add_child(HakiUI.text("DANH SÁCH PET ĐỒNG HÀNH", 17, HakiUI.GOLD))
	left_col.add_child(HakiUI.text("Mỗi nhân vật mang một pet, chỉ người mang nhận chỉ số.", 13, HakiUI.MUTED))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for pet_id_var in GameData.PETS:
		grid.add_child(_pet_tile(String(pet_id_var)))
	_scroll = scroll
	(func():
		if is_instance_valid(scroll):
			scroll.scroll_vertical = _scroll_at
	).call_deferred()

	# Phải: bảng giấy chi tiết pet đang xem
	var right_panel := HakiUI.panel("parchment")
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	body.add_child(right_panel)
	right_panel.add_child(_pet_detail_sheet(_viewed_pet))


func _pet_tile(pet_id: String) -> Button:
	var pet: Dictionary = GameData.PETS[pet_id]
	var level: int = int(GameState.pet_levels.get(pet_id, 1))
	var tier := String(pet.get("tier", "C"))
	var wearer := GameState.pet_owner(pet_id)
	var is_viewed := _viewed_pet == pet_id

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 146)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", HakiUI.box("card"))
	btn.add_theme_stylebox_override("hover", HakiUI.box("card", Color(1.14, 1.14, 1.14)))
	btn.add_theme_stylebox_override("pressed", HakiUI.box("card", Color(0.88, 0.88, 0.88)))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 6
	col.offset_right = -6
	col.offset_top = 6
	col.offset_bottom = -8
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	btn.add_child(col)

	var icon_path := "res://assets/pets/%s.png" % pet_id
	var holder := CenterContainer.new()
	var icon := HakiUI.item_icon(icon_path, String(TIER_RARITY.get(tier, "orange")), 74.0, "Lv%d" % level, true)
	holder.add_child(icon)
	col.add_child(holder)
	if wearer != "":
		var face := HakiUI.face(wearer, 40, false)
		icon.add_child(face)
		face.position = Vector2(52, -4)

	var name_lbl := HakiUI.text(String(pet["name"]), 13, HakiUI.GOLD if is_viewed else HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(name_lbl)

	var tag_text := "Theo %s" % GameData.char_name(wearer).get_slice(" · ", 0) if wearer != "" else "Bậc %s · đang rảnh" % tier
	var tag := HakiUI.text(tag_text, 12, HakiUI.GREEN if wearer != "" else HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	tag.clip_text = true
	col.add_child(tag)

	UIKit.ignore_mouse(col)
	if is_viewed:
		HakiUI.select_glow(btn)
	btn.pressed.connect(func():
		_viewed_pet = pet_id
		_build()
	)
	return btn


func _pet_detail_sheet(pet_id: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	if not GameData.PETS.has(pet_id):
		col.add_child(HakiUI.text("Chưa có pet nào.", 16, HakiUI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		return col

	var pet: Dictionary = GameData.PETS[pet_id]
	var level: int = int(GameState.pet_levels.get(pet_id, 1))
	var tier := String(pet.get("tier", "C"))
	var wearer := GameState.pet_owner(pet_id)
	var maxed := level >= GameData.PET_MAX_LEVEL
	var bonus: Dictionary = pet.get("per_level", {})

	var icon_path := "res://assets/pets/%s.png" % pet_id
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	head.add_child(HakiUI.item_icon(icon_path, String(TIER_RARITY.get(tier, "orange")), 104.0, "Lv%d" % level, true))
	var about := VBoxContainer.new()
	about.alignment = BoxContainer.ALIGNMENT_CENTER
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.add_theme_constant_override("separation", 3)
	head.add_child(about)
	about.add_child(HakiUI.text(String(pet["name"]).to_upper(), 21, HakiUI.INK))
	var tier_col: Color = TIER_INK.get(tier, HakiUI.INK_SOFT)
	about.add_child(HakiUI.text("BẬC %s · CẤP %d / %d" % [tier, level, GameData.PET_MAX_LEVEL], 14, tier_col))
	about.add_child(HakiUI.wrapped(String(pet["role"]), 13, HakiUI.INK))
	col.add_child(HakiUI.wrapped(String(pet["description"]), 13, HakiUI.INK_SOFT))

	var div := ColorRect.new()
	div.color = Color("9e7545")
	div.custom_minimum_size.y = 2
	col.add_child(div)

	# Khung chỉ số hiện tại -> cấp sau (tính cùng công thức với _pet_bonus_text)
	var stat_box := HakiUI.inset(8.0, Color(0.14, 0.08, 0.03, 0.86))
	var stat_col := VBoxContainer.new()
	stat_col.add_theme_constant_override("separation", 4)
	stat_box.add_child(stat_col)
	stat_col.add_child(HakiUI.text("CỘNG CHO NGƯỜI MANG", 13, HakiUI.GOLD))
	stat_col.add_child(HakiUI.wrapped("Hiện tại (Lv%d): %s" % [level, _pet_bonus_text(bonus, level)], 13, HakiUI.CREAM))
	if maxed:
		stat_col.add_child(HakiUI.text("Cấp sau: ĐÃ TỐI ĐA", 13, HakiUI.GREEN))
	else:
		stat_col.add_child(HakiUI.wrapped("Cấp sau (Lv%d): %s" % [level + 1, _pet_bonus_text(bonus, level + 1)], 13, HakiUI.GREEN))
	col.add_child(stat_box)

	var who := "Đang rảnh. Chọn người mang:" if wearer == "" else "%s đang mang. Chọn người khác để chuyển:" % GameData.char_name(wearer).get_slice(" · ", 0)
	col.add_child(HakiUI.wrapped(who, 14, HakiUI.INK))
	var carriers := HBoxContainer.new()
	carriers.alignment = BoxContainer.ALIGNMENT_CENTER
	carriers.add_theme_constant_override("separation", 5)
	col.add_child(carriers)
	for id in GameState.team:
		carriers.add_child(_carrier_button(String(id), pet_id))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	col.add_child(btn_row)

	var release := HakiUI.button("GỠ RA", "red" if wearer != "" else "grey", Vector2(120, 48), 14)
	release.disabled = wearer == ""
	release.pressed.connect(_give_pet.bind(wearer, ""))
	btn_row.add_child(release)

	var cost: int = int(GameData.PET_UPGRADE_COST.get(level, 0))
	var can_upgrade := not maxed and GameState.beri >= cost
	var upgrade_text := "ĐÃ TỐI ĐA" if maxed else "NÂNG CẤP · %s Beri" % HakiUI.number(cost)
	var upgrade := HakiUI.button(upgrade_text, "orange" if can_upgrade else "grey", Vector2(0, 48), 14)
	upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade.disabled = not can_upgrade
	upgrade.pressed.connect(_upgrade_pet.bind(pet_id))
	btn_row.add_child(upgrade)
	return col


func _pet_bonus_text(bonus: Dictionary, level: int) -> String:
	var labels := {"hp": "HP", "atk": "ATK", "mag": "MAG", "def": "DEF", "spd": "Tốc độ", "crit": "Bạo kích", "crit_dmg": "ST bạo kích", "accuracy": "Chính xác", "evasion": "Né", "effect_res": "Kháng hiệu ứng"}
	var parts: Array[String] = []
	for stat in ["hp", "atk", "mag", "def", "spd", "crit", "crit_dmg", "accuracy", "evasion", "effect_res"]:
		if not bonus.has(stat) or float(bonus[stat]) == 0.0:
			continue
		var value := float(bonus[stat]) * level
		if stat in ["crit", "crit_dmg", "accuracy", "evasion", "effect_res"]:
			parts.append("%s +%.1f%%" % [String(labels[stat]), value * 100.0])
		else:
			parts.append("%s +%d" % [String(labels[stat]), roundi(value)])
	return " · ".join(parts)


## Ô chân dung một người trong đội: bấm để giao pet đang xem. Góc dưới là pet người đó đang mang.
func _carrier_button(id: String, pet_id: String) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(58, 58)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var carried := GameState.pet_of(id)
	var face := HakiUI.face(id, 58, false)
	button.add_child(face)
	if carried != "":
		var mini := HakiUI.item_icon("res://assets/pets/%s.png" % carried, "", 28.0, "", false)
		face.add_child(mini)
		mini.position = Vector2(30, 30)
	UIKit.ignore_mouse(face)
	if carried == pet_id:
		HakiUI.select_glow(button)
	button.tooltip_text = "%s: %s" % [GameData.char_name(id), "chưa mang pet" if carried == "" else "đang mang %s" % GameData.PETS[carried]["name"]]
	button.pressed.connect(_give_pet.bind(id, pet_id))
	return button


func _give_pet(id: String, pet_id: String) -> void:
	GameState.equip_pet(id, pet_id)
	_build()


func _upgrade_pet(pet_id: String) -> void:
	var level: int = int(GameState.pet_levels.get(pet_id, 1))
	var cost: int = int(GameData.PET_UPGRADE_COST.get(level, 0))
	if not GameState.upgrade_pet(pet_id):
		UIKit.toast(self, "Không đủ Beri hoặc pet đã đạt cấp tối đa. Cần %s Beri." % HakiUI.number(cost))
		return
	_viewed_pet = pet_id
	_build()
