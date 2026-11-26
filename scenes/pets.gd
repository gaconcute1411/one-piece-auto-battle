extends Control
## Pet roster: one selected pet provides its per-level bonuses to the team.

const TIER_COLORS := {"SS": Color("ff966d"), "S": Color("e687ff"), "A": Color("7fa8e8"), "B": Color("64c99b"), "C": Color("aeb9c9")}


func _ready() -> void:
	if not GameState.is_feature_unlocked("pets"):
		UIKit.toast(self, "Pet mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("pets"))
		SceneManager.change_scene(GameData.SCENE_LOBBY)
		return
	UIKit.add_background(self, 0.58)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 26
	root.offset_right = -26
	root.offset_top = 20
	root.offset_bottom = -22
	root.add_theme_constant_override("separation", 14)
	add_child(root)
	root.add_child(_header())
	root.add_child(UIKit.label("Chọn một pet đồng hành. Pet đang chọn cộng chỉ số theo cấp cho toàn đội.", 15, UIKit.MUTED_COLOR))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	for pet_id in GameData.PETS:
		var pet: Dictionary = GameData.PETS[pet_id]
		var accent: Color = TIER_COLORS.get(String(pet.get("tier", "C")), Color("7fa8e8"))
		grid.add_child(_pet_card(String(pet_id), accent))


func _header() -> Control:
	var row := HBoxContainer.new()
	var back := UIKit.button("‹ Nhân vật", Color("3c465c"), 18, Vector2(145, 46))
	back.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_ROSTER))
	row.add_child(back)
	var title := UIKit.label("ĐỒNG HÀNH PET", 30, Color("a9dcff"), HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(CoinBar.new())
	return row


func _pet_card(pet_id: String, accent: Color) -> Control:
	var pet: Dictionary = GameData.PETS[pet_id]
	var level: int = int(GameState.pet_levels.get(pet_id, 1))
	var panel := UIKit.panel(Color(0.05, 0.08, 0.14, 0.94), 18, accent, 3)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(320, 350)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var portrait := Panel.new()
	portrait.custom_minimum_size = Vector2(128, 128)
	portrait.add_theme_stylebox_override("panel", UIKit.style(accent.darkened(0.55), 64, accent, 3, 0.0))
	portrait.clip_contents = true
	var icon_path := "res://assets/pets/%s.png" % pet_id
	if ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = load(icon_path) as Texture2D
		portrait.add_child(icon)
	else:
		var icon := UIKit.label(String(pet["name"]).substr(0, 1), 72, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		portrait.add_child(icon)
	col.add_child(portrait)
	col.add_child(UIKit.label(String(pet["name"]), 25, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label("BẬC %s · CẤP %d/%d" % [String(pet.get("tier", "C")), level, GameData.PET_MAX_LEVEL], 15, accent, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label(String(pet["role"]), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label(String(pet["description"]), 12, UIKit.MUTED_COLOR, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.label(_pet_bonus_text(pet.get("per_level", {}), level), 14, Color("a9e8d8"), HORIZONTAL_ALIGNMENT_CENTER))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var active := GameState.active_pet == pet_id
	var equip := UIKit.button("ĐANG ĐỒNG HÀNH" if active else "CHỌN PET", Color("2f8d75") if active else Color("425775"), 16, Vector2(260, 48))
	equip.disabled = active
	equip.pressed.connect(_choose_pet.bind(pet_id))
	col.add_child(equip)
	var cost: int = int(GameData.PET_UPGRADE_COST.get(level, 0))
	var upgrade := UIKit.button("NÂNG CẤP · %d Beri" % cost if level < GameData.PET_MAX_LEVEL else "ĐÃ TỐI ĐA", Color("956d2c"), 16, Vector2(260, 46))
	upgrade.disabled = level >= GameData.PET_MAX_LEVEL or GameState.beri < cost
	upgrade.pressed.connect(_upgrade_pet.bind(pet_id))
	col.add_child(upgrade)
	return panel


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
	return "\n".join(parts)


func _choose_pet(pet_id: String) -> void:
	GameState.equip_pet(pet_id)
	SceneManager.change_scene(GameData.SCENE_PETS)


func _upgrade_pet(pet_id: String) -> void:
	var level: int = int(GameState.pet_levels.get(pet_id, 1))
	var cost: int = int(GameData.PET_UPGRADE_COST.get(level, 0))
	if not GameState.upgrade_pet(pet_id):
		UIKit.toast(self, "Không đủ Beri hoặc pet đã đạt cấp tối đa. Cần %d Beri." % cost)
		return
	SceneManager.change_scene(GameData.SCENE_PETS)
