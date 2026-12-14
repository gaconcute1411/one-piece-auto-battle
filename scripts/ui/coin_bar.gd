class_name CoinBar
extends HBoxContainer
## Compact resource header: Coin, Beri, energy, and captain level.

var _coin_value: Label
var _beri_value: Label
var _energy_value: Label


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_coin_value = _add_chip("C", Color("ffc83d"), 60, "res://assets/currency/coin_vang.png")
	_beri_value = _add_chip("B", Color("74c8a4"), 56, "res://assets/currency/beri_bac.png")
	_energy_value = _add_chip("EN", Color("69c6ed"), 72, "res://assets/ui/stats/rage.png")
	GameState.coins_changed.connect(_on_coins_changed)
	GameState.beri_changed.connect(_on_beri_changed)
	GameState.energy_changed.connect(_refresh_energy)
	GameState.player_leveled_up.connect(_on_player_leveled_up)
	GameState.refresh_energy()
	_on_coins_changed(GameState.coins)
	_on_beri_changed(GameState.beri)
	_refresh_energy(GameState.energy)


func _add_chip(symbol: String, tint: Color, value_width: float, icon_path: String = "") -> Label:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", HakiUI.box("counter"))
	add_child(chip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	chip.add_child(row)
	var mark: Control
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(26, 26)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = load(icon_path) as Texture2D
		mark = icon
	else:
		var letter := Label.new()
		letter.text = symbol
		letter.custom_minimum_size.x = 22
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.add_theme_font_size_override("font_size", 14)
		letter.add_theme_color_override("font_color", tint)
		mark = letter
	row.add_child(mark)
	var value := Label.new()
	value.custom_minimum_size.x = value_width
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 15)
	value.add_theme_color_override("font_color", Color("fff0c8"))
	row.add_child(value)
	return value


func _on_coins_changed(value: int) -> void:
	_coin_value.text = _format(value)


func _on_beri_changed(value: int) -> void:
	_beri_value.text = _format(value)


func _refresh_energy(value: int = -1) -> void:
	_energy_value.text = "%d/%d · %d" % [GameState.energy, GameState.energy_cap(), GameState.player_level]


func _on_player_leveled_up(_level: int) -> void:
	_refresh_energy(GameState.energy)


static func _format(value: int) -> String:
	var digits := str(maxi(0, value))
	var out := ""
	for i in range(digits.length()):
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits.substr(i, 1)
	return out
