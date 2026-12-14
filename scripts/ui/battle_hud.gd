extends Node2D
## Giao diện trận đấu: thanh trên (chân dung, HP đội, số hiệp), tên chiêu, biểu ngữ hiệp,
## trận pháp đầu trận và chữ nổ khi bạo kích. Chỉ ĐỌC trạng thái trận, không đổi logic;
## chế độ tức thì và mô phỏng không tạo hoặc không chạy các hiệu ứng ở đây.

const WIDTH := 1152.0
const FACE := 62.0
const BAR_LEFT := 78.0
const BAR_RIGHT := 522.0
const BAR_Y := 32.0
const BAR_H := 13.0

## Chữ nổ theo kiểu đánh (khóa trùng AudioManager.hit_sound).
const IMPACT_WORDS := {
	"blade": ["XOẸT!", "CHÉM!"],
	"fist": ["BỐP!", "BÙM!"],
	"heavy": ["ẦM!", "RẦM!"],
	"magic": ["BÙNG!", "XÈO!"],
}
const IMPACT_GAP_MS := 380     # đòn diện rộng chỉ nổ một chữ, tránh rối màn hình
const TITLE_SHADER := "shader_type canvas_item;
uniform vec4 top_color : source_color = vec4(1.0, 0.93, 0.45, 1.0);
uniform vec4 bottom_color : source_color = vec4(1.0, 0.42, 0.08, 1.0);
uniform float height = 50.0;
varying float shade;
void vertex() { shade = clamp(VERTEX.y / height, 0.0, 1.0); }
void fragment() { COLOR.rgb *= mix(top_color, bottom_color, smoothstep(0.25, 0.85, shade)).rgb; }"

var battle: Node2D
var _shown := [1.0, 1.0]       # tỉ lệ HP đang hiện của hai đội
var _ghost := [1.0, 1.0]       # vệt trắng tụt chậm phía sau
var _round_label: Label
var _percent: Array[Label] = []
var _seen_round := 0
var _skill_title: Label
var _skill_tween: Tween
var _round_banner: Control
var _last_impact_ms := -10000


static func brush_font() -> Font:
	var font := FontVariation.new()
	font.base_font = HakiUI.display_font()
	font.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.22, 1.0), Vector2.ZERO)
	return font


