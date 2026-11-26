extends Control
## Kho đồ: dùng thức ăn, lắc hũ bằng vé và mở các loại rương.

var _content: VBoxContainer
var _choice_character := "teach"


func _ready() -> void:
	UIKit.add_background(self, 0.58)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 18
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	var header := HBoxContainer.new()
	var back := UIKit.button("‹ Sảnh", Color("3c465c"), 18, Vector2(120, 46))
	back.pressed.connect(func(): SceneManager.change_scene(GameData.SCENE_LOBBY))
	header.add_child(back)
	var title := UIKit.label("KHO VẬT PHẨM", 30, Color("ffd36a"), HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(CoinBar.new())
	root.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	scroll.add_child(_content)
	_refresh()


func _refresh() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	GameState.refresh_energy()
	_content.add_child(UIKit.label("Năng lượng %d/%d · Tối đa khi dùng đồ ăn: %d" % [GameState.energy, GameState.energy_cap(), GameState.energy_cap() * GameData.ENERGY_HARD_CAP_MULT], 16, Color("99d8ff")))
	var any_items := false
	for item_id in GameData.ITEMS:
		var count := int(GameState.items.get(item_id, 0))
		if count <= 0:
			continue
		any_items = true
		_add_item_row(String(item_id), count)
	if not any_items:
		_content.add_child(UIKit.label("Kho đang trống. Bạn sẽ nhận thức ăn, vé và rương qua nhiệm vụ, sự kiện và phần thưởng.", 16, UIKit.MUTED_COLOR))


func _add_item_row(item_id: String, count: int) -> void:
	var item_data: Dictionary = GameData.ITEMS[item_id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var panel := UIKit.panel(Color(0.06, 0.09, 0.15, 0.94), 10, Color("8375a7"), 1)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var details := VBoxContainer.new()
	panel.add_child(details)
	details.add_child(UIKit.label("%s  ×%d" % [String(item_data.get("name", item_id)), count], 17, Color("f4dfb0")))
	var description := ""
	if item_data.has("energy"):
		description = "Hồi %d năng lượng mỗi phần; có thể vượt giới hạn cơ bản đến mức chứa tối đa." % int(item_data["energy"])
	elif item_id == "jar_ticket":
		description = "Dùng một vé cho một lượt lắc hũ kho báu."
	elif item_data.get("kind", "") == "choice_shards":
		description = "Dùng từng mảnh để nhận 1 mảnh SP cho nhân vật đã chọn."
	elif item_data.get("kind", "") == "equipment_chest":
		description = "Nhận ngẫu nhiên một trang bị không thuộc nhóm trang bị cũ."
	elif item_data.get("kind", "") == "devil_fruit_chest":
		description = "Mở để nhận ngẫu nhiên một trái ác quỷ, sau đó trang bị cho một nhân vật."
	elif item_data.get("kind", "") == "breakthrough_stone":
		description = "Nguyên liệu đột phá nhân vật; dùng trong hồ sơ nhân vật ở tab Đột phá."
	elif item_id.begins_with("talent_") or item_id == "weapon_awakening_stone":
		description = "Nguyên liệu nâng cấp; dùng tại màn Trang bị, các tab Thiên phú hoặc Thức tỉnh."
	else:
		description = "Mở để nhận một nhân vật thuộc bậc tương ứng. Bản trùng thành bản sao."
	details.add_child(UIKit.label(description, 12, UIKit.MUTED_COLOR))
	row.add_child(panel)
	if item_data.get("kind", "") == "choice_shards":
		var choices := OptionButton.new()
		for character_id in GameData.SP_CHOICE_CHEST_IDS:
			choices.add_item(GameData.char_name(character_id))
			choices.set_item_metadata(choices.item_count - 1, character_id)
		choices.item_selected.connect(func(index: int): _choice_character = String(choices.get_item_metadata(index)))
		choices.custom_minimum_size.x = 180
		row.add_child(choices)
	var usable: bool = item_data.has("energy") or item_id == "jar_ticket" or String(item_data.get("kind", "")) in ["choice_shards", "equipment_chest", "character_chest", "devil_fruit_chest"]
	var action_label := "DÙNG" if item_data.has("energy") else ("ĐI LẮC HŨ" if item_id == "jar_ticket" else ("MỞ / ĐỔI" if usable else "NGUYÊN LIỆU"))
	var action := UIKit.button(action_label, Color("377f72"), 14, Vector2(120, 42))
	action.disabled = not usable
	action.pressed.connect(_use_item.bind(item_id))
	row.add_child(action)
	_content.add_child(row)


func _use_item(item_id: String) -> void:
	if item_id == "jar_ticket":
		GameState.pending_event_tab = "jar"
		SceneManager.change_scene(GameData.SCENE_EVENTS)
		return
	var result := GameState.open_item(item_id, _choice_character)
	if result.is_empty():
		UIKit.toast(self, "Không thể dùng vật phẩm lúc này.")
		return
	if bool(result.get("used", false)):
		UIKit.toast(self, "Đã dùng %s · năng lượng %d/%d." % [GameData.ITEMS[item_id]["name"], GameState.energy, GameState.energy_cap() * GameData.ENERGY_HARD_CAP_MULT])
	elif result.has("used"):
		UIKit.toast(self, "Năng lượng đã ở giới hạn chứa; vật phẩm chưa bị tiêu hao.")
	elif result.has("equipment_id"):
		var equipment_id := String(result["equipment_id"])
		UIKit.toast(self, "Nhận trang bị: %s." % GameData.EQUIPMENT[equipment_id]["name"])
	elif result.has("fruit_id"):
		var fruit_id := String(result["fruit_id"])
		UIKit.toast(self, "Mở rương được %s." % String(GameData.DEVIL_FRUITS[fruit_id]["name"]))
	elif result.has("character_id"):
		var character_id := String(result["character_id"])
		if result.has("shards"):
			UIKit.toast(self, "Nhận %d mảnh %s." % [int(result["shards"]), GameData.char_name(character_id)])
		else:
			UIKit.toast(self, "Mở rương được %s." % GameData.char_name(character_id))
	_refresh()
