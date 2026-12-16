extends RefCounted
## Reusable animation resource loader. Generated from the standalone Animation Labs.
## Every character keeps one fixed display scale for idle, skills and ultimate.

const BODY_REFERENCE_PX := {
	"ace": 380.5, "akainu": 449.0, "aokiji": 409.5, "chopper": 370.0,
	"doflamingo": 402.5, "enel": 415.5, "garp": 430.0, "jinbei": 365.5,
	"jozu": 400.0, "kaido": 405.0, "kizaru": 411.5, "kuma": 411.0,
	"law": 423.5, "magellan": 411.5, "marco": 396.5, "rayleigh": 471.0,
	"reiju": 443.0, "sabo": 406.0, "sengoku": 402.5, "shanks": 490.5,
	"shirahoshi": 418.0, "teach": 357.5, "whitebeard": 473.0, "zoro": 399.5,
	"mansherry": 399.0, "mihawk": 473.0, "oden": 388.0, "dragon": 446.0,
	"big_mom": 337.0, "buggy": 413.5, "boa_hancock": 406.0, "ivankov": 411.0, "vivi": 410.0,
	"luffy_gear5": 438.0, "roger": 434.0, "xebec": 435.0, "bullet": 452.0, "shiki": 415.0, "gaban": 390.0,
	"sanji": 425.0, "uta": 403.0, "katakuri": 420.0, "yamato": 426.0, "kid": 428.0, "beckman": 428.0,
	"nami": 366.0, "robin": 404.0, "perona": 345.0,
}
const LEGACY_SKILL_BODY_REFERENCE_PX := {
	"ace": 242.0, "chopper": 145.0, "jinbei": 181.0, "kaido": 340.0,
	"reiju": 373.0, "sabo": 177.0, "shanks": 280.0, "zoro": 255.0,
}
const IDLE_PIVOTS := {
	"ace": Vector2(224, 520),
	"akainu": Vector2(224, 520),
	"aokiji": Vector2(224, 520),
	"chopper": Vector2(224, 520),
	"doflamingo": Vector2(224, 520),
	"enel": Vector2(224, 520),
	"garp": Vector2(224, 520),
	"jinbei": Vector2(224, 520),
	"jozu": Vector2(224, 520),
	"kaido": Vector2(224, 520),
	"kizaru": Vector2(224, 520),
	"kuma": Vector2(224, 520),
	"law": Vector2(224, 520),
	"magellan": Vector2(224, 520),
	"marco": Vector2(224, 520),
	"rayleigh": Vector2(224, 520),
	"reiju": Vector2(224, 520),
	"sabo": Vector2(224, 520),
	"sengoku": Vector2(224, 520),
	"shirahoshi": Vector2(224, 520),
	"teach": Vector2(224, 520),
	"whitebeard": Vector2(224, 520),
	"zoro": Vector2(224, 520),
	"mansherry": Vector2(224, 520),
	"mihawk": Vector2(224, 520),
	"oden": Vector2(224, 520),
	"dragon": Vector2(224, 520),
	"big_mom": Vector2(224, 520),
	"buggy": Vector2(224, 520),
	"boa_hancock": Vector2(224, 520),
	"ivankov": Vector2(224, 520),
	"vivi": Vector2(224, 520),
	"robin": Vector2(224, 520),
	"nami": Vector2(224, 520),
	"sanji": Vector2(224, 520),
	"roger": Vector2(224, 520),
	"uta": Vector2(224, 520),
	"yamato": Vector2(224, 520),
	"xebec": Vector2(224, 520),
	"shiki": Vector2(224, 520),
	"perona": Vector2(224, 520),
	"kid": Vector2(224, 520),
	"katakuri": Vector2(224, 520),
	"luffy_gear5": Vector2(224, 520),
	"beckman": Vector2(224, 520),
	"gaban": Vector2(224, 520),
	"bullet": Vector2(224, 520),
	"shanks": Vector2(192, 470),
}
const SHARED_PIVOT := Vector2(312, 500)
const DEFAULT_CANVAS := Vector2(768, 576)