## Chữ nghiêng đổ màu vàng–cam, viền nâu đậm, dùng cho tên chiêu và biểu ngữ.
static func fire_text(content: String, size: int, top := Color(1.0, 0.93, 0.45), bottom := Color(1.0, 0.42, 0.08)) -> Label:
	var label := HakiUI.text(content, size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_font_override("font", brush_font())
	label.add_theme_constant_override("outline_size", maxi(6, int(size * 0.3)))
	label.add_theme_color_override("font_outline_color", Color("2a0a02"))
	var shader := Shader.new()
	shader.code = TITLE_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("top_color", top)
	material.set_shader_parameter("bottom_color", bottom)
	material.set_shader_parameter("height", float(size) * 1.4)
	label.material = material
	return label


func setup(host: Node2D, title: String, enemy_name: String, enemy_title: String, has_rules: bool) -> void:
	battle = host
	z_index = 20
	_add_side(0, String(battle.team_a_ids[0]), GameState.player_name, BountyData.title_for(GameState.bounty()))
	_add_side(1, String(battle.team_b_ids[0]), enemy_name, enemy_title)

	var emblem := HakiUI.picture("res://assets/ui/wheel.png", Vector2(66, 66))
	emblem.position = Vector2(WIDTH * 0.5 - 33, 2)
	emblem.size = Vector2(66, 66)
	add_child(emblem)
	var plate := _Disc.new()
	plate.position = Vector2(WIDTH * 0.5, 35)
	add_child(plate)
	_round_label = HakiUI.text("1", 22, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_round_label.position = Vector2(WIDTH * 0.5 - 30, 18)
	_round_label.size = Vector2(60, 34)
	add_child(_round_label)

	var stage := HakiUI.text(title, 15, HakiUI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	stage.position = Vector2(WIDTH * 0.5 - 230, 66)
	stage.size = Vector2(460, 22)
	stage.clip_text = true
	add_child(stage)

	_skill_title = fire_text("", 34)
	_skill_title.position = Vector2(176, 138 if has_rules else 92)
	_skill_title.size = Vector2(800, 52)
	_skill_title.pivot_offset = Vector2(400, 26)
	_skill_title.modulate.a = 0.0
	add_child(_skill_title)


func _add_side(team: int, leader: String, who: String, rank: String) -> void:
	var right := team == 1
	var face: Control
	if leader == "training_dummy" or not GameData.CHARACTERS.has(leader):
		face = HakiUI.picture("res://assets/ui/frame_orange.png", Vector2(FACE, FACE))
	else:
		face = HakiUI.face(leader, FACE, false)
	face.position = Vector2(WIDTH - FACE - 8.0 if right else 8.0, 4.0)
	face.size = Vector2(FACE, FACE)
	add_child(face)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	var left := WIDTH - BAR_RIGHT if right else BAR_LEFT
	var name_label := HakiUI.text(who, 16, HakiUI.CREAM, align)
	name_label.position = Vector2(left, 4)
	name_label.size = Vector2(BAR_RIGHT - BAR_LEFT, 24)
	name_label.clip_text = true
	add_child(name_label)
	var rank_label := HakiUI.text(rank, 12, HakiUI.GOLD, align)
	rank_label.position = Vector2(left, 48)
	rank_label.size = Vector2(BAR_RIGHT - BAR_LEFT - 70.0, 20)
	if right:
		rank_label.position.x += 70.0
	rank_label.clip_text = true
	add_child(rank_label)
	# Phần trăm HP ở đầu trong của thanh, cạnh bánh lái.
	var percent := HakiUI.text("100%", 12, HakiUI.CREAM, HORIZONTAL_ALIGNMENT_LEFT if right else HORIZONTAL_ALIGNMENT_RIGHT)
	percent.position = Vector2(left if right else BAR_RIGHT - 60.0, 48)
	percent.size = Vector2(60, 20)
	add_child(percent)
	_percent.append(percent)


func _process(delta: float) -> void:
	if battle == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	for team in 2:
		var target := team_hp(team)
		_shown[team] = target if battle.instant else move_toward(_shown[team], target, real * 1.6)
		_ghost[team] = target if battle.instant else maxf(_shown[team], move_toward(_ghost[team], target, real * 0.22))
		_percent[team].text = "%d%%" % ceili(target * 100.0)
	if int(battle.rounds_played) != _seen_round:
		_seen_round = int(battle.rounds_played)
		_round_label.text = str(_seen_round)
		if not battle.instant:
			_show_round(_seen_round)
	if battle.instant and _skill_title.modulate.a > 0.0:
		clear_effects()
	queue_redraw()


## Tỉ lệ HP còn lại của cả đội.
func team_hp(team: int) -> float:
	var now := 0.0
	var full := 0.0
	for u in battle.units:
		if int(u["team"]) == team:
			full += float(u["max_hp"])
			if u["alive"]:
				now += maxf(0.0, float(u["hp"]))
	return clampf(now / full, 0.0, 1.0) if full > 0.0 else 0.0


func _draw() -> void:
	# Nền tối mờ dần để thanh trên đọc được trên mọi phông.
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(WIDTH, 0), Vector2(WIDTH, 92), Vector2(0, 92)]),
		PackedColorArray([Color(0.05, 0.02, 0.01, 0.82), Color(0.05, 0.02, 0.01, 0.82), Color(0.05, 0.02, 0.01, 0.0), Color(0.05, 0.02, 0.01, 0.0)]))
	for team in 2:
		_draw_bar(team)


