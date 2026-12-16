extends Control
## Bộ test giao diện tự động: mở lần lượt mọi màn trong res://scenes/ ở 1152×648
## với 3 trạng thái tài khoản (mới, giữa game, đầy đủ), bấm qua hết các tab và bắt:
## - lỗi script / không tải được scene
## - nút đang hiện thấp hơn 44 px
## - chữ nhỏ hơn 12 px
## - phần tử nằm ngoài khung nhìn 1152×648 mà không ở trong vùng cuộn
## - hai nút đang hiện đè lên nhau
## - chữ 1 dòng bị cắt (clip_text) mà không bật dấu ba chấm (…)
##
## Chạy headless:
##   Godot --headless --path . res://tests/ui_smoke_test.tscn

const VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const MIN_BUTTON_HEIGHT := 44.0
const MIN_FONT_SIZE := 12
const EDGE_TOLERANCE := 2.0
const OVERLAP_MIN_PX := 4.0

## Danh sách ngoại lệ có lý do rõ ràng (không nới ngưỡng toàn cục):
## - Không ngoại lệ mặc định; chỉ thêm nếu là thành phần ngoài phạm vi scenes/*.gd (vd: HakiUI).
const ALLOWED_SMALL_FONT_SUBSTRINGS := [
	# HakiUI.item_icon() dùng maxi(11, int(size * 0.2)) cho số lượng nhỏ trên icon <= 56 px.
	# HakiUI.face() dùng maxi(10, int(size * 0.16)) cho nhãn Lv trên ảnh mặt <= 68 px.
	"HakiUI_small_badge",
]

var _host: Control
var _issues: Array[String] = []
var _checked_views := 0


func _ready() -> void:
	GameState.disk_save_enabled = false
	# Chặn SceneManager đổi scene thật trong lúc test mount từng màn vào _host.
	SceneManager._busy = true

	var win := get_window()
	if win != null:
		win.size = Vector2i(int(VIEWPORT_SIZE.x), int(VIEWPORT_SIZE.y))

	_host = Control.new()
	_host.name = "ViewportHost"
	_host.position = Vector2.ZERO
	_host.size = VIEWPORT_SIZE
	_host.custom_minimum_size = VIEWPORT_SIZE
	add_child(_host)

	var scene_paths := _collect_scene_paths()
	for profile_name in ["new", "mid", "full"]:
		for scene_path in scene_paths:
			await _test_scene(scene_path, profile_name)

	print("UI_SMOKE_TEST: checked=%d views, issues=%d" % [_checked_views, _issues.size()])
	for line in _issues:
		print("  [ISSUE] %s" % line)

	SceneManager._busy = false
	get_tree().quit(0 if _issues.is_empty() else 1)


func _collect_scene_paths() -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open("res://scenes")
	if dir == null:
		_issues.append("Không mở được thư mục res://scenes")
		return result
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".tscn"):
			result.append("res://scenes/" + fname)
		fname = dir.get_next()
	dir.list_dir_end()
	result.sort()
	return result