## ---------------------------------------------------------------------------
## CLIP CÓ KHUNG HÌNH TO HƠN (hóa rồng, phượng hoàng, cầu lửa khổng lồ, hóa Phật, ...)
## DÙNG CHUNG CHO MỌI NHÂN VẬT, KHÔNG CẦN KHAI BÁO GÌ THÊM:
##   Cứ xuất clip đó với canvas = 768x576 nhân hệ số k (1.5, 2, 2.5, 3, 4), vẽ chân nhân vật
##   ở cùng vị trí TƯƠNG ĐỐI (40.6% từ trái, 86.8% từ trên). Game tự đọc kích thước ảnh và
##   đặt chân nhân vật đúng chỗ. Tỉ lệ pixel không đổi, nên canvas gấp 2 = hình to gấp 2 thật sự.
## Chỉ khi cần pivot khác quy tắc trên mới khai báo riêng, MỖI CLIP MỘT DÒNG, ví dụ:
##   "kaido": {"ult": {"canvas": Vector2(1536, 1152), "pivot": Vector2(560, 1000), "scale": 1.0}},
## (scale: nhân thêm vào tỉ lệ hiển thị, 1.0 = giữ nguyên; dùng để thử nhanh bằng ảnh cũ phóng to)
## Bỏ dấu # ở dòng mẫu để bật:
const CLIP_LAYOUT := {
	"mihawk": {
		"ult": {"canvas": Vector2(896, 640), "pivot": Vector2(370, 560), "scale": 1.0},
	},
	# Zoro attack sheets use different fixed cell sizes; these pivots keep the feet anchored.
	# Marco's transformation uses a tall common canvas and a ground-locked pivot.
	"marco": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 518), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 518), "scale": 1.0},
		"ult": {"canvas": Vector2(1280, 1536), "pivot": Vector2(640, 1490), "scale": 0.55},
	},
	# Newly approved 8-frame idle sheets. The shared transparent canvas and per-character
	# ground pivots keep every frame anchored while the aura changes size.
	"kaido": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 461), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 461), "scale": 1.0},
	},
	"aokiji": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 408), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 408), "scale": 1.0},
	},
	"ace": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 389), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 389), "scale": 1.0},
	},
	"akainu": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 483), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 483), "scale": 1.0},
	},
	"chopper": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 386), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 386), "scale": 1.0},
	},
	"enel": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 535), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 535), "scale": 1.0},
	},
	"doflamingo": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 535), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 535), "scale": 1.0},
	},
	"garp": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 490), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 490), "scale": 1.0},
		"ult": {"canvas": Vector2(896, 640), "pivot": Vector2(370, 560), "scale": 1.0},
	},
	"jinbei": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 535), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 535), "scale": 1.0},
	},
	"jozu": {
		"battle_loop": {"canvas": Vector2(448, 648), "pivot": Vector2(224, 533), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 648), "pivot": Vector2(224, 533), "scale": 1.0},
	},
	# User-supplied 4x2 idle sheets; fixed per-character foot anchors and size-preserving scales.
	"reiju": {
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 460), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 460), "scale": 1.0},
	},
	"sabo": {
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 468), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 468), "scale": 1.0},
	},
	"shanks": {
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 470), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 470), "scale": 1.0},
	},
	"shirahoshi": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 490), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 490), "scale": 1.0},
	},
	"sengoku": {
		"battle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 489), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(448, 576), "pivot": Vector2(224, 489), "scale": 1.0},
	},
	"teach": {
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 472), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 472), "scale": 1.0},
	},
	"whitebeard": {
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 480), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 480), "scale": 1.0},
		"ult": {"canvas": Vector2(896, 640), "pivot": Vector2(370, 560), "scale": 1.0},
	},
	"rayleigh": {
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 474), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 474), "scale": 1.0},
	},
	"kuma": {
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 482), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 482), "scale": 1.0},
	},
	"zoro": {
		"basic": {"canvas": Vector2(1600, 1200), "pivot": Vector2(1000, 1050), "scale": 0.54},
		"s1": {"canvas": Vector2(362, 362), "pivot": Vector2(181, 325), "scale": 1.75},
		"s2": {"canvas": Vector2(512, 512), "pivot": Vector2(256, 430), "scale": 1.30},
		"ult": {"canvas": Vector2(544, 384), "pivot": Vector2(272, 355), "scale": 1.95},
		"battle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 475), "scale": 1.0},
		"idle_loop": {"canvas": Vector2(384, 512), "pivot": Vector2(192, 475), "scale": 1.0},
	},
	# "kaido": {"ult": {"canvas": Vector2(1536, 1152), "pivot": Vector2(560, 1000), "scale": 1.0}},
}