func _draw_bar(team: int) -> void:
	_bar_part(team, 1.0, Color("c98b2b"), 3.0)
	_bar_part(team, 1.0, Color("24100a"), 0.0)
	_bar_part(team, _ghost[team], Color(1.0, 0.95, 0.8, 0.9), -2.0)
	var low: bool = _shown[team] < 0.3
	var color := Color("2fa4ff") if team == 0 else Color("f0452c")
	if low:
		color = color.lerp(Color.WHITE, 0.22 + 0.22 * sin(Time.get_ticks_msec() * 0.008))
	_bar_part(team, _shown[team], color, -2.0)
	_bar_part(team, _shown[team], Color(1, 1, 1, 0.28), -2.0, 0.42)


## Vẽ thanh đầu vát, tụt về phía chân dung. `grow` nới viền, `height` là phần chiều cao được tô.
func _bar_part(team: int, ratio: float, color: Color, grow: float, height: float = 1.0) -> void:
	if ratio <= 0.002:
		return
	var skew := 9.0
	var x0 := BAR_LEFT - grow
	var x1 := lerpf(BAR_LEFT, BAR_RIGHT, ratio) + grow
	var y0 := BAR_Y - grow
	var y1 := BAR_Y + BAR_H + grow
	y1 = lerpf(y0, y1, height)
	var points := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(maxf(x0, x1 - skew * height), y1), Vector2(x0, y1)])
	if x1 - x0 < 1.0:
		return
	if team == 1:
		for i in points.size():
			points[i].x = WIDTH - points[i].x
	draw_colored_polygon(points, color)