func _setup_profile(profile_name: String) -> void:
	GameState.disk_save_enabled = false
	GameState.new_game()
	if profile_name == "new":
		return

	if profile_name == "mid":
		GameState.player_level = 20
		GameState.coins = 8500
		GameState.beri = 45000
		GameState.login_total = 8
		GameState.login_event_streak = 3
		var char_ids: Array = GameData.CHARACTERS.keys()
		for i in range(mini(10, char_ids.size())):
			var cid := String(char_ids[i])
			GameState.owned[cid] = 3
			GameState.character_levels[cid] = 20
		GameState.auto_assign_best_team()
		GameState.selected_character = String(GameState.team[0]) if not GameState.team.is_empty() else "zoro"
		for item_id in ["bread", "meat", "feast", "jar_ticket", "equipment_chest", "equipment_chest_orange", "chest_ssr", "chest_sp", "sp_choice_shards", "wood", "ship_blueprint", "gem_pickaxe", "breakthrough_stone_green", "talent_stone_green", "weapon_awakening_stone"]:
			GameState.items[item_id] = 12
		var eq_ids: Array = GameData.EQUIPMENT.keys()
		for i in range(mini(8, eq_ids.size())):
			var eid := String(eq_ids[i])
			if not GameData.EQUIPMENT[eid].get("legacy", false):
				GameState.equipment_inventory[eid] = 2
		for slot in ["Vũ khí", "Mũ", "Giáp", "Giày"]:
			var ids := GameData.equipment_ids_for_slot(slot)
			if not ids.is_empty():
				var eid := String(ids[0])
				GameState.equipment_inventory[eid] = maxi(2, int(GameState.equipment_inventory.get(eid, 0)))
				GameState.equip_item(GameState.selected_character, slot, eid)
		var pets: Array = GameData.PETS.keys()
		if not pets.is_empty():
			var p0 := String(pets[0])
			GameState.pet_levels[p0] = 5
			GameState.equip_pet(GameState.selected_character, p0)
		var fruits: Array = GameData.DEVIL_FRUITS.keys()
		if not fruits.is_empty():
			GameState.devil_fruits_equipped[GameState.selected_character] = String(fruits[0])
		for gem_type in GameData.GEMS:
			var arr: Array = GameState.gem_inventory.get(String(gem_type), [])
			if arr.size() > 0:
				arr[0] = 6
		return

	# profile_name == "full"
	GameState.player_level = GameData.MAX_PLAYER_LEVEL
	GameState.coins = 250000
	GameState.beri = 950000
	GameState.login_total = 25
	GameState.login_event_streak = 3
	for cid_raw in GameData.CHARACTERS:
		var cid := String(cid_raw)
		GameState.owned[cid] = 8
		GameState.character_levels[cid] = 60
	GameState.auto_assign_best_team()
	GameState.selected_character = String(GameState.team[0]) if not GameState.team.is_empty() else "zoro"
	for item_id in GameData.ITEMS:
		GameState.items[String(item_id)] = 25
	for eid_raw in GameData.EQUIPMENT:
		var eid := String(eid_raw)
		if not GameData.EQUIPMENT[eid].get("legacy", false):
			GameState.equipment_inventory[eid] = 6
	for tid_raw in GameData.TEAM_SIZE_MAX:
		pass
	var fruits_all: Array = GameData.DEVIL_FRUITS.keys()
	var pets_all: Array = GameData.PETS.keys()
	for p_raw in pets_all:
		GameState.pet_levels[String(p_raw)] = 10
	for i in range(GameState.team.size()):
		var hid := String(GameState.team[i])
		for slot in GameData.EQUIPMENT_SLOTS:
			var ids := GameData.equipment_ids_for_slot(String(slot))
			if not ids.is_empty():
				GameState.equip_item(hid, String(slot), String(ids[0]))
		if i < fruits_all.size():
			GameState.devil_fruits_equipped[hid] = String(fruits_all[i])
		if i < pets_all.size():
			GameState.equip_pet(hid, String(pets_all[i]))
	for gem_type in GameData.GEMS:
		var arr: Array = GameState.gem_inventory.get(String(gem_type), [])
		if arr.size() >= 3:
			arr[0] = 12
			arr[1] = 5
			arr[2] = 2