## Trả về canvas / pivot / scale của một clip. tex_size là kích thước frame thực tế của clip.
static func layout_for(id: String, clip: String, tex_size: Vector2) -> Dictionary:
	# Imported 4x2 idle sheets share a normalized 448x576 canvas and grounded pivot.
	# Keep this rule ahead of legacy per-character offsets so idle and battle_loop align.
	if id != "shanks" and (clip == "battle_loop" or clip == "idle_loop"):
		return {"canvas": Vector2(448, 576), "pivot": Vector2(224, 520), "scale": 1.0}
	if CLIP_LAYOUT.has(id) and CLIP_LAYOUT[id].has(clip):
		var custom: Dictionary = CLIP_LAYOUT[id][clip]
		return {
			"canvas": custom.get("canvas", tex_size),
			"pivot": custom.get("pivot", SHARED_PIVOT),
			"scale": float(custom.get("scale", 1.0)),
		}
	if clip == "battle_loop" or clip == "idle_loop":
		return {
			"canvas": tex_size,
			"pivot": IDLE_PIVOTS.get(id, Vector2(round(tex_size.x * 0.5), tex_size.y)),
			"scale": 1.0,
		}
	if LEGACY_SKILL_BODY_REFERENCE_PX.has(id) and clip in ["s1", "s2", "ult"]:
		var preserve_skill_scale: float = float(BODY_REFERENCE_PX[id]) / float(LEGACY_SKILL_BODY_REFERENCE_PX[id])
		return {
			"canvas": tex_size,
			"pivot": Vector2(
				round(SHARED_PIVOT.x * tex_size.x / DEFAULT_CANVAS.x),
				round(SHARED_PIVOT.y * tex_size.y / DEFAULT_CANVAS.y)),
			"scale": preserve_skill_scale,
		}
	return {
		"canvas": tex_size,
		"pivot": Vector2(
			round(SHARED_PIVOT.x * tex_size.x / DEFAULT_CANVAS.x),
			round(SHARED_PIVOT.y * tex_size.y / DEFAULT_CANVAS.y)),
		"scale": 1.0,
	}

static func apply_layout(sprite: AnimatedSprite2D, id: String, team: int, clip: String) -> void:
	var tex_size: Vector2 = DEFAULT_CANVAS
	var frames: SpriteFrames = sprite.sprite_frames
	if frames != null and frames.has_animation(clip) and frames.get_frame_count(clip) > 0:
		var tex: Texture2D = frames.get_frame_texture(clip, 0)
		if tex != null:
			tex_size = tex.get_size()
	var lay: Dictionary = layout_for(id, clip, tex_size)
	var canvas: Vector2 = lay["canvas"]
	var pivot: Vector2 = lay["pivot"]
	# Lật gương làm đảo trục X của ảnh nguồn -> đổi pivot cho phe phải.
	var pivot_x: float = pivot.x
	if team == 1:
		pivot_x = canvas.x - pivot.x
	sprite.offset = Vector2(-pivot_x, -pivot.y)
	var base: float = float(sprite.get_meta("base_scale", 1.0))
	sprite.scale = Vector2.ONE * base * float(lay["scale"])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if id == "marco" and clip == "ult" else CanvasItem.TEXTURE_FILTER_NEAREST