# ---------------------------------------------------------------- Tên chiêu
func show_skill(skill_name: String, team: int) -> void:
	_skill_title.text = skill_name
	var material := _skill_title.material as ShaderMaterial
	# Đội mình vàng–cam, đội địch hồng–đỏ để biết ngay bên nào ra đòn.
	material.set_shader_parameter("top_color", Color(1.0, 0.93, 0.45) if team == 0 else Color(1.0, 0.82, 0.62))
	material.set_shader_parameter("bottom_color", Color(1.0, 0.45, 0.08) if team == 0 else Color(0.95, 0.16, 0.14))
	if _skill_tween != null:
		_skill_tween.kill()
	_skill_title.modulate.a = 1.0
	_skill_title.scale = Vector2.ONE * 1.35
	_skill_tween = create_tween()
	_skill_tween.tween_property(_skill_title, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_skill_tween.tween_interval(0.75)
	_skill_tween.tween_property(_skill_title, "modulate:a", 0.0, 0.3)


# ---------------------------------------------------------------- Biểu ngữ hiệp
func _show_round(round_number: int) -> void:
	if is_instance_valid(_round_banner):
		_round_banner.queue_free()
	var final: bool = round_number == int(battle.MAX_ROUNDS)
	_round_banner = Control.new()
	_round_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_round_banner.z_index = 12
	add_child(_round_banner)
	var streaks := _Streaks.new()
	streaks.position = Vector2(WIDTH * 0.5, 300)
	_round_banner.add_child(streaks)
	var label := fire_text("HIỆP CUỐI" if final else ("KHAI CHIẾN" if round_number == 1 else "HIỆP %d" % round_number), 58)
	label.position = Vector2(226, 256)
	label.size = Vector2(700, 88)
	label.pivot_offset = Vector2(350, 44)
	label.scale = Vector2(1.6, 1.6)
	label.modulate.a = 0.0
	_round_banner.add_child(label)
	var banner := _round_banner
	var tween := banner.create_tween().set_parallel(true)
	tween.tween_property(streaks, "spread", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 1.0, 0.10)
	tween.tween_property(label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(0.35)
	tween.chain().tween_property(banner, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(banner.queue_free)


# ---------------------------------------------------------------- Trận pháp đầu trận
func show_formations() -> void:
	if battle.instant:
		return
	for team in 2:
		var center := Vector2.ZERO
		var count := 0
		for u in battle.units:
			if int(u["team"]) == team:
				center += u["home"]
				count += 1
		if count == 0:
			continue
		var circle := _Formation.new()
		circle.tint = Color(0.55, 0.88, 1.0) if team == 0 else Color(1.0, 0.55, 0.42)
		circle.position = center / float(count) + Vector2(0, -34)
		circle.scale = Vector2(0.2, 0.2)
		circle.modulate.a = 0.0
		# Nằm trên phông (Sprite2D trong battle.tscn có z -10) nhưng dưới chân nhân vật.
		circle.z_index = -5
		battle.add_child(circle)
		var tween := circle.create_tween().set_parallel(true)
		tween.tween_property(circle, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(circle, "modulate:a", 1.0, 0.25)
		tween.tween_property(circle, "turn", 0.9, 2.0)
		tween.tween_property(circle, "modulate:a", 0.0, 0.6).set_delay(1.4)
		tween.chain().tween_callback(circle.queue_free)


# ---------------------------------------------------------------- Chữ nổ
func impact(pos: Vector2, style: String) -> void:
	var now := Time.get_ticks_msec()
	if battle.instant or now - _last_impact_ms < IMPACT_GAP_MS:
		return
	_last_impact_ms = now
	var words: Array = IMPACT_WORDS.get(style, IMPACT_WORDS["fist"])
	var boom := _Boom.new()
	boom.position = Vector2(clampf(pos.x, 90.0, WIDTH - 90.0), clampf(pos.y, 150.0, 560.0))
	boom.rotation = randf_range(-0.16, 0.16)
	boom.scale = Vector2(0.3, 0.3)
	boom.z_index = 4
	add_child(boom)
	var label := fire_text(words[randi() % words.size()], 27, Color(1.0, 1.0, 0.75), Color(1.0, 0.75, 0.12))
	label.position = Vector2(-90, -24)
	label.size = Vector2(180, 46)
	boom.add_child(label)
	var tween := boom.create_tween()
	tween.tween_property(boom, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.28)
	tween.tween_property(boom, "modulate:a", 0.0, 0.18)
	tween.tween_callback(boom.queue_free)


## Bấm "Bỏ qua": dọn mọi hiệu ứng đang dở.
func clear_effects() -> void:
	if _skill_tween != null:
		_skill_tween.kill()
	_skill_title.modulate.a = 0.0
	if is_instance_valid(_round_banner):
		_round_banner.queue_free()


# ---------------------------------------------------------------- Hình vẽ
class _Disc extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 19.0, Color("c98b2b"))
		draw_circle(Vector2.ZERO, 16.5, Color("7c1410"))
		draw_arc(Vector2.ZERO, 13.5, 0.0, TAU, 32, Color(1.0, 0.75, 0.35, 0.45), 1.5, true)


## Vệt tốc độ trong khung cắt chéo của chiêu cuối (pts: trên trái, trên phải, dưới phải, dưới trái).
class CutinLines extends Node2D:
	var _pts := PackedVector2Array()
	var _color := Color.WHITE

	func setup(pts: PackedVector2Array, color: Color) -> void:
		_pts = pts
		_color = color
		queue_redraw()

	func _draw() -> void:
		if _pts.size() < 4:
			return
		for i in 20:
			var t := fposmod(i * 0.377 + 0.04, 0.96) + 0.02
			var left := _pts[0].lerp(_pts[3], t)
			var right := _pts[1].lerp(_pts[2], t)
			var thick := 1.0 + 4.0 * absf(sin(i * 1.9))
			var from := lerpf(0.0, 0.45, absf(sin(i * 2.7)))
			var tail := left.lerp(right, from)
			var tip := left.lerp(right, minf(1.0, from + 0.55))
			draw_colored_polygon(PackedVector2Array([tail, tip - Vector2(0, thick * 0.5), tip + Vector2(0, thick * 0.5)]), Color(_color, 0.5))


## Vệt tốc độ cam bên trái, xanh bên phải, gặp nhau ở giữa.
class _Streaks extends Node2D:
	var spread := 0.0:
		set(value):
			spread = value
			queue_redraw()

	func _draw() -> void:
		var half := 576.0
		draw_rect(Rect2(-half, -52, half * 2.0, 104), Color(0.03, 0.02, 0.05, 0.5 * spread))
		for i in 22:
			var y := -50.0 + fposmod(i * 37.7, 100.0)
			var length := half * (0.45 + 0.6 * absf(sin(i * 2.3))) * spread
			var thick := 1.0 + 5.0 * absf(sin(i * 1.7 + 0.6))
			_streak(Vector2(-half, y), length, thick, Color(1.0, 0.3 + 0.45 * absf(sin(i * 3.1)), 0.08))
			_streak(Vector2(half, -y), -length, thick, Color(0.12, 0.5 + 0.45 * absf(sin(i * 2.7)), 1.0))

	## Vệt nhọn đầu, sáng ở mép ngoài và tan vào giữa.
	func _streak(from: Vector2, length: float, thick: float, color: Color) -> void:
		draw_polygon(PackedVector2Array([from + Vector2(0, -thick), from + Vector2(length, 0), from + Vector2(0, thick)]),
			PackedColorArray([Color(color, 0.9), Color(color, 0.25), Color(color, 0.9)]))


## Trận pháp: vòng tròn la bàn hải trình, ép dẹt theo mặt sân.
class _Formation extends Node2D:
	var tint := Color.WHITE
	var turn := 0.0:
		set(value):
			turn = value
			queue_redraw()

	func _at(angle: float, radius: float) -> Vector2:
		return Vector2(cos(angle) * radius, sin(angle) * radius * 0.78)

	func _ring(radius: float, width: float, alpha: float) -> void:
		var points := PackedVector2Array()
		for i in 65:
			points.append(_at(TAU * i / 64.0, radius))
		draw_polyline(points, Color(tint, alpha * 0.25), width * 4.0, true)
		draw_polyline(points, Color(tint.lerp(Color.WHITE, 0.45), alpha), width, true)

	func _draw() -> void:
		_ring(205.0, 4.0, 0.95)
		_ring(186.0, 2.0, 0.7)
		_ring(92.0, 3.0, 0.85)
		var line := Color(tint.lerp(Color.WHITE, 0.4), 0.8)
		for square in 2:
			for i in 4:
				var a := turn + PI * 0.25 * square + PI * 0.5 * i
				draw_line(_at(a, 186.0), _at(a + PI * 0.5, 186.0), line, 2.5, true)
		# Sao la bàn tám cánh ở giữa.
		for i in 8:
			var a := -turn + PI * 0.25 * i
			var reach := 88.0 if i % 2 == 0 else 54.0
			draw_colored_polygon(PackedVector2Array([_at(a, reach), _at(a + 0.32, 20.0), Vector2.ZERO, _at(a - 0.32, 20.0)]), Color(tint, 0.6))
		for i in 24:
			var a := turn + TAU * i / 24.0
			draw_line(_at(a, 188.0), _at(a, 203.0), line, 2.0, true)


## Khung nổ truyện tranh: sao đỏ viền xanh.
class _Boom extends Node2D:
	func _burst(outer: float, inner: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			var r := (outer * (0.86 + 0.14 * absf(sin(i * 1.9)))) if i % 2 == 0 else inner
			points.append(Vector2(cos(a) * r, sin(a) * r * 0.56))
		return points

	func _draw() -> void:
		draw_colored_polygon(_burst(100.0, 68.0), Color("10233f"))
		draw_colored_polygon(_burst(92.0, 62.0), Color("2fa4ff"))
		draw_colored_polygon(_burst(76.0, 52.0), Color("d8201c"))
