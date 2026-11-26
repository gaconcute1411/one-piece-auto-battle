extends CanvasLayer
## Short-lived combat power notice shown whenever saved stats change CP.

var _panel: PanelContainer
var _personal_label: Label
var _team_label: Label
var _hide_timer: Timer
var _fade_tween: Tween
var _count_tween: Tween


func _ready() -> void:
	layer = 100
	_build_popup()
	get_viewport().size_changed.connect(_layout_popup)
	GameState.power_changed.connect(_on_power_changed)
	_layout_popup()


func _build_popup() -> void:
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(0, 96)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("102a40")
	style.border_color = Color("ffe35b")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(12)
	style.shadow_color = Color(0.0, 0.65, 0.9, 0.35)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_panel.add_child(column)
	_personal_label = Label.new()
	_personal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_personal_label.add_theme_font_size_override("font_size", 20)
	_personal_label.add_theme_color_override("font_color", Color("fff0a0"))
	_personal_label.add_theme_color_override("font_outline_color", Color("351d10"))
	_personal_label.add_theme_constant_override("outline_size", 3)
	column.add_child(_personal_label)
	_team_label = Label.new()
	_team_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_team_label.add_theme_font_size_override("font_size", 18)
	_team_label.add_theme_color_override("font_color", Color("65efff"))
	_team_label.add_theme_color_override("font_outline_color", Color("092331"))
	_team_label.add_theme_constant_override("outline_size", 3)
	column.add_child(_team_label)
	_panel.hide()
	_hide_timer = Timer.new()
	_hide_timer.one_shot = true
	_hide_timer.wait_time = 2.7
	_hide_timer.timeout.connect(_fade_popup)
	add_child(_hide_timer)


func _layout_popup() -> void:
	if not is_instance_valid(_panel):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var width := minf(500.0, viewport_size.x - 24.0)
	_panel.size = Vector2(width, 96)
	_panel.position = Vector2((viewport_size.x - width) * 0.5, 76)


func _on_power_changed(character_id: String, personal_before: int, personal_after: int, team_before: int, team_after: int) -> void:
	if _fade_tween and _fade_tween.is_running():
		_fade_tween.kill()
	if _count_tween and _count_tween.is_running():
		_count_tween.kill()
	_panel.modulate.a = 1.0
	if character_id != "" and personal_before != personal_after:
		_personal_label.visible = true
		var change_sign := "+" if personal_after > personal_before else "−"
		var change_amount := personal_after - personal_before if personal_after > personal_before else personal_before - personal_after
		_personal_label.add_theme_color_override("font_color", Color("70f09a") if personal_after > personal_before else Color("ff7373"))
		_personal_label.text = "%s · CHIẾN LỰC  %s %s %s → %s" % [
			GameData.char_name(character_id), _format_number(personal_before), change_sign,
			_format_number(change_amount), _format_number(personal_before)]
		_count_tween = create_tween()
		_count_tween.tween_method(_set_counted_personal.bind(character_id, personal_before, change_sign, change_amount), float(personal_before), float(personal_after), 0.9)
	else:
		_personal_label.visible = false
	_team_label.add_theme_color_override("font_color", Color("65efff"))
	_team_label.add_theme_color_override("font_color", Color("65efff"))
	_team_label.text = "LỰC CHIẾN ĐỘI  %s" % _format_number(team_after)
	if team_before != team_after:
		var team_sign := "+" if team_after > team_before else "−"
		var team_delta := team_after - team_before if team_after > team_before else team_before - team_after
		_team_label.add_theme_color_override("font_color", Color("70f09a") if team_after > team_before else Color("ff7373"))
		_team_label.text = "LỰC CHIẾN ĐỘI  %s %s %s = %s" % [
			_format_number(team_before), team_sign, _format_number(team_delta), _format_number(team_after)]
	_panel.show()
	_hide_timer.start()


func _set_counted_personal(value: float, character_id: String, start_value: int, change_sign: String, change_amount: int) -> void:
	_personal_label.text = "%s · CHIẾN LỰC  %s %s %s → %s" % [
		GameData.char_name(character_id), _format_number(start_value), change_sign,
		_format_number(change_amount), _format_number(roundi(value))]


func _fade_popup() -> void:
	_fade_tween = create_tween()
	_fade_tween.tween_property(_panel, "modulate:a", 0.0, 0.3)
	_fade_tween.tween_callback(_panel.hide)


func _format_number(value: int) -> String:
	var text := str(maxi(0, value))
	var result := ""
	while text.length() > 3:
		result = "." + text.substr(text.length() - 3) + result
		text = text.substr(0, text.length() - 3)
	return text + result
