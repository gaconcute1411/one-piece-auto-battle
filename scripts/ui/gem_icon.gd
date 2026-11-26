extends RefCounted
class_name GemIcon


static func make(gem_type: String, level: int = 1, icon_size: Vector2 = Vector2(44, 44)) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = icon_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var gem: Dictionary = GameData.GEMS.get(gem_type, {})
	if gem.is_empty():
		return icon
	var stat := String(gem.get("stat", ""))
	var stat_slug: String = String({"crit": "crit_rate", "crit_dmg": "crit_damage"}.get(stat, stat))
	var mode_slug: String = "fixed" if String(gem.get("mode", "flat")) == "flat" else "percent"
	var folder: String = "%s_%s" % [stat_slug, mode_slug]
	var path: String = "res://assets/gems/%s/%s_lv%02d.png" % [folder, folder, clampi(level, 1, GameData.GEM_LEVELS)]
	if ResourceLoader.exists(path):
		icon.texture = load(path) as Texture2D
	return icon