func _test_scene(scene_path: String, profile_name: String) -> void:
	_setup_profile(profile_name)
	var packed := load(scene_path) as PackedScene
	if packed == null:
		_issues.append("%s [%s]: không tải được PackedScene" % [scene_path, profile_name])
		return

	var inst := packed.instantiate() as Control
	if inst == null:
		_issues.append("%s [%s]: root không phải Control" % [scene_path, profile_name])
		return
	if inst.get_script() == null:
		_issues.append("%s [%s]: thiếu script trên root" % [scene_path, profile_name])

	inst.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(inst)
	await get_tree().process_frame
	await get_tree().process_frame

	# Nếu màn tự thoát vì tính năng chưa mở ở profile "new", không kiểm tra cây rỗng.
	if not is_instance_valid(inst) or inst.get_child_count() == 0:
		if is_instance_valid(inst):
			inst.queue_free()
			await get_tree().process_frame
		return

	var short_name := scene_path.get_file()
	_audit_tree(inst, "%s [%s] (mặc định)" % [short_name, profile_name])

	# Tìm các nút tab để bấm qua hết các tab của màn.
	var tab_texts := _collect_tab_labels(inst)
	for tab_text in tab_texts:
		if not is_instance_valid(inst):
			break
		var tab_btn := _find_tab_by_text(inst, tab_text)
		if tab_btn == null or tab_btn.disabled:
			continue
		# Bỏ qua các tab đổi sang scene khác (vd: "CỔ VŨ" trong formation, "BỐ TRẬN" trong support_formation).
		if short_name == "formation.tscn" and tab_text == "CỔ VŨ":
			continue
		if short_name == "support_formation.tscn" and tab_text == "BỐ TRẬN":
			continue
		tab_btn.pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(inst) and inst.get_child_count() > 0:
			_audit_tree(inst, "%s [%s] (tab: %s)" % [short_name, profile_name, tab_text])

	if is_instance_valid(inst):
		inst.queue_free()
	await get_tree().process_frame


func _is_tab_button(btn: Button) -> bool:
	var sb := btn.get_theme_stylebox("normal")
	if sb is StyleBoxTexture and sb.texture != null:
		var rp := String(sb.texture.resource_path)
		if rp.ends_with("tab_active.png") or rp.ends_with("tab_idle.png"):
			return true
	return false


func _collect_tab_labels(root: Node) -> Array[String]:
	var names: Array[String] = []
	for node in root.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn != null and btn.is_visible_in_tree() and _is_tab_button(btn):
			var t := btn.text.strip_edges()
			if t != "" and t not in names:
				names.append(t)
	return names


func _find_tab_by_text(root: Node, label: String) -> Button:
	for node in root.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn != null and btn.is_visible_in_tree() and _is_tab_button(btn) and btn.text.strip_edges() == label:
			return btn
	return null


