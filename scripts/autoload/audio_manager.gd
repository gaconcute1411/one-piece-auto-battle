extends Node
## Quản lý âm thanh (bus Music & SFX) và cài đặt người chơi lưu riêng ở user://settings.cfg.
## Nguồn và giấy phép từng file: assets/audio/CREDITS.md.

const SETTINGS_PATH := "user://settings.cfg"
const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"

## Bản nhạc và mức chỉnh (dB) để mọi bản nghe to ngang nhau (khoảng -23 dB ở đoạn to).
const MUSIC := {
	"sea": {"file": "pirates_orchestra.mp3", "db": -6.0},
	"tavern": {"file": "pirate_tavern_loop.wav", "db": -7.0},
	"battle": {"file": "pirates_ahoy.ogg", "db": -3.5},
	"duel": {"file": "pirate_indenture_loop.wav", "db": -11.0},
	"boss": {"file": "blackmoor_tides.mp3", "db": -11.0, "fallback": "duel"},
}

## Mỗi tiếng có thể có nhiều biến thể [file, dB], lấy ngẫu nhiên để đòn liên tiếp không lặp y hệt.
const SFX := {
	"click": [["click", -4.0]],
	"coins": [["coins", 0.0]],
	"reward": [["reward", -5.0]],
	"win": [["win", -3.0]],
	"lose": [["lose", -3.0]],
	"ship_bell": [["ship_bell", -3.0]],
	"fist": [["fist_1", -5.0], ["fist_2", -1.0], ["fist_3", -4.0], ["fist_4", -5.0]],
	"blade": [["blade_1", -4.0], ["blade_2", -2.0], ["blade_3", -6.0]],
	"heavy": [["heavy_1", -3.0], ["heavy_2", -4.0], ["heavy_3", -2.0]],
	"magic": [["magic_1", -7.0], ["magic_2", -1.0]],
	"crit": [["crit", -3.0]],
	"skill": [["skill", -7.0]],
	"ult": [["ult", -1.0]],
	"ult_boom": [["ult_boom", 1.0]],
	"heal": [["heal", 0.0]],
	"shield": [["shield", -4.0]],
	"ko": [["ko", -2.0]],
}
## Đổi nhẹ cao độ cho tiếng va chạm; jingle và chuông giữ nguyên cao độ.
const VARIED_PITCH := ["fist", "blade", "heavy", "magic", "crit", "ko", "shield", "heal", "coins"]
## Đòn diện rộng trúng cả đội cùng lúc: chỉ phát lại cùng một tiếng sau khoảng này (ms).
const SFX_GAP_MS := 55

## Tiếng đòn theo kiểu đánh của nhân vật; không có ở đây thì phép dùng "magic", còn lại dùng "fist".
const BLADE_USERS := ["zoro", "mihawk", "shanks", "law", "oden", "rayleigh", "big_mom", "doflamingo", "vivi", "roger", "xebec", "gaban", "shiki", "katakuri"]
const HEAVY_USERS := ["whitebeard", "kaido", "jozu", "garp", "sengoku", "kuma", "bullet", "kid", "yamato"]

## Ghi công bắt buộc theo giấy phép CC-BY, hiện ở màn Cài đặt.
const MUSIC_CREDIT := "Nhạc: Emma Andersson (CC-BY 4.0) · Little Robot Sound Factory, Matthew Pablo (CC-BY 3.0)\nDizzy Crow, Eldritch Grim (CC0)"

const FADE_TIME := 0.8
const SILENT_DB := -50.0

var music_volume: float = 0.75
var sfx_volume: float = 0.85
var default_battle_speed: int = 1
var screen_shake_enabled: bool = true
var fullscreen_enabled: bool = false
var tutorial_done: bool = false

var _music_player: AudioStreamPlayer
var _music_out: AudioStreamPlayer        # bản đang nhỏ dần khi đổi nhạc
var _music_tween: Tween
var _track_positions: Dictionary = {}      # nhạc chơi tiếp từ chỗ dừng khi quay lại
var _last_played_ms: Dictionary = {}
var _rng := RandomNumberGenerator.new()    # riêng cho âm thanh, không đụng seed trận đấu
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _streams: Dictionary = {}
var _current_track: String = ""
var _last_scene_id: int = 0
var _headless: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_headless = DisplayServer.get_name() == "headless"
	_ensure_buses()
	load_settings()

	_music_player = _new_music_player()
	_music_out = _new_music_player()

	for _i in range(14):
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_sfx_pool.append(player)

	if not _headless:
		get_tree().node_added.connect(_on_node_added)
		call_deferred("_sync_scene_music")


func _process(_delta: float) -> void:
	if _headless:
		return
	var scene := get_tree().current_scene
	# So theo từng lần mở scene: đánh lại trận cũng phải chọn lại nhạc.
	if scene != null and scene.get_instance_id() != _last_scene_id:
		_last_scene_id = scene.get_instance_id()
		_sync_scene_music()


func _new_music_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = &"Music"
	add_child(player)
	return player


func _ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")
	# Nhiều tiếng chồng nhau không bị vỡ.
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())


func _on_node_added(node: Node) -> void:
	if _headless:
		return
	if node is BaseButton:
		var btn := node as BaseButton
		if not btn.pressed.is_connected(_on_any_button_pressed):
			btn.pressed.connect(_on_any_button_pressed)
	elif node.name == "Congrats":
		play_sfx("reward")
		play_sfx("coins")


