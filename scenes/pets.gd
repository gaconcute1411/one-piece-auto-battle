extends Control
## Pet đồng hành: chọn một pet đang kích hoạt để cộng chỉ số theo cấp cho toàn đội.

const TIER_RARITY := {"SS": "red", "S": "purple", "A": "blue", "B": "green", "C": "green"}
const TIER_COLORS := {"SS": Color("ff966d"), "S": Color("e687ff"), "A": Color("7fa8e8"), "B": Color("7dff63"), "C": Color("d8bd94")}


func _ready() -> void:
	if not GameState.is_feature_unlocked("pets"):
		UIKit.toast(self, "Pet mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("pets"))
		SceneManager.change_scene(GameData.SCENE_LOBBY)
		return
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var content := HakiUI.titled_screen(self, "ĐỒNG HÀNH PET", [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_ROSTER))

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	content.add_child(root)

	root.add_child(HakiUI.text("Chọn một pet đồng hành. Pet đang chọn cộng chỉ số theo cấp cho toàn đội.", 14, HakiUI.CREAM))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 10)
	scroll.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	margin.add_child(grid)

	for pet_id in GameData.PETS:
		grid.add_child(_pet_card(String(pet_id)))


func _pet_card(pet_id: String) -> Control:
	var pet: Dictionary = GameData.PETS[pet_id]
	var level: int = int(GameState.pet_levels.get(pet_id, 1))
	var tier := String(pet.get("tier", "C"))
	var accent: Color = TIER_COLORS.get(tier, HakiUI.CREAM)
	var active := GameState.active_pet == pet_id

	var panel := HakiUI.panel("card")
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 344)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)

	var icon_path := "res://assets/pets/%s.png" % pet_id
	var holder := CenterContainer.new()
	var icon := HakiUI.item_icon(icon_path, String(TIER_RARITY.get(tier, "orange")), 96.0, "Lv%d" % level, not HakiUI.has_own_frame(icon_path))
	holder.add_child(icon)
	col.add_child(holder)

	var name_lbl := HakiUI.text(String(pet["name"]), 19, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.clip_text = true
	col.add_child(name_lbl)

	col.add_child(HakiUI.text("BẬC %s · CẤP %d/%d" % [tier, level, GameData.PET_MAX_LEVEL], 13, accent, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(HakiUI.wrapped(String(pet["role"]), 13, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(HakiUI.wrapped(String(pet["description"]), 12, HakiUI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(HakiUI.wrapped(_pet_bonus_text(pet.get("per_level", {}), level), 13, HakiUI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var equip := HakiUI.button("ĐANG ĐỒNG HÀNH" if active else "CHỌN PET", "grey" if active else "green", Vector2(0, 42), 14)
	equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip.disabled = active
	equip.pressed.connect(_choose_pet.bind(pet_id))
	col.add_child(equip)

	var cost: int = int(GameData.PET_UPGRADE_COST.get(level, 0))
	var maxed := level >= GameData.PET_MAX_LEVEL
	var can_upgrade := not maxed and GameState.beri >= cost
	var upgrade_text := "ĐÃ TỐI ĐA" if maxed else "NÂNG CẤP · %s Beri" % HakiUI.number(cost)
	var upgrade := HakiUI.button(upgrade_text, "orange" if can_upgrade else "grey", Vector2(0, 42), 14)
	upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade.disabled = not can_upgrade
	upgrade.pressed.connect(_upgrade_pet.bind(pet_id))
	col.add_child(upgrade)

	if active:
		HakiUI.select_glow(panel)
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
	return " · ".join(parts)


func _choose_pet(pet_id: String) -> void:
	GameState.equip_pet(pet_id)
	_build()


func _upgrade_pet(pet_id: String) -> void:
	var level: int = int(GameState.pet_levels.get(pet_id, 1))
	var cost: int = int(GameData.PET_UPGRADE_COST.get(level, 0))
	if not GameState.upgrade_pet(pet_id):
		UIKit.toast(self, "Không đủ Beri hoặc pet đã đạt cấp tối đa. Cần %s Beri." % HakiUI.number(cost))
		return
	_build()