## Ưu tiên battle_loop cho nhân vật có clip chiến đấu; nếu chưa có thì dùng idle_loop.
static func standing_clip(frames: SpriteFrames) -> String:
	if frames == null:
		return ""
	for clip in ["battle_loop", "idle_loop"]:
		if frames.has_animation(clip) and frames.get_frame_count(clip) > 0:
			return clip
	return ""


static func create_sprite(id: String, display_height: float, team: int) -> AnimatedSprite2D:
	if not BODY_REFERENCE_PX.has(id):
		return null
	var path: String = "res://animations/%s/spriteframes.tres" % id
	if not ResourceLoader.exists(path):
		return null
	var resource: SpriteFrames = load(path) as SpriteFrames
	if resource == null:
		return null
	var sprite := AnimatedSprite2D.new()
	sprite.name = "BattleAnimation_" + id
	sprite.sprite_frames = resource
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var body_height: float = float(BODY_REFERENCE_PX[id])
	sprite.set_meta("base_scale", display_height / body_height)
	# Artwork in the animation sets faces right. Right-side team mirrors horizontally.
	sprite.flip_h = team == 1
	# Mỗi lần đổi clip (battle_loop -> ult ...) tự áp lại offset/scale của clip đó.
	sprite.animation_changed.connect(func() -> void:
		apply_layout(sprite, id, team, String(sprite.animation)))
	var default_clip: String = standing_clip(resource)
	if default_clip.is_empty():
		return null
	apply_layout(sprite, id, team, default_clip)
	sprite.play(default_clip)
	return sprite


static func spriteframes_path(id: String) -> String:
	if not BODY_REFERENCE_PX.has(id):
		return ""
	var path: String = "res://animations/%s/spriteframes.tres" % id
	return path if ResourceLoader.exists(path) else ""


static func create_static_preview(id: String, display_height: float, team: int = 0) -> Sprite2D:
	if not BODY_REFERENCE_PX.has(id):
		return null
	var clip := ""
	var frame_path := ""
	for candidate in ["idle_loop", "battle_loop"]:
		var p := "res://animations/%s/%s/f01.png" % [id, candidate]
		if ResourceLoader.exists(p):
			clip = candidate
			frame_path = p
			break
	if frame_path == "":
		return null
	var tex := load(frame_path) as Texture2D
	if tex == null:
		return null
	var still := Sprite2D.new()
	still.name = "StaticIdlePreview_" + id
	still.texture = tex
	still.centered = false
	still.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	still.flip_h = team == 1
	var lay: Dictionary = layout_for(id, clip, tex.get_size())
	var canvas: Vector2 = lay["canvas"]
	var pivot: Vector2 = lay["pivot"]
	var pivot_x: float = (canvas.x - pivot.x) if team == 1 else pivot.x
	still.offset = Vector2(-pivot_x, -pivot.y)
	var base_scale: float = display_height / float(BODY_REFERENCE_PX[id])
	still.scale = Vector2.ONE * base_scale * float(lay["scale"])
	return still


static func create_sprite_from_frames(id: String, display_height: float, team: int, resource: SpriteFrames) -> AnimatedSprite2D:
	if resource == null or not BODY_REFERENCE_PX.has(id):
		return null
	var sprite := AnimatedSprite2D.new()
	sprite.name = "BattleAnimation_" + id
	sprite.sprite_frames = resource
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var body_height: float = float(BODY_REFERENCE_PX[id])
	sprite.set_meta("base_scale", display_height / body_height)
	sprite.flip_h = team == 1
	sprite.animation_changed.connect(func() -> void:
		apply_layout(sprite, id, team, String(sprite.animation)))
	var default_clip: String = standing_clip(resource)
	if default_clip.is_empty():
		return null
	apply_layout(sprite, id, team, default_clip)
	sprite.play(default_clip)
	return sprite