func _on_any_button_pressed() -> void:
	play_sfx("click")


func _sync_scene_music() -> void:
	if _headless:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	match scene.scene_file_path:
		GameData.SCENE_BATTLE:
			play_music(_battle_track())
			play_sfx("ship_bell")
		GameData.SCENE_GACHA, GameData.SCENE_SHOP, GameData.SCENE_PETS, GameData.SCENE_BOUNTY, GameData.SCENE_LOGIN:
			play_music("tavern")
		_:
			play_music("sea")


func _battle_track() -> String:
	var ctx: Dictionary = GameState.pending_battle
	if String(ctx.get("boss_rule", "")) != "":
		return "boss"
	return "duel" if String(ctx.get("mode", "")) in ["arena", "exam"] else "battle"


## Đổi nhạc có chuyển dần; gọi lại cùng bản thì cứ để chạy tiếp. Thiếu file thì im lặng.
func play_music(track: String) -> void:
	if _headless:
		return
	var info: Dictionary = MUSIC.get(track, {})
	if not info.is_empty() and info.has("fallback") and not ResourceLoader.exists(MUSIC_DIR + String(info["file"])):
		track = String(info["fallback"])
		info = MUSIC[track]
	if track == _current_track:
		return
	if _music_player.playing:
		_track_positions[_current_track] = _music_player.get_playback_position()
	_current_track = track
	var old := _music_player
	_music_player = _music_out
	_music_out = old
	if _music_tween != null:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
	_music_tween.tween_property(old, "volume_db", SILENT_DB, FADE_TIME)
	_music_player.stop()
	var stream := _get_stream(MUSIC_DIR + String(info.get("file", "")), true) if not info.is_empty() else null
	if stream != null:
		_music_player.stream = stream
		_music_player.volume_db = SILENT_DB
		# Nhạc trận luôn bắt đầu từ đầu; nhạc ngoài trận chơi tiếp chỗ cũ.
		_music_player.play(float(_track_positions.get(track, 0.0)) if track in ["sea", "tavern"] else 0.0)
		_music_tween.tween_property(_music_player, "volume_db", float(info["db"]), FADE_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_music_tween.chain().tween_callback(old.stop)


## Hạ nhạc xuống để nghe rõ jingle thắng/thua, rồi trả lại.
func duck_music(seconds: float = 2.2) -> void:
	if _headless or not _music_player.playing:
		return
	var db := float(MUSIC[_current_track]["db"])
	if _music_tween != null:
		_music_tween.kill()
	_music_out.stop()
	_music_tween = create_tween().set_ignore_time_scale(true)
	_music_tween.tween_property(_music_player, "volume_db", db - 14.0, 0.25)
	_music_tween.tween_interval(seconds)
	_music_tween.tween_property(_music_player, "volume_db", db - 4.0, 1.2)


func play_sfx(name: String) -> void:
	if _headless or not SFX.has(name) or _sfx_pool.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played_ms.get(name, -1000)) < SFX_GAP_MS:
		return
	_last_played_ms[name] = now
	var variants: Array = SFX[name]
	var pick: Array = variants[_rng.randi() % variants.size()]
	var stream := _get_stream(SFX_DIR + String(pick[0]) + ".ogg", false)
	if stream == null:
		return
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.stream = stream
	player.volume_db = float(pick[1])
	player.pitch_scale = _rng.randf_range(0.93, 1.07) if name in VARIED_PITCH else 1.0
	player.play()


## Tiếng trúng đòn theo người đánh: kiếm, nắm đấm, đòn nặng hoặc phép.
func play_hit(attacker_id: String, main_stat: String, crit: bool) -> void:
	play_sfx(hit_sound(attacker_id, main_stat))
	if crit:
		play_sfx("crit")


func hit_sound(attacker_id: String, main_stat: String) -> String:
	if attacker_id in BLADE_USERS:
		return "blade"
	if attacker_id in HEAVY_USERS:
		return "heavy"
	return "magic" if main_stat == "mag" else "fist"


func _get_stream(res_path: String, loop: bool) -> AudioStream:
	if _streams.has(res_path):
		return _streams[res_path] as AudioStream
	var stream: AudioStream = load(res_path) as AudioStream if ResourceLoader.exists(res_path) else null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop
	elif stream is AudioStreamWAV and loop:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	if stream != null:
		_streams[res_path] = stream
	return stream


# ---------------------------------------------------------------- Cài đặt (user://settings.cfg)
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.75)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
		default_battle_speed = clampi(int(cfg.get_value("battle", "default_speed", 1)), 1, 3)
		screen_shake_enabled = bool(cfg.get_value("battle", "screen_shake", true))
		fullscreen_enabled = bool(cfg.get_value("display", "fullscreen", false))
		tutorial_done = bool(cfg.get_value("tutorial", "done", false))
	apply_settings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("battle", "default_speed", default_battle_speed)
	cfg.set_value("battle", "screen_shake", screen_shake_enabled)
	cfg.set_value("display", "fullscreen", fullscreen_enabled)
	cfg.set_value("tutorial", "done", tutorial_done)
	cfg.save(SETTINGS_PATH)
	apply_settings()


func apply_settings() -> void:
	_set_bus_linear("Music", music_volume)
	_set_bus_linear("SFX", sfx_volume)
	if not _headless:
		var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target_mode:
			DisplayServer.window_set_mode(target_mode)


func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))
