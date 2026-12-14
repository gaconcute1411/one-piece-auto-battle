extends Control
## Cửa hàng: mua trang bị dùng chung và ngọc cấp 1 bằng Beri.

const TABS := ["TRANG BỊ", "NGỌC"]
const CATEGORIES := ["equipment", "gems"]

var _category: String = "equipment"


func _ready() -> void:
	if not GameState.is_feature_unlocked("shop"):
		UIKit.toast(self, "Cửa hàng mở ở Cấp Thuyền Trưởng %d." % GameState.feature_unlock_level("shop"))
		SceneManager.change_scene(GameData.SCENE_LOBBY)
		return
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tabs: Array = []
	for i in range(TABS.size()):
		tabs.append({"text": TABS[i], "active": CATEGORIES[i] == _category, "action": _set_category.bind(CATEGORIES[i])})
	var content := HakiUI.screen(self, tabs, [HakiUI.coin_counter(), HakiUI.beri_counter()], func(): SceneManager.change_scene(GameData.SCENE_LOBBY))

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	content.add_child(root)

	root.add_child(HakiUI.text("Mua trang bị dùng chung hoặc ngọc cấp 1 bằng Beri.", 14, HakiUI.CREAM))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 8)
	scroll.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	margin.add_child(grid)

	if _category == "equipment":
		for item_id in GameData.EQUIPMENT:
			if not GameData.EQUIPMENT[item_id].get("legacy", false):
				grid.add_child(_equipment_card(String(item_id)))
	else:
		for gem_type in GameData.GEMS:
			grid.add_child(_gem_card(String(gem_type)))


func _set_category(category: String) -> void:
	_category = category
	_build()


func _paper_row(icon: Control, title_text: String, subtitle_text: String, detail_text: String, price: int, on_buy: Callable) -> Control:
	var affordable := GameState.beri >= price
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 114
	card.add_theme_stylebox_override("panel", UIKit.style(Color("f3c987"), 8, Color("7a4a22"), 2, 0.0, 3))

	var layer := Control.new()
	layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(layer)

	var head := ColorRect.new()
	head.color = Color("dea05a")
	head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	head.offset_left = 4
	head.offset_right = -4
	head.offset_top = 4
	head.offset_bottom = 42
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(head)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -10
	row.offset_top = 6
	row.offset_bottom = -6
	row.add_theme_constant_override("separation", 10)
	layer.add_child(row)

	var icon_holder := CenterContainer.new()
	icon_holder.add_child(icon)
	row.add_child(icon_holder)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)

	var title := HakiUI.text(title_text, 16, HakiUI.CREAM)
	title.custom_minimum_size.y = 34
	title.clip_text = true
	info.add_child(title)

	var sub := HakiUI.wrapped(subtitle_text, 13, HakiUI.INK)
	info.add_child(sub)

	var det := HakiUI.wrapped(detail_text, 12, HakiUI.INK_SOFT)
	info.add_child(det)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 122
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)

	var price_row := HBoxContainer.new()
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 4)
	price_row.add_child(HakiUI.picture("res://assets/currency/beri_bac.png", Vector2(24, 24)))
	price_row.add_child(HakiUI.text(HakiUI.number(price), 15, HakiUI.INK if affordable else Color("a81c1c")))
	right.add_child(price_row)

	var buy := HakiUI.button("MUA", "green" if affordable else "grey", Vector2(114, 42), 15)
	buy.disabled = not affordable
	buy.pressed.connect(on_buy)
	right.add_child(buy)

	return card


func _equipment_card(item_id: String) -> Control:
	var item: Dictionary = GameData.EQUIPMENT[item_id]
	var price: int = int(GameData.SHOP_EQUIPMENT_PRICES.get(item_id, 0))
	var rarity := String(item.get("rarity", "green"))
	var rarity_name := String(GameData.EQUIPMENT_RARITY_NAMES.get(rarity, rarity))
	var set_name := GameData.equipment_set_name(item)
	var subtitle := "%s · %s%s" % [rarity_name, String(item["slot"]), (" · Bộ " + set_name) if set_name != "" else ""]
	var detail := "%s · Cường hóa +%d\nTrong túi: %d · Đang lắp: %d" % [
		_stats_text(GameState.equipment_effective_stats(item_id)),
		GameState.equipment_enhancement_level(item_id),
		GameState.equipment_count(item_id),
		GameState.equipment_item_use_count(item_id),
	]
	return _paper_row(HakiUI.gear_item(item_id, 88), String(item["name"]), subtitle, detail, price, _buy_equipment.bind(item_id))


func _gem_card(gem_type: String) -> Control:
	var gem: Dictionary = GameData.GEMS[gem_type]
	var price: int = GameData.SHOP_GEM_FLAT_PRICE if String(gem["mode"]) == "flat" else GameData.SHOP_GEM_PERCENT_PRICE
	var title := "%s %s" % [String(gem["shape"]), String(gem["name"])]
	var subtitle := "%s · %s" % [String(gem["label"]), _gem_value_text(gem)]
	var detail := "Cấp 1 trong túi: %d" % GameState.gem_count(gem_type, 1)
	return _paper_row(HakiUI.gem_item(gem_type, 1, 88), title, subtitle, detail, price, _buy_gem.bind(gem_type))


func _buy_equipment(item_id: String) -> void:
	if not GameState.buy_equipment(item_id):
		UIKit.toast(self, "Không đủ Beri để mua trang bị này.")
		return
	var item_name := String(GameData.EQUIPMENT[item_id]["name"])
	_build()
	HakiUI.congrats(self, [{"icon": HakiUI.gear_item(item_id, 92, "x1"), "name": item_name}])


func _buy_gem(gem_type: String) -> void:
	if not GameState.buy_gem(gem_type):
		UIKit.toast(self, "Không đủ Beri để mua viên ngọc này.")
		return
	var gem_name := "%s cấp 1" % String(GameData.GEMS[gem_type]["name"])
	_build()
	HakiUI.congrats(self, [{"icon": HakiUI.gem_item(gem_type, 1, 92, "x1"), "name": gem_name}])


func _stats_text(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in ["hp", "atk", "mag", "def"]:
		if int(stats.get(stat, 0)) > 0:
			parts.append("%s +%d" % [String(stat).to_upper(), int(stats[stat])])
	return " · ".join(parts)


func _gem_value_text(gem: Dictionary) -> String:
	var stat: String = String(gem["stat"]).to_upper()
	if String(gem["stat"]) in ["crit", "crit_dmg"]:
		if String(gem["mode"]) == "flat":
			return "+%.1f điểm %% mỗi cấp" % (float(gem["per_level"]) * 100.0)
		return "+%.0f%% tương đối mỗi cấp" % (float(gem["per_level"]) * 100.0)
	if String(gem["mode"]) == "flat":
		return "+%d %s mỗi cấp" % [int(gem["per_level"]), stat]
	return "+%.1f%% %s mỗi cấp" % [float(gem["per_level"]) * 100.0, stat]