func _audit_tree(root: Control, context: String) -> void:
	_checked_views += 1
	var viewport_rect := Rect2(Vector2.ZERO, VIEWPORT_SIZE)
	var buttons: Array[BaseButton] = []

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Control:
			var ctrl := node as Control
			if not ctrl.is_visible_in_tree():
				continue
			var rect := ctrl.get_global_rect()
			var in_scroll := _is_inside_scroll(ctrl, root)

			if ctrl is BaseButton:
				var btn := ctrl as BaseButton
				if rect.size.x > 0.0 and rect.size.y > 0.0:
					if rect.size.y < MIN_BUTTON_HEIGHT - 0.5:
						_issues.append("%s | BUTTON_HEIGHT | %s | h=%.1fpx (< 44px)" % [context, _rel_path(root, btn), rect.size.y])
					if not in_scroll and not _is_rect_inside(rect, viewport_rect, EDGE_TOLERANCE):
						_issues.append("%s | OUT_OF_VIEW | %s | rect=%s" % [context, _rel_path(root, btn), str(rect)])
					buttons.append(btn)

			elif ctrl is Label:
				var lbl := ctrl as Label
				var txt := lbl.text.strip_edges()
				if txt != "":
					var fsize := lbl.get_theme_font_size("font_size")
					if fsize < MIN_FONT_SIZE and not _is_small_icon_badge(lbl):
						_issues.append("%s | FONT_SIZE | %s | text=\"%s\" size=%dpx (< 12px)" % [context, _rel_path(root, lbl), txt.left(24), fsize])
					if not in_scroll and rect.size.x > 0.0 and rect.size.y > 0.0 and not _is_rect_inside(rect, viewport_rect, EDGE_TOLERANCE):
						_issues.append("%s | OUT_OF_VIEW | %s | text=\"%s\" rect=%s" % [context, _rel_path(root, lbl), txt.left(24), str(rect)])
					if lbl.autowrap_mode == TextServer.AUTOWRAP_OFF and lbl.clip_text and lbl.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
						var font := lbl.get_theme_font("font")
						if font != null:
							var needed_w := font.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
							if needed_w > rect.size.x + 2.0:
								_issues.append("%s | CLIPPED_NO_ELLIPSIS | %s | text=\"%s\" need=%.1f > w=%.1f" % [context, _rel_path(root, lbl), txt.left(24), needed_w, rect.size.x])

		for child in node.get_children():
			stack.append(child)

	# Kiểm tra hai nút đang hiện đè lên nhau.
	for i in range(buttons.size()):
		var a := buttons[i]
		var ra := _visible_clipped_rect(a, root)
		if ra.size.x <= 0.0 or ra.size.y <= 0.0:
			continue
		for j in range(i + 1, buttons.size()):
			var b := buttons[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var rb := _visible_clipped_rect(b, root)
			if rb.size.x <= 0.0 or rb.size.y <= 0.0:
				continue
			var inter := ra.intersection(rb)
			if inter.size.x > OVERLAP_MIN_PX and inter.size.y > OVERLAP_MIN_PX:
				_issues.append("%s | BUTTON_OVERLAP | %s <-> %s | overlap=%.1fx%.1f" % [context, _rel_path(root, a), _rel_path(root, b), inter.size.x, inter.size.y])


func _is_small_icon_badge(lbl: Label) -> bool:
	# Ngoại lệ có lý do (đều nằm trong HakiUI, ngoài phạm vi scenes/*.gd):
	# 1. Nhãn số lượng / Lv tự sinh bên trong HakiUI.item_icon() / HakiUI.face()
	#    nằm trong Control vuông kích thước <= 68 px.
	# 2. Nhãn "xN" tự sinh bên trong HakiUI.star_summary() khi nhân vật > 5 sao
	#    trên ảnh mặt (HBoxContainer nằm trực tiếp trong HakiUI.face()).
	var p := lbl.get_parent()
	if p is Control and not (p is BoxContainer) and not (p is GridContainer):
		var sz := (p as Control).custom_minimum_size
		if sz.x > 0.0 and sz.x <= 68.0 and absf(sz.x - sz.y) < 1.0:
			return true
	if p is HBoxContainer and lbl.text.begins_with("x") and lbl.text.substr(1).is_valid_int():
		var gp := p.get_parent()
		if gp is Control and absf((gp as Control).custom_minimum_size.x - (gp as Control).custom_minimum_size.y) < 1.0:
			return true
	return false


func _is_inside_scroll(node: Node, root: Node) -> bool:
	var cur := node.get_parent()
	while cur != null and cur != root:
		if cur is ScrollContainer:
			return true
		cur = cur.get_parent()
	return false


func _visible_clipped_rect(ctrl: Control, root: Node) -> Rect2:
	var r := ctrl.get_global_rect()
	var cur := ctrl.get_parent()
	while cur != null and cur != root:
		if cur is Control:
			var pc := cur as Control
			if pc.clip_contents or pc is ScrollContainer:
				r = r.intersection(pc.get_global_rect())
		cur = cur.get_parent()
	return r


func _is_rect_inside(inner: Rect2, outer: Rect2, tol: float) -> bool:
	return inner.position.x >= outer.position.x - tol \
		and inner.position.y >= outer.position.y - tol \
		and inner.end.x <= outer.end.x + tol \
		and inner.end.y <= outer.end.y + tol


func _rel_path(root: Node, node: Node) -> String:
	return str(root.get_path_to(node))
